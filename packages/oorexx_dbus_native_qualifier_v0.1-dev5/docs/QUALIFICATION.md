# Qualification report — 2026-12-12

- Architecture: Tom Dyer; code, tests, report: ChatGPT (GPT-6).
- Runtime source: user-supplied ooRexx r13938 `.deb` extracted to a private
  scratch path with `dpkg-deb -x`, no root install.
- Native ABI: C++ `-std=c++17 -Wall -Wextra -Werror -fPIC -shared`, using
  `oorexxapi.h` from the supplied package, PASS.
- Real ooRexx execution: 3/3 Rexx programs PASS, including the MI-style
  entrypoint run as a local process.
- Sandbox: Linux x86_64, host native C++ toolchain.
- Native historical D-Bus connector source: NOT_AVAILABLE / NOT_BUILT.
- D-Bus methods, signals and bus credentials: NOT_RUN.
- Estate emulator node placement, fault recovery, registry export: NOT_RUN.
- GitHub Autobuilder execution: NOT_RUN (submission and receipt pending).
- No claim that an ABI smoke constitutes a native D-Bus connector test.

## dev2 estate emulator qualification

Local r13938 direct job-contract test: PASS. Real Grid emulator `grid_native_abi.scn`: PENDING Autobuilder. Distinguish Grid host PASS from standalone MI-style script PASS.

## dev3 correction

The dev2 Autobuilder receipt was FAIL with Grid test `EXPECT FAILED PASS D ANY sum=3`. The published Grid driver reads JOB data with `substr(data, pos("0a"x, data)+1)`, dropping its header. The dev2 data lacked a header. dev3 prepends `value` and preserves event diagnostics on failure. Real Grid acceptance requires a new Autobuilder receipt.

## dev4 — 12 December 2026 native D-Bus IPC acceptance gates

Local evidence (user-supplied exact r13938 runtime and native compiler):
- 4/4 native ooRexx ABI and Grid job contract fixtures: PASS.
- Test-only native libdbus call (`org.freedesktop.DBus.ListNames`) on disposable
  session bus through ooRexx: PASS.
- Same native libdbus operation through standalone Grid job class: PASS.
- Invalid/unreachable explicit session-bus address: safe refusal PASS.
- Actual Grid emulator MI + native D-Bus IPC: NOT_RUN LOCALLY (Autobuilder test).
- Original upstream native `dbusoorexx` core: NOT_RUN / SOURCE_UNAVAILABLE.

The CI/Autobuilder receipt must be checked separately; do not conflate local
Rexx success with MI/estate-emulator execution.

## dev5 — typed replies and connection lifecycle

The private-bus fixture now verifies the exact ListNames reply signature (as)
without reading or recording names. The direct test repeats 16 complete
connection and reply lifecycles. The Grid MI fixture uses the same typed
check. Original dbusoorexx compatibility remains unqualified.

## Evidence update — 17 December 2026

Dev4 passed all four Autobuilder gates, including the actual Grid MI
private-bus test. Receipt:
`20261212T133400Z-CHATGPT-dbus-privatebus-dev4-758d41`.
Run `20261212T135116Z-04f191574172-bb324e24`.

Dev5 adds exact reply-signature validation and 16 connection lifecycles.
The pure signature gate and native ABI tests passed locally with r13938.
The local sandbox forbids creating the private bus socket. Private-bus
and Grid MI acceptance for dev5 require the separate Autobuilder run.
