# oorexx_objc_interpreter v0.5

Objective-C, interpreted entirely in ooRexx: the third Rexxmas interpreter, beside ChatGPT's C and Muse's C++.

- Architecture: Tom Dyer
- Code and this README: Claude (Opus 5.6), 24 December 2026
- Found in v0.1 by ChatGPT (REQ-00014795: struct sizes, bytes of a variable)
- Lane: rexxmas-objc

Nothing is compiled. An interpreted program can reach no file, clock or network.

## Use

    rexx bin/objc.rex FILE.m
    rexx bin/objc.rex FILE.m mrc

Put this folder on REXX_PATH. The program's own output goes to standard output; NSLog and the interpreter's remarks go to standard error. Exit 0 returned, 1 refused, 3 uncaught exception, 2 usage.

Step through a program, forward and back:

    rexx bin/debug.rex FILE.m

`s` steps, `b` steps back, `l 12` runs to line 12, `v` shows the variables, `w NAME` says who wrote it, `o` lists the objects alive and `h N` where object N was kept and let go. Going back is running again and stopping earlier; a run is the same every time.

From ooRexx, with `::requires "OcEngine.cls"`:

    r = .OcEngine~new~run(source)
    say r["outcome"] r["what"]

`outcome` is RETURN (`value`), REFUSE (`code`, `line`, `what`) or EXCEPTION (`name`, `reason`, `line`). `output`, `log` (NSLog), `notes` (arrays of code, line, words), `mode` and `steps` come with all three.

ARC is assumed unless the source sends retain, release or autorelease; then the counts are the author's.

To test a program, before `run`:

| Call | Effect |
|---|---|
| `e~dummy("fetch", 1, 2)`, `e~dummy("-[Net get:]", "text")` | canned answers for a function or a method, in turn |
| `e~dummyThrows("fetch", "NetDown", "no line")` | it throws instead |
| `e~failAlloc = 2` | the second alloc answers nil |
| `e~throwAt = 7` | an exception at step 7 |
| `e~stopAt = 12` | outcome STOPPED before step 12, with `state` and `objects` |
| `e~change(12, "main", "x", "5")` | before step 12, `x` of the running `main` becomes 5 |
| `e~keepLedger = .true` | `ledger`: every write |
| `e~keepTrace = .true` | `trace` and `events`: everything, from one run |
| `e~failCall(name, k, "nil")` | the k-th call of that name answers this, and is not carried out |
| `e~raiseCall(name, k, exception, reason)` | the k-th call of that name throws |
| `e~keepCalls = .true` | events of kind CALL: what may fail |
| `e~keepJournal = .true` | `recording`: everything, for any number of steps, as changes |
| `e~hook = object` | told `before(kind, line, what)` of every statement, message and write; .false stops the run there |

### What the records look like

All are arrays, in this order.

| Record | Items |
|---|---|
| `r["state"]`, one for each function that is running, the innermost first | name, variables, the line it stands at |
| a variable | name, value as text, .true if it has a value yet, its type in words |
| `r["objects"]`, one for each object alive | id, class, line it was made on, retain count, ivars (as variables), what it keeps (id and by what), a short text |
| `r["ledger"]`, one for each write | id, step, line, where, old, new, `PROGRAM` or `OUTSIDE` (changed by hand) |
| `r["trace"]`, one for each step | step, line, state before it, how many events came before it |
| `r["events"]` | id, step, line, kind, where, old, new, `PROGRAM` or `OUTSIDE` |

A variable without a value has the text `never given a value`; a write to it has the old value `nothing`. Kinds of events: READ, WRITE, ALLOC, RETAIN, RELEASE, FREE, FOREVER (a string literal, never freed). The variables a block took with it are listed as the block's own.

A value given by hand is written as in the source: `5`, `2.5`, `YES`, `nil`, `@"text"`, `"text"`. If the function is not running at that step or has no such variable, the run is refused with CHANGE_NOT_LIVE; if the value does not fit, with CHANGE_DOES_NOT_FIT. A change at step n is made before a stop at step n.

