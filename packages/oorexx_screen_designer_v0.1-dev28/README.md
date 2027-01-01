# oorexx_screen_designer v0.1-dev28: AS/400, IBM i and MVS screens in the ooDialog Designer

Architecture: Tom Dyer. Code: Claude (Opus 5.6); 0.1-dev24 Claude (Sonnet 5.6). This file: Claude (Opus 5.6 and Sonnet 5.6).
5250 terminal: Terminal Machine (ChatGPT). RPG and CL engine: oorexx_asm_machine
(Claude Opus 5.6 and Fable 5.2); its COBOL/400: Claude (Fable 5.2). AlchemyOS3xx
and AlchemyOS4: Claude, their own lanes. Licence: CPL 1.0.

Two plugins for the designer (`provides = view`, designer v0.75 or later):

- `plugins/screens`: display files, drawn on the designer's forms.
- `plugins/rpg`: RPG III, RPG IV, CL and COBOL, edited, checked, run, stepped,
  tested, and punched for AlchemyOS4 and AlchemyOS3xx.  PL/I, edited, checked,
  run, stepped, tested, and punched for AlchemyOS3xx.  REXX for TSO, edited and
  checked anywhere, run, stepped, tested and punched for AlchemyOS3xx.

They change none of the designer's files except `plugins/index.txt`.

## PL/I

A `.pli` (or `.pl1`) member of the project stands in the view Programs beside
the others.  Check, Run, Step, Test, New and Punch work on it.  Two engines
take it:

| Engine | What it is | Step |
| --- | --- | --- |
| `rexxmas-pl1`, the default | the estate's PL/I interpreter (`oorexx_pl1_interpreter` v0.93, or v0.91, v0.87, v0.62, v0.45; lane rexxmas-pl1) in its PL/I (F) flavour; its files are used as they are | yes |
| `os3xx`, by the setting "What checks and runs programs" | IBM's PL/I (F) compiler, version 5.5, on AlchemyOS3xx (procedures PL1LFC and PL1LFCLG) | no |

- The text is columns 2 to 72.  The editor marks column 1, text past column 72
  that is no sequence number, a TAB, and a comment or string without its end.
  PL/I has no reserved words, so no word is marked as wrong.
- A comment on a line of its own that begins `/*<` is a card of SYSIN, for both
  engines: `/*< 'BOLTS' 120 0.25 */`.  See `examples/ORDERS.pli`.
- A fault or a condition that no ON-unit takes is shown at its line.  IBM's
  compiler names statements, not lines.  The line comes from the compiler's own
  listing, and only when every line listed is the next line of the member;
  otherwise the statement's number is said and no line.
- On MVS a step runs only when those before it ended with 4 or less, as for
  COBOL.  So what the compiler lists under ERRORS (code 8) stops the job,
  though IBM's procedure would let it run.
- The deck has capitals outside strings and comments: this compiler takes no
  small letters there, and PL/I means the same by both.
- Step goes to any statement and back.  The interpreter replays from the start
  to do that, so going far into a long loop is slow.

Compared on 1 January 2027, interpreter v0.93 against IBM's compiler:
`PAY.pli`, `ORDERS.pli` and `tests/pli/MIXED.pli` print the same to the column,
and faults come at the same line.  (v0.62 printed MOD in another width.)  One
known difference, reported to lane rexxmas-pl1 (REQ-00018181):

- **An argument of another type than the parameter.**  IBM's compiler converts
  it only when `DCL NAME ENTRY(...)` describes the parameter; the interpreter
  always does.  `CALL SEE(5)` for a FIXED BIN(31) gives 1543503872 on MVS,
  without a message.  Declare the ENTRY.

Not done:

- Step on MVS.  IBM's compiler has CHECK, but its lines break into the program's
  own, and it stopped a program at an array not yet filled.  Step uses the
  interpreter.
- A member stands alone: it does not CALL another member of the project.
- No DD statement but SYSIN and SYSPRINT for the run on MVS.
- In the designer's page (browser) the interpreter is not there until the
  designer's build lays it out; on the desktop it is.  AlchemyOS3xx is never
  there.
- Compared are these few programs, not the language.

## REXX for TSO

A `.exec` member is an exec for TSO, as in the library SYSEXEC.  It is classic
REXX, not ooRexx.  A `.rex` or `.rexx` file stays the designer's own ooRexx.

| Engine | Check | Run, Test |
| --- | --- | --- |
| `os3xx`, used when the folders of AlchemyOS3xx are set | BREXX/370 3.1.0 on MVS reads it and runs nothing | at TSO in batch: TSO commands, OUTTRAP, EXECIO and called execs work; the exit code is shown |
| `exec-check`, where there is no MVS, and in the browser page | ooRexx reads it and runs nothing | not offered: the exec's commands are for TSO and would go to this computer's shell |

- The execs of the project that it calls go with it: `CALL MONEY`, `MONEY(x)`,
  `"%MONEY"`, `"RX MONEY"`.
