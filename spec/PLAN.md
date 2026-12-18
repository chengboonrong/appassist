# Implementation plan and release gates v0.2.0
Reduced MVP, accepted 2026-12-18 (D10), with every privacy gate kept. Source: [docs/phase0/08](../docs/phase0/08-plan-v0.2.0.md) and [07](../docs/phase0/07-acceptance-gates.md). Estimates are for one experienced engineer at full time, in working weeks, and are judgement, not measured velocity. No implementation performed. "v0.2.0" is the planning-package version, not the product version.

Reduced MVP scope: one organisation per deployment (tenant column and tenant-scoped queries kept, no tenant admin; D6); backup, restore and rollback documented rather than automated; accessibility gate on the console only; integration-time study unchanged. Exception: G3.4 tests the identity provider pair accepted under D9 rather than 08's single provider; the estimate was not re-derived for that, and the owner confirms when closing P-D9. Every privacy gate (G2.1 to G2.3, G3.1 to G3.3, G3.6) stays.

## Milestones
| Milestone | Work | Gate | Weeks |
|---|---|---|---|
| M0 Research | Phase 0 package; owner decisions | Owner review | done |
| M0.5 Spike | Run [docs/phase0/03](../docs/phase0/03-capture-encoding-spike-design.md) (authorised, D11) | G0 | 2.5 to 3 |
| M1 Foundation | Workspace, protocol crate, session state machine, server (Axum, SQLite), pairing, OIDC, CI with `cargo-deny`/`audit`, fuzz target | G1 | 2 to 3 |
| M2 Capture and masking | Flutter adapter, capture mode from ADR-001, default-deny masking, privacy-hold frames, canary test suite | G2.1 to G2.3 | 2.5 to 4 |
| M3 Media transport | MediaCodec encoder, chosen WebRTC stack, browser console viewer, coturn integration (TURN over TCP 443), bandwidth adaptation, fault isolation | G2.4 to G2.6 | 3 to 4.5 |
| M4 Lifecycle and deployment | Stop, lock, background, revoke, reconnect grace, deployment docs and scripted check, documented backup/restore and rollback, audit hash chain | G3 | 1 to 1.5 |
| M5 Hardening and release | Benchmarks on reference devices, soak, security review, console accessibility, packaging, SBOM, docs, integration-time study | G4 | 1.5 to 2.5 |
| M6 Pilot | Real people's data only after the privacy review (D2); before it, synthetic data only. No card-data screens (D3); pilot masking inventory | Pilot sign-off | not estimated (depends on pilot partner) |
| **Total M0.5 to M5** | | | **12.5 to 18.5** |

Add 20 % contingency if the spike selects the libwebrtc fallback or paint-command capture.

## Release gates
A gate passes only with a linked artefact: CI run, test report or benchmark CSV. Nothing is "passed" by inspection of code. Thresholds are drafts accepted 2026-12-18 and are frozen only after the spike from measured baselines (D7); after that they change only by a versioned plan update. Measurement rules: [docs/phase0/05](../docs/phase0/05-benchmark-methodology.md). Reference devices: the D5 profile; models still to be named (P-D5). Network profiles N0 to N5: [docs/phase0/05](../docs/phase0/05-benchmark-methodology.md).

### G0 Phase 0 exit (feasibility)
| ID | Criterion | Evidence |
|---|---|---|
| G0.1 | Owner decisions D1 to D12 recorded | `docs/phase0/09-open-decisions.md` updated |
| G0.2 | Spike run on both reference devices; T4, T5, T6, T9 pass; other thresholds pass or have an owner-approved revision | `spike-results.md` with raw data |
| G0.3 | ADR-001 to ADR-004 accepted or revised from spike data | ADRs marked Accepted |
| G0.4 | Privacy review for the pilot started; POS pilot has a written masking inventory of every screen | Review note, inventory |

### G1 Foundation (protocol, server, pairing)
| ID | Criterion |
|---|---|
| G1.1 | Pairing: expired, reused, malformed and cross-tenant codes are rejected (unit and integration tests) |
| G1.2 | Brute force: with the configured limits, an automated client making 10,000 guesses is locked out and every attempt is audited |
| G1.3 | No capture starts before the consent state; state-machine property tests cover every transition in ARCHITECTURE |
| G1.4 | Operator endpoints reject unauthenticated, wrong-role and wrong-tenant requests (negative tests per endpoint), although a deployment serves one organisation (D6) |
| G1.5 | Protocol: messages over the size cap, unknown versions, out-of-order or replayed sequence numbers are rejected; fuzz target runs ≥1 h in CI nightly without crash |
| G1.6 | CI green on every merge: build, tests, `cargo-deny`, `cargo-audit`, formatting, clippy with warnings denied |