### Going back without running again

`r["recording"]`, an `.OcRecording` from `OcRecord.cls`, holds one run as changes. `rec~at(n)` answers what a run stopped before step n answers; nothing is run for it. The way to go back is that of the KL10 emulator's journal: undo the changes up to that point. `rec~freeze` answers the whole recording as text with a schema and a SHA-256, and `.OcRecording~load(text)` makes the same recording of it, without running anything. Text that is cut, changed or of another schema is refused.

| Call | Answers |
|---|---|
| `rec~steps`, `rec~lineAt(n)` | the last step recorded; the line of step n |
| `rec~at(n)` | outcome, line, state, objects, ledger, output, log and notes before step n |
| `rec~events`, `rec~event(i)`, `rec~eventsBefore(n)` | the reads, writes, retains, ..; one of them; how many came before step n |
| `rec~final` | how the run ended |
| `rec~freeze([directory])` | the text to keep, with remarks of your own; needs `sha256sum` |
| `rec~confirm(.OcEngine~new)` | .true if the source, run again, gives the same text to the byte |

The SHA-256 shows that a file is whole. It does not show who made it. A recording holds the source, so treat it as you treat the source. It holds the faults and dummies too, so it can still be confirmed. A hook, or a dummy that answers an object made in Rexx, cannot be written down; `confirm` is refused then.

The schema is OBJC_RECORDING/2. Recordings of v0.4 (/1) are refused: make them again from their source.

What it costs: 21,014 steps took 9.7 seconds to record and 4.8 MB as text; memory grows by about 4 MB for each 1,000 steps (90,037 steps: 46 seconds, 320 MB). One step back then takes less than a millisecond, and the longest jump 0.2 seconds; v0.3 ran the program again, 6.3 seconds. A value changed by hand makes another run of it, so that is recorded anew, from the start.

`.OcSession` in `OcDebug.cls` puts this together: `goTo(n)`, `step`, `back`, `toLine(n)`, `change(function, variable, text)`, `unchange`, `record`, `recording`, `history(id)`. It records 2,000 steps at first (`horizon`) and doubles that when you go further, so a loop without an end can be looked at too. Tell it `forget` after you change what `setUp` prepares.

About 8,000 to 12,000 steps a second here, about 2,000 with keepJournal. The trace stops at 20,000 steps (`traceLimit`); the run does not.

### Changed in v0.4

- A character written in octal, such as `"\001"` or `"\12"`, was read as `\0` and digits, in v0.1 to v0.3, without a word. It is read rightly now, and `\v`, `\f` and `\?` are known.
- `.OcSession~record` answers `recording` in place of `trace`. The engine's `keepTrace` is as it was.
- `.OcSession~result` could lose its value, because Rexx itself writes to a variable of that name.

### In a µMI: one text in, one text out

`umi/objc_run.rex` is the whole interpreter as one source text of 323 KB, made by `rexx tools/one_text.rex`. It uses no file, command, clock or hash. As a program it takes a request as its argument and answers the recording; as a package it has the routine `ocRun(request [, job, step])`.

    q = .OcRequest~new(source)
    q~calls = .true
    q~fault("ANSWER", "-[NSDictionary objectForKey:]", 2, "nil")
    recording = .OcRecording~read(ocRun(q~string))

The answer is the text of `rec~text`: a frozen recording without the last line, for the parent to hash. `OcRun.cls` describes the request. A text that is not a request is answered with `OBJC_NOT_RUN/1` and a WHY.

The recording is written while the program runs and nothing else is kept. In 64 MiB of heap 61,784 steps went through, 7.9 MB of text; the limit there is the transport's 8 MiB for an answer. `BYTES` (6,000,000 if not said) ends a run before a step with the code RECORDING_FULL, and what is there can be used. Speed in the native µMI: about 900 steps a second; on Linux about 4,300.

### Each call that may fail, in its turn

