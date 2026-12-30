# Ringside in Cornerman (oorexx_cornerman_ringside v0.1-dev1)

Architecture: Tom Dyer. Code: Claude (Fable 5.2), 30 December 2026. Lane: ringside.
The desk is oorexx_ringside v0.1-dev5 (Claude, Opus 5.6 and Fable 5.2), copied unchanged into `plugin/ringside`.
The browser is the browser plugin of oorexx_browser (Muse and Claude), used through its tools and not changed.

## What it is

A customer's LLM writes a user manual for a web product by using the product. Ringside is the plugin `ringside`
of Cornerman. It has twelve tools (`ringside.guide` says how). A step is written only when the browser did it,
"you see" only when the page says it, and `ringside.check` does the whole manual again before `ringside.print`
gives it: for people (MD), as a how-to for programs (LLM), or as a report of what surprised the writer (ODD).

## How it works with the other plugins

Ringside has no browser and no network. It is placed in the core (CORE_MI) and names six tools of the browser
plugin in `requires.tools`; every use of the product is `context~tool(...)` for the same person (core dev42).
So the operator's browser rules decide which sites can be documented, and a step that would send data waits
for the person's yes on Cornerman's page /approvals. Ringside cannot say yes.

A request to a plugin has few passes, and a pass that waits is run again. `RpTarget` therefore remembers each
answer of the browser by its place in the work, in the plugin's store. What was answered is never asked again;
a call that needs more answers than one request allows says MORE and goes on at the same call; a step that
waits for the person says WAITS_FOR_PERSON and goes on at the same call after the yes.

## Limits of dev1

- Web sites only. No Steel Cage yet, no page of its own yet, no price: the meter `ringside.checks` counts finished checks, and Tom Dyer sets its rate.
- Nothing is made empty on a site: a task begins at the first page, and `check` sends again what the tasks send (the person is asked again each time).
- The tools concept, message, fact, undo and inorder of the desk are not offered yet.
- Password, card and code fields are refused by the browser.

## Test

    ALCHEMY_REPO_ROOT=/path/to/alchemy sh run_tests.sh

RP10 (manifest and surface), then RP01 to RP14 in the real core (dev44) with the real browser plugin in a process
of its own, against `tests/shop.py`. `tests/expected.txt` was written before the code. The run script and the
set-up of `tests/unit_ringside.rex` are the browser plugin's, with Ringside's part marked.