- `/*< bolts 120 0.25 */` on a line of its own is a line for PULL, and
  `/*% vat 20 */` is the argument.  See `examples/BILL.exec`.
- The lines for PULL go on REXX's stack by a small exec of our own, `$$START`.
  They are not put behind the command in SYSTSIN, as one would by hand: when an
  exec stops early, TSO takes the lines it did not read for commands.  So
  `QUEUED()` counts them, and PARSE SOURCE says PROCEDURE, not COMMAND.
- A fault is shown at its line, in the exec that has it.  An exec without an
  end is stopped after 20 seconds of processor time (S322).
- The editor and both Checks mark ooRexx that means something else here.  The
  worst are quiet: `'abc'~reverse` is NOT, and LOOP, USE ARG and a clause behind
  a TAB go to TSO as commands.  Also `+=`, `SELECT CASE`, `a[1]`, `::` and a
  line continued with `-`.
- The not sign of a PC keyboard goes to MVS as `\`.  Sequence numbers in 73 to
  80 are taken off when every line has one; BREXX would read them as REXX.

BREXX/370 is not TSO/E REXX.  Seen on 1 January 2027:

- It takes `--` for a comment.  TSO/E REXX of z/OS does not.
- `NUMERIC DIGITS 30; SAY 2**90` gives 1237940039285380000000000000.  Right is
  1237940039285380274899124224.
- `%NAME` is no command inside an exec there (RC -3).  At the prompt it is.

- A stem set by `M.J.K = 6` with J = 3 and K = 2 is not found again as `M.3.2`.

**Step** walks the exec clause by clause, forward and back, into the execs and
routines it calls, with what was printed and the variables at that point.

- It needs AlchemyOS3xx.  Run stays as it is.  The first Step runs the exec a
  second time with `TRACE I`, and every step after that only walks along that
  record.  So the first one takes as long as Run, and an exec that depends on
  the clock can differ from the run before.
- It stands at the end after a run, as for PL/I: type `start`, or a line.
- After a fault it ends at the clause at fault; after a loop without an end, at
  the place where MVS stopped printing.
- The trace prints values, and seldom names.  A variable is shown when the
  clause proves it, and left out when it does not: what EXECIO and OUTTRAP put
  into a stem, RC and SIGL, and what is set by the last clause of a loop whose
  WHILE or UNTIL is more than a plain comparison.  DO with a name after TO is
  fine; the counter of a DO ... UNTIL is not shown.
- At most 20000 clauses are kept.  TRACE OFF in the exec ends the record.

Not done: DD statements of your own for the run (ALLOC in the exec does it);
ISPF.

## Screens

A dialog unit is a quarter of a character wide and an eighth of one high. So
a form of 320 by 192 dialog units is a screen of 24 lines by 80, and the
designer's own canvas is the drawing surface.

- **The form** carries places, widths and texts.
- **The source** (`NAME.dspf`, a document of the project) carries the rest:
  edit codes, conditions, keywords, comments. The two are matched by name.
  Form to source changes only what the form shows.
- The same form is also an ordinary ooDialog program.

| On the form | In the display file |
| --- | --- |
| Text | a constant |
| Entry field | usage B; read only: O; password: I with DSPATR(ND) |
| Entry field with NUMBER | shift Y, 0 decimals |
| Entry field without UPPER | CHECK(LC) |
| Button "F3=Exit" | the text, and CA03(03). F3 and F12 are CA, the others CF |
| Anything else | refused by name |

**Try** works the screen on the estate's own 5250. `NAME=Smith; LIMIT=500; F6`
types into the fields, presses the key, and shows what the program would get.

## RPG and CL

A member is a document of the project: `.rpg`, `.rpgle`, `.clp`, or `.pf` for the
DDS of a file. A program takes the members it calls and the files it uses along.

| Button | Input line | What it does |
| --- | --- | --- |
| New | `PAY rpgle` | a new member |
| Line | `12` | the line by its fields, with their columns |
| | `12 OP=ADD LEN=7` | those fields changed, each on its side of its columns |
| | `+12 C OP=MULT F1=HOURS` | a new line behind line 12 |
| | `-12` | line 12 taken away |
| Check | | is it right? A mistake is shown at your own line |
| Run | | what it prints, and its fields when it ends |
| Step | `+1` `-1` `25` `start` | through the run by statements, both ways |
| Send | `NAME=Jones; LIMIT=2000; F6` | what you type at the screen a program waits at |
| Test | `keep NAME` | the last run as a test; with nothing typed, all tests |

- **Columns** are data: `rpg-columns.txt`. Nobody counts them.
- **The editor** (native studio) colours by column, completes operations only in
  the operation's columns, and marks what stands in the wrong place.
- **Quotes** in the input line: single quotes are RPG's own and stay; double
  quotes hold a value with blanks: `12 EXPR="N = N * 7"`.
- **A kept test** shows that nothing changed. It does not show that IBM's system
  does the same. `from` in the `.rpgtest` document says how a test came about.

## COBOL

Two dialects, because the two machines have two:

| Document | Language | Checked and run by |
|---|---|---|
| `.cbl` | COBOL/400 | the compiler of AlchemyOS4 (`IbmCobol.cls`, oorexx_asm_machine dev49 or later), here in the designer; Step works |
| `.cob` | ANS COBOL of 1968 | IBM's own compiler, IKFCBL00 of 1 May 1972, on MVS 3.8j TK5 Update 6 of AlchemyOS3xx; Step works |

**New** takes `NAME cbl` or `NAME cob`. The editor colours both, completes words
and the program's own names, and marks what goes wrong by columns: a statement
in area A, a level 01 in area B, text in column 7, a word cut at column 72, a
literal without its end. In a `.cob` it marks words of later COBOL (`END-IF`,
`EVALUATE`...). Which words those are was asked of the 1972 compiler itself:
429 words were given to it as data names; it refused 303 of them.

**Run** of a `.cob` makes a deck, starts MVS from its saved state, reads the
printout, and shows the program's lines and the compiler's messages with member
and line, in the called programs too. It takes about 12 seconds; the designer
waits. It needs the folders of AlchemyOS3xx on this computer, as settings of the
plugin or as `AOS_HOME`, `AOS_VOLUMES` and `AOS_WORK` (see `Os3Engine.cls`).
Every run begins from the saved state: what a job writes to disk is not kept.

A `.cob` can carry the cards of its run in comments:

          *//GO.CARDS DD *
          *<SMITH     0400001050

**Step** of a `.cob` walks the run statement by statement, both ways and into
the programs it calls, with what was printed and the fields at that point.  The
1972 compiler has no trace by statement.  So the first Step gives MVS a copy of
the program with a `DISPLAY` and a `PERFORM` before every statement, and
`EXHIBIT` says which fields changed (`CobolTrace.cls`).  Your member is not
touched, Run is as before, and the first Step takes as long as a Run.

- **After an abend, Step ends at the statement that failed.**  MVS itself says
  only `S0C7`.  A program without an end is stopped after 20 seconds of
  processor time, and can be walked as far as it came.
- Fields shown: of WORKING-STORAGE, and of the LINKAGE SECTION what `PROCEDURE
  DIVISION USING` names.  Tables up to 10 elements.  In a run of more than one
  program a field has its program in front: `WTAX.TAX`.
- Not shown: the record of a file, a name that stands twice, a field over 256
  characters, a table in a table, a group (its parts are).
- Values come from the compiled program.  A dot stands for a character that
  cannot be printed.
- Refused, with the reason: a program with DECLARATIVES, NOTE, SORT or MERGE,
  and one with EXEC CICS.
- At most 20000 statements are kept.

**Punch** makes the deck a document of the project; that works everywhere, in a
browser too:

- `.cob`: `NAME.jcl` for AlchemyOS3xx: compile the called programs and this one, link, go.
  The JOB statement is yours.
- everything else: `NAME.jobs`, a job stream of OS/400 (`//BCHJOB`, `//DATA`,
  `SRCFILE(QINLINE)`), for SBMDBJOB of AlchemyOS4 (`oorexx_as400_platform` dev44 or
  later). The setting "the library for punched jobs" becomes CURLIB on its first card;
  without it the programs land in QGPL, as IBM's rule is. The job ends at the first error.

