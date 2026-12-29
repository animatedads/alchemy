# FLLOAD68 witnessed result — TK5 r6 via S370 dev16

Run 28 Dec 2026 (machine clock 27 Dec 2026), Claude S370 dev16
ooRexx machine, TK5 r6 volumes copied to scratch DASD, deck
submitted via 000C card reader. Full job spool extract:
`spool-FLLOAD68.txt`.

## Step return codes (JES2 job log, JOB 1 FLLOAD68)

```
10.21.16 JOB    1  FLLOAD68   DELSTEP             IDCAMS    RC= 0008
10.21.17 JOB    1  FLLOAD68   COB                 IKFCBL00  RC= 0004
10.21.17 JOB    1  FLLOAD68   LKED                IEWL      RC= 0000
10.21.18 JOB    1  FLLOAD68   GO                  FLLOAD68  RC= 0000
10.21.18 JOB    1  FLLOAD68   VERIFY              IDCAMS    RC= 0000
```

DELSTEP RC=0008 is the expected IDCAMS DELETE of a
not-yet-existing HERC01.FLYLO.PAXOUT on a fresh volume copy.

## Compiler (exact spool text)

```
  CB545 V2 LVL78 01MAY72                 IBM OS AMERICAN NATIONAL STANDARD COBOL                       DATE DEC 27,2026
*STATISTICS*     SOURCE RECORDS =   360     DATA DIVISION STATEMENTS =    65     PROCEDURE DIVISION STATEMENTS =   221
*OPTIONS IN EFFECT*     SIZE = 2097152  BUF = 1048576  LINECNT = 57  SPACE1, FLAGW,   SEQ,   SOURCE
*OPTIONS IN EFFECT*     NODMAP, NOPMAP, NOCLIST,   SUPMAP,   XREF,   LOAD, NODECK, APOST, NOTRUNC, NOLIB, NOVERB
*OPTIONS IN EFFECT*       ZWB
```

Diagnostics: warnings only (hence RC=0004), no E-level:

- `IKF5011I-W AN INTERMEDIATE RESULT OR A SENDING FIELD MIGHT
  HAVE ITS HIGH ORDER DIGIT POSITION TRUNCATED.` on cards
  124, 125, 126, 127, 330, 338, 343, 348, 353, 358 — moves of
  PIC 9(4) counters into PIC ZZ9 edited fields.
- `IKF4072I-W EXIT FROM PERFORMED PROCEDURE ASSUMED BEFORE
  PROCEDURE-NAME .` on cards 143, 146, 175, 185, 246, 254,
  266, 289, 309 — end of PERFORMed paragraphs; the assumed
  exit is the intended one.

First attempt (not in saved spool) abended COB S013-64
`IEC141I 013-64,IFG0196J,FLLOAD68,COB,SYSLIB,,,NULLFILE`
because SYSLIB was DD DUMMY; the compiler opens SYSLIB as a
PDS. Fixed to SYSLIB=SYS1.COBLIB, as in COBUCLG's link step.

## Link

IEWL LIST,XREF,LET RC=0000. CSECT FLLOAD68 length 2662,
runtime ILBODSP0/ILBOSTP0/ILBOWTB0 pulled from SYS1.COBLIB,
total length 2EA0, entry 00, no unresolved references.

## Run (REPORT + DISPLAY, exact spool text)

```
FLLOAD68 FLYLO PASSENGER LOADER FL-404
FLLOAD68 HEADER ROWS              1
FLLOAD68 DATA ROWS READ         180
FLLOAD68 PASSENGERS WRITTEN     180
FLLOAD68 ROWS REJECTED            0
FLLOAD68 CARD CHUNK ERRORS        0
FLLOAD68 DATA180 WRITTEN180 REJECTED  0 HEADER  1
```

180 passengers written, 0 rejected, seats unique (a duplicate
would have been rejected with SEAT DUPLICATE ON FLIGHT).

## Verify

IDCAMS LISTCAT: `NONVSAM ------- HERC01.FLYLO.PAXOUT`,
in-cat SYS1.UCAT.TSO, volser TSO002. PRINT CHARACTER COUNT(5)
shows records 001–005, seats 1A–1E, GBP transliteration
visible; lowercase EBCDIC prints as dots in IDCAMS CHARACTER
mode, the stored text is the assembled CSV verbatim.
IDCAMS maximum condition code 0.

## Not done

KICKS screens: no KICKS/CICS datasets exist on TK5RES,
TK5001 or TK5002 (checked offline with dasdls), so there is
nothing to run screens under. VSAM load (the modern FLLOAD
target) is also out of scope for this minimal loader; output
is the sequential PAXOUT dataset above.

## Overlay machine run (REQ-00016427 guide, 28 Dec)
AlchemyOS3xx overlays built from fresh TK5 r6 + KICKS xmi
(sha256 5e77e0e5...): check all volumes as published,
build 2m12, start 1m20, 10-logon/20-services/30-rexx/
40-kicks all works. FlyLo loader job on that machine
first rejected all 180 (v0.5 nested-IF ELSE pairing in
SEAT-ONE swallowed digit branch); fixed by SEAT-DIG/
SEAT-LET paragraphs. Rerun: COB RC0004, LKED/GO/VERIFY
RC0000, DATA180 WRITTEN180 REJECTED0 HEADER1.
Defective cards: 5AB, B5, age "1 2", FL-404X, long PNR
all rejected named; 1 good row written.
