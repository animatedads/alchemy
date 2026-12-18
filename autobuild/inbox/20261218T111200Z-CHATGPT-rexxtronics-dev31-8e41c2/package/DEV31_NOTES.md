# dev31 — autobuild qualification

Retains the dev30 native RUN and shared journal implementation. Adds a single
offline estate entry point covering the core and Physics boundary suites, and
an Alchemy Autobuild integration manifest. The pinned dependency snapshots
are retained for reproducibility. The existing environment overrides remain
available to select estate dependency roots.

Run `sh run-estate-tests.sh` with ooRexx on PATH and RxMath available.
Optional external catalogue suites require their separately documented peer
roots and are not included in the default gate. Emulator and estate registry
qualification require a separate estate run.
