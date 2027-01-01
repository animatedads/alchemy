# AlchemyOS3xx

Version 0.1-dev7 (the emulator is v0.4-dev25, whose 3172 lets the workers of HTTPD take turns; the pair goes in turns of 1 ms since 0.1-dev6), an Autobuild package. It replaces the folder `alchemyos3xx/` at the root of the repository, which stays as it was on 31 December 2026 and is not changed any more.

Autobuild runs `sh run_tests.sh` only: it has no MVS. The runs on MVS named in this text were made by hand, on a computer with TK5. On 31 December 2026 the code of this version (that of commit 56c71e727b, with paths changed for its new place) ran `zos/probe.txt` and `zos/tasks.txt` on Hercules 3.13; see On Hercules. The other runs under Tested were made with earlier code.

MVS 3.8j as we want it, made on your own computer: the official TK5 of Rob Prins, plus a series of overlays.

- Architecture, name and the overlay idea: Tom Dyer.
- Code and this text: Claude (Opus 5.6), 28 December 2026.
- The machine: `ibm_4361_oorexx`, an S/370 in ooRexx, code Claude (Opus 5.6). Hercules is not needed; if you want the result on Hercules, see On Hercules.
- Everything the overlays build on is the work of others, see `CREDITS.md`.

**This folder has only our own scripts.** No volume, no track, no program of TK5, IBM, KICKS or anybody else is in it. You fetch those from their authors.

## What you need

| What | Where |
|---|---|
| ooRexx 5.3, source of 24 November 2026 (r13640) or later; an older one works but grows slow, see Room in the heap | `rexx` in the PATH |
| a clone of this repository | this folder is in its `packages/`; elsewhere, name the clone in `ALCHEMY_REPO_ROOT` |
| TK5 Update 6 | `mvs-tk5.zip` from https://www.prince-webdesign.nl/tk5 |
| g++ and the headers of ooRexx | not necessary, but about 13 times faster, see Tested |
| python3, sha256sum | python3 only unpacks the volumes once, `tools/unpack.py` says why |
| for `40-kicks` only | `kicks-tso-v1r5m0.xmi`, see there |
| 8 GB of memory, 3 GB of disk | |

## The commands

```
unzip mvs-tk5.zip -d TK5
sh aos.sh check TK5/mvs-tk5/dasd WORK        are these the volumes as Rob Prins published them?
sh aos.sh build TK5/mvs-tk5/dasd WORK        load MVS, apply the overlays, keep what they changed
sh aos.sh start TK5/mvs-tk5/dasd WORK        a fresh start with the changes; every overlay is checked
sh aos.sh verify TK5/mvs-tk5/dasd WORK       the same checks again, from the saved state, without a new start
sh aos.sh serve TK5/mvs-tk5/dasd WORK        3270 terminals at 127.0.0.1:3270; go on from the saved state
sh aos.sh plex TK5/mvs-tk5/dasd WORK                    two systems as a sysplex
sh aos.sh desk TK5/mvs-tk5/dasd WORK                    the two systems for people: terminals and consoles
sh aos.sh run TK5/mvs-tk5/dasd WORK OUT A.jcl B.jcl     card decks, any JCL
sh aos.sh try TK5/mvs-tk5/dasd WORK OUT A.jcl "D A,L;@B.jcl;$D I"   a deck, then commands at the console (@: one more deck); what the console said is OUT/try.console.txt, nothing is kept on disk
sh aos.sh pl1 TK5/mvs-tk5/dasd WORK OUT A.pl1 B.pl1     PL/I sources through the PL/I (F) compiler of MVS
```

`sh aos.sh list TK5/mvs-tk5/dasd WORK` shows the overlays. `build` takes names as well: `... WORK 10-logon 30-rexx`. If it stops, mend the cause and say `build` again; it goes on with the overlay that is missing.
A new terminal is empty until its first key: press CLEAR.

`run` needs `start` first. A deck may hold several jobs. For each one it writes the whole printout, `OUT/DECK.JOBNAME.prt`, and `OUT/DECK.codes` has a line for each job:
`PAYROLL COB=0000 LKED=0000 GO=0000`, `GO=ABEND S0C7`, or `NOT-RUN JCL error`. The name of the job is that of the deck, everything else of the JOB statement comes from your `jobcard.txt`.
All decks of one call run on the same system, and **nothing they change on the disks is kept afterwards**. The answer of the command is 0 when every job ran; codes and abends are answers, not faults.

`pl1` needs `start` first. For each source it compiles, links and runs, and writes `OUT/A.out` (what the program printed), `OUT/A.msg` (the messages of the compiler)
and `OUT/A.prt` (everything). The log has the codes, for example `A: PL1L=0004 LKED=0000 GO=0000`; `GO=2000` is a program that ended by the ERROR condition. The compiler reads
columns 2 to 72, so a longer line is refused. Every run begins from `WORK/aos.state`: what a job writes to disk is not kept. It needs `ibm_4361_oorexx` v0.4-dev19: before v0.4-dev18 no PL/I program compiled.

