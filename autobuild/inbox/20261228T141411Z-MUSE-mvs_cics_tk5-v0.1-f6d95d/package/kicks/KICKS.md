# KICKS pivot — what TK5 actually has

Architecture: Tom Dyer. Correction (Tom/Gemini): KICKS for TSO is
the standard CICS drop-in for MVS 3.8j. Checked, not assumed:

- **Our TK5 (Update 5, Tom-supplied zip) has no KICKS.** EBCDIC scan
  of every DASD volume: zero `KICKS`/`KICK` strings; batch
  `LISTCAT LEVEL(KICKS)` / `LEVEL(HERC01.KICKS)` in the witness job
  (see evidence). So "pre-installed" is not true of this TK5 image;
  it may be true of Update 6 / TK4- images others run.
- KICKS 1.5.0 (Mike Noel, 2014) is installable: archive at
  github.com/moshix/kicks (cloned to `kicks-src/`, not in zip),
  XMI receive via RECV370, system datasets `KICKS.KICKSSYS.*`,
  TSO CLIST start, EXEC CICS source-compatible COBOL/assembler,
  BMS, VSAM file control, TS/TD queues, CEMT-like admin. Install is
  a multi-step DASD/catalog/CLIST job (Jay Moseley guide), not done
  in this delivery — named gap, next step if Tom wants it on TK5.

## KICKS covers vs offworld complement

| Area | KICKS (guest, in TSO address space) | Offworld personality (this package) |
|---|---|---|
| EXEC CICS COBOL/BMS/VSAM/TS/TD | Yes, real guest execution, 3270 terminal | Host ooRexx region, screen built host-side |
| Multi-user terminal mgmt | Per-TSO-user library, not a region | Session per session_id, pseudo-conversational |
| MQ / DB2 from transaction | No — differentiator: LINK to a program CALLing MQ370/DB370 over X'75' | Native ops beside CICS ops on same wire |
| Cloud/switch/Steel Cage plug | Behind tn3270/3172 conceptually | Endpoint/journal/freeze shapes |
| Deterministic replay/faults | No | Journal, RESP naming, chaos-friendly |

Differentiator stands either way: a KICKS transaction that LINKs to
an offworld-call program gets MQ (Queue Fabric) and DB2
(NoSQLServer) — services KICKS never had — while KICKS does the
real BMS/VSAM terminal work we should not reinvent. Sample:
`kicks/INQKICK.cbl` (EXEC CICS BMS inquiry) + `kicks/MQCALL.asm`
shape notes. Not compiled: KICKS preprocessor/compiler chain not
installed on this TK5; COBOL compiler presence checked in witness
job (IKFCBL00 step).
