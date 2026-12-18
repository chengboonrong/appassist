//! Minimal HTTP/1.0 client for the spike's local signaling server (spike/host/signal.py).
//! No auth, no TLS: spike only.
use std::io::{self, Read, Write};
use std::net::TcpStream;
use std::thread::sleep;
use std::time::Duration;

pub fn request(base: &str, method: &str, path: &str, body: &[u8]) -> io::Result<(u16, Vec<u8>)> {
    let host = base.trim_start_matches("http://").trim_end_matches('/');
    let mut s = TcpStream::connect(host)?;
    write!(
        s,
        "{method} {path} HTTP/1.0\r\nHost: {host}\r\nContent-Type: application/json\r\nContent-Length: {}\r\n\r\n",
        body.len()
    )?;
    s.write_all(body)?;
    let mut buf = Vec::new();
    s.read_to_end(&mut buf)?;
    let split = buf
        .windows(4)
        .position(|w| w == b"\r\n\r\n")
        .ok_or_else(|| io::Error::other("bad http response"))?;
    let head = String::from_utf8_lossy(&buf[..split]);
    let code = head.split_whitespace().nth(1).and_then(|c| c.parse().ok()).unwrap_or(0);
    Ok((code, buf[split + 4..].to_vec()))
}

/// Polls until the browser has posted its offer for `room`.
pub fn wait_offer(base: &str, room: &str) -> io::Result<String> {
    loop {
        let (code, body) = request(base, "GET", &format!("/offer?room={room}"), b"")?;
        if code == 200 {
            return Ok(String::from_utf8_lossy(&body).into_owned());
        }
        sleep(Duration::from_millis(100));
    }
}

pub fn post_answer(base: &str, room: &str, answer_json: &str, meta: &str) -> io::Result<()> {
    let body = format!(r#"{{"answer":{answer_json},"meta":{}}}"#, if meta.is_empty() { "null" } else { meta });
    request(base, "POST", &format!("/answer?room={room}"), body.as_bytes()).map(|_| ())
}

/// Appends one JSON line to the server-side log `name`.
pub fn log(base: &str, name: &str, json: &str) {
    let _ = request(base, "POST", &format!("/log?name={name}"), json.as_bytes());
}