From the folder of AlchemyOS4, with `SYS` the folder that keeps the system:

    rexx as400.rex SYS run "CRTSRCPF QGPL/DECKS RCDLEN(112)"
    rexx as400.rex SYS source WAGES4.jobs QGPL/DECKS
    rexx as400.rex SYS run "SBMDBJOB QGPL/DECKS WAGES4" "WRKSPLF"
    rexx as400.rex SYS run "DSPSPLF 1"

The spooled file QPJOBLOG says what each command answered; a compiler that finds a
fault prints its listing beside it.

`examples/WAGES.cob` with `WTAX.cob`, and `WAGES4.cbl` with `WTAX4.cbl`, are the
same payroll twice. Both machines print the same four lines.

## KICKS: maps and COBOL with EXEC CICS on MVS

KICKS for TSO by Mike Noel gives MVS 3.8 the commands of CICS. **Nothing of it is in this package.** Its licence lets
everybody use it free and forbids passing on single parts, so fetch the whole package yourself, as `alchemyos3xx/README.md`
says under 40-kicks, and read `kicks-license.txt`. A printout of a compile has KICKS's own copybooks in it: do not publish it.

    sh aos.sh build VOLUMES WORK
    sh aos.sh start VOLUMES WORK
    AOS_PROGRAM=PACKAGE/plugins/rpg/Kicks.rex REXX_PATH=PACKAGE/plugins/rpg:PACKAGE/plugins/screens sh aos.sh kicks VOLUMES WORK examples/SHOP.kicks

