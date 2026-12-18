# 09 Owner decisions

Each decision lists the options, a recommendation and what it blocks. **On 2026-12-18 the owner accepted the recommended option for every decision, D1 to D12** (Status column). Conditional parts of a recommendation are not yet met; they are listed under [Open preconditions](#open-preconditions) with their owners. This update is the evidence for gate G0.1. The first seven of HANDOFF's open decisions map to D4, D5, D7, D8, D9, D10 and the ADRs; D1 to D3, D6, D11 and D12 are new from the audit.

| ID | Decision | Options | Recommendation | Blocks | Status |
|---|---|---|---|---|---|
| **D1** | Positioning against existing products | (a) Proceed as an open, self-hostable, privacy-by-default alternative; (b) contribute to or build on remote_app_control (MIT, Flutter, paint commands); (c) stop | **(a)**, and state the differentiator in the PRD: Apache-2.0, self-hostable without a commercial licence, default-deny masking with tested fail-closed behaviour, audit and policy built in. Re-check (b) after the spike, since its approach is capture option C | PRD rewrite, M1 | Accepted 2026-12-18 |
| **D2** | Pilot jurisdiction and privacy review | Name the country and data-protection regime; who is controller and processor; DPIA | Name the jurisdiction now; commission a privacy review before any pilot with real people's data. Until then, pilots use synthetic data only | M6 pilot (and G0.4) | Accepted 2026-12-18 (precondition P-D2) |
| **D3** | POS pilot with payment data | (a) Pilot screens that never show card data; (b) include card screens with mandatory masks and a PCI assessor's view; (c) pick a non-payment pilot | **(a)**: exclude any screen that can display a card number, and say so in the pilot agreement. Get a qualified assessor's opinion before (b). An external security audit before any production pilot | M6 | Accepted 2026-12-18 |
| **D4** | Licence and name | Apache-2.0 / MPL-2.0 / other; keep "AppAssist" or rename | **Apache-2.0** (matches dependencies, includes a patent grant). Add `LICENSE` only after approval. Run a trademark clearance search in target markets before any public release; a search summary reports a cancelled US mark "APP ASSIST" ([Justia](https://trademark.justia.com/859/29/app-85929105.html), unverified: the page refused our fetch) and several unrelated GitHub repos use the name | Accepting contributions; public release | Accepted 2026-12-18 (precondition P-D4) |
| **D5** | Reference devices and pilot OS | Specific low-end and mid-range Android models; minimum Android version; size budget | One low-end (3 to 4 GB RAM, Android 11+) and one mid-range (Android 14+) model that match the pilot's hardware; minimum SDK API 26 [P, matches Upscope's documented floor, not a requirement]; native size budget ≤8 MiB per ABI | Spike S0, G0.2 | Accepted 2026-12-18 (precondition P-D5) |
| **D6** | Multi-tenancy in the MVP | (a) Full multi-tenant isolation (current PRD P07); (b) one organisation per deployment, tenant column kept | **(b)** for MVP (reduced plan); keep tenant-scoped queries and negative tests so (a) is an additive change | M1 scope, estimate | Accepted 2026-12-18 |
| **D7** | Performance and privacy thresholds | Accept, change or reject the proposed thresholds | Accept spike thresholds T1 to T13 and gates G0 to G4 as drafts; freeze after the spike with measured baselines | Spike pass/fail, G2, G4 | Accepted 2026-12-18 (precondition P-D7) |
| **D8** | Audit retention | 30 days (PRD proposal); configurable; jurisdiction-driven | Configurable with a 30-day default; final default after the privacy review (D2) | G3.6, privacy notice | Accepted 2026-12-18 (final default waits for P-D2) |
| **D9** | Identity provider to document and test | Any OIDC provider | One self-hostable open-source provider plus one hosted provider; owner chooses which, based on the pilot's existing identity system | G3.4 | Accepted 2026-12-18 (precondition P-D9) |
| **D10** | Funding and timeline: full or reduced MVP | Full MVP 15 to 23.5 weeks; reduced MVP 12.5 to 18.5 weeks (one engineer, [08](08-plan-v0.2.0.md)) | **Reduced MVP**, with every privacy gate kept | Plan v0.2.0 approval | Accepted 2026-12-18 |
| **D11** | Authorise the spike | Authorise as designed; authorise a subset; defer | **Authorise as designed** (12.5 to 15 working days, throwaway branch, local network and coturn only, no cloud). It is the cheapest way to retire the biggest risk (audit F2) | ADR-001 to ADR-004 | Accepted 2026-12-18 |
| **D12** | TURN over TLS on port 443 | (a) Contribute `turns:` to webrtc-rs; (b) TURN over TCP 443 only and document the limit; (c) WebSocket media fallback through the server | **(b) for MVP**, (a) as an upstream contribution afterwards. Avoid (c): the server would see decrypted frames | G2.5, deployment docs | Accepted 2026-12-18 |

## Open preconditions

Accepting a recommendation does not meet its conditions. These stay open until the named owner closes them.

| ID | Precondition | Owner | Blocks until met |
|---|---|---|---|
| P-D2 | Name the pilot jurisdiction and data-protection regime (controller and processor, DPIA) and commission a privacy review. Until it is done, pilots use synthetic data only | Owner | Any pilot with real people's data (M6), G0.4 |
| P-D4 | Trademark clearance search for "AppAssist" in target markets; the name is kept until then | Owner | Public release |
| P-D5 | Pick the actual reference device models (one low-end, one mid-range) that match the pilot's hardware | Owner | Spike S0 device setup, G0.2 |
| P-D7 | Freeze thresholds T1 to T13 and gates G0 to G4 from measured spike baselines; until then they are drafts | Owner, from the spike results | G0.2, G2, G4 pass/fail |
| P-D9 | Choose the identity provider pair (one self-hostable open-source, one hosted) from the pilot's existing identity system | Owner | G3.4 |

Follow-ups written into accepted recommendations: D1 re-checks option (b) remote_app_control after the spike; D3 requires a qualified assessor's opinion before any card screen is piloted, and an external security audit before any production pilot; D8's final retention default follows P-D2.

## Decided in this package (proposals, not owner decisions)

ADR-001 to ADR-008 in [06](06-adrs.md): in-process Flutter capture, WebRTC with webrtc-rs first, hardware MediaCodec encoding, default-deny masking, Axum/SQLite single node, external OIDC, flutter_rust_bridge plus a narrow frame FFI, Apache-2.0 dependency policy. Each stays Proposed until the owner accepts it.
