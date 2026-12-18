# 07 Revised acceptance gates (proposal)

Replaces the exit-gate column of `spec/PLAN.md` and tightens A01 to A09. The owner accepted these gates as drafts on 2026-12-18 (D7); thresholds are frozen only after the spike, from measured baselines, and then changed only by a versioned plan update. The reduced-MVP form of the gates is in `spec/PLAN.md` v0.2.0. Measurement rules are in [05](05-benchmark-methodology.md). "Reference devices" are the devices named under D5.

A gate passes only with a linked artefact: CI run, test report or benchmark CSV. Nothing is "passed" by inspection of code.

## G0 Phase 0 exit (feasibility)

| ID | Criterion | Evidence |
|---|---|---|
| G0.1 | Owner decisions D1 to D12 recorded | `09-open-decisions.md` updated |
| G0.2 | Spike run on both reference devices; T4, T5, T6, T9 pass; other thresholds pass or have an owner-approved revision | `spike-results.md` with raw data |
| G0.3 | ADR-001 to ADR-004 accepted or revised from spike data | ADRs marked Accepted |
| G0.4 | Privacy review for the pilot started; POS pilot has a written masking inventory of every screen | Review note, inventory |

## G1 Foundation (protocol, server, pairing)

| ID | Criterion (replaces A01, part of A06) |
|---|---|
| G1.1 | Pairing: expired, reused, malformed and cross-tenant codes are rejected (unit and integration tests) |
| G1.2 | Brute force: with the configured limits, an automated client making 10,000 guesses is locked out and every attempt is audited |
| G1.3 | No capture starts before the consent state; state-machine property tests cover every transition in ARCHITECTURE |
| G1.4 | Operator endpoints reject unauthenticated, wrong-role and wrong-tenant requests (negative tests per endpoint) |
| G1.5 | Protocol: messages over the size cap, unknown versions, out-of-order or replayed sequence numbers are rejected; fuzz target runs ≥1 h in CI nightly without crash |
| G1.6 | CI green on every merge: build, tests, `cargo-deny`, `cargo-audit`, formatting, clippy with warnings denied |

## G2 Media (capture, masking, transport)

| ID | Criterion (replaces A02, A04, part of P04) |
|---|---|
| G2.1 | **Privacy**: 0 canary detections in decoded browser frames across the A02 scenario set (navigation, rotation, keyboard, scrolling, resize, mask registration races, overlays), for both a registered canary and an unregistered `TextField` canary, ≥10,000 frames per scenario on each reference device |
| G2.2 | **Foreign content**: 0 frames containing notification, IME, system-dialog or other-app pixels across 50 scripted events of each kind |
| G2.3 | **Unsupported surfaces**: every frame with a platform view or texture shows a solid block over it or is dropped |
| G2.4 | **Quality on low-end device**, `static_form`: capture median ≥10 fps, p10 ≥8 fps; long side 1280 px (or the spike-approved fallback); bitrate median 100 to 500 kbps |
| G2.5 | **Transport**: session connects and shows video directly and via forced TURN (UDP and TCP) on profiles N1 to N3; under N3 the bitrate stays under the cap and the device's PSS stays within +5 MiB of its N0 value |
| G2.6 | **Fault isolation**: injected Rust panic, encoder failure, FFI error, server down and TURN down each end the session with an error state; the host app keeps responding (UI test passes after each fault) |

## G3 Integration (lifecycle, resilience, deployment)

| ID | Criterion (replaces A03, A07, part of A05) |
|---|---|
| G3.1 | **Stop**: local stop while online and offline: last capture ≤250 ms and last media packet ≤250 ms after tap (packet capture); queued frames discarded |
| G3.2 | Background, lock, logout, revoke and expiry each end the session within 1 s; no frames afterwards; a new session needs new consent |
| G3.3 | Reconnect: a ≤15 s network drop (N4) recovers only while the session is valid and shows "Reconnecting" in-app; a drop longer than the grace window (N5) ends the session, sends no further frames and needs new consent |
| G3.4 | **Deployment**: from a fresh Linux VM, the documented steps bring up TLS, OIDC (one self-hosted and one hosted provider), coturn and the console, and a session completes; a scripted check verifies it |
| G3.5 | Backup and restore of SQLite verified by restoring into a fresh instance and reading audit records; upgrade then rollback of one minor version keeps data |
| G3.6 | Audit records contain no frames, tokens or canary strings (automated log and DB scan); hash chain verifies |

## G4 Release (host safety, security, SDK quality)

| ID | Criterion (replaces A05, A06, A08, A09) |
|---|---|
| G4.1 | **Host safety** on each reference device: idle incremental CPU <1 percentage point; idle PSS delta <15 MiB; active-session jank increase ≤2 percentage points on `static_form`; CPU, battery and thermal reported for 30-min active and idle runs (reported, not gated, until a baseline exists) |
| G4.2 | **Soak**: 100 sessions; PSS after session 100 within +2 MiB of after session 10; no crashes |
| G4.3 | Glass-to-glass p95 <350 ms on N1, Method 1 |
| G4.4 | **Security review**: internal STRIDE re-review of [04](04-threat-model.md) against the code, plus scanners; no open findings rated Critical or High (CVSS v3.1 or v4.0); an external audit is required before any production pilot with real customer data (D3, accepted) |
| G4.5 | **SDK**: sample app builds from the README; init, start, stop, mask, dispose documented; no host DB or POS imports (dependency check); licence notices and SBOM generated; pinned toolchains and lockfiles; Rust server build reproducible across two clean builds |
| G4.6 | **Integration time**: 3 engineers new to AppAssist reach a first masked frame in a median of ≤10 min, excluding server deployment |
| G4.7 | **Usability and accessibility**: operator identity and scope visible before approval; stop reachable in one tap from every screen; console passes WCAG 2.2 AA automated checks plus a manual keyboard-only pass; SDK UI passes Android Accessibility Scanner with no errors |
