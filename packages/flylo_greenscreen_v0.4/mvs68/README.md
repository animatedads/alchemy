# FlyLo MVS68 — ANS COBOL loader on TK5 r6

Architecture: Tom Dyer.

`FLLOAD68.cbl` is a minimal ANS COBOL 1968-style rewrite of the
passenger-manifest part of `../mvs/FLLOAD.cbl` (which is modern
COBOL: EVALUATE, inline PERFORM, reference modification — none
of which the TK5 compiler accepts). FLLOAD68 uses only the 1968
subset: period-terminated sentences, PERFORM paragraph UNTIL
loops, OCCURS tables with subscripts for character access.

## Compiler found on TK5 r6

Inspected offline with Hercules `dasdls`/`dasdcat`/`dasdpdsu`
against `gddm-tk5/tk5-r6/mvs-tk5/dasd`:

- `SYS1.PROCLIB` (TK5RES): no COBOL proc.
- `SYS2.PROCLIB` (TK5RES): `COBUC`, `COBUCL`, `COBUCLG`,
  `COBULG`, `COBUPC`, `COBUPCL`.
- Compiler `IKFCBL00` (+ phases IKFCBL01/10/1B/20/30/40/50/51/
  60/6A/70) in `SYS2.LINKLIB`; runtime `ILBO*` in
  `SYS1.COBLIB`. COBUCLG runs `IKFCBL00` PARM
  `LOAD,SUPMAP,SIZE=2048K,BUF=1024K`, links with `IEWL`
  against `SYS1.COBLIB`, then GO. `make_deck.py` mirrors
  COBUCLG with explicit SYSPUNCH/SYSLIB DUMMY DDs (their
  absence is what made an earlier COBCHK probe RC=12, along
  with missing ENVIRONMENT/DATA divisions) and a named load
  member instead of RUN.
- No KICKS or CICS datasets on TK5RES/TK5001/TK5002, so no
  KICKS screens were attempted.

## Input / output

- `CSVIN`: 80-char cards, 3 per CSV record. Column 1 is the
  chunk number 1/2/3, columns 2–80 carry 79 chars of the CSV
  line from `../mvs/passengers-fl404.csv` (header + 180
  FL-404 LTN-AGP rows; CSV lines run to 206 chars, too long
  for one card). Pound sign transliterated GBP, n-acute to n,
  as in the OS4 PF load. 543 cards.
- `PAXOUT`: sequential `HERC01.FLYLO.PAXOUT`, FB 240 —
  3-digit sequence, blank, CSV text verbatim.
- `REPORT`: SYSOUT report — header/data/written/rejected/
  card-chunk-error counts, one line per reject with reason.
- Validation: 11 fields, flight FL-404, route LTN-AGP, PNR
  and passenger name non-blank, age numeric 0–150, seat row
  1–30 letter A–F, seat unique per flight (duplicate rejected,
  never written over). Every data record is counted written
  or rejected; the header is counted separately.

## Run

Claude S370 dev16 (`s370-dev16`, bits-test drive pattern,
gateway markers removed in `drive68.rex`), TK5 r6 volumes
copied to a scratch DASD folder so the originals are not
mutated. `make_deck.py` builds the deck (password read from
the existing TK5 harness, not stored here; `FLLOAD68.jcl` is
the template with a placeholder). Deck submitted via the
000C card reader; compile (IKFCBL00) + link (IEWL) + run +
IDCAMS verify in one job.

## Result

See `RESULT.md` for the witnessed compiler messages, step
return codes and counts from the spool.