With `CALLS 1`, or `keepCalls`, each call that may fail makes an event of kind CALL: its name, its number among the calls of that name, and what it answers when it fails. Run again with `ANSWER name number answer` as a fault (`ALLOC number` where the name is `alloc`), once for each. Listed are alloc, the lookups of Foundation that may answer nil, `tryLock`, the two dispatch waits, and the author's own methods whose last part is `error:`; those get an NSError of the domain InjectedFault as well. Any other call can be made to fail by name, but is not listed.

## What it tells you that a compiler does not

Refused, because the real program would crash or do anything at all: OVER_RELEASE, USE_AFTER_FREE, NIL_BLOCK, NULL_POINTER, DANGLING, OUT_OF_BOUNDS, UNINITIALIZED, UB_OVERFLOW, UB_SHIFT, UB_DIVISION, UB_CONVERSION, FORMAT (`%@` given an int), NO_NIL (a list without its nil), DEADLOCK (dispatch_sync to the queue one is on, an NSLock locked twice, a wait nobody can end), GROUP_LEFT_TWICE, NULL_CALL, CONST (a string literal written to).

Noted, because it is legal, silent and seldom meant:

| Note | Meaning |
|---|---|
| RETAIN_CYCLE | objects that keep each other, with the path: `V (line 9) -_done-> NSBlock (line 10) -captured v-> V` |
| LEAK, LEFT_BY_THROW | never freed; the second because ARC does not clean up behind an exception |
| NIL_MESSAGE | a message to nil, which did nothing |
| WEAK_AT_ONCE | a new object given only to a weak variable |
| STRING_IDENTITY, NUMBER_IDENTITY | `==` on two objects |
| UNSIGNED_WRAP, SIGN_MIXED | `a.count - 1` on an empty array; `-1 < a.count` |
| FORMAT_WIDTH, BOOL_NARROWED | 64 bits printed with `%d`; BOOL made from 256 |
| NEAR_SELECTOR | `uppercasestring`, where `uppercaseString` exists |
| DATA_RACE | two blocks use one variable, a property with `+=`, or a mutable collection, and nothing puts the two in order; both lines are named |
| NEVER_RUN | a block handed to a queue had not run when main returned |
| OBSERVED_TO_THE_END, OBSERVER_LEFT, OBSERVER_GONE | key-value observers and notification observers nobody removed |
| SWIZZLED_FOUNDATION | a method of Foundation was exchanged, for the whole program |
| SLEEP_IS_NOT_WAITING | sleep used where a wait is meant |
| MINUS_ZERO | C would print -0 here; this interpreter prints 0 |

and others: the full list is in `OcEngine.cls` and `OcFoundation.cls`, at `self~note`.

## What there is

Classes, categories, protocols, properties and their attributes, blocks, `__block`, `__weak`, ARC and manual counting, autorelease pools, exceptions with `@finally`, fast enumeration, literals and subscripts, `+load`, `+initialize`, forwardingTargetForSelector:, key-value coding for one key, structs, arrays, pointers, enums, macros, `#if` with its operators, class properties, pointers to functions, C strings and character arrays with their bounds, printf and NSLog.

The runtime: method_exchangeImplementations, class_addMethod, IMPs, imp_implementationWithBlock, objc_msgSend, associated objects. Key-value observing, NSNotificationCenter.

GCD: serial and concurrent queues, async, sync, barriers, groups, semaphores, after, apply; NSOperationQueue with blocks, NSLock, NSRecursiveLock, @synchronized. It is one thread: a block waits until somebody waits for it, so the order is one of those the real program can have, the same every time. Races are found from who has seen whose work, whatever the order was.

Foundation: the usual methods of NSObject, NSString, NSNumber, NSArray, NSDictionary, NSSet (and the mutable ones), NSException, NSError, NSNull, NSEnumerator, NSCharacterSet, NSAutoreleasePool, NSData, NSValue, NSDate, NSSortDescriptor and NSPredicate with a block. The exact selectors are the constants at the top of `OcFoundation.cls` and `OcMore.cls`. A selector of Foundation that is missing here is refused as NOT_HERE, not blamed on the program.

