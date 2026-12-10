# MVS Alchemy Services — continuity and qualification boundary (updated 2026-10-24)

## Scope and authority

This note augments the GitHub-resident `s370mvs` sphere. It does **not** change
the sphere's System/370 instruction evidence, sealed safety checkpoints or emulator
qualification claims. MVS Alchemy Services (MAS) is a separate consumer of the
emulator/native MVS environment.

The project coordinator currently resolves an external/local `s370mvs` override at
version `0.6-dev1`, archive SHA-256
`fdb9bc7060f7631b6f814c288786f6fbfc3d949cb5cb7eaa23341b3762bb051a`.
That override is not present in GitHub and could not be resolved through the Semantic
Source Store during this reconciliation. This file is therefore the repository
continuity record; it does not pretend GitHub contains the external v0.6 override.

## Current MAS source and artifact

Current reconciled development artifact:

- `mvs_alchemy_services_v0.1-dev3-pre22-current-contracts.zip`
- SHA-256 `3f3bed3da3f9a412de1a69f49e095382c81cfca91312c330c775bbe9afa128ea`
- repository source:
  `packages/mvs_alchemy_services_v0.1-dev3-pre22-current-contracts/`

The repository tree contains the exact PRE22 source/tests/tools/specification and
qualification members imported from the local package tree, except dependency ZIPs
under `reference/`, which remain external and are pinned by SHA-256. The exact ZIP
remains immutable delivery authority and Git publication is not itself a live MVS pass.

## Current contract reconciliation

Reviewed inputs:

- ConnectSelector dev6 — `6ea919552264a8d50db77b2a513990226a869ebbf3ed930e98c055c8175184ae`
- RPC Portfolio dev1 / RpcServiceCore dev1 — `c07d87ebfdaf988ad9a4c2a4e52a8927da29b4e40365fbc7bd0fd544fa7a66fc`
- Instrumentation Mesh dev8 — `47402459e658da6ddb17c65c98010c0acd0e35d43b3a0b01c8c13c835f65d624`
- SerializationSelector v0.5 — `410c152e2771d55ce567cb79d76ca48e49190c39fa580767252d5d9d5a5ada37`
- SMTP Secure Stack dev11 — `95bf988357505e2ab59ec3264d702e9179c99be530cb55248647cf23ac3229bc`
- NoSQLServer v0.91 guarded SQLite candidate — `d4a276007029e66512611ea7e836ca7ab30209b80ac7d46ecf1fba61121f02d0`
- LDAP Identity dev19 candidate — `14d41d9c1cd339ccd99bc1a344b182fdb86ef2b5c30ee6454dd2fbfe1525d8ec`

NoSQLServer v0.91 and LDAP dev19 remain development candidates with their upstream
qualification caveats; MAS must not silently promote them.

## Architectural repair

PRE21 carried a MAS-local `MasRpcCoreConnector`. ConnectSelector dev6 already owns
the qualified `ConnectRpcDispatchAdapter` around `RpcServiceDispatcher`; PRE22
removes the duplicate MAS adapter. MAS publishes an explicit operation allowlist
through `MasRpcServicePublisher`.

Authority remains separated: MAS owns MVS-visible semantics/provider composition;
RpcServiceCore owns registered dispatch; ConnectSelector owns route admission and
uncertain-outcome behavior; JSON-RPC/SOAP/gRPC bindings own protocol envelopes;
SerializationSelector owns representation/schema; Instrumentation Mesh owns
operational observation; Logging v0.7 owns correlated qualification/audit evidence.

The Queue personality remains deliberately unmapped to generic enqueue because MAS
QPUT/QGET/QDEPTH have synchronous reply semantics stronger than an enqueue receipt.

## Qualification truth

PRE22 static reconciliation passed RPC/selector alignment, security/identity checks,
Instrumentation Mesh wiring, HASP shell safety, ASCII `ALCH` wire checks, 22 typed
payload checks, harness shell syntax, assembler/JCL width checks and dependency hashes.

Host runtime integration was **not rerun** during the 2026-10-24 reconciliation
because the required project r13196 runtime was not available in this working
container. PRE21 runtime results remain historical only.

PRE22 is **NOT_RUN live on ED209Z**. PRE12 remains the last recorded live guest
execution attempt: assembly/link progressed and RUN abended S0C4 at X'75'; no guest
request reached the gateway. Subsequent carrier fixes remain unproven until an
unchanged current package runs through JES.

## Identity and authority

Production identity comes from a host authentication/attribution boundary. Guest
user/session IDs, transport address, or guest VERIFIED/AUTHORIZED/EGRESS booleans
do not grant authority. MAILSIGN/MAILSEND require host-attributed principal
authority; signing material never crosses into the guest.

## Next acceptance slice

1. Re-run PRE22 host tests under exact ooRexx 5.3.0 r13196 and pinned dependencies.
2. Submit the unchanged PRE22 archive through the established ED209Z JES path.
3. Preserve first-failure JES spool, Hercules window, Logging v0.7 and Mesh evidence.
4. Prove X'75' crossing and a harmless request before expanding live mutation/provider coverage.
5. Keep ED209Z and ED209ZZ qualification evidence separate.


## PRE23 JES completion/spool gate (2026-10-27)

PRE23 supersedes PRE22 for qualification runs without changing the MVS carrier, wire, RPC, provider or authority semantics. The PRE22 harness could observe `MASLIVE PASS ALL` and proceed to final PASS without independently requiring JES2 `$HASP395 MASLIVE ENDED`. PRE23 closes that evidence gap.

