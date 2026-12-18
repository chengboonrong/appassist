//! Host sender for S5 transport runs: streams a pre-encoded file through webrtc-rs or str0m.
//! usage: sender <wrtc|s0m> <h264|vp8> <file.h264|file.ivf> <signal_url> <room> <bind_ip> <fps> <secs>
use aaspike::{EncFrame, TxCfg, run_tx};
use std::sync::mpsc::sync_channel;
use std::time::{Duration, Instant};

fn main() {
    let a: Vec<String> = std::env::args().collect();
    if a.len() < 9 {
        eprintln!("usage: sender <wrtc|s0m> <h264|vp8> <file> <signal_url> <room> <bind_ip> <fps> <secs>");
        std::process::exit(2);
    }
    let (stack, codec, file) = (a[1].clone(), a[2].clone(), a[3].clone());
    let fps: u32 = a[7].parse().unwrap();
    let secs: u64 = a[8].parse().unwrap();
    let data = std::fs::read(&file).expect("read input");
    let frames = if codec == "vp8" { ivf_frames(&data) } else { h264_access_units(&data) };
    eprintln!("[sender] {} frames from {file}", frames.len());
    let cfg = TxCfg { signal: a[4].clone(), room: a[5].clone(), codec, bind_ip: a[6].clone(), fps, meta: String::new() };
    let (tx, rx) = sync_channel::<EncFrame>(4);
    let feeder = std::thread::spawn(move || {
        let period = Duration::from_micros(1_000_000 / fps as u64);
        let start = Instant::now();
        let mut next = start;
        let (mut i, mut bytes) = (0u64, 0usize);
        while start.elapsed() < Duration::from_secs(secs) {
            let au = &frames[i as usize % frames.len()];
            bytes += au.len();
            // ponytail: blocking send; the channel only fills before the peer connects.
            if tx.send(EncFrame { data: au.clone(), pts_us: i * period.as_micros() as u64 }).is_err() {
                break;
            }
            i += 1;
            // pace from the later of schedule and now: no catch-up burst after the pre-connect stall
            next = (next + period).max(Instant::now());
            std::thread::sleep(next.saturating_duration_since(Instant::now()));
        }
        eprintln!("[sender] fed {i} frames, {bytes} bytes");
    });
    let r = run_tx(&stack, &cfg, rx);
    let _ = feeder.join();
    if let Err(e) = r {
        eprintln!("[sender] error: {e}");
        std::process::exit(1);
    }
}

/// Splits an Annex-B stream into access units at AUD NAL units (encode with `-bsf:v h264_metadata=aud=insert`).
fn h264_access_units(d: &[u8]) -> Vec<Vec<u8>> {
    let mut starts = Vec::new();
    let mut i = 0;
    while i + 3 < d.len() {
        if d[i] == 0 && d[i + 1] == 0 && d[i + 2] == 1 {
            let sc = if i > 0 && d[i - 1] == 0 { i - 1 } else { i };
            if d[i + 3] & 0x1f == 9 {
                starts.push(sc);
            }
            i += 3;
        } else {
            i += 1;
        }
    }
    starts.push(d.len());
    starts.windows(2).map(|w| d[w[0]..w[1]].to_vec()).collect()
}

fn ivf_frames(d: &[u8]) -> Vec<Vec<u8>> {
    let mut out = Vec::new();
    let mut p = u16::from_le_bytes([d[6], d[7]]) as usize; // header length
    while p + 12 <= d.len() {
        let n = u32::from_le_bytes(d[p..p + 4].try_into().unwrap()) as usize;
        out.push(d[p + 12..p + 12 + n].to_vec());
        p += 12 + n;
    }
    out
}

#[cfg(test)]
mod tests {
    #[test]
    fn splits_on_aud() {
        let s = [0, 0, 0, 1, 9, 0xf0, 0, 0, 1, 0x65, 1, 2, 0, 0, 0, 1, 9, 0xf0, 0, 0, 1, 0x41, 3];
        let au = super::h264_access_units(&s);
        assert_eq!(au.len(), 2);
        assert_eq!(au[0], &s[..12]);
        assert_eq!(au[1], &s[12..]);
    }
}
