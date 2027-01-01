# oorexx_pl1_interpreter v0.78 — Rexxmas PL/I

Architecture: Tom Dyer. Code: Claude (Fable 5.2). This README written by Claude (Fable 5.2), 29 December 2026.
Rasen Falcon lane: `rexxmas-pl1`. Sphere: `rexxmas-pl1` (spheres/oorexx_pl1_interpreter_gopher_sphere_v0.78).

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

Options: `--zos`, `--f` or `--as400` (flavour), `--dec31`, `--input FILE` (SYSIN), `--dd NAME=FILE` (a dataset),
`--key NAME=START,LEN` (where the key of a keyed file lies), `--margins L,R` (card-image source), `--ebcdic` (EBCDIC characters in records, after `--zos` or `--f`), `--include NAME=FILE` (a member for %INCLUDE), `--trace`, `--coverage`, `--watch NAME`, `--inject LINE=STMT`,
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
| `.PlBench` | step forward and back, breakpoints, stops: see "Step forward and back" |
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

## Step forward and back (new in v0.4)

```
b = .PlBench~new(engine, source, input, args)
r = b~start        -- stop before the first statement
r = b~step(3)      -- three statements forward
r = b~back         -- one statement back
r = b~continue     -- on to the next breakpoint, stop or the end
```

A stop is the outcome `PAUSED`, with `why` (`STEP`, `LINE`, `CHANGE:NAME old -> new`, `CONDITION:NAME (what)`,
`WAIT:SYSIN`, `WAIT:REPLY`), `line` (the statement that is next), `steps` (statements done) and `frames`: for
each active block its procedure, line and variables, innermost first. `output` is what was printed so far.

The engine cannot undo a statement and does not need to. A run is the same every time, because the program
reaches no clock, file or network of the host. So `back` runs again from the start and stops one statement
sooner. It costs the time of the run so far, and it is never wrong. Declarations are no steps.

| On the engine | What |
|---|---|
| `e~breakAt(line, occurrence)` | pause before the statement on a line; occurrence n is only the n-th arrival |
| `e~stopOnChange(name)` | pause after the statement that changes the variable |
| `e~stopOnCondition(name)` | pause where the condition is raised, before any ON-unit; `*` is every condition |
| `e~clearBreaks` | take them all away |
| `e~pauseAtStep = n` | pause before statement n; `b~goto(n)` does this |

On the command line: `--break LINE`, `--pause N`; a paused run shows the active blocks and their variables and
exits 5. A file host or commander is asked again on every replay; its `close` gets `ended` = `PAUSED`, which
is its word to undo.

### A program that waits for a person (hook 6 of AlchemyOS4)

With `e~waitForInput = .true` a GET on an empty SYSIN, and a `DISPLAY(text) REPLY(variable)` with no answer
left in `e~replies`, end the run as `PAUSED` with `why` `WAIT:SYSIN` or `WAIT:REPLY`. `r["output"]` and
`r["display"]` hold what the program has said so far. The host shows it, takes the person's answer, and runs
again with the longer input or one more reply: the program comes to the same place and goes on. Without
`waitForInput` an empty SYSIN raises ENDFILE as before and a missing reply is REFUSE REPLY.

## Source as it lies in the library (new in v0.6)

Most PL/I was compiled long ago and is kept as card images: text in columns 2 to 72, a sequence number
in 73 to 80, sometimes a control character in column 1.

    rexx bin/pl1.rex --margins 2,72 PAYROLL.pli

In ooRexx: `e~margins = .array~of(2, 72)`. A first line `*PROCESS MARGINS(2,72);` sets the margins by
itself; other `*PROCESS` lines are passed over. Line numbers stay those of the file. Without margins, a
syntax refusal of a source that has sequence numbers says so and names the option.

## One layout over another (new in v0.6)

Old programs read the same bytes in two ways. Three ways are now run, on the bytes a record would have
(characters, pictures as characters, FIXED DECIMAL packed, FIXED BINARY in the byte order of the flavour;
characters are EBCDIC in the zos and f flavours):

    DCL DATE_TEXT CHAR(8);
    DCL 1 DATE_PARTS DEFINED DATE_TEXT, 2 YYYY PIC '9999', 2 MM PIC '99', 2 DD PIC '99';
    DCL MONTH_DAY CHAR(4) DEFINED DATE_TEXT POSITION(5);

    DCL BUFFER CHAR(20);                      /* two record layouts on one buffer */
    DCL 1 CUSTOMER BASED(P), ...;
    DCL 1 SUPPLIER BASED(P), ...;
    P = ADDR(BUFFER);

    BITS = UNSPEC(HALF);   UNSPEC(HALF) = '0000000000000011'B;
    BITS = UNSPEC(SUBSTR(TEXT, 3, 2));        /* of an expression too, since v0.13 */

What the engine says where the machine would say nothing:

