# 01 Competitor and licence matrix

All [O] rows were read on 2026-12-18 from the GitHub REST API (`licence`, `pushed_at`, `stargazers_count`, `archived`), the pub.dev API, or the vendor page linked. Stars and push dates are a snapshot. "Apache-2.0 compatibility" means: can AppAssist (Apache-2.0, proposed) **depend on or incorporate** this code. Studying a design is always allowed; copying code is only allowed where this column says so, with notices kept.

## A. Open-source remote support, co-browse and screen sharing

| Project | What it is | Licence [O] | Activity [O] | Embeddable in a Flutter Android app? | Apache-2.0 compatibility [I] | Relevance |
|---|---|---|---|---|---|---|
| [IGoOpen/remote-app-control](https://github.com/IGoOpen/remote-app-control) (`remote_app_control` on pub.dev) | Shares a Flutter app by streaming paint commands, not video; Go relay; web and Flutter viewers; tap, scroll, type, logs; `RemoteMask` and obscured-text-as-dots before data leaves the device | MIT (pub.dev tag `license:mit`; GitHub `MIT`) | 0.0.1 and 0.0.2 both published 2026-09-25; last push 2026-09-25; 0 stars | Yes, pure Dart per its README | Compatible; may incorporate with MIT notice | **Closest prior art.** Validates in-process, app-only capture and source-side masking. Young and unproven. Its paint-command approach is evaluated as capture option C in the spike |
| [rustdesk/rustdesk](https://github.com/rustdesk/rustdesk) | Self-hosted remote desktop (whole device), Rust | AGPL-3.0 | Pushed 2026-12-18; ~136k stars | No: an application, not an app-scoped SDK | **Not compatible** for incorporation; study only | Reference for Rust media and NAT traversal ideas; do not copy code |
| [rustdesk/rustdesk-server](https://github.com/rustdesk/rustdesk-server) | Its relay and rendezvous server | AGPL-3.0 | Pushed 2026-12-05 | n/a | Not compatible | Study only |
| [openreplay/openreplay](https://github.com/openreplay/openreplay) | Self-hosted session replay with live "Assist" co-browse (web) | Mixed: AGPL-3.0 by default, `ee/` under its own licence, some directories MIT (from repo `LICENSE`) | Pushed 2026-12-18; ~13k stars | Has `tracker/tracker-flutter` and MIT Android/iOS trackers | Per directory: MIT parts compatible; AGPL and `ee/` parts not | Prior art for masking (`sanitize`, automatic password masking in [android-tracker](https://github.com/openreplay/android-tracker), MIT) |
| [rrweb-io/rrweb](https://github.com/rrweb-io/rrweb) | DOM record and replay for the web | MIT | Pushed 2026-12-18; ~20k stars | No (web DOM only) | Compatible | Model for structured, non-pixel capture; not for Flutter Android |
| [apache/guacamole-server](https://github.com/apache/guacamole-server) | Clientless remote desktop gateway | Apache-2.0 | Pushed 2026-12-15 | No | Compatible | Reference for a browser viewer and a server-side gateway; device-level, so not a competitor |
| [livekit/livekit](https://github.com/livekit/livekit) + [client-sdk-android](https://github.com/livekit/client-sdk-android) | WebRTC SFU and client SDKs | Apache-2.0 | Pushed 2026-12-17 / 2026-12-16 | Building block, not a support product | Compatible | Possible transport base (see [02](02-webrtc-dependency-comparison.md)) |
| [jitsi/jitsi-meet](https://github.com/jitsi/jitsi-meet) | Video conferencing | Apache-2.0 | Pushed 2026-12-18 | No (meeting product) | Compatible | Not a direct competitor |

## B. Commercial embeddable SDKs

Pricing was not checked for any vendor; none publishes a price we verified, so the matrix makes no pricing claim. "Self-host" means the vendor documents a self-hosted or on-premises option.

| Vendor | Product | Flutter | Android app-only scope | Masking | Self-host | Licence of SDK | Evidence |
|---|---|---|---|---|---|---|---|
| Cobrowse.io | Mobile co-browse SDK | Yes: `cobrowse_sdk_flutter` 0.0.27, 2026-11-30 [O] | In-app sessions [A]; docs also list "Universal Cobrowse" and "Full device capabilities" [O, docs nav] | `Redacted(child: …)` widget; views outside Flutter via native delegate [O] | Yes: "self-host in their own cloud accounts, run in their on-premises data centers" [O] | Flutter wrapper tagged Apache-2.0 on pub.dev [O]; native SDK and service are commercial [A] | [Flutter redaction](https://docs.cobrowse.io/sdk-features/redact-sensitive-data/flutter), [self-hosted](https://cobrowse.io/features/self-hosted-deployments), [pub.dev](https://pub.dev/packages/cobrowse_sdk_flutter) |
| Upscope | Co-browse SDKs (web, iOS, Android, Flutter, React Native) | Yes: `upscope_flutter` 2025.11.1, wraps native SDKs [O] | App-level; a "full device screen sharing" docs page appeared in search results [A, page not opened] | "Element Masking" docs section [O, docs nav] | Docs nav lists "On-premise" [O] | Commercial [A] | [Android install](https://cobrowsingapi.com/docs/sdk/android/installation) (API 26+, Kotlin 2.1+ [O]), [pub.dev](https://pub.dev/packages/upscope_flutter) |
| TeamViewer | Mobile SDK (Tensor add-on) | Not checked | Yes: shares the company's own app, not the whole device; "incoming push notifications are not visible" [O] | Not checked | Not checked | Commercial; needs Tensor licence with Mobile SDK add-on [O] | [KB 105845](https://community.teamviewer.com/English/kb/articles/105845-teamviewer-mobile-software-development-kit-sdk) |
| Glance | Mobile SDK for iOS and Android, with "Android Masking Best Practices" | Not checked | In-app [A] | Yes, documented masking pages [O, docs nav] | Not checked | Commercial [A] | [Mobile SDK](https://help.glance.cx/mobile-app-sharing/) |
| BeyondTrust | Remote Support SDK for iOS and Android | Not checked | App screen viewing [A, from search summary] | Not checked | Appliance-based product line [A] | Commercial [A] | [Mobile SDK guide](https://docs.beyondtrust.com/rs/docs/mobile-sdk) |
| Zoho Assist | Mobile SDK for iOS and Android (2019 blog) | Not checked | Screen sharing; remote control on some Android OEMs only [A, search summary; blog confirms screen sharing and remote control [O]] | Not checked | Not checked | Commercial [A] | [Zoho blog](https://www.zoho.com/assist/blog/supporting-mobile-devices-is-an-easier-job-now-with-our-mobile-sdk-for-ios-and-android.html) |

Not found in this pass: LogMeIn Rescue and Surfly mobile SDK specifics. Their absence here is a gap in the search, not evidence they lack features.

## C. Prior art for masking (session replay SDKs, not competitors)

These record rather than stream live, but they solve the same "mask before pixels leave the device" problem on Flutter and Android.

| Project | Licence [O] | Activity [O] | Relevant observation [O] |
|---|---|---|---|
| [getsentry/sentry-dart](https://github.com/getsentry/sentry-dart) (`sentry_flutter` 10.8.0) | MIT | Pushed 2026-12-18 | Masks default components "on a best-effort basis"; can pause touch tracking around sensitive content ([docs](https://docs.sentry.io/platforms/dart/guides/flutter/session-replay/)) |
| [getsentry/sentry-java](https://github.com/getsentry/sentry-java) (Android) | MIT | Pushed 2026-12-18 | Offers a "Canvas" screenshot strategy that "always masks text and images" and is recommended for strict PII ([docs](https://docs.sentry.io/platforms/android/session-replay/)) |
| [PostHog/posthog-flutter](https://github.com/PostHog/posthog-flutter) | MIT (`LICENSE` file; GitHub reports NOASSERTION) | Pushed 2026-12-18 | Flutter session replay (masking not examined in detail) |
| [DataDog/dd-sdk-flutter](https://github.com/DataDog/dd-sdk-flutter) (`datadog_session_replay` 1.0.0-preview.18) | Apache-2.0 | Pushed 2026-12-17 | Flutter session replay, still preview |

[I] Lesson: established vendors describe masking as "best effort". AppAssist's stronger claim (fail closed, zero leaks in tests) is a differentiator only if the spike shows it is achievable; otherwise the PRD must soften it and say so.

## D. Infrastructure components

| Component | Licence [O] | Activity [O] | Compatibility [I] |
|---|---|---|---|
| [coturn/coturn](https://github.com/coturn/coturn) | BSD-3-Clause text in `LICENSE` (GitHub reports NOASSERTION) | Pushed 2026-12-17 | Compatible; runs as a separate service |
| [pion/turn](https://github.com/pion/turn) | MIT | Pushed 2026-12-10 | Compatible (Go; alternative TURN server) |
| [fzyzcjy/flutter_rust_bridge](https://github.com/fzyzcjy/flutter_rust_bridge) (crate 2.13.0) | MIT | Pushed 2026-12-17 | Compatible |
| [tokio-rs/axum](https://github.com/tokio-rs/axum) (crate 0.8.9) | MIT | crates.io updated 2026-04-14 | Compatible |
| [rustls](https://github.com/rustls/rustls) (0.23.49) | Apache-2.0 OR ISC OR MIT | crates.io updated 2026-12-11 | Compatible |

## Licence policy implications [P]

- Allowed without review: MIT, Apache-2.0, BSD-2/3-Clause, ISC, Zlib, Unicode-3.0.
- Allowed with review (file-level copyleft, keep modifications open): MPL-2.0.
- Allowed only as a separate process or dynamically linked with relinking honoured, after review: LGPL-2.1+ (GStreamer).
- Not allowed in SDK or server binaries: GPL, AGPL, SSPL, BUSL, Elastic Licence, "source available".
- Enforce with `cargo-deny` licences and advisories checks once code exists; generate an SBOM per release.
- Codec patents are separate from copyright licences (see ADR-003).
