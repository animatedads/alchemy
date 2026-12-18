# Local ooRexx r13938 qualification record — 18 December 2026

## Input and runtime

- Source input: Library artifact `rasenfalcon_operator_console_v0.1-dev7-estate.zip`
- Input SHA-256: `5c382d69190da8a8f0d53e1190ceb9730e245d15381eac48435a3d32d47467a0`
- Interpreter package supplied for this run: `oorexx-5.3.0-13938.ubuntu2404.x86_64.deb`
- Runtime reported by the package: ooRexx 5.3.0 r13938
- Runner: `sh tests/run_native.sh`

The Debian package was extracted into an isolated local prefix. The runner
selected its executable using `OO_REXX_BIN` with `REXX_HOME` and
`LD_LIBRARY_PATH` pointing only to that extracted prefix. No Python or Node
runtime was used to execute the tests.

## Result

The runner exited 0 and reported:

```text
PASS: RFOperatorMailbox native tests
PASS RF_OPERATOR_KNOWLEDGE_NATIVE
PASS RF_OPERATOR_SSC_SEALED_NATIVE 9/9
PASS RF_SPHERE_INDEX_GAP
PASS RF_OPERATOR_WEB_UI_HTML_SPHERES_SSC
PASS RF_OPERATOR_SSC_SEALED_HTML 10/10
PASS Operator Desk dev8 native r13938 source/HTML fixture gates
```

This exercises the native mailbox and knowledge models, the exact sealed
deployment manifest projection, and server-rendered HTML/CSRF/Origin checks.
Three sealed-read negative cases verify that a missing policy, absent manifest,
or non-array manifest is rejected. These checks were added after the original
dev7 archive was unpacked; the input hash above identifies that baseline.
The HTTP request/response classes are loaded from
`tests/fixtures/http_unit_only` for the HTML unit tests only.

## Qualification boundary

This is a local native test run using the supplied r13938 interpreter. It is
not a run inside the estate emulator and does not qualify the real HTTPS
server, Foreign Runtime/OpenSSL closure, mTLS/LDAP operator identity, live
Rasen Falcon or SSC authorities, or one-MI/two-MI/site-loss behaviour. Those
gates remain as specified in `ESTATE_EMULATOR_QUALIFICATION.md`. No host was
activated and no request, source revision, deployment, or job was authorized.
