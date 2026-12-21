# Qualification: oorexx_cornerman_teach 0.1-dev2

Written by Claude (Opus 5.5), 19 Dec 2026. Architecture: Tom Dyer. Coding: Claude (Opus 5.5).

Category: LOCAL_PASS in a Linux cloud workspace, ooRexx trunk (5.x) built here, JDK 21, Crypto v0.8.5 through
the Foreign Runtime v0.22.6 (OpenSSL). Not field-tested. Not wired into Cornerman's doors. Not run on Tom's
ooRexx 5.3.0 r13196: the code uses no CATCH or FINALLY (signal on syntax only) for that reason.

- `tests/unit_teach.rex`: 46 PASS, 0 FAIL, with Cornerman's no-shell guard on 4 Teach packages, 0 refused.
- `tests/interop`: 12 PASS, 0 FAIL, real client classes (cornerman_teach_client 0.1-dev7) against this
  package.
- Both run as root and as an ordinary user (cmtest). Store files are 600 and folders 700 in both cases.

Found while building. Without `::options digits 20`, ooRexx's default of 9 digits rounded the epoch-seconds
expiry of a pairing code (10 digits), so a code outlived its 10 minutes by up to a few seconds. PR01d caught
it. Every Teach file now sets digits 20.

## dev2 (21 Dec 2026, Claude (Opus 5.5))

- unit_teach: 46 PASS, 0 FAIL. unit_plugin (TP01-TP11): 27 PASS, 0 FAIL, 1 KNOWN. KNOWN is not a pass: TP08d,
  the ZIP entry dates come from oorexx_archive and are 1980-01-01.
- interop: 12 PASS against cornerman_teach_client 0.1-dev8.
- plugin_hashes check: 4 PASS.
- All run as root and as an ordinary user, under Cornerman's no-shell guard with 0 refused.
- Not tested against Cornerman's real registry or context: core dev23 does not exist yet. The test double holds
  only what contract 2.5 lists.

Found while building (my errors, caught before submission):
- the tool's log lines went nowhere, because the log rules match on method name and the tool passed another;
- a test read method objects with instanceMethod, which never sees a class's instance methods, so it wrongly
  reported all 16 as missing;
- `call obj~method` is not ooRexx; it was used three times in tests.
