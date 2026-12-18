# 00 Plan audit of the v0.1.0 package

Scope: `spec/HANDOFF.md`, `spec/PRD.md`, `spec/ARCHITECTURE.md`, `spec/PLAN.md` at commit `10dc660`. Labels: [O] observed, [A] assumption, [I] inference, [P] proposal (see [README](README.md)).

## Verdict

The package is a sound brief: its principles (consent first, fail closed, no unattended access, no custom crypto, self-hostable, POS only as a pilot) are right and mostly consistent. It is **not deep enough to start implementation**. Three things block that: masking is opt-in, so it is not privacy by default (F1); the core media pipeline has no feasibility evidence and both candidate Rust WebRTC stacks have relevant gaps (F2); and the POS pilot raises privacy and payment-data questions that the consent model does not answer (F3). About a third of the acceptance text cannot be tested as written (F4), and the MVP scope does not fit the stated 8 to 12 weeks (F5).

## Findings ranked by severity

Severity: **Critical** blocks the start of implementation or risks a privacy harm; **High** likely causes rework or schedule failure; **Medium** needs a decision or a fix before the gate it touches; **Low** is editorial.

### Critical

**F1. Masking is opt-in, so unregistered sensitive content streams by default.**
P03 says "registered sensitive regions masked before encoding". Anything the developer forgets to register (a customer name, a card number on a POS screen, a one-time code, an address) is sent to the operator. "Fail closed" in P03 only covers *unknown geometry or unsupported surfaces*, not *unregistered sensitive content*. [I] A02's "synthetic secret pixels" are by implication registered ones, since P03 only promises to mask registered regions; no test covers an unregistered secret. [I] For an SDK whose mission includes consenting users and a POS pilot, privacy by default needs a default-deny baseline. Prior art does this: Sentry's session replay masks a default set of components ([O] [Sentry Android docs](https://docs.sentry.io/platforms/android/session-replay/), "masks the components listed in Supported Components on a best-effort basis"), OpenReplay's Android tracker masks password inputs automatically ([O] [README](https://github.com/openreplay/android-tracker)), and remote_app_control sends obscured text fields as dots ([O] [README](https://github.com/IGoOpen/remote-app-control)).
[P] Mask by default every text input, every obscured field and every platform view; allow developers to *unmask* explicitly and to register extra masks. Add a test that an unregistered `TextField` with a synthetic secret never appears. See ADR-004.

**F2. The core pipeline has no feasibility evidence, and the two Rust WebRTC candidates have gaps that touch MVP requirements.**
The MVP path is Flutter capture, then GPU readback, then a copy into Rust over FFI, then colour conversion, then a hardware encoder, then a Rust WebRTC stack, then the browser. None of it has been prototyped (HANDOFF says so). Observed gaps:
- str0m does not do capture, encode, decode or TURN: its README feature table marks "Video/audio encode" and "Turn" as not provided, and says TURN, like network interface enumeration, is outside its scope ([O] [str0m README](https://github.com/algesten/str0m)). Its platform table lists `aarch64-linux-android` as compiled but **not tested** [O].
- webrtc-rs added TURN over TCP in v0.21.4, but TURN over TLS (`turns:`) is still skipped; issue #1005, opened 2026-12-14, is open ([O] [issue](https://github.com/webrtc-rs/webrtc/issues/1005)). ARCHITECTURE asks for "TURN TCP/TLS fallback where supported", and networks that only allow outbound TLS on 443 need `turns:`. webrtc-rs had Android ICE-restart bugs recently (#868 closed 2026-08-13, #874) [O], and its `webrtc` crate was recently rebuilt on a sans-I/O `rtc` core ([O] README), so the API is young.
- Neither Rust stack encodes video, so the SDK must drive Android `MediaCodec` itself [I].
- `RenderRepaintBoundary.toImage` returns "uncompressed raw RGBA bytes" ([O] [Flutter API](https://api.flutter.dev/flutter/rendering/RenderRepaintBoundary/toImage.html)), which implies a GPU readback and at least one large copy per frame [I]. Cost on a low-end device is unknown [A].
[P] Treat P04, P06 (TURN) and A04 as unproven until the spike in [03](03-capture-encoding-spike-design.md) runs. Keep a documented fallback (libwebrtc via LiveKit's `webrtc-sys`, or a paint-command stream, see ADR-001/002).

**F3. Privacy and legal blockers are unaddressed, and the POS pilot makes them concrete.**
- *Third-party data*: the consenting device user is often not the data subject. A cashier can approve a session that shows customers' names, loyalty numbers or card data. P02's "explicit user approval" does not cover the people on screen [I].
- *Payment data*: if any POS screen shows a primary account number, remote viewing may bring the session path into PCI DSS scope [A, needs a qualified assessor's view]. The PRD's non-goals exclude "payment automation" but not payment *display*.
- *Workplace monitoring*: if pilot users are employees, employer-side viewing may fall under employment and monitoring law in the pilot jurisdiction [A].
- *Roles and records*: no controller/processor analysis, lawful basis, DPIA, data residency or subject-access story. Retention ("proposed 30 days" for audit) has no jurisdiction attached.
- *Store policy*: Google Play's User Data policy may require disclosure and Data safety entries for an SDK that transmits screen content [A, check the current policy text].
HANDOFF says "escalate privacy blockers rather than weakening requirements". [P] Escalated in [09-open-decisions](09-open-decisions.md) (D2, D3): name the pilot jurisdiction, get a privacy and PCI review before any pilot with real customer data, and require mask-by-default (F1) for the pilot.

### High

**F4. Many acceptance criteria cannot be tested as written.**

| Text | Problem | [P] Testable form (detail in [07](07-acceptance-gates.md)) |
|---|---|---|
| P01 "supported Flutter content" | "Supported" is undefined | List of supported widget and layer types; everything else is masked and reported |
| P01 "other apps and notifications never appear" | Absolute; no test in the A-matrix targets it | Scripted heads-up notification, system dialog, IME and app switch during a session; zero foreign pixels in decoded frames over N runs |
| P04 "720p-equivalent", "10–15 fps target", "reference device" | No pixel count, no percentile, device unnamed | Long side 1280 px, median ≥10 fps and p10 ≥8 fps on named devices |
| Metrics "idle incremental CPU <1 percentage point of total device capacity" | Formula, sampling window and baseline are undefined | Formula and protocol in [05](05-benchmark-methodology.md) |
| Metrics "sample integration under 10 minutes" | No subject, no starting state, no success criterion | Timed run by an engineer new to the SDK, from a fresh Flutter app to a first masked frame, n ≥3 |
| A05 "no persistent resource growth across 100 sessions" | No threshold | PSS after session 100 within +2 MiB of after session 10 |
| A06 "No critical/high unresolved findings" | No reviewer, method or severity scale | Named internal review plus scanners; severity by CVSS v3.1 or v4.0 |
| A08 "reproducible builds" | Very hard for Flutter plus Rust Android builds; scope undefined | Reproducible Rust server binary; pinned toolchain and lockfiles for the SDK; bit-for-bit SDK reproducibility deferred |
| A09 "accessible UI labels" | No standard | WCAG 2.2 AA for the console; Android Accessibility Scanner clean for the SDK UI |
| P08 "App remains functional if SDK … fails" | No fault-injection test; a Rust panic across FFI can abort the host process [I] | Fault-injection gate: Rust panic, FFI error, server down, relay down; host app keeps running |

**F5. The MVP is over-scoped for one engineer in 8 to 12 weeks, and the phase table does not add up.**
The phases sum to 7 to 12 weeks, not 8 to 12 [O, arithmetic]. The MVP includes multi-tenant isolation, OIDC, TURN, a browser console, backup/restore and upgrade-rollback tests, reproducible builds, a 100-session soak, a security review and a pilot, on top of an unproven media pipeline. [I] A more realistic range for that scope, with one experienced engineer and including the spike, is 15 to 23.5 weeks; a reduced MVP (one organisation per deployment, documented rather than automated backup and rollback) is 12.5 to 18.5 weeks. See [08-plan-v0.2.0](08-plan-v0.2.0.md).

**F6. Competitive uniqueness is weaker than the PRD assumes.**
- remote_app_control (MIT, pub.dev 0.0.2, published 2026-09-25) already shares only a Flutter app, masks before data leaves the device, pairs with a code, includes a Go relay and a web viewer, and supports tap, scroll and type ([O] [pub.dev](https://pub.dev/packages/remote_app_control), [repo](https://github.com/IGoOpen/remote-app-control)). It is very young (0 stars, two versions on the same day) [O], so it is prior art, not proven competition.
- Cobrowse.io has a Flutter SDK with a `Redacted` widget ([O] [docs](https://docs.cobrowse.io/sdk-features/redact-sensitive-data/flutter)) and offers self-hosted and on-premises deployment ([O] [feature page](https://cobrowse.io/features/self-hosted-deployments)). Upscope has a Flutter plugin wrapping native SDKs ([O] [pub.dev](https://pub.dev/packages/upscope_flutter)). TeamViewer's Mobile SDK shares only the host app ([O] [KB](https://community.teamviewer.com/English/kb/articles/105845-teamviewer-mobile-software-development-kit-sdk)).
[I] The open space left is: Apache-2.0, self-hostable *without a commercial licence*, privacy by default, with audit and policy built in. That is a positioning choice for the owner (D1), not a technical gap.

**F7. "Unsupported surfaces fail closed" has no detection mechanism.**
Platform views (WebView, maps, ads), external textures (video, camera) and secure content may be absent from, or blank in, a Flutter layer capture [A, to test in the spike]. The PRD requires blocking them but nobody has said how the SDK *knows* one is on screen. [P] Walk the layer tree each captured frame; any `PlatformViewLayer` or `TextureLayer` inside the capture boundary gets a solid mask with its bounds, and if bounds cannot be resolved, the frame is dropped (ADR-004).

**F8. P10 and later have no acceptance tests, and P08/P05/A09 conflict on reconnects.**
P05 says "no automatic resume", P08 says "reconnect requires valid session and consent", A09 says "no silent reconnect". It is unclear whether a two-second Wi-Fi drop ends the session or not. [P] Within a session's validity, a transport reconnect inside a 15-second grace window is allowed without new consent, but only while the in-app indicator shows "Reconnecting"; background, lock, stop, revoke or expiry always end the session and need new consent.

### Medium

**F9. Trust in the server is wider than the architecture states.** ARCHITECTURE correctly says a compromised signaling server defeats peer authentication. The same server also serves the operator console's JavaScript and the operator identity shown to the user, so a compromised server can impersonate operators to users and exfiltrate frames through the console [I]. [P] State this in the security boundary; add CSP, Subresource Integrity, and signed release artefacts for the console.

**F10. Pairing code strength is unspecified.** "Random, short-lived, single-use and rate-limited" has no numbers. [P] At least 6 decimal digits (Cobrowse uses 6-digit codes [O] [docs nav](https://docs.cobrowse.io/sdk-features/redact-sensitive-data/flutter)), lifetime ≤10 minutes, ≤5 failed attempts per code and per operator per minute, and an operator must be authenticated before entering a code. With 10^6 codes and those limits, guessing is bounded by live-code count × attempts [I].

**F11. Codec patents and distribution.** H.264 carries patent-pool obligations separate from copyright. Cisco covers MPEG LA royalties only for its own distributed OpenH264 binary, not for builds from source ([O] [OpenH264 FAQ](https://www.openh264.org/faq.html)). [I] Using the device's own `MediaCodec` encoder avoids shipping an encoder in the SDK; whether that fully removes AppAssist's obligations is a legal question [A]. See ADR-003.

**F12. Audit integrity is not required.** Audit is "logged" but not tamper-evident, so an admin or a compromised server can rewrite history (repudiation). [P] Append-only table with a hash chain and export; external log shipping optional.

**F13. "Outbound device connections only" versus peer-to-peer.** ICE connectivity is outbound-initiated, so this holds, but direct UDP is often blocked in corporate and retail networks [A]. Without TURN over TLS on 443 (see F2), some pilots will not connect. [P] Make "connects through an HTTPS-only proxy-free egress on 443" an explicit gate, met by TURNS or a WebSocket fallback.

**F14. Licence and name are open but the repository is public.** No `LICENSE` file exists [O], so the code is all-rights-reserved by default and outside contributions are legally unclear [I]. A web search summary reports a US registration "APP ASSIST" (Reg. 4432592, Asurion) as cancelled in 2020 ([A]: the [Justia page](https://trademark.justia.com/859/29/app-85929105.html) returned HTTP 403 to our fetch, so this is unverified; confirm in USPTO TSDR); GitHub has several unrelated `appassist` repositories [O]. That is not a clearance search. [P] Owner decides licence (D4) and commissions a clearance search in target jurisdictions before any public release.

**F15. Host-safety tests lack method.** A05 requires battery and thermal measurement over 30 minutes but no instrument or protocol. [P] See [05](05-benchmark-methodology.md).

### Low

**F16.** The research backlog names "remote_app_control" without a URL; it is `IGoOpen/remote-app-control` [O].
**F17.** The PRD uses "720p-equivalent" for a capture whose aspect ratio is the phone's (often 20:9); define by long side.
**F18.** "100–500 kbps target" is plausible for static UI but scrolling bursts will exceed it [A]; define per scenario (static, scroll, transition).
**F19.** P11 "app endpoint probes" plus "no arbitrary network scanning" needs an allowlist definition when P11 is scheduled.
**F20.** HANDOFF lists "identity provider" as an open decision while ARCHITECTURE already says OIDC; the open part is *which* provider is documented and tested.

## Requirement-by-requirement check

| ID | Consistent with ARCH/PLAN? | Acceptance testable? | Feasibility risk | Notes |
|---|---|---|---|---|
| P01 | Yes | Partly (F4) | High: unknown readback cost, platform views (F2, F7) | App-only is satisfied by construction for in-process Flutter capture [I]; MediaProjection app sharing is user-selected, not enforceable by the app ([O] [Android docs](https://developer.android.com/media/grow/media-projection)) |
| P02 | Yes | Yes, if numbers added (F10) | Low | Add third-party-data notice (F3) |
| P03 | Partly (opt-in vs fail closed, F1) | Partly | High (F7) | Mask-by-default proposed |
| P04 | Yes | No (F4) | High (F2) | |
| P05 | Conflicts with P08/A09 on reconnect (F8) | Yes (250 ms stop is good) | Low | |
| P06 | Yes | Yes via A07 | Medium (TURNS, F2, F13) | OIDC and TURN are heavy for an MVP (F5) |
| P07 | Yes | Yes | Low | Multi-tenancy may be over-scope (D6) |
| P08 | Yes | No fault-injection test (F4) | Medium (panic across FFI) | |
| P09 | Yes | Partly (10-minute metric, F4) | Low | |
| P10 | Yes | No A-test | n/a for MVP | Needs its own consent and input threat model |
| P11 | Yes | No A-test | n/a | F19 |
| P12 | Yes | No A-test | n/a | |
| P13 | Yes | No A-test | n/a | |

## Is the package deep enough to start from?

- For Phase 0 research: yes.
- For Phase 1 implementation: no. It needs mask-by-default, the spike results, named reference devices, numeric gates, a decision on multi-tenancy and a privacy review for the pilot. The deliverables in this folder supply the designs and proposals; the spike run and owner decisions are still required.
