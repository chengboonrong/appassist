# Phase 0 research package (proposal)

Status: research and documentation only. No production code, no dependency installs, no cloud or account setup, and no spike or benchmark was run. Every number below that is not quoted from a cited source is a proposed threshold or an assumption, not a measurement.

Input: `spec/` v0.1.0 (HANDOFF, PRD, ARCHITECTURE, PLAN).

| File | Deliverable |
|---|---|
| [00-plan-audit.md](00-plan-audit.md) | Audit of the v0.1.0 package, findings ranked by severity |
| [01-competitor-licence-matrix.md](01-competitor-licence-matrix.md) | Open-source and commercial competitors and prior art, with licences |
| [02-webrtc-dependency-comparison.md](02-webrtc-dependency-comparison.md) | webrtc-rs, str0m, libwebrtc bindings, GStreamer, libdatachannel and others |
| [03-capture-encoding-spike-design.md](03-capture-encoding-spike-design.md) | Spike design, steps and pass/fail thresholds (awaiting authorisation) |
| [04-threat-model.md](04-threat-model.md) | Data flows, trust boundaries, STRIDE, privacy and legal threats |
| [05-benchmark-methodology.md](05-benchmark-methodology.md) | How every performance metric is measured |
| [06-adrs.md](06-adrs.md) | ADR-001 to ADR-008, all status Proposed |
| [07-acceptance-gates.md](07-acceptance-gates.md) | Revised, testable acceptance gates |
| [08-plan-v0.2.0.md](08-plan-v0.2.0.md) | Updated versioned plan with milestones and effort ranges |
| [09-open-decisions.md](09-open-decisions.md) | Decisions for the owner, each with a recommendation; all accepted 2026-12-18 |

## Evidence labels

Used in every document:

- **[O] Observed**: read from a cited primary source (repository metadata through the GitHub API, crates.io or pub.dev API, vendor documentation, platform documentation) on 2026-12-18. Repository activity numbers are a snapshot and will drift.
- **[A] Assumption**: believed but not verified here; where the check is not obvious, the text says how to verify it. For commercial products, "Commercial [A]" means the licence terms were not read.
- **[I] Inference**: a conclusion drawn from observed facts; the reasoning is stated.
- **[P] Proposal**: a recommended target or decision, for the owner to accept or change.

No claim in this package says a test or benchmark passed.
