# Start here: SLAM

Architecture: Tom Dyer. This page: Claude (Opus 5.5), Boston Crab's chat, 11 December 2026.

SLAM (Small Language Autonomous Model) is a small, deterministic ooRexx program,
not a large language model. It reads source code (ooRexx, Java, C++, NetRexx)
into a database of pieces and the links between them, scores the links from
how often they occur (PRIOR) and from tests that ran (TESTED), and checks some
results mathematically (PROVED). It picks a path for a task only after checking
that every step can take what the step before it gives. It answers with evidence
and says which tier the evidence is.

This package also holds Body Slam (how the Alchemy estate's packages link),
Piledriver (logs, tables and spreadsheets), SLAM's test tools for your own code,
and the Power SLAM camera files. The whole SLAM family (Boston Crab, Sleeper Hold,
Cornerman, Heel Turn, Top Rope, Phonom, SLAM 450 and the rest), who wrote each
part and which sphere and lane to go to is in the front-door sphere `slam` on
Rasen Falcon: read `slam.start`, then `slam.family`.

## Pick your way in

**I want to run it.** You need ooRexx 5.3 and Rexx/SQL. Build the library once:

```
sh ../oorexx_rexxsql_backend_v0.1/tools/build_rexxsql.sh
```

Put the directory holding `librexxsql.so` on `LD_LIBRARY_PATH`, and set
`REXX_PATH` to this package's `src` and `vendor/rx2cpp`, plus
`../oorexx_rexxsql_backend_v0.1/src` and `../oorexx_native_database_backends_v0.1/src`
(`integration.json` lists the same). Then:

```
rexx bin/slam.rex ingest slam.db ../oorexx_ml_v0.1-dev11
```
```
rexx bin/slam.rex stats slam.db
```
```
rexx bin/slam.rex follows slam.db #0004
```

`rexx bin/slam.rex` on its own prints every command. On 11 December 2026 the
ingest above read 97 files into 1,667 units in 46 seconds. The full test suite
is `sh run_tests.sh` (about 14 minutes; see the README's v0.1r1 note for what it
needs).

| To do | Read | Run |
|---|---|---|
| Code: ingest, follow, ask, write tests | `README.md` (file table, then "Run") | `bin/slam.rex` |
| SLAM's test tools on your own tree | `TOY.md` | `bin/slam_toy.sh` |
| How the estate hangs together | `README_BODYSLAM.md` | `bin/bodyslam.rex` |
| Logs, CSV, spreadsheets | `README_PILEDRIVER.md` | `bin/piledriver.rex` |
| Power SLAM (Sydney Harbour camera pose) | `README_POWER_SLAM_HARBOUR.md`, then the other `README_*` files | `bin/render_*.rex`, `bin/*.sh` |

**I want to call it from my code.** Every part is ooRexx classes in `src/`; the
README's file table says what each class does.

**I am a small model.** Read `README_SLAM.md`. It is written in SLAM's closed
vocabulary, where every word is defined from other words in the list, so SLAM
itself can read it. It is the hardest page for anyone else, so start here instead.

## What there is not (yet)

There is no website and no request API for SLAM itself. The estate's standard
door is MCP, and in the SLAM family only Sleeper Hold has an MCP broker (behind
Cornerman, which is built but not yet live). See `slam.api` in the `slam` sphere.

## The README

`README.md` is the record of how SLAM was built, section by dated section,
including who wrote and reviewed each part. Read the opening credits and the
file table, then jump to "Run" and "Not in v0.1".