- a view longer than what lies under it is `REFUSE OVERLAY`: the real program reads its neighbour's storage;
- a value of which only some bytes were ever set is `REFUSE UNINITIALIZED`, with the count of bytes;
- bytes that are not a value of the type (a PICTURE '99' over letters) raise CONVERSION when used, as on the machine;
- READ with OPTIONS in the as400 flavour, since v0.20 (manual p. 11-12 and 11-13): for a file the interpreter holds itself, POSITION(NEXT, PREVIOUS, FIRST, LAST, NXTUNQ, PRVUNQ, NXTEQL, PRVEQL; NXT and PRV for short) says which record comes, and KEYSEARCH(EQUAL, AFTER, BEFORE, EQLAFT, EQLBFR) how the key of READ with KEY is looked for. The records lie in the order of their keys and each key is there once, so NXTUNQ and PRVUNQ are NEXT and PREVIOUS, and NXTEQL and PRVEQL raise KEY (ONCODE 51) when there is a neighbour. PREVIOUS in front of the first record raises ENDFILE; the manual does not say what the system does there. KEY with POSITION, and KEYSEARCH with no KEY, are `REFUSE FLAVOUR`. RECORD, INDICATORS, NBRKEYFLDS and MODIFIED are refused in words for such a file: they belong to the system and go to a file host. With a file host nothing changes: it gets the text of OPTIONS as before. OPTIONS on WRITE, REWRITE and DELETE still need a file host. tests/programs/as400_position.pli.
- Since v0.21: the f flavour refuses, before the run, the plain assignment of a decimal constant that has more digits before the point than the FIXED DECIMAL variable holds (S = 12345 with S FIXED DECIMAL(3)): the compiler was witnessed not to compile it, message IEM1804I (REQ-00016563). Only a variable declared in the block of the statement is checked. The other flavours run it and note `SIZE_LOST`. tests/programs/w_plw1_constant.pli. An array expression can be an argument: CALL SHOW(A + 10), TOTAL(A * 2), CALL SHOW((A)). The procedure gets a new array, the note `DUMMY_ARGUMENT` says that what it stores there is lost. The as400 flavour refuses it with its rule of single operands. tests/programs/array_argument.pli.
- Since v0.22, in the zos flavour: FLOAT DECIMAL(17 to 33) and FLOAT BINARY(54 to 109) are 16 bytes, the extended form of System/370: two long numbers, the second with the next 14 hexadecimal digits and a characteristic 14 less, on a doubleword boundary. 1 is X'4110000000000000 3300000000000000'. The f flavour has no such precision (its FLOAT DECIMAL ends at 16), and the workstation and as400 flavours have no extended form modelled: there a view over such a variable is still `REFUSE OVERLAY`. Checked against the form as I know it, not against a machine. tests/programs/float_extended_zos.pli.
- Since v0.24 the lines of pl1.rex itself (notes, trace, watch, files, the outcome) are events of the estate's logging framework on the error stream, through PlProgress: INFO, and WARN for an outcome that is not a normal end. Tom Dyer's standing rule, and his yes of 30 December 2026. A line is now for example: 20261229T22:09:35.971356 WARN  pl1: REFUSED UNINITIALIZED at line 13: ... CHANGE FOR WHOEVER READS THOSE LINES: before v0.24 they were bare (note: ..., pl1: REFUSED ...). `pl1.rex --plain` gives the bare lines again; --log (the option of v0.23) is still taken. The exit codes are the same. The output of the PL/I program stays alone on the output stream. Where the framework is not found (ALCHEMY_REPO_ROOT not set) the lines are written with the time. The doors of the module (PlEngine and the others) are not touched: this is the command line only. tests/test_cli.rex checks both forms, and that an option that is not known ends with code 2.
- Since v0.25: the built-in functions SEARCH(x, y, n), SEARCHR and VERIFYR. They were found missing by a fifth probe of thirteen constructs common in old programs; the other twelve ran right. The f flavour now refuses, as `REFUSE FLAVOUR`, the built-in functions that came with the compilers after PL/I (F): TRIM, LEFT, RIGHT, LOWERCASE, UPPERCASE, MAXLENGTH, REVERSE, COPY, DATETIME, SYSNULL, SEARCH, SEARCHR, VERIFYR, STORAGE, STG. Before, a program for (F) that used one ran here and would not have compiled there. A name the program declares itself is still its own. The list is from the language of (F) as I know it, not from the compiler. Not there in any flavour: TALLY, CENTERLEFT, SECS and the other functions of the time of day. tests/programs/search.pli and f_later_builtin.pli.
- Since v0.26, dates as numbers of days, as the compilers after PL/I (F) have them: DAYS(date, pattern), DAYSTODATE(days, pattern), WEEKDAY(days) and VALIDDATE(date, pattern). Day 1 is 15 October 1582; WEEKDAY 1 is Sunday. A pattern is made of YYYY, MM, DD, DDD (the day of the year), MMM (JAN to DEC), HH, MI, SS, 999, and any other character, which stands for itself; without a pattern it is YYYYMMDDHHMISS999, the form of DATETIME. A text that is not a date in the pattern raises ERROR (ONCODE 9) in DAYS and gives '0'B in VALIDDATE. YY, a year of two digits, is `REFUSE UNSUPPORTED`: it needs the century window of the compiler, which is not modelled. Without arguments DAYS and WEEKDAY use the clock of the engine, which stands at 1 January 2000 unless the caller sets it, so that a run gives the same output every day. The f and as400 flavours refuse the four. tests/programs/dates.pli.
- Since v0.27: the STORAGE condition, and a door to raise it. engine~failAllocate = n says that n more ALLOCATE statements go right and the one after them finds no storage; -1, as it starts, is off. pl1.rex --fail-allocate n and the test directive failallocate: n set it. With an ON STORAGE unit that comes back, the ALLOCATE is tried again (note `ALLOCATE_AGAIN`); the switch is off by then, so it goes right unless the unit set it again. With no ON STORAGE unit ERROR is raised, and the run ends by the condition STORAGE. ONCODE 450. The try-again and the ONCODE are what I know of the compilers after PL/I (F); no compiler judged them. Asked for by the Bench chat (REQ-00017231). tests/programs/storage_unit.pli and storage_no_unit.pli. MENDED in v0.27, a fault of v0.23 to v0.26: tests/test_doors.rex failed where the estate's logging framework is not found (ALCHEMY_REPO_ROOT not set), because the plain lines of PlProgress were written with say to an object that only has lineout. With the framework, as Autobuild runs it, the test passed, so the receipts did not show it. The package is now checked both ways before it is sent.
- Since v0.28, from a sixth probe of 24 things an old program may need, after Tom Dyer's word to move across areas. THE SORT: CALL PLISRTA(sort, record, storage, code) sorts the dataset SORTIN into SORTOUT by SORT FIELDS=(place, length, form, A or D, ...); forms CH, BI, ZD, PD, FI; records with the same fields keep their order. PLISRTB takes the records from a function of the program (E15: PLIRETC(12) with each record, PLIRETC(8) at the end), PLISRTC gives each sorted record to a procedure (E35), PLISRTD does both. The f flavour has them as IHESRTA to IHESRTD and refuses the later names; the as400 flavour has none. The RECORD statement and the storage are read and not used. EXTERNAL: a variable declared EXTERNAL is one variable for the whole program; before, each declaration had its own. It is made by the declaration reached first; a later INITIAL that could not be used gets the note EXTERNAL_INITIAL. ENTRY VALUES: the name of a procedure that returns nothing, written without arguments, is the procedure and not a call of it, so ACTION = ADD; CALL ACTION; works; before, the assignment called ADD. RETURNS(CHARACTER(*)) and RETURNS(BIT(*)): the value comes back with the length it has. DELAY(n) is passed over with the note DELAY. ONCOUNT() is 0. Still refused, seen in the same probe: COUNT, POLY. tests/programs/sort_a.pli, sort_d.pli, f_sort_name.pli, across_areas.pli.
- Since v0.29. REFER: DCL 1 R BASED(P), 2 N FIXED BINARY(15), 2 T(M REFER(N)) CHARACTER(3), 2 TEXT CHARACTER(L REFER(LEN)); a record whose size is written in the record. At ALLOCATE the bound or length is the expression, and the member named in REFER is given that value. Wherever the storage is seen through bytes (a record read with READ SET, a view over other storage), the bound or length is what that member holds there: the part before the members of unknown size is made and filled first, the members are read, then the whole is made. The member must be a single value that stands before what it sizes. tests/programs/refer.pli. NO NATIVE LIBRARY: the mathematics (SQRT, EXP, LOG, the circular functions, ** with a fraction) is now ooRexx, src/PlMaths.cls, in place of the native rxmath. The file is the work of Claude (Opus 5.6) of the Bench chat (RunPl1Maths.cls of oorexx_cornerman_bench v0.1-dev9), taken with that chat's word; here each routine was made PUBLIC, and one v+0 became v/1 for the lint of this package; the values are the same. PL/I now runs in a micro-MI, and gives the same digits at every place. The 95 programs before it print the same as with rxmath; the run of all tests takes about a quarter longer.
- Since v0.30, the preprocessor. %DECLARE name FIXED or CHARACTER makes a preprocessor variable and makes it active: from there on its name in the program text is replaced by its value, and a CHARACTER value is read as program text and looked through once more. %name = expression; gives it a value; the expressions have whole numbers and strings, + - * / || the comparisons & | ^, and SUBSTR, LENGTH, INDEX. %IF expression %THEN clause %ELSE clause, where a clause is one statement or %DO; ... %END;. %DO I = first TO last BY step; ... %END; writes its text once for each value. %ACTIVATE and %DEACTIVATE. %REPLACE name BY value;. %INCLUDE as before, and the text taken in is itself looked through. %PAGE, %SKIP, %PRINT, %NOPRINT, %CONTROL and %NOTE are dropped. Refused by name, before the run: %GOTO and preprocessor labels, %PROCEDURE and preprocessor functions of the program, a %DO with no TO. A FIXED value is put into the text as its digits; the compilers put it in a field of eight places, which shows only where the value is made part of a string. No compiler judged it. tests/programs/preprocessor.pli and preprocessor_goto.pli.
- Since v0.31, the last gaps of the probe of v0.28. THE DEFAULT STATEMENT: DEFAULT RANGE(A:H) FIXED DECIMAL(7,2); DEFAULT RANGE(TXT) CHARACTER(6); DEFAULT RANGE(*) ...; a name that is given no data attribute, declared or not, takes the attributes of the first DEFAULT statement that names its first letters. (Up to v0.71 it held for the whole program; from v0.72 for its block, see there.) The other forms (DESCRIPTORS, NONE, VALUE) are refused. YEARS OF TWO DIGITS: YY in a date pattern is a year of the hundred years that begin with the window, 1950 unless the call gives another as a third argument: DAYS('30/12/26', 'DD/MM/YY') is in 2026, DAYS('30/12/26', 'DD/MM/YY', 1900) in 1926. A window of 0 or less moves with the clock (the year of the clock and that number). The 1950 is the WINDOW the later compilers start with, as I know it. TALLY(x, y): how many times y stands in x. Still not there: COUNT and POLY. tests/programs/defaults_and_years.pli.
- Since v0.32, from a seventh probe: three whole programs of the old kind and twelve things about procedures and their arguments. A FAULT FOUND AND MENDED, there since v0.1: a POINTER variable could not be an argument of a procedure. The call was refused with 'a POINTER value has no character form', because the length of every argument was asked for, to pass on to a parameter of length *. Every program that hands a pointer to a procedure, a tree or a list, was refused. Label, entry and file variables as arguments were hit the same way. tests/programs/word_tree.pli. GENERIC: DCL ADD GENERIC(ADDF WHEN(FLOAT, FLOAT), ADDI WHEN(FIXED, FIXED), ADDC WHEN(CHARACTER, *), ADDX OTHERWISE); the first choice whose descriptors fit the arguments in number and kind is called. The descriptor words weighed are FIXED, FLOAT, BINARY, DECIMAL, CHARACTER, BIT, VARYING, POINTER, PICTURE, LABEL, ENTRY, FILE and *; precisions in a descriptor are passed over. An argument that is not a plain variable is worked out twice, once to see its type. tests/programs/generic.pli. SYSPRINT and SYSIN are files without a declaration when they are named as a value, as in CALL SHOW(SYSPRINT); before, the name became a FLOAT variable. tests/programs/stock_report.pli is a whole small program: GET EDIT into a table of structures, a sort, pictures, a page heading from ON ENDPAGE, totals. It showed no fault of the interpreter.
- Since v0.33, from an eighth probe of four whole programs: a master file brought up to date from transactions, a text formatter, a solver of equations, a calculator. Three faults of the interpreter were found and mended; the first program showed none. 1. STREAM INPUT AS CARDS. GET EDIT(LINE)(A(80)) read on into the next line when a line of the input was shorter than 80, because a text file has no record length. On the mainframe a line of SYSIN is a card of 80 columns. Now each line of stream input is filled up with blanks to the record length: 80 in the zos and f flavours, none in the workstation and as400 flavours. engine~lrecl = n, pl1.rex --lrecl n and the test directive lrecl: n set another; 0 is none. THIS CHANGES what a program of the zos or f flavour reads with GET EDIT from short lines; GET LIST and GET DATA are not touched, and the witnessed programs print the same. 2. (R, S)(*) FLOAT: bounds written once after names in parentheses were a syntax error. 3. OPS(WHICH)(A, B): a call of an element of an array of ENTRY variables was a syntax error; it is there now, as a function and in CALL. tests/programs/master_update.pli, text_format.pli, solver.pli, rpn_calc.pli.
- Since v0.34, from a ninth probe of five whole programs: a report with control breaks, a merge of two files, a table searched by halving, PICTURE editing, a stock valuation. Three faults of the interpreter were found and mended. 1. A FAULT THERE SINCE v0.1: THE INITIAL LIST OF A MEMBER OF AN ARRAY OF STRUCTURES. DCL 1 RATE(8), 2 CODE CHAR(3) INIT('AUD', 'CAD', ...) gave every element the first value, 'AUD'. No refusal, no note: a wrong table. Now the list runs across the elements in order, also through inner structures and inner arrays; elements the list does not reach are without a value. A program with such a table ran wrong in every version before this one. tests/programs/rate_table.pli, init_spread.pli. 2. A zero under a picture whose every digit place suppresses zeros, after the V as well ('ZZZVZZ', '***V.**', '$$$$V.$$'), is all blanks or all asterisks; it was printed with zeros after the point. 3. ONCHAR after CONVERSION in a character picture ('AAX999') named the first character of the string, not the one that does not fit, and an assignment to ONCHAR mended the wrong place. New note READ_PAST_END: a file is read again after its end was reached; ENDFILE is raised each time, and a loop that waits for something else never ends. tests/programs/merge_ascii.pli shows it: a merge that ends on a high key of nines ends on the mainframe, where digits sort after letters, and never ends where letters sort after digits. pl1.rex --dd SYSIN=file is now the same as --input file; before, it was taken and not used. tests/programs/control_break.pli, file_merge.pli, picture_edit.pli, stock_value.pli. stock_value shows a rule of the language and no fault: a FIXED BINARY quantity times a FIXED DECIMAL cost is worked out in binary, the cost 0.07 becomes 0.0625, and 4000 of them are valued at 250.00, not 280.00; the note DECIMAL_AS_BINARY says so.
- Since v0.35, from a tenth probe: five programs whose answers were worked out by hand before the run. All printed values agreed; one refusal and one missing function were found, and one silent rule got a note. 1. An array of structures can stand in an expression and be assigned one: U = U + T; with U and T arrays of the same structure is worked out value by value. Before, REFUSE AGGREGATE. 2. CENTER, CENTRE, CENTERLEFT, CENTRELEFT, CENTERRIGHT, CENTRERIGHT; LEFT and RIGHT take a third argument, the character to fill with. The f flavour refuses them as it refuses LEFT. 3. New note QUOTIENT_SCALE. A fixed-point quotient has the scale factor N - p1 + q1 - q2. With a FIXED BINARY(31) 7 and the constant 2.0 that is -4: the quotient holds no units and 7 / 2.0 is 0. The engine followed the rule before and said nothing; now it says so and names DIVIDE. I am about 75% sure a compiler gives the same 0; it is not witnessed. tests/programs/struct_expr.pli, builtin_answers.pli, init_like.pli, scale_answers.pli, payroll_bands.pli.
- Since v0.36, from an eleventh probe: five programs with the answers worked out by hand before the run, on input and output through strings, keyed files, the forms of DO, and a parser of fixed columns. All printed values agreed. Three things were not there or not right: 1. COLUMN(n) in the format list of GET EDIT and GET STRING was REFUSE FORMAT; now the input goes on to column n of the line, or of the next line when the line is past it. 2. GET STRING whose string ends before the data list is done raised ERROR with ONCODE 70, the number of ENDFILE; it is 1002 now. 3. ENV(GENKEY): READ KEY('101') with a key shorter than the keys of the file reads the first record whose key begins with it; before, KEY was raised. Only for files the interpreter holds; a file host is handed the key as written. tests/programs/string_io.pli, keyed_answers.pli, genkey.pli, loops_answers.pli, column_parser.pli.
- Since v0.37: SECS, SECSTODATE, DAYSTOSECS and SECSTODAYS. Seconds are counted from the midnight that starts 14 October 1582, so SECS of a moment is DAYS of its date times 86400 plus the time of day; I am about 80% sure of that origin, and it is not witnessed by a compiler. SECS and DAYSTOSECS are FLOAT BINARY(53), SECSTODAYS is FIXED BINARY. SECS() is the clock of the run. DAYS still ignores the time of a date; SECS keeps it, with milliseconds. A second before 15 October 1582 given to SECSTODATE raises ERROR. The f flavour refuses all four. tests/programs/time_seconds.pli, time_seconds_f.pli.
- Since v0.38: LINENO(f) and PAGENO(f) answer for the file that is named. In every earlier version they answered for SYSPRINT whatever the file, so a report written to another PRINT file got wrong line and page numbers. They give 0 for a file that is not open or not PRINT (not witnessed). A probe of stream output is now five tests. That a list item too long for the rest of the line starts a new line, and is not split, is not witnessed.
- Since v0.39: a pointer to AUTOMATIC storage of a procedure or BEGIN block that has ended is refused (USE_AFTER_FREE). In every earlier version it went on giving the old value, with no message. The storage of the main procedure is left alone, for its FINISH ON-unit. A view laid past the variable or the array element that a pointer was made from is refused as not modelled; earlier versions said the real program would reach beyond the variable, which is not so for the elements of an array. A probe of BASED, CONTROLLED, ADDR, DEFINED, REFER and UNSPEC is now eight tests.
- Since v0.40: the preprocessor has labels, %GOTO (backwards, forwards and out of groups, not into one; 10000 jumps at most) and procedures: %name: PROCEDURE(...) RETURNS(FIXED or CHARACTER) with DECLARE, assignment, IF, iterative DO, GOTO and RETURN inside, used in the program text or in a preprocessor expression after %DECLARE name ENTRY or %ACTIVATE name. Not supported: the STATEMENT option, DO WHILE, preprocessor procedures calling built-ins other than SUBSTR, LENGTH and INDEX, and %INCLUDE inside a procedure. Not witnessed by a compiler.
- Since v0.41: coverage is measured. tests/test_coverage.rex calls every built-in name in the contents of IBM's Enterprise PL/I 5.3 Language Reference (400) and tries 49 statements. Built-ins: 102 run, 4 are known but no call ran (the four PLISRT sorts, which need files), 294 are not there. Statements: 34 run, 15 are refused. 'Runs' means a call is accepted, not that every form or value is right. The lists are in tests/coverage.txt. The same measurement found HBOUND, LBOUND, DIMENSION, ALLOCATION, MAXLENGTH and PLIRETC failing inside the interpreter on a wrong argument; they now refuse it.
- Since v0.42: ten built-ins added: BETWEEN, HEX, IAND, IEOR, INDEXR, INLIST, INOT, IOR, MAXVAL, MINVAL. They are written from the IBM 5.3 Language Reference and no compiler has witnessed them. HEX shows FIXED BINARY and POINTER values high byte first on every machine, as the manual says; on a low-byte-first machine it refuses FLOAT and VARYING, about which the manual is silent. IAND, IOR, IEOR and INOT take whole FIXED values only. INDEXR with a starting place inside an occurrence is refused. MAXVAL and MINVAL of FIXED BINARY(p) are 2**p - 1 and -(2**p) (the latter is my reading); of FLOAT they are refused. PL/I (F) and AS/400 refuse all ten.
- Since v0.43: REINIT, RESIGNAL and FLUSH. REINIT gives a whole level-1 variable its INITIAL values again (AUTOMATIC, STATIC, CONTROLLED; BASED and DEFINED are refused). RESIGNAL passes the condition to the next ON-unit, and to the implicit action when there is none. FLUSH has nothing to force out here and only looks at the file. From the IBM 5.3 Language Reference, not witnessed; PL/I (F) and AS/400 refuse all three.
- Since v0.44: a wrong-value fault is mended in the aligned flavours (zos, f, as400). Where a member or minor structure had padding in front of it, a BASED view, UNSPEC, HEX, STORAGE and record I/O of it took the padding as part of it: views and UNSPEC read the padding instead of the value, stores through them went astray, STORAGE counted it and a record written from a minor structure carried it. No refusal or note was given.
- Since v0.45: a BASED variable laid over one element or member may run on into what follows it in the same level-1 variable; it is read and written there, and a note (BEYOND_ELEMENT) says so. Before, it was refused. Still refused: running past the level-1 variable, DEFINED on an element, a first item that is a BIT, and a pointer into storage that is itself a view. Padding reached this way reads as zero bytes, as in a view of a whole structure; on a real machine its content is not promised.
- Since v0.46: a view, HEX or UNSPEC that takes in alignment padding is noted (PADDING_SEEN). A store that would put anything but zero bytes into padding is refused (PADDING_WRITTEN). Before, it was silently lost and read back as zeros.
- Since v0.47: DEFAULT ... VALUE(...) gives the precision of FIXED or FLOAT, and the length of CHARACTER or BIT, to names given none. Refused in the f and as400 flavours. NONE and DESCRIPTORS are still refused.
- Since v0.48: the built-in functions RANK, CHARVAL (BYTE) and CURRENTSIZE run. UNION and CELL are refused by name as not supported.
- Since v0.49: Y4DATE, Y4JULIAN and Y4YEAR widen a two-digit year by a window, as the manual works it out. A date that is not all digits is refused.
- Since v0.50: F(w,d,p) applies its scale factor and E(w,d,s) its significant digits; before, both were silently ignored. E input without a point takes d decimals (before, none). Extra values on A, B, X and the control items are refused.
- Since v0.51: a numeric picture with two types of sign, such as '+++9V.99DB', is refused; before, it was accepted.
- Since v0.52: VERIFY takes a starting place; DATETIME(pattern) applies the pattern (before, it was ignored); DATE, TIME and the other built-ins that take nothing refuse a value (before, DATE(1) gave a made-up date).
- Since v0.53: options that were accepted and then ignored are refused (an unknown word on `OPEN`, `GET ... COPY`, `PAGE`/`SKIP`/`LINE` with `STRING`); a value returned by the main procedure is noted as dropped.
- Since v0.54: `BIGENDIAN` or `LITTLEENDIAN` against the flavour's byte order was accepted and not applied, so the bytes were stored the other way round; it is now refused. `POSITION` without `DEFINED` is refused. `NONASSIGNABLE` is noted as not enforced.
- Since v0.55: a `BYVALUE` parameter was passed by reference, so a store into it changed the caller's variable; it now has its own value. `BYVALUE` in an `ENTRY` declaration or `OPTIONS` is refused.
- Since v0.56: an array or structure passed to a parameter declared with other bounds, member types or shape was passed as it was, the parameter's declaration ignored; it is now refused.
- Since v0.57: built-ins `SIZE`, `CURRENTSTORAGE`, `CSTG`, `TIMESTAMP`, `ONCONDCOND` and `EDIT`; refused in PL/I (F) and AS/400.
- Since v0.58: compound assignment `+= -= *= /= ||= &= |= **=` (not in PL/I (F) or AS/400; the exclusive-or form ^= is not done).
- Since v0.59: UNSIGNED FIXED BINARY (workstation, z/OS and AS/400 flavours; refused in f). Range 0 to 2**p - 1; storage 1 byte to precision 8, 2 to 16, 4 to 32, 8 above; a value out of range keeps its low bits, with the note SIZE_LOST. Arithmetic with it is done as the default RULES(IBM) does it, with a signed result. Refused: a scale factor, UNSIGNED results of IAND, IOR, IEOR and INOT, arithmetic on a precision that no signed number has. No compiler judged it. tests/programs/unsigned_binary.pli.
- Since v0.60: FETCH and RELEASE (workstation and z/OS; refused in f and as400). A fetched module is a separate source, looked for only among what you give: `--fetch NAME=FILE` or `--fetchlib FOLDER` (NAME.pli in that folder); nothing else on the computer is searched. TITLE and EXTERNAL('name') pick the module. CALL of a name that a FETCH or RELEASE statement gives loads it. STATIC storage is made anew each time a module is loaded. A module that is not there raises ERROR with ONCODE 9250. Every argument must be a variable with exactly the parameter's attributes, because separately compiled procedures convert nothing. A module's lines are counted from 10001, 20001 and so on (more for a program over 10000 lines); the note FETCHED says which. Refused: function references and entry values, SET, EXTERNAL data, FORMAT, DEFAULT, OPTIONS(MAIN) in a module, RELEASE inside one, arrays and structures as arguments. No compiler judged it. tests/programs/fetch_release.pli.
- Since v0.61: AREA and OFFSET (workstation and z/OS; refused in f and as400). ALLOCATE ... IN(area) and through an OFFSET(area), FREE ... IN, offset->variable, POINTER(o, a), OFFSET(p, a), EMPTY(), area = area with the offsets still right in the copy, the AREA condition (ONCODE 360 for ALLOCATE, 361 for assignment; an empty ON AREA; unit does not try again, any other unit is followed by another try). Sizes: the declared size, 1000 if none; an allocation takes its STORAGE rounded up to 8; this rounding follows the doubleword alignment of the manual and no compiler has judged where exactly AREA is raised. A freed place is used again only by an allocation of the same size; when an allocation does not fit at the end and freed places of other sizes exist, it is refused, because the chain of free storage is not modelled. Also refused: AREA(*), BASED or CONTROLLED areas, arrays of areas, areas in structures, areas in records, REFER inside an area (AVAILABLEAREA and ONAREA are there since v0.63). tests/programs/area_list.pli.
- Since v0.62: COMPLEX (workstation and z/OS; refused in f and as400): COMPLEX or CPLX with FIXED or FLOAT, imaginary constants (27I, 1.5E1I, 1011BI), + - * and FLOAT division by the formulas of the manual, ** with a whole FIXED exponent, = and ^=, COMPLEX, CPLX, REAL, IMAG, CONJG and ABS, REAL(x) = and IMAG(x) =, SUM and PROD, INITIAL, LIST and DATA output, GET LIST, conversion to and from CHARACTER. A COMPLEX value that becomes real gives the note IMAGINARY_LOST. Refused by name: division of FIXED by FIXED, because the manual does not give the precision of the steps; COMPLEX in records, STORAGE and UNSPEC; COMPLEX PICTURE; complex exponents; SQRT, EXP and the like of a complex value; REAL(x) = or IMAG(x) = before x has a value. FLOAT results are worked out in decimal, so the last digit can differ from the machine's. No compiler judged it. tests/programs/complex_numbers.pli.
- Corrected in v0.62: a string that holds a complex number ('38+27I') assigned to a real variable gives its real part, as the manual says; up to v0.61 it raised CONVERSION. EMPTY takes no argument; v0.61 took one and ignored it.
- Since v0.63, by the manual's text (workstation and z/OS): VALID (bad packed or picture data found without a condition), PLIFILL, PLIMOVE, PLIOVER, REPLACE, SQUEEZE, COLLAPSE, INARRAY, IFTHENELSE, COLLATE, UNALLOCATED, AVAILABLEAREA, ONAREA, MAINNAME, PROCEDURENAME (PROCNAME); COUNT(file) in f too. OPTIONAL parameters: * or nothing at the end of the list, asked for with OMITTED and PRESENT; use of an omitted one is refused. Refused by name: moves past the end of a variable; SQUEEZE and COLLAPSE from a position with characters to squeeze before it (the text and the examples of the manual differ); IFTHENELSE when the operand not chosen is an expression; UNALLOCATED of storage that ALLOCATE did not make; AVAILABLEAREA of an area with gaps. COUNT takes a COMPLEX item as one. SAMEKEY is still not there. No compiler judged it. tests/programs/business_builtins.pli.
- Since v0.64: PACKAGE (workstation and z/OS; refused in f and as400): one PACKAGE to a source, EXPORTS, declarations and DEFAULT outside the procedures, condition prefixes. What is declared there is STATIC unless it is BASED or CONTROLLED, and is made before the main procedure begins. A main procedure that EXPORTS does not name is run, with the note NOT_EXPORTED. Named constants: DCL name attributes VALUE(expression), of constants, earlier named constants and built-in functions; a call gets a copy; assignment, ADDR and DEFINED are refused (CONSTANT). Refused by name: RESERVES and RESERVED, a PACKAGE beside other procedures or as a fetched module, AUTOMATIC in a PACKAGE, a named constant as a precision. No compiler judged it; tests/programs/package_factorial.pli is the manual's own example.
- Corrected in v0.64: a name declared as data in the block where a procedure or label has that name is refused; before, the declaration was passed over in silence.
- Since v0.65: types of the program's own (workstation and z/OS; refused in f and as400). DEFINE ORDINAL, with VALUE, PRECISION, SIGNED and UNSIGNED; DEFINE ALIAS; XDEFINE; the attributes TYPE and ORDINAL; FIRST(:t:) and LAST(:t:); BINARYVALUE (BINVALUE), ORDINALNAME, ORDINALSUCC and ORDINALPRED. A type is known from its DEFINE to the end of its block. An ordinal is assigned to and compared with its own type only. INITIAL((*) value) fills all the elements that are left. The attribute PARAMETER (PARM). Refused by name: type names of several parts, the member after the last or before the first, STORAGE, UNSPEC and records of an ordinal (its bytes are not modelled), BINARYVALUE of a pointer, an ordinal in a DO with TO. No compiler judged it; tests/programs/ordinal_colours.pli is built on the manual's examples.
- Corrected in v0.65: an iteration factor below zero in INITIAL gives no value, as the manual says; before, it was a failure of the interpreter.
- Since v0.66: the format item C(F(...)), C(E(...)) or C(P'...') for COMPLEX values in PUT EDIT and GET EDIT: both parts by the one item, never with the letter I. A second item in C is refused, because the manual says both that it is ignored and that it decides the sign; so is C with a real value. Structures of named constants: DCL 1 LIMITS, 2 ROWS FIXED BIN VALUE(3), ...; every member at the end of a branch has VALUE, no arrays, no storage attributes. No compiler judged it.
- Corrected in v0.66: a field with the letter I, such as 12I, read by an F or E format item raises CONVERSION. From v0.62 to v0.65 it was taken as a complex number and its real part, 0, was stored, with the note IMAGINARY_LOST.
- Since v0.67: DEFINE STRUCTURE (STRUCT) and variables, arrays, members, BASED variables and parameters of such a TYPE, and VALUE(:t:). The type is strong: a structure goes only to its own type. Its members have no names of their own outside: the whole path is written, each name with its own subscripts, X(1).B(2). The INITIAL values of the type reach a variable only through VALUE(:t:), in INITIAL or in an assignment, as the manual says; a variable without it starts with no values. Lengths, bounds and INITIAL in a DEFINE are worked out once, where it stands. Refused by name: HANDLE, UNION, a structure without members, a procedure that returns such a structure, VALUE(:t:) when only some members have INITIAL (the manual sets the other bytes to zero), LIKE, BY NAME and data-directed output of one. Not checked: the manual's rule that the size is a multiple of the alignment. No compiler judged it. tests/programs/structure_types.pli.
- Since v0.78, characters as bytes and the flow of control, each against a model written apart from the interpreter. Characters: comparison of strings of any length, HIGH and LOW, UNSPEC both ways, RANK, BYTE, HEX, constants in hexadecimal, characters laid over binary and decimal numbers, in zos, f and on the workstation (27 programs of about 90 cases); all agreed without a change, and the table of code page 037 is the same as that of another implementation. Flow: random trees of DO in its forms, IF, SELECT, LEAVE, ITERATE, BEGIN and GO TO out of blocks, in zos (90 programs of 12 trees). New: UPTHRU and DOWNTHRU, for numbers and ordinals, refused in f and as400. New notes: `LOOP_WRAPS`, a control variable that goes past the end of its type and comes back at the other side, so that DO I = 1 TO 32767 with I FIXED BINARY(15) never ends; `SORT_BI_TEXT`, PLISRT with the form BI over characters in records that are not EBCDIC. tests/programs/sort_bi_text.pli, byte_model.pli, byte_model_zos.pli, byte_model_f.pli, flow_model.pli, flow_model_two.pli, do_order.pli.
- Corrected in v0.78: (1) DO worked out the limit and the step after the first value was stored; the manual says before. DO I = 1 TO I went to 1, and goes to the old value of I. The variable itself is also found once, before the loop, so that DO A(I) = ... stays with its element when I changes. (2) The preprocessor of zos and f compared characters in the order of ASCII, and its COLLATE gave that order: %IF 'A' < '1' is now true there. (3) TO or BY written twice, or TO together with REPEAT, was taken without a word and is refused. tests/programs/pre_order_zos.pli, do_two_ways.pli, upthru_f.pli.
- Since v0.77, stream input and output against the manual (chapters 12 and 13). Three models were written apart from the interpreter, in another language: PUT LIST, EDIT and DATA on PRINT and plain files (50 random programs, every line compared), the pages of a PRINT file with LINE, SKIP, PAGE and four kinds of ENDPAGE unit (24 programs, the text and LINENO compared), and GET EDIT, LIST and DATA (75 programs, every value compared). In the end all agreed. The page model was written by one who knew the code, so it is a weaker witness than the others. New: the format items L (the rest of the line) and V (the rest of the line, only looked at); A without a width on input, taken for L; R with a LABEL variable or a label with a subscript, R(W), R(CASE(I)); FORMAT statements in a fetched procedure. tests/programs/put_model.pli, put_model_two.pli, page_model.pli, get_model.pli, format_late.pli, line_items.pli.
- Corrected in v0.77, a fault of the earlier versions that gave wrong runs without a word: in the zos and f flavours HIGH(n) and constants such as 'F1'X were not bytes of EBCDIC, while comparison is in the order of EBCDIC. HIGH(4) was below '9999', so that a merge of files that ends on a high key could go wrong; 'F1'X was not the digit 1. Now HIGH(1) is 'FF'X and above every character, 'F1'X is '1', '40'X a blank, in the program and in list-directed input. tests/programs/high_keys_zos.pli, high_keys_f.pli.
- Corrected in v0.77, also silent: FORMAT labels were held for the whole program, so that of two procedures that each have F1: FORMAT(...) both used the last. Each now uses its own; an R item that names a FORMAT of another block is refused, as the manual has it.
- Corrected in v0.77, edit-directed transmission: (1) Widths and repeat counts of a format list were worked out before the first item moved. They are now worked out when the item is reached, so that GET EDIT(M, S)(F(2), A(M)) works; before, it was refused or used the old M. (2) An F field on input takes a number without exponent, an E field one with or without, and the letter E may be missing before a sign; 1E2 and 101B under F, 'A12' and a number with a blank inside raise CONVERSION with the codes 603 and 604 (F), 606 and 607 (E), 609 and 610 (B), the first of each for GET STRING. The codes are from my own knowledge, but that 604 is F with an exponent stands in the AS/400 manual, which the as400 flavour follows. A blank E field raises CONVERSION; it was 0. F(0) and E(0,0) assign nothing; they assigned 0. (3) PUT STRING into a string that is too short raises ERROR, code 1002; it was cut. COLUMN, SKIP, PAGE, LINE and L are refused in GET STRING and PUT STRING. GET STRING DATA with an unknown name raises ERROR, not NAME; its code 9 is a choice. (4) A(w) and B(w) that cut a value raise STRINGSIZE where it is enabled. (5) SKIP(0) on a file without PRINT is SKIP(1). (6) A negative width is refused in words; it stopped the interpreter. Three older tests used COLUMN with GET STRING and were changed to X; one expected output held a wrong character for 'C1F1'X. tests/programs/input_fields.pli, put_string_short.pli, column_in_string.pli, format_other_block.pli, format_negative.pli.
- Since v0.76, the built-in functions one by one against the manual's chapter 18. Two models were written apart from the interpreter, in another language: one of 23 mathematical functions (2,200 random cases to the precision of the argument), one of the string, date and arithmetic functions (2,100 random cases). In the end every case agreed. New: ERF, ERFC, GAMMA, LOGGAMMA; ATAN(x, y) and ATAND(x, y), the angle in all four quarters; TRIM(x, y, z) with the characters to take off at the left and at the right; TRANSLATE(x, y) without the third argument, which is then COLLATE(). GAMMA and LOGGAMMA, and a third argument of INDEX and VERIFY, are refused in the f flavour, from my own knowledge of (F). tests/programs/maths_model.pli, string_date_model.pli, trim_translate.pli.
- Corrected in v0.76: (1) MOD: with a negative second argument the result was negative, MOD(7, -3) gave -2; it is never negative, 1. MOD by zero gave the first argument; it raises ZERODIVIDE. Its FIXED result was wider than the manual's (min(N, p2-q2+max(q1,q2)), max(q1,q2)). (2) FIXED(x) without a precision kept the scale of a FIXED x; it is (15,0) for BINARY and (5,0) for DECIMAL, so FIXED(123.45) is 123. (3) REPEAT(x, n) with n below zero gave a null string; it is x. COPY with a negative number gave a null string and is now refused, `REFUSE ARGUMENTS`. REPEAT of a BINARY value gives bits. (4) A starting place outside the string in INDEX, INDEXR, SEARCH, SEARCHR, VERIFY and VERIFYR raises STRINGRANGE where it is enabled, and the result is 0; INDEX answered 0 in silence. Disabled, it is refused. (5) ONCODE of the mathematical functions tells the precision: 1500, 1501, 1502 for SQRT of a short, long and extended argument, and so on; before, the code of the short one always. These codes are from my own knowledge, the manual does not list them; as400 has its 1201 for all. Four expected outputs of older tests held the old MOD and were made again. Left as it was, because the manual says two things or none: FLOAT(x) without a precision has the precision of x; REM has that of a subtraction. tests/programs/mod_rem.pli, maths_codes.pli, search_range.pli, copy_negative.pli.
- Since v0.75, the preprocessor by the manual's chapter 20: INITIAL, SCAN, RESCAN and NOSCAN on %DECLARE and %ACTIVATE; %DO with WHILE, UNTIL, REPEAT, FOREVER and SKIP; %LEAVE and %ITERATE; %NOTE; %XINCLUDE; %CALL; procedures with the STATEMENT option, called by NAME(a) KEY(b);, and procedures that give their text by ANSWER; arguments fewer or more than the parameters, and PARMSET; the built-in functions COLLATE COMMENT COMPILEDATE COMPILETIME COPY COUNTER INDEX LENGTH LOWERCASE MACNAME MAX MIN QUOTE REPEAT SUBSTR SYSPARM SYSTEM TRANSLATE TRIM UPPERCASE VERIFY, which %DECLARE name BUILTIN also makes active in the program text. SYSPARM is the null string and SYSTEM is MVS here. In flavour f what the first macro processor does not have is refused: INITIAL, %NOTE, %XINCLUDE, ANSWER, STATEMENT, %LEAVE, %ITERATE and the DO forms other than TO and BY.
- Corrected in v0.75, the preprocessor: (1) a number that becomes characters has 8 places, as in PL/I: 'X' || 1 is 'X       1', and %A = N gives '       7' (use TRIM); before, the blanks were missing, and a program that needs TRIM ran without it. (2) INITIAL on %DECLARE was taken for a name and its value lost. (3) NORESCAN was read past. (4) %NOTE was dropped: now its text is a note PREPROCESSOR_NOTE, and with the code 12 or more it ends the compilation. (5) After %DO I = 1 TO 3 the variable is 4, not 3. (6) Strings are compared with blanks at the end made equal, and a number has at most 5 digits; a null string counts as 0.
- Corrected in v0.75, built-in functions of arrays: SUM of FIXED has the most digits there are, (15,q) or (31,q), and PROD of whole numbers too, as the manual says, so that they print wider, and SUM(x) / 4 of a sum with two decimals keeps two decimals (34.74 / 4 is 8.68); before, each addition made the result one digit wider. PROD of numbers with a fraction is FLOAT. STRING of bit strings is a bit string. New: POLY.
- Since v0.74: the whole PICTURE language of the manual's chapter 14. New are Y (a zero shown as a blank), the apostrophe as an insertion character, the scaling factor F(n), floating-point pictures with E and K, and currency symbols of one's own, <DM>9.999,V99. The 94 examples that the manual gives in its tables 50 to 57 and its text are the test picture_examples, and all agree. One row of table 52, 9'999'999.V89, is left out: 8 is no picture character there, a misprint. A model of picture editing and of the F and E items was written apart from the interpreter, in another language; 3400 random cases in zos and f agree with it, 200 of them in the test picture_model.
- Corrected in v0.74: (1) B in a picture of asterisks or of suppressed zeros is always a blank; a zero under **B**B** showed asterisks there. (2) A zero under a picture whose digit places are all drifting characters, $$$ or SSS, is blank; before, without a V, it showed the symbol. (3) An insertion character before the first digit place stays, where it was suppressed. (4) The digits 0 to 9 are read as positive under T and I, as the manual says; before, T took them for bad data and I for a negative number. What I writes for a negative number is a plain digit, so the sign is lost, with the note SIGN_LOST. (5) A negative value whose fraction is cut off to zero keeps its sign in a signed picture, -0 (workstation and z/OS).
- Since v0.74, loops, labels, ENTRY, arguments, RETURNS, SELECT and edit-directed input probed with answers worked out by hand first: no fault found (tests do_forms, labels_entries_arguments, get_edit_items).
- Corrected in v0.73, expressions and conversions against the manual. A model of its tables 25 and 28 (precision and scale of + - * / for FIXED and FLOAT, DECIMAL and BINARY) and of the character forms was written apart from the interpreter, in another language, and 1050 random operations were compared: every one agreed, after the first two changes below. One of these programs is the test arithmetic_model. (1) A FIXED value whose scale factor is below 0 or above its precision has the form of the manual, -3279F+3, in PUT LIST and wherever it becomes characters; before, the number was written out. (2) The concatenation of two values that are each a bit string or BINARY gives bits, as with RULES(IBM), the default: I || J of two FIXED BINARY(15) is 30 bits. With any other operand it gives characters, as before. as400 is unchanged. The manual says "either operand" and its own example '101'B || 'aa/BB' gives characters; the example is followed. (3) FLOAT ** FIXED(p,0) has the base and precision of the FLOAT operand, so X**I with a BINARY I no longer turns a DECIMAL X into BINARY with one digit more. FIXED ** FIXED with a result too long for FIXED has the greater precision of the two in zos and on the workstation; f keeps what its witness showed. (4) A FLOAT value of one digit fills p + 6 places in every flavour. (5) List-directed and data-directed input hold constants: an unquoted number that goes into CHARACTER has the form of a number, 12 gives '   12', and an unquoted word raises CONVERSION, code 612; before, both went in as they stood. The suffixes X, BX and B4 are known. The exponent of FLOAT is written with two digits; the manual says that it is two or four by the compiler option DEFAULT(E), and two is the choice here.
- Since v0.73: the exclusive or, A ^ B with the not sign between two operands (workstation and z/OS; refused in f and as400).
- Corrected in v0.72, declarations against the manual. (1) INITIAL((2)'AB') of an array gave 'AB' to two elements. One factor before a string repeats the string: it is the one value 'ABAB'; 'AB' twice is written (2)(1)'AB' or (2)('AB'). The older test init_spread was written with the wrong belief and is corrected; its expected output is the same. (2) Attributes that contradict one another were taken without a word, the last or the stronger one winning. They are refused now: FIXED FLOAT, BINARY DECIMAL, CHARACTER FIXED, PICTURE with a data attribute, two storage classes, ALIGNED UNALIGNED, DEFINED with INITIAL, an attribute twice such as INITIAL, and a factored attribute against that of one name, as in (A CHAR(3), B) FIXED. (3) DEFAULT completes what is missing: with DEFAULT RANGE(*) FIXED, DCL X BINARY is FIXED BINARY, where before the statement served only names with no data attribute at all. VARYING, ALIGNED, STATIC and the other storage classes, EXTERNAL and INITIAL are taken from it too, not for parameters. It holds for its block and the blocks inside; a rule of an inner block takes the place of those outside for the names it covers. Several RANGE parts after one DEFAULT are read. (4) DEFAULT is refused in f and as400: it came with the compilers after (F), as I know the language; the AS/400 manual has no such statement. (5) EXTERNAL: two declarations of one name with different attributes shared one variable and converted; they are refused. Structures may differ in the names of their members, and each declaration now uses its own names. CONTROLLED EXTERNAL is one stack of generations for all procedures; before, each declaration had its own. (6) LENGTH of a string that is not VARYING no longer asks for a value in it. (7) An unknown word after BEGIN is refused.
- Corrected in v0.71, the conditions one by one against the manual. (1) A condition prefix on DO, IF, SELECT and the like reached the statements inside the group; it now covers only the expressions of its own statement, as the manual says, so (SIZE): DO; ... END; does not check the assignments in it. On BEGIN and PROCEDURE it covers the whole block, as before. (2) An ON ANYCONDITION unit was looked for only after every block had been searched for a unit of the condition itself; now each block is searched for both before the next outer one. (3) An ON-unit was not entered again while it ran, and an outer unit was taken instead. It now is entered again, as in the real program. A unit that raises its own condition for ever is refused at 60 deep (ON_UNIT_LOOP); ON ERROR SYSTEM at its head prevents it. (4) In zos and on the workstation a ZERODIVIDE, OVERFLOW, INVALIDOP or SUBSCRIPTRANGE unit that comes back raises ERROR, as the 5.3 manual says; before, the target was marked as undefined. Flavour f keeps the older way. (5) GET EDIT that meets the end of the file inside a data item or an X item raises ERROR, code 1018, not ENDFILE. (6) GET DATA: a subscript outside its bounds, a wrong number of subscripts, the name of a whole array or structure, a name that is not fully qualified, a member that the data list does not name, and a field that is not NAME = value raise NAME, and the rest is read on; before, some ended the run, and a value such as B+1 was worked out as an expression. The data of the older test getdata had a name that was not fully qualified; it is corrected. (7) Codes: 1009 for a statement that conflicts with its file (was 1002), 1007 for REWRITE or DELETE without a READ before it (was 1014), both from the AS/400 manual, Appendix D; 362 for SIGNAL AREA, as remembered from the older books.
- Since v0.71: the built-in function DATAFIELD.
- Corrected in v0.70, faults of OPEN and of files, found by going through the source for options that were read and then not used. (1) The TITLE of an OPEN stayed with the file after CLOSE, so a later OPEN without TITLE wrote to or read from the earlier data set. It now ends at the CLOSE. (2) An ON UNDEFINEDFILE unit that came back ended the run with a refusal. The program now goes on after the OPEN, as the manual says; when a GET, PUT or record statement opened the file, the statement goes on if the unit opened the file, and otherwise ERROR is raised, code 1016. An OPEN of several files tries them all before it raises the condition for any. (3) A file that is not there has code 84, not 82. (4) UPDATE, SEQUENTIAL, DIRECT, KEYED, BUFFERED and UNBUFFERED imply RECORD on OPEN. (5) Attributes that contradict one another, on DECLARE and OPEN together, raise UNDEFINEDFILE, code 81. Before, INPUT, OUTPUT and UPDATE on OPEN quietly took the place of the declared one. Five older test programs did that; their declarations are corrected and their expected output is the same. (6) KEY, KEYFROM or KEYTO on a file that is not KEYED, and a record statement without a key on a DIRECT file, raise ERROR. (7) The record length in ENVIRONMENT is the line size of a STREAM OUTPUT file; a PRINT file keeps one byte of it for the carriage control. LINESIZE on OPEN goes before it. (8) A word in a condition prefix that is no condition is refused; before, a misspelt (SUBSRG): switched on nothing, without a word. (9) Refused now, passed over before: LINESIZE, PAGESIZE, TITLE and attributes on CLOSE; ENVIRONMENT on OPEN; LINESIZE for a file that is not STREAM OUTPUT and PAGESIZE for one that is not PRINT; BKWD, ASCII, BUFOFF, TP and COBOL in ENVIRONMENT; IEEE for FLOAT in zos and HEXADEC for FLOAT on the workstation. Codes 81, 84 and 1016 are from the AS/400 PL/I manual, Appendix D.
- Since v0.70: BIT VARYING strings as records: whole bytes, the bits from the left; the length read back is a multiple of 8 unless the file has SCALARVARYING, whose prefix counts bits. Not in as400.
- Corrected in v0.69, two record faults that gave wrong files without a word. (1) A VARYING string written by itself (WRITE or REWRITE FROM a scalar CHARACTER VARYING) went out with its two-byte length prefix and padded to its maximum; it now goes out at its current length with no prefix, and with the prefix and the current length when the file has ENVIRONMENT(SCALARVARYING). READ INTO such a string takes its length from the record, and a record longer than the string raises RECORD. LOCATE of one without SCALARVARYING is refused. Structures that hold VARYING members keep their prefixes and full size, as before; AS/400 is unchanged. (2) The record length in ENVIRONMENT was read past. F RECSIZE(80), F(80), F(800,80), FB, V RECSIZE(84), V(84), V(804,84), VB and U are now kept to (in V the four control bytes are not data): a record written too long raises RECORD, code 22, and is cut on normal return; one too short for an F file raises RECORD, code 21, and is filled with blanks with the note RECORD_FILLED, since the real bytes are undefined. A length that is a name is not checked, and the note RECSIZE_UNKNOWN says so. Codes 21 and 22, and RECORD for a short F record on output, are from the older compilers' books as remembered, not from the 5.3 Language Reference, which gives only the range 20-24; no compiler has witnessed them. Files a host holds record by record keep the host's own lengths.
- Since v0.69: READ FILE(f) IGNORE(n), READ FILE(f) alone, and REWRITE FILE(f) without FROM, which puts back the record as READ SET left it in storage and changes nothing after READ INTO. A store into a record found by READ SET now reaches it when the structure has padding or a bad field (it was lost before, silently). Not in as400.
- Since v0.69, five more whole programs of the old kind, answers by hand first, in zos and f: a keyed stock inquiry with ON KEY and bad cards, an invoice tape of several record types with overpunched signs, address labels, a table built by LOCATE and STRING, and a mix of idioms. All five gave the hand answers; no fault was found by them. The two record faults above were found by reading the source for options accepted and then not used.
- Since v0.68, from four whole programs written as those of the 1970s are (master-file update, sales report with control breaks, payroll with tables, sort and loan schedule), with the answers worked out by hand first. FOUR FAULTS FOUND AND MENDED, all there for many versions. (1) `OPEN FILE(SYSPRINT) PAGESIZE(n) LINESIZE(n)` was accepted and ignored, so a report never came to its second page before line 61. CLOSE of SYSPRINT was ignored too; now it begins again on a new page. An OPEN after the first PUT has no effect, as the manual says, and gives the note OPEN_IGNORED. (2) WRITE of a record that holds a field with bad data raised CONVERSION and ended the program; the bytes now go out as they are, so a bad record can be copied to an error file. (3) In zos and f, a bad PICTURE field read from a record showed as other characters through a DEFINED or BASED view, and ONSOURCE after such a view likewise. (4) ENDPAGE: what is left of the SKIP or LINE that raised it is ignored; an item that runs over the end of the page is written after the ON-unit; LINE(n) for a line already passed raises ENDPAGE and goes to line 1 of the new page, not to line n. The expected output of put_line_column_format.pli changed for this. Also: the note PICTURE_POINT for a P format item with a point and no V; no false BUILTIN_NOT_DECLARED for a function that the same block declares further on. tests/programs/old_*.pli, bad_record_copied.pli, page_rules.pli.
- Open question: the manual says that a SKIP or SKIP(1) that is the first thing after a file is opened stays on line 1. Here it goes to line 2, as it has since v0.1, so a page has one line less than it should when a program begins with PUT SKIP. A run on the real PL/I (F) has been asked for.
- BIT VARYING, and FLOAT of extended precision outside the zos flavour, have no byte model: a view over them is `REFUSE OVERLAY`.
- Bit strings as bytes, since v0.19: BIT of fixed length has a byte model in every flavour, in records, under views, in UNSPEC and in STORAGE. Bit strings that follow one another share bytes: eight BIT(1) flags are one byte, DCL SW(16) BIT(1) is two. The mapping of structures is worked out in bits by the rule of the IBM manuals (members taken in pairs from the left, the unit before moved up to the next boundary). Two things follow from it. A run of bits that does not fill its byte, with a byte-aligned member after it, is filled up with unused bits behind it: A CHAR(1), F BIT(3), C CHAR(1) has F in the high bits of the second byte. But bits that stand first in a structure, major or minor, lie against the member that follows them: F BIT(3), C CHAR(1) has F in the low three bits of the first byte, and K BIT(1), N FIXED BINARY(31) has K in the last bit before the word. Old programs fill their flags up to eight with a spare member; then there is no difference. ALIGNED, written for the bit string or for a structure it is in, puts it on a byte. UNSPEC of a bit string is its own bits. BIT VARYING has no byte model. A limit: when one bit string of a shared byte has no value yet, a store through a view over that byte leaves its neighbours in that byte without a value too. No compiler judged this version; the witness order PLW9 asks PL/I (F) for it. tests/programs/bit_bytes_zos.pli and bit_bytes_ws.pli.

