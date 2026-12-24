# oorexx_plan42_harvest v0.1-dev9

Coding SLAM training harvest: a pinned, licence-gated list of open-source
projects, and an ooRexx converter that lifts their code to Plan42 by AST
generalisation and writes two tables:

- **lift**: `samples.jsonl` holds plan42, language and sample (real source at a pinned commit)
- **lower**: `normalised.jsonl` holds plan42, language and normalised form (the estate's Plan42 generator)

plus `patterns.jsonl`, `edges.jsonl` (SLAM edge priors) and `report.json`.
`report.json` names the Plan42 release that made the tables (`framework`, from dev3); from dev4 every
record of patterns.jsonl, samples.jsonl and normalised.jsonl carries it too.
C targets (dev4): `data/c_support.json` says what each target needs so that the parser can read it --
headers outside the scope to check out (never harvested), include path, defines, C standard, and
headers its build would generate (written by P42hCSupport.cls; nothing from a target is run).
`cSupport=none` turns it off; `cSupport=<file>` names another file.
Use tables made with harvest 0.1-dev5 or later: earlier releases changed every non-ASCII
character of a harvested string (ooRexx's json.cls reads \\uXXXX escapes wrongly; see CHANGELOG).
Use tables made with Plan42 0.1-dev24 or later (dev23 repaired faults that
CPython's own tests found: docstrings, annotations, positional-only
parameters, Python's string +, lazy imports, the program's entry; dev24
repaired the C route: C truth values, library calls, block scopes, module
variables): earlier front ends lifted some
loops and variadic parameters wrongly (before dev20), and lifted Python's lazy
builtins, unary minus and plus, augmented assignment, annotations and some
raise forms with a different meaning (before dev22; sphere plan42-harvest,
gap G15).

Behaviour check (dev6, gap G15): `bin/p42h_behaviour.rex` runs each Python
target's own tests on two copies of its pinned checkout, the source and one
whose library modules are the python3 lowering, and reports every test that
passes on the source and not on the lowering, with the module that causes it.

Architecture: Tom Dyer. Code: Claude (Opus 5.5), plan42-harvest chat
(Rasen Falcon lane `plan42-harvest`). Selection criteria C1 to C6: Claude
(Opus 5.5), free-coder chat. Documentation: sphere `plan42-harvest`.

## Run

Pin and verify the targets (tag, commit, licence text at that commit):

    rexx bin/p42h_targets.rex data/targets.json data/targets.verified.json /path/to/work /path/to/targets.log

Harvest (Python and, from dev2, C; the framework is a Plan42 package,
0.1-dev17 or later for C):

    rexx bin/p42h_harvest.rex data/targets.verified.json /path/to/packages/plan42_alchemy_bridge_v0.1-dev17 /path/to/work /path/to/out maxTier=2

    rexx bin/p42h_harvest.rex data/targets.verified.json /path/to/packages/plan42_alchemy_bridge_v0.1-dev17 /path/to/work /path/to/out languages=c maxTier=2

Behaviour check of the python3 lowering (a Python with pytest and the
targets' test dependencies; see DEPENDENCIES.txt):

    rexx bin/p42h_behaviour.rex data/targets.verified.json /path/to/packages/plan42_alchemy_bridge_v0.1-dev22 /path/to/work /path/to/out python=/path/to/venv/bin/python

CPython standard-library targets (dev7) need an interpreter built from the
targets' pinned commit; it runs CPython's own tests with unittest and also
reads the modules (its grammar is the targets'):

    rexx bin/p42h_behaviour.rex data/targets.verified.json /path/to/packages/plan42_alchemy_bridge_v0.1-dev23 /path/to/work /path/to/out python=/path/to/venv/bin/python cpython=/path/to/cpython-build/python

To build it (about 3 minutes on two cores), from an empty directory:

    git init src && cd src && git fetch --depth=1 https://github.com/python/cpython 3c3c05ec04b647b404a16fc93ec6ab8bd2e1e2d3 && git checkout FETCH_HEAD && cd ..
    mkdir build && cd build && ../src/configure --without-ensurepip && make -j2

Its options: `cpython=` `only=id,id` `frontPython=` (runs the front end; default python3)
`timeout=900` (seconds per pytest run) `attribute=1` `maxAttributeIds=200`
`maxTier=2` `support=data/behaviour_support.json` (per target: pytest
arguments, extra paths to check out, targets to skip). It writes
behaviour.json and behaviour.log; nothing is sent anywhere.

Front-end output (dev9): JSON that the harvest cannot read (a front end that wrote
`Infinity` or `NaN`) is that file's front-end failure, listed in `report.json`
under `frontend_failures` with the parser's message; the run goes on. Until
dev8 it stopped the whole run with SYNTAX in P42hJson.

C witness (dev8): a C corpus with known results (ChatGPT's Rexxmas C
interpreter: manifest.tsv beside the .c files) through Plan42's C route, each
target against the program the host compiler builds:

    rexx bin/p42h_cwitness.rex /path/to/c-side-v05/shared /path/to/packages/plan42_alchemy_bridge_v0.1-dev24 /path/to/out

Its options: `targets=python3,oorexx,classic_rexx,c` `mode=RETURN|REFUSE`
`only=a.c,b.c` `cc=gcc` `python=python3` `timeout=30` `cinterp=` (the
interpreter's witness.rex, as a third opinion). Writes cwitness.json and
cwitness.log; exits 1 when a case with a defined result has a fault.

Harvest options: `frontPython=` (the interpreter that runs the Python front end,
default python3; dev7: an interpreter built from the CPython targets' commit
reads 3.15 syntax such as lazy import; report.json records it as front_python)
`only=id,id` `languages=python3` (or `c`, or `python3,c`) `normalise=python3`
`probe=python3,oorexx,bash` `minProjects=2` `minSupport=3` `minSize=8`
`maxSize=400` `lggHoles=2` `maxSamples=5`.

Write the sphere's target-pins corpus:

    rexx bin/p42h_pins_corpus.rex data/targets.verified.json corpus.json 0.1

Tests (offline):

    rexx tests/test_p42h.rex

REXX_PATH needs `src`, `oorexx_logging_v0.7/src` and `oorexx_crypto_v0.8.6/src`
(see integration.json). Progress goes through oorexx_logging: one LogService
rule per method and a stream target that prints each event and appends it to
the run log.

## Classes

| class | file | job |
|---|---|---|
| P42hStreamTarget, P42hLogging | P42hSupport.cls | progress log through oorexx_logging v0.7 |
| P42hHasher | P42hSupport.cls | SHA-256 via estate crypto (Foreign Runtime when present) |
| P42hJson | P42hSupport.cls | canonical JSON: sorted keys, typed strings |
| P42hShell | P42hSupport.cls | one command, rc/stdout/stderr; file helpers |
| P42hLicence | P42hLicence.cls | licence identification by fixed phrases; gate |
| P42hTargets | P42hTargets.cls | tag resolution, sparse pinned checkout, verification |
| P42hCanon | P42hTree.cls | canonical Plan42 node spelling |
| P42hFragmenter | P42hTree.cls | routines, compound statements, 2/3-statement windows |
| P42hAbstractor | P42hTree.cls | holes: p v e f a m l; bindings |
| P42hUnify | P42hTree.cls | anti-unification (least general generalisation) |
| P42hFrontEnd, P42hHarvest | P42hHarvest.cls | front end call, clustering, merge, emit |

Every class answers `~module_version` and `~module_lastChanged`.

## Python

Python source is read by the estate's existing `tools/py2plan42.py` (Python's
own `ast`, parse only, run with `python3 -I`). This package adds no Python.
