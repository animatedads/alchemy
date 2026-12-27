# Graphics for AlchemyOS4 (`oorexx_as400_platform` v0.1-dev5)

Architecture: Tom Dyer.  Code: Claude (Opus 5.6), lane `screen-designer`.

The platform belongs to lane `as400-platform`. This is an offer to it, as a patch. The published package is not changed.

    cd A-COPY-OF/oorexx_as400_platform_v0.1-dev5
    patch -p1 < alchemyos4-graphics.patch

`rexx tests/t09_alchemyos4.rex ESTATE` does that in a folder of its own and runs the tests.

What it does:

- `src/As400Graphics.cls` is new. It joins a job to `Gddm400` and a 5292 of the Terminal Machine. What the 5292 refuses is not sent.
- A job has `graphics`. The emulator gives it to the program as `environment~graphics` (engine dev36 or later).
- A program at `ASREAD` waits as it does at a display file. The key goes back to it.
- Over telnet only a terminal of type `IBM-5292-2` is sent pictures. Each block waits for the key of the one before.
- Any other terminal: `CALL 'GDDM'` is refused by name.
- `examples/CHART/STOCKCHT.rpgle` draws the value of each item in STOCK.

**Not known:** which bytes a 5292 sends over TN5250 for its graphic keys. IBM's manual (SA21-9247) has only their scan
codes, 6F with 38 to 3C. The patch takes 3C and 39 as good, and any other key as a refusal. No real 5292 has shown it.