`WORK/jobcard.txt` must have your JOB statement, in one or two lines, with a user of your system:

```
//AOS JOB (1),'ALCHEMYOS',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1),
//             USER=yours,PASSWORD=yours
```

TK5 comes with users and passwords that are in its manual. Change them before anybody else can reach the system. `WORK` holds your password in clear text, also in printouts and states: keep it to yourself.

## The overlays

| Overlay | What it does | What it writes |
|---|---|---|
| `10-logon` | the logon screen, from `screen.map` | SYS2.MACLIB(TK5MLOG), SYS1.VTAMLIB(ISTNSC00) |
| `20-services` | HTTPD at 8080 and FTPD at 2121 come up at every start | SYS2.LINKLIB(X75OFFL), SYS1.PROCLIB(X75OFFL), SYS1.PARMLIB(COMMND75) |
| `30-rexx` | proves BREXX/370 3.1.0, which TK5 Update 6 has, and adds our exec AOS: `RX AOS` | SYS2.EXEC(AOS) |
| `40-kicks` | KICKS for TSO 1.5.0, EXEC CICS under TSO | HERC01.KICKSSYS.V1R5M0.*, HERC01.KICKS.V1R5M0.* on TSO002 |
| `50-sysplex` | AOSXCF: membership in a sysplex, takeover, locks and VSAM for all systems, switched while MVS runs | members of SYS1.LINKLIB, SYS2.PROCLIB, SYS1.PARMLIB(AOSGRS00) |
| `60-zos` | what z/OS has and MVS 3.8j has not: `ALLOCATE` of TSO with the operands of today, the operator's displays of z/OS (`D IPLINFO`, `D SYMBOLS`, `D PROG,APF`, `D XCF`..) | SYS1.LINKLIB(ALLOCATE, AOSZ), SYS2.CMDLIB(AOSALLO), SYS2.PROCLIB(AOSZ) |
| `70-jcl` | the JCL of z/OS: a converter in the reader of JES2 (`SET` and symbols, `IF/THEN/ELSE`, `INCLUDE`, procedures of `JCLLIB`, DFSORT, `&SYSUID`, DD keywords, `ICEGENER`, `IKJEFT1B`, block sizes, `JCLLIB`) | SYS1.LINKLIB(HASJES20) linked again; the old one stays as HASJESBK; SYS2.LINKLIB(AOSIF, AOSSORT) |

### How near to z/OS

`sh aos.sh zos TK5/mvs-tk5/dasd WORK` types what somebody who knows z/OS types, and puts the answer of this system beside the answer of z/OS: operator commands at the console, TSO commands and ISPF options
at a 3270 terminal of the Terminal Machine over TN3270, and jobs. `zos/probe.txt` is the table; a line is `KIND | what is typed | what z/OS answers | area`. The report is `WORK/zos.report.txt`, its last line the score.
`zos AREA..` runs some areas only (operator, sysplex, JES2, ISPF, TSO, RACF, network, JCL), `zos /TEXT` the lines with that text. The result is `WORK/zos.report.txt`; the whole answer of every line that is not the same is in `WORK/zos.detail.txt`. It can be run again on the same work folder. The answers of z/OS in the table are from the manuals as Claude remembers them, not measured on z/OS: correct them where you know better.
TK5 itself brings much of z/OS already, made by the MVS 3.8j community: ISPF 2.2 with a data set list and SDSF, RAKF, and mvsMF, with which the Zowe CLI and Zowe Explorer work (`--port 8080 --protocol http`).

### 60-zos

The rule of this overlay: the same as z/OS when that can be true, a plain statement when it can not. Nothing of MVS or of the community is changed; our program stands in front and hands on.

**`ALLOCATE` of TSO** (`allocate.asm`) takes what z/OS takes: `LRECL RECFM BLKSIZE DSORG KEYLEN BUFNO EXPDT RETPD` on the command itself (MVS 3.8j wants `ATTRIB` and `USING`: we do that and free the list),
`LIKE(model)` (record form, lengths, organisation, space and the number of directory blocks are read from the model), `DSNTYPE(LIBRARY)` (a PDS is made, and `AOSA004I` says that this system has no PDSE),
and `STORCLAS MGMTCLAS DATACLAS` (left out, `AOSA003I` says there is no SMS). A new data set without `BLKSIZE`, or with `BLKSIZE(0)`, gets the block size z/OS would work out: half a track of the device it came to lie on
(27920 for 80-byte records on a 3390), written into its label at once, because MVS 3.8j does not work it out when the data set is opened; such a data set stays allocated under `AOSDnnnn`, as it stays under `SYSnnnnn` on z/OS.
A command with none of these words goes to the command of MVS untouched, which is kept as `SYS2.CMDLIB(AOSALLO)`.

