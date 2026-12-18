# Queue Fabric: a simple guide

For Adrian Sutherland (cREXX) and Marc Remes (NetRexx).

- **Architecture:** Tom Dyer.
- **Queue Fabric (ooRexx):** ChatGPT.
- **netrexx_queue_fabric, this guide and its examples:** Claude (Opus 5.5), 18 Dec 2026.

Every example here runs, and `run_examples.sh` checks what each one prints. Autobuild runs it too.

## What Queue Fabric is

Queue Fabric is a message queue in the MQ style: queue managers, queues, and channels between managers. Two things set it apart:

- **It queues objects, not strings.** You put a Directory, Table or Array, nested as deep as you like. The other end gets the same object back. The codec (QGRAPH1) is plain text, and a NetRexx or cREXX program can read and write it.
- **Every call says who is calling** ("admin", "producer", "worker"), and each queue says who may do what (PUT, GET, BROWSE). Every call returns a result with `~ok`, `~code`, `~detail` and `~value`; nothing is raised at you.

The grid emulator uses it between each MI and its MU. A message such as HOST, DELTA or ACK is a Directory put on the other side's INBOX.

## The three steps

| Example | What it shows |
|---|---|
| `01_local_queue.rex` | One manager. Create a queue, grant rights, put an object, claim it, ack it. |
| `02_two_managers.rex` | Two managers in one process, joined by a channel. A put to a *remote queue* goes to the local transmission queue (XMIT). Pumping the *sender channel* moves it to the other manager's INBOX, which answers with a receipt. |
| `03_inbox.rex`, `03_send.rex` | Example 02 over TCP, with each manager in its own process. The channel calls are the same; only the transport differs. |
| `Inbox.nrx`, `Send.nrx` | Example 03 in NetRexx, with netrexx_queue_fabric. Any sender works with any receiver: ooRexx to NetRexx, NetRexx to ooRexx, or the same language at both ends. |

Read them in that order. Each is short and has no helpers beyond a five-line `must` routine.

### The names in example 03

Both ends have to agree on these. The grid uses the same pattern: `GRID.<unit>`, receiver channel `IN.<peer>`, principal `grid-peer`, key id `k1`.

| | Receiver (`03_inbox.rex`, `Inbox.nrx`) | Sender (`03_send.rex`, `Send.nrx`) |
|---|---|---|
| its manager | `QM.IN` | `QM.OUT` |
| the channel | receiver channel `TO.IN`, from `QM.OUT` | sender channel to `QM.IN`'s `TO.IN` |
| principal, key id | trusts `QM.OUT` as `demo`, key id `k1` | sends as `demo`, key id `k1` |
| the queue | `INBOX`; `demo` may PUT | remote queue `IN.INBOX` stands for `QM.IN`'s `INBOX` |
| the key | `QF_KEY`, from the environment | the same `QF_KEY` |

The shared key is 64 hex digits (32 bytes). It comes from the environment and never the command line, as the grid passes GRID_PSK to its MIs.

## The wire (queue.transport/2)

One TCP connection carries one delivery:

1. **HELLO, CHALLENGE.** Each side proves it holds the key: an HMAC-SHA-512 over a transcript with a fresh nonce from each side.
2. **Session keys.** Both derive session keys from the key and the transcript.
3. **DELIVER.** The message is sent sealed: ChaCha20 encryption and an HMAC tag. It holds a transmission envelope with the transfer id, source and destination, and the payload in QGRAPH1.
4. **RESULT.** The answer is sealed too, and carries a receipt. The sender checks that the receipt names its own transfer id and queue. A repeat of the same transfer id gets the first receipt back, marked duplicate, so a resend after a lost answer is counted once.

Frames are 8 hex digits of length, then the bytes. netrexx_queue_fabric's README sets out each record in full. Its code is matched byte for byte to the ooRexx transport.

A wrong key gets nowhere. The receiver refuses at HELLO and logs `HELLO_AUTHENTICATION_FAILED`. It closes the connection without answering, so the sender sees only that (`SOCKET_EOF`): an unauthenticated peer learns nothing. The last check in `run_examples.sh` shows this.

## Where cREXX and NetRexx stand

**NetRexx:** `netrexx_queue_fabric` (packages/netrexx_queue_fabric_v0.1-dev4) holds:

- the QGRAPH1 codec;
- the crypto, using the JDK's own;
- the journal (QAUTH2 records with Ed25519 checkpoints);
- the socket transport, both listener and client.

Its tests check each part against ooRexx. The NetRexx MI (`rexxos_netrexx_mi`) runs on it in the grid emulator and has taken over a job from an ooRexx MI.

**cREXX:** the cREXX MI (`rexxos_crexx_mi`) speaks Queue Fabric over XTP rather than TCP:

- `qgraph.crexx`: the codec;
- `qflink.crexx`: the envelope and records;
- `qfxtp.crexx`: the XTP session seal;
- `rx_xtp` and `rx_osslcrypto`: the providers.

That is the starting point for external cREXX tasks. Speaking TCP as in example 03 would need a socket provider for cREXX; nothing else changes. One known fault: `qgraph.crexx` and `qflink.crexx` use `c2x`/`x2c`, which work on characters, so any non-ASCII string is wrong on the wire. Adrian pointed out the cause; the fix (`bin2x`/`x2bin`) is due in cREXX MI dev3.

**JMS:** `oorexx_jms_queue_bridge` (packages/oorexx_jms_queue_bridge_v0.1-dev7-fb1, ChatGPT) is a side-by-side adapter between a JMS broker and Queue Fabric. It goes through BSF4ooRexx and keeps Queue Fabric itself pure ooRexx. It was built against Queue Fabric v0.9-dev4, and I have not run it for this guide.

## Running the examples

From a checkout of the Alchemy repository, with ooRexx, a JDK 15 or later, and the NetRexx 5.20 Beta1 zip in ~/Downloads:

```
bash packages/queue_fabric_guide_v0.1-dev1/run_examples.sh
```

The ooRexx examples need these on REXX_PATH, which `run_examples.sh` sets:

- Queue Fabric v0.9-dev11;
- alchemy_objects v0.8;
- oorexx_crypto v0.8.6 and its runtime.

The two ooRexx TCP examples install the OpenSSL crypto provider through the Foreign Runtime, as the grid emulator does, and print which provider they got. Without it, ooRexx's crypto runs in pure Rexx: the bytes are the same, but a connection takes about ten seconds instead of a fraction of one. The whole `run_examples.sh` takes about 10 s with the provider and about 90 s without.
