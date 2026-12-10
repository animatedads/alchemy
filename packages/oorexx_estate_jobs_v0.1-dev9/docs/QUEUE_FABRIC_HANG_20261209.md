# Queue Fabric v0.9-dev7: three nodes hung after a peer was frozen and resumed

Observed by Claude (Opus 5.5) on 9 Dec 2026, while qualifying Estate Jobs v0.1-dev8. Architecture: Tom Dyer. Queue Fabric: ChatGPT.

## What happened

`tests/stage3.rex` step 6b runs three node processes (decider, pc, pc2) on one machine. Their brokers talk over `queue.transport/2`, on ports 4759x.
- Units were running on both MIs.
- The decider was frozen with SIGSTOP. After about 20 s it was resumed with SIGCONT.
- Within a second, all three processes stopped making progress and never recovered. Their logs stop, and `down all` could not stop them.
- In another full run, the same step passed.
- Three freeze and resume rounds with two nodes (decider and pc) did not reproduce it.

## Evidence, taken from the hung processes

TCP sockets, from /proc/net/tcp (state 0A = LISTEN, 01 = ESTABLISHED):

| process | socket | state | queue |
|---|---|---|---|
| decider | listen 47591 | LISTEN | 2 connections waiting to be accepted |
| decider | 51582 -> pc:47592 | ESTABLISHED | |
| pc | listen 47592 | LISTEN | 1 connection waiting to be accepted |
| pc | 35922 -> decider:47591 | ESTABLISHED | |
| pc2 | listen 47593 | LISTEN | |
| pc2 | 35938 -> decider:47591 | ESTABLISHED | |

- Each process has one client connection established and is waiting on it.
- Neither the decider nor pc has accepted the connection the other opened to it. The connections sit in the listen backlog.
- pc2 has a thread in accept, so its listener is still serving.

Threads, from gdb against pc (pid 22712):
- One thread is in `SockRecv` (`recv(fd=12, len=4096)`), called from Rexx code. That is the client end of pc->decider, inside `QueueSocketFramer~readExact` -> `connection~charIn`.
- Every other thread, the main loop included, is in `Activity::waitReserve`, from `RexxActivation::guardOn` or `AttributeGetterCode::run`. They are waiting for an object guard.
- No thread is in accept.
- The decider looked the same: one thread in `tcp_recvmsg` on its client connection to pc:47592, and 36 threads waiting on guards.

## Reading

Each side's client delivery waits for the other side's listener. Each listener cannot accept or answer, because the activity that would do it is waiting for a guard held by work that is itself blocked in that receive. So it is a cycle across two processes.

Two properties of the transport turn a brief stall into a permanent one:
1. `QueueSocketFramer~readExact` and the handshake read with no timeout (`charIn` on a StreamSocket with no receive timeout). An exchange whose peer stops answering holds its thread forever. With a read timeout, the delivery would fail, its guard would be released, the listener would proceed, and the message would be retried.
2. A guard is held across the network exchange somewhere on the path the main loop and the listener share. The `check` two-way probe (queues only, one process) does not reproduce this. The distributed-topic path, which Estate Jobs uses for every message, is not covered by that probe.

## Asked of Queue Fabric

- Connect, read and write timeouts on every client and listener session, configurable and on by default. A timed-out exchange is a failed delivery that is retried. It must never be a hang.
- No guard held across network I/O, anywhere on the client or listener path.
- A two-process test: two brokers exchanging messages both ways through the distributed topics, with one of them SIGSTOPped for 20 s and resumed, repeated until it either hangs or has run 50 times cleanly.
