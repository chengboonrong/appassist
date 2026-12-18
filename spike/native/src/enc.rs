//! Android MediaCodec encoder (S4 input path (a): ByteBuffer, RGBA -> NV12 in Rust).
//! COMPILED ONLY in this spike run: no Android device or emulator was available to execute it.
use crate::{EncFrame, TxCfg};
use ndk::media::media_codec::{
    DequeuedInputBufferResult, DequeuedOutputBufferInfoResult, MediaCodec, MediaCodecDirection,
};
use ndk::media::media_format::MediaFormat;
use std::sync::mpsc::{SyncSender, sync_channel};
use std::time::Duration;

const COLOR_FORMAT_YUV420_SEMIPLANAR: i32 = 21;
const FLAG_CODEC_CONFIG: u32 = 2;

pub struct Pipeline {
    codec: MediaCodec,
    tx: SyncSender<EncFrame>,
    config: Vec<u8>,
    w: u32,
    h: u32,
}

impl Pipeline {
    pub fn start(json: &serde_json::Value) -> Option<Self> {
        let get = |k: &str| json.get(k).and_then(|v| v.as_str()).unwrap_or("").to_owned();
        if get("enc") != "1" {
            return None;
        }
        let w: u32 = get("enc_w").parse().ok()?;
        let h: u32 = get("enc_h").parse().ok()?;
        let fps: u32 = get("fps").parse().unwrap_or(10);
        let mime = if get("codec") == "vp8" { "video/x-vnd.on2.vp8" } else { "video/avc" };
        let codec = MediaCodec::from_encoder_type(mime)?;
        let mut f = MediaFormat::new();
        f.set_str("mime", mime);
        f.set_i32("width", w as i32);
        f.set_i32("height", h as i32);
        f.set_i32("color-format", COLOR_FORMAT_YUV420_SEMIPLANAR);
        f.set_i32("bitrate", get("bitrate").parse().unwrap_or(300_000));
        f.set_i32("bitrate-mode", 2); // CBR
        f.set_i32("frame-rate", fps as i32);
        f.set_i32("i-frame-interval", 2);
        f.set_i32("low-latency", 1);
        if mime == "video/avc" {
            f.set_i32("profile", 0x10000); // AVCProfileConstrainedBaseline
            f.set_i32("level", 0x200); // AVCLevel31
        }
        codec.configure(&f, None, MediaCodecDirection::Encoder).ok()?;
        codec.start().ok()?;
        let (tx, rx) = sync_channel::<EncFrame>(2);
        let cfg = TxCfg {
            signal: get("signal"),
            room: get("room"),
            codec: get("codec"),
            bind_ip: "0.0.0.0".into(),
            fps,
            meta: get("meta"),
        };
        let stack = get("stack");
        std::thread::spawn(move || {
            if let Err(e) = crate::run_tx(&stack, &cfg, rx) {
                eprintln!("[aaspike] transport error: {e}");
            }
        });
        Some(Pipeline { codec, tx, config: Vec::new(), w, h })
    }

    /// Converts, queues one frame, drains ready output. Returns encoded bytes emitted.
    pub fn push(&mut self, rgba: &[u8], w: u32, h: u32, pts_us: u64) -> usize {
        if w != self.w || h != self.h {
            return 0; // ponytail: no reconfigure on size change; the spike holds size fixed per run.
        }
        if let Ok(DequeuedInputBufferResult::Buffer(mut ib)) = self.codec.dequeue_input_buffer(Duration::from_millis(10)) {
            let dst = ib.buffer_mut();
            let n = rgba_to_nv12(rgba, w as usize, h as usize, dst);
            let _ = self.codec.queue_input_buffer(ib, 0, n, pts_us, 0);
        }
        let mut out = 0;
        while let Ok(DequeuedOutputBufferInfoResult::Buffer(ob)) =
            self.codec.dequeue_output_buffer(Duration::from_millis(if out == 0 { 20 } else { 0 }))
        {
            let info = *ob.info();
            let data = ob.buffer().to_vec();
            let _ = self.codec.release_output_buffer(ob, false);
            if info.flags() & FLAG_CODEC_CONFIG != 0 {
                self.config = data;
                continue;
            }
            out += data.len();
            let mut au = self.config.clone();
            au.extend_from_slice(&data);
            let _ = self.tx.try_send(EncFrame { data: au, pts_us: info.presentation_time_us() as u64 });
        }
        out
    }
}

/// BT.601 limited-range RGBA -> NV12. Returns bytes written.
fn rgba_to_nv12(src: &[u8], w: usize, h: usize, dst: &mut [std::mem::MaybeUninit<u8>]) -> usize {
    let (y_len, need) = (w * h, w * h * 3 / 2);
    if dst.len() < need {
        return 0;
    }
    for j in 0..h {
        for i in 0..w {
            let p = (j * w + i) * 4;
            let (r, g, b) = (src[p] as i32, src[p + 1] as i32, src[p + 2] as i32);
            dst[j * w + i].write((((66 * r + 129 * g + 25 * b + 128) >> 8) + 16) as u8);
            if j % 2 == 0 && i % 2 == 0 {
                let uv = y_len + (j / 2) * w + i;
                dst[uv].write((((-38 * r - 74 * g + 112 * b + 128) >> 8) + 128) as u8);
                dst[uv + 1].write((((112 * r - 94 * g - 18 * b + 128) >> 8) + 128) as u8);
            }
        }
    }
    need
}
