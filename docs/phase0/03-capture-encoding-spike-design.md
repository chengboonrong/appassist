# 03 Capture and encoding spike design

**Status: design only, awaiting owner authorisation. Nothing here has been run.** All thresholds are proposals [P]; they become gates only when the owner accepts them (decision D7 in [09](09-open-decisions.md)).

Spike code is throwaway: it lives in a separate `spike/` branch, is never merged to `main`, and its results are written to `docs/phase0/spike-results.md` with raw data attached.

## Questions the spike answers

| # | Question | Decides |
|---|---|---|
| Q1 | Can in-process Flutter capture reach 720p-equivalent at ≥10 fps on a low-end device without visible jank? | ADR-001 capture mode |
| Q2 | Can masks be applied to the exact frame being encoded, with zero leaks under navigation, scroll, rotation, keyboard and registration races? | ADR-004, PRD P03 |
| Q3 | Can platform views and textures be detected and blocked every time? | PRD P01/P03 "unsupported surfaces" |
| Q4 | Which hardware encoder path (H.264 or VP8 through `MediaCodec`) works on the reference devices, at what latency? | ADR-003 |
| Q5 | Do webrtc-rs and str0m deliver decodable video to Chrome and Firefox from Android, directly and through TURN? | ADR-002 |
| Q6 | What do the SDK `.so` files add to the APK? | ADR-002, PRD resource targets |
| Q7 | How does paint-command streaming (the remote_app_control approach) compare on bytes and CPU? | Whether to keep video at all (ADR-001 option C) |

## Prerequisites (owner to supply or approve)

1. **Reference devices (decision D5)**: one low-end device (proposal: an Android 11+ phone with 3 to 4 GB RAM and an entry-level SoC, the class assumed to be used in retail and POS handhelds [A, confirm with the pilot partner]) and one mid-range device on Android 14+. Record model, SoC, RAM, Android version, security patch, and whether the renderer is Impeller or Skia.
2. A Linux or macOS host with Chrome stable and Firefox stable, `adb`, Android SDK and NDK, Rust stable with Android targets, Flutter stable. Record every version.
3. A controlled Wi-Fi network whose egress can be shaped with `tc netem` (Linux) for S5 (see [05](05-benchmark-methodology.md)).
4. A local coturn instance on the same LAN for forced-relay tests (no cloud account).
5. Owner approval of the throwaway-dependency list: `flutter_rust_bridge`, `webrtc`, `str0m`, `ndk` (media feature), `flutter_webrtc` (baseline only). Licences are in [01](01-competitor-licence-matrix.md) and [02](02-webrtc-dependency-comparison.md).

## Test app

A Flutter app (no host database, no POS protocol) with these screens, each reachable by a deep link so scripts can drive it through `adb shell am start`:

| Screen | Content | Why |
|---|---|---|
| `static_form` | Labels, a `TextField`, an obscured password field, a registered mask over a card-number widget | Static business UI baseline (P04 metrics) |
| `scroll_list` | 1,000-row `ListView` with an auto-scroll driver | Worst case for frame rate and bitrate |
| `secret_canary` | A 64×64 "canary" pattern (a fixed magenta/green checkerboard with a 4-digit code) inside a registered mask; a second canary inside an *unregistered* `TextField` | Leak detection (Q2, F1 in the audit) |
| `nav_race` | Pushes and pops routes every 100 ms; the canary moves between routes; masks register and unregister on each build | Registration races |
| `platform_view` | An Android WebView and a `Texture` (video) | Q3 |
| `overlay` | A dialog, a dropdown menu and a `SnackBar` over the canary | Overlays inside the app |

External events scripted during runs: rotation (`adb shell settings put system user_rotation`), soft keyboard show/hide, a heads-up notification posted by a helper app, app background and resume, screen lock.

## Capture modes under test