A `.kicks` script names the maps, programs, files and transactions, then says what a person types and what must be on the
screen; its verbs are at the top of `Kicks.rex`. Fields are typed by their names in the BMS source. The tables PPT, PCT and FCT
are read from the installed KICKS, get our entries, and are assembled there under the suffix ZZ. After the run nothing is kept.

The example is the customer screen once more: `SHOPSET.bms`, `SHOPCUST.cob` (transaction SHOP, pseudo-conversational) and the
VSAM file of `CUSTFILE.jcl`. The map can be drawn in the view Screens (MVS, 3270) like any other.

Met on the way: the compiler has no UNSTRING and no END-IF, so an EXEC CICS in one branch of an IF wants a paragraph of its own;
a name in COBOL has no #; entry fields need FSET, or a field that was not typed again does not come back; and the field given
as RIDFLD of READ UPDATE must keep the key until the REWRITE, or KICKS answers INVREQ. A number that is typed over a longer one keeps the rest: 2000 over 1000 in seven places is 2000000. So the old limit is
shown, and the new one has an empty field of its own (since 0.1-dev22); left empty, the limit stays. CHECK(RB) on a 5250 is no
cure: the field is put right only when it is left with Field Exit, not with a cursor key. A map area
must be cleared (LOW-VALUES) in every task before a DATAONLY send: under KICKS the area happened to be harmless, on AlchemyOS4 it
held blanks and wiped the form. The designer's lane found that, with its plugin that runs the same script on both systems.

**In the designer** (since 0.1-dev20): choose the `.cob` in the view and press **Run**. A program with EXEC CICS goes to a
terminal under KICKS, its screen is shown, and **Send** takes `CUSTNO=1042` or `CNAME=Jones; PF6`. **Check** compiles only and
shows the compiler's first message at its line. **Test** keeps and repeats a conversation.

- The project needs the maps (`.bms`) and, when the program reads files, a `.kicks` document with a line `program` for it.
  Without one the transaction is the name typed at Run, or the first four letters of the program.
- The first Run takes about 70 seconds, and the studio waits; the same sources again about 6. Every Run begins from the
  saved system: what the transaction wrote before is gone.
- The machine is a process of its own (`KicksDesk.rex`) and ends with the view, with the studio, or after a quiet hour.
- KICKS tells a terminal nothing about the end of a conversation. It counts as ended when the screen has no entry field and
  names no key. On an empty screen Send takes the name of a transaction.
- Settings: AlchemyOS3xx's three folders, and `KICKS_WORK` when KICKS is in another work folder.

Not here: Step, KICKS on real CICS or z/OS, BMS pages, C programs.

## A program at a screen

`examples/MAINT.rpgle` with `examples/CUSTMNT.dspf` is one to try. Run stops at
`EXFMT` and shows the screen with the program's values. Type into the input line,
press Send, and the program goes on. Step back works over a screen, too.

- A mistake at the keys (letters in a number, a key the screen does not have) is
  refused there. The program never sees it.
- Enter and CF keys bring the fields that were typed; CA keys bring none.
- Writing a record clears the screen, unless the record has OVERLAY.
- Fields and keywords under an indicator follow the program's indicators.
- In a test, `shows TEXT` is what must stand on the screen, `send ...` is what is
  then typed. `send *END` takes the workstation away.
- How it waits: the engine calls the workstation, which refuses while it has no
  answer. The refused step changes nothing, and is taken again with the answer.

## A manual, written by using the program

`oorexx_ringside` (lane ringside) lets an LLM write a manual by using the product: a step is done first and written
second, and "You see" is written only when it was seen. This package gives it two products more. Ringside (v0.1-dev2 or
later) is not changed and not copied; its `src`, our `ringside` folder and the two plugin folders must be in REXX_PATH.

| Target file | Class | Product |
|---|---|---|
| `ringside/maint.target` | `RsProgramTarget.cls` | a program with 5250 screens, in the engine of the designer |
| `ringside/shop.target` | `RsHostTarget.cls` | a transaction under KICKS on AlchemyOS3xx, at a 3270 |

    rexx RINGSIDE/bin/write.rex ringside/maint.target BOOK ringside/maint.said
    rexx RINGSIDE/bin/print.rex ringside/maint.target BOOK MD
    rexx RINGSIDE/bin/write.rex ringside/maint.target BOOK CHECK

The words in capitals in the two target files are folders that you fill in. The host needs the packages of AlchemyOS3xx, so
it is started by `aos.sh`; `tests/run_all.rex` shows how. Its first start takes a minute, a fresh start for each task seconds.

- A field is called by the words that a reader sees before or above it. The program's own names are given to nobody.
- For a 5250 the display file adds VALUES, RANGE and CHECK, and the keys, also those that no text names; a value that the
  field does not take is refused at once. A 3270 screen says itself where one can type and how much; its keys are those that it names.