## Whole arrays and structures (new in v0.8)

| What | How it runs |
|---|---|
| `VALUE = PRICE * QTY;` | array expressions in an assignment, element by element in order; single values are used for every element. Arrays in one expression need the same number of elements, or the run is `REFUSE AGGREGATE`. As on the machine, `N = N * N(1);` changes N(1) first and the other elements see its new value. |
| `LINE = RECORD, BY NAME;` | members of the same name are assigned, at every level; the others stay as they are. |
| `STRING(S) = text;` | the characters go to the CHARACTER and PICTURE members one after another. |
| `L: FORMAT(A(6), F(8,2));` and `R(L)` | a format list with a label, used from PUT EDIT and GET EDIT. |
| `GET DATA;` and `GET DATA(A, B);` | `NAME = value` items to the semicolon, parted by commas or blanks; subscripts and qualified names are taken; a name the statement cannot take raises NAME and the rest is read on. |
| `INITIAL((3)(1)'AB')` | a string repetition factor after an iteration factor. |

The AS/400 flavour has BY NAME (manual p. 13-3) and READ with SET, and whole arrays and structures can be
assigned. Since v0.11 it refuses, each with its page of the manual: an array or structure as the operand of
an operator (p. 9-4), the FORMAT, ENTRY and LOCATE statements (p. B-2), a label with a subscript and a second
label on one statement (p. B-4), RECORD, STREAM, KEYED, DIRECT, SEQUENTIAL and PRINT on OPEN (p. B-3), STRING
as a target, ANY and ALL (Appendix B), subscripts that do not stand to the right of the whole qualified name
(`A(2).X`; write `A.X(2)`), a member of an array of structures without its subscripts, and cross-sections
(p. 5-5, 5-6).