### G2 Media (capture, masking, transport)
| ID | Criterion |
|---|---|
| G2.1 | **Privacy**: 0 canary detections in decoded browser frames across the scenario set (navigation, rotation, keyboard, scrolling, resize, mask registration races, overlays), for both a registered canary and an unregistered `TextField` canary, ≥10,000 frames per scenario on each reference device |
| G2.2 | **Foreign content**: 0 frames containing notification, IME, system-dialog or other-app pixels across 50 scripted events of each kind |
| G2.3 | **Unsupported surfaces**: every frame with a platform view or texture shows a solid block over it or is dropped |
| G2.4 | **Quality on low-end device**, `static_form`: capture median ≥10 fps, p10 ≥8 fps; long side 1280 px (or the spike-approved fallback); bitrate median 100 to 500 kbps |
| G2.5 | **Transport**: session connects and shows video directly and via forced TURN over UDP and over TCP on port 443 on profiles N1 to N3; under N3 the bitrate stays under the cap and the device's PSS stays within +5 MiB of its N0 value. TURN over TLS is out of MVP scope and its limit is documented (D12) |
| G2.6 | **Fault isolation**: injected Rust panic, encoder failure, FFI error, server down and TURN down each end the session with an error state; the host app keeps responding (UI test passes after each fault) |

### G3 Integration (lifecycle, resilience, deployment)
| ID | Criterion |
|---|---|
| G3.1 | **Stop**: local stop while online and offline: last capture ≤250 ms and last media packet ≤250 ms after tap (packet capture); queued frames discarded |
| G3.2 | Background, lock, logout, revoke and expiry each end the session within 1 s; no frames afterwards; a new session needs new consent |
| G3.3 | Reconnect: a ≤15 s network drop (N4) recovers only while the session is valid and shows "Reconnecting" in-app; a drop longer than the grace window (N5) ends the session, sends no further frames and needs new consent |
| G3.4 | **Deployment**: from a fresh Linux VM, the documented steps bring up TLS, OIDC (the provider pair chosen under D9: one self-hostable, one hosted), coturn with TURN over TCP 443 and the console, and a session completes; a scripted check verifies it. Deployment docs state the TURN-over-TLS limit |
| G3.5 | **Reduced MVP**: SQLite backup/restore and one-minor-version upgrade/rollback procedures are documented; automated restore and rollback verification is deferred to the full MVP |
| G3.6 | Audit records contain no frames, tokens or canary strings (automated log and DB scan); hash chain verifies; retention is configurable with a 30-day default (D8; final default after the privacy review) |

### G4 Release (host safety, security, SDK quality)
| ID | Criterion |
|---|---|
| G4.1 | **Host safety** on each reference device: idle incremental CPU <1 percentage point; idle PSS delta <15 MiB; active-session jank increase ≤2 percentage points on `static_form`; CPU, battery and thermal reported for 30-min active and idle runs (reported, not gated, until a baseline exists) |
| G4.2 | **Soak**: 100 sessions; PSS after session 100 within +2 MiB of after session 10; no crashes |
| G4.3 | Glass-to-glass p95 <350 ms on N1, Method 1 |
| G4.4 | **Security review**: internal STRIDE re-review of [docs/phase0/04](../docs/phase0/04-threat-model.md) against the code, plus scanners; no open findings rated Critical or High (CVSS v3.1 or v4.0). An external security audit is required before any production pilot with real customer data (D3) |
| G4.5 | **SDK**: sample app builds from the README; init, start, stop, mask, unmask, dispose documented; no host DB or POS imports (dependency check); licence notices and SBOM generated; pinned toolchains and lockfiles; Rust server build reproducible across two clean builds |
| G4.6 | **Integration time**: 3 engineers new to AppAssist reach a first masked frame in a median of ≤10 min, excluding server deployment |
| G4.7 | **Usability and accessibility (reduced MVP)**: operator identity and scope visible before approval; stop reachable in one tap from every screen; console passes WCAG 2.2 AA automated checks plus a manual keyboard-only pass. The SDK UI Android Accessibility Scanner gate is deferred to the full MVP |

## Working rules once implementation is authorised
- Small, independently testable PRs; each names the gate items it moves.
- CI from M1: build, tests, lint, `cargo-deny`, `cargo-audit`; no merge on red.
- Feature flags for anything beyond view-only (P10+ capabilities compiled out by default).
- Security boundaries documented next to the code that enforces them.
- No remote input, shell, file access or unattended mode in any MVP build.

## Post-MVP roadmap
Full MVP items deferred by D10: multi-organisation isolation with tenant admin (additive, D6), automated backup/restore and rollback tests, SDK UI accessibility gate. Product v0.2 consented in-app pointer and annotations (needs its own threat model and consent flow); v0.3 redacted logs and diagnostics; v0.4 typed recovery actions; v0.5 read-only MCP tools with approval-gated mutations; v0.6+ adapters (iOS, desktop, React Native), each behind a feasibility gate like G0. TURN over TLS (`turns:`) as an upstream webrtc-rs contribution (D12). Recording/replay and semantic UI are optional research, not promised features.
