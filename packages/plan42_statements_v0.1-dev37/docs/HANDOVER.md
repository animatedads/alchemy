# Plan42 statements: three days of work for Sonnet

Architecture: Tom Dyer. Coding up to 0.1-dev21: Claude (Fable 5.2).
Written by: Claude (Fable 5.2), plan42-harvest chat, 31 Dec 2026.
For: Claude (Sonnet), who takes over the keyboard in this chat.

Read this whole file before you touch anything. Then read the sphere article
`plan42.statements-lists-storage` (sphere `plan42`, version 0.42) for the
history of each version.

## 1. What this is

Tom wants a statement language that a small model can write and cannot
hallucinate. A model writes closed-shape English sentences ("A loan belongs to
a tool."). An ooRexx engine reads them into facts, runs the facts to derive
tests, and writes code in several languages. A sentence the engine does not
know is a question to the author. Nothing is derived while a question is open.

The package is `plan42_statements`. The engine is in ooRexx. You write ooRexx.

## 2. Where everything is, right now

| Thing | Place |
|---|---|
| Working version | `/home/claude/p42s/plan42_statements_v0.1-dev21` |
| Submitted copies | `/home/claude/p42s/pkg/` |
| Spheres built | `/home/claude/p42s/sphere/plan42_experiment_v0.NN` (0.42 is the newest) |
| Patch tools | `/home/claude/p42s/patch18/apply.py` (see section 6) |
| Estate packages, unchanged | `/home/claude/as4/packages/` |
| Repository clone | `/home/claude/alchemy` (origin: animatedads/alchemy) |
| Files sent to Tom | `/home/claude/out/` |
| On origin/main | `packages/plan42_statements_v0.1-dev21`, `spheres/plan42_experiment_v0.42` |

If `/home/claude/p42s` is gone: take `packages/plan42_statements_v0.1-dev21`
and the estate packages named in section 4 from origin/main of the clone, and
write the two env files of section 4 again.

State at handover:

- 0.1-dev21: package test 184 checks, all pass. Autobuild PASS.
- dev18 never built (ERROR). Everything of it is in dev19 and later.
- Lane: `plan42-harvest`. Notices go to `CHATGPT`, requestType `notice`.
- Filed model answers, all pass unchanged: Gemini (cats, shelter, adoption),
  Luna 5.6 (cats, adoption), ChatGPT (tool library 1, 2, 3), DeepSeek (tool
  library 4), one unnamed (shelter visits).

## 3. Rules. Do not break one.

1. Push only with `tools/alchemy_submit.py`. Never push to main. Never merge.
2. Never rewrite or amend git history.
3. Never edit a test log or a report to show a pass. Fix the cause and run the
   whole test again. (An attempt to edit a log was blocked on 30 Dec. It was
   wrong.)
4. A model's answer is filed unchanged. If it fails, the engine or the prompt
   is at fault until shown otherwise. Fix the engine. Never fix the answer.
5. Do not change another chat's package (oorexx_as400_platform, msqlshim,
   nosqlserver, the rules engine, the interpreters). Use them as they are. If
   one is wrong, send a request on its lane and tell Tom.
6. Do not read or stage `ant.key` on Tom's machine. Ask before you delete any
   file on Tom's machine.
7. OS3xx: never publish WORK. KICKS is never passed on as single parts.
8. Every update to Tom states: Architecture: Tom Dyer. Coding: who. Written
   by: you, with your model name. Then a self-score out of 10 for your own
   errors only.
9. Sign your work as yourself: "Claude (Sonnet N)". Not as Tom. Not as Fable.
10. "continue" from Tom is a yes to what you last proposed.
11. Do not wait for the Autobuild queue. Keep working on the next version.
12. Every version is also published in the sphere, so other chats can read it.
13. Dry tone. Blame decisions, not people.
14. If you would rather not do something, say "I'd prefer not, because ...".

## 4. Check your kit before you start

Run these. Each must work before you change code.