## The old shapes (new in v0.9)

| What | How it runs |
|---|---|
| `GO TO HANDLE(KIND);` with `HANDLE(1):`, `HANDLE(2):` | labels with a subscript, the CASE statement of programs written before SELECT. A value with no label is `REFUSE GOTO`: the real program jumps wherever the table points. |
| `POP: ENTRY RETURNS(FIXED BINARY(15));` | a second way into a procedure, with its own parameters and RETURNS. The run begins after the ENTRY statement; control that comes to one passes it. |
| `SALES(2,*)`, `SUM(SALES(*,3))`, `SALES(*,4) = 0;` | cross-sections: a row or a column as an array. The elements are those of the array, not copies. |
| `ITEM.PRICE = 2.50;`, `SUM(ITEM.PRICE * ON_HAND)` (v0.10) | a member of an array of structures without subscripts is the array of that member. |
| `PUT LIST(A + 1);`, `IF ANY(A > 35)`, `ALL(...)` (v0.10) | array expressions anywhere, not only in an assignment; ANY and ALL. |
| `LOCATE REC FILE(F);` (v0.11) | locate mode for output: storage for the record is made and the pointer set; the record is written at the next LOCATE or WRITE on the file, or when it is closed. A member never set is `REFUSE UNINITIALIZED` at that point: the real file gets what lay in the buffer. |
| `CHANGE = THIS_YEAR - LAST_YEAR;` (v0.11) | structure expressions in an assignment, member by member; the structures need the same number of single members. |
| `READ FILE(F) SET(P);` | locate mode for input. The pointer addresses the record as it was read; BASED structures laid over it see its bytes, also two layouts told apart by the first byte. A structure longer than the record is `REFUSE OVERLAY`. |