**The operator's displays** (`aosz.asm`). The started task `AOSZ` comes up with JES2 at every start. It puts a routine of 300 bytes into common storage, behind a subsystem of its own (`AOZH`), which MVS calls for every command.
The routine changes nothing: a display from its list is handed to `AOSZ` with the console that asked, and MVS is told that the command is done. A second routine (subsystem `AOZJ`, first in the chain) sees a command before JES2 does: a `$D` form of z/OS that this JES2 of 1977 does not know is written again, as the display it has or as `D JES2,word` for AOSZ. `P AOSZ` takes it out again; then MVS says `IEE305I COMMAND INVALID` as before.

| Typed | Answer | From where |
|---|---|---|
| `D IPLINFO` | `IEE254I`: when, release, device and volume of the IPL | the device the system was loaded from; the time is that of the start of JES2, MVS 3.8j keeps no other |
| `D SYMBOLS` | `IEA007I`: `&SYSNAME.` `&SYSCLONE.` `&SYSPLEX.` `&SYSR1.` | the system's name of SMF, the volume of the IPL, `LOCAL` or `AOSPLEX` |
| `D PARMLIB` | `IEE251I` | the catalog |
| `D PROG,APF` | `CSV450I`: the authorised libraries | the table of MVS |
| `D PROG,LNKLST` | `CSV470I`: the link list | `SYS1.PARMLIB(LNKLST00)` and the catalog |
| `D SMF` | `IEE974I`: `SYS1.MANX` and `SYS1.MANY`, which is active | the control block of SMF |
| `D XCF` | `IXC334I`: the systems of the sysplex, or `SYSPLEX LOCAL:` | the coupling facility of the emulator |
| `D GRS` | `ISG343I`, and in a sysplex what `AOSXCF` says of the locks | the same, and `F AOSXCF,STATUS` |
| `$D A`, `$D I`, `$D SPL`, `$D JOBQ` (written with the blank, as on z/OS) | the answer of JES2 in the form of z/OS: a job as `$HASP890 JOB(name) STATUS=(..),CLASS=,PRIORITY=,HOLD=` with its number in front, an initiator as `$HASP892 INIT(n) STATUS=,CLASS=,NAME=` and, when a job runs in it, `JOBID=`, the spool as `$HASP893 VOLUME(SPOOL0) STATUS=ACTIVE,PERCENT=` and `$HASP646`, nothing as `$HASP003 RC=(52)`; `$D JOBQ` shows the jobs only, also those whose output waits | what `$DA`, `$DI`, `$DQ`, `$DN` of this JES2 say; AOSZ catches the lines `$HASP000` and shows them again, two seconds later. `$DA`, `$DI`, `$DQ`, `$DN` written without the blank answer as they always did |
| `$DJ'name'`, `$AJ'name'`, `$HJ'name'`, `$CJ'name'`, `$PJ'name'` | the J is taken out: this JES2 writes `$D'name'`. The answer of `$DJ'name'` comes as `$HASP890`, or `$HASP003` when there is no such job | |
| `$D JOBCLASS(c)` | what `$DI` of this JES2 says: the initiators and their classes | |
| `$D MEMBER` | `$HASP673 MEMBER(name) STATUS=ACTIVE` for each system | the coupling facility of the emulator |
| `$D MASDEF`, `$D SPOOLDEF` | `AOSZ010I`: not in this JES2, and which displays it has | |
| `D J,name` | `IEE115I`: the job or task with that name, `J` or `S`, and its address space (`A=0004`), or `name NOT FOUND`; read from the table of the address spaces | less than z/OS shows: no step, no times. `D J,L` stays the list of this system |
| `D ASM` | `IEE200I`: the page data sets with how full they are, the device and the name, read from the tables of the paging supervisor | STAT is always OK |
| `D SMS` `D WLM` `D OMVS` `D TCPIP` `D IOS` `D LOGGER` | `AOSZ010I`: one line that says this system has none, and what does the work here | |

On a machine that is not this emulator `D XCF` and `D SYMBOLS` say `LOCAL`: the order to the coupling facility fails there and is caught.

**REXX in batch.** `//S1 EXEC PGM=IRXJCL,PARM='member arguments'` with `//SYSEXEC DD` works as on z/OS: our own `IRXJCL` in SYS2.LINKLIB finds the member in the libraries of SYSEXEC and gives it to BREXX/370, with the DD statements BREXX wants (STDOUT, STDERR, STDIN, RXLIB) when the JCL has them not. The step ends with what the exec ends with, and with 20 when the exec is not found (`AOSR001I` to `AOSR004I` say why). Two differences: what `SAY` writes is under the ddname STDOUT and not SYSTSPRT, and `PULL` reads STDIN and not SYSTSIN. The language is BREXX, so what BREXX does not have of TSO/E REXX is not here either.

**`LISTUSER`** (`LU`) with no operand says who you are, as on z/OS: `USER=name DEFAULT-GROUP=group`, `ATTRIBUTES=` (SPECIAL, OPERATIONS, AUDITOR or NONE), `LAST-ACCESS=` and `GROUP=`, read from the security block that RAKF made for the session at logon. It is less than RACF shows: no name, no owner, no password dates. `LISTUSER name` goes unchanged to the `LISTUSER` of RAKF (kept as SYS2.CMDLIB(AOSLU)), which answers in its own form. Before, `LISTUSER` alone stopped at the prompt `ENTER RAKF UserID -`.

