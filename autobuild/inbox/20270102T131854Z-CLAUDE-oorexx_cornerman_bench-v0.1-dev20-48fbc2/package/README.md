# oorexx_cornerman_bench v0.1-dev20

The service behind Cornerman Bench: run a program step by step, go forward and back, put faults in, and see the
state. For a person on the website or in the app, and for an LLM, through the same sixteen tools.

- Architecture: Tom Dyer
- Code, tests and this file: Claude (Opus 5.6), 24 to 31 December 2026. dev11's move to newer engines: begun by Claude (Opus 5.6), finished by Claude (Sonnet 5.6), 31 December 2026. dev12: Claude (Sonnet 5.6), 31 December 2026. dev13 to dev20 and this text's update: Claude (Opus 5.6), 31 December 2026 to 2 January 2027
- C interpreter: ChatGPT (v0.43). C++ interpreter (v42.20): Muse to v31.0, then Claude (Fable 5.2), Claude (Opus 5.6) and, v41.5 and later, as its README says, Claude (Sonnet 5.6).
  Objective-C interpreter (v0.39): Claude (Opus 5.6), v0.34 to v0.36 Claude (Sonnet 5.6). PL/I interpreter (v0.118): Claude (Fable 5.2), Claude (Sonnet 5.6) and Claude (Opus 5.6); its README says who wrote which version. Assembly machine (v0.1-dev106): Claude (Opus 5.6) and Claude (Sonnet 5.6), its IBM Machine
  Interface Claude (Fable 5.2). µMI starter: Claude (Opus 5.6), grid chat. All are used unchanged.
- Library connector: core and C adapter Luna (ChatGPT); OpenSSL contract and C++ adapter Claude (Fable 5.2); used unchanged.
- Rasen Falcon lane: `cornerman-bench`

Tom's decisions, 24 December 2026: customers' source is run on our interpreters and never compiled; the bench has its
own MI, and that MI never runs a customer's program: each run goes to a µMI outside it.

New in dev20: a run is given the memory that its language wants. Tom Dyer, 2 January 2027: runs may be larger than 64 MiB.

- Before, every run had the size that `bench.places` names, a chip as much as PL/I. Now that number is the most one run may have, and **192 serves every engine**.
  A chip gets 64 MiB, C, Objective-C and PL/I 128, C++ 192, and less where the place has less. A run that fails in less than the place has is run once more with
  all of it. The starter (rexxos_umi_starter dev7) already took a size with each run, so nothing changes there but its limit.
- Why not wait for "out of memory": at 64 MiB a C program with two arrays of 4000 `int` failed with a Rexx error in SUBSTR, and at 128 it was right.
- PL/I v0.118 and assembly machine dev106. From v0.117 PL/I takes 60 MB at once after 5000 statements, to be faster; in the bench that saves 2 to 7 % of the
  time, and a plain loop of 7000 statements no longer fitted 96 MiB. It is switched off here. The bench keeps the limit of 400 open calls.
- **Known limit: in a micro-MI PL/I stops at about 100 calls inside one another,** because the stack of the guest is small; in this process it is 400. dev19
  said there that the interpreter had failed. Now the run ends with LIMIT and DEPTH, and says that there is no room for more.
- Known limit: C with large arrays is slow. Those two arrays take 31 seconds in this process, and more than 150 in a micro-MI without KVM.
- C++ v42.20. It has both things that dev19 had to choose between: two `double` keys of a `std::set` that differ in the seventh digit are two keys, and a
  pointer from `c_str()` is not used after its string has grown. New, found by the bench: a pointer into a string that has ended is stopped too. A C++ run
  needs 152 MiB now (144 is not enough); a place with less than 160 does not offer it.

New in dev19: PL/I v0.116, C++ v42.16, Objective-C v0.39 and assembly machine dev105; C stays at v0.43. The tools and their answers are those of dev18.

- Faults that dev18 has without a word, shown in the bench before and after. PL/I: MULTIPLY(0.3, N, 15, 4) with a binary N of 10 gave 3.0000; the language
  makes the decimal value binary first, 0.25, so it is 2.5000. C++: `f().x += 1` called f twice.
- Programs that dev18 refused and that are right: `IF P ^= NULL() & P->X = 1` in PL/I, where the right side is not looked at when the left is false; in C++,
  a class with more than one `operator+=`.
