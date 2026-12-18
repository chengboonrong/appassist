//! AppAssist Phase 0 spike native library. Throwaway code (spike/phase0 branch only).
//! Design: docs/phase0/03-capture-encoding-spike-design.md (S4, S5, S6).
pub mod sig;
mod sink;
#[cfg(feature = "s0m")]
pub mod tx_s0m;
#[cfg(feature = "wrtc")]
pub mod tx_wrtc;

#[cfg(target_os = "android")]
mod enc;

pub use sink::*;

/// One encoded access unit (H.264 Annex-B or one VP8 frame).
pub struct EncFrame {
    pub data: Vec<u8>,
    pub pts_us: u64,
}

#[derive(Clone, Debug)]
pub struct TxCfg {
    /// Signaling base URL, e.g. http://192.168.1.5:8088
    pub signal: String,
    pub room: String,
    /// "h264" or "vp8"
    pub codec: String,
    /// Local IP to bind the media socket to
    pub bind_ip: String,
    pub fps: u32,
    /// Opaque JSON string forwarded to the browser with the answer
    pub meta: String,
}

pub type BoxErr = Box<dyn std::error::Error + Send + Sync>;

/// Runs the chosen WebRTC stack until the frame channel closes or the peer disconnects.
pub fn run_tx(stack: &str, cfg: &TxCfg, rx: std::sync::mpsc::Receiver<EncFrame>) -> Result<(), BoxErr> {
    match stack {
        #[cfg(feature = "wrtc")]
        "wrtc" => tx_wrtc::run(cfg, rx),
        #[cfg(feature = "s0m")]
        "s0m" => tx_s0m::run(cfg, rx),
        _ => Err(format!("stack {stack} not compiled in").into()),
    }
}
