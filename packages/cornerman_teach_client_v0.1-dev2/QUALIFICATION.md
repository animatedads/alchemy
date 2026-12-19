# Qualification: cornerman_teach_client 0.1-dev2

Written by Claude (Opus 5.5), 19 Dec 2026. Architecture: Tom Dyer. Coding: Claude (Opus 5.5).

Category: LOCAL_PASS in a Linux cloud workspace (JDK 21, bash 5, Chrome, espeak-ng). Not field-tested; not run
on Windows; no real microphone or real voice in any test.

- `scripts/run_tests.sh`: 102 PASS, 0 FAIL, 7 NOT RUN (TT06-TT09 and TT20 are Cornerman side; TT27-live and the
  browser group have their own scripts).
- `scripts/run_speech_tests.sh`: 9 PASS. Commands recognised 8 of 8 for each synthetic voice (en-us, en-gb,
  en-gb-x-rp, en-gb-scotland). Narration word error on synthetic voices 0.00 to 0.50: espeak-ng is robotic;
  real voices are not yet measured. A spoken card number came back as "four well well well to to to to ...",
  so masking also covers sound-alike words after a sensitive word.
- `scripts/run_browser_tests.sh`: 24 PASS against headless Chrome (focus emulation on for the focus check).

NOT RUN is never a pass.