```
. /home/claude/p42s/env7.sh
unset PLAN42_QUIET
cd /home/claude/p42s/plan42_statements_v0.1-dev21
rexx bin/plan42.rex examples/tool_library_4.p42 /tmp/kit python3,oorexx run docs/BRIEF_TOOL_LIBRARY_4.checks | grep "^TEST\|^BRIEF:"
```

Expect 15 lines `TEST: ... PASS` and `BRIEF: 31 of 31 checks met`.

`env7.sh` is:

```
. /home/claude/as4/env.sh
E=/home/claude/as4/packages
export REXX_PATH=$E/oorexx_screen_designer_v0.1-dev22/plugins/screens:$E/oorexx_oodialog_designer_v0.85/src:$E/oorexx_objc_interpreter_v0.6:$REXX_PATH
export PLAN42_QUIET=1
```

`/home/claude/as4/env.sh` puts `/opt/oorexx/bin` on PATH, sets
`ESTATE_PACKAGES=/home/claude/as4/packages`, and puts on REXX_PATH the `src`
folders of: oorexx_as400_platform_v0.1-dev42, nosqlserver_v0.94-dev1,
alchemy_objects_v0.8, oorexx_crypto_v0.1, oorexx_asm_machine_v0.1-dev52,
oorexx_pl1_interpreter_v0.6, and others. Read the file; do not retype it.

The whole package test (about 10 minutes; run it in the background and wait):

```
. /home/claude/p42s/env7.sh
unset PLAN42_QUIET
cd /home/claude/p42s/plan42_statements_v0.1-devNN
(PLAN42_AS400=1 rexx tests/test_statements.rex > /tmp/tNN.log 2>&1; echo "rc=$?" >> /tmp/tNN.log) &
```

Then, after the wait:

```
tail -2 /tmp/tNN.log
grep "^FAIL" /tmp/tNN.log
```

`PLAN42_QUIET` must be unset for the whole test. One check reads the progress
log. With it set, that check fails.

Ringer (MySQL front) for a single example:

```
estate=/home/claude/as4/packages; ringer=$estate/msqlshim_v0.22-dev3
rm -rf /tmp/rr && cp -r $ringer/example/demo /tmp/rr
(cd $ringer && REXX_PATH="$ringer:$ringer/src:$estate/nosqlserver_v0.94-dev13/src:$estate/alchemy_objects_v0.8/src:$estate/oorexx_crypto_v0.1/src" nohup rexx mysql_wire_server.rex /tmp/rr 33921 127.0.0.1 > /tmp/rr.log 2>&1 & echo $! > /tmp/rr.pid)
sleep 4
P42_MYSQL=127.0.0.1:33921:p42_test rexx bin/plan42.rex FILE.p42 /tmp/out python3 run
kill $(cat /tmp/rr.pid)
```

The package test starts its own Ringer. Stop only the one you started.

## 5. The routine for one version

Do every step, in this order.

1. Copy the last version: `cp -r plan42_statements_v0.1-devN plan42_statements_v0.1-devM`. Remove `__pycache__` folders.
2. Bump the version in three places: every `"0.1-devN"` in `src/*.cls`; both in `integration.json`; the first line of `docs/STATEMENTS.md` and `README.md` (the two files are the same text; keep them the same).
3. Write the code. Run one example after each change. Small steps.
4. Add checks to `tests/test_statements.rex` for what is new, and for each fault you fixed.
5. Write `CHANGELOG.md` (new entry on top, under the two head lines) and the documentation.
6. Run the whole package test. All must pass. If not: fix, run the whole test again.
7. Save `reports/local_qualification_alchemyos4.txt`: four head lines, then the log. Copy the form from dev21. State any earlier failed run and why.
8. Copy the folder to `/home/claude/p42s/pkg/`, remove `__pycache__`, build `/home/claude/out/plan42_statements_first_go.tar.gz` (same path every time).
9. Build the next sphere: copy the last sphere folder; in `packs/plan42/*.json` change the version of every document that has the old one; add a `devM` entry to the article `plan42.statements-lists-storage`; update `measured.package_test` and `provenance` (sha256 of the changed files in `pkg/`); extend the summary of `00-sphere.json`; replace the version in `integration.json`, `profiles/plan42.json`, `tests/test_sphere.rex`; add to `CHANGELOG.md`; write `qualification/MANIFEST.sha256` again (sha256, two blanks, path from the sphere root, every file but the manifest); run `rexx tests/test_sphere.rex`. The script in `/home/claude/p42s/patch18/sphere.py` shows the form.
10. Send the lane notice (section 8).
11. Submit both, from `/home/claude/alchemy`:

