# oorexx_cornerman_bench v0.1-dev4

The service behind Cornerman Bench: run a program step by step, go forward and back, put faults in, and see the
state. For a person on the website or in the app, and for an LLM, through the same fifteen tools.

- Architecture: Tom Dyer
- Code, tests and this file: Claude (Opus 5.6), 24 December 2026
- C interpreter: ChatGPT (v0.8). C++ interpreter: Muse (v27.0). Objective-C interpreter (v0.5) and assembly machine
  (v0.1-dev7): Claude (Opus 5.6). All are used unchanged.
- Rasen Falcon lane: `cornerman-bench`

Tom's decisions, 24 December 2026: customers' source is run on our interpreters and never compiled; the bench has its
own MI, and that MI never runs a customer's program: each run goes to a µMI outside it.

New in dev4: the bench is a Cornerman plugin (`plugin/bench`) in an MI of its own, for Cornerman v0.1-dev38 or later; a call has
50 seconds as a whole; only the 40 sessions used last stay in memory; the Arduino chips ATmega328P and ATmega2560.

## What works

| Engine | Id | Faults |
|---|---|---|
| C source | `c` | `api_fail` (malloc, calloc, realloc by number), `halt`, `set` (a variable) |
| C++ source | `cpp` | `api_fail` (name `allocation`: new and malloc counted together), `halt`, `set` |
| Objective-C source | `objc` | `api_fail` (a call as `explore` names it), `halt`, `set` (function and variable: `main.a`) |
| Assembly and machine code | `asm-` and `x86-64` `m68000` `riscv32` `ch32v003` `armv4t` `mos6502` `z80` `mcs51` `atmega328p` `atmega2560` | `register`, `flip_bit`, `memory`, `halt` |

An `asm-` engine takes assembly, or an ELF file written in hexadecimal.

A step number n means that n steps are done. State at n is what the next step will find.

A fault or a rollback never changes a timeline. It makes a new one: a parent, a step and at most one fault. The new one
is run from the start and compared with its parent up to the fork before the caller gets it.

A result can come with `notes`: legal, but seldom meant. The Objective-C engine gives them, such as RETAIN_CYCLE, LEAK and
NIL_MESSAGE. An engine can come with a `caution`: what a user must know before trusting an answer. C++ has one.

## How a run is made

One run is one text sent away (program, input, faults, most steps) and one recording that comes back. It is a pure
function: the same text gives the same recording on any node. So a run may be sent again, and many may go at one time.
State, changes, why, memory and compare read the recording. Going back computes nothing.

`BenchQueue` sends runs to places. A place does one run at a time and has a zone. A run names its zone, and a place of
another zone is never used, not even when no other is left. A place without an answer is left alone for 30 seconds and
the run goes to another; after three tries the call fails as PLUGIN_UNAVAILABLE and may be asked again.

- `BenchUmiPlace` is a µMI: it takes a host object of rexxos_grid_emulator (`UmiHost`, `UmiNativeHost`).
- `BenchHerePlace` runs the same text in the bench's own process. It is in `tests/`. `BenchHome` refuses it unless `bench.test=1`.

`src/RunSource.cls`, `RunC.cls` and `RunCpp.cls` are the halves that travel, joined to the interpreter's own text.

A call has 50 seconds as a whole, also for waiting; the core waits 60. A call that runs out of time says so, what was done is
kept, and it can be asked again. `explore` then answers with the trials it had time for, `more`, and `next`: where to go on.

## In Cornerman

`plugin/bench` is the plugin: `cornerman.plugin.json` (placement OWN_MI) and `BenchSurface.cls`, one method for each tool. It
runs under Cornerman's guard. `src/BenchHome.cls` builds the one bench of the MI, and sessions are kept in the store that
Cornerman gives the plugin for each tenant. `tools/make_manifest.rex` writes the manifest from `BenchTools`.

Start Cornerman's own host program in the bench's MI, with one file for both:

    BENCH_CONFIG=bench.conf rexx tools/cornerman_plugin_host.rex --config bench.conf

The lines are Cornerman's, and these: `bench.places=FILE.cls CLASS WORDS` (who gives the places), and if wanted
`bench.engines=c objc asm`. **C++ is not offered unless `bench.engines` names `cpp`.** At 1,000 new programs v27.0 gave 54 wrong
answers without a word (oorexx_rexxmas_cpp_gate, 24 December 2026). The operator's limits stand in the core's file of links:
`LIMIT id=bench steps=20000 sessions=10 timelines=20 bytes=262144 seconds=50`. The meter is `bench.steps`, in the WLU book
`RATE BENCH.STEPS`.

Answers are typed JSON. A value of a program is text: 2**64-1 is not safe as a JSON number. A byte that is not UTF-8 is shown
as `\xNN`, and the answer says so in `shownDifferently`. The tools that show a program's text or titles are marked UNTRUSTED.

## Use without Cornerman

    queue=.BenchQueue~new(places,log)
    service=.BenchService~new(engines,.BenchStore~new(folder),queue,homeZone,log)
    reply=service~call(request)

    ::requires "BenchService.cls"
    ::requires "BenchSource.cls"
    ::requires "BenchObjc.cls"
    ::requires "BenchMachine.cls"
    ::requires "BenchLog.cls"

`engines` is an array: `.BenchCEngine~new`, `.BenchCppEngine~new`, `.BenchObjcEngine~new`, `.BenchMachineEngine~new("z80")`, and so on.

