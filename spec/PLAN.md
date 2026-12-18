# Implementation plan and release gates
Planning estimate for one experienced engineer: 8–12 weeks for a hardened Android/Flutter viewing MVP, subject to feasibility. No implementation performed.

| Phase | Estimate | Work | Exit gate |
|---|---|---|---|
| 0 Research | 1–2 weeks | Competitor/source/license audit; capture and codec spikes; benchmark device selection; threat model | ADRs choose capture/transport; masking and browser interoperability demonstrated or scope revised |
| 1 Foundation | 1–2 weeks | Workspace, protocol, session state, CI, identity and pairing | Unit tests, expiry/replay/tenant isolation tests pass |
| 2 Media | 2–3 weeks | Flutter capture, masking, Rust transport, browser viewer, TURN | End-to-end view on real device and forced relay; no sensitive pixels |
| 3 Integration | 1–2 weeks | Lifecycle, stop, reconnect, bounded resources, example and deployment | Network loss, lock, revoke and crash tests; clean deployment |
| 4 Hardening | 2–3 weeks | Performance, security review, packaging, docs, pilot | All mandatory gates pass; no unresolved critical/high security findings |

## Research backlog
Audit RustDesk, remote_app_control, rrweb, str0m, webrtc-rs, coturn and Flutter bindings. Verify repositories, licenses, release activity, supported platforms, architecture and actual measured overhead. Compare commercial Cobrowse.io and Upscope on embedding, privacy, self-hosting and pricing without assuming parity. Record evidence URLs and dates; no copying incompatible code. Confirm project name/trademark and license obligations. Benchmark capture modes before selecting; semantic reconstruction and differential streaming are later experiments.

## Acceptance test matrix
- A01 Pairing: expired, reused, guessed and cross-tenant codes fail; operator must authenticate; no capture before consent.
- A02 Privacy: synthetic secret pixels never appear in decoded frames across navigation, rotation, keyboard, scrolling, resize and mask registration races. Unsupported surfaces blocked. Inspect decoded frames, not just preview.
- A03 Lifecycle: stop while offline, background, lock, logout, revoke and expiry; no new frames after local stop deadline; queued frames discarded where possible; already delivered frames cannot be recalled.
- A04 Transport: direct and forced TURN, 50/150 ms RTT, 1/5% loss, 256/512 kbps and disconnection; bounded memory and graceful quality reduction.
- A05 Host safety: compare baseline app frame times, CPU, PSS/RSS, battery and thermal over 30 min active and idle runs; no crashes or persistent resource growth across 100 sessions.
- A06 Security: malformed signaling, oversized payloads, role bypass, token expiry, session fixation, tenant isolation and dependency scanning. No critical/high unresolved findings.
- A07 Deployment: fresh self-hosted environment, TLS, OIDC, TURN, backup/restore and upgrade rollback documented and tested.
- A08 SDK: sample integration, lifecycle disposal, error handling, no required host DB or POS-specific imports; reproducible builds and license notices.
- A09 Usability: operator identity and consent scope visible, stop reachable, no silent reconnect; accessible UI labels.

## Post-MVP roadmap
v0.2 consented in-app control and annotations; v0.3 redacted logs and diagnostics; v0.4 typed recovery hooks and verification; v0.5 MCP read-only tools and approval-gated actions; v0.6+ platform adapters based on demand. iOS, desktop and React Native require independent feasibility gates. Recording/replay and semantic UI are optional research, not promised features.