- **Typing is as on the terminal: it goes over what is there, and the rest stays.** `2000` over `1000` in a field of seven
  places is 2000000. The verb `erase` empties the field, and the reader is told to press Field Exit or Erase EOF.
- On the host only the transactions of the script can be opened. TSO is not reached.
- `ringside/inorder.rex TARGET BOOK [TITLE OF THE TASK THAT LEAVES]` plays all tasks one after the other on one machine, as a
  reader has it. Ringside's own check begins each task on a fresh one, so a proof such as "0 records" passes there.
  Both manuals here pass both. MAINT keeps its customers in the program, so for it the order can hardly matter.
- MAINT still has two oddities, on purpose: they are in its manual under "Known problems" (kind `odd` of Ringside v0.1-dev4),
  and the check says when one is mended.
- Not here: pictures of the screens, a button in the designer, ISPF. The two `.said` files were written by Claude (Opus 5.6),
  who also wrote the targets; no other LLM has used them yet.

## A new engine

One subclass of `RpgEngine` (listed in `RpgEngine.cls`) in a file of its own, and
one line in `engines.txt`. PUB400 is meant to be the second. The line
also names the estate packages an engine can use, the best first, so a new release
of one is a word there and no change of code. An engine whose
`real` is true is IBM's own system.

## Lists (subfiles)

`examples/WRKSCR.dspf` has one: the record of a line (SFL), and right behind it
its control record (SFLCTL) with SFLPAG, SFLSIZ and SFLDSP.

- The table's check says what is wrong: the order of the two, a page that does
  not fit, a field on the list's lines.
- Terminal check shows a whole page. Try fills the list with sample records:
  `OPT.2=4; PAGEDOWN` types into record 2 and turns the page.
- When SFLSIZ is not SFLPAG the screen turns the pages by itself. When they are
  equal, or no page is left and the DDS names PAGEDOWN, the program gets the key.
- The program holds the records. For a control record `exchange` gives
  `out["SUBFILE"]` (record number -> fields and IN01 to IN99) and gets
  `answer["CHANGED"]` (record number -> fields typed in), which is what READC reads.

## Pictures: GDDM on the IBM 5292 Model 2

`plugins/screens/Gddm400.cls` has the graphics routines an AS/400 program calls,
by IBM's names: FSINIT, GSSEG, GSMOVE, GSLINE, GSARC, GSAREA, GSCHAR, ASREAD and
37 more. Names, order of the parameters, value tables and defaults are those of
IBM's Application System/400 GDDM Reference, SC41-3718-00.

    gddm = .Gddm400~new(machine, station)
    gddm~call("FSINIT")
    gddm~call("GSCOL", .array~of(2))
    gddm~call("GSMOVE", .array~of(0, 0))
    gddm~call("GSLINE", .array~of(100, 100))
    gddm~call("ASREAD", .array~of(0, 0, 0))

- `rexx examples/gddm400.rex OUT.svg` draws the sales chart with these calls only.
- ASREAD waits as a screen does: it refuses (WAITING), `answer("F3")` gives the
  key, and the call is made again.
- `.Gddm400~signature("GSLINE")` tells an engine the types of the parameters.
- Vector letters (GSCM 3) of any size, turned (GSCA), slanted (GSCH), up, down or
  backwards (GSCD), measured with GSQTB. `rexx examples/letters400.rex OUT.svg` is
  a specimen. GSLSS takes IBM's names of the symbol sets, such as ADMUWGEP for
  Gothic English; the letters are Dr. A. V. Hershey's (`vector-letters.txt`, which
  says where they come from), not IBM's.
- The characters of the terminal are shown in the font "IBM 3270"
  (github.com/rbanffy/3270font) where it is installed. It is not in this package.
- Decided here (DECISION in the source), because the book shows it only as a
  picture or a 5292 cannot do it: the lengths of the line types, the distance of
  the pattern lines, line type 6 with one dot, marker 10 as an empty diamond.

The terminal is the Terminal Machine's `Graphics5292.cls` (from candidate24 on),
which grew out of this package's v0.1-dev6: one reader for both. The tests of its
orders stay here (`t07`, `random5292`), and so does `examples/sales5292.rex`,
which writes the orders without GDDM.

## Lists and pictures from RPG

- `examples/WRKCUST.rpgle` with `WRKSCR.dspf`: an RPG IV program works a list (subfile). Page Down turns pages,
  and at the end asks the program for more; `OPT.2=4` types into the line of record 2.
- `examples/CHART.rpgle` calls GDDM. Press Run: the view shows the picture in quarters of characters, and the texts
  drawn in it. Send a key such as F3. Send `*PICTURE` keeps the real picture as an SVG document of the project.
- A kept test can say `shows 125.00` for a text that is drawn.
- `VALUES`, `RANGE`, `COMP` and `CMP` of the DDS are enforced at the keys (not with a CA key).