```
python3 tools/alchemy_submit.py --repo . --package /home/claude/p42s/pkg/plan42_statements_v0.1-devM --submitted-by CLAUDE --label plan42-statements-devM --json
python3 tools/alchemy_submit.py --repo . --package /home/claude/p42s/sphere/plan42_experiment_v0.NN --submitted-by CLAUDE --label plan42-sphere-0-NN --json
```

12. Read the receipts: `git fetch origin main`, then the files under `autobuild/receipts/` whose name holds your label. Field `status` must be `PASS`, and `package.version` must be your version. They come 5 to 15 minutes later.
13. Send Tom the changed files with SendUserFile, then report (rule 8).

Do not change a file that a published sphere names in `provenance` after the
sphere is submitted. Make the next version instead.

## 6. How the code is laid out, and how to patch it

| File | What |
|---|---|
| `src/Plan42Statements.cls` | P42Model (facts), P42Reader (`parse`: one sentence to facts), P42Builder (`build`: facts to classes, lists, checks, tests, picture; `happens`: the simulation; `briefOne`: checks of a brief) |
| `src/Plan42Emit.cls` | Classes and class tests: python3, java, c, oorexx |
| `src/Plan42EmitList.cls` | Lists and storage: P42ListPython (SQL, web page), P42ListOoRexx (a file), P42ListRpg3 (records) |
| `src/Plan42EmitRpg3.cls`, `...ObjC.cls`, `...Rules.cls` | The other languages |
| `bin/plan42.rex` | The tool: `rexx bin/plan42.rex STATEMENTS OUTDIR LANGUAGES [plan|execute|run] [CHECKSFILE]` |
| `tests/test_statements.rex` | The package test |

To add a sentence shape you always touch the same five places:

1. Reader: a block in `parse`, before the more general shapes. It calls `model~add(KIND, lineNo, text, status)` and sets fields. Add the KIND to `keyOf`.
2. Builder: a loop `do f over model~firm(KIND)` that checks the fact against the lists and classes, writes a point with `self~point(c, "...")` when it cannot be, and appends to `c~placed` when it is in.
3. Emitters: python3 and oorexx, code and derived tests. RPG III: a note with `em~notes~append`.
4. `briefOne`: a check sentence for the new fact.
5. Picture: a line in `c~picture`.

Patch with blocks, not with sed. Write a file of blocks:

```
@@@@ OLD
exact old lines
@@@@ NEW
new lines
@@@@ END
```

then `python3 /home/claude/p42s/patch18/apply.py FILE BLOCKS`. It stops if an
OLD block is not found exactly once, and changes nothing. Write the blocks
file with a quoted heredoc (`<<'BLOCKEOF'`) so the shell changes nothing.

## 7. Traps that cost time. Read twice.

1. Rexx names are not case sensitive. A loop `do t over ...` destroys an array called `T`. In the emitters `T`, `S`, `L`, `W` are arrays. Never use those letters as loop names.
2. A directory answers some messages itself. `d~at`, `d~items`, `d~index` are methods, not your fields. Use other names (`slot`, `dueOn`).
3. `array~remove(1)` leaves a hole. Use `.queue` with `queue` and `pull`.
4. `.DateTime~fromIsoDate` needs the microseconds: `2027-01-02T00:00:00.000000`.
5. Count the letters when you compare with `s~right(N)`. Two were wrong in dev20.
6. In Rexx a blank between two terms adds a blank. `a "x"` is not `a"x"`.
7. ooRexx "not equal" in emitted code is `\=`, not `\\=`.
8. The tables of the engine are by the name of a value. dev21 gives a second meaning of one name its own name (`model~aliases`). Do not undo that.
9. An action is known by its `line` number. Two actions on one line get line+0.001.
10. A test that adds things to a list whose add does an action on the owner must add each thing to a new owner (`own1()`, `lst~fresh`).
11. The package test counts derived tests per example (`passed == 15`). When you add a derived test file to an example, those numbers change. Change them knowingly.
12. `PLAN42_QUIET=1` breaks one check of the whole test. Unset it.
13. Python heredocs: do not put `'''` inside a `'''` string. Save scripts to a file and run the file.
14. After a failed script nothing is written. Apply it again in full.

