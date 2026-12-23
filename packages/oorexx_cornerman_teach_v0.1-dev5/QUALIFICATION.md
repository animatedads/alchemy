# Qualification: oorexx_cornerman_teach 0.1-dev5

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

## dev3 (21 Dec 2026, Claude (Opus 5.5))

- unit_core, in the real Cornerman core v0.1-dev23: TC01-TC09, 9 PASS, 0 FAIL; plugin guard refusals 0.
- unit_teach (file mode): 46 PASS. interop: 12 PASS against cornerman_teach_client 0.1-dev9. Hash check: 5 PASS.
- Run as root and as an ordinary user.
- Not tested, because core dev23 does not have it: HTTP doors, actions, INDEXED index, core sealing, scrub,
  client settings.

Found on first contact with the real core (the stand-in had hidden all three):
- the dispatcher refuses any result value that is not a plain String, Array or Directory, so typed JSON values
  failed with HANDLER_ERROR;
- a result may hold at most 4096 values, so a long lesson list needs summaries;
- the core's export reads stores verbatim, so sealed boxes would have exported as ciphertext.

## dev4 (23 Dec 2026, Claude (Opus 5.6))

- unit_core in the real core v0.1-dev32: TC01-TC09 and MT01-MT05, 14 PASS, 0 plugin guard refusals.
- unit_teach 46 PASS; plugin hashes 5 PASS; interop 12 PASS with client 0.1-dev15.
- Mutation: a second meter call placed before the error check makes MT02 and MT03 fail.
- Not tested: a rate card. The core that weighs the meters (dev33) is not published yet.

## dev5 (23 Dec 2026, Claude (Opus 5.6))

- unit_core in the real core v0.1-dev33: TC01-TC09, MT01-MT05, RT01-RT03, RT04a, RT04c, RT05, RT06: 21 PASS, 0 plugin
  guard refusals. RT04b KNOWN, which is not a pass: core dev33 does not log a missing RATE line for a plugin that has no
  meter rated above 0. Expectation RT04 is therefore met in part only.
- unit_teach 46 PASS; plugin hashes 5 PASS; interop 12 PASS with client 0.1-dev15. As root and as an ordinary user.
- Mutation: a Teach that reports no fact makes MT02, MT04, RT02, RT03, RT04c and RT06 fail.
- The test books are signed with a throwaway key. Tom's own wlu.book is not tested.