AlchemyOS4 (`oorexx_as400_platform` dev14) draws with this package's Gddm400 too.

What a 5292 answers to a picture block: IBM's SA21-9247 (2-107) says the display sends a graphics Aid key, Cmd-12
(scan code 6F 3C) when all is well, Cmd-9 to 11 else, Cmd-8 for a reset. Table 16-1 of IBM's SC30-3533-04 gives
Cmd 9 to 12 the AIDs 39, 3A, 3B, 3C. So on the wire it is a normal input record with that AID. This puts two books
together; it is not a trace of a real 5292.

## Screens for MVS

The view "Screens (MVS, 3270)" draws for the 3270. Its source is BMS (`NAME.bms`: DFHMSD, DFHMDI, DFHMDF), which
is read, checked and written. New screen, Form to source, Source to form, Set, Terminal check and Try work as they do for DDS.

- Set takes `40`, `UNPROT NUM BRT`, `-BRT`, `COLOR=RED`, `HILIGHT=UNDERLINE`, `INITIAL='TEXT'`.
- On a 3270 every field has an attribute byte before it, and an entry field needs one behind it. The designer puts that one
  in and says when there is no room.
- MVS 3.8 has no BMS of its own. `Tso3270` turns a map into assembler for a TSO program: the fields lie in the data stream
  itself, `PANEL` shows it, waits for a key and takes what was typed.

      rexx tools/mvsprogram.rex examples/ACTIVE.asm examples/ACTSET.bms ACTIVE.jcl HERC01.SCREENS.LOAD USER=...,PASSWORD=...

  makes one job: assemble (IFOX00) and link. Then, under TSO, `CALL 'HERC01.SCREENS.LOAD(ACTIVE)'`.
- `ACTIVE` shows who is running on that MVS, from the CVT, the ASVT and each ASCB. It only reads, and needs no authorization.

**Run on MVS 3.8j TK5**, on the estate's own S/370 (`ibm_4361_oorexx` v0.4-dev9, lane `ibm-4361-emulator`), 27 December 2026:
IFOX00 assembled the job with no statement flagged, the linkage editor put it into HERC01.SCREENS.LOAD, and HERC01 ran it at
display 0C0. ENTER, PF8, PF7, a name filter, a name that nobody has, and PF3 did what they should. Beside it at the console
`D A,L` said 10 jobs, 6 initiators and 1 TSO user; ACTIVE counts these 17 and the master, 18, with the same names.
It took MVS to find three slips no test here had seen: an EQU of names not yet defined, comments that reached column 72,
and `LA` that makes 0 of 16M. Autobuild cannot repeat this run: TK5 is not in the estate.

### One screen, two machines

`examples/CUSTMNT.dspf`, the AS/400's customer screen, goes onto the designer's form in one view and comes out of the
other as `CUSTSET.bms`. `tools/dds2bms.rex` does it by the views' own buttons. Three things a 3270 wants otherwise were set on the way:
the customer number can be keyed, one text stands a place further left (no longer needed since dev14: a zero-length field, which IBM's
DFHMDF allows to delimit an input field, ends it where only one blank follows),
and the keys F4 and F8 are named. A colour or an intensity in the DDS does not go over the form; Set gives it again.

`CUSTMNT.asm` works that screen under TSO with a VSAM file (`CUSTFILE.jcl` makes it, with four customers). Then:

    ALLOC F(CUSTFILE) DA('HERC01.CUSTOMER') SHR
    CALL 'HERC01.SCREENS.LOAD(CUSTMNT)'

**Run on MVS 3.8j TK5**, on `ibm_4361_oorexx` v0.4-dev10, 27 December 2026: assembled with no statement flagged. Shown, next, changed, a limit
with a letter refused, a number that is not there, added, added twice refused, deleted after N and after Y. IBM's IDCAMS then printed
the file: the changes were in it and the deleted customer was not. On a second file with SHAREOPTIONS(4 3) a batch job changed a
customer while the program showed him: the change typed at the screen was refused, and the new record was shown.

- With the file as it is made, SHAREOPTIONS(2 3), one person at a time can have it open.
- The balance is shown and never changed by this program.

## A new terminal

One subclass of `ScreenTarget` (its answers are listed in `ScreenTarget.cls`)
in a file of its own, and one line in `targets.txt`. The view, the form and
the picture stay as they are.

## Install

Designer v0.103 has both plugins (of 0.1-dev24) and needs nothing. For an older
one, or for a newer package than it has:

1. Copy `plugins/screens` and `plugins/rpg` into the designer's `plugins`.
2. Add both `index-entry.txt` files to the end of `plugins/index.txt`.
3. Add `"screens"` and `"rpg"` to the list in the designer's `tools/plugins.rex`,
   and the `layoutWhole` lines for both, as v0.85 has them. Without them the
   views open on the page, but RPG and COBOL/400 have no engine there.

