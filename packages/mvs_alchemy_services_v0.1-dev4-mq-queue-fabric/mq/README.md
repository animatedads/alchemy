# MQ for MVS 3.8 — a queue manager it never had, via Queue Fabric

Architecture: Tom Dyer. Code: Muse. Clean room: MQI/MQSC shapes and
reason codes from public documentation generally; no IBM code.

MVS 3.8 never had MQ. This does not manufacture a queue manager.
ChatGPT's MVS Alchemy Services (MAS) already designed the crossing —
guest assembler over the Hercules X'75' TCP/IP instruction to a host
gateway on 127.0.0.1:37075, `mvs.alchemy/1` frames, MAS/MQ opcodes
4096-4100 reserved — but left it NOT_RUN live and the queue provider
in memory. This work finishes the crossing and binds the provider to
Alchemy Queue Fabric (`oorexx_queue_fabric` v0.9-dev15,
ObjectQueueManager), which keeps the messages durably and does
delivery. The same queues are then reachable from the other side —
AlchemyOS4's MQ personality, or any ooRexx program — so an emulated
S/370 can talk to an emulated OS/400 via Queue Fabric.

## What was broken in MAS as delivered (pre25)

Found by running MASLIVE live on TK5 under Hercules, which its
qualification records say was NOT_RUN:

1. **CONNECT S0C4.** MASD75 set the X'75' registers once before its
   connect-retry loop. STIMER clobbers R0/R1/R14/R15; R1 is the X'75'
   byte count, so the retry asked Hercules to copy a parameter-list
   address worth of bytes from a dummy byte. Fix: reload every X'75'
   register each try. (Diagnostic WTOs masked it by changing timing —
   the first connect returns -2 EINPROGRESS, STIMER, retry succeeds.)
2. **SEND never sent.** Hercules X'75' SEND (function 10) takes the
   socket in AUX1/R8, unlike CONNECT/BIND which pack it in the high
   halfword of R7. MASD75 packed it in R7 and zeroed R8, so every send
   was refused as not-a-socket. Fix: R7=10, R8=socket.

3. **Alignment padding inside wire templates.** MASLIVE's HEADTPL
   sat at an odd address, so the assembler padded before H'48' and
   F'1', shifting every header field; and each payload template's
   handle slot was DC F'0', padded to a fullword boundary inside the
   typed-value stream. The gateway quite rightly refused the result
   (header length 0, truncated typed prefix). Fix: DS 0F before
   HEADTPL, handle slots as DC X'00000000'.
4. **Return code in R9 across WTO.** MASD75 holds its return code in
   R9 across the CONNECT PASS WTO; zero it on the success return.

Fixes are in `mvs-fixed/` as fixed sources plus diffs against the
package; they belong upstream in mvs_alchemy_services. With them,
MASLIVE passes HELLO/PING/QUEUE live against the MQ gateway (Queue
Fabric durable); DATABASE/IMAP/SMTP/PATH are the original gateway's
personalities, not this one's.

## Pieces

- `host/MasQueueFabricProvider.cls` — Queue Fabric behind MAS's
  provider interface (put/get/depth) plus define/delete/list/browse.
  Permanent queues, persistent puts, durable journal under the store
  root, defined-names file beside it so MQOPEN can refuse undefined
  queues with 2085 after a restart.
- `host/MqGateway.cls` + `host/mq-gateway.rex` — stays up (the old
  gateway served one client), loopback only, port 37075. Existing
  QOPEN/QPUT/QGET/QDEPTH/QCLOSE ops keep working, now durable. MQ ops
  4112-4121: MQCONN, MQOPEN, MQPUT, MQGET (wait + browse), MQCLOSE,
  MQDISC, DEFINE, DELETE, DISPLAY, DISPLAY QMGR. Header status/reason
  are MQCC/MQRC: 2033, 2058, 2085, 2018, 2019, 2002, 2009, 2080.
- `mvs/MQ370.asm` — MQI library for MVS 3.8 assembler (CALLable from
  COBOL/Fortran by the same linkage): MQCONN, MQOPEN, MQPUT, MQGET,
  MQCLOSE, MQDISC, MQCMD (admin). MQOPEN takes a 48-byte name instead
  of a full MQOD — a documented subset. One connection per address
  space. Message data is bytes as given; EBCDIC text stays EBCDIC on
  the queue. Names go on the wire as ASCII.
- `mvs/MQSC370.asm` — MQSC-shaped batch commands on SYSIN, CSQ-style
  answers on SYSPRINT: DEFINE QLOCAL(name) [MAXDEPTH(n)] [REPLACE],
  DISPLAY QUEUE(name), DISPLAY QMGR, DELETE QLOCAL(name),
  START/STOP QMGR. Anything else refused by name.
- `mvs/MQTEST.asm` — guest test: connect, define, open, put, browse,
  get, empty-get 2033, leave one message for the OS/400 side, close.
- `tests/mq_client.py` — reference client for the MQ ops on the wire.

## Run

Host: `rexx mq/host/mq-gateway.rex 37075 /tmp/mas-mq ALCH` with
REXX_PATH naming mq/host, MAS HOST/src, queue fabric src,
alchemy_objects src, crypto src, ooRexx bin (socket.cls).
Guest: assemble MASD75 (fixed) + MQ370 + program on TK5, link
together, run. `../run_mq.py` does the whole thing: gateway, IPL,
MASLIVE, MQTEST, MQSC370.

## Limits, named

- Loopback only, no authentication on the wire (MAS route authority
  is a separate, unfinished binding). Do not expose the port.
- No syncpoint/unit-of-work verbs yet (Queue Fabric has UOW; MQCMIT/
  MQBACK are the obvious next ops), no MQMD fields beyond data
  (correlation/reply-to exist in Queue Fabric options, not yet on
  this wire), no trigger monitor, no channels from the MVS side
  (Queue Fabric channels exist host-side).
- MQGET wait is a host-side poll (50 ms), because Queue Fabric get
  never blocks.
- Frame limit 32K (MAS MAX_FRAME); message data must fit.
- One MVS connection per address space; gateway serves clients one
  at a time.
