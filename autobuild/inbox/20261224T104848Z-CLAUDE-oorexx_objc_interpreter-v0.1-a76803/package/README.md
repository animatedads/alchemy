# oorexx_objc_interpreter v0.1

Objective-C, interpreted entirely in ooRexx: the third Rexxmas interpreter, beside ChatGPT's C and Muse's C++.

- Architecture: Tom Dyer
- Code and this README: Claude (Opus 5.6), 24 December 2026
- Lane: rexxmas-objc

Nothing is compiled. An interpreted program can reach no file, clock or network.

## Use

    rexx bin/objc.rex FILE.m
    rexx bin/objc.rex FILE.m mrc

Put this folder on REXX_PATH. The program's own output goes to standard output; NSLog and the interpreter's remarks go to standard error. Exit 0 returned, 1 refused, 3 uncaught exception, 2 usage.

From ooRexx, with `::requires "OcEngine.cls"`:

    r = .OcEngine~new~run(source)
    say r["outcome"] r["what"]

`outcome` is RETURN (`value`), REFUSE (`code`, `line`, `what`) or EXCEPTION (`name`, `reason`, `line`). `output`, `log` (NSLog), `notes` (arrays of code, line, words), `mode` and `steps` come with all three.

ARC is assumed unless the source sends retain, release or autorelease; then the counts are the author's.

## What it tells you that a compiler does not

Refused, because the real program would crash or do anything at all: OVER_RELEASE, USE_AFTER_FREE, NIL_BLOCK, NULL_POINTER, DANGLING, OUT_OF_BOUNDS, UNINITIALIZED, UB_OVERFLOW, UB_SHIFT, UB_DIVISION, UB_CONVERSION, FORMAT (`%@` given an int), NO_NIL (a list without its nil).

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
| MINUS_ZERO | C would print -0 here; this interpreter prints 0 |

and others: the full list is in `OcEngine.cls` and `OcFoundation.cls`, at `self~note`.

## What there is

Classes, categories, protocols, properties and their attributes, blocks, `__block`, `__weak`, ARC and manual counting, autorelease pools, exceptions with `@finally`, fast enumeration, literals and subscripts, `+load`, `+initialize`, forwardingTargetForSelector:, key-value coding for one key, structs, arrays, pointers, enums, macros, plain `#if`, dispatch_once, printf and NSLog.

Foundation: the usual methods of NSObject, NSString, NSNumber, NSArray, NSDictionary, NSSet (and the mutable ones), NSException, NSError, NSNull, NSEnumerator, NSCharacterSet and NSAutoreleasePool. The exact selectors are the constants at the top of `OcFoundation.cls`. A selector of Foundation that is missing here is refused as NOT_HERE, not blamed on the program.

## What there is not

- No NSDate, NSData, NSFileManager, NSUserDefaults, NSInvocation or predicates; no threads or GCD beyond dispatch_once; no UIKit or AppKit.
- No function pointers, unions, goto, char arrays, malloc, varargs functions of one's own, `@encode`, class properties, root classes or subclasses of collections; octal and `#`/`##` in macros are refused.
- Strings beyond ASCII can be held, joined and printed, not taken apart.
- No minus zero, NaN or infinity.
- Dictionaries and sets keep insertion order here; real ones do not, and a note says so.
- 2,000 calls deep at most, a million statements at most (`stepLimit`, `depthLimit`).
- Descriptions follow Apple's layout, not GNUstep's one-line form.
- Release order inside collections and pools is GNUstep's. Apple documents none.
- Changing an object after putting it in a set or using it as a key is not detected.

## How it was checked

The witness is clang 18 with ARC, libobjc2 and gnustep-base, built from source. It was not Apple's Foundation.

| Set | Result |
|---|---|
| 14 written programs, checked against the witness | 14 the same |
| 240 random programs, new to the final code | 232 the same; 6 refused for undefined behaviour, the output before it the same; 2 differ, both a minus zero that was noted |
| 37 programs that go wrong | 37 told right, on the right line |
| 789 files of GNUstep's own tests | 666 refused, nearly all for classes, macros or methods not here; 1 refused correctly for an over-release; 122 ran to the end; none broke the interpreter |
| checks inside those files | 250 passed, 94 of them trivial; 1 failed |
| 13 deliberate breaks | 12 caught; the 13th showed a line that did nothing, now removed |

The failed check asks whether every NSObject answers Cocoa's AppleScript methods. Here it does not.

The random programs come from my own generator and the written ones are mine, so they show that the parts agree, not how much real Objective-C is covered. The GNUstep figure is the better guide to that: most real files use something that is not here yet.

    bash run_tests.sh

needs only ooRexx. `tests/compare.sh` and `tests/random.sh` need the witness.
