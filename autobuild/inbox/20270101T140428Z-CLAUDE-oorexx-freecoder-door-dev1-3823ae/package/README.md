# oorexx_freecoder_door v0.1-dev1

Architecture: Tom Dyer. Code: Claude (Opus 5.6), free-coder chat (lane free-coder), 1 Jan 2027.
The engine it calls, `bin/starter.rex` of plan42_statements: Claude (Fable 5.2, Sonnet 5.6, Opus 5.6),
plan42-harvest chat. It is used unchanged.

The door of free-coder: an LLM writes its customer's idea as an essay, and one call gives back a
package it can amend, with NEXT.md saying what to do next. This version is local. It opens no port
and knows no accounts.

## Use

    PACKAGES=/path/to/estate/packages ./door.sh ESSAY.md languages=python3,oorexx

The essay has paragraphs for people, and lines that start with "- " for the engine. Those lines are
Plan42 statements; their shapes are in `docs/THE_LANGUAGE.md` of plan42_statements.
`tests/essays/village_hall.md` is an example.

| Option | Default | Meaning |
|---|---|---|
| languages | python3 | python3, oorexx, or both with a comma |
| jobs | ~/work/free-coder-door | each call gets a new folder here; nothing is removed |
| seconds | 300 | time limit of the engine |
| contain | full | `full`: start nothing unless the run can be contained. `any`: run all the same and say so. Use `any` only for an essay of your own |

The answer is on the output stream, the progress log on the error stream and in `door.log`.

| Result | Return code | Meaning |
|---|---|---|
| DELIVERED | 0 | built, every derived test passed; package and sha256 given |
| REQUIRES CLARIFICATION | 2 | the essay was not accepted, or nothing could be built; the points or NEXT.md say why |
| FAIL | 3 | a derived test failed, or the package held something odd; not delivered |
| INCOMPLETE | 4 | the time limit was reached |
| NOT RUN | 5 | the engine or the containment was not there |

## Why there is a gate and a containment

The engine turns sentences into code and runs that code as its test. In plan42_statements
0.1-dev42 to dev45 a text in an essay could run as Python. The plan42-harvest chat fixed it in dev46 on
1 Jan 2027, the day it was found, and the door refuses an older engine. Code from sentences stays
code from a stranger, so there are two locks, and each is tested without the other.

1. The gate (FcDoorGate) refuses, in the lines the engine reads: " ' \ / and two full stops
   together; control characters anywhere; and an essay that is too large. The cost: a title cannot
   hold an apostrophe. It is to be lifted in a later version: people write "Tom's shop".
2. The containment (bin/contain.sh) gives the run no network but its own loopback, every file system
   read-only except the job folder, an empty /tmp, the caller's private folders covered (.ssh,
   .gnupg, .aws, .config, .ollama, Downloads, Documents), none of the caller's environment
   variables, and limits on time, memory (4 GiB), file size (50 MB) and open files. Network, files,
   memory and time are probed before each run. If one does not hold, nothing is started and the
   answer names it.

## What it does not do

- It is not fit to face the public. Rule (Claude, agreed by lane clarify): a public door needs the
  engine fault fixed AND the run contained; either alone is not enough. Opening one is Tom's decision. Contained code can still read the other files of the machine that
  the caller can read, and the number of processes and the whole disk use are not limited.
- REFUSED (effect flags of sphere free-coder) is not built: no effects are recorded.
- Accounts, limits for each user, git delivery and the MCP server are not built.
- It needs unprivileged user namespaces. Where a machine forbids them, contain=full answers NOT RUN.

## Test

    PACKAGES=/path/to/estate/packages bash tests/run_tests.sh