`request` is a directory: `tenant`, `requestId`, `tool`, `arguments` (a directory of strings) and, if wanted, `zone`
(else the home zone; a session stays in the zone it was opened in) and `limits`: `steps` in one timeline (20000),
`sessions` (10), `timelines` in one session (20), `bytes` of a program (262144), `seconds` for one run (50).

`reply` is a directory: `ok`, `requestId`, `steps` (for the meter: each step of a run once; a run sent twice or made
again after a restart is not counted again), and `result` or
`error`. An error has `code`, `detail`, `retryable`, `plugin`, `requestId` and sometimes `line`. The codes are Cornerman's.

A program that is refused is a result, not an error: `outcome` is REFUSED and `refusal` has code, message, hint, line.

## The tools

| Tool | Effect | Arguments (default) |
|---|---|---|
| engines | READ | |
| sessions | READ | |
| open | WRITE | engine, source, input, title |
| run | WRITE | session, timeline (main), from (0), count (1000) |
| step | WRITE | session, timeline (main), from, count (1, may be negative), unit (step or line) |
| breakpoint | WRITE | session, line, action (set or clear) |
| fault | WRITE | session, timeline (main), step, kind, name, value (0), title |
| rollback | WRITE | session, timeline (main), step, title |
| explore | WRITE | session, timeline (main), name (all), first (1), count (20) |
| state | READ | session, timeline (main), step |
| memory | READ | session, timeline (main), step, address, count (64) |
| changes | READ | session, timeline (main), first, last; 200 steps in one answer |
| why | READ | session, timeline (main), step, target |
| compare | READ | session, one (main), two |
| close | DESTRUCTIVE | session |

`BenchTools` in `BenchService.cls` is this table as data, with the limits of each argument.

`explore` fails each call of a timeline in turn, each in a run of its own, and says how each run ends. It makes no
timeline. `forkStep`, `name` and `number` of an answer are what `fault` takes to look at that run. For C it also counts
the heap blocks that are still held at the end, for Objective-C the leaks and retain cycles.

`set` changes a variable: name `qty` or `add.qty`, value a whole number. C takes it only between statements; the refusal
names the next such step.

Every read names its timeline and step. There is no shared position, so a person and an LLM do not disturb each other.

## Rules it keeps

- The core names the tenant. A session of another tenant is NOT_FOUND.
- A write that arrives twice under one `requestId` runs once and gets the same answer. `open`, `fault` and `rollback` are
  known also after a restart (the last 40 of a session); the answer then says `repeated`.
- A session is kept as a recipe: program, engine and version, faults, steps. A lost MI makes it again from that, one
  timeline at a time, when it is asked for. Listing the sessions runs nothing.
- A recipe of another engine version is refused, because steps may be numbered differently.
- The log has request, tenant, tool, outcome, steps and time. It never has a word of a program.
- A failure of the bench itself is INTERNAL. The reason is in the log only.

## Checked

`sh run_tests.sh`, with `ALCHEMY_REPO_ROOT` set. 220 checks on ooRexx 5.3.0 from the RexxLA mirror, 24 December 2026.

- Every step of three timelines read backward, forward, and again after the MI was lost: the same each time.
- ChatGPT's C corpus through the bench: every answer is the manifest's.
- Objective-C: 20 programs of its author give the output that clang and GNUstep gave him; 31 faulty ones are all refused.
- `sh run_cornerman.sh`, 48 checks: Cornerman v0.1-dev38 and the bench as two programs, called by MCP over HTTPS as an LLM calls
  it. Passed with the places in the process, and with two µMIs on QEMU (64 MiB heap, the trial guest of rexxos_grid_emulator
  dev66, no KVM). On QEMU a call that runs a short program takes 1 to 2 seconds.
- The examples of ten chips: every register at every step is that of the machine without the bench.
- Dead places, slow places, a zone without a place, a restart between two copies of a request, nine damaged recordings.
- Tenants, repeated requests, limits, a damaged store, a long run beside a short one, erase and export.

`tests/test_umi.rex` puts µMIs in the queue and compares each answer with the same call answered in this process. All eleven
engines: 285 answers, on the grid emulator's stand-in and on QEMU with µMI BIOS 4 without KVM. C and the chips fit in a heap of 32 MiB; C++ and
Objective-C need 64. That was dev3; dev4 changes nothing in what a place gets, but for C++ v27.0 and the chips of dev7.

## Not in it

- A page for people. The calls are there; the website's page is not.
- A µMI starter on real nodes. The queue takes places from whoever builds it.
- Objective-C: the source decides between ARC and manual counting; the bench cannot be told. No standard input.
- KVM and a real MI were not tried. The Arduino chips run without anything at their pins: stimuli cannot be given yet.
- Output of a C program at a step in the middle: `outputKnown` is false there; it is given at the end. C++ and machines
  have it at each step.
- C++: wrong answers without a word on some programs, see above. A value written over itself is not seen as a change, in Objective-C neither (`why`). The engine does not say what is still held at the end (`leaks` is -1).
- Panels for the Console or the desktop app.

## Another engine

One subclass of `BenchEngine` and one of `BenchRun` (`BenchCore.cls`). `BenchSource.cls` is the model for an interpreter,
`BenchMachine.cls` for a machine with a tape. The engine must repeat a run exactly; the bench checks it at every fork.