## The hooks for a host system (new in v0.2)

Asked for by AlchemyOS4 (lane as400-platform, REQ-00016445), so that PL/I can be a language of that system.
Tested in `tests/test_host.rex`.

| Hook | What it does |
|---|---|
| `r = e~check(source)` | parses and asks the flavour, runs nothing. `outcome` is `CHECKED` or `REFUSE` (`code`, `line`, `what`) as `run` gives it. `main`, `parameters`, `procedures`, `files` and `externals` are told. |
| `e~run(source, input, args)` | `args` is an array of text, one for each parameter of the main procedure. Each is converted to the declared type of its parameter (`CHAR(*)` takes its length). `r["args"]` gives them back as text after the run. |
| `e~commander = obj` | `CALL X(a, b)` where X is not in the source sends `obj~callProgram("X", values)`. `values` is an array of text; what the host changes in it is stored back into arguments that are variables. Answer `.true` when the program ran, `.false` when there is none (then REFUSE UNKNOWN). |
| `e~fileHost = obj` | at OPEN (also the implied one) `obj~open(name, title, mode, kind)` answers the records (an array, or text) or `.nil` for UNDEFINEDFILE; for OUTPUT anything but `.nil` allows it. At CLOSE, and for files still open at the end, `obj~close(name, title, mode, kind, data, ended)`: `data` is what was written (`.nil` for input), `ended` is `""` at a CLOSE statement and the outcome at the end. With a file host `e~datasets` is not asked. |
| CLOSE and OPEN again | a file that was written and closed can be opened for INPUT and read, with or without a file host. Attributes given on OPEN hold for that opening only. |
| `e~dialect~ebcdicRecords = .true` | on the z/OS flavour, CHARACTER and PICTURE fields of a record are code page 037 bytes, as packed and binary fields already were the bytes of the machine. Inside the program strings stay as they are. |
| source as an array | `run` and `check` take an array of lines as well as text. |

