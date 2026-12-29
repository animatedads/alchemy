# oorexx_pl1_interpreter v0.1 — Rexxmas PL/I

Architecture: Tom Dyer. Code: Claude (Fable 5.2). This README written by Claude (Fable 5.2), 28 December 2026.
Rasen Falcon lane: `rexxmas-pl1`. Sphere: `rexxmas-pl1` (spheres/oorexx_pl1_interpreter_gopher_sphere_v0.1).

A PL/I interpreter written in ooRexx. It is the sixth Rexxmas engine, beside C (ChatGPT), C++ and Fortran (Muse),
Objective-C and assembly (Claude). It exists so that a person or an LLM can see what a PL/I program really does,
break it on purpose, and so keep old PL/I code alive without a mainframe on the desk.

It follows the house rule of the family: **what the language leaves undefined is refused in words; what is legal,
silent and seldom meant is noted.** It needs ooRexx 5.3 and nothing else. An interpreted program can reach no file,
clock or network of the host.

## Run it

Put `src` on `REXX_PATH`.

```
rexx bin/pl1.rex FILE.pli
```

Options: `--zos` or `--f` (flavour), `--dec31`, `--input FILE` (SYSIN), `--dd NAME=FILE` (a dataset),
`--include NAME=FILE` (a member for %INCLUDE), `--trace`, `--coverage`, `--watch NAME`, `--inject LINE=STMT`,
`--vars`, `--lax`, `--steps N`. Program output goes to standard output; notes and the verdict to standard error.
Exit 0 returned, 1 refused, 3 ended by a condition, 4 internal.

From ooRexx:

```
e = .PlEngine~new
r = e~run(source, input)
```

`r["outcome"]` is `RETURN`, `REFUSE` (`code`, `line`, `what`), `CONDITION` (`name`, `oncode`, `line`, `what`) or
`INTERNAL`. `output`, `notes`, `steps`, `retcode`, `files`, `vars`, `calls`, `coverage`, `trace`, `watch`,
`display` and `flavour` come always.

## The doors for looking inside

| Door | What it gives |
|---|---|
| `e~listener = obj` | `obj~statement(engine, line, kind, frame)` before every statement |
| `e~inspect(name)` | the value of a variable as text, from where the program is now |
| `e~watch(name)` | every change of the variable, with its line, in `r["watch"]` |
| `e~injectAt(line, text, occurrence)` | runs PL/I statements just before a line: `SIGNAL ENDFILE(SYSIN);`, `BALANCE = -1;`, `GO TO L;` |
| `e~traceOn = .true` | every statement run, in `r["trace"]` |
| `r["coverage"]` | how often each line ran; `--coverage` lists the lines that never ran |
| `r["vars"]`, `r["calls"]` | the variables of the main procedure and the chain of calls at the end |
| `e~datasets[NAME]` | the records (or text) of an input file; output files come back in `r["files"]` |
| `e~members[NAME]` | the text of a member for `%INCLUDE NAME;` |
| `e~clock` | what DATE, TIME and DATETIME answer (17 characters); the same on every run |
| `e~strictInit = .false` | a variable used before it is set is zero or blanks, with a note, not a refusal |

## What it runs

- **Program shape**: external and nested procedures, parameters by reference with dummy arguments, RETURNS,
  recursion, BEGIN blocks, labels, multiple closure (`END L1;`), `%INCLUDE`. No reserved words:
  `IF IF = THEN THEN ELSE = IF;` runs.
- **Data**: FIXED and FLOAT, BINARY and DECIMAL, with the precision rules of the language reference;
  CHARACTER and BIT, fixed and VARYING; PICTURE (9 Z * V S + - $ , . / B CR DB, drifting, character pictures);
  POINTER, LABEL, ENTRY and FILE variables; arrays with any bounds; structures with levels, arrays of structures,
  LIKE, partly qualified names; INITIAL with iteration factors; AUTOMATIC, STATIC, BASED and CONTROLLED.
- **Statements**: assignment (also many targets, and a value or a like aggregate into an array or structure),
  IF, DO in every form (TO BY WHILE UNTIL REPEAT, several specifications, FOREVER), SELECT, LEAVE, ITERATE,
  GO TO (also by label variable, and out of blocks), CALL, RETURN, STOP, ALLOCATE, FREE, DISPLAY,
  ON, SIGNAL, REVERT.
- **Conditions**: ZERODIVIDE, FIXEDOVERFLOW, OVERFLOW, SIZE, CONVERSION, STRINGRANGE, STRINGSIZE,
  SUBSCRIPTRANGE, ENDFILE, ENDPAGE, UNDEFINEDFILE, RECORD, ERROR, FINISH, CONDITION(name), ANYCONDITION;
  condition prefixes; ONCODE, ONLOC, ONSOURCE, ONCHAR, ONFILE; ONSOURCE and ONCHAR as targets, so a
  CONVERSION can be put right and tried again.