**VSAM.** `DEFINE CLUSTER(NAME(..) .. VOLUMES(TSO001))` works at once, at READY and in IDCAMS, as somebody from z/OS expects: the overlay gives TSO001, TSO002 and TSO003 a VSAM space of 10 cylinders each in SYS1.UCAT.TSO. MVS 3.8j gives a cluster room only from such a space (or with `UNIQUE`); before, the answer was `INSUFFICIENT SUBALLOCATION DATA SPACE`. `VOLUMES` must still be written: there is no SMS to choose one.

**`CALL *(program)` is not here.** The terminal monitor of MVS 3.8j takes `CALL` into its own hands: a `CALL` of ours in STEPLIB, in the link list or in the place of the module itself never gets control (tried on 31 December 2026). It would need a change to the terminal monitor of IBM. Write `CALL 'library(program)'`.

**The score** of `sh aos.sh zos` with `60-zos` and `70-jcl`, 31 December 2026: 55 of 93 the same, 34 work with another answer, 4 missing (`zos/report-2026-12-31.txt`); without them 17, 21 and 51 (`zos/baseline-2026-12-29.txt`).

**Tasks.** `zos/tasks.txt` is a second table for the same tool: ordinary work on z/OS, typed as somebody (or an LLM) who knows z/OS types it, with nothing changed for MVS 3.8j: a library and a member, a REXX exec by name at the terminal and in batch, a CLIST, a keyed VSAM file, an assembler and a COBOL program, a job from the terminal and its output, the console, TSO every day. `sh aos.sh zos @zos/tasks.txt` runs it. The operator's work is in it too: a job that asks a question and waits, a job that is held; find them, release, cancel, purge; start a task; vary a device. On 31 December 2026: 36 of 39 the same (`zos/tasks-report-2026-12-31.txt`). What trips: Enterprise COBOL (`EXEC IGYWCLG` ends with 12 and the line `AOSN001I NO ENTERPRISE COBOL HERE: USE COBUCLG, THE COBOL OF 1972`; that compiler wants all four divisions and knows no `END-IF`), the form of `D R,L`, and `V dev,OFFLINE`, which says nothing here (this system says it when the device is next looked at; we add no line of our own). What the first pass found and is mended: a TSO step in batch that runs an exec had too little storage (`PGM=IKJEFT01` with no `REGION` gets `REGION=8192K` now, as `IRXJCL` does), and the assembler under its names of z/OS: `ASMAC`, `ASMACL`, `ASMACLG` (steps `C`, `L`, `G`) are procedures of ours in SYS2.PROCLIB that run Assembler XF. A job that does not end (it waits for a data set the terminal still holds) is cancelled and the table goes on.

**Commands of TSO that are not here** (`aossays.asm`, SYS2.CMDLIB(AOSSAYS) with its aliases). `ALTLIB`, `TSOLIB`, `PRINTDS`, `ISRDDN`, `NETSTAT`, `PING`, `OMVS` and the RACF commands `LISTDSD`, `SEARCH`, `RLIST`, `LISTGRP`, `SETROPTS`
answer with one line, `AOSA010I name IS NOT HERE:` and what does that work on this system (RAKF and its data set, `LISTALC STATUS`, `PRINTOFF`, the 3172), and end with 12, in place of `COMMAND NOT FOUND`.

### 70-jcl

JES2 itself takes the JCL of z/OS. Every card of every reader (the card reader, the internal readers that TSO `SUBMIT`, FTP and mvsMF write to, remote readers) is got by one routine of JES2's reader, `RGET` in HASPRDR.
The overlay copies that member from the system's own `SYS1.HASPSRC` into a temporary library with 26 cards of ours (`hasprdr.patch`), assembles it, and links it with the converter (`aosjcl.asm`) into `HASJES20`.

**The patch app** (`src/AosPatch.cls`) does that without a line of the source of JES2 in this folder. `hasprdr.patch` names the library and the member, holds the label and the fingerprint of the one card that is replaced (SHA-256 of its columns 1 to 71), the label that card gets, and our cards. At build time the app reads the member from the running system, finds the card by its fingerprint, numbers our cards in front of it, and gives the card back as the system has it, with the new label. If no card has the fingerprint, or more than one, this system has another JES2 source than the patch was made for: the build stops and nothing is changed. `sh aos.sh fingerprint VOL WORK SYS1.HASPSRC HASPRDR RGET` says the fingerprint of the card with a label, for whoever makes a patch for another level. `tests/test_patch.rex` tries the app without MVS.
`SYS1.HASPSRC` is not changed, nothing of JES2 is in this repository, and the JES2 as it was stays as `SYS1.LINKLIB(HASJESBK)`.