### Keyed and UPDATE files (new in v0.3)

`READ FILE(f) INTO(v) KEY(k)`, `READ ... KEYTO(k)`, `WRITE FILE(f) FROM(v) KEYFROM(k)`, `REWRITE FILE(f) FROM(v) [KEY(k)]`,
`DELETE FILE(f) [KEY(k)]`, the attributes KEYED, DIRECT, SEQUENTIAL and UPDATE, the KEY condition (ONCODE 51 no such
key, 52 key there already) and ONKEY. The KEY ON-unit may come to its end: the program goes on after the statement.
REWRITE and DELETE without KEY mean the record read last. An UPDATE file is handed back whole at CLOSE.

Two ways to hold the file:

| Way | How |
|---|---|
| The engine holds the records | as for any file (`e~datasets`, or `fileHost~open` answers an array). Say where the key lies: `e~keyed(name, start, length)`. New records are filed in key order, in the order of characters of the flavour. |
| The host holds the records | `fileHost~open` answers the text `RECORD-AT-A-TIME`. Then each statement is one message: `readKey(name, key)` and `readNext(name)` answer a record or `.nil`; `write(name, record, key)`, `rewrite(name, record, key)` and `delete(name, key)` answer `.true` or `.false`. `key` is `.nil` where the statement has none (the record read last is meant; the host keeps that place). Keys and records are bytes as they lie in the file, EBCDIC with `ebcdicRecords`. So the host's locks and commitment control see every operation. `close` gets no data. Sequential files can be held this way too. |

