# oorexx_screen_designer v0.1-dev2: AS/400 and IBM i work in the ooDialog Designer

Architecture: Tom Dyer. Code: Claude (Opus 5.6). This file: Claude (Opus 5.6).
5250 terminal: Terminal Machine (ChatGPT). RPG and CL engine: oorexx_asm_machine
(Claude Opus 5.6 and Fable 5.2). Licence: CPL 1.0.

Two plugins for the designer (`provides = view`, designer v0.75 or later):

- `plugins/screens`: display files, drawn on the designer's forms.
- `plugins/rpg`: RPG III, RPG IV and CL, edited, checked, run, stepped, tested.

They change none of the designer's files except `plugins/index.txt`.

## Screens

A dialog unit is a quarter of a character wide and an eighth of one high. So
a form of 320 by 192 dialog units is a screen of 24 lines by 80, and the
designer's own canvas is the drawing surface.

- **The form** carries places, widths and texts.
- **The source** (`NAME.dspf`, a document of the project) carries the rest:
  edit codes, conditions, keywords, comments. The two are matched by name.
  Form to source changes only what the form shows.
- The same form is also an ordinary ooDialog program.

| On the form | In the display file |
| --- | --- |
| Text | a constant |
| Entry field | usage B; read only: O; password: I with DSPATR(ND) |
| Entry field with NUMBER | shift Y, 0 decimals |
| Entry field without UPPER | CHECK(LC) |
| Button "F3=Exit" | the text, and CA03(03). F3 and F12 are CA, the others CF |
| Anything else | refused by name |

**Try** works the screen on the estate's own 5250. `NAME=Smith; LIMIT=500; F6`
types into the fields, presses the key, and shows what the program would get.

## RPG and CL

A member is a document of the project: `.rpg`, `.rpgle`, `.clp`, or `.pf` for the
DDS of a file. A program takes the members it calls and the files it uses along.

| Button | Input line | What it does |
| --- | --- | --- |
| New | `PAY rpgle` | a new member |
| Line | `12` | the line by its fields, with their columns |
| | `12 OP=ADD LEN=7` | those fields changed, each on its side of its columns |
| | `+12 C OP=MULT F1=HOURS` | a new line behind line 12 |
| | `-12` | line 12 taken away |
| Check | | is it right? A mistake is shown at your own line |
| Run | | what it prints, and its fields when it ends |
| Step | `+1` `-1` `25` `start` | through the run by statements, both ways |
| Test | `keep NAME` | the last run as a test; with nothing typed, all tests |

- **Columns** are data: `rpg-columns.txt`. Nobody counts them.
- **The editor** (native studio) colours by column, completes operations only in
  the operation's columns, and marks what stands in the wrong place.
- **Quotes** in the input line: single quotes are RPG's own and stay; double
  quotes hold a value with blanks: `12 EXPR="N = N * 7"`.
- **A kept test** shows that nothing changed. It does not show that IBM's system
  does the same. `from` in the `.rpgtest` document says how a test came about.

## A new engine

One subclass of `RpgEngine` (listed in `RpgEngine.cls`) in a file of its own, and
one line in `engines.txt`. PUB400 is meant to be the second. An engine whose
`real` is true is IBM's own system.

## A new terminal

One subclass of `ScreenTarget` (its answers are listed in `ScreenTarget.cls`)
in a file of its own, and one line in `targets.txt`. The view, the form and
the picture stay as they are.

## Install

1. Copy `plugins/screens` and `plugins/rpg` into the designer's `plugins`.
2. Add both `index-entry.txt` files to the end of `plugins/index.txt`.
3. Add `"screens"` and `"rpg"` to the list in the designer's `tools/plugins.rex`.

## Tests

    rexx tests/run_all.rex
    rexx tests/t01_screens.rex PLUGINS
    rexx tests/t03_rpg.rex PLUGINS
    rexx tests/t04_columns.rex plugins/rpg FOLDER [BASELINE.json]
    rexx tests/t02_random.rex 1000 7 TERMINAL_MACHINE/src FOLDER
    python3 tests/witness/dds_columns.py FOLDER

- `t01`: 72 checks. Edited lengths are IBM's own examples.
- `t03`: 42 checks, through the plugin host.
- `t04`: the column sheets against programs others wrote. With OpenRPG (MIT, read
  where it lies, not in this package): 95 programs IBM's compiler accepted on a
  real IBM i, 2164 lines by columns, all the same when taken apart and put
  together. For RPG III there are only the 60 lines of the engine's examples.
- `t02`: 1000 random screens over the form and back, each sent as a 5250 data
  stream and read by the Terminal Machine.
- `dds_columns.py`: reads the columns with no code of the plugin's. The same
  author wrote both, so a misreading of IBM's text could be in both.

## Not done, not tested

- **No real AS/400 has compiled this source.** No CRTDSPF has been run.
- Not opened in the running studio or the page; tested through the plugin host.
- The engine (oorexx_asm_machine dev30) refuses WORKSTN, so no RPG program can use
  a screen here yet. What else it refuses, it refuses by name.
- On the page the source is plain text: colours and completion are the native
  studio's.
- Step shows no fields inside data structures, and no arrays.
- The Terminal Machine takes letters in a numeric field; Try says so beside it.
- Refused by line: help specifications, display size conditions, two display
  sizes in one file, conditions over several lines, date, time, floating point
  and double-byte types.
- Subfiles: SFL keywords are kept, but the picture shows one line of one, and
  records shown together are not checked against each other.
- REF and REFFLD: the field is kept; its length is not known, and that is said.
- Texts are plain ASCII, code page 037.
- The 5250 check is 24 by 80 only, and leaves out conditioned fields.
- Problems found in a source are said in English only; the view is also German.
