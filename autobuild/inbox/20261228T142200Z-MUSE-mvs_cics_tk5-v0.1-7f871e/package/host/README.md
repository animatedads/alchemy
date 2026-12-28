# CICS offworld — host side

MVS 3.8j never had CICS. This is the host ("offworld") half of a CICS
personality for the guest, in the same shape as the MQ and DB2
personalities: the guest speaks MAS wire frames (`mvs.alchemy/1`,
`MasWire.cls` in `~/workspace/mvs-mq/mas/HOST/src/`) to a gateway on
loopback, and gets back DFHRESP codes, an EIB, and a 24×80 screen.
Guest-side assembler is separate work; this directory is host only.

Architecture: Tom Dyer. Code: Muse.

## Files

| File | What |
|---|---|
| `CicsGateway.cls` | Wire dispatch, ops 4608–4630, loopback server |
| `CicsRegion.cls` | The region: transactions/programs, files, queues, maps, EIB, CEMT/CEDA, built-in INQ1 |
| `cics-gateway.rex` | Runner: `cics-gateway.rex PORT STORE REGION MAXCLIENTS` (defaults 37075, `/tmp/mas-cics`, `CICS`, serve forever) |
| `tests/test_cics.rex` | 123 checks, prints `ALL PASS 123` |

Run the gateway (note `socket.cls` lives with the local ooRexx install,
hence the third `REXX_PATH` entry):

```
REXX_PATH=~/workspace/mvs-cics/host:~/workspace/mvs-mq/mas/HOST/src:~/workspace/oorexx-local/bin \
  ~/workspace/oorexx-local/bin/rexx ~/workspace/mvs-cics/host/cics-gateway.rex
```

Tests, same `REXX_PATH`:

```
~/workspace/oorexx-local/bin/rexx ~/workspace/mvs-cics/host/tests/test_cics.rex
```

The gateway serves one client at a time, like the MQ gateway. A frame's
`session_id` keys the terminal session (unit of work, browse cursors,
armed RETURN TRANSID, screen), so distinct session_ids are distinct
terminals even on one connection. `CONNECT` must come first; anything
else before it is refused `INVREQ` resp2=99.

## Wire contract

Request values are typed MAS values: `NAME` (char), `DATA` (bytes),
`KEY` (bytes), `OPTIONS` (uint32). Every response has header
`status=RESP`, `reason=RESP2`, and typed values:

- `DATA` bytes — record, commarea out, field `k=v` lines, or admin text
- `RESP`, `RESP2` uint32 — same as header status/reason
- `EIB` char — `k=v` lines: `EIBTRNID`, `EIBTASKN`, `EIBCALEN`,
  `EIBRESP`, `EIBRESP2`, `EIBFN` (the op), `EIBAID`, `EIBDATE`, `EIBTIME`
- `SCREEN` bytes — session 24×80 screen, rows trailing-trimmed LF-joined (pad rows to 80 to reconstruct; full 1920 would exceed guest reply buffer)
- `ITEM`, `NUMITEMS`, `KEY` where the operation produces them

Refusals are by name in `DATA`, e.g. `REFUSED UNKNOWN_OPERATION_9999`,
`REFUSED FILE_NOT_DEFINED TESTF`, `REFUSED UNKNOWN_COMMAND FROBNICATE`.

| Op | Name | Request | Notes |
|---|---|---|---|
| 4608 | CONNECT | NAME=region | Wrong region: INVREQ/98 |
| 4609 | START | NAME=transid, DATA=commarea | Synchronous; OPTIONS≠0 refused (no interval control) |
| 4610 | READ | NAME=file, KEY | |
| 4611 | WRITE | NAME=file, KEY, DATA=record | DUPREC if key exists |
| 4612 | REWRITE | NAME=file, KEY, DATA=record | NOTFND if absent |
| 4613 | DELETE | NAME=file, KEY | |
| 4614 | STARTBR | NAME=file, KEY=start key | Browse from key (≥), or start |
| 4615 | READNEXT | NAME=file | DATA=record, KEY=key; ENDFILE at end |
| 4616 | ENDBR | NAME=file | |
| 4617 | WRITEQTS | NAME=queue, DATA=item, OPTIONS=item | 0=append, n=rewrite item n; returns ITEM/NUMITEMS |
| 4618 | READQTS | NAME=queue, OPTIONS=item | 0=next in sequence for this session |
| 4619 | DELETEQTS | NAME=queue | |
| 4620 | WRITEQTD | NAME=queue, DATA=item | Queue must be defined |
| 4621 | READQTD | NAME=queue | Destructive FIFO; empty = NOTFND/25 (QZERO) |
| 4622 | LINK | NAME=program, DATA=commarea | DATA out = program's output |
| 4623 | XCTL | NAME=program, DATA=commarea | Transfer; task ends with that program |
| 4624 | RETURN | NAME=transid?, DATA=commarea, OPTIONS bit0=rollback | Arms pseudo-conversational next transaction |
| 4625 | SYNCPOINT | | Applies the session unit of work |
| 4626 | ROLLBACK | | Discards it |
| 4627 | SENDMAP | NAME=map, DATA=field `k=v` lines | Builds SCREEN |
| 4628 | RECEIVEMAP | DATA=`k=v` lines or 1920-byte screen, OPTIONS=AID, NAME=map? | Runs the armed RETURN TRANSID transaction with these fields, else returns parsed fields |
| 4629 | ADMIN | DATA=text | CEMT/CEDA subsets, HANDLE ABEND, ABEND |
| 4630 | DEFINE | DATA=text | CEDA DEFINE/DELETE subset |

