# AppAssist — Product requirements v0.1.0
Status: proposed, research and planning only. Apache-2.0 proposed; dependency audit required.

## Mission and audience
Make applications remotely observable, diagnosable and repairable through an embeddable, self-hostable Rust-first SDK. Developers integrate it; support operators assist consenting users; administrators manage identities and policy. POS is a pilot, never a core dependency. No mandatory SaaS or proprietary SDK.

## Scope and priorities
| ID | Priority | Requirement | Acceptance |
|---|---|---|---|
| P01 | MVP | Flutter Android app-only capture | Browser receives supported Flutter content; other apps and notifications never appear |
| P02 | MVP | Consent and session pairing | Expiring single-use code; authenticated operator; explicit user approval; replay rejected |
| P03 | MVP | Privacy masking | Registered sensitive regions masked before encoding; unknown geometry or unsupported surfaces fail closed |
| P04 | MVP | Live view and adaptive streaming | 720p-equivalent, 10–15 fps target on reference device; bounded queues and frame dropping |
| P05 | MVP | Stop and lifecycle | Persistent indicator; local stop works offline; background/lock ends capture; no automatic resume |
| P06 | MVP | Self-hosting | Documented deployment with TLS, identity provider, TURN and browser console; no vendor endpoint required |
| P07 | MVP | Isolation and audit | Cross-tenant access rejected; session lifecycle logged without screen pixels or secrets |
| P08 | MVP | Resilience | App remains functional if SDK, network or relay fails; reconnect requires valid session and consent |
| P09 | MVP | Integration | Sample app and documented init, start, stop, mask APIs; no host database assumptions |
| P10 | Next | Remote assistance | Separate consent, in-app pointer/scroll only on supported surfaces; stale frame and unauthorized input rejected |
| P11 | Next | Observability | Opt-in redacted logs, bounded metrics and app endpoint probes; no arbitrary network scanning |
| P12 | Later | Recovery | Typed developer-registered actions with authorization, timeout, idempotency and verification |
| P13 | Later | Agent API | Read-only MCP by default; mutations require explicit approval; audit every invocation |

## User journeys
Developer integrates SDK, registers sensitive widgets and deploys server. User requests help and receives pairing code. Authenticated operator enters code; user sees operator identity and requested scope and approves. Operator views masked screen. User can stop at any time. Session expires and audit metadata remains. Separate control request is required in later releases. Admin can revoke operator access and inspect session metadata.

## Non-goals
System-wide control, unattended surveillance, audio, recording, shell execution, payment automation, full session replay, semantic reconstruction, multi-platform parity and AI autonomy are excluded from MVP. No guarantee of capturing native platform views or protected content. No changes to host application network or database.

## Success metrics (provisional)
On a named low-end Android reference device: idle incremental CPU <1 percentage point of total device capacity and RSS/PSS delta target <15 MiB (report both); active 720p-equivalent 10–15 fps on static business UI, 100–500 kbps target; glass-to-glass p95 <350 ms on 50 ms RTT test link; local stop prevents new capture within 250 ms; sample integration under 10 minutes excluding deployment. Report active CPU, memory, battery, thermal and app frame jank. Targets are hypotheses, not claims. Baseline and measurement protocol required before release gates are frozen.

## Product decisions and open questions
Android first is a proposed scope choice; actual pilot OS needs confirmation. Flutter capture of a bounded widget subtree is preferred for privacy but performance and platform views need testing. License, name availability, dependency maintenance and competitive uniqueness remain unverified. No market or performance validation claimed.
