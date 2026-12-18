//! webrtc-rs 0.21.4 sender: answers a browser offer, sends one video track.
use crate::{BoxErr, EncFrame, TxCfg, sig};
use rtc::interceptor::Registry;
use rtc::media::Sample;
use rtc::media_stream::MediaStreamTrack;
use rtc::peer_connection::configuration::RTCConfigurationBuilder;
use rtc::peer_connection::configuration::interceptor_registry::register_default_interceptors;
use rtc::peer_connection::configuration::media_engine::{MIME_TYPE_H264, MIME_TYPE_VP8, MediaEngine};
use rtc::peer_connection::sdp::RTCSessionDescription;
use rtc::rtp_transceiver::rtp_sender::{
    RTCRtpCodec, RTCRtpCodecParameters, RTCRtpCodingParameters, RTCRtpEncodingParameters, RtpCodecKind,
};
use std::sync::Arc;
use std::sync::mpsc::{Receiver, TryRecvError};
use std::time::{Duration, Instant};
use webrtc::media_stream::track_local::TrackLocal;
use webrtc::media_stream::track_local::static_sample::TrackLocalStaticSample;
use webrtc::peer_connection::{
    PeerConnection, PeerConnectionBuilder, PeerConnectionEventHandler, RTCIceGatheringState, RTCPeerConnectionState,
};
use webrtc::runtime::{Runtime, Sender, channel, default_runtime};

const SSRC: u32 = 0x5a5a_0001;

struct Handler {
    gathered: Sender<()>,
    connected: Sender<()>,
    done: Sender<()>,
}

#[async_trait::async_trait]
impl PeerConnectionEventHandler for Handler {
    async fn on_ice_gathering_state_change(&self, state: RTCIceGatheringState) {
        if state == RTCIceGatheringState::Complete {
            let _ = self.gathered.try_send(());
        }
    }
    async fn on_connection_state_change(&self, state: RTCPeerConnectionState) {
        eprintln!("[wrtc] connection state {state}");
        match state {
            RTCPeerConnectionState::Connected => {
                let _ = self.connected.try_send(());
            }
            RTCPeerConnectionState::Failed | RTCPeerConnectionState::Disconnected | RTCPeerConnectionState::Closed => {
                let _ = self.done.try_send(());
            }
            _ => {}
        }
    }
}

pub fn run(cfg: &TxCfg, rx: Receiver<EncFrame>) -> Result<(), BoxErr> {
    let rt = default_runtime().ok_or("no webrtc runtime")?;
    let mut out: Result<(), BoxErr> = Ok(());
    {
        let slot = &mut out;
        let rt2 = rt.clone();
        rt.block_on(Box::pin(async move {
            *slot = run_async(cfg, rx, rt2).await;
        }));
    }
    out
}

async fn run_async(cfg: &TxCfg, rx: Receiver<EncFrame>, rt: Arc<dyn Runtime>) -> Result<(), BoxErr> {
    let (mime, fmtp, pt) = if cfg.codec == "vp8" {
        (MIME_TYPE_VP8, "", 96)
    } else {
        (MIME_TYPE_H264, "level-asymmetry-allowed=1;packetization-mode=1;profile-level-id=42e01f", 102)
    };
    let codec = RTCRtpCodecParameters {
        rtp_codec: RTCRtpCodec {
            mime_type: mime.to_owned(),
            clock_rate: 90000,
            channels: 0,
            sdp_fmtp_line: fmtp.to_owned(),
            rtcp_feedback: vec![],
        },
        payload_type: pt,
        ..Default::default()
    };
    let mut me = MediaEngine::default();
    me.register_codec(codec.clone(), RtpCodecKind::Video)?;
    let registry = register_default_interceptors(Registry::new(), &mut me)?;

    let (gathered, mut gathered_rx) = channel::<()>(1);
    let (connected, mut connected_rx) = channel::<()>(1);
    let (done, mut done_rx) = channel::<()>(1);
    let pc = PeerConnectionBuilder::new()
        .with_configuration(RTCConfigurationBuilder::new().build())
        .with_media_engine(me)
        .with_interceptor_registry(registry)
        .with_handler(Arc::new(Handler { gathered, connected, done }))
        .with_runtime(rt.clone())
        .with_udp_addrs(vec![format!("{}:0", cfg.bind_ip)])
        .build()
        .await?;

    let track = Arc::new(TrackLocalStaticSample::new(
        Instant::now(),
        MediaStreamTrack::new(
            "appassist".to_owned(),
            "video".to_owned(),
            "video".to_owned(),
            RtpCodecKind::Video,
            vec![RTCRtpEncodingParameters {
                rtp_coding_parameters: RTCRtpCodingParameters { ssrc: Some(SSRC), ..Default::default() },
                codec: codec.rtp_codec.clone(),
                ..Default::default()
            }],
        ),
    )?);
    let sender = pc.add_track(Arc::clone(&track) as Arc<dyn TrackLocal>).await?;

    let offer: RTCSessionDescription = serde_json::from_str(&sig::wait_offer(&cfg.signal, &cfg.room)?)?;
    pc.set_remote_description(offer).await?;
    let answer = pc.create_answer(None).await?;
    pc.set_local_description(answer).await?;
    let _ = gathered_rx.recv().await;
    let local = pc.local_description().await.ok_or("no local description")?;
    sig::post_answer(&cfg.signal, &cfg.room, &serde_json::to_string(&local)?, &cfg.meta)?;

    let _ = connected_rx.recv().await;
    let pt = sender
        .get_parameters()
        .await?
        .rtp_parameters
        .codecs
        .first()
        .map(|c| c.payload_type)
        .ok_or("no negotiated codec")?;
    let dur = Duration::from_micros(1_000_000 / cfg.fps.max(1) as u64);
    loop {
        if done_rx.try_recv().is_ok() {
            break;
        }
        match rx.try_recv() {
            Ok(f) => {
                track
                    .sample_writer(SSRC, pt)
                    .write_sample(&Sample { data: f.data.into(), duration: dur, ..Sample::new(Instant::now()) })
                    .await?;
            }
            // ponytail: 2 ms poll bridges the std channel into async; use an async channel if it shows in latency.
            Err(TryRecvError::Empty) => rt.sleep(Duration::from_millis(2)).await,
            Err(TryRecvError::Disconnected) => break,
        }
    }
    pc.close().await?;
    Ok(())
}
