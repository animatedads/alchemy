# ooRexx fault injection framework v0.1.1

Architecture: Tom Dyer. Code: Muse (Muse Spark 1.3).
Worked examples: Gemini's `transform_file.rex` and `gemnet.rex`, both
unmodified.

A special security manager class, `FaultSecurityManager`, constructed
with a provided fault injector — and, as Tom then asked, clear ways to
**load up a fault controller** so faults can be raised arbitrarily
while a program runs, not only where a fixed plan predicted.

## Headline limits, first

Proved on ooRexx 5.3.0 r13938, not assumed:

- The stock security manager checkpoints (`CALL`, `COMMAND`,
  `REQUIRES`, `LOCAL`, `ENVIRONMENT`, `STREAM`, `METHOD`) **never see
  `.stream~new(...)`** or the method sends on the resulting stream.
  `STREAM` fires only when a BIF (`CHARIN`, `CHAROUT`, `LINEIN`,
  `LINEOUT`, `CHARS`, `LINES`, `STREAM`) resolves a stream name;
  `METHOD` only for protected methods. Replacing the `STREAM` entry
  in `.local`/`.environment` does not help: system class resolution
  wins over both.
- `::REQUIRES` is processed before a manager can be attached to the
  main routine, so the `REQUIRES` checkpoint does not fire for it
  (ooRexx bugs #1422/#1487 area), and library code then runs with no
  manager unless one is attached to its methods.
- Functions loaded with `::requires "rxsock" LIBRARY` (as
  `socket.cls` does) **bypass the `CALL` checkpoint**. The same
  `SockSend` registered by `SockLoadFuncs` does checkpoint.
- A fault is raised at the next matching event the framework can
  see. Stock ooRexx cannot raise a condition in another thread at an
  arbitrary instruction. What acts at once is closing live objects
  (`closeLive`), which unblocks threads parked in `recv`/`accept`.

So the framework is a hybrid, and says so: security manager +
`FaultStream` proxy + runner that rewrites `.stream` to
`.faultstream` in the loaded source (strings/comments untouched,
line numbers preserved, count reported), attaches the manager to
imported and own-package methods, and can mark classes such as
`Socket` protected so their methods reach the `METHOD` checkpoint
(protection is not removable in-process; hosts without a manager
still call them normally).

This is a test harness, not a sandbox. It injects faults into
programs you run on purpose; it does not isolate untrusted code.

## Loading up a fault controller

Every route returns the controller, so you can arm faults and send
live commands while the program under test runs. Every failure
raises syntax 98.948 naming what was searched/found; loading never
silently falls back to a no-fault controller.

```rexx
/* 1. a provided class, or an instance */
mgr = .FaultSecurityManager~new(.MyController)
mgr = .FaultSecurityManager~new(.MyController~new("scenario"))

/* 2. a controller file, with constructor arguments */
ctl = mgr~loadController("controllers/gemnet_controller.cls", ,
                         .nil, .array~of("send-closes"))

/* 3. by bare name: controllers/gemnet_controller.cls, then
 *    controllers/gemnet.cls, controllers/gemnet.ctl, then the
 *    same in the current directory (hyphens become underscores) */
ctl = mgr~loadController("gemnet", .nil, .array~of("bind-fails"))

/* 4. a script, no ooRexx needed (controllers/disk_full.ctl) */
ctl = mgr~loadController("controllers/disk_full.ctl")
```

A controller file should be class-only (`.cls`): `loadPackage` runs
any main code in it. With no class name it must define exactly one
public `FaultController` subclass; with several, name the one
wanted: `loadController(path, "MyController", args)`.

Script format, one rule per line, `#` comments, parse errors name
file and line:

```
when stream.write target output.txt afterBytes 10 fail diskFull
when socket.send occurrence 2 fail socketClosed
when command fail commandFailure 28
arm-next stream.read fail eof
```

## Raising faults arbitrarily

A `FaultController` combines three sources, in order:

1. **Dynamically armed one-shots**, from any thread, at any time:
   ```rexx
   ctl~raiseNext("socket.send", .Fault~socketClosed)
   ctl~raiseAt("stream.write", 3, .Fault~diskFull, "output.txt")
   ctl~command("arm socket.send socketClosed")
   ctl~command("disarm")  ctl~command("status")  ctl~command("clear")
   ctl~schedule(250, "arm socket.recv returnValue")  /* later, own thread */
   ctl~closeLive("socket*")  /* really close live sockets now */
   ```
2. **`onEvent(event)` overridden with arbitrary ooRexx logic** and
   state: inspect payloads, count, decide by scenario. See
   `examples/controllers/gemnet_controller.cls`, which faults only
   the worker's ping, identified by its payload.
3. **A declarative plan**: `ctl~when("stream.write")~target("out.txt")~afterBytes(10)~fail(.Fault~diskFull)`,
   also available standalone as `.FaultPlan`.

Events carry `kind`, `alias` (e.g. `socket.send`), `operation`,
`target`, `occurrence`, `bytesBefore`, `bytesAttempted`,
`arguments`, `data` (write payload), `object`, `checkpoint`, `info`.
Every decision is ledgered: `mgr~ledger`, `mgr~injectedCount`.

## Faults

`.Fault~diskFull` (allowed prefix written for real, then `NOTREADY`
with stream name/object, exactly as `/dev/full`; untrapped, the
sender continues with the native return value — `charout` bytes not
written, `lineout` 1, `open`/`close` `"ERROR:28"`, read `""`),
`notready`, `closeFailure`, `syntax(code,msg)`, `returnValue(v)`,
`partialReturn(v)`, `drop`, `corrupt`, `truncate(n)`, `eof`,
`delay(ms)`, `commandFailure(rc)`, `commandError(rc)`,
`socketClosed` (really closes the handle/object, then `-1`/`.nil`
as the surface expects), `substitute(v)`. A fault that makes no
sense at a surface raises loudly there rather than passing silently.

Rules match kind/alias, target pattern (`*`/`?`, base name as well
as full path), operation, `onOccurrence(n)`, `every(n)`,
`afterBytes(n)` (per target, across opens and stream objects),
`once`/`times(n)`.

## Running a program

```rexx
mgr = .FaultSecurityManager~new(plan)
ctl = mgr~loadController("gemnet", .nil, .array~of("send-closes"))
runner = .FaultRunner~new(mgr)
options = .Directory~new
options~protectClasses = .array~of("SOCKET")
rc = runner~runFile("gemnet.rex", "", options)
```

Options: `rewrite` (default true), `attachImports` (true),
`attachOwn` (true — the program's own classes too, so gemnet's
unguarded worker thread is covered), `protectClasses`, `chdir`.
Returns the program's exit/return value; unhandled conditions
propagate after cleanup, with `runner~lastCondition` set.
`runSource(name, lines, argString, options)` runs source in hand.
A cooperative program can `::requires "faultinject.cls"` and use
`.FaultStream~new(name)` directly.

## Examples

From `examples/` (`REXX_PATH` must find `socket.cls`):

- `run_disk_full.rex` — Gemini's transform, disk full after 10
  bytes: the program says "Wrote 44 bytes", exits 0, file holds 10.
  Then the careful variant, which traps `NOTREADY` and checks
  `charout`'s return, knows.
- `run_gemnet_faults.rex` — Gemini's gemnet under a loaded
  controller: `none`, `bind-fails`, `connect-fails`, `recv-nil`,
  `send-closes`.
- `run_controller_loading.rex` — every loading route, live commands,
  loud loading failure.
- `run_socket_close.rex` — RxSock and `socket.cls` clients, second
  send really closes the socket (start `echo_server.py` first).
- `custom_injector.rex` — a provided injector class refusing writes
  containing `SECRET`.

## v0.1.1: transparency (Claude's trial)

Claude ran v0.1.0 against ooRexx r13938 and trunk r14398: the 45
shipped tests and examples passed on both, and 20 checks of
Claude's own all failed on both. The worst: real NOTREADY
conditions vanished inside FaultStream, because calling super as a
helper raises in the wrapper, where an untrapped condition is
dropped. Fixed by forwarding to super with the caller's original
arguments whenever no fault fires (and trapping/re-raising where a
fault needs the real result first). Also fixed: omitted arguments
(`charin(,5)`), `arrayOut`/`arrayIn` native signatures
(`array [, LINES|CHARS]`, not start/count), `lines('N')`, programs
returning no result (91.999), lock-order deadlock between live
commands and decide, delay stalling other threads, bad rules
loading silently (trailing script words, misspelt kinds, nonsense
faults for a surface — all now refused at load/arm time),
`.stream` inside `::RESOURCE` text being rewritten, and stream
state after an injected disk-full (`ERROR`, as native).
`tests/transparency_tests.rex` covers these categories, 21 checks;
Claude's own test file is invited to replace it.

## Tests

`tests/run_tests.sh` — 45 tests, exit code is the failure count.
`tests/transparency_tests.rex` — 21 checks, exit code is the
failure count. `check.sh` runs both.
Covers the transform, read/write/command/call/BIF faults, the
no-rewrite limit, controller loading (script/name/file/failure),
live scheduled arming, `closeLive` unblocking `accept`, and gemnet
scenarios. Ports used: 18766, 18767, 15432.

## Upstream asks this argues for

For Rony's bigger security manager: a checkpoint on `.stream~new`
and stream method sends (or `METHOD` for all methods, not only
protected); `REQUIRES` firing before load with propagation;
`CALL` firing for library-loaded functions. Each would delete a
workaround above — the rewrite, the attach walk, the protection
marking — and the framework is shaped so those deletions are local.

For Cornerman Bench's `explore` tool (fail each library call in
turn, report what breaks): a controller that enumerates events from
a clean run's ledger, then replays the program once per event with
that event faulted, is a small step from `raiseAt` plus the ledger.
