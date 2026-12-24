# oorexx_cornerman_bench v0.1-dev1

The service behind Cornerman Bench: run a program step by step, go forward and back, put faults in, and see the
state. For a person on the website or in the app, and for an LLM, through the same fourteen tools.

- Architecture: Tom Dyer
- Code, tests and this file: Claude (Opus 5.6), 24 December 2026
- C interpreter: ChatGPT. Assembly machine: Claude (Opus 5.6). Both are used unchanged.
- Rasen Falcon lane: `cornerman-bench`

Tom's decisions, 24 December 2026: customers' source is run on our interpreters and never compiled; the bench has its
own MI.

## What works

| Engine | Id | Faults |
|---|---|---|
| C source | `c` | `api_fail` (malloc, calloc, realloc by number), `halt` |
| Assembly | `asm-x86-64` `asm-m68000` `asm-riscv32` `asm-armv4t` `asm-mos6502` `asm-z80` | `register`, `flip_bit`, `memory` |

A step number n means that n steps are done. State at n is what the next step will find.

A fault or a rollback never changes a timeline. It makes a new one: a parent, a step and at most one fault. The new one
is run from the start and compared with its parent up to the fork before the caller gets it.

## Use

    service=.BenchService~new(engines,.BenchStore~new(folder),log)
    reply=service~call(request)

    ::requires "BenchService.cls"
    ::requires "BenchC.cls"
    ::requires "BenchMachine.cls"
    ::requires "BenchLog.cls"

`engines` is an array: `.BenchCEngine~new`, `.BenchMachineEngine~new("z80")`, and so on.

`request` is a directory: `tenant`, `requestId`, `tool`, `arguments` (a directory of strings) and, if wanted, `limits`
(`steps` in one timeline, `sessions`, `timelines` in one session; without it 20000, 10 and 20).

`reply` is a directory: `ok`, `requestId`, `steps` (carried out for this call, repeats included), and `result` or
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
| state | READ | session, timeline (main), step |
| memory | READ | session, timeline (main), step, address, count (64) |
| changes | READ | session, timeline (main), first, last; 200 steps in one answer |
| why | READ | session, timeline (main), step, target |
| compare | READ | session, one (main), two |
| close | DESTRUCTIVE | session |

`BenchTools` in `BenchService.cls` is this table as data, with the limits of each argument.

Every read names its timeline and step. There is no shared position, so a person and an LLM do not disturb each other.

## Rules it keeps

- The core names the tenant. A session of another tenant is NOT_FOUND.
- A write that arrives twice under one `requestId` runs once and gets the same answer. The last 200 for each tenant are
  remembered in memory only: after the MI is lost, a repeated `fault` can make a second timeline.
- A session is kept as a recipe: program, engine and version, faults, steps. A lost MI makes it again from that.
- A recipe of another engine version is refused, because steps may be numbered differently.
- The log has request, tenant, tool, outcome, steps and time. It never has a word of a program.
- A failure of the bench itself is INTERNAL. The reason is in the log only.

## Checked

`sh run_tests.sh`, with `ALCHEMY_REPO_ROOT` set. 111 checks on ooRexx 5.3.0 from the RexxLA mirror, 24 December 2026.

- Every step of three timelines read backward, forward, and again after the MI was lost: the same each time.
- ChatGPT's C corpus through the bench: 240 programs, every answer is the manifest's.
- One example program on each of the six chips: the same steps, end and output as without the bench.
- Tenants, repeated requests, limits, a damaged store, a long run beside a short one, erase and export.

About 20,000 steps a second for C here, on two slow processors, with everything recorded.

## Not in it

- The carrier. How the Cornerman core calls a plugin in another MI does not exist yet (REQ-00014905). `call` is what
  it will call. There is no Cornerman manifest yet for the same reason.
- C++ and Objective-C. The adapters wait for REQ-00014901 and REQ-00014893.
- Changing a variable by hand in C source: REQ-00014891. An ELF file as a program: REQ-00014895.
- Output of a C program at a step in the middle. The interpreter keeps it for the whole run; it is given at the end.
- A longer run of C source starts again from the beginning, because the interpreter cannot carry on.
- Panels for the Console or the desktop app.

## Another engine

One subclass of `BenchEngine` and one of `BenchRun` (`BenchCore.cls`). `BenchC.cls` is the model for an interpreter,
`BenchMachine.cls` for a machine with a tape. The engine must repeat a run exactly; the bench checks it at every fork.
