# oorexx_orphan_finder v0.1-dev1

Finds the code of a module that never runs, says why, and makes it run on the bench to see what it does.

- Architecture: Tom Dyer
- Code, tests and this file: Claude (Opus 5.6), 2 January 2027
- C interpreter v0.43: ChatGPT, Claude and Muse. PL/I interpreter v0.118: Claude. Both are used unchanged.
- Rasen Falcon lane: `orphan-finder`

## Run it

Put `src` and the `src` folders of the two interpreters on REXX_PATH.

    rexx bin/orphan.rex examples/wages.c --input examples/wages.in1 --input examples/wages.in2 --bench

- Each `--input` is a run of its own. The runs are added together: code is reported when no run came to it.
- `--driver FILE` is source put behind a module that has no main program. The driver itself is not reported.
- `--entry "NAME NAME"` says which routines others call from outside.
- `--steps N` ends a run after N steps of the interpreter.
- Exit 0: everything ran. 1: something did not. 2: a wrong call, or a source that the interpreter does not take.

## What it says

| word | a whole routine |
|---|---|
| ORPHAN | nothing refers to it, or only it calls itself |
| ISLAND | only code that nothing comes to refers to it |
| HELD | its address is taken, and no run called through it |
| NOT_CALLED | a call to it stands in live code, and no run came to that call |
| ENTRY_UNUSED | an entry for others that no run used |

| word | a part of a routine that did run |
|---|---|
| GUARD_SHUT | its condition was asked and always answered the same; the values of its variables are given |
| SHUT | its condition has no variable, such as `if (TRACE)` with TRACE 0: no input opens it |
| NOT_ASKED | its condition was never asked |
| NO_CASE, NO_CONDITION, NO_TURN | no such case, no such ON condition, no turn of the loop |
| BEHIND_JUMP | behind a statement that always leaves, and no label leads there |
| STOPPED_BEFORE | every run left or ended before it |

## The bench

`--bench` runs the program again for each finding, and answers the one condition otherwise the first time it is asked.
A switch is given the value of the case. An ON-unit gets its condition signalled. A whole routine is called with 1 for
each parameter; `survey~enter(finding, values)` calls it with values of your own.

ENDS means that the program came to its end. It does not say that the answer is right. BREAKS names what stopped it.
**A guard opened by hand gives a state that the program may never reach by itself**, so a BREAKS is a question to look
into and not yet a fault. In C a routine is called in place of main, so what main sets up is not there.

## Checked on 2 January 2027

- C against gcov, one statement to a line: 166 programs of the interpreter's corpus, 609 of 609 lines agree; gcov says
  that 70 never ran. Not compared: 71 programs that the interpreter stops on purpose, and 3 that gcc does not take.
- PL/I against the engine's own count of lines: 979 of 1126 programs, 17032 lines, no difference, and the same output
  with and without the listener. The engine refuses the other 147 when they are run plainly. Three programs that never
  end took longer than the 100 seconds given.
- An early listener asked PlEngine~inspect for a member behind a pointer without a value. That ends the program, so two
  programs ran differently when watched. The listener no longer does so, and a test holds it.

`tests/gcov_witness.sh FOLDER WORK` repeats the comparison with gcov. It needs gcc and is not part of run_tests.sh.

## Limits

- C and PL/I only. C++ reads a template again for each instance, so its statements need another way to be numbered.
- The unit is a statement. The second half of `a && b`, or one side of `?:`, is not reported.
- C: statements inside `({ .. })` are not counted. Names are followed by name, so a call through a pointer shows as HELD.
- PL/I: every mention of a procedure's name counts as a reference. That can hide an orphan; it cannot make one up.
  ENTRY statements, %INCLUDE members and the older flavours (MVS, AS/400, z/OS) cannot be given yet.
- The bench cannot open a WHEN of SELECT(expression), or a DO loop without WHILE.
- One source at a time: an entry used only from another source looks unused. `--entry` is for that.