A statement that needs no change goes on as it came, card for card. A changed one is printed in the listing as comment (`***` and the old text, a password blanked) with the new statement behind it.

| z/OS | What MVS 3.8j gets |
|---|---|
| `// SET A=B,C='x y'`, then `&A`, `&A.` | the values; `&SYSUID` is the `USER=` of the JOB statement, `&SYSNAME` and `&SYSCLONE` as `D SYMBOLS` shows them |
| `NOTIFY=&SYSUID` | `NOTIFY=` that user; left out when the job names none |
| DD: `RECFM= LRECL= BLKSIZE= DSORG= KEYLEN=` | `DCB=(..)`, together with a `DCB=` that is there |
| DD: `DSNTYPE= STORCLAS= MGMTCLAS= DATACLAS= AVGREC= EATTR=` | left out |
| DD with `RECFM` and `LRECL`, new or `SYSOUT`, and no `BLKSIZE` or `BLKSIZE=0` | a block size: half a track, 27998 for `UNIT=3390`, 23476 for `UNIT=3380`, else 9442, which fits every disk of this system |
| `PGM=ICEGENER` `IKJEFT1A` `IKJEFT1B` | `IEBGENER` `IKJEFT01` `IKJEFT01` |
| `PGM=IRXJCL` with no `REGION` | gets `REGION=8192K`, which BREXX needs |
| `PGM=SORT` `ICEMAN` `DFSORT` | `AOSSORT`, which knows the statements of DFSORT (below) |
| JOB: `MEMLIMIT SCHENV SYSAFF SYSTEM JOBRC EMAIL LINES BYTES PAGES CARDS`; EXEC: `MEMLIMIT PARMDD` | left out |
| `JCLLIB ORDER=(a,b)` | left out as a statement; its libraries (four at most) are where `INCLUDE` and `EXEC name` look first |
| IEBCOPY without `SYSUT3` and `SYSUT4` | both are added to the step |
| `EXEC name` or `EXEC PROC=name`, when a library of `JCLLIB ORDER=` has that member | the member in front of the statement as a procedure in the stream (`//name PROC` .. `// PEND`), its cards converted too; once for each procedure in a job, eight at most, 360 cards each |
| `// INCLUDE MEMBER=name` | the cards of that member, converted like any others: first from the libraries of `JCLLIB ORDER=`, then from the procedure libraries of JES2 (`PROC00`); 400 cards at most, not one INCLUDE inside another |
| `// IF (cond) THEN`, `// ELSE`, `// ENDIF`, also one inside another | a step `AOSIFnnn EXEC PGM=AOSIF,PARM='cond'` in place of the IF; every step of the THEN part gets `COND=((0,NE,AOSIFnnn))`, of the ELSE part `(1,NE,AOSIFnnn)`, next to a `COND` it has |

**IF/THEN/ELSE.** MVS 3.8j has only `COND`, which can not say "the highest code so far" or "that step ran". So the condition is worked out by a step of its own: `AOSIF` (`aosif.asm`, in SYS2.LINKLIB)
reads from the job's step tables which steps ran, with what code, and which abended, and ends with 0 (true), 1 (false) or 16 (not understood: neither part runs). It writes `AOSIF010I TRUE: (cond)` into the job log.
It knows `RC`, `ABEND`, `ABENDCC=Sxxx|Uxxxx` and `RUN`, each with or without `step.` or `step.procstep.`, the comparisons as signs or words, `NOT AND OR` (`¬ & |`) and brackets.
What is different from z/OS: the job has these extra steps in its listing, and a later step with a `COND` test against 0 on all steps, such as `COND=(0,NE)`, sees the 1 of a condition that was false.

JES2 reads the member of an `INCLUDE` or of such a procedure itself, in its main task, so all of JES2 waits for those few milliseconds; a library that can not be allocated at once is passed over, never waited for.

**DFSORT.** The sort of MVS 3.8j knows `SORT FIELDS=(..)` and wants work files, a sort library and all attributes of `SORTOUT`. `AOSSORT` (`aossort.asm`, in SYS2.LINKLIB) reads `SYSIN` first.
A job with `SORTWK01`, or one that merges or has exits, and with no statement that only DFSORT has, is handed to the sort of MVS as before. Every other job AOSSORT does itself, in storage:

| Statement | What it knows |
|---|---|
| `SORT FIELDS=(p,l,f,o,..)`, `FORMAT=f`, `SORT FIELDS=COPY`, `OPTION COPY` | formats `CH BI FI ZD PD`, ascending and descending, twelve keys; records with the same keys stay in their order |
| `INCLUDE COND=(..)`, `OMIT COND=(..)` | `p,l,f,op,value` joined by `AND` and `OR`; `EQ NE GT GE LT LE`; the value is `C'..'`, `X'..'`, a number, or another field |
| `OUTREC FIELDS=(..)` or `BUILD=(..)` | fields `p,l`, `C'..'`, `X'..'`, `nX`, and `c:` for a column |
| `SUM FIELDS=NONE` | of records with the same keys the first stays |