`tests/ui/prepare.rex` puts this package into a copy of designer v0.103.

## Tests

    rexx tests/run_all.rex
    rexx tests/t01_screens.rex PLUGINS
    rexx tests/t03_rpg.rex PLUGINS
    rexx tests/t05_workstation.rex PLUGINS ENGINE/src
    rexx tests/t06_subfiles.rex PLUGINS
    rexx tests/t07_graphics.rex PLUGINS
    rexx tests/t08_gddm.rex PLUGINS
    rexx tests/t09_alchemyos4.rex ESTATE
    rexx tests/t11_mvs.rex PLUGINS
    rexx tests/t10_lists_pictures.rex PLUGINS
    rexx tests/random5292.rex 300 9 | python3 tests/witness/g5292.py 300
    rexx tests/t04_columns.rex plugins/rpg FOLDER [BASELINE.json]
    rexx tests/t02_random.rex 1000 7 TERMINAL_MACHINE/src FOLDER
    python3 tests/witness/dds_columns.py FOLDER

- `t01`: 73 checks. Edited lengths are IBM's own examples.
- `t03`: 42 checks, through the plugin host.
- `t05`: 29 checks: RPG IV and RPG III at drawn screens, and edited numbers
  against the engine's `%EDITC` (codes 1-4, A-D, J-M, Z).
- `t06`: 44 checks: lists (subfiles), with a stand-in for the program, and 60
  random lists paged and typed in against a plain table.
- `t07`: 40 checks: the 5292 Model 2, with the byte strings and pictures of IBM's
  manual. `random5292` draws 300 random pictures, right angles among them; a second reader in Python (same
  author) must have every pel the same.
- `t08`: 89 checks of GDDM against the rules of IBM's book.
- `t12`: COBOL: the editor, COBOL/400 run and stepped, both decks, and six printouts of
  MVS read back: a good run, a fault in the called program, a word of later COBOL, an
  unresolved call, a JCL error, an ABEND. 39 checks; 41 where AlchemyOS3xx is there and MVS is
  asked again. Autobuild has no MVS: there it reads the kept printouts only.
- `t13`: three decks given to AlchemyOS4 dev64 by its own command and submitted with its SBMDBJOB:
  the payroll, the payroll with a fault in the called program, and RPG IV with a remark in places 1 and 2.
- `t09`: AlchemyOS4 dev64 as it is published, on this package: its own suites of graphics, platform, DDS, session and
  network. The path is read from its integration.json.
- `t14`: `tests/pub400`, the list and the scripts for a real IBM i (PUB400), rehearsed on AlchemyOS4 dev64:
  four display files, five RPG programs and the payroll in COBOL compiled, two decks submitted, everything deleted again.
  **Until the answers of the real machine are in, nothing of this package was compared with one.**
- `t15`: a manual of MAINT and WRKCUST through `oorexx_ringside` v0.1-dev7, and 700 senseless calls: 23 checks.
- `t17`: a manual of the transaction SHOP on MVS, each task from a fresh machine, and 150 senseless calls, and the manual in its order: 15 checks; only where KICKS is.
- `t18`: Run, Send, Check and Test of an EXEC CICS program in the view: 20 checks with a played machine, 43 with KICKS.
- `t16`: 9 checks without MVS; with `KICKS_WORK`, `AOS_HOME` and `AOS_VOLUMES` also `examples/SHOP.kicks` in KICKS 1.5.0.
- `tests/ui`: the views in the running studio, on Qt6 and on the page (see its README).
  sd01 to sd06 passed with designer v0.95 for this version; sd07 was last run with v0.88 (0.1-dev22).
- `t11`: 28 checks: BMS read and written; 300 random maps on the Terminal Machine's 3270, and their assembler constants byte by byte; the view.
- `t10`: 20 checks: an RPG IV program at a list, one at a picture, and what may be typed.
- `t04`: the column sheets against programs others wrote. With OpenRPG (MIT, read
  where it lies, not in this package): 95 programs IBM's compiler accepted on a
  real IBM i, 2164 lines by columns, all the same when taken apart and put
  together. For RPG III there are only the 60 lines of the engine's examples.
- `t02`: 1000 random screens over the form and back, each sent as a 5250 data
  stream and read by the Terminal Machine.
- `dds_columns.py`: reads the columns with no code of the plugin's. The same
  author wrote both, so a misreading of IBM's text could be in both.

**0.1-dev28 (1 January 2027)**: Step for ANS COBOL on MVS (`CobolTrace.cls`,
`tests/t21_cobolstep.rex`).  Tested with designer v0.103, AlchemyOS3xx dev7,
`ibm_4361_oorexx` dev25 and PL/I interpreter v0.93.  Code: Claude (Opus 5.6).

**0.1-dev27 (1 January 2027)**: Step for REXX (`ExecTrace.cls`), along the trace
of BREXX.  Tested with designer v0.102, AlchemyOS3xx dev6, `ibm_4361_oorexx`
dev24 and PL/I interpreter v0.91.  Code: Claude (Opus 5.6).

