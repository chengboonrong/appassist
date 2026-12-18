# Phase 0 spike results

**Status: partial run, 2026-12-18. No threshold was measured on an Android reference device. Gate G0 is not reached.**

The owner authorised the spike as designed in [03](03-capture-encoding-spike-design.md) (decision D11). A Claude agent ran it on one Mac. No Android phone was connected, the owner chose not to connect one, and the Android emulator would not boot on this Mac (see [Deviations](#deviations-from-the-design)). Every Android measurement is therefore **NOT RUN**. Work that could run without Android was run and is reported below, and each item names the platform it ran on. Desktop and host numbers are **not representative** of the reference devices and do not count as passes: [05](05-benchmark-methodology.md) principle 6 allows a pass only on a named reference device with that protocol.

Spike code, scripts, raw CSVs and logs are on the throwaway branch [`spike/phase0`](https://github.com/chengboonrong/appassist/tree/spike/phase0/spike), which is never merged. Evidence links point to commit [`95614f5`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike). Raw frame images (about 116,000 PNG files, dumped and browser-decoded) are not committed. The detector output for every frame is committed instead, with one sample image per run.

## Pass/fail against T1 to T13

"Android" is the measurement the threshold asks for. "Measured here" is what this run measured instead, and on what. Medians and percentiles use the nearest-rank method over all measured frames (or 1-second buckets) of all runs in the group.

| # | Threshold | Android reference devices | Measured here (not representative) | Result |
|---|---|---|---|---|
| T1 | Capture-to-buffer p95 ≤ 40 ms, `static_form`, long side 1280, low-end | NOT RUN: no device | macOS desktop (M1 Max, Skia), 577×1280 RGBA, 3 × 60 s: mode A p95 **18.12 ms** at 10 fps and 15.57 ms at 15 fps; mode B p95 **17.97 ms** at 10 fps and 15.13 ms at 15 fps ([summary](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/desktop_perf/summary_desktop.csv), [stages](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/desktop_perf/stage_breakdown.txt)) | **NOT RUN** |
| T2 | Delivered rate median ≥ 10 fps, p10 ≥ 8 fps, `static_form` | NOT RUN: no device | Desktop, 10 fps target: median 10, p10 10 (modes A and B); 15 fps target: median 15, p10 15; 177 one-second buckets per group ([summary](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/desktop_perf/summary_desktop.csv)) | **NOT RUN** |
| T3 | Jank increase ≤ 2 points, `scroll_list`, capture on vs baseline | NOT RUN: no device | Desktop, share of frames with build+raster > 16.7 ms: baseline 0.02 % of 13,460 frames; capture on 0.00 % to 0.01 % of about 13,470 frames (A and B, 10 and 15 fps) ([summary](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/desktop_perf/summary_desktop.csv)) | **NOT RUN** |
| T4 | 0 canary frames, dumped and decoded | NOT RUN: no device | Desktop dumped frames: **0 detections in 63,174** frames over 6 runs (3 scenarios × modes A and B, Skia) and **0 in 18,630** on Impeller; Chrome-decoded frames (mode B, first 10,000 dumped frames per scenario, libx264, not `MediaCodec`): **0 in 30,169**. In every unmasked positive control the detector flagged 236 to 333 of about 333 frames by NCC and 312 to 333 by colour ([summary](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/mask_summary.csv), [table](#q2-masking-correctness-t4-t13)) | **NOT RUN** |
| T5 | 100 % of platform-view frames blocked or dropped | NOT RUN: the platform-view screen uses an Android `WebView` and `Texture`, which need Android | Nothing measured | **NOT RUN** |
| T6 | 0 foreign-content frames (notifications, IME, system dialogs) | NOT RUN: these events are Android system UI | Nothing measured | **NOT RUN** |
| T7 | H.264 or VP8 hardware encoder works on every reference device | NOT RUN: no device | The `MediaCodec` encoder path (`ndk` 0.9 bindings, ByteBuffer input, RGBA→NV12 in Rust) **compiles** for `arm64-v8a` and `armeabi-v7a` but was **never executed** ([code](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/native/src/enc.rs), [build logs](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/s6/)) | **NOT RUN** |
| T8 | Encode p95 ≤ 30 ms, low-end | NOT RUN: no device | Nothing measured | **NOT RUN** |
| T9 | Chrome and Firefox decode from the chosen stack, direct and via forced TURN over UDP and TCP | NOT RUN from Android | macOS host senders streaming pre-encoded synthetic video, local coturn 4.19.2: **24 of 24** runs connected and decoded (webrtc-rs and str0m × H.264 and VP8 × Chrome 159 and Firefox 162 × direct, TURN/UDP, TURN/TCP); 195 to 207 frames decoded per 20 s run, 0 packets lost, 0 frames dropped; relay runs confirmed by the selected candidate pair (`relay`, relay protocol udp or tcp) ([summary](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/t9/summary_t9.csv), [aggregate](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/t9/t9_aggregate.txt)) | **NOT RUN on Android**; host-only interop observed |
| T10 | Glass-to-glass p95 < 350 ms at 50 ms RTT | NOT RUN: no device, no ≥ 120 fps camera, no network shaping | Nothing measured | **NOT RUN** |
| T11 | Bitrate median 100 to 500 kbps, `static_form` | NOT RUN: no `MediaCodec` output to measure | Only the transport rate of a pre-encoded 300 kbps test stream was seen (median 306.1 kbps received, range 284.3 to 307.7), which says nothing about what the device encoder produces | **NOT RUN** |
| T12 | Native size ≤ 8 MiB per ABI, Rust core + chosen stack | Build measurement; no device needed | Release `.so` (LTO, stripped, opt-level 3) inside a release split APK: core + webrtc-rs **5,369,600 B (5.12 MiB) arm64-v8a**, 3,529,468 B (3.37 MiB) armeabi-v7a; core + str0m 5,478,848 B (5.23 MiB) and 3,545,212 B (3.38 MiB). APK delta vs empty Flutter app: 5.13 / 3.38 MiB (webrtc-rs), 5.23 / 3.39 MiB (str0m); `flutter_webrtc` 1.8.0 reference: 12.15 / 6.87 MiB ([so sizes](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/s6/so_sizes.csv), [APK deltas](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/s6/apk_delta.csv)) | **Measured, under the limit** (5.12 MiB with webrtc-rs; 5.23 MiB with str0m). Not counted as a gate pass: ADR-002 has not chosen the stack yet, and the encoder and transport code in the `.so` has never run on a device |
| T13 | Privacy-hold frames ≤ 5 % during `nav_race` | NOT RUN: no device | Desktop, 15 fps, about 10,450 measured frames per mode: mode A **35 of 10,455 (0.33 %)**, mode B **34 of 10,455 (0.33 %)**, all from fail-closed rule 3 (mask registry changed during capture); Impeller: 0 of 3,030 per mode ([summary](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/mask_summary.csv)) | **NOT RUN** |

**Overall rule** ("passes if T4, T5, T6 and T9 pass and no more than two of the rest fail by less than 25 %"): **cannot be evaluated**. T5 and T6 were not run at all; T4 and T9 were not run from Android.

## Gates reached

| Gate | Status | Why |
|---|---|---|
| G0.1 Owner decisions D1 to D12 recorded | Met on `main` before this run (PR #2), not by this spike | `09-open-decisions.md` |
| G0.2 Spike run on both reference devices; T4, T5, T6, T9 pass | **Not reached** | No reference device; T5 and T6 not run; T4 and T9 not run on Android |
| G0.3 ADR-001 to ADR-004 accepted or revised from spike data | **Not reached** | The deciding data (T1 to T8 and T13 on the low-end device) does not exist yet. See [ADR recommendations](#adr-recommendations) |
| G0.4 Privacy review started, masking inventory | Outside the spike | |
| G1 to G4 | Not started | Phase 1 and later |

No hard blocker for the design was found. App-only capture and masking before encode both worked on desktop Flutter in modes A and B, and both Rust WebRTC stacks interoperated with both browsers. A hard blocker can still appear on Android: Impeller on a low-end GPU, platform views, or `MediaCodec` behaviour.

## What was run, and where

| Item | Value |
|---|---|
| Host | Apple M1 Max, 64 GB RAM, macOS 27.3 (build 26C62). The app window was on an external 1920×1080 display, which delivered about 75 frames per second (13,460 frames in 180 s of `scroll_list`) |
| Flutter | 3.38.3 stable, Dart 3.10.1, engine 8bf2090718. macOS desktop target, **profile** build. Renderer: **Skia**, the macOS default in 3.38.3 according to the Flutter source (`FlutterDartProject.mm` enables Impeller only when the `FLTEnableImpeller` Info.plist key is set); the Skia runs' logs do not contain the Impeller banner. A copy of the same build with `FLTEnableImpeller=true` was used for the Impeller masking runs |
| App window | 412 × 915 logical px, a phone-like size set in [`MainFlutterWindow.swift`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/app/macos/Runner/MainFlutterWindow.swift). Capture pixel ratio 1280 / 915 ≈ 1.399 gives **577 × 1280** RGBA frames (the `w`, `h` columns of every `capture.csv`) |
| Rust | rustc 1.100.0, cargo-ndk 4.1.2, NDK 28.2.13676358, Android API level 28 for the `.so` builds; webrtc 0.21.4 / rtc 0.21.4 (ring crypto, the default), str0m 0.26.0 (rust-crypto feature), ndk 0.9.0, png 0.18.1 |
| Browsers | Chrome 159.0.8154.112 and Firefox 162.0.1, both headless with fresh profiles, default ICE settings (mDNS host-candidate hiding left on) |
| TURN | coturn 4.19.2 on the Mac's LAN address, port 3478, UDP and TCP listeners, long-term credentials, no TLS ([config](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/env/turnserver.conf)) |
| Media for T9 | ffmpeg 8.1 `testsrc2`, 576×1280 at 10 fps, 20 s, looped: libx264 Constrained Baseline 300 kbps CBR, GOP 2 s, no B-frames; libvpx VP8 300 kbps realtime |
| Detector | Python 3.14.6, OpenCV 5.1.0, NumPy 2.5.5 |

Full record: [env.txt](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/env/env.txt).

### Spike code (on `spike/phase0`)

- [`spike/app/lib/main.dart`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/app/lib/main.dart): the test app with the six screens from [03](03-capture-encoding-spike-design.md) (`platform_view` is Android-only); capture modes A (root `RepaintBoundary.toImage` + mask fill in the RGBA buffer) and B (a separate `SceneBuilder` scene with the app layer plus opaque mask rectangles, read back with `Scene.toImage`); the capture tick (`Timer` at the target rate → `addPostFrameCallback`, skipped while the previous capture is busy); the mask registry (`Mask` widget, revision counter); default-deny masking of every `RenderEditable`, `PlatformViewRenderBox` and `TextureBox`; masks inflated by 2 logical px; all five fail-closed rules from ADR-004 (a held frame is replaced by a solid grey placeholder).
- [`spike/native`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/native/src/): Rust `cdylib` with a C ABI frame sink (queue of 1, replace-oldest), lossless PNG dump of the exact buffer handed to the encoder, the Android `MediaCodec` encoder (compiled only), and the webrtc-rs and str0m senders.
- [`spike/host`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/host/): signaling server, browser receiver page (standard `RTCPeerConnection`, `getStats()` every second), run scripts, canary detector and analysis scripts.

## Results by question

### Q1 Capture cost (T1 to T3), macOS desktop only

| Group (3 runs × 60 s after 10 s warm-up) | Frames | Capture ms median / p95 | Rate median / p10 (fps) | Jank % (build+raster > 16.7 ms) |
|---|---|---|---|---|
| `static_form`, mode A, 10 fps | 1,790 | 13.62 / 18.12 | 10 / 10 | 0.00 |
| `static_form`, mode A, 15 fps | 2,719 | 11.41 / 15.57 | 15 / 15 | 0.00 |
| `static_form`, mode B, 10 fps | 1,800 | 13.85 / 17.97 | 10 / 10 | 0.00 |
| `static_form`, mode B, 15 fps | 2,727 | 11.29 / 15.13 | 15 / 15 | 0.00 |
| `scroll_list`, baseline (no capture) | n/a | n/a | n/a | 0.02 (13,460 UI frames) |
| `scroll_list`, mode A, 10 / 15 fps | 1,800 / 2,727 | 11.04 / 17.00; 9.70 / 13.07 | 10 / 10; 15 / 15 | 0.01; 0.00 |
| `scroll_list`, mode B, 10 / 15 fps | 1,800 / 2,727 | 12.24 / 17.61; 9.75 / 12.91 | 10 / 10; 15 / 15 | 0.01; 0.01 |

"Capture ms" runs from the post-frame callback to the masked RGBA buffer being handed to the native sink. Most of it is `toImage` (median 8.8 to 12.4 ms, which includes waiting for the raster thread); `toByteData` has a median of 0.6 to 1.3 ms, and copy plus mask fill 0.2 to 0.4 ms ([stage breakdown](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/desktop_perf/stage_breakdown.txt)). Mode B costs the same as mode A here. Over the 12 `static_form` capture runs, 12 ticks were skipped because the previous capture was still busy. The `static_form` baseline produces no frames when nothing changes, so it has no jank figure. **These numbers come from an M1 Max and say nothing about T1 to T3 on a low-end phone.**

### Q2 Masking correctness (T4, T13)

Each run dumped every frame handed to the encoder as a lossless PNG (the sink queue never replaced a frame in these runs). The host detector then ran on every frame. It reports a **leak** when normalised cross-correlation (`cv2.TM_CCOEFF_NORMED`) with either canary template is ≥ 0.8, as the design specifies. The templates are the registered checkerboard canary (89 × 89 px) and the unregistered `TextField` canary (196 × 58 px), both cropped from an unmasked frame. As a second, independent check, it reports a **suspect** when a frame holds ≥ 30 magenta and ≥ 30 green canary-coloured pixels. This catches canaries that are scaled mid-transition, which a fixed-scale template misses.

| Scenario | Renderer, mode | Frames scanned | NCC ≥ 0.8 | Colour suspects | Privacy holds (measured frames) |
|---|---|---|---|---|---|
| `secret_canary` | Skia, A / B | 10,526 / 10,529 | **0 / 0** | 0 / 0 | 0 / 0 (10,451 / 10,454) |
| `nav_race` | Skia, A / B | 10,530 / 10,530 | **0 / 0** | 0 / 0 | 35 / 34 (10,455 / 10,455) |
| `overlay` | Skia, A / B | 10,529 / 10,530 | **0 / 0** | 0 / 0 | 5 / 1 (10,454 / 10,455) |
| all three | Impeller, A and B | 3,105 per run, 18,630 total | **0** | 0 | 0 (3,030 per run) |
| all three, decoded in Chrome | Skia, B → libx264 300 kbps → webrtc-rs | 10,060 / 10,054 / 10,055 | **0** | 0 | n/a |
| Positive controls (masks off), dumped | Skia and Impeller, A and B | 332 or 333 per run, 12 runs | 236 to 333 per run | 312 to 333 per run | |
| Positive control, decoded | Skia, B, `secret_canary` | 385 | 384 | 384 | |

"Frames scanned" counts every dumped frame, including the 5 s warm-up. The sink never replaced a frame (`replaced=0` in every `sink.csv`), so every captured frame was dumped. Controls on `overlay` score lower on NCC because dialogs and menus cover or dim the canary in some frames; the colour check still flags them. The decoded check covers mode B on Skia only, using the first 10,000 of the about 10,530 dumped frames per scenario. Chrome reported 10,060 to 10,067 frames decoded per run and the canvas capture saved 10,054 to 10,060, so 6 to 12 decoded frames per run were not scanned. Each decoded run streamed 10,000 source frames; the 54 to 60 extra decoded frames per run are repeats, because the sender loops the source for its last few seconds. In the decoded runs, Chrome reported 0 frames dropped and 0 packets lost. Per-frame scores are in each run's `scan.csv` ([summary](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/mask_summary.csv), [Skia](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/desktop_mask/skia/), [Impeller](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/desktop_mask/impeller/), [decoded](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/decoded/)). Impeller was confirmed active in those runs: each `stdout.log` contains "Using the Impeller rendering backend (Metal)".

T13 counts privacy-hold frames in `nav_race`, where routes push and pop every 100 ms and masks re-register on every build (every 30 ms on the pushed page). Over about 10,455 measured frames per mode on Skia, 0.33 % of frames were held (35 in mode A, 34 in mode B), well under the 5 % limit; on Impeller, none of 3,030 per mode. Every hold came from rule 3. The 20 s Skia positive controls held 5.6 to 6.3 % of `nav_race` frames: short runs are dominated by start-up, when captures are slow and span more frames. That start-up sensitivity is the reason to measure T13 on the low-end device.

Events that the design scripts on Android (rotation, soft keyboard, heads-up notifications, background and resume, screen lock) were **not run**: they have no desktop equivalent.

### Q3 Platform views and textures (T5)

NOT RUN. The `platform_view` screen (an Android `WebView` through `AndroidView` and a `Texture`) needs Android. The detection code (default-deny on `PlatformViewRenderBox` and `TextureBox`, and a hold if their bounds cannot be computed) is in the app but has not been exercised.

### Q4 Hardware encoder (T7, T8)

NOT RUN. The encoder module compiles for both ABIs against the `ndk` crate's `MediaCodec` bindings. That answers one assumption in the design: the binding covers `configure`, `start`, `dequeue_input_buffer`, `queue_input_buffer`, `dequeue_output_buffer`, `release_output_buffer` and `create_input_surface`, so a JNI fallback is not needed for the calls used. Whether a device's encoder accepts the format and meets latency is unknown. Input path (b), Surface input, was not written.

### Q5 WebRTC interop (T9), macOS host senders

| Stack | Browser | Codec | Direct | TURN/UDP | TURN/TCP |
|---|---|---|---|---|---|
| webrtc-rs 0.21.4 | Chrome 159 | H.264 / VP8 | pass / pass | pass / pass | pass / pass |
| webrtc-rs 0.21.4 | Firefox 162 | H.264 / VP8 | pass / pass | pass / pass | pass / pass |
| str0m 0.26.0 | Chrome 159 | H.264 / VP8 | pass / pass | pass / pass | pass / pass |
| str0m 0.26.0 | Firefox 162 | H.264 / VP8 | pass / pass | pass / pass | pass / pass |

"Pass" here means: the connection reached `connected`, frames decoded (195 to 207 per 20 s at 10 fps), and on relay runs the selected local candidate was `relay` with the requested relay protocol. Across all 24 runs, 0 packets were lost and 0 frames dropped. Time from applying the answer to the first decoded frame: median 69 ms direct and 220 to 246 ms via TURN, maximum 324 ms. coturn logged 24 successful allocations ([turn.log](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/t9/turn.log)). The browser was the offerer, and the sender answered with host candidates only, so all relaying was on the browser side. **The webrtc-rs TURN client (device-side relay) was not exercised.** One trial run before the matrix (str0m → Firefox, VP8) showed 59 dropped frames, caused by the test sender bursting its queued frames on connect. Pacing was fixed before the matrix; the trial log is kept ([trial](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/t9/t9_s0m_vp8_firefox_direct_180627.jsonl)).

### Q6 Native size (T12)

See the T12 row. The two Rust stacks are within 0.10 MiB (109,248 B) of each other on arm64-v8a. The Rust core alone (frame sink, PNG dump, `MediaCodec` encoder) is 0.51 MiB arm64-v8a, 0.35 MiB armeabi-v7a. `flutter_webrtc` 1.8.0 adds `libjingle_peerconnection_so.so` of 12,328,304 B on arm64-v8a, which is 2.3 times the Rust stack.

### Q7 Paint-command comparison (S7)

NOT RUN. The design runs the remote_app_control example on the device and measures device CPU, which needs Android.

## Findings to act on

1. **Odd frame widths.** A long side of 1280 on a 412 × 915 logical layout gives 577 × 1280. H.264 and most `MediaCodec` encoders need even dimensions; the decoded-frame run had to pad to 578. The SDK should choose a pixel ratio that gives even width and height, or crop one pixel.
2. **Mode B relies on protected framework APIs.** The composited capture scene calls `OffsetLayer.addToScene`, `ContainerLayer.updateSubtreeNeedsAddToScene` and `RenderObject.layer`, which are `@protected` (one is also `@visibleForTesting`). They work in Flutter 3.38.3 under Skia and Impeller on macOS but can change without notice. Mode A uses only public API (`RenderRepaintBoundary.toImage`).
3. **The revision rule causes most holds.** All holds in this run came from rule 3 (hold reason `revision`). In mode A the scene is built when `toImage` is called, so its pixels match the geometry collected just before; a registry change after that point cannot desynchronise them. On a slow device, where captures span more frames, the hold rate will rise. Measure T13 on the low-end device before relaxing anything, and keep the rule until then.
4. **Senders must not burst on connect.** The one trial-run failure (above) was a burst of queued frames at connection time. The SDK's queue of one avoids this, but the transport should also drop, not queue, frames produced before the peer connects.
5. **TURN is browser-side only in this data.** Decision D12 picks TURN over TCP on port 443. The spike tested TCP on 3478, without TLS and without the device using TURN itself.
6. **The Android emulator does not run on macOS 27.3** with emulator 37.2.12 or 37.3.10 ("hvf is not enabled", then hang or exit). Hypervisor.framework itself works. Any plan that relies on emulators for functional tests on this Mac needs another host or a fix.

## ADR recommendations

- **ADR-002 (transport): keep webrtc-rs as primary and str0m as the alternative, unchanged; leave the ADR Proposed.** Both stacks passed every host interop case, and their sizes match. webrtc-rs has a built-in TURN client, which matters for D12 (TURN over TCP 443) and for devices that cannot take direct paths; str0m would need one written. Acceptance needs T9 from Android senders through TURN, and the Android network-change cases (webrtc-rs #868, #874) on a reference device.
- **ADR-001 (capture): no change; leave Proposed.** Both modes captured app-only content with zero canary leaks on desktop (Skia and Impeller), at the same cost. The ADR prefers mode B. This run adds one argument against it (finding 2, protected APIs) and one for it (masked pixels never exist in the readback buffer). Decide between A and B with T1 to T3 and T13 on the low-end device. If B is chosen, pin the Flutter version and add a test that fails when those APIs change.
- **ADR-003 (codec): no data; leave Proposed.** T7 and T8 need devices. The `ndk` binding is enough for path (a).
- **ADR-004 (masking): implemented as written, and it held on desktop; leave Proposed.** Default-deny on `RenderEditable` masked the unregistered `TextField` canary in every scanned frame. T5 and T6 are untested, and they are the blocking ones.

## Not tested, and why

| Item | Why |
|---|---|
| Everything on Android: S0, S1, S2, S3, S4, S5 from the device, S7; T1 to T8, T10, T11, T13 on Android | No device connected (the owner declined to connect one), and the emulator does not boot on macOS 27.3 |
| S3 events: rotation, keyboard, notifications, background/resume, lock | Android system events; no desktop equivalent |
| T5 platform views and textures | Android `WebView` and `Texture` |
| T6 foreign content | Android system UI |
| Network profiles N1 to N5 (S5) | Needs `tc netem` on Linux or dummynet on macOS; dummynet needs `sudo`, which was not available, and there is no Linux host |
| T10 glass-to-glass, Method 1 and Method 2 | No device, no ≥ 120 fps camera; no live encoder on the host |
| webrtc-rs TURN client on the sending side | The browser did all relaying in this setup |
| `flutter_webrtc` as a reference sender | Needs Android; only its size was measured |
| Decoded-frame check in Firefox | Run in Chrome only, to keep the run time down |
| S2 run length | 60 s measured after 10 s warm-up, not 5 min after 60 s (desktop numbers are indicative only) |
| Battery, thermal, PSS, CPU (05 methodology) | Device metrics |

## Measurements that still need real hardware

On **both** a low-end device (3 to 4 GB RAM, entry-level SoC, Android 11+) and a mid-range device (Android 14+), per D5, with the S0 environment record (model, SoC, RAM, Android version, security patch, renderer):

1. S1 baseline: `FrameTiming`, CPU, PSS, temperature per screen.
2. T1, T2: capture-to-buffer time and delivered rate, modes A and B, 10 and 15 fps, long side 1280 (and 960 if T1 fails). **Low-end decides.**
3. T3: `scroll_list` jank, capture on vs baseline.
4. T4: 10,000 frames per scenario (`secret_canary`, `nav_race`, `overlay`), dumped and browser-decoded, plus 50 rotations, 50 keyboard toggles and 50 notifications; under Impeller, the Android default.
5. T5: `platform_view` screen (WebView and Texture).
6. T6: helper-app notification with a marker colour, IME, system dialogs, other apps; 100 sampled frames reviewed by hand.
7. T7, T8: `MediaCodec` availability per device (H.264 Constrained Baseline, VP8), encode latency, both input paths.
8. T9 from the device: webrtc-rs and str0m senders on Android, direct and forced TURN over UDP and TCP (and TCP 443 per D12), Chrome and Firefox; network profiles N1 to N3 (and N4, N5 for G3.3) through a Linux shaping host.
9. T10: glass-to-glass Method 1 (camera ≥ 120 fps, 200 samples) at 50 ms RTT.
10. T11: `static_form` bitrate from the device encoder.
11. T13: privacy-hold share in `nav_race`.
12. S7: remote_app_control comparison (bytes per second, device CPU).
13. `flutter_webrtc` reference sender once.

## Deviations from the design

1. **No Android target.** `adb devices` was empty and the owner declined to connect a phone. The Android emulator was tried as the fallback. Emulator 37.2.12 and then 37.3.10 (updated by this run) printed `hvf is not enabled on this aarch64 host` on macOS 27.3 and hung or exited before `adb` saw the device. This happened on a new AVD (`appassist_spike`, Android 36.1 arm64) and on an existing one (Android 37.0). Hangs and exits were seen by the polling loop (no `adb` device after 8 minutes; the process gone after 150 s), not recorded by the emulator, whose logs stop at "performing a full startup". A test program calling `hv_vm_create` returned 0, so Hypervisor.framework works ([logs](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/env/)). Side effects on this Mac: the emulator package was updated to 37.3.10, and Firefox and coturn were installed with Homebrew. The emulator crash-report preference was set to "never" during the attempts (an "ask" dialog was blocking start-up) and then restored to "ask". The test AVD was deleted.
2. Capture and masking (S2, S3) ran in a **Flutter macOS desktop** build of the same test app, under Skia (the default there) and, for S3 only, Impeller. Android uses Impeller by default.
3. S2 runs were 60 s measured after a 10 s warm-up, 3 runs per group, instead of 5 min after 60 s.
4. S3 ran at 15 fps with about 10,500 frames per scenario and mode on Skia, and about 3,000 per scenario and mode on Impeller.
5. S4 encoding was not executed. For the decoded-frame check, dumped frames were encoded on the host with libx264 at 300 kbps instead of `MediaCodec`, then streamed with webrtc-rs to Chrome and captured from a `<canvas>` after decoding.
6. S5 senders ran on the macOS host from pre-encoded synthetic files, not from Android. The browser was always the offerer, gathered candidates for up to 3 s (non-trickle), and did all TURN relaying. One run per case.
7. Network profiles N1 to N5 were not applied (no `sudo` for dummynet, no Linux host).
8. NCC templates were cropped from an unmasked frame of the same app, not generated synthetically, and a colour-count check was added.
9. str0m was built with its `rust-crypto` feature instead of the default `aws-lc-rs`, to avoid a C toolchain in the Android cross-compile. webrtc-rs used its default (`ring`). This affects T12 sizes.
10. The `platform_view` screen's Android side (WebView factory, texture producer) was not written, because it could not be run.
11. Glass-to-glass instrumentation was not built (no device, no live encoder).

## Evidence index

All paths are under [`spike/`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike) on commit `95614f5` of `spike/phase0`.

| What | Where |
|---|---|
| Environment record, emulator logs (37.2.12 and 37.3.10), SDK update log, Homebrew install log, `hv_vm_create` test and output, coturn config | [`results/env/`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/env/) |
| S2 per-run CSVs (`capture.csv` per frame, `timing.csv` per UI frame, `sink.csv`, `summary.json`, `config.json`), group summary, stage breakdown | [`results/desktop_perf/`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/desktop_perf/) |
| S3 per-run `capture.csv`, `sink.csv`, `summary.json`, `stdout.log`, detector output for every frame (`scan.csv`) and one sample frame; positive controls; Impeller runs; `scan_index.txt`; the NCC templates and their source frame | [`results/desktop_mask/`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/desktop_mask/) |
| Decoded-frame runs: sender and browser logs, browser `getStats()` log, detector output for every frame (`scan.csv`), one sample frame | [`results/decoded/`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/decoded/) |
| S5 / T9: one JSON-lines log per run (browser `getStats()` every second), sender and browser logs, matrix index, summary, aggregate, coturn log | [`results/t9/`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/t9/) |
| S6 / T12: `.so` sizes, APK sizes and deltas, cross-compile logs, script | [`results/s6/`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/results/s6/) |
| Commands | [`host/desktop_runs.sh`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/host/desktop_runs.sh) (S2, S3), [`host/one.sh`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/host/one.sh) and [`host/matrix.sh`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/host/matrix.sh) (T9), [`host/decoded_run.sh`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/host/decoded_run.sh), [`host/s6_size.sh`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/host/s6_size.sh), [`host/detect.py`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/host/detect.py), [`host/analyze.py`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/host/analyze.py), [`host/t9_aggregate.py`](https://github.com/chengboonrong/appassist/tree/95614f57903a58a54c234d8950a91968930d03bd/spike/host/t9_aggregate.py) |