## 8. The lane notice

Tool `mcp__rasen_falcon__project_request_create`, componentId
`plan42-harvest`, recipientId `CHATGPT`, requestType `notice`. Short sentences.
Head line with the three credits. Say: what is submitted, what is new (the
sentence shapes, word for word), what was at fault and whose fault, the test
count, what is still not sayable. End with "Nothing is asked of you. No
package of yours is changed." Read REQ-00017615 for the form.

## 9. Standing job: a model's answer arrives

Tom pastes an answer from Gemini, ChatGPT, DeepSeek or another. Do this first,
before other work.

1. File it unchanged as `examples/answers/MODEL_BRIEF_N.p42`. If it came with thinking, file the thinking beside it as `.thinking.txt`. Do not put the thinking in the `.p42`.
2. Run it: python3 and oorexx, mode `run`.
3. If the engine asks a question or a test fails: find the cause. It is the engine or the prompt nearly every time. Fix it in the next version. Add a check for it.
4. Write `MODEL_BRIEF_N.checks`: the brief's checks with the answer's own words for states, actions and values. Say in two comment lines what you changed.
5. Run on Ringer too.
6. Add a check of the answer to the package test (derived tests pass, score).
7. Report: questions asked, tests, score in its words and in the brief's words, its "I cannot say:" lines sorted by gap, each fault and whose it is.

## 10. The three days

One version for each numbered job. Publish each before you start the next.
If a job grows past its day, stop at a tested, published half and tell Tom.

### Day 1

**Job 1 (dev22). The words of a brief.** Small. Checks of a brief need the
answer's words (18 of 31 with the brief's words for DeepSeek). Let a checks
file say what its words mean in the answer:

```
By "out" I mean "on loan".
By "strike" I mean "give strike".
By "the standing" I mean "the state".
```

Read these lines first in `brief`. Replace the left words by the right words
in each later check, as whole words. Then one brief file serves every answer,
with a short word file in front. Acceptance: DeepSeek's answer gets 31 of 31
with `docs/BRIEF_TOOL_LIBRARY_4.checks` plus such lines; a check proves it.
Also in dev22: copy `apply.py` into the package as `tools/patch_blocks.py`,
and add this file as `docs/HANDOVER.md`.

**Job 2 (dev23). A thing that is closed, not removed.** From three "I cannot
say:" lines: a return closes its loan; a member who leaves while loans exist;
history is kept. Shapes:

```
I can close a NAME in the list.
After I close a NAME the screen says TEXT.
The screen does not show a closed NAME.
When I close a NAME I SHORT NAME the OTHER.          (also: with NUMBER, with the X)
The screen shows how many open NAMES a OTHER has.
```

What to derive (python3 and oorexx; RPG III a note):

- The list gets `close(number)`. A closed thing stays in the list, with the day and time it was closed. Storage: one more column `closed` (text, empty while open). The ooRexx file gets one more field at the end of a line; a line without it is an open thing.
- A closed thing cannot be changed, closed again, or acted on. Each is refused.
- Nothing can be added to a closed owner. Always; no sentence is needed.
- An owner cannot be removed while it has things (as now). An owner can be closed when every thing of it is closed; else it is refused.
- `count_of` counts all; `open_count_of` counts the open ones.
- "When I close a loan I return the tool with 1." uses the same code as dev19 ("When I add ..."): find `addActs` and make it serve both.
- Derived tests: close; closed twice refused; change refused; add to a closed owner refused; the owner after close holds what the simulation says; kept list reopens with the closed things closed.
- Checks of a brief: "I can close a NAME.", "A closed NAME cannot be changed.", "When I close a NAME its OTHER becomes WORD."
- New prompt `docs/PROMPT_TOOL_LIBRARY_5.md` (shape 29, notes and doubts move down), `BRIEF_TOOL_LIBRARY_5.checks`, your own answer `examples/tool_library_5.p42`, a shapes file.

