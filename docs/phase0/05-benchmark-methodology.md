# 05 Benchmark methodology

Purpose: make every PRD success metric and PLAN A04/A05 measurable and repeatable. **No benchmark has been run.** Tool commands are standard Android and Flutter tooling; exact output formats vary by Android version, so the harness must record the Android version and parse defensively [A].

## Principles

1. Always compare against a **baseline**: the same app build with the SDK compiled out. Report three conditions: baseline, SDK initialised and idle, SDK in an active session.
2. Fixed conditions: device charged to 80 to 90 %, unplugged for battery runs (plugged with charging disabled where the device supports it, otherwise unplugged), fixed brightness, airplane mode plus Wi-Fi only, screen timeout 30 min, device cooled to within 2 °C of room temperature before each run, room temperature recorded.
3. Each run: 60 s warm-up discarded, then the measured window. 3 runs per condition minimum; 5 for any metric whose run-to-run spread exceeds 10 %.
4. Report median and p95 (and p10 for frame rate), with all raw data committed as CSV.
5. Name the device, Android version, security patch, Flutter version, renderer (Impeller or Skia), app build hash and SDK build hash in every report.
6. A benchmark result is "pass" only if it was run on a named reference device with this protocol. Emulators are for functional tests only.

## Metrics and how to measure them

| Metric (PRD/PLAN) | Definition | How |
|---|---|---|
| Idle incremental CPU, "<1 percentage point of total device capacity" | `(cpu_time_sdk_idle − cpu_time_baseline) / (wall_time × online_cores) × 100`, where `cpu_time` is the host process utime+stime over the window | Sample `/proc/<pid>/stat` (fields 14 and 15, in clock ticks) at start and end of a 10-min window via `adb shell`; cores from `/sys/devices/system/cpu/online` |
| Active CPU | Same formula, active session vs baseline on the same screen | Same |
| Memory delta, "RSS/PSS <15 MiB" | Total PSS and RSS from `dumpsys meminfo <package>`; delta vs baseline | Sample every 10 s; report median over the window and the maximum |
| Frame jank | Share of frames whose build + raster exceed the frame budget (16.7 ms at 60 Hz; adjust for the panel rate) | Flutter `FrameTiming` via `SchedulerBinding.addTimingsCallback`, logged to a file; cross-check with `dumpsys gfxinfo <package> framestats` |
| Capture rate | Frames delivered to the encoder per second | SDK counter, 1-s buckets |
| Bitrate | Bytes sent per second on the media track | Browser `getStats()` inbound-rtp `bytesReceived` deltas; cross-check with SDK sent counter |
| Glass-to-glass latency, "p95 <350 ms on 50 ms RTT" | Time from a pixel change on the device panel to the same change on the operator's monitor | **Method 1 (primary):** the test app shows a millisecond counter and a frame number; a camera filming the phone and the monitor side by side at ≥120 fps; read both counters from video frames, 200 samples. **Method 2 (automated):** encode the frame number as a 2D barcode in a corner of the test screen; log device-side draw time with `SystemClock.elapsedRealtimeNanos()`; browser logs `requestVideoFrameCallback` presentation time; clocks aligned through the host over `adb` with a measured offset. Report Method 1 for the gate; use Method 2 for regressions |
| Local stop latency, "<250 ms" | Time from the user's stop tap to the last frame emitted by the capture loop, and to the last RTP packet sent | SDK trace points with monotonic timestamps; packet capture on the egress host to confirm no media packets after the deadline |
| Battery | Discharge over 30 min active and 30 min idle vs baseline | `dumpsys batterystats --reset` before, `dumpsys batterystats` after; plus `dumpsys battery` level. Treat as indicative; an external USB power meter is preferred where available [A: a meter is available] |
| Thermal | Maximum and end battery temperature and thermal status over 30 min | `dumpsys battery` (temperature) and `dumpsys thermalservice` every 30 s |
| Soak, "no persistent growth across 100 sessions" | PSS after session 100 minus PSS after session 10 | Scripted start/stop loop; sample PSS after each session ends and GC has run; pass if ≤ +2 MiB [P] |
| Sample integration "<10 minutes" | Wall time for an engineer new to AppAssist to go from `flutter create` to a first masked frame in the console against a running server | 3 participants, screen-recorded, using only the README; report each time and blockers |

## Network conditions (PLAN A04)

Place the device on a Wi-Fi access point whose uplink passes through a Linux host. Shape the host's interface towards the server and browser with `tc qdisc ... netem delay <d> loss <p>` plus `tbf` for rate:

| Profile | RTT | Loss | Rate cap |
|---|---|---|---|
| N0 | LAN | 0 % | none |
| N1 | 50 ms | 0 % | none |
| N2 | 150 ms | 1 % | 512 kbps |
| N3 | 150 ms | 5 % | 256 kbps |
| N4 | link down 10 s, then restored | n/a | n/a |
| N5 | link down 20 s (longer than the 15 s grace window), then restored | n/a | n/a |

Run N1 to N3 both direct and with the browser forced to relay (`iceTransportPolicy: "relay"`). For N4 record that the session recovers within the grace window (audit F8). For N5 record that the session ends when the window expires, that no frames are sent afterwards, and that a new session needs new consent.

## Scenarios

`static_form`, `scroll_list`, `nav_race` from the spike test app ([03](03-capture-encoding-spike-design.md)), each for 10 min active and 10 min idle, then 30 min for battery and thermal on `static_form`.

## Reporting template

One table per device: rows are metrics, columns are baseline / idle / active, each cell `median (p95) [n]`, plus a link to the raw CSV and the run log. A separate line lists every deviation from this protocol.
