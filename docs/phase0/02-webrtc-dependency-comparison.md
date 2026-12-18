# 02 WebRTC dependency comparison

Sources: GitHub REST API, crates.io API and project READMEs, read 2026-12-18. "Recent downloads" is crates.io's 90-day count [O]. **No binary sizes were measured**; the size column is an ordering assumption [A] to be replaced by numbers from spike step S6 ([03](03-capture-encoding-spike-design.md)).

## What AppAssist needs from the stack

From PRD P04/P06 and ARCHITECTURE: send one video track (and later a data channel) from an Android device to a browser; ICE with STUN and TURN (UDP, TCP, and TLS on 443 for restrictive networks); DTLS-SRTP; congestion control or at least bandwidth estimation for P04 adaptive streaming; small enough to embed in a host app; licence compatible with Apache-2.0; actively maintained. Encoding happens outside the stack in every Rust option, via Android `MediaCodec` (ADR-003).

## Matrix

| Option | Licence [O] | Maintenance [O] | Android [O unless marked] | TURN client | Encoders | Binary size [A] | Fit |
|---|---|---|---|---|---|---|---|
| **webrtc-rs** (`webrtc` 0.21.4 on sans-I/O `rtc` 0.21.4) | MIT/Apache-2.0 | Release v0.21.4 2026-12-14; repo pushed 2026-12-14; ~5.2k stars; ~4.7M recent downloads | No platform table found; Android-specific bug reports exist and were fixed (#868 ICE restart after background, closed 2026-08-13; #874 network handover) | UDP and TCP (TCP added v0.21.4); **TLS (`turns:`) not yet**, issue #1005 open since 2026-12-14 | None (bring your own) | Small to medium (pure Rust) | **Primary candidate.** Async Tokio API matches the server stack; built-in TURN. Risks: young rewritten API; TURNS gap |
| **str0m** 0.26.0 | MIT OR Apache-2.0 (crate); GitHub detects MIT | Crate updated 2026-11-22; repo pushed 2026-12-14; ~690 stars; ~1.9M recent downloads | `aarch64-linux-android` **compiled, not tested** (README platform table) | **Not provided**: README says TURN, like NIC enumeration, is outside its scope; the app adds TURN-allocated candidates itself | None | Smallest (sans-I/O, sync) | **Secondary candidate.** Cleanest design, BWE and TWCC included, but AppAssist would write and own a TURN client (UDP/TCP/TLS) |
| **libwebrtc via LiveKit `webrtc-sys` / `libwebrtc` crates** | Crates Apache-2.0; underlying `livekit/libwebrtc` BSD-3-Clause | Both crates 2026-12-17; ~1.2M recent downloads; `webrtc-sdk/webrtc` now redirects to `livekit/libwebrtc` | Android listed as supported in `livekit/rust-sdks` README | Full (libwebrtc) | Full libwebrtc pipeline including platform encoders [A for Android hardware path through these bindings] | Largest (C++ libwebrtc) [A] | **Fallback** if Rust stacks fail interop or quality. Most browser-proven media engine; heavy build and size; Rust is only a wrapper |
| **flutter-webrtc** (`flutter_webrtc` 1.8.0) | MIT | Published 2026-12-14; ~4.5k stars | Android supported (pub.dev platform tag); "based on GoogleWebRTC" | Full (libwebrtc) | Full | Large [A] | Fastest route to a working Flutter demo, but puts transport in Dart/Java and bypasses the Rust core. Use for a comparison baseline in the spike only |
| **GStreamer `webrtcbin` / `webrtcsink`** | Core LGPL-2.1-or-later; `gst-plugins-rs` crates MIT/Apache-2.0/MPL-2.0 (README) | Main development on gitlab.freedesktop.org; GitHub mirror pushed 2026-12-18; `gstreamer-webrtc` crate 0.25.4 (2026-09-21) | GStreamer documents Android builds [A, not re-checked] | Full | Via GStreamer plugins and `androidmedia` [A] | Large [A] | Not recommended: LGPL obligations inside a host app, large footprint, complex build |
| **libdatachannel** + `datachannel` crate 0.16.1 | MPL-2.0 (both) | libdatachannel pushed 2026-12-12 (~2.8k stars); crate updated 2026-07-27, ~23k recent downloads | Not checked | Yes (libjuice) [A] | None | Small to medium (C++) [A] | Viable C++ alternative; MPL-2.0 is file-level copyleft (acceptable with review); Rust binding is thinly used |
| **Pion** (Go) | MIT | Pushed 2026-12-18; ~17k stars | Via gomobile [A] | Yes (`pion/turn`, MIT) | None | Medium plus Go runtime [A] | Mature but abandons Rust-first; two runtimes in the host app |
| **aiortc** (Python) | BSD-3-Clause | Pushed 2026-12-18 | Not suitable for embedding | Yes | Some | n/a | Useful only as a desktop test peer |

## Recommendation [P]

1. Spike both **webrtc-rs** and **str0m** against Chrome and Firefox (spike step S5). Pick webrtc-rs by default if both pass, because AppAssist would otherwise have to write and maintain a TURN client for str0m, and TURN is an MVP requirement (P06, A04).
2. Close the TURNS gap one of three ways, decided after the spike: contribute `turns:` support to webrtc-rs (#1005 is the upstream tracking issue); or offer TURN over TCP on port 443 and document that TLS-intercepting proxies are unsupported; or add a WebSocket-over-TLS media fallback through the AppAssist server (which changes the trust model: the server would see frames; see threat T-I4 in [04](04-threat-model.md)).
3. Keep **LiveKit's libwebrtc bindings** as the documented fallback if both Rust stacks fail browser interoperability, bandwidth adaptation or Android stability gates.
4. Do not use GStreamer (licence and footprint) or Pion (second runtime) for the SDK.

## Open questions the spike must answer

- Release-build `.so` size added per ABI (`arm64-v8a`, `armeabi-v7a`) for each candidate [A until measured].
- Does each stack negotiate H.264 Constrained Baseline and VP8 with Chrome and Firefox (SDP offer/answer from Rust)?
- Does bandwidth estimation react to the A04 network profiles fast enough to keep the bitrate inside the link?
- Behaviour on Android network change (Wi-Fi to mobile) and on app background, given webrtc-rs #868 and #874.