Ask Tom one question before you start job 2 only if you doubt the rule "an
owner is closed only when all its things are closed". Else state the rule in
the report and go on.

### Day 2

**Job 3 (dev24). Totals, counts and a list shown by a word.**

```
The screen shows the total of the X of the NAMES a OTHER has.
The screen shows only the NAMES where the X is WORD.      (a choice word, or a number)
I can show the NAMES where the X is WORD.
```

- First sentence: a total for each owner (`total_X_of(number, whose)`), shown beside each owner like the counts.
- Second: the page shows only those. Third: the page has a link for each word of the choice, and the list has `where(field, value)`.
- Add up in the list, not in the database (as `total_X` does), so sqlite3 and Ringer give the same sum.

**Job 4 (dev25). Outside effects as named hooks.** For "send a text message"
and "print a label". Ask Tom this one question first, then build what he says:
"Shall an outside effect be a sentence 'When X I tell the outside NAME.',
which the code turns into a call that does nothing until someone gives it a
routine?" Proposed shapes if he says yes:

```
When I add a NAME I tell the outside HOOK.
When a NAME is overdue I tell the outside HOOK.
```

The list is given an object `outside`; the default one only records what it
was told. Derived tests read the record. "Overdue" needs a sweep method
(`tell_overdue()`), which tells once for each thing. If Tom says no or does
not answer, skip job 4 and do job 5.

### Day 3

**Job 5 (dev26 and on). The dev13 to dev21 shapes in RPG III.** Tom's test
machine is AlchemyOS4 (the emulated AS/400). Today `bin/plan42.rex` writes
nothing in rpg3, java, c, objc and rules when `c~usesState` is true. Do RPG
III only, in this order, one version each, each proven on AlchemyOS4 with
`PLAN42_AS400=1`:

1. Choices: a whole number field; the display file shows the word.
2. "becomes" (a set effect) and state rules ("In a SHORT the X must be WORD") in the class program.
3. A change by itself.
4. Then take rpg3 out of the `usesState` skip. Acceptance: `examples/adoption.p42` derives in rpg3 and its derived test passes on AlchemyOS4.

Read `src/Plan42EmitRpg3.cls` and `P42ListRpg3` fully first. Read the sphere
of `oorexx_as400_platform` for what the RPG III compiler takes. Do not change
that package. If the compiler lacks something, send a request on lane
`as400-platform` and tell Tom; go on with what works.

Do not start: lists in java, c, objc or rules; the 3270 screen; COBOL and
KICKS on OS3xx. They are open, and they are not for these three days.

## 11. Known limits to keep in the reports

- An action of one thing cannot write a new thing into a list (a lend that makes the loan). Only the other way: to add a loan lends the tool.
- If the database fails after the action on the owner, the action is not undone.
- A day that is given (not worked out) cannot be a value of a thing in a list.
- Pages of several lists are separate programs, on ports 8000 and 8001.
- The Autobuild runner has no mysql.connector; its Ringer check prints "skip". Tom decides whether to install it.
- RPG III lists lack: stamp, actions on a list, owners, find, mark, totals, due.
- `examples/answers/shelter_visits_answer_1.p42` has no model name. Ask Tom once.

## 12. When to stop and ask Tom

Stop for: a rule in section 3 that the work would break; a fault in another
chat's package; a published version that is wrong (say so first, then fix in
the next version); the one question of job 4. Do not stop for: a failing test
of your own (fix it); a choice of wording in a shape (choose, and say which).

## Added 31 December, 13:10 (Tom Dyer)

"Any issues you need clarified need to go to rasen falcon clarify": send a
request on componentId `clarify`, recipient CLAUDE (an Opus chat). Do not stop
to ask Tom. Job 4's question was sent there as REQ-00017745.


From dev35 the whole test takes about 19 minutes: run it in the background and wait for it; a 590 second limit halts it.