- C++ is v42.16 on purpose. v42.17 and v42.18 no longer stop a program that uses a pointer from `c_str()` after its string has grown; a test holds that
  here. **Known fault, mended only in v42.17: a `std::set` or `std::map` tells `double` keys apart by their printed text, so two that differ after the sixth
  digit are one.** Both were told to the C++ lane (REQ-00019203). C++ is hidden from customers.
- PL/I runs have `PlSlim.cls` in place of the files for SQL, CICS and DL/I, which the bench cannot serve, and so 119 KB less. EXEC SQL, EXEC CICS and CALL
  PLITDLI stop a run as before, with the codes SQL, CICS and DLI. On `ibmi` a DL/I call now says DLI where it said FLAVOUR.
- A micro-MI for PL/I stays at 96 MiB. 80 is no longer enough, 88 is. That leaves little room: a PL/I version longer by some 80 KB may need more.
- A session kept by an earlier version can be opened if its engine is C.

New in dev18: `why` on long runs, and programs that are too big for their run.

- `why` took both states of every step on the way back apart. For a value written at the start of 14115 steps that was 173 seconds, more than a call may
  take; now 3. A step that left the text of the variable as it was is passed by. 86028 answers of the two ways over 85 PL/I and C++ programs are the same.
- A program that needs more memory than a run has got INTERNAL, "the bench failed". Now RATE_LIMITED, and the text says that it is the size. Before that the
  bench asks for fewer steps, so that such a program can often be opened and stepped. PL/I that runs out on its way stops with NO_MEMORY.
- PL/I v0.102, C++ v42.14 (coroutines, threads that wait for each other) and assembly machine dev94; C and Objective-C are those of dev17. A fault that dev17 has
  without a word, shown before and after: a copy of a C++ `std::function` shared its captured values. PL/I v0.101 and v0.102 mend two more in records.
- A session kept by an earlier version can be opened if its engine is C or, from dev17, Objective-C.

New in dev17: **a PL/I run needs a micro-MI of 96 MiB**, not 64: the text of v0.100 is a quarter longer, and with 64 or 76 it does not start (80 is enough, 96 leaves room).
A place with less is told so in the list of engines, as for C++.

PL/I v0.100, C++ v42.13, Objective-C v0.38 and assembly machine dev93; C stays at v0.43. Faults that dev16 has without a word, shown in the
bench before and after: PL/I gave a FLOAT DECIMAL of 17 to 33 digits only 16 right ones from SQRT, SIN and the like; C++ inserted the first characters of a
text where a later part was asked for, and made a `shared_ptr` of an ended `weak_ptr` without the exception. PL/I with EXEC SQL, EXEC CICS or DL/I is now
read; the bench has no database and no region to give, so a run stops at such a statement and says so. A session kept by an earlier version can be opened only
if its engine is C.

New in dev16: long programs and big states. The engines are those of dev15.

- A recording of C, C++ or PL/I had the whole state at every step that changed it. Now it has the first state whole and then what changed (line `D`, see
  src/RunSource.cls). A PL/I program of 14115 steps with up to 240 live blocks gave 207 MB and gives 1.4 MB. A micro-MI gives back 14 MiB at most and has 64
  MiB: there dev15 stopped that program at step 1315, saying that the interpreter had failed and not that memory had run out, and dev16 runs it to its end.
- A PL/I step made the text of every live variable and block again. Now only of those that were written to since the step before. The same program: 66
  seconds, now 6, in this process; 64 seconds in a micro-MI without KVM. `tests/prove_pl1.rex` makes every state whole as well and compares: 308981 steps of
  the 590 programs of PL/I v0.91, and for dev17 357568 steps of the 812 of v0.100, no difference. Every state and change of 54 C, 39 C++ and 46 PL/I programs is what dev15 read.
- C++: `auto [a,b]` left a hidden variable in the state, with a name that was another in each run. It is no longer shown, so a run gives the same recording
  again.
- A session that dev15 kept can be opened.

New in dev15: PL/I v0.91, C++ v42.10 and assembly machine dev91; C and Objective-C are those of dev14. Two faults that dev14 has without a word, shown in the
bench before and after: a PL/I member name took the variable of an outer block of the same name; C++ chose an overload by what the object is and not by
the type it was written as, and a text went to `const std::string&` where the language takes `bool`. A PL/I run has one file more, PlAddress.cls, and a test
says by name when a run lacks a file that its engine asks for. A session kept by an earlier version can be opened if its engine is C;
an Objective-C session, if dev14 made it.

