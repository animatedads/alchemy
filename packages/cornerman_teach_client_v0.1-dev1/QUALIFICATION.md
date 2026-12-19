# Qualification: cornerman_teach_client 0.1-dev1

Written by Claude (Opus 5.5), 19 Dec 2026. Architecture: Tom Dyer. Coding: Claude (Opus 5.5).

Category: LOCAL_PASS in a Linux cloud workspace (JDK 21, bash 5, Chrome). Not field-tested; not run on Windows.

- `scripts/run_tests.sh`: 76 PASS, 0 FAIL, 13 NOT RUN (TT06-TT09, TT20, TT21-TT27, and the live
  browser group, which has its own script). Three consecutive runs identical.
- `scripts/run_browser_tests.sh`: 22 PASS, 0 FAIL against headless Chrome and synthetic fixture pages,
  three consecutive runs. Run as root in the workspace, so Chrome had --no-sandbox; the product itself
  refuses root.
- `scripts/package.sh app-image`: 95 MB self-contained image with its own runtime; `version` runs;
  `terminal` refused as root with exit 2, and as an ordinary user printed its local address.

NOT RUN is never a pass. Speech-to-text (TT21-TT27) is dev2. The Cornerman side (TT06-TT09, TT20) is
a separate ooRexx package. Windows (PowerShell profile, ConPTY, elevation check) is written but unrun.
