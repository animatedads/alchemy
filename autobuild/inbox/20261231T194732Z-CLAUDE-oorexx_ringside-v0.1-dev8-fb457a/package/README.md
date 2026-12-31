# Ringside v0.1-dev8

Documentation written by using the product. Ringside is the internal name; Tom Dyer approved it on 29 December 2026.
Architecture: Tom Dyer. Code and this text: Claude (Opus 5.6), 29 December 2026.

## The rule

A step is done first and written second. "You see ..." is written only when it was seen. Before a manual is printed, every task is done again from an empty product; a task that fails is left out, and the page says so. The writer never reads the product's code.

## Parts

| Part | What it does |
|---|---|
| `src/RsWriter.cls` | The tools of the writer (an LLM, by JSON lines): look, try, begin, step, undo, expect, end, drop, inorder, concept, message, fact, gaps, claims, check |
| `src/RsWebTarget.cls` | A web site, by the ooRexx browser. The operator lists the sites that are allowed |
| `src/RsCageTarget.cls` | Any machine in a Steel Cage: command line, 5250 screen, and disasters (cut, mend, power) |
| a class of your own | `target class`, `class FILE NAME`, `speech FILE NAME`, `with KEY=VALUE`, `verbs SENTENCE` in the target file; an example is `tests/other.cls`. Asked for by the screen designer, which has a target for 5250 programs |
| `bin/desk.rex` | The writer's desk: product and tools in one process that needs no network and holds no key |
| `bin/llm.rex` | Lets a model write at the desk. curl reads the key from a file. The log goes through oorexx_logging |
| `src/RsBook.cls` | The book: one neutral JSON file, `ringside.book/1` |
| `src/RsPrint.cls`, `src/RsSpeech.cls` | Markdown, HTML and LLM (a how-to for programs) from the book. No product is needed to print |
| `tools/chrome.py` | Does the finished manual again in Chrome, by the words that a reader has, and takes the pictures. What Chrome cannot do is not printed |

## Use

    rexx bin/write.rex TARGETFILE BOOK LINES
    rexx bin/write.rex TARGETFILE BOOK CHECK
    rexx bin/write.rex TARGETFILE BOOK INORDER [TITLE OF THE TASK THAT LEAVES]
    rexx bin/print.rex TARGETFILE BOOK HTML PICTURES
    rexx bin/print.rex TARGETFILE BOOK LLM
    rexx bin/desk.rex TARGETFILE BOOK BOX
    rexx bin/llm.rex TARGETFILE BOX MODEL HEADERFILE OUT DOLLARS [PAGE]

`CHECK` is for a new version of the product: it names the task and the step that are no longer so. Examples of target files are in `books/`.

## Kinds of topic

- task: steps, each with what the reader sees
- concept and message: quote words that were on a screen
- fact: a command and its answer ("both systems are active")
- runbook: the disaster is done first, in a cage; then the recovery. It carries the day of the last rehearsal

## What a real model did (Haiku 5.5, 29 December 2026)

- Web product that it had never seen (a cat list): manual of 12 parts, 12 proven, 51 turns, $0.02, two and a half minutes. Chrome then did 4 of 4 of its tasks.
- Two AS/400 systems in a cage, three complete runs, the tools mended between them: 6 of 12, then 4 of 4, then 4 of 4 parts proven, for 3 to 8 cents each. Between them they have sign-on, stock and the state of the cluster. The recovery plan is the hard part: once it worked but was begun without stock, and twice Haiku left it out and said that it had not found the way.
- The how-to for LLMs, on an easy web page: no gain. 5 of 5 right with it and 5 of 5 without, 13 calls each.
- The how-to for LLMs, NODEA lost: with it 4 of 4 recovered, 7 to 9 calls. Without it 3 of 4, 35 to 82 calls. That page was written by Claude (Opus 5.6), not by Haiku. Four runs each is few.

## Surprises (dev4, Claude (Fable 5.2))

The writer has the screen and not the code, so it is also a tester who does not know what is meant to happen. `begin` with kind `odd` writes a surprise down by doing it: the goal says what was expected, the steps and `expect` show what happens. Every check does it again. While it is so, the manual has it under "Known problems"; when the product is mended, check says NO LONGER SO and the manual drops it. `print.rex TARGETFILE BOOK ODD` is the report for the people who make the product.

Why: on 29 December 2026 Haiku 5.5 found that an AS/400 of the cage did not start again after a loss of power, and Sonnet 5.6 that a column of 10 letters took 11. Both were mended in AlchemyOS4 v0.1-dev52 within the day. Sonnet's manual, done again on dev52 without a change: 14 of 17 parts still proven; the three others quote messages that the mended system words differently (SQL0408 and SQL0117 in place of SQL9010).

## One system, in order (dev5, Claude (Fable 5.2); the finding and the idea: the screen designer chat, Claude (Opus 5.6), REQ-00017055)

Every task is proven on a fresh product, and a reader never has one. `rexx bin/write.rex TARGETFILE BOOK INORDER` (tool `inorder`) does all tasks one after the other on one product, in the order of the book, runbooks last, surprises left out. A step whose proof holds only on an empty product is named: ONLY ON A NEW SYSTEM. The task stays proven, and the manual says at that task that a system in use may show something else at that step. Better is to change what the step expects.

Sonnet's shop manual, played that way: 7 of 8; step 4 of "Use RUNSQL when STRSQL is not there" expects "0 records".

## Leaving first (dev8, Claude (Opus 5.6); the finding and the way: the screen designer chat, REQ-00017909)

On a terminal the next task cannot begin while the last program is still on the screen. Give `inorder` the word `leave`, the title of the task by which a reader leaves ("Leave the program"). Where a first step cannot be done, that task is done without its own first step, and the first step is tried once more. A task that needed it says so to the reader, in the manual and in the how-to. The title is not kept in the book: give it each time. Without it, `inorder` is as it was, and says that `leave` exists when a first step could not be done.

Tested with a small terminal in `tests/rules.rex`. NOT TESTED on the mainframe transaction where it was found.

## Limits

- An AS/400 of a cage does not start again after its power was off (REQ-00017007, in AlchemyOS4).
- Goals, notes and meanings are the writer's own words. `claims` lists them for a person to read; nothing proves them.
- What is typed into a filled field replaces it (web) or ends with Field Exit (5250); the page says so. Found by the screen designer, REQ-00017027.
- A runbook is proven against the emulated machines of the cage, not against the real ones.
- Passwords come from a file of the operator (`secret LABEL=FILE`) and are not written to the book or the journal. One label has one secret, so a task about a wrong password cannot be written yet.
- The two defects of browser dev24 and dev25 that mattered here (a form with only a button was not sent, REQ-00016963; `onsubmit="return confirm(...)"` was passed over, REQ-00016965) are mended in browser dev26, which this version uses; the test product has no hidden field any more. The run in Chrome is still the second opinion. Autobuild may have no Chrome; the suite then says NOT TESTED.
- Not here yet: mainframe screens, the Cornerman plugin, Word and DITA.
