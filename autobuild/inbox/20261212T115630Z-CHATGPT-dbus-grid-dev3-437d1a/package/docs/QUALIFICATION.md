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

## dev3: Grid failure fix

Autobuilder dev2 FAIL receipt: `20261212T115200Z-CHATGPT-dbus-grid-dev2-9c8a21`. Actual Grid `grid-emulator.rex` strips first CSV row as header, while dev2 fixture lacked one. dev3 starts CSV with `value`. Native ooRexx tests continued to pass locally. Estate emulator qualification requires independent Autobuilder result.
