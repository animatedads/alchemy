# ooRexx SIP v0.1-dev23

## dev23 — Crypto 0.8.6 and r13938 qualification refresh

- Rebase the declared shared Crypto dependency from 0.8.5 to current estate 0.8.6.
- Requalify native OpenSSL, direct Foreign Runtime and shared Crypto dispatch on ooRexx 5.3.0 r13938, including RFC 8032 Ed25519 sign/verify vectors and binary inputs.
- Focused benchmark evidence is in qualification/DEV23.txt. Full Autobuild, Java bridge and emulator service launch gates remain separate.

## dev22 — actual duplex PCM media

- Per-confirmed-call `SipMediaStream` with independent RX/TX, bounded in-memory
  queues, atomic backpressure and 20 ms native-monotonic TX pacing.
- Real UDP PCMU/PCMA with shared RTP dev8; no SIP-owned codec or socket.
- Strict negotiated-peer and SSRC filtering, not SRTP. BYE joins worker before
  releasing endpoint. No application or speech callbacks in media activity.
- Native, Foreign Runtime and Crypto authentication remain selectable. All
  12 JAIN-SIP/BSF4ooRexx scenarios now include actual nonzero RTP media.
- See [PCM API, application example, Speech seam and limitations](docs/PCM_STREAM_DEV22.md).
  Requires RTP dev8 acceptance first; full core and Java evidence in qualification/DEV22.txt.

## dev21 — canonical estate zonal admission

- Resolve the SIP Digest secret through Identity Directory and Secret Broker,
  consume the verified native Digest challenge, then invoke the shared
  ApplicationAuthorization protected admission method before native
  registration/dialog allocation or RTP endpoint creation. A valid Digest without
  a current role, zone and METHOD permission is a generic SIP 403.
- A random server-only session credential is bound to the exact provisioned
  principal and verified request; it is retired on exit. No SIP-supplied role,
  account state, country, scope or permission is trusted.
- The estate launcher requires zonal configuration and deployment-owned route/data
  evidence through the shared estate authority. It preflights native shared Crypto
  SHA-256 and HMAC-SHA-512 before loading bootstrap policy.
- SipEstateCredentialProvider remains a legacy fixture/migration path, not the
  estate launcher default. Standalone credentials remain separately qualified.
- See [Zonal admission](docs/ZONAL_ADMISSION_DEV21.md), qualification/DEV21.txt,
  and the independent JAIN-SIP normal/loss suites.


## dev20 — fail-closed accelerated cryptographic variants

- Native OpenSSL remains default (fastest for short SIP requests).
- Select direct Foreign Runtime or shared Crypto-backed execution for the
  existing SIP Digest, transaction fingerprint, secure nonce/tag and
  constant-time comparison paths. Shared Crypto SHA-256 uses per-call
  completion/provider evidence; unsupported primitives bind to standard
  OpenSSL via Foreign Runtime, without interpreted or remote fallback.
- Detached Ed25519 sign/verify uses the shared native Crypto provider; no
  SIP Identity/STIR/SHAKEN signing is claimed.
- Gate exercises independent wire credentials for all three algorithms,
  provider failure, binary data, concurrent activities and timings; the
  Java bridge runs all three backends with and without packet loss.
- Fixes early millisecond rounding of INVITE timer wait.

See [Crypto acceleration](docs/CRYPTO_ACCELERATION_DEV20.md) for configuration,
limits and qualification.

## dev19 — independent Java SIP peer and UDP transaction reliability

- Exact byte-identical retries on the same UDP peer/branch/sent-by/method
  replay the cached response without creating a new registration, call or lease.
  Changed requests on the same key get 400; new transactions still authenticate.
- Bounded 4096 transaction entries, 32-second monotonic retention, 16 KiB
  request limit. Requests require RFC3261 magic-cookie Via and matching CSeq.
  No request wire payload is retained in the cache; only SHA-256 fingerprint
  and reply. Accepted call offer removes Authorization and Proxy-Authorization.
- INVITE 2xx response resends until matching ACK with 500 ms initial delay,
  exponential backoff capped at 4 s, 32 s deadline. Unacknowledged calls
  release local resources on expiry. BYE must have CSeq greater than INVITE.
- The event loop must call poll continuously. It shortens receive waits to
  service pending timers. No new private signalling socket or RTP coupling.
- Real BSF4ooRexx 850 / NIST JAIN-SIP client tests normal operation and
  intentional loss of REGISTER 401, REGISTER 200, INVITE 200 and BYE 200.
  See docs/JAVA_INTEROP_DEV19.md; test dependencies are not runtime dependencies.