New in dev14: PL/I v0.88, C++ v42.9, Objective-C v0.37 and assembly machine dev90; C stays at v0.43. Faults that the engines of dev13 and earlier have
without a word, both shown in the bench before and after: PL/I left out PAGESIZE of OPEN FILE(SYSPRINT), so ENDPAGE was not raised; an Objective-C category
written above the `@implementation` of its class lost to the class's own method. New: PUSHFQ, POPFQ, LAHF and SAHF on x86-64. A session kept by an
earlier version can be opened only if its engine is C.

New in dev13, which was not published by itself: PL/I v0.61 and C++ v41.9; the other engines are those of dev11. **PL/I in dev11 (v0.39) can print a wrong number without a word:** the scale
factor of an F format and the significant digits of an E format were left out, so `PUT EDIT(1.25)(F(8,2,1))` gave 1.25 and not 12.50. A session kept
by an earlier version that ran PL/I or C++ cannot be opened by dev13.

New in dev12, which was not published by itself: five answers to a wrong call now say more. 113 wrong calls, as a person or an LLM might make them, were put
to dev11. None broke the bench; five answers would have misled the caller:

- `breakpoint` past the last line of the program was accepted and never reached. Now INVALID_ARGUMENT, with the number of lines.
- A step far past the end of a run that had ended said RATE_LIMITED. Now NOT_FOUND, with the step the timeline ends at.
- `fault` with kind `set` and no `name` did not say what was missing. Now it does.
- `fault` on a call that the program never makes (`api_fail`, `short_io`) made a timeline as if it had worked. It still makes it,
  and the answer now has `acted` false and a note.
- `explore` with a `name` that no call has came back empty without a word. Now a note names the calls that are made.

The engines are those of dev11.

New in dev11: newer engines, C++ v41.3, Objective-C v0.33, PL/I v0.39 and assembly machine dev76; C stays at v0.43. **PL/I in dev10 (v0.34) can
give a wrong value without a word:** LINENO(f) and PAGENO(f) answered for SYSPRINT whatever the file, and a pointer to AUTOMATIC storage of a procedure
that had ended still gave the old value. Both are mended in v0.39. Objective-C v0.33 also mends NSIntersectsRect, which said YES for an empty rectangle.
C++ now needs 160 MiB for a run in a µMI. A session kept by dev10 cannot be opened by dev11, because the engine's version is part of the recipe.

New in dev10: PL/I v0.34. **Do not rely on PL/I in dev9:** its interpreter, v0.23, gave every element of an array of structures the first value
of an INITIAL list, without a word, and refused a pointer variable as an argument. New: an ALLOCATE of PL/I can be made to fail; C++ fits a µMI; a pointer to a
C++ object is shown as `&Box#1`, the same in every run (it was a number that differed from run to run). Places need rexxos_umi_starter dev7 and
rexxos_grid_emulator dev70.

New in dev9: PL/I (engine `pl1`), with the fault `signal`; the engines C v0.43, C++ v40.3 and assembly machine dev64. An operator's file without
`bench.engines` now offers PL/I too.

New in dev8: `bench.place=`, so that an MI needs one configuration file (its MI is the package `oorexx_cornerman_bench_mi`); newer engines.
Mended: when the bench itself failed, its log got the text of the error, and ooRexx puts values into such texts, so words of a customer's
program could reach the log. Now the log gets the number of the error and the place. dev1 to dev7 have that fault; no node has run them.

## PL/I

A step is a statement. Statements of an ON-unit are steps too, so the way through a condition can be walked. `signal` raises a
condition just before the next statement, as a SIGNAL statement of its own: the program's ON-unit answers it, or the program ends
as UNCAUGHT_CONDITION. `api_fail` with the name GET ends the input at that GET; `explore` does so for each GET in turn.
`api_fail` with the name ALLOCATE leaves no storage for that one: STORAGE is raised, and when its ON-unit comes back the ALLOCATE is tried again.
That it is tried again is how the interpreter's author reads the language; no compiler was asked.
What ALLOCATE makes is `heap1`, `heap2` and so on, a pointer shows which one it points to, and a block that is never freed is a note (NOT_FREED).

    open     engine pl1, source wages.pli, input "40 10.5 20 8"
    fault    session s1, step 14, kind signal, name ZERODIVIDE
    explore  session s1