### More for the host (new in v0.7, asked in REQ-00016593 and REQ-00016543)

| What | How |
|---|---|
| Zoned fields with a sign | `PICTURE '99R'`: the last digit carries the sign when the value is negative (`}` and J to R for 0 to 9), and is a plain digit otherwise. -12 is the bytes F0F1D2 in an EBCDIC record; +12 is written F0F1F2. `T` (sign always: `{` and A to I, or `}` and J to R) and `I` (sign when not negative) are there too. Reading is strict: for `R` a last byte C1 is no value and raises CONVERSION. |
| KEY at a READ without KEY | `readNext` may answer the text `KEY`: the engine raises KEY with ONCODE 51 (the next record has another key, as with POSITION(NXTEQL)). |
| What the file is | if the file host has a method `describe`, the engine sends `describe(name, title, attributes, environment)` before `open`: the attributes in force (as `RECORD INPUT SEQUENTIAL KEYED`) and the text inside ENVIRONMENT(...). On the AS/400 the ENVIRONMENT option, not KEYED, says the order of a sequential read: CONSECUTIVE, the default, is arrival sequence; INDEXED is by key (manual p. 7-2). |
| A called program that fails | `callProgram` may answer the text `ESCAPE` and a message: the engine raises ERROR with ONCODE 9000, the code of a function check (manual p. D-10). |

Not taken yet: function references to programs of the host, and keys that are not part of the record
(REGIONAL files, relative record numbers).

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
  GO TO (also by label variable, by label subscript, and out of blocks), CALL, RETURN, STOP, EXIT, ALLOCATE,
  FREE, DISPLAY, ON, SIGNAL, REVERT, ENTRY, FORMAT, LOCATE, DELAY (passed over). Whole arrays and structures
  in expressions, BY NAME.
- **Conditions**: ZERODIVIDE, FIXEDOVERFLOW, OVERFLOW, SIZE, CONVERSION, STRINGRANGE, STRINGSIZE,
  SUBSCRIPTRANGE, ENDFILE, ENDPAGE, UNDEFINEDFILE, RECORD, ERROR, FINISH, CONDITION(name), ANYCONDITION;
  condition prefixes; ONCODE, ONLOC, ONSOURCE, ONCHAR, ONFILE; ONSOURCE and ONCHAR as targets, so a
  CONVERSION can be put right and tried again.
- **Stream I/O**: PUT and GET in LIST, EDIT and DATA form, the FORMAT statement, SKIP PAGE LINE, format items
  A B E F P X SKIP COLUMN PAGE LINE with iteration factors, repetitive data lists, STRING option,
  FILE option, tab stops and pages of a PRINT file.
- **Record I/O**: READ INTO and WRITE FROM in order, and by key with REWRITE and DELETE on UPDATE files.
  A record is the bytes of the variable: CHARACTER, PICTURE, packed FIXED DECIMAL and FIXED BINARY in the
  byte order of the flavour.
- **Built-in functions**: the list is `PlBuiltins~builtinNames` (about ninety), and the sort: PLISRTA to PLISRTD.
- **Not there, refused in words**: arrays, %SELECT and joining names by %; in the preprocessor, tasking (TASK, EVENT, WAIT),
  iSUB, UNION, HANDLE and NEW, GRAPHIC and WIDECHAR. (Brought up to date in v0.64 to v0.67:
  it still named COMPLEX, AREA, FETCH and PACKAGE, which came with v0.60 to v0.64.)

## What it says that a compiler does not

Refusals (the program stops, with code, line and words): `SUBSCRIPT` (outside the bounds with SUBSCRIPTRANGE
off), `STRING_RANGE`, `UNINITIALIZED`, `USE_AFTER_FREE`, `NULL_POINTER`, `OVERLAY`, `UNDEFINED` (an ON-unit that comes back to the point of an arithmetic fault in a statement that is not an assignment; in an assignment the program goes on, the target is marked as having no value, and the note `UNDEFINED_VALUE` says so (since v0.17 also when the fault is found while the value is stored, as SIZE is); a fault with its condition disabled), `CONSTANT` (a named constant is assigned to), `STEP_LIMIT`, `DEPTH`.

Notes (the program goes on): `SIZE_LOST`, `STRING_CUT`, `BIT_FROM_NUMBER` (`FLAG = 1;` gives `'0'B`),
`DUMMY_ARGUMENT` (what the procedure stores is lost), `IMPLICIT_DECLARATION`, `SCALE_DEFAULTED`,
`DECIMAL_AS_BINARY` (`I * 0.1` is `I * 0.0625`), `FRACTION_LOST` (`'1.5' + 1` is 2), `SIGN_LOST`,
`LEAVE_PLAIN_GROUP`, `LOOP_WRAPS`, `SORT_BI_TEXT`, `PICTURE_POINT`, `RECORD_SHORT`, `FIELD_TOO_SMALL`, `VALUE_DROPPED`, `RETURNS_MISSING`,
`NOT_FREED`, `CONDITION_NO_UNIT`, `BUILTIN_NOT_DECLARED`, `NO_MAIN`.

