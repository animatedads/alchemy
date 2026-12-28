# CICS offworld — guest side (MVS 3.8)

Guest stubs for an EXEC CICS shape whose region lives on the host.
No CICS is manufactured in the guest: calls cross the Hercules
X'75' transport (`MASD75`, fixed version at
`~/workspace/mvs-mq/diagroot/mvs/asm/MASD75.asm` — retry reloads
every X75 register) on the `mvs.alchemy/1` wire, mirroring
`MQ370.asm`/`DB370.asm` frame building. Host `127.0.0.1`, port
`X'90D3'` in the MASD75 control block, as MQ/DB2.

## Files

- `CICS370.asm` — library. Link with `MASD75`.
- `CICSTEST.asm` — sample transaction in batch dress; prints each
  step to SYSPRINT, WTO `CICSTEST ALL PASS` / `CICSTEST FAIL`
  (failing RESP on SYSPRINT, RC 8).
- `CEMT370.asm` — admin batch, SYSIN cards to SYSPRINT.

Not assembled here (no IFOX00 in this environment); sources are
kept to ≤71 columns, no continuation cards, mirroring MQ370.

## Entries (OS linkage, R1 parm list, RESP last)

Generic, DFHEI1-style:

```
DFHEI1 / CICEXEC (FUNC,NAME8,KEY,KEYLEN,DATA,DATALEN,RESP)
```

`FUNC` is a fullword wire op 4608–4630 (1–23 accepted, +4607).
`NAME8` is 8-byte EBCDIC blank-padded. `KEY`/`DATA` are bytes as
given. `KEYLEN`/`DATALEN` fullwords: length in for input ops,
capacity in for output ops, actual length out. `RESP` is a
DFHRESP code (0 NORMAL, 13 NOTFND, 14 DUPREC, 16 INVREQ,
17 IOERR, 20 ENDFILE, 22 LENGERR, 23 QZERO, 27 PGMIDERR,
28 TRANSIDERR, 36 MAPFAIL, 44 QIDERR).

Convenience: `CICCONN(REGION8,RESP)`,
`CICSTART(TRANSID8,DATA,DATALEN,RESP)`,
`CICREAD/CICWRITE/CICREWR/CICREADN(FILE8,KEY,KEYLEN,DATA,DATALEN,RESP)`,
`CICDEL/CICSTBR(FILE8,KEY,KEYLEN,RESP)`, `CICENDBR(FILE8,RESP)`,
`CICWQTS/CICRQTS/CICWQTD/CICRQTD(QUEUE8,DATA,DATALEN,RESP)`,
`CICDQTS(QUEUE8,RESP)`, `CICLINK/CICXCTL(PROG8,DATA,DATALEN,RESP)`,
`CICRETN(DATA,DATALEN,RESP)`, `CICSYNC(RESP)`, `CICROLL(RESP)`,
`CICSMAP/CICRMAP(MAP8,DATA,DATALEN,RESP)`,
`CICADMIN(DATA,DATALEN,RESP)`, `CICDEFN(NAME8,DATA,DATALEN,RESP)`,
plus local `CICDISC(RESP)` (BYE + transport close, no wire op)
and `CICRESP2(RESP2)` (header reason from the last wire call).

One connection per address space, static state, not reentrant.
CONNECT is explicit; other ops before CONNECT return RESP 16.
RETURN/XCTL end the task host-side but leave the transport up.
Queue names are 8 bytes (the NAME8 contract), not real-CICS 16.

Local RESP: 16 bad op / not connected / already connected,
22 key >255 or data >1600 (ADMIN/DEFINE text >256),
17 transport broken (RESP2 = MASD75 error, connection cleared
so a fresh CONNECT can be attempted).

## Wire contract (host side must match this)

48-byte ALCH header as MQ370: total length +8, request number
+24, op halfword +32, **status +36 = RESP**, reason +40 = RESP2,
payload length +44. HELLO op 1 (NAME tag) before CONNECT 4608;
BYE op 19 on CICDISC.

Ops: 4608 CONNECT, 4609 START, 4610 READ, 4611 WRITE,
4612 REWRITE, 4613 DELETE, 4614 STARTBR, 4615 READNEXT,
4616 ENDBR, 4617 WRITEQTS, 4618 READQTS, 4619 DELETEQTS,
4620 WRITEQTD, 4621 READQTD, 4622 LINK, 4623 XCTL, 4624 RETURN,
4625 SYNCPOINT, 4626 ROLLBACK, 4627 SENDMAP, 4628 RECEIVEMAP,
4629 ADMIN, 4630 DEFINE.

Payload typed values in this order, absent parm = absent tag:

| tag | type | value |
|---|---|---|
| HANDLE | 6 | 4 bytes; every op after CONNECT. Stored from the CONNECT reply if returned, else 0 |
| NAME | 2 char | ccsid 819 + ASCII; EBCDIC name translated, trailing blanks trimmed |
| KEY | 1 bytes | key as given |
| KEYLEN | 3 u32 | key length / READNEXT capacity |
| LENGTH | 3 u32 | data length or capacity, capped 1600 |
| DATA | 1 bytes | record/commarea/map/queue data as given; sent for START, WRITE, REWRITE, WRITEQTS, WRITEQTD, LINK, XCTL, RETURN, SENDMAP |
| DATA | 2 char | ADMIN/DEFINE only: command/definition text, EBCDIC→ASCII in the guest, trailing blanks trimmed |

Replies: header status is RESP. A `DATA` tag is copied back for
READ, READNEXT, READQTS, READQTD, LINK, RECEIVEMAP, ADMIN,
DEFINE; a `KEY` tag for READNEXT. Type 2 replies are translated
ASCII→EBCDIC (ccsid prefix skipped), type 1 copied raw.
Truncation sets DATALEN/KEYLEN to the actual length and RESP 22
if it was 0. Pure output ops with no DATA tag set DATALEN 0;
LINK/ADMIN/DEFINE keep the input length. Reply payload must be
≤2000 bytes or the guest fails the call with RESP 17.

## CICSTEST expectations of the host

DEFINE `FILE CUSTFILE KEYLEN(4) REPLACE` succeeds on rerun
(REPLACE honoured or DEFINE idempotent); WRITE/READ/REWRITE by
4-byte key; READ missing key RESP 13; browse from key `0001`
returns both records then RESP 20; READQTS after DELETEQTS
RESP 23; READQTD returns the written item; ROLLBACK discards an
uncommitted WRITE; DELETE + SYNCPOINT sticks. No INQ1
transaction, LINK program or map is assumed to exist, so START,
LINK/XCTL and SENDMAP/RECEIVEMAP are not exercised by the sample.

## CEMT370 sample SYSIN

```
DEFINE FILE(CUSTFILE) KEYLEN(4) REPLACE
CEMT INQUIRE FILE(CUSTFILE)
CEMT INQUIRE TRANSACTION(INQ1)
CEMT SET FILE(CUSTFILE) OPEN
END
```

DEFINE cards go as op 4630 with the parenthesised name; all other
cards go verbatim as ADMIN op 4629 text for the host to parse.
Reply text prints in 80-byte lines; nonzero RESP prints
`DFH37006E ... RESP=` and sets RC 8, later cards still run.
DCBs omit BLKSIZE (OPEN/JCL supplies it); add
`DCB=(RECFM=FB,LRECL=80,BLKSIZE=800)` on SYSIN/SYSPRINT if the
installation wants it pinned.