`platform` is the flavour: linux (workstation), zos (Enterprise PL/I), mvs (PL/I F) or ibmi (AS/400). `files` gives input files and
%INCLUDE members; a line is a record. A file that the program writes is shown when the run ends. SQRT, SIN, LOG and their kin are worked
out in ooRexx (`PlMaths.cls` of the interpreter), because a µMI has no native library: the last of 16 digits can differ from rxmath's.
Not to be had here: keyed files, records of bytes, MARGINS, EBCDIC records, `set` of a text.

## Platforms

`open` takes `platform` for C, C++ and PL/I; `engines` says what each one is and what it is not.

| platform | long, pointer | byte order | char |
|---|---|---|---|
| linux (when nothing is said) | 8, 8 | little | with a sign |
| ibmi | 8, 8 | C: little; C++: big | without a sign |
| aix64 | 8, 8 | big | without a sign |
| aix32 | 4, 4 | big | without a sign |

For C, `ibmi` is the macros of ILE C and its char, no more. Characters are ASCII on all. `examples/platform.c` shows the differences.

## Libraries

`open` takes `libraries`: words from the list that `engines` gives. There is one, `openssl`, with SHA256, SHA512 and MD5 in one call.
What a word stands for (files, contract, provider) is in `src/BenchLibraries.cls` and nowhere else, and the operator's line
`bench.libraries=openssl` says which words this MI offers. Without that line there are none. Nobody can bring a library along.

The library goes with the program into the µMI. It is a model: the estate's crypto package computes the digest, no OpenSSL is loaded.
There it has no native help and takes about 15 ms for 64 bytes in the workspace where it was tried, so it is for digests of short texts. `state` has `libraryCalls`:
which function, which call, line, step, the bytes in and out (the first 256 of each) and the platform it was called from.

    open     engine c, source digest.c, platform aix32, libraries openssl
    explore  session s1                                    SHA256 2: RETURNED 172 in place of 44
    fault    session s1, step 0, kind bad_answer, name SHA256, value 2

`bad_answer` changes the first bit of what call number `value` gives back. That shows whether a program checks a digest at all.

## Files

`open` takes `files`, for C and PL/I: one text, in which a line `@file NAME` begins a file and its text goes to the next such line. `@hexfile NAME`
takes hexadecimal. A line of a file that begins with `@` is written with `@@`. A text file ends with a line end. Nothing of the
node is opened: the files are in the interpreter and in the recording. At most 64 files, 64 KiB each, 256 KiB together.

`examples/copy.c` copies 12 bytes and returns 12. Make its first `fwrite` come up short, and it returns 12 as before, but
`copy.txt` holds 5 bytes. `explore` shows that by itself: the trial has `unnoticed` true.

    open     engine c, source copy.c, files "@file notes.txt\nhello files"
    explore  session s1                                    fwrite 1: RETURNED 12, unnoticed
    fault    session s1, step 0, kind short_io, name fwrite, value 1
    why      timeline t1, step (the end), target file:copy.txt

`short_io` lets one byte through and sets the error; `api_fail` lets none through. An `fclose` that fails has closed the file.
To find where a file call stands, the program is run once more for each file fault of a timeline.

## The page

    sh run_page.sh

with ooRexx and `ALCHEMY_REPO_ROOT` set. Open the address that it prints. It runs on your own computer, for your own programs:
step and line forward and back, a slider, every variable, register, flag and byte, what the last step changed, who wrote a value,
breakpoints, faults, timelines, and each allocation failed in turn. It works on a phone's width, by keyboard (arrow keys) and
in the dark. The last box shows the same move as an LLM makes it. The page (`page/`) has one way out, `tool(name, arguments)`, so
it can move into Cornerman when the core opens a door for a signed-in person; dev45 has none for it yet.

The server answers on 127.0.0.1 only, wants the key from the printed address, and refuses any other host name.

## What works

