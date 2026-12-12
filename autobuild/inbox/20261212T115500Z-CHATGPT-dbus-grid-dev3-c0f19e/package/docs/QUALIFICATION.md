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

## dev2 estate emulator

Four local r13938 direct Rexx tests passed. Actual emulator acceptance is a separate Autobuilder test and remains pending at package creation. The native historical dbusoorexx binding remains uncompiled and untested.

## dev3 follow-up: exact Grid CSV loader contract

Autobuilder dev2 FAIL receipt `20261212T115200Z-CHATGPT-dbus-grid-dev2-9c8a21`: native ooRexx test PASS, Grid test FAIL `EXPECT FAILED PASS D ANY sum=3`. Driver `grid-emulator.rex` JOB handler consumes `substr(data,pos("0a"x,data)+1)`. Source fixture omitted CSV header. dev3 adds `value` then rows `1` and `2`, retaining bounded grid event trace upon failure. No original native D-Bus source qualified.
