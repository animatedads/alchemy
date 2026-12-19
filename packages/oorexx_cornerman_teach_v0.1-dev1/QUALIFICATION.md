# Qualification: oorexx_cornerman_teach 0.1-dev1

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