- **Stream I/O**: PUT and GET, LIST, EDIT and DATA (GET DATA is not there), SKIP PAGE LINE, format items
  A B E F P X SKIP COLUMN PAGE LINE with iteration factors, repetitive data lists, STRING option,
  FILE option, tab stops and pages of a PRINT file.
- **Record I/O**: READ INTO and WRITE FROM in order. A record is the bytes of the variable: CHARACTER,
  PICTURE, packed FIXED DECIMAL and FIXED BINARY in the byte order of the flavour.
- **Built-in functions**: the list is `PlBuiltins~builtinNames` (about seventy).

## What it says that a compiler does not

Refusals (the program stops, with code, line and words): `SUBSCRIPT` (outside the bounds with SUBSCRIPTRANGE
off), `STRING_RANGE`, `UNINITIALIZED`, `USE_AFTER_FREE`, `NULL_POINTER`, `OVERLAY`, `UNDEFINED` (an ON-unit
that comes back to the point of a fault; a fault with its condition disabled), `STEP_LIMIT`, `DEPTH`.

Notes (the program goes on): `SIZE_LOST`, `STRING_CUT`, `BIT_FROM_NUMBER` (`FLAG = 1;` gives `'0'B`),
`DUMMY_ARGUMENT` (what the procedure stores is lost), `IMPLICIT_DECLARATION`, `SCALE_DEFAULTED`,
`DECIMAL_AS_BINARY` (`I * 0.1` is `I * 0.0625`), `FRACTION_LOST` (`'1.5' + 1` is 2), `SIGN_LOST`,
`LEAVE_PLAIN_GROUP`, `PICTURE_POINT`, `RECORD_SHORT`, `FIELD_TOO_SMALL`, `VALUE_DROPPED`, `RETURNS_MISSING`,
`NOT_FREED`, `CONDITION_NO_UNIT`, `BUILTIN_NOT_DECLARED`, `NO_MAIN`.

## Flavours

A flavour is an object of a class made from `PlDialect` (src/PlDialect.cls): `e~dialect = .PlDialectF~new`.

| Flavour | Class | What it changes |
|---|---|---|
| workstation (where nothing is given) | `PlDialect` | Enterprise PL/I rules, ASCII order, least byte first |
| enterprise-zos | `PlDialectEnterpriseZos` | EBCDIC order (code page 037), greatest byte first, hexadecimal float range |
| f | `PlDialectF` | as z/OS, and SELECT, LEAVE, ITERATE, UNTIL, REPEAT and DO FOREVER are refused: PL/I (F) has not got them |

`maxFixedDec` (15) may be set to 31, as LIMITS(FIXEDDEC(31)) does.

## Tests

```
bash run_tests.sh
```

runs the estate pitfall lint (Boston Crab, found through ALCHEMY_REPO_ROOT), the bench `tests/run_tests.rex` (26 programs in tests/programs, each with its expected
output) and `tests/test_doors.rex`. Every test prints a progress line. `rexx tests/run_tests.rex NAME`
runs one; `--bless` writes the expected outputs anew.

## Limits, said plainly

- **No PL/I compiler was at hand.** Every answer is worked out from the language rules, not compared with a
  compiler. The witness to use is PL/I (F) on AlchemyOS3xx (the estate's IBM 4361 emulator), and Enterprise
  PL/I where someone has it. Three points were checked against published manuals on 28 December 2026: the
  defaults of DEFAULT(IBM), LEAVE leaving the nearest DO group, and what happens after an ON ZERODIVIDE unit
  returns (compilers differ; this engine refuses).
- Floating point is decimal: a value is kept to 7, 16 or 33 decimal digits (short, long, extended) and printed
  to its declared precision. The last-digit behaviour of hexadecimal and IEEE binary floats is not modelled.
- Not there: COMPLEX, DEFINED, REFER, AREA and OFFSET, UNSIGNED, GRAPHIC and WIDECHAR, ENTRY statements,
  the FORMAT statement and R format item, GET DATA, assignment BY NAME, array and structure expressions
  (`A = B + 1`), cross-sections (`A(*,2)`), keyed and UPDATE files, LOCATE mode, the macro preprocessor
  (only %INCLUDE), tasking, FETCH, GO TO into a group from outside it, UNSPEC, overlaying one layout on
  another through a pointer.
- Speed: about 10,000 statements a second. It is not quick; it is inspectable.
- No step back yet. The assembly engine has it; here it is the next piece of work.
- Progress lines are plain `say` lines with the time. The estate's logging framework (oorexx_logging) was not
  in this workspace; wiring the bench to it is open.
- The integration with Cornerman Bench (lane cornerman-bench) is not made; the doors above are what it needs.