**0.1-dev26 (1 January 2027)**: REXX for TSO.  `ExecLanguage.cls`,
`ExecEngine.cls`, the deck in `Decks.cls`, the reader in `Os3Engine.cls`,
`examples/BILL.exec` and `MONEY.exec`, `tests/t20_exec.rex`, studio test
`sd09_exec`.  The view is now named "Programs (AS/400, MVS)", so a further
language does not rename it again.  The engine for a language is the first that
takes it and is here.  Tested with designer v0.101 and AlchemyOS3xx dev4.
Code: Claude (Opus 5.6).

**0.1-dev25 (31 December 2026)**: PL/I on MVS.  `Decks.cls` punches a `.pli`,
`Os3Engine.cls` checks and runs it by IBM's compiler and leads its messages back
to their lines; cards of SYSIN in the member.  AlchemyOS3xx is found as a
package (`AOS_HOME=.../packages/alchemyos3xx_v0.1-dev3`) as well as in its old
folder: dev24 and before look for its packages in the wrong place there.
Tested with designer v0.97 (sd01 to sd06 and sd08 on Qt6 and on the page; sd07 not run) and interpreter v0.62.  Code: Claude (Opus 5.6).

**0.1-dev24 (31 December 2026)** adds PL/I to the view Programs: `PliEngine.cls`,
`PliLanguage.cls`, `examples/PAY.pli`, `tests/t19_pli.rex` and the studio test
`sd08_pli`.  The view's name is now "Programs (RPG, COBOL, CL, PL/I)".  Code:
Claude (Sonnet 5.6).

**0.1-dev23 (31 December 2026)** changes no code. It is dev22 tested with the parts of today: designer v0.95, asm_machine dev76,
as400_platform dev64, ringside dev7, and AlchemyOS3xx with its seven overlays (60-zos and 70-jcl among them). MVS and KICKS answered as before.

## Not done, not tested

- **No real AS/400 has compiled this source.** No CRTDSPF has been run.
- Every button is driven in the running studio (`tests/ui`), on Qt6 and in
  Chromium. Run of a program with EXEC CICS is, on Qt6 with designer v0.88 (`sd07`); a page has no MVS. The designer's lane opened
  the views of dev13 on `designer.html`, in Firefox and WebKit too. No Windows.
- On Qt6 the studio's detail box wraps lines of 80 characters when the window is narrow.
- No display files for COBOL: COBOL/400 of the estate refuses them by name. COPY of
  a member, EXEC CICS and SORT are refused by the emulator; AlchemyOS4 itself takes
  COPY and EXEC CICS; on MVS the section KICKS has it.
- No program was compared with IBM's COBOL/400. For ANS COBOL the answer is IBM's.
- An ABEND on MVS is told by its code, not by the statement.
- The job streams follow IBM's CL reference as AlchemyOS4 reads them; no real OS/400 read a deck of ours.
- A display file goes into a deck too, but a batch job has no screen: a program that shows one ends there.
- Screens for programs need oorexx_asm_machine dev32, lists dev35, pictures dev36; dev76 is the first choice (since 0.1-dev23). Windows and
  INDARA are refused there by name; so are RPG III names of more than 6 characters.
- How an unedited number of shift Y or N looks is not in the IBM text read here;
  it is shown like shift S. The edit codes N to Q, W, X and Y have no second check.
- With OVERLAY, a record that is overlapped is not taken off the screen as IBM
  does it: the new one is written over it.
- Step shows no fields inside data structures, and no arrays.
- The Terminal Machine takes letters in a numeric field; this plugin refuses
  them before they get there.
- Refused by line: help specifications, display size conditions, two display
  sizes in one file, conditions over several lines, date, time, floating point
  and double-byte types.
- No real 5292, no IBM i and no GDDM of IBM's has been compared. The view shows a picture
  as a sketch only: the designer's plugin model has no place for a picture.
- That heavy lines (GSLW 2) fill their right-angled corners is the Terminal Machine's
  rule since candidate27; IBM's text for it was not found.
- Not in Gddm400, refused by name: the chart routines (CH...), GSELPS, GSPFLT,
  character mode 2, image and marker symbol sets, colour tables, pages, queries, plotters.
- SFLDROP, SFLFOLD, SFLLIN, SFLMSG, SFLMSGRCD, SFLROLVAL and SFLSCROLL are kept
  and not run. Where "More..." and "+" stand on their line is a choice made here.
  Whether SFLRCDNBR(CURSOR) starts a page at 1, 6, 11 is a choice too.
- Records shown together are not checked against each other.
- REF and REFFLD: the field is kept; its length is not known, and that is said.
- Texts are plain ASCII, code page 037.
- The Terminal check is 24 by 80 only, and shows the screen as with every indicator off.
- Problems found in a source are said in English only; the view is also German.