| Mode | Method | Masking point |
|---|---|---|
| A. Root boundary readback | A `RepaintBoundary` wrapping the app root (above `Navigator`, so overlays are included); each tick, after the frame's paint phase, call `toImage(pixelRatio: r)` so the long side is ≤1280 px, then `toByteData(format: rawRgba)` | After readback, before the encoder: fill mask rectangles in the RGBA buffer using geometry captured in the **same** post-frame callback as the `toImage` call |
| B. Composited capture scene | Same as A, but build a separate `ui.Scene` that contains the app's layer plus opaque mask rectangles, and read back that scene | Inside the capture scene, so the masked pixels never exist in the readback buffer; the user's own screen is unaffected |
| C. Paint-command stream (study only) | Record the remote_app_control approach on the same screens, using its published package unchanged | At source, per its README |
| D. MediaProjection | **Excluded**: Android's app screen sharing lets the *user* pick the app; the app cannot force it to be itself, and the projection starts at full-screen size until the user chooses ([Android docs](https://developer.android.com/media/grow/media-projection)). Masks would also have to be applied to pixels after the system composited them. It cannot meet P01 or P03 as written. | n/a |

The capture tick is driven by `SchedulerBinding.addPostFrameCallback` and throttled to the target rate; if the previous capture has not finished, the tick is skipped (bounded queue of 1, PRD P04).

## Fail-closed rules implemented in the spike (from ADR-004)

A frame is **dropped** and replaced by a "privacy hold" placeholder frame if any of these is true:

1. A registered mask's render object is not attached, not laid out, or has a non-invertible or non-axis-aligned transform (rotation, skew, 3D).
2. The layer tree inside the boundary contains a `PlatformViewLayer` or `TextureLayer` whose bounds cannot be computed. (If bounds are known, the region is masked and the frame proceeds.)
3. The mask registry's revision changed between geometry collection and readback completion.
4. Orientation or boundary size changed between geometry collection and readback completion.
5. Any exception in the mask path.

Masks are expanded by 2 logical pixels on each side to absorb anti-aliasing and rounding.

## Steps

**S0. Environment record (0.5 day).** Write the device and toolchain table. Disable battery optimisation for the test app, set screen brightness to a fixed value, set screen timeout to 30 min, charge to 80 to 90 %, let the device cool to within 2 °C of room temperature (`dumpsys battery` temperature).

**S1. Baseline (0.5 day).** Run each screen for 5 min with the SDK absent. Record `FrameTiming` (build, raster), CPU, PSS, temperature, as in [05](05-benchmark-methodology.md).

**S2. Capture cost, modes A and B (2 days).** For each screen and each mode, at 10 and 15 fps target, long side 1280 px: 5 min per run, 3 runs. Record per-frame: time from tick to RGBA buffer ready (`Stopwatch` in Dart), bytes copied, UI and raster thread times, dropped ticks. No encoding yet.

**S3. Masking correctness (2 days).** Feed mode A/B buffers through the mask path into a lossless dump (PNG every frame to device storage, then `adb pull`). Run `secret_canary`, `nav_race` and `overlay` for 10,000 frames each, plus 50 rotations, 50 keyboard toggles, 50 notifications. Detect canaries on the host with a template match (normalised cross-correlation ≥0.8 on the checkerboard) on **every dumped frame**. Repeat after S4 on **decoded** frames (from the browser), because PLAN A02 says to inspect decoded frames, not previews.

**S4. Encoding (2 days).** Rust, through the `ndk` crate's `MediaCodec` bindings [A: confirm the binding covers the needed calls; fallback is JNI from Kotlin]. Two input paths: (a) ByteBuffer input with RGBA→NV12/I420 conversion in Rust; (b) Surface input, drawing the masked buffer to the encoder's input surface. Codecs: H.264 Constrained Baseline and VP8, whichever the device advertises (`MediaCodecList`). Settings: CBR or VBR at 300 kbps, keyframe every 2 s, low-latency flag where the device supports it. Record encoder availability, per-frame encode latency, achieved bitrate, encoder errors.

