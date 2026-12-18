# 06 Architecture decision records (all Proposed)

Every ADR below is **Proposed**. None is accepted until the owner approves it and, where noted, the spike ([03](03-capture-encoding-spike-design.md)) produces the evidence it depends on. Format: context, decision, alternatives, consequences, evidence, what would change the decision.

---

## ADR-001 Capture: in-process Flutter layer capture

**Context.** P01 requires app-only capture where other apps and notifications never appear. ARCHITECTURE prefers a bounded Flutter subtree and says MediaProjection is not automatically safe.

**Decision.** Capture the app's Flutter content in-process from a root `RepaintBoundary` (spike mode A) or a composited capture scene with masks drawn in (mode B); pick A or B by spike results T1 to T4, preferring B if it passes, because masked pixels then never exist in the readback buffer.

**Alternatives.**
- MediaProjection: rejected for MVP. Android 14 (API 34) app screen sharing lets the user choose the app, not the calling app, and the projection starts at full-screen size ([O] [Android docs](https://developer.android.com/media/grow/media-projection)); the feature ships on Android 14 QPR2 or higher devices ([O] [Android 14 features](https://developer.android.com/about/versions/14/features)). Masks would be applied to already-composited pixels. The app "must request user consent before each media projection session" ([O] same page).
- Paint-command streaming (as in remote_app_control, [O] its README): kept as **option C**. No video codec, small idle traffic, text is sent as data. Downsides [I]: the browser must re-render Flutter paint operations faithfully, text and images are sent as structured data (easier to extract than pixels), and the protocol couples AppAssist to Flutter's rendering model. Chosen instead of video only if spike T1 to T3 fail for A and B.

**Consequences.** App-only by construction [I]; native platform views, textures and secure content are never captured and must be blocked (ADR-004); content outside the Flutter view (system IME, system dialogs) never appears, which also means the operator cannot see the soft keyboard [I].

**Changes if.** Readback cost fails T1/T2 on the low-end device at 960 px long side.

---

## ADR-002 Transport: standard WebRTC, Rust stack chosen by spike

**Context.** ARCHITECTURE requires standard WebRTC to a browser, TURN, no custom crypto. See [02](02-webrtc-dependency-comparison.md).

**Decision.** Use WebRTC with **webrtc-rs** as the primary candidate and **str0m** as the alternative; choose by spike S5 (T9). Fallback: LiveKit's libwebrtc bindings. Media is DTLS-SRTP peer-to-peer with coturn relay.

**Alternatives.** str0m (no built-in TURN client [O]); libwebrtc bindings (heaviest [A]); GStreamer (LGPL, footprint); Pion (Go runtime); WebSocket media relay through the server (simplest NAT traversal on 443, but the server would see decrypted frames, which contradicts ARCHITECTURE's "TURN relays encrypted packets").

**Consequences.** AppAssist owns encoder integration and RTP timing. TURN over TLS needs upstream work in webrtc-rs (#1005 [O]) or a documented limitation.

**Changes if.** Neither Rust stack passes T9, or Android network-change handling is unstable.

---

## ADR-003 Codec: device hardware encoder through MediaCodec, no bundled software encoder in MVP

**Context.** Browsers decode H.264 and VP8 in WebRTC [A, well known; verify per browser version in S5]. H.264 has patent-pool obligations; Cisco covers MPEG LA royalties only for its distributed OpenH264 binary, not source builds ([O] [OpenH264 FAQ](https://www.openh264.org/faq.html)). Android's CDD sets requirements for H.264 and VP8 encoders *if* a device supports them ([O] [Android 16 CDD §5.2.2, §5.2.3](https://source.android.com/docs/compatibility/16/android-16-cdd)).

**Decision.** Encode with the device's `MediaCodec` hardware encoder: H.264 Constrained Baseline first, VP8 second, chosen per device from `MediaCodecList`. Ship no software encoder in the MVP; devices without a working hardware encoder are reported as unsupported.

**Alternatives.** Bundled OpenH264 (BSD-2, but patent coverage only for Cisco's binary, which an SDK cannot easily download at runtime under app store rules [A]); bundled libvpx VP8 (BSD-3-Clause [A, check its LICENSE]; larger SDK, more CPU [A]); AV1/VP9 (weaker hardware encoder coverage on low-end devices [A]).

**Consequences.** Smaller SDK and less CPU; some low-end devices may be unsupported; legal review still needed on whether using the platform's encoder leaves any obligation with AppAssist or host apps [A].

**Changes if.** T7 fails on a pilot device, or legal review says otherwise.

---

## ADR-004 Masking: default-deny, same-frame geometry, fail closed

**Context.** Audit F1 and F7. P03 requires masking before encoding and fail-closed behaviour.

**Decision.**
1. Masked by default: every editable text field, every obscured text field, every platform view, every texture layer. Developers may unmask specific widgets explicitly; unmasking is logged at init.
2. Developers register extra masks with a wrapper widget.
3. Mask geometry is collected in the same post-frame callback that starts the capture, and mask rectangles are applied to the capture scene (mode B) or the RGBA buffer before the encoder (mode A).
4. Drop the frame and send a "privacy hold" placeholder on any uncertainty: detached or unlaid-out mask target, non-axis-aligned transform, unresolved platform view bounds, registry revision change, orientation or size change during capture, or any exception (full list in [03](03-capture-encoding-spike-design.md)).
5. Masks are opaque solid fills (no blur; blur can be reversible [A]) with a 2-logical-pixel margin.

**Alternatives.** Opt-in registration only (current PRD; leaks by omission). Blur (weaker). Server-side masking (pixels already left the device; violates P03).

**Consequences.** Operators see more blocked areas; developers must unmask deliberately. A02 and spike T4 test an *unregistered* canary.

**Changes if.** Spike T13 shows privacy-hold frames above 5 % during navigation; then improve timing, never relax the rule.

---

## ADR-005 Server: single Rust binary (Axum), SQLite, single node

**Context.** ARCHITECTURE: Axum signaling and control, SQLite for single-node metadata, coturn for relay, external OIDC.

**Decision.** Accept as written. Tenant ID on every row and every query from day one (cheap), but the MVP ships with one organisation per deployment and no tenant-admin UI unless the owner decides otherwise (D6). Audit table append-only with a hash chain (audit F12).

**Alternatives.** PostgreSQL (better for HA, heavier to self-host); multi-tenant SaaS shape (out of scope).

**Consequences.** Simple backup (file copy with SQLite online backup); HA deferred.

---

## ADR-006 Identity: external OIDC only

**Context.** P06 and ARCHITECTURE: no custom passwords or crypto.

**Decision.** Operators and admins sign in through any standards-compliant OIDC provider using authorisation code flow with PKCE; the server validates ID tokens and maps a configured claim to roles. Document and test against one self-hostable open-source provider (owner picks, D9) and one hosted provider.

**Consequences.** No local accounts; air-gapped installs must run their own IdP.

---

## ADR-007 FFI: flutter_rust_bridge for control, a narrow C ABI for frames

**Context.** ARCHITECTURE ffi crate: stable ownership, buffer lifetime, panic containment, async callbacks.

**Decision.** Use `flutter_rust_bridge` (MIT, active [O]) for the control API and state stream. Move frame buffers through a narrow, hand-written FFI path that passes a pointer and length with explicit ownership transfer, so each frame is copied at most once from Dart to Rust [A: confirm in spike S4 that this is the copy count]. Every FFI entry point wraps `catch_unwind`; a panic ends the session and reports an error, never aborts the host [P].

**Alternatives.** Hand-written `dart:ffi` for everything (more code to own); platform channels (copies, slower).

---

## ADR-008 Licence and dependency policy

**Context.** HANDOFF: Apache-2.0 proposed; dependency audit required. No `LICENSE` file yet [O].

**Decision (proposal for owner).** Apache-2.0 for SDK, server and console, with the dependency policy in [01](01-competitor-licence-matrix.md) enforced by `cargo-deny` and an SBOM per release. Add the `LICENSE` file only after the owner approves (D4). Contributions under the inbound-equals-outbound rule of Apache-2.0 §5; DCO sign-off proposed rather than a CLA.

**Consequences.** Permissive; patent grant included. AGPL and GPL code (RustDesk AGPL-3.0, Janus GPL-3.0 [O] [repo](https://github.com/meetecho/janus-gateway)) can be studied but not copied.