`SORTOUT` needs no attributes: they come from `SORTIN` and `OUTREC`. Messages go to `SYSOUT` (`AOSS000I RECORDS IN n, OUT m`).
What it does not know it refuses with `AOSS002E NOT UNDERSTOOD` and code 16, never half done: `INREC`, `OUTFIL`, sums of fields, edit masks, conditions in brackets inside brackets, `MERGE` without the old sort's files.
The limit is the region: `SORTIN` is held in storage whole (`AOSS005E` when it does not fit). `sh tests/jcl/sorttest.sh VOLUMES WORK OUT` runs seven such steps.

Never: `BPXBATCH`, `IRXJCL`.
`sh tests/jcl/jclconv.sh VOLUMES WORK OUT` runs the converter outside JES2 on a deck of cards.

### 50-sysplex

`sh aos.sh plex` starts two systems, TK5R and TK5S, on one clock with a coupling facility made of ooRexx: one JES2 spool, TSO001 to TSO003 as common disks with their catalog SYS1.UCAT.TSO, everything else private to each.
A catalog and the volumes it owns are shared together or not at all: with the catalog on a private disk each system would keep books of its own on the same files.
It takes three to five minutes with the block engine. Both show **PLEXISH** on their logon screen while the locks hold for all systems.

| At the console of either system | |
|---|---|
| `F AOSXCF,GLOBAL` | locks (ENQ) and VSAM hold for all systems; the names that count are in SYS1.PARMLIB(AOSGRS00) |
| `F AOSXCF,LOCAL` and `F AOSXCF,LOCAL,FORCE` | back to MVS as it was |
| `F AOSXCF,STATUS`, `P AOSXCF` | how it is; goodbye |

A system that dies is cut off after about 6 seconds, and the other one takes its jobs (`/*JOBPARM RESTART=Y`) after about 24. On a machine without a sysplex the same AOSXCF says so and ends.
**The proof is a ticket office** (`tests/plexsale.sh`): 900 seats in one VSAM file, three sellers on each system, each thinks 30 ms with the seat in hand.

| 29 December 2026, v0.4-dev21 | tickets | sold twice | |
|---|---|---|---|
| both systems, locks for all | 900 | 0 | |
| the same without the locks | 2056 | 1156 | the control |
| one system loses its power: TK5R 4 times, TK5S 4 times, all within 33 ms | 900 each time | 0 | its sellers go on at the other system |
| TK5R dies with a seat in its hands | 900 | 0 | the others wait 6 seconds, then the seat is sold to somebody else |
| it dies after the seat is written and before the ticket is printed, each system once | 899 | 0 | one seat in doubt: taken, and no ticket. Nobody else gets it |

The last line is not a fault of the sysplex: a file and a printer are not one act. A real seller keeps a journal and looks there when it is started again. After a system died, its VSAM files are still marked as open: `VERIFY` first.

What was tested, and what is not covered, is in docs/SYSPLEX.md of the emulator. **It is an experiment: do not trust it with anything you cannot lose.**

**The desk.** After `plex`, `sh aos.sh desk TK5/mvs-tk5/dasd WORK` keeps both systems running by the clock on the wall. 3270 terminals: TK5R at 127.0.0.1:3270, TK5S at 127.0.0.1:3271, CLEAR first. In the window itself:

| Type | |
|---|---|
| `R d a,l` or `S $DA` | a command or an answer for the console of TK5R or TK5S |
| `pull S` | TK5S loses its power. `pull S checkpoint`: at the worst moment for JES2 |
| `load S` | it is switched on again, once TK5R has said `AOSX011I ... TAKES OVER`; a member again after about a minute |
| `look` | how far each one is, and who has reserved a common disk |
| `loud`, `quiet`, `end` | every line of both consoles, or what matters; `end` keeps both in `WORK/plex/desk.plex`, Ctrl-C keeps nothing |

A user can be logged on at one system only: `IKJ56425I LOGON REJECTED, USERID HERC01 IN USE`. That is the rule `GLOBAL SYSIKJUA *`. When his system dies he can log on at the other one.