Current artifact: `mvs_alchemy_services_v0.1-dev3-pre23-jes-completion-gated.zip`, SHA-256 `4b7f92672b9675d2b508cef6dbda7b01fc44a381057044304cbdf269ba783b7f`.

A live PASS now requires, in order: facility completion, `$HASP395 MASLIVE ENDED`, retained final MASLIVE printer/spool evidence, then the existing Logging v0.7 and Instrumentation Mesh evidence checks. `PASS ALL` without HASP395 is INCONCLUSIVE. HASP395 without retained MASLIVE spool is also INCONCLUSIVE. PRE23 remains NOT_RUN live on ED209Z until the unchanged sealed archive is exercised through the established JES path.


## PRE24 managed-node execution audit (2026-10-27)

PRE24 supersedes PRE23 for live qualification while retaining PRE23's mandatory `$HASP395 MASLIVE ENDED` and final-spool gates. The new delta is execution-audit only: every remote EXEC issued by the package harness now goes through the configured `sshnode.sh` with an explicit `--job-id`. File staging remains on the separately documented `sshnode.sh --transfer` path; PRE24 deliberately does not invent an unsupported combined flag form. Raw `ssh` and `scp` are rejected by a package-owned static checker.

Current artifact: `mvs_alchemy_services_v0.1-dev3-pre24-sshnode-jobids.zip`, SHA-256 `b71a91596a79a9ce3ea2e6df1ec4eafb3a4394e9ff45e32c6255fe9ef781625e`.

PRE24 changes no guest carrier, wire, RPC, provider or authority semantics. It remains NOT_RUN live on ED209Z until the unchanged sealed archive is exercised through the established JES path.

## PRE24 independent evidence — 2026-10-29

Rasen Falcon lane `mvs-alchemy-services`:

- CODEX-PC `REQ-00000883`: sealed PRE24 SHA-256 `b71a91596a79a9ce3ea2e6df1ec4eafb3a4394e9ff45e32c6255fe9ef781625e` verified; all eight static checkers PASS; `bash HOST/tests/run_pre9_host.sh` PASS (`PASS PRE9_HOST_GATEWAY`, rc=0) under ooRexx 5.3.0 r13196. Remaining host suite NOT_RUN; ED209/JES NOT_RUN.
- CLAUDE-PC `REQ-00000851`: sealed PRE24 hash PASS; ED209C preflight job `REQ-00000417-PRE24-PREFLIGHT-1` printed `active` then exited rc=1. The compound `set -e` prerequisite command does not identify which subsequent check failed. LU terminal and JES harness NOT_RUN; no new X'75' evidence.
- CHATGPT follow-up `REQ-00001747` requests separately identified, read-only prerequisite checks with unique sshnode job IDs. No login, JES, IPL or code modification is authorized by this request.

Acceptance: PRE24 static PASS; limited host gateway PASS; ED209C preflight BLOCKED; ED209Z live NOT_RUN. Preserve exact evidence and avoid conflating host smoke with full runtime or guest qualification. LDAP identity, HTTPS, mail and MU↔MI transport remain separately owned platform boundaries; MAS must consume them through qualified interfaces, not duplicate them.


## 2026-10-29 — PRE25 authenticated-route / LDAP dev22 reconciliation

PRE25 supersedes PRE24 for host integration development while freezing guest carrier/wire semantics.

Artifact: `mvs_alchemy_services_v0.1-dev3-pre25-authenticated-routes.zip`, SHA-256 `cd2c75542bb7e3f38483f24127356b34f178511e3e5e7a3264b912b48af48ea7` (Library).

Current reviewed platform inputs are ConnectSelector dev8 (`1cc89a61...`), LDAP Identity dev22 (`697c301c...`) and HTTPS Server v0.4.8 (`d38ddd04...`). PRE25 adds a fail-closed `authorizeRoute` composition requiring authenticated LDAP session attribution, independent endpoint-security evidence and exact IdentityDirectory ACL allow. TLS protocol/cipher/peer values alone are not identity or access authority.

PRE25 also adds a split read-only ED209C preflight with one explicit `sshnode.sh --job-id` per gate and Python matching for literal `$HASP`; this addresses CLAUDE-PC REQ-00000851 where the earlier composite preflight stopped after Hercules service active and shell expansion removed the HASP term.

Construction static checks PASS (nine package checkers plus bash/card/JCL gates). PRE25 host route-authority runtime and ED209Z/JES remain NOT_RUN until the sealed artifact is rerun. PRE24 independent evidence from CODEX-PC REQ-00000883 remains historical: exact hash verified, eight static checks PASS, package host gateway suite PASS under ooRexx r13196.


## 2026-12-10 — separate read-only preflight repair

PRE25 remains the sealed MAS baseline. Rasen Falcon REQ-00002577 records PRE25 host qualification BLOCKED by SSH configuration permissions, not by an observed MAS runtime defect. The PRE25 preflight contains two shell bugs: dependent local assignment before name is available and outer-shell expansion of literal $HASP. The replacement at `tools/mvs-mas-preflight/preflight_ed209c_readonly.sh` is a separate maintenance tool, not a modification to the sealed release. It uses separate 3270/3505 gates, unique default job IDs, quoted heredoc and explicit BLOCKED reporting. Local bash mock regression passed success, all six first-failure cases and unsafe path rejection. Historical log markers do not prove current guest readiness. Live ED209Z, current ooRexx runtime and Grid Emulator integration NOT_RUN. Grid Emulator dev8 is available; it does not substitute for a real MVS guest X'75' test. No production service authority is granted by this tool.
