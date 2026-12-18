//! C ABI frame sink called from Dart FFI. Queue of 1 with replace-oldest (PRD P04 bounded queue).
//! The worker writes lossless PNG dumps of the exact buffer that would go to the encoder (S3),
//! and on Android feeds MediaCodec and the WebRTC sender (S4, S5).
use std::ffi::{CStr, c_char};
use std::fs::{self, File};
use std::io::{BufWriter, Write};
use std::sync::{Condvar, Mutex};
use std::thread::{self, JoinHandle};
use std::time::Instant;

struct Frame {
    buf: Vec<u8>,
    w: u32,
    h: u32,
    seq: i64,
    ts_us: i64,
}

#[derive(Default)]
struct State {
    writing: Option<Vec<u8>>,
    slot: Option<Frame>,
    pool: Vec<Vec<u8>>,
    stop: bool,
    replaced: u64,
}

static STATE: Mutex<Option<State>> = Mutex::new(None);
static CV: Condvar = Condvar::new();
static WORKER: Mutex<Option<JoinHandle<()>>> = Mutex::new(None);

#[derive(Clone, Default)]
struct Cfg {
    out_dir: String,
    dump: bool,
    #[allow(dead_code)]
    json: serde_json::Value,
}

/// Allocates `n` bytes the caller never frees (used once for the config string).
#[unsafe(no_mangle)]
pub extern "C" fn aa_malloc(n: i64) -> *mut u8 {
    Box::leak(vec![0u8; n as usize].into_boxed_slice()).as_mut_ptr()
}

/// # Safety
/// `cfg` must be a valid NUL-terminated UTF-8 JSON object.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn aa_init(cfg: *const c_char) -> i32 {
    let s = unsafe { CStr::from_ptr(cfg) }.to_string_lossy().into_owned();
    let json: serde_json::Value = match serde_json::from_str(&s) {
        Ok(v) => v,
        Err(_) => return -1,
    };
    let get = |k: &str| json.get(k).and_then(|v| v.as_str()).unwrap_or("").to_owned();
    let cfg = Cfg { out_dir: get("out_dir"), dump: get("dump") == "1", json: json.clone() };
    if cfg.dump {
        let _ = fs::create_dir_all(format!("{}/frames", cfg.out_dir));
    }
    *STATE.lock().unwrap() = Some(State::default());
    *WORKER.lock().unwrap() = Some(thread::spawn(move || worker(cfg)));
    0
}

/// Returns a writable buffer of `n` bytes for the next frame.
#[unsafe(no_mangle)]
pub extern "C" fn aa_buf(n: i64) -> *mut u8 {
    let mut g = STATE.lock().unwrap();
    let st = g.as_mut().expect("aa_init first");
    let mut v = st.pool.pop().unwrap_or_default();
    v.resize(n as usize, 0);
    let p = v.as_mut_ptr();
    st.writing = Some(v);
    p
}

/// Hands the buffer from `aa_buf` to the worker. Returns 0 if queued, 1 if it replaced an unconsumed frame.
#[unsafe(no_mangle)]
pub extern "C" fn aa_submit(w: i32, h: i32, ts_us: i64, seq: i64) -> i32 {
    let mut g = STATE.lock().unwrap();
    let st = g.as_mut().expect("aa_init first");
    let Some(buf) = st.writing.take() else { return -1 };
    let old = st.slot.replace(Frame { buf, w: w as u32, h: h as u32, seq, ts_us });
    CV.notify_one();
    match old {
        Some(f) => {
            st.pool.push(f.buf);
            st.replaced += 1;
            1
        }
        None => 0,
    }
}

#[unsafe(no_mangle)]
pub extern "C" fn aa_stop() -> i32 {
    if let Some(st) = STATE.lock().unwrap().as_mut() {
        st.stop = true;
    }
    CV.notify_all();
    if let Some(h) = WORKER.lock().unwrap().take() {
        let _ = h.join();
    }
    0
}

fn worker(cfg: Cfg) {
    let mut log = BufWriter::new(
        File::create(format!("{}/sink.csv", cfg.out_dir)).unwrap_or_else(|_| File::create("/dev/null").unwrap()),
    );
    let _ = writeln!(log, "seq,ts_us,w,h,dump_ms,enc_ms,enc_bytes");
    #[cfg(target_os = "android")]
    let mut pipe = crate::enc::Pipeline::start(&cfg.json);
    loop {
        let f = {
            let mut g = STATE.lock().unwrap();
            loop {
                let st = g.as_mut().unwrap();
                if let Some(f) = st.slot.take() {
                    break f;
                }
                if st.stop {
                    let _ = writeln!(log, "# replaced={}", st.replaced);
                    let _ = log.flush();
                    return;
                }
                g = CV.wait(g).unwrap();
            }
        };
        let t = Instant::now();
        if cfg.dump {
            let _ = dump_png(&format!("{}/frames/{:06}.png", cfg.out_dir, f.seq), &f.buf, f.w, f.h);
        }
        let dump_ms = t.elapsed().as_secs_f64() * 1e3;
        #[allow(unused_mut)]
        let (mut enc_ms, mut enc_bytes) = (0.0, 0usize);
        #[cfg(target_os = "android")]
        if let Some(p) = pipe.as_mut() {
            let t = Instant::now();
            enc_bytes = p.push(&f.buf, f.w, f.h, f.ts_us as u64);
            enc_ms = t.elapsed().as_secs_f64() * 1e3;
        }
        let _ = writeln!(log, "{},{},{},{},{dump_ms:.2},{enc_ms:.2},{enc_bytes}", f.seq, f.ts_us, f.w, f.h);
        STATE.lock().unwrap().as_mut().unwrap().pool.push(f.buf);
    }
}

fn dump_png(path: &str, rgba: &[u8], w: u32, h: u32) -> Result<(), png::EncodingError> {
    let mut e = png::Encoder::new(BufWriter::new(File::create(path)?), w, h);
    e.set_color(png::ColorType::Rgba);
    e.set_depth(png::BitDepth::Eight);
    e.set_compression(png::Compression::Fast);
    e.write_header()?.write_image_data(rgba)
}
