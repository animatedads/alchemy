# Ringside (working name) v0.1-dev1

Documentation written by using the product.
Architecture: Tom Dyer. Code and this text: Claude (Opus 5.6), 29 December 2026.

## The rule

A step is done first and written second. "You see ..." is written only when it was seen. Before a manual is printed, every task is done again from an empty product; a task that fails is left out, and the page says so. The writer never reads the product's code.

## Parts

| Part | What it does |
|---|---|
| `src/RsWriter.cls` | The tools of the writer (an LLM, by JSON lines): look, try, begin, step, expect, end, drop, concept, message, fact, gaps, claims, check |
| `src/RsWebTarget.cls` | A web site, by the ooRexx browser. The operator lists the sites that are allowed |
| `src/RsCageTarget.cls` | Any machine in a Steel Cage: command line, 5250 screen, and disasters (cut, mend, power) |
| `src/RsBook.cls` | The book: one neutral JSON file, `ringside.book/1` |
| `src/RsPrint.cls`, `src/RsSpeech.cls` | Markdown and HTML from the book. No product is needed to print |
| `tools/chrome.py` | Does the finished manual again in Chrome, by the words that a reader has, and takes the pictures. What Chrome cannot do is not printed |

## Use

    rexx bin/write.rex TARGETFILE BOOK LINES
    rexx bin/write.rex TARGETFILE BOOK CHECK
    rexx bin/print.rex TARGETFILE BOOK HTML PICTURES

`CHECK` is for a new version of the product: it names the task and the step that are no longer so. Examples of target files are in `books/`.

## Kinds of topic

- task: steps, each with what the reader sees
- concept and message: quote words that were on a screen
- fact: a command and its answer ("both systems are active")
- runbook: the disaster is done first, in a cage; then the recovery. It carries the day of the last rehearsal

## Limits

- No LLM has written with it yet. The lines in `tests/*.said` were written by Claude (Opus 5.6), who also wrote the code.
- Goals, notes and meanings are the writer's own words. `claims` lists them for a person to read; nothing proves them.
- A runbook is proven against the emulated machines of the cage, not against the real ones.
- Passwords come from a file of the operator (`secret LABEL=FILE`) and are not written to the book or the journal. One label has one secret, so a task about a wrong password cannot be written yet.
- Browser dev24 has two defects that matter here: it does not send a form with only a button (REQ-00016963), and it passes over `onsubmit="return confirm(...)"` (REQ-00016965). For the second one the run in Chrome is needed. Autobuild may have no Chrome; the suite then says NOT TESTED.
- Not here yet: mainframe screens, the Cornerman plugin, Word and DITA.