AID encoding for RECEIVEMAP OPTIONS: 0=ENTER, 1–12=PF1–PF12, 13=CLEAR.

## RESP / RESP2

RESP is DFHRESP: NORMAL 0, NOTFND 13, DUPREC 14, INVREQ 16, IOERR 17,
NOTOPEN 19, ENDFILE 20, LENGERR 22, PGMIDERR 27, TRANSIDERR 28,
MAPFAIL 36, QIDERR 44, ITEMERR 47.

RESP2 detail codes: 0 generic; 1 file/map not defined (NOTOPEN/MAPFAIL)
or unknown operation (INVREQ); 2 file closed / program defined but not
loaded (PGMIDERR) / commarea too long (LENGERR); 3 file disabled /
program disabled / key too long; 4 file readonly; 5 transaction
disabled; 6 START options unsupported; 7 abend (INVREQ, code in DATA);
8 HANDLE ABEND syntax; 9 browse not started; 10 unknown/unsupported
admin command; 11 bad DEFINE; 12–14 INQ1 input errors; 25 QZERO;
98 unknown region; 99 not connected / internal fault (IOERR).

Limits: commarea and queue item ≤ 8192 bytes (LENGERR beyond), record
≤ file RECLEN, key ≤ KEYLEN. Names are 1–8 chars `A-Z 0-9 @ # $`
(queues 16), uppercased.

## Semantics worth knowing