Partial RFC3261 UDP reliability only, not a full transaction/dialog state machine.
CANCEL while ringing, re-INVITE/UPDATE, client-side timers, full registrar
semantics, TLS, IPv6 and COTS production qualification remain open.

## dev18 — authenticated registrar and call admission recovery

The October Git source was incomplete: the 999-line `sip.cls` ended inside
`inviteRequest`. Restored its verified Library dev17 continuation, then hardened
the native and ooRexx boundary. REGISTER and initial INVITE **always** require
valid SIP Digest, including unknown/unconfigured users. Challenges are bounded,
single-use, expire after 60 seconds and are bound to the expected identity,
method and observed UDP endpoint. Correctly authenticated users can still use
OPTIONS/ACK and valid in-dialog BYE; BYE must match peer and dialog tags.
Exact duplicate UDP retransmission was not transaction-cached in dev18; dev19 adds the bounded cache described above.

For historical dev18/legacy fixture admission use `SipEstateCredentialProvider` with real IdentityDirectory,
SecretBroker and RFDirectoryRoles. Bind application scope SIP and roles
SIP_REGISTER and SIP_INVITE to explicit active directory groups. Do not create
a duplicate password store or use web-session bearer credentials on SIP.
Secret acquisition is per request; the lease is retired and the native cached
credential removed. Provider failure and role removal deny future admission.
The standalone local-credential method remains useful for isolated fixtures.

As of dev21, examples/estate_registrar.rex requires a trusted zonal bootstrap
(see the dev21 contract above); it does not accept a ROLES-only bootstrap.
This is an isolated candidate, **not an Internet-ready proxy/PBX**. No production
directory, deployed listener, PSTN route, COTS softphone or TLS/SRTP qualification
is claimed. See docs/DEV18_LAUNCH_GATE.md and qualification/DEV18.txt.

`bash qualification/run_autobuild.sh` runs the Git dependency gate with
ALCHEMY_REPO_ROOT and OOREXX_ROOT; the separate full environment suite consumes
optional telemetry recovered from Library.

## dev16 — outbound user-agent call origination

Dev16 adds an outbound SIP client dialog without collapsing call control or media into one object. `SipClient~invite()` sends INVITE+SDP, receives a successful final response, sends ACK, then returns the ordinary independent `SipCall` graph. The returned call has a separate `SipClientDialog` for BYE/dialog signalling, `SipCallControl`, AudioIn, AudioOut, RTP endpoint, RTP receiver and RTP sender.

The client dialog does not own the application control or media lifecycles. `dialog~bye()` signals remote call termination; resource release remains explicit through the call graph. The current slice offers PCMU/PT0 or PCMA/PT8 narrowband RTP and consumes the remote `m=audio` port/payload from SDP.

# ooRexx SIP v0.1-dev16

Dev15 adds an optional Speech PCM integration seam without turning a SIP call into one object. `SipSpeechRecognitionConsumer` adapts decoded `SipInboundAudio` frames into a caller-owned Speech STT stream; `SipSpeechSynthesisProducer` adapts a caller-owned Speech TTS stream into RTP-sized 8 kHz S16LE frames for `SipOutboundAudio`. Neither adapter owns SIP control, RTP transport, STT/TTS stream lifetime, or pacing.

Dev15 also consumes Instrumentation Mesh dev8 additive correlation context. SIP and RTP events continue to use the explicit call correlation ID, while each retains its own source authority and object context. Causation is carried only when explicitly supplied; it is never inferred from timestamps or co-location.

## dev10: shared SocketProvider transport boundary

SIP no longer acquires UDP sockets directly with RxSock. Both SIP signalling and
the shared RTP layer acquire their UDP carrier through `SocketProvider`. The
protocols still own their wire formats, state machines and logging; SocketProvider
owns carrier selection/acquisition.

The default local profile registers `RxSockUdpBinding`, while callers may inject
an already configured `SocketProvider`/`SocketSelector`. This keeps SIP aligned
with the same shared socket boundary now used by XTP and NORM without merging
those protocols into one object model.

# ooRexx SIP v0.1-dev9

SIP registrar/UAS and user-agent client for ooRexx 5.3.

## dev9: RTP moves to the shared transport/media layer

RTP is no longer implemented as a private SIP transport.  SIP now performs SIP
signalling, dialog/control work and SDP negotiation only.  Once an INVITE offer
has been accepted, it binds the negotiated media parameters to the external
`rtp/0.1` package:

```text
SIP / SDP                         shared RTP
--------                          ----------
INVITE offer                      RtpEndpoint
codec/port negotiation       ->   RtpReceiver
200 OK + local RTP port           RtpSender

SipCall (correlation only)
  +-- SipCallControl
  +-- SipInboundAudio  -> RtpReceiver
  +-- SipOutboundAudio -> RtpSender
  +-- RtpEndpoint
  +-- RtpReceiver
  +-- RtpSender
```

