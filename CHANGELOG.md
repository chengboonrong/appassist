# Changelog

Versions are planning-package versions, not product versions.

## v0.2.0 (2026-12-18)

Applies owner decisions D1 to D12, all accepted 2026-12-18 ([docs/phase0/09](docs/phase0/09-open-decisions.md)), the Phase 0 audit ([00](docs/phase0/00-plan-audit.md)), the revised gates ([07](docs/phase0/07-acceptance-gates.md)) and the reduced plan ([08](docs/phase0/08-plan-v0.2.0.md)).

### Added
- `LICENSE`: Apache-2.0 (D4). The name AppAssist is kept until a trademark clearance search.
- PRD: differentiator (D1), pilot constraints (D2, D3), gate column per requirement.
- PLAN: release gates G0 to G4 replace the phase exit gates and A01 to A09.

### Changed
- PRD P03: masking is default-deny (audit F1, F7); explicit unmask; unregistered fields must not leak.
- PRD P04: measurable quality target (audit F4, F17).
- PRD P05, P08: 15 s reconnect grace inside a valid session (audit F8); fault isolation (audit F4).
- PRD P06: TURN over TCP 443 for the MVP, TURN over TLS limit documented (D12).
- PRD P07: one organisation per deployment with tenant-scoped queries kept (D6); tamper-evident audit; configurable 30-day retention (D8).
- PLAN: reduced MVP, 12.5 to 18.5 weeks including the spike (D10), replacing 8 to 12 weeks. G3.4 keeps the D9 identity provider pair instead of the reduced plan's single provider; the estimate was not re-derived for that.
- ARCHITECTURE, HANDOFF: aligned with the above.

### Requirement ID map
IDs are kept; none removed or renumbered.

| v0.1.0 | v0.2.0 | Change |
|---|---|---|
| P01 | P01 | IME and system dialogs named; gated by G2.2 |
| P02 | P02 | Brute force named; gated by G1.1 to G1.3 |
| P03 | P03 | Opt-in masking → default-deny with explicit unmask |
| P04 | P04 | "720p-equivalent, 10–15 fps" → long side 1280 px, median ≥10 fps, p10 ≥8 fps |
| P05 | P05 | Logout, revoke and expiry end the session; "no automatic resume" → ≤15 s reconnect grace within a valid session; ended sessions never resume |
| P06 | P06 | TURN over TCP 443; TURN over TLS limit documented |
| P07 | P07 | Multi-tenant isolation → one organisation per deployment, tenant scoping kept; tamper-evident audit; retention configurable, default 30 days (final default after the privacy review) |
| P08 | P08 | Failure list extended (encoder, FFI, server); reconnect follows P05's 15 s grace instead of always requiring new consent (audit F8) |
| P09 | P09 | `unmask` and `dispose` added to the documented API |
| P10 to P13 | P10 to P13 | Unchanged |

### Gate ID map

| v0.1.0 | v0.2.0 |
|---|---|
| Phase 0 exit | M0.5 spike, G0.1 to G0.4 |
| Phase 1 exit | M1, G1 |
| Phase 2 exit | M2 and M3, G2 |
| Phase 3 exit | M4, G3 |
| Phase 4 exit | M5, G4 |
| Phase 4 (pilot work) | M6 pilot; real people's data only after the privacy review |
| A01 Pairing | G1.1, G1.2, G1.3, G1.4 |
| A02 Privacy | G2.1, G2.2, G2.3 |
| A03 Lifecycle | G3.1, G3.2, G3.3 |
| A04 Transport | G2.5 |
| A05 Host safety | G4.1, G4.2 |
| A06 Security | G1.4, G1.5, G1.6, G4.4 |
| A07 Deployment | G3.4, G3.5 (reduced: documented, not automated) |
| A08 SDK | G4.5 |
| A09 Usability | G4.7 (reduced: console only) |
| (none, from P04) | G2.4 |
| (none, from P08) | G2.6 |
| (none, from P07) | G3.6 |
| (none, from success metrics) | G4.3, G4.6 |

### Open preconditions
Owner: pilot jurisdiction and privacy review (P-D2), trademark clearance (P-D4), reference device models (P-D5), thresholds frozen from spike results (P-D7), identity provider pair (P-D9). The final audit retention default follows the privacy review (D8). Details in [docs/phase0/09](docs/phase0/09-open-decisions.md).

## v0.1.0
Initial planning package (`spec/`).
