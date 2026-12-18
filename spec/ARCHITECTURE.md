# Technical architecture v0.2.0
Aligned with owner decisions D1 to D12 (accepted 2026-12-18, [docs/phase0/09](../docs/phase0/09-open-decisions.md)). ADR-001 to ADR-008 in [docs/phase0/06](../docs/phase0/06-adrs.md) remain Proposed.

## Boundaries
Flutter adapter (capture, masking geometry, lifecycle) -> Rust SDK (session state, policy, bounded queues, transport, telemetry) -> browser WebRTC viewer. Rust Axum signaling/control server handles identity, pairing, authorization and audit; coturn handles relay when direct connectivity fails. Media is DTLS-SRTP between endpoints in the proposed peer-to-peer design; TURN relays encrypted packets. TLS protects signaling; trusted signaling and authenticated peer binding are necessary. Do not claim protection against compromised signaling or endpoint. No server-side media recording. Use standard WebRTC rather than inventing crypto or transport.

## Capture feasibility gate
Prototype Flutter RepaintBoundary/toImage for supported app subtree; measure raster/readback overhead, memory copies, native view exclusions, orientation and masks. Compare native app-window capture only if it can enforce app-only scope and pre-transmission masking. Android MediaProjection is not automatically safe for app-only capture. Prefer hardware encoding via platform APIs where practical; benchmark software fallback and codec interoperability (VP8/H.264 candidate; audit patent/distribution obligations). Masking is default-deny (PRD P03): text inputs, obscured fields, platform views and texture layers are masked unless the developer explicitly unmasks them. Fail closed if masking/capture geometry cannot be guaranteed. No OS permission bypass. Browser viewer uses standard WebRTC APIs.

## Rust workspace (start small)
- core: session state machine, capabilities, policy and lifecycle.
- protocol: versioned control envelopes and schema validation.
- transport: WebRTC adapter and bounded media queues.
- ffi: stable ownership, buffer lifetime, panic containment, async callbacks.
- server: signaling, auth, pairing, audit and health endpoints.
- sdk/flutter: thin Dart adapter and platform capture/encoding integration.
- dashboard: browser viewer; examples, tests, deployment, docs.
Split diagnostics/recovery/MCP into crates only when implemented. Rust owns shared logic; platform adapters can use Dart/Kotlin/Swift and native APIs. Browser UI may use TypeScript; Rust-first is not a pure-Rust mandate.

## Candidate dependencies
Tokio, Axum, Serde, rustls, tracing, flutter_rust_bridge, str0m or webrtc-rs, coturn, SQLite for single-node metadata. Evaluate WebRTC candidates for browser interoperability, ICE/TURN, data channels, codec interfaces, mobile build size, maintenance and licensing. Select one after spike. OIDC provider for operator identity; no custom password or cryptography implementation. SQLite is internal only; not a host database requirement. No QUIC or semantic rendering in MVP.

## Protocol and lifecycle
States: Idle -> Pairing -> AwaitingConsent -> Connecting -> Viewing -> Ended; any active state can terminate on revoke, lock, expiry or failure. Later add separately authorized Controlling state. Session messages carry protocol version, session ID, sequence, type and bounded payload. Server validates membership, role, expiry and scope on every control operation. Pairing codes are random, short-lived, single-use and rate-limited; not authentication credentials. Bind peer fingerprints to authenticated session negotiation. Reject malformed/oversized messages and replayed control events. Use monotonic local deadlines; no indefinite reconnect. Frame metadata includes orientation, dimensions, frame sequence and mask revision. Never emit unmasked frames while mask state is uncertain.

## SDK contract (illustrative)
initialize(config), requestSupport(), approveSession(scope), stopSession(), registerMask(region), unmask(widget) (explicit, logged at init), dispose(). State stream reports connection and failure reasons. Later registerAction(name, schema, handler) and opt-in log sink. FFI never blocks UI thread; queues bounded, cancellation propagates; no raw secrets in callbacks. SDK feature flags remove unused capabilities.

## Threat model
Malicious operator: RBAC, separate consent, revocation, scope checks. Pairing brute force: entropy, expiry, rate limiting. Cross-tenant access: MVP serves one organisation per deployment (D6), but keeps tenant-scoped queries and negative tests so multi-organisation isolation is an additive change. Screen leaks: pre-encode masking, fail closed, test transitions and overlays. Compromised server: disclose trust boundary, minimize data, authenticated peer negotiation. Malicious network: TLS/DTLS, reject invalid certs. Resource exhaustion: limits, backpressure, timeouts. Supply chain: locked dependencies, SBOM, cargo audit/deny, signed releases. Audit excludes frames, tokens and PII; configurable retention, default 30 days (D8); final default after the pilot privacy review (D2). No hidden capture, shell, file access or unrestricted input.

## Deployment
Single-node Linux deployment with reverse proxy TLS, Rust server, SQLite volume, coturn with time-limited credentials, static dashboard, external OIDC. Outbound device connections only; relay fallback is TURN over TCP on port 443 (D12). TURN over TLS (`turns:`) is not supported in the MVP (webrtc-rs issue #1005), so networks that allow only outbound TLS on 443 may not connect; deployment docs state this limit. No WebSocket media fallback through the server, which would see decrypted frames. Document firewall requirements, backups, retention, upgrade/rollback and health checks. Scale-out and HA later; no guarantee of connectivity behind every firewall.