## Flavours

A flavour is an object of a class made from `PlDialect` (src/PlDialect.cls): `e~dialect = .PlDialectF~new`.

| Flavour | Class | What it changes |
|---|---|---|
| workstation (where nothing is given) | `PlDialect` | Enterprise PL/I rules, ASCII order, least byte first |
| enterprise-zos | `PlDialectEnterpriseZos` | EBCDIC order (code page 037), greatest byte first, hexadecimal float range |
| f | `PlDialectF` | as z/OS, and SELECT, LEAVE, ITERATE, UNTIL, REPEAT and DO FOREVER are refused: PL/I (F) has not got them |

| as400 | `PlDialectAs400` | AS/400 PL/I of 1988, written from the manual SC09-1156-00: see below |

`maxFixedDec` (15) may be set to 31, as LIMITS(FIXEDDEC(31)) does.

### The AS/400 flavour (new in v0.5)

Written from "AS/400 Languages: PL/I User's Guide and Reference", SC09-1156-00, June 1988, which Tom Dyer
supplied. AS/400 PL/I is the General-Purpose Subset (ANSI X3.74-1981) with restrictions and extensions.
Each rule in `src/PlDialect.cls` has its page of the manual beside it. No AS/400 compiler judged it.

What the flavour does:

- Every name must be declared; only built-in functions are known without it (REFUSE UNDECLARED). An arithmetic
  variable needs a base or a scale; the defaults are BINARY and FIXED, and the precisions (15), (5,0), FLOAT
  BINARY (24) and FLOAT DECIMAL (7). FIXED BINARY has no scale factor and takes 16 or 32 bits.
- Only ENDFILE, ENDPAGE, ERROR, KEY, TRANSMIT and UNDEFINEDFILE can be written in ON and SIGNAL. A division by
  zero, a conversion or an overflow raises ERROR: write ON ERROR and ask ONCODE (320, 612, 310). No REVERT, no
  condition prefixes.
- A value too large for its target raises fixedoverflow (ONCODE 310) and so ERROR; it is not cut silently.
- Only edit-directed stream transmission: PUT LIST, PUT DATA, GET LIST, the STRING option and the P format item
  are refused. No DISPLAY.
- Lower bounds are 1; bounds and lengths are a constant or one variable; no CONTROLLED, no VARYING bit strings,
  no file variables.
- A comparison needs both sides arithmetic, or both character, or both bit; & and | need bit strings; a decimal
  value with a fraction cannot meet a binary one; FIXED BINARY division gives an integer.
- The built-in functions are those of Appendix B: no BOOL, CEIL, FLOOR, STRING, TRIM and so on; MAX and MIN take
  two arguments. ACOS, ASIN, ATANH, COSH, SINH, TANH and DIMENSION were added to the engine for it.
- ONCODE is 71 at an end of file, 91 at an end of page, 84 for a file that is not found; a record shorter than
  its variable raises the record condition (22).
- Records are EBCDIC (code page 037), greatest byte first; characters are compared in EBCDIC order.
- `OPTIONS(...)` on READ, WRITE, REWRITE and DELETE (KEYSEARCH, POSITION, RECORD and the rest) is kept as text
  and handed to a file host that holds the file one record at a time, as the last argument of its message.
  CALL PLICOMMIT and CALL PLIROLLBACK go to the commander like any program of the host.

Read in the manual and not enforced yet: no nested factoring in DECLARE, no interleaved subscripts, the limits
on INITIAL, the options of OPEN, the 512-character limit of constants, the 15 levels and 32 767 bytes of a
structure. Not there: the built-in functions SAMEKEY, STORAGE, UNSPEC and PLISHUTDN, the subroutines
PLIIOFDB, PLIOPNFDB and PLIRCVMSG, ENVIRONMENT options, %INCLUDE of record formats from DDS, display files.
The precision of FIXED BINARY division could not be read in the scan of figure 9-2; 31 is used.

## Tests

```
bash run_tests.sh
```

runs the estate pitfall lint (Boston Crab, found through ALCHEMY_REPO_ROOT), the bench `tests/run_tests.rex` (395 programs in tests/programs, each with its expected
output) `tests/test_doors.rex`, `tests/test_host.rex` and `tests/test_bench.rex`. Every test prints a progress line. `rexx tests/run_tests.rex NAME`
runs one; `--bless` writes the expected outputs anew.

## Limits, said plainly

- **One compiler has judged eight programs.** PL/I (F), on AlchemyOS3xx (the estate's IBM 4361 emulator, lane
  ibm-4361-emulator) and again on an untouched TK5 under Hercules, with the same 79 lines from both
  (REQ-00016489, REQ-00016563, REQ-00016583). The programs are `tests/programs/w_*.pli`; under the `f` flavour
  the engine prints what the compiler printed, for arithmetic and precision, strings and bits, conditions,
  PICTURE editing and stream output in LIST, EDIT and DATA form. Mended for it: ONCODE, LENGTH and INDEX are
  FIXED BINARY(15) in that flavour; ROUND keeps the scale of its argument there; a float of precision 1 has
  its own form; `2**10` is a float of precision 1 in every flavour (it prints 1E+03); FINISH is raised when
  the main procedure ends, while its ON-units stand; after an ON ZERODIVIDE unit the program goes on.
  Two differences are left on purpose. The compiler prints a line `IHE500I SUBSCRIPTRANGE AT OFFSET ...`
  before the ERROR ON-unit runs; the engine prints no system messages. After the ON ZERODIVIDE unit comes
  back, the compiler leaves 1 in the target, which the language does not promise; the engine refuses the use.
  The flavours zos and as400 and every program outside those eight are worked out from the language rules
  and the manuals, not compared with a compiler. Record files and stream input beyond one program are not
  witnessed.
- Floating point is decimal: a value is kept to 7, 16 or 33 decimal digits (short, long, extended) and printed
  to its declared precision. The last-digit behaviour of hexadecimal and IEEE binary floats is not modelled.
- DEFINED, UNSPEC and views through a pointer (v0.6) are made new at each reference and written back at each
  store. A view passed as an argument is a copy of that moment: the procedure's stores reach the storage
  beneath, a change of that storage by another name does not reach the argument. Watching and stop-on-change
  see a store to the name used, not to the other names of the same bytes. iSUB and string overlay of BIT are
  not there.
- Alignment (v0.14): in the zos and f flavours FIXED BINARY members of a structure stand on halfword (up to 15
  digits) or fullword boundaries, by the mapping rule of the IBM compilers: the members before are moved up
  to the boundary, so padding appears only where both cannot be had. `UNALIGNED` on the structure or a member
  takes it away. Records, UNSPEC, DEFINED and BASED views all see the padding. No compiler has judged these
  layouts yet, but the rule is the one IBM prints in the AS/400 manual (SC09-1156, p. 5-12 and 5-13), and the
  example there, an array of ten structures of 78 bytes, comes out the same (`tests/programs/as400_mapping.pli`).
  Since v0.15 the as400 flavour has the same alignment, from its figure 5-1; the fields of a DDS record
  format are declared UNALIGNED (p. 8-77) and have none. The workstation flavour has no padding.
- Floating point as bytes (v0.16): FLOAT of short and long precision has its bytes in records, in UNSPEC and
  under DEFINED and BASED views. The zos and f flavours use the hexadecimal form of System/360 (1 is
  X'41100000', -118.625 is X'C276A00000000000'), the others IEEE 754 in the byte order of the flavour. A value
  keeps its decimal digits as before; only the bytes are binary. Extended precision has no byte model. 
- Pointers as bytes, since v0.18: a POINTER is 4 bytes (16 in as400, on a boundary of 16 bytes, figure 5-1; a fullword boundary in zos and f), in records, in UNSPEC and under views. The interpreter has no real addresses: the first time a pointer is wanted as bytes, what it points to gets the number X'00100000', the next X'00100010', and so on. Read back, the number finds the same storage, freed or not. NULL is X'FF000000' in zos and f and zero in the workstation and as400 flavours. Any other bytes are not a pointer of this run: the program goes on until that pointer is used, then `REFUSE BAD_POINTER`. A pointer that goes into a record gets the note `POINTER_IN_RECORD`. STORAGE(x) and STG(x) give the bytes of a variable with its padding, also of a BASED variable whose pointer is not set; the f flavour has no STORAGE. No compiler judged this: the numbers are made up, pointer arithmetic is not there, and the tags of AS/400 pointers are not modelled. tests/programs/pointer_bytes_zos.pli, pointer_bytes_ws.pli, pointer_bytes_as400.pli.
- `pl1.rex` refuses an option it does not know (v0.18); before, the word was taken as the name of the source file.
- Not there: UNSIGNED results of the bit built-ins and arithmetic on an UNSIGNED value
  too wide for a signed one, GRAPHIC and WIDECHAR, an array expression as the argument of a procedure,
  cross-sections of an array of structures, REGIONAL files (refused since v0.59; before, the word was accepted
  and the file was taken as a sequential one), tasking, function references to a fetched procedure, GO TO into a group from outside it. An ENTRY statement is taken at the top level
  of its procedure only, not inside a DO group.
- Speed: about 10,000 statements a second. It is not quick; it is inspectable.
- Step back is by replay, not by undo: stepping back in a long run takes as long as the run so far.
- Progress lines (v0.12): the test tools write them through the estate's logging framework, oorexx_logging
  with oorexx_logging_stream_target, found through ALCHEMY_REPO_ROOT (`src/PlProgress.cls`, `call progress
  text`). Each line is a log event: time, level, component, text; a line that begins FAIL is a WARN event.
  Without the estate the lines are plain, and the first one says why. The engine itself does not log: its
  doors (listener, trace, coverage) are the way to watch a program.
- The integration with Cornerman Bench (lane cornerman-bench) is not made; the doors above are what it needs.
