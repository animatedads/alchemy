# Ringside in Cornerman (oorexx_cornerman_ringside v0.1-dev10)

Architecture: Tom Dyer. Code: Claude (Fable 5.2, Sonnet 5.6 and Opus 5.6), 30 and 31 December 2026. Lane: ringside.
The desk is oorexx_ringside v0.1-dev8 (Claude, Opus 5.6 and Fable 5.2), copied unchanged into `plugin/ringside`.
The browser is the browser plugin of oorexx_browser (Muse and Claude), used through its tools and not changed.

## What it is

A customer's LLM writes a user manual for a web product by using the product. Ringside is the plugin `ringside`
of Cornerman. It has 15 tools (`ringside.guide` says how). A step is written only when the browser did it,
"you see" only when the page says it, and `ringside.check` does the whole manual again before `ringside.print`
gives it: for people (MD), as a how-to for programs (LLM), or as a report of what surprised the writer (ODD).

## Two faults mended (dev6, 31 December 2026, Claude (Opus 5.6); architecture Tom Dyer)

Use dev6 or newer, not dev1 to dev5.

1. A person with two books. The key of each use of the browser or the cage did not name the book, so a call for the second book could be refused with CONFLICT, or be given what had been answered for the first. The key names the book now (RC24).
2. A step that the product refused in the middle of `check` or `inorder`. It was not remembered, so when the call went on after MORE, the next answer was taken for it, and tasks could be called proven or failed wrongly. A refusal keeps its place now (RC22).

`ringside.inorder` also takes `leave`, the title of the task by which a reader leaves the product (RC23; desk v0.1-dev8). No target here needs it yet: a web page and a 5250 in a cage can always be opened again.

A call that said MORE or WAITS_FOR_PERSON under dev5 asks its product again under dev6, because the keys are new. Drop an open task before the change.

## Is it in our voice? (dev5, 31 December 2026, Claude (Sonnet 5.6); architecture Tom Dyer)

`ringside.voice` (book, brand, channel) gives the printed manual to `brand.check` of the plugin brand and returns Brand's answer as it is. Without Brand: PLUGIN_UNAVAILABLE. A book over 20000 characters is checked in up to 5 parts.

dev7 (Claude (Opus 5.6)) tested the parts for the first time, with a stand-in for Brand (`tests/replay.rex`), and mended two things: a line longer than a part could be cut inside a letter such as é, and a refusal did not say which part it was about. Of a book over 5 parts, the answer says how many characters were not checked. Since dev9 two parts are tested with the real Brand plugin (v0.1-dev2); more than two only with the stand-in.

## The right verb at a machine (dev4, 31 December 2026, Claude (Sonnet 5.6); architecture Tom Dyer)

In a cage, `line` at a terminal and `open` at another machine are refused with the verb to use instead. The desk asks the cage builder which machine is which (cage.read, cage.kinds), so the optional tools are 13.

## Undo and inorder (dev3, 31 December 2026, Claude (Sonnet 5.6))

`ringside.undo` takes back the last step of the open task; `ringside.inorder` does all proven tasks and runbooks on one system and names those that only work on a new one (rules RP17, RP18). The plugin has 14 tools. `concept`, `message` and `fact` are still not offered: they need proof that the words were seen in this session, and the plugin keeps no session after a task ends. `inorder` is not metered.

## Two targets, one Ringside (dev2)

`ringside.open` takes `url` (a web site) or `cage` (the id of a network of the cage builder that the person has switched on).
The tools are the same; the verbs differ, and `ringside.guide` says which targets are there and how each is worked.

- A web site: open, type, choose, click, read. What a step would send waits for the person's yes.
- A system in a Steel Cage: open (at a terminal), type (a field by the words before it), press (a key), line (a command at a machine),
  happen (cut CABLE, mend CABLE, power off NAME, power on NAME). `begin` puts the cage back as it was when it was switched on, so every
  task is written on a fresh system, and a recovery plan can begin with the disaster. Nothing waits for a person: a cage is sealed.
  A field that hides its text is typed by the desk with the cage's password, which is in no book, no answer and no log.

Ringside names the tools of both plugins in `requires.tools_optional` (core v0.1-dev45, PT11 to PT14) and none in `requires.tools`,
so it loads with the browser plugin, with the cage builder, with both, or with none; a target whose plugin is missing is refused by name.

## How it works with the other plugins

Ringside has no browser, no cage and no network. It is placed in the core (CORE_MI); every use of the product is
`context~tool(...)` for the same person (core dev42): six tools of the browser plugin, five of the cage builder.
So the operator's browser rules decide which sites can be documented, and a step that would send data waits
for the person's yes on Cornerman's page /approvals. Ringside cannot say yes.

A request to a plugin has few passes, and a pass that waits is run again. `RpTarget` therefore remembers each
answer of the browser by its place in the work, in the plugin's store. What was answered is never asked again;
a call that needs more answers than one request allows says MORE and goes on at the same call; a step that
waits for the person says WAITS_FOR_PERSON and goes on at the same call after the yes.

## Limits of dev2

- No page of its own yet, no price: the meter `ringside.checks` counts finished checks, and Tom Dyer sets its rate.
- In a cage no 3270 yet: a 3270 terminal is told as a terminal, but its screen was not tried. A task left open under dev3 should be dropped and begun again under dev4.
- One password for a cage (the cage's own). A product with several secrets needs the operator's secrets, which the plugin does not have yet.
- Nothing is made empty on a site: a task begins at the first page, and `check` sends again what the tasks send (the person is asked again each time).
- The tools concept, message and fact of the desk are not offered yet.
- Password, card and code fields are refused by the browser.

## Test

    ALCHEMY_REPO_ROOT=/path/to/alchemy sh run_tests.sh

1. The manifest is what `tools/make_manifest.rex` makes from `RpTools.cls`; the desk in the plugin's folder is oorexx_ringside's, unchanged.
2. `tests/run_core.sh`: the real core, the real browser plugin in a process of its own, `tests/shop.py`: 15 checks.
3. `tests/run_cage.sh`: the real core, the real cage builder with its host and keeper, a pair of AS/400 in a cage: a clerk's task at a
   terminal, a task at a console, a recovery plan that begins with `power off NODEA`, check in parts, the three prints: 29 checks.

`tests/expected.txt` was written before the code of each version. The run scripts and the set-up of the two tests are the browser
plugin's and the cage builder's own, with Ringside's part marked; `tools/make_cage_test.py` makes `tests/unit_cage.rex` again from
the builder's test and `tests/cage_main.rex`.
