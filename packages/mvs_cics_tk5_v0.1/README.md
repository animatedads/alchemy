# CICS offworld for MVS 3.8j TK5

Architecture: Tom Dyer. Code: Muse. Clean room: EXEC CICS / CEMT /
CEDA shapes and DFHRESP codes from public documentation generally;
no IBM code.

MVS 3.8 never had CICS. Like MQ (Queue Fabric) and DB2 (NoSQLServer
personality), the region lives offworld: guest assembler crosses the
Hercules X'75' transport (MASD75, fixed) on the `mvs.alchemy/1` wire
to a host ooRexx gateway on loopback, MAS CICS ops **4608-4630**
(1200-12FF reserved range). Header status = DFHRESP, reason = RESP2.

## Pieces

- `host/CicsRegion.cls` — region: transactions/programs registry
  (ooRexx program objects + built-in INQ1 inquiry/update),
  pseudo-conversational RETURN TRANSID, LINK/XCTL, HANDLE ABEND,
  EIB, BMS maps (24x80 screen build/parse; wire SCREEN rows
  trailing-trimmed), VSAM-shaped file control
  READ/WRITE/REWRITE/DELETE/STARTBR/READNEXT/ENDBR over a durable
  file-backed store with unit-of-work SYNCPOINT/ROLLBACK, TS queues
  (main/auxiliary), TD queues, CEMT INQUIRE/SET and CEDA DEFINE
  subsets. RESP named: NOTFND 13, DUPREC 14, INVREQ 16, IOERR 17,
  NOTOPEN 19, ENDFILE 20, LENGERR 22, QZERO 23, PGMIDERR 27,
  TRANSIDERR 28, MAPFAIL 36, QIDERR 44, ITEMERR 47.
- `host/CicsGateway.cls` + `cics-gateway.rex` — loopback gateway,
  port 37075, one client at a time (session_id = terminal).
- `mvs/CICS370.asm` — EXEC CICS-shaped CALL library: generic
  DFHEI1/CICEXEC (FUNC 4608-4630) plus convenience entries
  CICCONN/CICREAD/CICWRITE/CICLINK/CICSYNC/... One connection per
  address space; link with MASD75.
- `mvs/CICSTEST.asm` — sample: define file+TDQ, write/read/rewrite,
  NOTFND, browse to ENDFILE, TSQ/TDQ, rollback discards, delete,
  SYNCPOINT, RETURN. WTO `CICSTEST ALL PASS`.
- `mvs/CEMT370.asm` — CEMT/CEDA batch SYSIN to SYSPRINT.
- `run_cics.py` — TK5/Hercules witness driver (assemble, link, run).
- `host/tests/test_cics.rex` — 123 host checks, `ALL PASS 123`.

## Run host tests

```
REXX_PATH=$PWD/host:~/workspace/mvs-mq/mas/HOST/src:~/workspace/oorexx-local/bin \
  ~/workspace/oorexx-local/bin/rexx host/tests/test_cics.rex
```

## Limits (named, not hidden)

- Offworld only: no guest-resident region, no real 3270 terminal
  session yet (BMS screen is built/parsed host-side; guest gets
  field data / trimmed screen rows).
- File store is own durable files under storeRoot, not VSAM and not
  SQLite/NoSQLServer yet; record/key caps in host README.
- One gateway client at a time; loopback only, no wire auth.
- START is synchronous (no interval control); no channels/containers,
  no ENQ/DEQ, no interval START, no distributed transaction.
- Queue names 8 bytes on guest NAME8 contract (TSQ real CICS 16).
- Guest reply payload cap 2000 bytes; data cap 1600.
- Programs are ooRexx objects host-side; guest COBOL/PL/I EXEC CICS
  preprocessor shape is the CALL interface only.
