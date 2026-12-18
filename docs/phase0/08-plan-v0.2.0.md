# 08 Implementation plan v0.2.0 (proposal)

Owner accepted the reduced MVP on 2026-12-18 (D10); it is carried into `spec/PLAN.md` v0.2.0, which supersedes v0.1.0. Changes from v0.1.0: Phase 0 split into research (done in this package) and an authorised spike; mask-by-default added; fault isolation, reconnect grace and audit integrity added; effort re-estimated; scope options added. Estimates are for **one experienced engineer** at full time, in working weeks, and are [I] judgement, not measured velocity.

## Why the estimate changed

v0.1.0 said 8 to 12 weeks, but its phases sum to 7 to 12 weeks, and it carries an unproven media pipeline, OIDC, TURN, multi-tenant isolation, backup/restore and rollback tests, reproducible builds, a 100-session soak, security review and a pilot (audit F5). Integration of a hardware encoder and a Rust WebRTC stack on Android is the single largest uncertainty; the ranges below widen around it.

## Milestones

| Milestone | Work | Gate | Full MVP (weeks) | Reduced MVP (weeks) |
|---|---|---|---|---|
| M0 Research | This package; owner decisions | Owner review | done (pending review) | done |
| M0.5 Spike | Run [03](03-capture-encoding-spike-design.md) | G0 | 2.5 to 3 | 2.5 to 3 |
| M1 Foundation | Workspace, protocol crate, session state machine, server (Axum, SQLite), pairing, OIDC, CI with `cargo-deny`/`audit`, fuzz target | G1 | 2.5 to 4 | 2 to 3 |
| M2 Capture and masking | Flutter adapter, capture mode from ADR-001, default-deny masking, privacy-hold frames, canary test suite | G2.1 to G2.3 | 2.5 to 4 | 2.5 to 4 |
| M3 Media transport | MediaCodec encoder, chosen WebRTC stack, browser console viewer, coturn integration, bandwidth adaptation, fault isolation | G2.4 to G2.6 | 3 to 5 | 3 to 4.5 |
| M4 Lifecycle and deployment | Stop, lock, background, revoke, reconnect grace, deployment docs and scripted check, backup/restore, rollback, audit hash chain | G3 | 2 to 3.5 | 1 to 1.5 |
| M5 Hardening and release | Benchmarks on reference devices, soak, security review, accessibility, packaging, SBOM, docs, integration-time study | G4 | 2.5 to 4 | 1.5 to 2.5 |
| M6 Pilot | Only after privacy and PCI review (D2, D3); pilot masking inventory | Pilot sign-off | not estimated (depends on pilot partner) | same |
| **Total M0.5 to M5** | | | **15 to 23.5** | **12.5 to 18.5** |

**Reduced MVP** [P]: one organisation per deployment (tenant column kept, no tenant admin), documented rather than automated backup/rollback, one documented OIDC provider, accessibility gate on the console only, integration-time study unchanged (3 people, G4.6). Everything privacy-related (G2.1 to G2.3, G3.1 to G3.3, G3.6) stays.

Add 20 % contingency if the spike selects the libwebrtc fallback or paint-command capture [I].

## Working rules once implementation is authorised (from HANDOFF)

- Small, independently testable PRs; each names the gate items it moves.
- CI from M1: build, tests, lint, `cargo-deny`, `cargo-audit`; no merge on red.
- Feature flags for anything beyond view-only (P10+ capabilities compiled out by default).
- Security boundaries documented next to the code that enforces them.
- No remote input, shell, file access or unattended mode in any MVP build.

## Post-MVP roadmap (unchanged from v0.1.0, each item gated)

Product v0.2 consented in-app pointer and annotations (needs its own threat model and consent flow); v0.3 redacted logs and diagnostics; v0.4 typed recovery actions; v0.5 read-only MCP tools with approval-gated mutations; v0.6+ adapters (iOS, desktop, React Native), each behind a feasibility gate like G0. "v0.2.0" in this file's title is the version of the planning package, not of the product.