**The web and FTP servers have one door in front of both systems** (with overlay 20-services): 8080 and 2121 at 127.0.0.1. Whoever comes there is given to the system with the fewest connections, of those that live and whose server listens;
one that has only just begun to listen comes last. When a system dies, what it was sending breaks off, and everybody after that goes to the other one. Each one also has ports of its own: TK5R 8081 and 2122, TK5S 8082 and 2123.
A page takes HTTPD nine million instructions, about a second. More than two at a time at one system starve one another, because MVS gives the processor to the first task that wants it; that is so with a single system, too.
**Open:** on 29 December 2026 a page took 10 to 30 seconds in the first minute and a half after a system had come back, with an idle processor. With full room this was not seen again on 31 December (40 pages, half in 1.9 s, the slowest 6.4 s); with `S370_ROOM=2000000` half took 12 s. Whether that was the cause on the 29th is not known.
**Room in the heap.** Under a steady load of pages the emulator grows slower when ooRexx has little room: with `S370_ROOM=2000000` or `0` half of the pages took 3 to 4 s at first and 6 to 10 s two minutes later, and `TEST=deskweb` ended FAIL. With 10,000,000, which it takes by itself when 6 GB are free, half took 1.8 to 2.2 s for four and a half minutes and the test ended PASS. 5,000,000 (3 GB free) began to slip after two minutes. So leave `S370_ROOM` alone and have 6 GB free; `aos.sh` says so when it is set lower. 
**Speed, 0.1-dev6.** Two systems, two clients asking for pages without a pause, ooRexx 5.3.0 r14545, 1 January 2027, run in turns on one computer: half of the pages took 1.5 s with 0.1-dev5 and 0.88 s now, 36 and 56 pages in 25 s. The pair is up in 69 s, before 90 s. The emulator has a fifth of a processor to spare then: what is left is the time MVS and its HTTPD take. Two things did it: turns of 1 ms in place of 0.3 ms (`src/AosPlex.cls`), and one way to the channel for a socket call in place of three (`guest/x75offl.asm` of v0.4-dev24). The first works at once; for the second delete the layers and `build` again, an old WORK goes on with the old handler.
**Use a newer ooRexx.** The cause is a fault in the storage allocator of older ooRexx: bug #2187, mended by Josep Maria Blasco in r13640 (24 November 2026), so it is in today's 5.3.0 and 5.4.0. All runs above were made with r13196, which has it. When ooRexx had passed over more than 100 free blocks it walked the whole rest of the chain; we counted up to 65 million steps in about ten seconds. On 1 January 2027 we built both branches from the GitHub mirror (5.3.0 of r14545, 5.4.0 of r14549), again with `S370_ROOM=2000000`: half of the pages took 1.8 to 2.1 s with 5.3.0 and 1.9 to 2.3 s with 5.4.0 for two minutes; r13196 on the same morning went from 2.1 to 2.9 s in 75 seconds. `run_tests.sh` ends PASS with both, `TEST=deskweb` with 5.3.0. `rexx -v` of a build from a git mirror says r0, so go by the date of the source.
0.1-dev3 blamed other things here: that was wrong, its runs were made with 2,000,000.
**No page waits for half a minute any more, 0.1-dev7.** HTTPD has three workers, and MVS gave the processor to the first of them as long as it had something to send, which was always: a page of another stood for 25 s with TK5S dead, for 27 s with six clients. A trace of the socket calls of each task showed it. The 3172 of v0.4-dev25 now tells a sender to try again when another worker is left behind; its README has the rule. TK5S dead, two clients: the slowest page took 2.1 s, before 12.5 s. Six clients at both systems: 5.3 s, before 27 s; half of the pages take 2.1 s then, before 0.9 s, and as many come in all. Nothing has to be built again for it.
Jobs are spread by the one spool: of twelve jobs read in on TK5R, TK5S ran four.

`TEST=deskweb sh tests/desk3270.sh` asks for pages without a pause while TK5S dies and comes back.
`tests/desk3270.sh` is a person with two terminals: he works at TK5R while TK5S loses its power, is loaded and comes back. TK5R answers a TSO command in 0.3 to 0.5 seconds all the time, 2.9 at worst.

### 40-kicks

KICKS is by Mike Noel. Its licence lets you use it free, and lets others pass it on only complete, without cost, and never as single parts in a public repository. So it is not here.
Take the complete package `kicks-tso-v1r5m0.zip`, for example from https://github.com/moshix/kicks, **read `kicks-license.txt`**, and put `kicks-tso-v1r5m0.xmi` into `WORK`. The overlay checks its SHA-256 and does as jobs what the Installation Guide says for Turnkey MVS.
Then, at TSO: `EXEC 'HERC01.KICKSSYS.V1R5M0.CLIST(KICKS)'`. PF1 is help, KSSF ends it.

## How it works

1. MVS runs on the volumes of TK5, which are never written: changed tracks stay in the machine.
2. An overlay submits its jobs through the card reader.
3. The tracks they wrote are kept in `WORK/layers`, one file for each volume. At every start they are laid over the volume; each track carries a sum of what must be below it.
4. Delete `WORK/layers` and you have TK5 again.
5. To apply an overlay once more, for example after you changed it, delete its line in `WORK/layers/applied.txt` and say `build` again.

`WORK/layers` has pieces of TK5's own libraries, and of KICKS if you applied it. **Never publish `WORK`.** `.gitignore` leaves it out if it is in this folder and is called `work`.

## An overlay of your own

A folder `NN-name` in `overlays` with `Overlay.cls`, a class `Overlay` that is a subclass of `AosOverlay`:

- `title`, and `needs` for overlays that must be there first
- `run`: `self~build~submit(NAME,CARDS)` runs a job without your having to give its JOB statement, stops if a step ends above 0, and answers what it printed
- `units`: the volumes whose changes are kept; 0390 if you say nothing
- `configuration` and `replies`: more lines for the machine and for the console
- `check`: on the freshly started system, `.true` if it works. `self~build~machine` is the machine, with its panels