- **Files** are VSAM-shaped KSDS: key → record bytes, exact-key READ,
  ordered browse. The record is stored as given; by convention it
  includes the key (INQ1's CUST record does). WRITE/REWRITE/DELETE are
  journalled in the session unit of work: reads see your own writes,
  other sessions don't, SYNCPOINT applies, ROLLBACK discards. Task
  termination (program end, RETURN) syncpoints; an abend rolls back;
  disconnect rolls back. A LINKed program's return does **not**
  syncpoint the caller's unit of work.
- **TS queues** are created dynamically by WRITEQTS. `MAIN` storage is
  volatile; `AUXILIARY` (via DEFINE) is durable. Sequential READQTS
  (OPTIONS=0) has a per-session cursor; explicit-item reads don't move
  it. TS/TD are not recoverable — not part of the unit of work.
- **TD queues** are intrapartition and must be defined first
  (`CSMT`/`CSSL` predefined); items are volatile across restarts.
- **Pseudo-conversational**: a program (or wire RETURN) arms
  RETURN TRANSID + commarea; the next RECEIVEMAP runs that transaction
  with the received fields and the saved commarea, under a new task
  number. PF3 in INQ1 ends the conversation.
- **Abend**: `task~abend('AEY9')`, ADMIN `ABEND AEY9`, or any program
  fault (ASRA, fault named in DATA). Rolls back, then runs the
  HANDLE ABEND program/label if registered (once; handler is then
  cleared). Response is INVREQ/7 with `ABEND=<code>` in DATA.
- **Maps**: named fields with row/col/len/attr (`PROT`, `UNPROT`, `BRT`
  recorded, text screen only) and optional initial text for constants.
  SENDMAP places constants and field values (truncated to field len)
  on the 1920-byte screen. RECEIVEMAP accepts `k=v` lines (the guest
  already parsed its 3270) or a raw 1920-byte screen to extract by
  position. All-blank input with no armed transaction is MAPFAIL.

## Built-ins

- Transaction/program **INQ1**, map **INQMAP**, file **CUST**
  (KEYLEN 6, RECLEN 80; record = CUSTNO 6 + NAME 20 + BALANCE 10
  right-justified; seeded on first creation with 000001 ALICE EXAMPLE
  125.50 and 000002 BOB SAMPLE 42.00). START INQ1 → prompt screen;
  RECEIVEMAP with `CUSTNO`/`ACTION=I` inquires, `ACTION=U` with
  `NAME`/`BALANCE` updates or creates; NOTFND/MAPFAIL/INVREQ as
  appropriate; PF3 ends.
- Transactions **CEMT**/**CEDA**: commarea carries the command text.
- TD queues **CSMT**, **CSSL**.

## CEMT / CEDA subsets (ADMIN and DEFINE ops)

```
CEMT INQUIRE FILE(name) | FILE | TRANSACTION(name) | PROGRAM(name) | SYSTEM | TASK
CEMT SET FILE(name) OPEN|CLOSED [ENABLED|DISABLED]
CEMT SET TRANSACTION(name) ENABLED|DISABLED
CEMT SET PROGRAM(name) ENABLED|DISABLED
CEDA DEFINE FILE(name) KEYLEN(n) RECLEN(n) [READONLY]
CEDA DEFINE TRANSACTION(name) PROGRAM(pgm)
CEDA DEFINE PROGRAM(name)
CEDA DEFINE MAP(name) FIELD(name,row,col,len,attr[,initial]) ...
CEDA DEFINE TSQUEUE(name) STORAGE(MAIN|AUXILIARY)
CEDA DEFINE TDQUEUE(name)
CEDA DELETE FILE|TRANSACTION|PROGRAM|MAP|TSQUEUE|TDQUEUE(name)
HANDLE ABEND PROGRAM(name) | LABEL(name) | RESET
ABEND code
```

Bare `INQUIRE`/`SET` read as CEMT, bare `DEFINE`/`DELETE` as CEDA.
`PERFORM SHUTDOWN` and anything else is refused by name. DELETE removes
the definition only; a file's data is retained and reattaches if the
file is redefined. DEFINE PROGRAM with no registered ooRexx object is a
placeholder: LINK/START to it is PGMIDERR/2 until a program object is
registered under that name.

## ooRexx program hook

Host programs are ooRexx objects with a `run(task)` method, registered
with `region~registerProgram(name, obj)` /
`region~registerTransaction(transid, program)`. `run` must return a
value: `''`, or a directory with `data`/`resp`/`resp2`/`nextTrans`/
`nextComm` keys. The task object is the EXEC CICS surface; each call
returns a directory (`resp`, `resp2`, `data`, plus `item`/`numitems`/
`key`/`screen` where relevant) and updates the EIB resp:

```
task~read(file,key)  task~write(file,key,data)  task~rewrite(...)  task~delete(file,key)
task~startbr(file[,key])  task~readnext(file)  task~endbr(file)
task~writeqts(q,data[,item])  task~readqts(q[,item])  task~deleteqts(q)
task~writeqtd(q,data)  task~readqtd(q)
task~sendMap(map, fieldsDirectoryOrKvText)
task~link(pgm,commarea)  task~xctl(pgm,commarea)  task~returnTransid(name,commarea)
task~syncpoint  task~rollback
task~handleAbendProgram(name)  task~handleAbendLabel(methodName)  task~handleAbendReset
task~abend(code)  task~admin(text)
task~commarea  task~fields (map input directory)  task~dataOut  task~setResp(resp,resp2)
task~eibtrnid  task~eibtaskn  task~eibcalen  task~eibaid  task~eibresp  task~eibresp2
```

HANDLE ABEND LABEL names a method on the same program object, called
with a fresh task whose commarea is `ABEND=<code>`.

## Durable store

No SQLite; own files under the store root, all length-prefixed binary
(big-endian u32 lengths), written write-temp-then-rename:

- `defs.txt` — CEDA definitions as given, replayed at startup
  (files, transactions, program placeholders, maps, queues).
  Registered program *objects* are not persistable; re-register them.
- `files/<NAME>.dat` — KSDS records sorted by key:
  repeated `u32 klen, u32 dlen, key, record`. A torn tail is ignored.
- `tsq/<NAME>.dat` — auxiliary TS items: repeated `u32 len, item`.

Syncpoint applies the unit of work file by file; it is not atomic
across files. That, single-threaded serving, no interval control, no
security, and text-only BMS attributes are the honest limits of this
cut.
