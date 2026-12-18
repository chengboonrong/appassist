# 04 Threat model (STRIDE plus data flows)

Scope: MVP view-only (PRD P01 to P09). Remote input (P10), diagnostics (P11), recovery (P12) and the agent API (P13) need their own threat model before they are scheduled. Labels as in [README](README.md); this is a design-time model, so most mitigations are [P].

## Assets

| ID | Asset | Sensitivity |
|---|---|---|
| AS1 | Screen frames (raw RGBA before masking) | Highest: may contain personal, payment or credential data |
| AS2 | Encoded, masked frames in transit | High: masking may be incomplete |
| AS3 | Pairing codes | Medium: short-lived, grant a path to a session |
| AS4 | Operator OIDC tokens and server session cookies | High |
| AS5 | TURN credentials (time-limited) | Medium |
| AS6 | Audit log (session metadata, operator and tenant IDs, timestamps, outcome) | Medium: personal data about operators and users |
| AS7 | Mask registry and SDK config in the host app | Medium: wrong config leaks AS1 |
| AS8 | Server signing keys, TLS keys, release-signing keys | Highest for integrity |

## Actors

End user (device holder, consents), third parties visible on screen (did not consent), operator (authenticated), administrator, AppAssist server operator (the self-hosting organisation), network attacker, malicious host-app dependency, malicious operator, attacker with a stolen device.

## Data flows and trust boundaries

```
 [Device: host app process]                          TB1: device / network
   Flutter UI ─(DF1 layer tree)─▶ Capture (Dart)
   Capture ─(DF2 RGBA + mask geometry, in-process)─▶ Mask ─▶ Encoder (MediaCodec)
   Encoder ─(DF3 encoded frames, FFI)─▶ Rust SDK core
   Consent UI ◀─(DF4 operator identity, scope)── Rust SDK core
 ───────────────────────────────── TB1 ───────────────────────────────────
   Rust SDK ─(DF5 signaling over TLS/WebSocket)─▶ AppAssist server     TB2: server
   Rust SDK ═(DF6 DTLS-SRTP media, direct or via TURN)═▶ Browser console
   Rust SDK ─(DF7 TURN allocate, time-limited creds)─▶ coturn          TB3: relay
 [AppAssist server]  ─(DF8 OIDC auth code + PKCE)─▶ Identity provider   TB4: IdP
                     ─(DF9 audit writes)─▶ SQLite (server host)
 [Browser console]   ◀─(DF10 console JS, HTML over TLS)── AppAssist server
                     ─(DF11 signaling over TLS)─▶ AppAssist server
                     ═(DF6)═ media from device
```

TB0 (inside the host process) is not a security boundary against the host app itself: a malicious host app or dependency can read AS1 directly, with or without AppAssist [I]. AppAssist only promises not to *add* exposure.

Media (DF6) is end-to-end between device and browser under DTLS-SRTP; TURN relays ciphertext. Peer authentication relies on fingerprints carried over DF5/DF11, so the server is trusted for peer binding (stated in ARCHITECTURE).

## STRIDE by element

