//! str0m 0.26 sender (sans-I/O): answers a browser offer, sends one video track over one UDP socket.
//! str0m has no TURN client; the browser side does the relaying in forced-relay runs.
use crate::{BoxErr, EncFrame, TxCfg, sig};
use std::net::UdpSocket;
use std::sync::Once;
use std::sync::mpsc::{Receiver, TryRecvError};
use std::time::{Duration, Instant};
use str0m::change::SdpOffer;
use str0m::format::Codec;
use str0m::media::{Frequency, MediaTime, Mid};
use str0m::net::{Protocol, Receive};
use str0m::{Candidate, Event, IceConnectionState, Input, Output, Rtc, RtcConfig};

static CRYPTO: Once = Once::new();

pub fn run(cfg: &TxCfg, rx: Receiver<EncFrame>) -> Result<(), BoxErr> {
    CRYPTO.call_once(|| str0m::crypto::from_feature_flags().install_process_default());
    let want = if cfg.codec == "vp8" { Codec::Vp8 } else { Codec::H264 };
    let offer: SdpOffer = serde_json::from_str(&sig::wait_offer(&cfg.signal, &cfg.room)?)?;
    let mut rtc: Rtc = RtcConfig::new()
        .clear_codecs()
        .enable_h264(want == Codec::H264)
        .enable_vp8(want == Codec::Vp8)
        .build(Instant::now());
    let socket = UdpSocket::bind(format!("{}:0", cfg.bind_ip))?;
    let local = socket.local_addr()?;
    rtc.add_local_candidate(Candidate::host(local, "udp")?);
    let answer = rtc.sdp_api().accept_offer(offer)?;
    sig::post_answer(&cfg.signal, &cfg.room, &serde_json::to_string(&answer)?, &cfg.meta)?;

    let mut mid: Option<Mid> = None;
    let mut connected = false;
    let mut buf = vec![0u8; 2000];
    let t0 = Instant::now();
    loop {
        if let (Some(m), true) = (mid, connected) {
            loop {
                match rx.try_recv() {
                    Ok(f) => {
                        let Some(w) = rtc.writer(m) else { return Ok(()) }; // peer gone
                        let pt = w
                            .payload_params()
                            .find(|p| {
                                let s = p.spec();
                                s.codec == want && (want != Codec::H264 || s.format.packetization_mode == Some(1))
                            })
                            .ok_or("codec not negotiated")?
                            .pt();
                        let rtp = MediaTime::new(f.pts_us * 9 / 100, Frequency::NINETY_KHZ);
                        w.write(pt, Instant::now(), rtp, f.data)?;
                    }
                    Err(TryRecvError::Empty) => break,
                    Err(TryRecvError::Disconnected) => return Ok(()),
                }
            }
        }
        let timeout = match rtc.poll_output()? {
            Output::Timeout(t) => t,
            Output::Transmit(t) => {
                socket.send_to(&t.contents, t.destination)?;
                continue;
            }
            Output::Event(e) => {
                match e {
                    Event::MediaAdded(m) => mid = Some(m.mid),
                    Event::Connected => {
                        connected = true;
                        eprintln!("[s0m] connected after {:?}", t0.elapsed());
                    }
                    Event::IceConnectionStateChange(IceConnectionState::Disconnected) => return Ok(()),
                    _ => {}
                }
                continue;
            }
        };
        // ponytail: wake at least every 2 ms to pick up new frames; a waker socket would avoid the spin.
        let wait = timeout.saturating_duration_since(Instant::now()).min(Duration::from_millis(2));
        if wait.is_zero() {
            rtc.handle_input(Input::Timeout(Instant::now()))?;
            continue;
        }
        socket.set_read_timeout(Some(wait))?;
        match socket.recv_from(&mut buf) {
            Ok((n, source)) => {
                let contents = buf[..n].try_into()?;
                rtc.handle_input(Input::Receive(
                    Instant::now(),
                    Receive { proto: Protocol::Udp, source, destination: local, contents },
                ))?;
            }
            Err(e) if matches!(e.kind(), std::io::ErrorKind::WouldBlock | std::io::ErrorKind::TimedOut) => {
                rtc.handle_input(Input::Timeout(Instant::now()))?;
            }
            Err(e) => return Err(e.into()),
        }
    }
}
