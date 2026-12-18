# AppAssist — Product requirements v0.2.0
Status: owner decisions D1 to D12 accepted 2026-12-18 ([docs/phase0/09](../docs/phase0/09-open-decisions.md)); capture spike authorised; no production implementation yet. Licence: Apache-2.0 (D4). Changes from v0.1.0: [CHANGELOG](../CHANGELOG.md).

## Mission and audience
Make applications remotely observable, diagnosable and repairable through an embeddable, self-hostable Rust-first SDK. Developers integrate it; support operators assist consenting users; administrators manage identities and policy. POS is a pilot, never a core dependency. No mandatory SaaS or proprietary SDK.

## Differentiator (D1)
AppAssist is an open, self-hostable, privacy-by-default alternative to existing remote-support SDKs: Apache-2.0, self-hostable without a commercial licence, default-deny masking with tested fail-closed behaviour, and audit and policy built in.

## Scope and priorities
Gate IDs refer to [PLAN.md](PLAN.md). Thresholds there are drafts until frozen after the spike (D7).

| ID | Priority | Requirement | Acceptance | Gates |
|---|---|---|---|---|
| P01 | MVP | Flutter Android app-only capture | Browser receives supported Flutter content; other apps, notifications, IME and system dialogs never appear | G2.2 |
| P02 | MVP | Consent and session pairing | Expiring single-use code; authenticated operator; explicit user approval; replay and brute force rejected | G1.1 to G1.3 |
| P03 | MVP | Privacy masking, default-deny | Every editable text field, obscured text field, platform view and texture layer is masked before encoding by default; developers may unmask specific widgets explicitly (logged at init) and register extra masks; an unregistered sensitive field never appears; unsupported surfaces with resolved bounds get a solid mask; unknown geometry or unresolved bounds drop the frame (privacy hold, fail closed) | G2.1, G2.3 |
| P04 | MVP | Live view and adaptive streaming | Long side 1280 px, median ≥10 fps and p10 ≥8 fps on the low-end reference device for static UI; bounded queues and frame dropping | G2.4, G2.5 |
| P05 | MVP | Stop and lifecycle | Persistent indicator; local stop works offline; background, lock, logout, revoke and expiry end the session; a transport drop of ≤15 s may reconnect only within a valid session while the indicator shows "Reconnecting"; an ended session never resumes | G3.1 to G3.3 |
| P06 | MVP | Self-hosting | Documented single-node deployment with TLS, OIDC identity provider, coturn and browser console; no vendor endpoint required. Relay fallback is TURN over TCP on port 443; TURN over TLS (`turns:`) is not in the MVP, so networks that allow only outbound TLS on 443 may not connect (documented limit, D12) | G2.5, G3.4, G3.5 |
| P07 | MVP | Tenant scoping and audit | One organisation per deployment (D6); queries stay tenant-scoped and cross-tenant requests are rejected; session lifecycle audited, tamper-evident, without frames, tokens or secrets; audit retention configurable, default 30 days (D8; final default after the privacy review) | G1.4, G3.6 |
| P08 | MVP | Resilience | App remains functional if the SDK, encoder, FFI, network, server or relay fails; reconnect follows P05 | G2.6, G3.3 |
| P09 | MVP | Integration | Sample app and documented init, start, stop, mask, unmask and dispose APIs; no host database assumptions | G4.5, G4.6 |
| P10 | Next | Remote assistance | Separate consent, in-app pointer/scroll only on supported surfaces; stale frame and unauthorized input rejected | not yet gated |
| P11 | Next | Observability | Opt-in redacted logs, bounded metrics and app endpoint probes; no arbitrary network scanning | not yet gated |
| P12 | Later | Recovery | Typed developer-registered actions with authorization, timeout, idempotency and verification | not yet gated |
| P13 | Later | Agent API | Read-only MCP by default; mutations require explicit approval; audit every invocation | not yet gated |

## Pilot constraints
- Pilots use synthetic data only until the pilot jurisdiction is named and a privacy review is done (D2).
- The POS pilot excludes every screen that can display a card number, and the pilot agreement says so (D3). Card screens need a qualified assessor's opinion first.
- The POS pilot has a written masking inventory of every screen (G0.4).
- An external security audit is required before any production pilot with real customer data (D3).

## User journeys
Developer integrates SDK, reviews default masks, unmasks only what is safe, registers extra sensitive widgets and deploys server. User requests help and receives pairing code. Authenticated operator enters code; user sees operator identity and requested scope and approves. Operator views masked screen. User can stop at any time. Session expires and audit metadata remains. Separate control request is required in later releases. Admin can revoke operator access and inspect session metadata.

## Non-goals
System-wide control, unattended surveillance, audio, recording, shell execution, payment automation, card-data screens in the POS pilot, full session replay, semantic reconstruction, multi-platform parity, multi-organisation deployments and AI autonomy are excluded from MVP. No guarantee of capturing native platform views or protected content (they are masked). No changes to host application network or database.

## Success metrics (drafts until the spike, D7)
On the reference devices (D5 profile: one low-end, 3 to 4 GB RAM, Android 11+; one mid-range, Android 14+; minimum SDK API 26; native size budget ≤8 MiB per ABI): idle incremental CPU <1 percentage point and idle PSS delta <15 MiB; active capture per P04, bitrate median 100 to 500 kbps on static UI; glass-to-glass p95 <350 ms on a 50 ms RTT link; local stop prevents new capture within 250 ms; 3 engineers new to the SDK reach a first masked frame in a median of ≤10 minutes, excluding deployment. Report active CPU, memory, battery, thermal and app frame jank. Measurement per [docs/phase0/05](../docs/phase0/05-benchmark-methodology.md). Targets are hypotheses, not claims; they are frozen only from measured spike baselines.

## Decisions and open preconditions
Accepted 2026-12-18: D1 to D12 in [docs/phase0/09](../docs/phase0/09-open-decisions.md). Open, owned by the owner: pilot jurisdiction and privacy review (P-D2); trademark clearance for "AppAssist", name kept until then (P-D4); actual reference device models (P-D5); thresholds frozen from spike results (P-D7); identity provider pair (P-D9). ADR-001 to ADR-008 remain Proposed; ADR-001 to ADR-004 will be accepted or revised from spike data (G0.3). No market or performance validation claimed.
