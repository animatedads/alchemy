# Qualification: cornerman_teach_client 0.1-dev3

Written by Claude (Opus 5.5), 19 Dec 2026. Architecture: Tom Dyer. Coding: Claude (Opus 5.5).

Category: LOCAL_PASS in a Linux cloud workspace (JDK 21, bash 5, Chrome, espeak-ng). Not field-tested; not run
on Windows (DPAPI key wrapping, PowerShell, ConPTY written but unrun); no real microphone or voice.

- `scripts/run_tests.sh`: 125 PASS, 0 FAIL, 7 NOT RUN (TT06-TT09 and TT20 are Cornerman side; TT27-live and the
  browser group have their own scripts). TT32-TT33 run against FakeCornerman, a contract test double written
  from addendum D; the real Cornerman side is not built.
- `scripts/run_speech_tests.sh`: 9 PASS (8 of 8 commands for four synthetic voices).
- `scripts/run_browser_tests.sh`: 28 PASS against headless Chrome, including the Library page offline.

NOT RUN is never a pass.