## Tested

On 28 December 2026 with `ibm_4361_oorexx` v0.4-dev16 (`build`, `start`), v0.4-dev17 (`start`) and v0.4-dev19 (`verify`, `pl1`) on two processors of an ordinary cloud computer, from the official volumes of TK5 Update 6 (every checksum right), with an empty `WORK`:

| What | Result |
|---|---|
| `build`, all four overlays | 4 minutes; 24 tracks of TK5RES, 6 of TSO001 and 612 of TSO002 changed |
| `start` | a fresh IPL, then every overlay is checked: 10-logon, 20-services, 30-rexx and 40-kicks work |
| the check of 40-kicks | what a person does at a terminal: logon, KICKS, its first screen, KSSF, READY |
| `pl1`, v0.4-dev19 | four small programs: conditions with ONCODE and ONSOURCE, FIXED DECIMAL division, FIXEDOVERFLOW, a program with syntax errors; 7 to 11 seconds each |
| all five overlays from nothing, v0.4-dev21, 29 December 2026 | `build` 160 seconds, `start` one minute, then every overlay is checked: all work |
| `plex`, v0.4-dev21 | two systems in 3 minutes: both in the sysplex, locks for all systems, PLEXISH on both logon screens |
| `TEST=deskweb desk3270.sh`, v0.4-dev23 | TK5S dies and comes back while pages are asked for without a pause: at most one breaks off at the moment of the cut. With both systems 15 or 16 connections each |
| `desk3270.sh`, v0.4-dev23 | two terminals, one system dies and comes back while a person works at the other: 6 minutes, all as it should be |
| `desk3270.sh` and `TEST=deskweb`, 0.1-dev6, v0.4-dev24, 1 January 2027, from a new `build` | PASS, with FTP; after the return of TK5S 92 pages in 90 s |
| a variable-length sort (`RECFM=VB`), 31 December 2026 | 4 records in, 4 out, in order |
| a fresh IPL, v0.4-dev23 | 30 seconds until MVS is complete; the emulator does not stare at a channel any more |
| `run`, v0.4-dev21 | a deck of four jobs: one good with cards that look like a job in DD DATA, one without its data set, one with a JCL error, one with a program that is not there; each answer as it should be |
| `sh run_tests.sh` | the parts that need no MVS |

The times need the block engine of the emulator, which `aos.sh` builds once if there is g++ and the headers of ooRexx are found (`OOREXX_HOME`). Without it the result is the same, and `start` takes 10 to 15 minutes instead of one or two.

## On Hercules

The overlays are built on `ibm_4361_oorexx`. The result can be taken to Hercules.

```
sh aos.sh hercules TK5/mvs-tk5/dasd WORK OUT                     volumes and a configuration in OUT
sh aos.sh witness  TK5/mvs-tk5/dasd WORK OUT                     the same, then zos/probe.txt is typed at that Hercules
sh aos.sh witness  TK5/mvs-tk5/dasd WORK OUT @zos/tasks.txt      the tasks table
```

Then, in `OUT`: `hercules -f alchemyos3xx.cnf`, at its panel `ipl 390`, and 3270 terminals at 127.0.0.1:3275.

`witness` starts Hercules itself. `OUT` must not exist, or must not hold a configuration from before.
**Never publish `OUT`.** It is TK5 with the overlays in it.

Run on 31 December 2026 with Hercules 3.13 (the Debian package), Claude (Fable 5.2 and Sonnet 5.6):

| Table | On the 4361 | On Hercules 3.13 |
|---|---|---|
| `zos/probe.txt` | 55 of 93 the same, 34 other, 4 missing | 55 the same, 34 other, 4 missing: the same verdict in every row (`zos/hercules-report-2026-12-31.txt`) |
| `zos/tasks.txt` | 36 of 39 | 37 of 39 (`zos/hercules-tasks-report-2026-12-31.txt`). The row `D R,L` differs: on the 4361 a reply was still outstanding when it ran |

What is not the same as on the 4361:

- The TCP services of `20-services` are not there. Under Hercules 3.13 the HTTPD of TK5 ends with S0C1: it uses an instruction that this Hercules has not.
- The configuration names the processor 3033, 16 MB, S/370.
- Only Hercules 3.13 was run.

If a Hercules still runs, it holds the ports 3275, 3276 and 3505. A new one then comes up **without its card reader** (`IEE025I UNIT 00C HAS NO PHYSICAL PATHS`). `witness` refuses to start in that state; by hand, stop the old one first.

## Limits

- Made and tested with TK5 Update 6 of 30 November 2026 only. Other volumes are reported by `check`; `build` goes on with a warning.
- The console and TSO still say TK5. Only the logon screen says AlchemyOS3xx.
- Overlays go on top of each other and cannot be taken out one by one: delete `layers` and `build.state`, and build again.