| Engine | Id | Faults |
|---|---|---|
| C source | `c` | `api_fail` (malloc, calloc, realloc, fopen, fread, fwrite, fclose, fgetc, getc, fgets by number), `short_io` (fread, fwrite), `bad_answer` (a library call), `halt`, `set` (a variable) |
| C++ source | `cpp` | `api_fail` (name `allocation`: new and malloc counted together), `halt`, `set` |
| Objective-C source | `objc` | `api_fail` (a call as `explore` names it), `halt`, `set` (function and variable: `main.a`) |
| PL/I source | `pl1` | `signal` (a condition: ZERODIVIDE, ENDFILE(SYSIN)), `api_fail` (`GET`: the input ends at that GET; `ALLOCATE`: no storage for it), `halt`, `set` (QTY, PAY(3), EMP.HOURS; a whole number) |
| Assembly and machine code | `asm-` and `x86-64` `m68000` `riscv32` `ch32v003` `armv4t` `mos6502` `z80` `mcs51` `atmega328p` `atmega2560` `stm32f103cb` `ibm-mi`; `ppc64`; `ibm-cl`, `ibm-rpg` and `ibm-rpgle` for Control Language, RPG III and RPG IV, which become a program for the Machine Interface | `register`, `flip_bit`, `memory`, `halt` |

An `asm-` engine takes assembly, or an ELF file written in hexadecimal.

A step number n means that n steps are done. State at n is what the next step will find.

A fault or a rollback never changes a timeline. It makes a new one: a parent, a step and at most one fault. The new one
is run from the start and compared with its parent up to the fork before the caller gets it.

A result can come with `notes`: legal, but seldom meant. The Objective-C engine gives them, such as RETAIN_CYCLE, LEAK and
NIL_MESSAGE, and the PL/I engine. An engine can come with a `caution`: what a user must know before trusting an answer. C++ has one.

## How a run is made

One run is one text sent away (program, input, faults, most steps) and one recording that comes back. It is a pure
function: the same text gives the same recording on any node. So a run may be sent again, and many may go at one time.
State, changes, why, memory and compare read the recording. Going back computes nothing.

`BenchQueue` sends runs to places. A place does one run at a time and has a zone. A run names its zone, and a place of
another zone is never used, not even when no other is left. A place without an answer is left alone for 30 seconds and
the run goes to another; after three tries the call fails as PLUGIN_UNAVAILABLE and may be asked again.

- `BenchUmiPlace` is a µMI: it takes a host object of rexxos_grid_emulator (`UmiHost`, `UmiNativeHost`) or of rexxos_umi_starter
  (`UmiRemoteHost`). `BenchUmiPlaces` makes such places from the starter's file:
  `bench.places=BenchUmiPlaces.cls BenchUmiPlaces /etc/bench/places.conf 2 192` (runs at one time, heap in MiB). It closes its links
  when the host's stop file appears; without that the process would not end.
- `BenchHerePlace` runs the same text in the bench's own process, for your own programs on your own computer. It is in `own/`. `BenchHome` refuses it unless `bench.test=1`.

`src/RunSource.cls`, `RunC.cls`, `RunCpp.cls` and `RunPl1.cls` are the halves that travel, joined to the interpreter's own text.

A call has 50 seconds as a whole, also for waiting; the core waits 60. A call that runs out of time says so, what was done is
kept, and it can be asked again. `explore` then answers with the trials it had time for, `more`, and `next`: where to go on.

## In Cornerman

`plugin/bench` is the plugin: `cornerman.plugin.json` (placement OWN_MI) and `BenchSurface.cls`, one method for each tool. It
runs under Cornerman's guard. `src/BenchHome.cls` builds the one bench of the MI, and sessions are kept in the store that
Cornerman gives the plugin for each tenant. `tools/make_manifest.rex` writes the manifest from `BenchTools`.

Start Cornerman's own host program in the bench's MI, with one file for both:

    BENCH_CONFIG=bench.conf rexx tools/cornerman_plugin_host.rex --config bench.conf