**S5. Transport to browser (3 days).** One sender each with webrtc-rs and str0m, one receiver page in Chrome and Firefox using standard `RTCPeerConnection`, a minimal local signaling script (no auth; spike only). Cases: direct on LAN; forced relay (browser `iceTransportPolicy: "relay"`) through local coturn over UDP and TCP; network profiles from PLAN A04 (50/150 ms RTT, 1 %/5 % loss, 256/512 kbps). Record: connects (yes/no), time to first decoded frame, `getStats()` (framesDecoded, framesDropped, jitter, packetsLost, bitrate), glass-to-glass latency per [05](05-benchmark-methodology.md). Run `flutter_webrtc` once as a reference sender.

**S6. Size (0.5 day).** Release build, `arm64-v8a` and `armeabi-v7a`. Report APK and per-ABI `.so` size deltas against the empty Flutter app, for: Rust core plus webrtc-rs; Rust core plus str0m; `flutter_webrtc` reference.

**S7. Paint-command comparison (1 day).** Run the remote_app_control example against `static_form` and `scroll_list`; record bytes per second on the wire and device CPU. Study only; no code copied without its MIT notice.

**S8. Write-up (1 day).** Results table per question, raw CSVs, the decision each result implies, and every deviation from this plan.

Total: 12.5 to 15 working days for one engineer [P].

## Pass/fail thresholds [P]

"Low-end" means the low-end reference device. Medians and percentiles are over all frames of all 3 runs.

| # | Metric | Pass | Fail action |
|---|---|---|---|
| T1 | Capture-to-buffer time, mode A or B, `static_form`, long side 1280 | p95 ≤ 40 ms on low-end | Try long side 960; if still failing, ADR-001 picks option C or revises P04 down |
| T2 | Delivered capture rate, `static_form` | Median ≥ 10 fps, p10 ≥ 8 fps | As T1 |
| T3 | Host app jank, `scroll_list`, capture on vs baseline | Increase in frames over 16.7 ms build+raster ≤ 2 percentage points | Lower rate during scroll; or option C |
| T4 | Canary leaks, all masking runs, dumped and decoded frames | **0** frames with a detected canary (registered or unregistered) | **Blocking.** P03 cannot ship until 0; escalate to owner |
| T5 | Platform view and texture blocking | 100 % of frames with a platform view present show a solid block over it, or are dropped | Blocking for P01/P03 |
| T6 | Foreign content (notifications, IME, system dialogs, other apps) | **0** frames containing foreign pixels (checked by a marker colour in the helper notification and by manual review of 100 sampled frames) | Blocking for P01 |
| T7 | Hardware encoder availability | At least one of H.264 or VP8 hardware encoder works on every reference device | Decide on software fallback (ADR-003) or narrow the device list |
| T8 | Encode latency | p95 ≤ 30 ms per frame on low-end | Lower resolution or rate |
| T9 | Browser interop | Chrome and Firefox decode video from the chosen stack, directly and via forced TURN over UDP and TCP | Fall back to libwebrtc bindings (ADR-002) |
| T10 | Glass-to-glass latency, 50 ms RTT, `static_form` | p95 < 350 ms (PRD metric) | Record and revise the target with the owner |
| T11 | Bitrate, `static_form` | Median 100 to 500 kbps (PRD metric) | Record; revise per scenario |
| T12 | Native size added | ≤ 8 MiB per ABI for Rust core + chosen stack | Record and decide (D5); compare with `flutter_webrtc` |
| T13 | Masking under drop rules | Privacy-hold frames ≤ 5 % of frames during `nav_race` | If higher, fail-closed is correct but unusable; redesign mask timing |

A spike passes overall if T4, T5, T6 and T9 pass and no more than two of the rest fail by less than 25 %. Anything else goes back to the owner with the data and a scope proposal.

## What the spike does not prove

It does not prove security (no auth, no hardened signaling), battery life over 30 min, long-session stability, or behaviour on devices outside the reference set. Those belong to Phase 2 to 4 gates ([07](07-acceptance-gates.md)).