`RtpEndpoint`, `RtpReceiver` and `RtpSender` are shared objects from
`oorexx_rtp_v0.1-dev1`; they are not SIP classes.  The same RTP package can be
used by RTSP, media tools, gateways or other protocols without importing SIP.

The shared RTP endpoint is deliberately aligned with the current SocketProvider
/XTP direction: transport acquisition is a provider boundary, not application
logic.  dev1 of the RTP package has a native UDP endpoint provider for the audio
hot path.  Its public object contract is carrier-independent so a later
`SocketSelector` datagram endpoint can replace that provider without changing
SIP, STT, TTS or recorder objects.

## SIP signalling

SIP UDP signalling remains ooRexx + RxSock. `SipUdpTransport` owns the ordinary
SIP datagram socket and preserves peer addresses for `rport`/`received` handling.
The native `oorexx_sip` package now contains SIP parsing, response construction,
Digest primitives and SDP negotiation; it contains no RTP packet send/receive
API in its public package table.

## Call object rule

A call is not one object. Correlation does not imply ownership. Call control,
inbound application audio, outbound application audio, RTP endpoint, RTP receive
and RTP send all retain separate identity, lifecycle and failure state.

Inbound audio supports named consumers (STT, recorder, monitor, speaker, etc.).
Outbound audio supports named producers with one explicit active selection
(TTS, microphone, file, generator, etc.). Stopping a consumer/producer or RTP
receiver/sender does not implicitly tear down the others.

## Registrar / authentication

* REGISTER and OPTIONS run through RxSock.
* Digest authentication supports MD5, SHA-256 and SHA-512-256, with SHA-256 as
  the default.
* Contact-level `;expires=` is honoured ahead of the general `Expires` header.
* RFC 3581-style `rport`/`received` response information is filled from the
  actual datagram source.
* Successful registrations are represented by queryable
  `SipRegistrationBinding` objects.
* Auth rejection evidence includes a machine-readable reason.

## Observability

SIP and shared RTP objects emit independent structured events into the same
`recordEvent(Directory)` sink boundary.  The production adapter remains the
shared ooRexx Logging Framework v0.7.  Shared logging correlates the graph; it
does not turn it back into one object.

## Build

Build shared RTP first:

```sh
cd ../oorexx_rtp_v0.1-dev1
make OOREXX_ROOT=/path/to/extracted/usr/local
```

Then SIP:

```sh
make OOREXX_ROOT=/path/to/extracted/usr/local
```

Runtime:

```sh
export LD_LIBRARY_PATH="/path/to/oorexx_rtp/build:$PWD/build:/path/to/oorexx/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXX_PATH="/path/to/oorexx_rtp/src:$PWD/src${REXX_PATH:+:$REXX_PATH}"
rexx examples/registrar_audio_sink.rex
```

The code and qualification target the user-supplied ooRexx 5.3.0 r13196 Ubuntu
x86-64 runtime.

## dev12 — Instrumentation Mesh

`src/sip_instrumentation.cls` integrates SIP and shared RTP with
`instrumentation.mesh/0.1`. It projects the existing structured event stream into
bounded operational counters/gauges without replacing Alchemy Log and without
creating another transport. `SipEventFanoutSink` allows forensic logging and
operational instrumentation to consume the same events independently.


## dev14 — socket isolation telemetry joins SIP/RTP instrumentation

SIP can now build its shared SocketProvider through `SipSocketFactory~observedProvider(observer)`. The UDP binding is decorated by `socket.telemetry/0.1` before either SIP signalling or the shared RTP endpoint acquires it. The same provider therefore observes both signalling and media carrier activity without merging SIP, RTP, audio or socket lifecycle.

The socket observer is intentionally a separate authority from `SipInstrumentationSink` and `RtpInstrumentationSink`. A caller may use `SocketInstrumentationObserver` to project carrier acquisition/I/O gauges into Instrumentation Mesh while Alchemy Log retains forensic protocol events. Payload and peer identity remain excluded by the Socket Telemetry default policy.

## dev17 — LDAP Identity / Secret Broker authentication boundary

The registrar can now consume an injected `SipCredentialProvider`. The optional `SipLdapIdentityCredentialProvider` resolves active Identity Directory principal/credential metadata and materializes `SIP_DIGEST_SECRET` only through Secret Broker long enough to provision the SIP Digest engine. Provider/identity failure is fail-closed and invalidates an earlier cached secret before verification. LDAP remains identity authority, SIP remains Digest protocol authority, and neither owns call/RTP/media lifecycle. See `docs/LDAP_IDENTITY_DEV17.md`.