## What there is not

- No NSFileManager, NSUserDefaults, NSCalendar, NSInvocation, archiving or predicates from text; no NSThread of one's own; no UIKit or AppKit.
- The bytes of a variable cannot be looked at through another type: refused.
- No observing of key paths with a dot; the clock is made up.
- A block that waits inside another is run on top of it. In rare programs a DEADLOCK is named there that threads would get out of; the words say so.
- No unions, goto, malloc, varargs functions of one's own, `@encode`, root classes or subclasses of collections; `#`/`##` in macros are refused.
- Strings beyond ASCII can be held, joined and printed, not taken apart.
- No minus zero, NaN or infinity.
- Dictionaries and sets keep insertion order here; real ones do not, and a note says so.
- 2,000 calls deep at most, a million statements at most (`stepLimit`, `depthLimit`).
- Descriptions follow Apple's layout, not GNUstep's one-line form.
- Release order inside collections and pools is GNUstep's. Apple documents none.
- Changing an object after putting it in a set or using it as a key is not detected.

## How it was checked

The witnesses are clang 18 with ARC, libobjc2, gnustep-base, Apple's open-source libdispatch and LLVM's ThreadSanitizer with its dispatch support, all built from source. It was not Apple's Foundation.

| Set | Result |
|---|---|
| 20 written programs | 20 do what the compiled ones do |
| 40 random programs, new to the final code | 39 the same; 1 refused for undefined behaviour |
| the text for a µMI, in ChatGPT's native ooRexx µMI (rexxos_micro_mi dev37, 64 MiB) | 66 programs, the same bytes as on Linux |
| requests, faults and exploring | 34 of 34 |
| 16 deliberate breaks in what v0.5 adds | 15 caught; the other costs memory only |
| 100 random programs, on v0.3 | 97 the same; 2 refused for undefined behaviour; 1 differs by a minus zero that was noted |
| the journal, on the 66 programs kept here: every step against keepTrace, and whole answers against runs stopped there | 5,418 steps and 981 runs, all the same |
| the journal, on 60 random programs new to it, on v0.4 | 4,513 steps and 861 runs, all the same |
| the journal against that of the KL10 emulator (`tests/lib`), given the same changes | 200 random jumps, all the same |
| 21 deliberate breaks in the journal, on v0.4 | 19 caught; the other 2 change nothing that shows |
| the check of Cornerman Bench: every step from the last to the first, twice, against one recorded run, with and without a change by hand | 36 of 36, 606 stops |
| 40 random GCD programs, on v0.2 | race or no race: 40 as ThreadSanitizer says (19 with, 21 without); the 21 print the same |
| 300 more, on v0.2 before its last small fixes | 298 as ThreadSanitizer says; in 2 only this interpreter names a race, and reading them shows that it is one |
| 60 programs that go wrong | 60 told right, on the right line |
| 789 files of GNUstep's own tests, on v0.2 | 141 ran to the end (v0.1: 122), 647 refused, nearly all for classes, macros or methods not here, 1 refused correctly for an over-release; none broke the interpreter |
| checks inside those files | 272 passed, 94 of them trivial; 1 failed |
| 25 deliberate breaks, on v0.2 | all caught, after five of them had shown what was not tested |

The failed check asks whether every NSObject answers Cocoa's AppleScript methods. Here it does not.

For the comparison with ThreadSanitizer the blocks were made to linger, so that they really overlap, and reports about memory that the block library frees were left out.

The random programs come from my own generators and the written ones are mine, so they show that the parts agree, not how much real Objective-C is covered. The GNUstep figure is the better guide to that: most real files still use something that is not here.

    bash run_tests.sh

needs only ooRexx. With GRID_UMI_NATIVE naming `native-emulator.elf` it checks the native µMI too, and says when it does not. `tests/compare.sh`, `tests/random.sh` and `tests/race.sh` need the witnesses.