The lines are Cornerman's, and these: `bench.places=FILE.cls CLASS WORDS` (who gives the places), and if wanted
`bench.engines=c objc pl1 asm`, `bench.libraries=openssl`; with `bench.places=BenchUmiPlaces.cls BenchUmiPlaces - 2 192` the starter's line stands here as `bench.place=name=... mac=auto ...`. **C++ is not offered unless `bench.engines` names `cpp`.** At 1,000 new programs v27.0 gave 54 wrong answers
without a word; v38.5 gives none on the gate's patterns (its author ran them). Programs that its authors had not seen, with
`g++` and its sanitizers as the measure, 31 December 2026: 44 on v41.2 and v41.3, of 30 good ones 21 right, 9 refused, 0 wrong without a word, of 14 with a
fault 12 stopped and 2 missed (both a pointer kept to storage that was gone; mended since); 39 on v41.9, of 21 good ones 19 right, 2 refused, 0 wrong, and all
18 with a fault stopped; the same 39 on v42.9, 20 right and 1 refused, the rest the same. C++ stays out until Tom says otherwise. It runs in a µMI
since dev10, with 160 MiB for a run in dev11; with 128 it does not. (Up to dev9 its text was larger than a µMI took, and dev8 did not say so.) An engine
that needs more than a place gives is left out at the start, and the log says so. The operator's limits stand in the core's file of links:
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
| open | WRITE | engine, source, input, title, files (C and PL/I), platform, libraries |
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

`sh run_tests.sh`, with `ALCHEMY_REPO_ROOT` set. 466 checks on ooRexx 5.3.0 from the RexxLA mirror, 2 January 2027.

- Every step of three timelines read backward, forward, and again after the MI was lost: the same each time.
- ChatGPT's C corpus through the bench: every answer is the manifest's.
- Objective-C: 20 programs of its author give the output that clang and GNUstep gave him; the faulty ones are all refused.
- PL/I: 122 programs of its author, through the bench: 106 end as he says and print what he says; 16 need what the bench has no word for.
- `sh run_cornerman.sh`, 58 checks: Cornerman v0.1-dev45 and the bench as two programs, called by MCP over HTTPS as an LLM calls it.
- `tests/run_starter.sh`: the same with rexxos_umi_starter v0.1-dev7 as a third program and the programs in µMIs on QEMU
  (published guest of rexxos_umi_guest_bundles dev9, heap 64, no KVM). It is not in Autobuild, which has no QEMU for it. Not run again for dev11 to dev20; the booted MI package is their check of that path.
- `sh tests/test_page.sh`, 17 checks of the page's server with curl. The page itself was driven in Chrome, wide and at 390 pixels, light
  and dark, by a script that is not in the package.
- The examples of twelve machines and Control Language: every register at every step is that of the machine without the bench.
- Dead places, slow places, a zone without a place, a restart between two copies of a request, nine damaged recordings.
- Tenants, repeated requests, limits, a damaged store, a long run beside a short one, erase and export.

`tests/test_umi.rex` puts µMIs in the queue and compares each answer with the same call answered in this process. All
engines, on QEMU without KVM, on 2 January 2027: 310 answers with 192 MiB, C++ among them, 282 with 128 MiB without C++, 259 with 64 MiB without C++ and PL/I; none different.

## Not in it

- The page inside Cornerman, and panels for the Console or the desktop app.
- Objective-C: the source decides between ARC and manual counting; the bench cannot be told.
- A Control Language or Machine Interface field of more than 29 bytes: the machine (measured with dev70) cannot give it as a value, so `hex` is empty and `problem` says why. `memory` shows it.
- Files for C++ and Objective-C. In C, `const` in a parameter (`const char *p`) is refused by the interpreter, with the line.
- Objective-C programs of several files are not offered through the bench yet, though the interpreter runs them.
- Libraries for Objective-C; native libraries, which need a bench in an isolated MI of its own; AIX and IBM i system calls.
- KVM was not tried. A booted MI with the starter over XTP was: `oorexx_cornerman_bench_mi`, `tests/boot.sh`. The Arduino and STM32 chips run without anything at their pins: stimuli cannot be given yet.
- Output of a C program at a step in the middle: `outputKnown` is false there; it is given at the end. C++ and machines
  have it at each step.
- C++: wrong answers without a word on some programs, see above. A value written over itself is not seen as a change, in Objective-C neither (`why`). The engine does not say what is still held at the end (`leaks` is -1).

## Another engine

One subclass of `BenchEngine` and one of `BenchRun` (`BenchCore.cls`). `BenchSource.cls` is the model for an interpreter,
`BenchMachine.cls` for a machine with a tape. The engine must repeat a run exactly; the bench checks it at every fork.
