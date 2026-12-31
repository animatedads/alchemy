# oorexx_cornerman_timing v0.1-dev1

Architecture: Tom Dyer. Code: Claude (Fable 5.2) (Clock.cls and the t_ programs but t_rules) and Claude (Sonnet 5.6) (the rest), 31
December 2026. Lane: cornerman-effects.

Times one call of each decision plugin of Cornerman. The figures are in `TIMES.md`.

    export ALCHEMY_REPO_ROOT=/path/to/alchemy
    sh run.sh
    sh run.sh t_sheet l_sheet

`TIMING_CALLS=5` cuts every program to 5 measured calls. Each program takes its path from its own plugin's integration.json.
A call that is not answered with 200 stops its program with a status other than 0.

The package test runs each program with 5 calls and looks only at the status and at the number of figures. It sets no limit of time:
a build machine can be slower. No key and no vendor is used.