| ID | Element / flow | STRIDE | Threat | Mitigation [P] | Test |
|---|---|---|---|---|---|
| T-S1 | DF5/DF11 signaling | Spoofing | Attacker poses as an operator | OIDC login for operators; server checks role and tenant on every message; session cookies `Secure`, `HttpOnly`, `SameSite=Strict` | G1.4 |
| T-S2 | Pairing (AS3) | Spoofing | Guessing a live code | ≥6 digits from a CSPRNG, ≤10 min life, single use, operator must be signed in, ≤5 failures per code and per operator per minute, lockout logged | G1.2 |
| T-S3 | DF4 consent UI | Spoofing | Server or attacker shows a fake operator identity | Identity shown comes from the server's signed session offer; document that a compromised server can lie (trust boundary) | Review |
| T-S4 | DF6 | Spoofing | Media peer is not the authenticated console | Bind DTLS fingerprints to the authenticated session in signaling; reject a mismatch | G4.4 review; add an integration test in M3 |
| T-T1 | DF2 mask path | Tampering | Race between mask registry change and readback | Same-frame geometry, registry revision check, drop on mismatch (ADR-004) | Spike T4, G2.1 |
| T-T2 | DF10 console | Tampering | Compromised server or CDN alters console JS to exfiltrate frames | Serve console from the AppAssist server only, strict CSP, Subresource Integrity, signed release artefacts | G4.4 review |
| T-T3 | DF9 audit | Tampering | Admin or attacker edits audit history | Append-only table, hash chain, export with chain head | G3.6 |
| T-T4 | Protocol | Tampering | Replayed or reordered control messages | Per-session monotonic sequence, reject old or duplicate sequence, bounded size, schema validation | G1.5 |
| T-R1 | Audit | Repudiation | Operator denies viewing a session | Log operator ID, tenant, consent time, scope, start, stop reason, duration; no pixels | G3.6 |
| T-I1 | AS1 | Information disclosure | Unregistered sensitive content sent | **Mask by default** for text inputs, obscured text, platform views and textures (audit F1) | Spike T4, G2.1 (unregistered canary) |
| T-I2 | AS1 | Information disclosure | Foreign content (notifications, other apps, IME) | In-process Flutter capture only; no MediaProjection (ADR-001) | Spike T6, G2.2 |
| T-I3 | AS1 | Information disclosure | Third-party data on screen (customers at a POS) | Pilot-specific masking review; on-screen notice; legal review (D2) | Pilot checklist |
| T-I4 | DF6 / fallback | Information disclosure | If a WebSocket relay fallback is added, the server sees decrypted frames | Off by default; documented; never stored; or not built (ADR-002) | Review |
| T-I5 | Logs | Information disclosure | Frames, tokens or PII in logs or crash reports | Logging deny-list; no frame buffers in `Debug` impls; test that logs contain no canary or token | G3.6 |
| T-I6 | Queues | Information disclosure | Frames queued before stop are sent after stop | Stop clears queues and closes the track before acknowledging; 250 ms deadline | G3.1 |
| T-I7 | Stolen or shared device | Information disclosure | Session continues after lock or handover | Lock or background ends the session; no auto-resume (P05) | G3.2 |
| T-D1 | Server | Denial of service | Flood of pairing or signaling | Rate limits per IP, per operator and per tenant; message size caps; timeouts | G1.2, G1.5 |
| T-D2 | SDK in host | Denial of service | SDK starves or crashes the host app | Bounded queues (1 frame capture, small encode queue), drop under load, `catch_unwind` at every FFI entry, no blocking on UI thread | Fault-injection gate G2.6 |
| T-D3 | TURN | Denial of service | Open relay abuse | Time-limited REST credentials, per-user quotas, deny relay to private ranges | G3.4, G4.4 |
| T-E1 | Roles | Elevation of privilege | Operator reaches another tenant's sessions or admin functions | Tenant-scoped queries, role checks server-side, negative tests | G1.4 |
| T-E2 | Future control (P10) | Elevation of privilege | View consent reused for input | Separate consent and capability token; not in MVP | P10 threat model |
| T-E3 | Supply chain | Elevation of privilege | Malicious crate or Pub package | Lockfiles, `cargo-deny`/`cargo-audit`, SBOM, minimal dependency set, signed releases | G1.6, G4.5 |

## Privacy and legal threats (beyond STRIDE)

| ID | Threat | Status |
|---|---|---|
| L1 | No lawful basis or role analysis for processing screen data in the pilot jurisdiction | **Open blocker** (D2) |
| L2 | Payment card data visible during POS sessions brings remote viewing into PCI DSS scope [A] | **Open blocker for POS pilot** (D3) |
| L3 | Employee monitoring rules if users are staff [A] | Open (D2) |
| L4 | Audit retention period without a jurisdictional basis | Open (D8) |
| L5 | App store disclosure duties for screen data [A] | Check before pilot |

## Residual risks the project must state publicly

- A compromised AppAssist server can impersonate operators, MITM peer binding and serve malicious console code.
- A compromised device or host app can read the screen regardless of AppAssist.
- Frames already delivered to an operator cannot be recalled.
- Masking is only as good as the layer-tree inspection; content drawn outside Flutter's layer tree is blocked, not shown.
