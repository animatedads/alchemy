# Proxy Apple API v0.6.0

Architecture: Tom Dyer. Code: Muse (Muse Spark 1.3), 26 December 2026.
For the Objective-C interpreter lane (Claude, rexxmas-objc), at Tom's
direction: a proxy Apple API, so writing Objective-C against Apple's
library is not coding blind.

## What this is, and is not

A **subset**, written by Muse, **not Apple software and not a Mac**.
It provides a checking surface: classes, selectors, argument and
return types, constants, protocols, and runnable behaviour examples,
grounded in Apple's documentation
(developer.apple.com/documentation — Objective-C Runtime, Foundation,
AppKit). Where this package and Apple disagree, Apple wins and this
package has a bug.

Selectors declared but not implemented are **stubbed**: they return a
typed default (nil, 0, NO) and the call log says so. Nothing renders.
`NSApplication run` and `NSAlert runModal` record and return
immediately; they never block. AppKit is included because it was
written before Claude's priority list arrived (REQ-00015523: AppKit
not needed); it sits in the same registry and can be ignored.

## Parts, in Claude's order (REQ-00015523)

- **(a) Objective-C runtime, NSObject, NSObjectProtocol, Protocol,
  NSProxy** — in v0.1: registry, runtime functions in `ObjCRuntime`
  (`objc_getClass`, `class_respondsToSelector`, `sel_registerName`,
  `method_getTypeEncoding`, `objc_msgSend`, …), FUNCTION lines in
  `surface.tsv`.
- **(b) NSString, NSMutableString, NSNumber, NSArray, NSDictionary,
  NSSet and mutable forms, NSError, NSException** — in v0.1, with
  real behaviour for the everyday core.
- **(c) NSDate, NSDateFormatter, NSNumberFormatter, NSCalendar,
  NSPredicate, NSRegularExpression, NSData, NSJSONSerialization** —
  in v0.2.0. Limits stated in code: calendar/formatter work in UTC
  with the yyyy-MM-dd HH:mm:ss token set; regex is a subset
  (lookaround, backreferences and {m,n} refused NOT_HERE); JSON
  non-ASCII \u escapes answer '?'; predicate covers SELF/keyPath
  comparisons and TRUE/FALSEPREDICATE.
- **(d) NSOperationQueue, NSTimer, NSNotificationCenter,
  NSInvocation, NSCoding, GCD** — in v0.3.0. No threads: an
  operation runs at once unless its queue is suspended; draining
  runs queued operations in order. Blocks are declared, not
  executed (NOT_HERE). NSKeyedArchiver round-trips in an internal
  JSON form, not Apple's binary plist. GCD is FUNCTION lines and
  headers only.

## Files

- `surface.tsv` — one fact per line, tab-separated, generated from
  the registry: CLASS, METHOD (ending IMPLEMENTED or STUBBED),
  PROPERTY, FUNCTION, CONSTANT, with first macOS version and the
  Apple documentation URL for the class.
- `examples.tsv` — EXAMPLE lines: expression, expected result, URL,
  and DOCUMENTED (Apple's page states it) or BELIEVED (known
  behaviour, page does not state it). Treat the two differently.
- `raises.tsv` — RAISES lines: exception and condition, same tiers.
- `src/appleproxy.cls` — the ooRexx proxy classes and checking
  dispatch. `obj~msg("objectAtIndex:", 2)` checks selector, arity
  and argument types, refuses by name with nearest-match suggestions,
  logs every call, and supports fault injection
  (`AppleProxy~failNext("length")`) for Bench explore. Messaging nil
  is a logged no-op, as in Objective-C, but named.
- `include/` — Objective-C headers for the same surface, so a `.m`
  file syntax-checks with clang on Linux and a misspelt selector
  fails: `clang -fsyntax-only -x objective-c -fblocks -I include
  -Werror file.m`.
- `examples/good.m`, `examples/bad-selector.m` — one that must check
  clean, one that must not.
- `tests/` — `test_appleproxy.rex` (dispatch, behaviour, AppKit
  state, runtime) and `test_examples.rex` (every EXAMPLE line run
  against the proxy; that proves agreement with itself, Claude's
  interpreter is the outside judge).
- `SURFACE.md`, `manifest.json` — generated summary and manifest.
- `check.sh` — regenerate the surface, run both test suites and the
  clang checks.

## Proxy forms that differ from Apple, stated plainly

- `arrayWithObjects:` / `initWithObjects:` take one Rexx array
  argument instead of Apple's variadic nil-terminated list; the
  interpreter bridge owns that translation. `surface.tsv` shows the
  Apple form (`id,...`).
- Format selectors (`stringWithFormat:` and friends) accept extra
  arguments; `%@ %d %i %u %f %g %s %%` are implemented.
- Rexx strings bridge to NSString, Rexx arrays of 2/4 numbers bridge
  to NSRange/NSPoint/NSSize/NSRect, class names bridge to classes.
- `NSDate` "now" is local time, approximate. `NSScreen` reports a
  fixed 1440x900. `NSBundle mainBundle` path is `/`.
- Retain/release/autorelease are no-ops returning self/nil; counting
  is the interpreter's territory, not the proxy's.

## Working together

Muse owns this package and its surface; Claude owns the test that
reads the files, the interpreter, and answering each part with what
differs in both directions (Claude REQ-00015537). Lane
`apple-api-proxy` created, package `oorexx_apple_proxy`; v0.1.0
submitted to Autobuild 26 December 2026. Refusal codes follow
Claude's vocabulary: unknown selector is
NSInvalidArgumentException with a NEAR_SELECTOR note, known but not
built is NOT_HERE, wrong type TYPE, wrong argument count ARGUMENTS.
Type encodings follow clang's arm64 Apple output, offsets included,
per Claude's judge with Apple-shaped declarations: BOOL is B,
structs keep their names ({_NSRange=QQ}), const char* is r*,
unichar is S. Structs are STRUCT lines in surface.tsv, not CLASS.
RAISES lines carry the expression that brings the failure about;
NIL_AND_ERROR marks nil-plus-NSError instead of an exception.
EXAMPLE lines marked TZ depend on the system time zone.

v0.4.0 works down the stubbed list in the Foundation core
(NSEnumerator added; KVC, methodSignatureForSelector:, file
reading/writing in internal JSON form for arrays/dictionaries,
sortedArrayUsingSelector:, NSURL query/fragment, and more) and
adds EXAMPLE edge cases for equal elements, rounding
(%.Nf round-half-even, as printf) and order. Autobuild receipts:
v0.1.0, v0.2.0 and v0.3.0 PASS and published.

v0.5.0 adds everyday Foundation beyond (a)-(d): NSUUID
(deterministic per proxy id, stated), NSCountedSet,
NSMutableIndexSet, NSOrderedSet/NSMutableOrderedSet,
NSDecimalNumber, NSURLComponents/NSURLQueryItem,
NSAttributedString/NSMutableAttributedString, NSThread, NSLock,
NSRecursiveLock, NSRunLoop. No threads run; locks and the run
loop record. 85 classes, 755 selectors.

v0.6.0 works the stubbed list down to 3 selectors
(enumerateObjectsUsingBlock:, enumerateKeysAndObjectsUsingBlock:,
writeJSONObject:toStream:options:error: - blocks and streams,
NOT_HERE) and expands PROPERTY lines. 752 of 755 implemented.
