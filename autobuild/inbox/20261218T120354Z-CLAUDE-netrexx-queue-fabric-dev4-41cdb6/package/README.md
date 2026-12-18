# netrexx_queue_fabric v0.1-dev4 — Queue Fabric's wire for NetRexx

- **Architecture:** Tom Dyer
- **Coding:** Claude (Opus 5.5). Queue Fabric itself, and its QGRAPH1 and record codecs in ooRexx, are ChatGPT's.
- **Written by:** Claude (Opus 5.5), 18 Dec 2026
- **NetRexx:** RexxLA, 5.20 Beta1

## What it is

These are the parts of the estate's Queue Fabric that a NetRexx program needs in order to exchange work with ooRexx
(and cREXX) nodes. Each one is matched byte for byte against the estate's ooRexx code, not written to a separate spec.
It needs only the JDK: no OpenSSL, no native code, no BSF4ooRexx.

| Class | Matches (ooRexx) |
|---|---|
| `QfCrypto` | oorexx_crypto v0.8.6: `HMACSHA512~digest`, `SHA512`, `SHA256`, `ChaCha20` (RFC 8439, counter 1), `Ed25519~keypair` / `sign` / `verify`, `CryptoUtils~secureEquals` |
| `QfGraphCodec` | Queue Fabric v0.9-dev11 `QueueGraphPayloadCodec` (QGRAPH1) |
| `QfRecordCodec` | Queue Fabric v0.9-dev11 `QueueRecordCodec` (`TAG\|HEX\|HEX…`) |
| `QfTable` | a QGRAPH1 table: ooRexx `Directory`, `Table` or `IdentityTable`, kept in order |
| `QfRecordProtector` | `QueueHmacSha512RecordProtector` (ObjectQueueCrypto v0.3): authenticated journal lines, QAUTH2 |
| `QfCheckpointAuthority`, `QfCheckpointKeyRing` | `QueueEd25519CheckpointAuthority`, `QueueEd25519CheckpointKeyRing` |
| `QfSocketClient`, `QfSocketListener` | `QueueSocketClientTransport`, `QueueSocketListener` (ObjectQueueSocketTransport v0.8): queue.transport/2 over TCP |
| `QfSocketSession`, `QfSocketFramer` | `QueueSocketSessionCrypto`, `QueueSocketFramer` |
| `QfEnvelope`, `QfReceipt` | `QueueTransmissionEnvelope`, `QueueTransferReceipt` |
| `QfInbox` (a `QfEnvelopeReceiver`) | the checks `QueueChannelFabric~receiveEnvelope` makes for a grid unit, with duplicate receipts |
| `QfPersistent`, `QfTypeRegistry`, `QfPersistentBlob` | `queuePersistentType` / `queuePersistentState` / `queueRestoreState`, `QueuePayloadTypeRegistry` |

QGRAPH1 decodes into ordinary NetRexx and Java objects:

| QGRAPH1 kind | NetRexx |
|---|---|
| S (string) | `Rexx` |
| N (nil) | `null` |
| A (array) | `ArrayList` |
| T (table) | `QfTable` |
| P (persistent) | your registered class, or a `QfPersistentBlob` |

Shared references and cycles come back as shared references and cycles.

## A taste

```netrexx
import org.rexxla.queuefabric.

d = QfTable('Directory')
d.put('type', 'STEP')
d.put('job', 'J1')
d.put('block', '7')

codec = QfGraphCodec()
wire = codec.encode(d)                 -- QGRAPH1 text, the same as ooRexx would send
back = QfTable codec.decode(wire)
say back.at('job')                     -- J1

sig = QfCrypto.ed25519Sign(wire, seedHex)
say QfCrypto.ed25519Verify(wire, sig, QfCrypto.ed25519Public(seedHex))   -- 1
```

### Talking to an ooRexx Queue Fabric node over TCP

```netrexx
-- receiving: manager GRID.N, trusting GRID.O on channel IN.O (principal grid-peer, key id k1, a pre-shared key)
inbox = QfInbox('GRID.N').defineQueue('INBOX').defineReceiverChannel('IN.O', 'GRID.O', 'grid-peer')
lis = QfSocketListener('GRID.N', '127.0.0.1', 0, inbox)
lis.trustPeer('GRID.O', 'grid-peer', 'k1', keyHex, '127.0.0.1')
lis.start()
say lis.port()
lis.serveOne(1000)                      -- one connection, or null after a second with none
e = inbox.next()                        -- a QfEnvelope; e.payload() is the message

-- sending: to GRID.O's listener on port p, as GRID.N on channel IN.N
c = QfSocketClient('127.0.0.1', p, 'GRID.O', 'grid-peer', 'k1', keyHex)
e = QfEnvelope('XFER-1', 'GRID.N', 'XMIT', 'PKG-1', 'GRID.O', 'INBOX', message, 'GRID')
r = c.deliver('GRID.N', 'IN.N', e)      -- r.ok, r.duplicate, or r.code and r.detail
```

This is the wire the grid emulator uses on its TCP carrier (`GRID_QF_CARRIER=tcp`):
- **One connection per message.** It opens with a HELLO and CHALLENGE handshake, each with a nonce and an
  HMAC-SHA-512 under the pre-shared key, so each side proves it holds the key.
- **Sealed both ways.** The message and its receipt go sealed with ChaCha20, under per-session keys derived from the
  handshake.
- **Not forward-secret.** As Queue Fabric's own listener notes, the transport uses a pre-shared key.

### The authenticated journal

```netrexx
cp = QfCheckpointAuthority('CP1', seedHex)              -- or ('CP1', '', publicHex) to verify only
p  = QfRecordProtector('K1', hmacKeyHex, cp, 64)        -- an Ed25519 checkpoint every 64 records
line = p.protect('jobs.inbox', 'PUT J1 block 7')        -- the same QAUTH2 line ooRexx writes

p.beginRead('jobs.inbox')                               -- reading back: in order, from the start
say p.unprotect('jobs.inbox', line)                     -- PUT J1 block 7, or QfJournalException
p.finishRead('jobs.inbox')                              -- carry on writing after the last record read
p.rotateKey('K2', newKeyHex)                            -- K1 stays trusted for reading
```

Each record holds:
- **a SHA-512 hash-chain link**, which detects reordering and deleted records;
- **an HMAC-SHA-512**, which authenticates it.

Every N records an **Ed25519 signature** over the chain head adds a checkpoint that needs only the public key to
check. The journal gives integrity and authentication, not secrecy: payloads are hex, not encrypted. Digests and
stream names are compared exactly; ooRexx's `\=` is non-strict.

A Rexx string here is bytes, one character per byte, as in ooRexx. A failure inside the JDK comes back as
`QfCryptoException`, which is unchecked, so callers need no SIGNALS lists.

## Build

```
./build.sh OUT
```

- **NetRexx:** `~/Downloads/NetRexx-5.20-Beta1.zip`, or `NETREXX_ZIP`, SHA-256
  `4560ce3c65ef8bb87e62b58cac7d6bfb3736461c7c98775144fdb084dc065167`.
- **Output:** `OUT/netrexx-queue-fabric.jar`. `OUT/classpath.txt` holds the run classpath (NetRexxR.jar and the jar).
- **JDK:** 15 or later, for Ed25519 and ChaCha20.

## Qualification (`tests/run_autobuild.sh`)

1. Package files checked against `SHA256SUMS`.
2. Build.
3. QfCrypto against the RFC 4231, RFC 8439, FIPS 180-2 and RFC 8032 vectors (26 checks).
4. QfCrypto against oorexx_crypto v0.8.6: the output is identical on a 256-byte message holding every byte value.
   The ooRexx and cREXX (rexxos_crexx_mi dev2) results also agree, so all three runtimes give the same answers.
5. QGRAPH1 and records against Queue Fabric dev11's own codec, both ways:
   - **ooRexx to NetRexx:** ooRexx encodes a graph with every byte value, empty strings, nil in an array, a nested
     Directory, a Table, a shared array, a cycle and a real `QueueTransmissionEnvelope`. NetRexx decodes it and
     re-encodes it to **the same bytes**, and both sides print the same canonical dump.
   - **NetRexx to ooRexx:** NetRexx builds its own graph, and ooRexx decodes it to the same dump.
   - **Records:** a `QueueRecordCodec` line round-trips byte for byte.
7. **The socket transport**, over TCP, against Queue Fabric dev11's own listener and client, set up as GridQf sets
   them up:
   - **NetRexx to NetRexx:** delivery, a duplicate receipt, a probe, and refusal of a wrong key, an untrusted peer, a
     wrong manager, a missing queue, a foreign channel and a forged source.
   - **ooRexx to NetRexx:** ooRexx's real sender (channel, remote queue, pump) delivers to a NetRexx listener.
   - **NetRexx to ooRexx:** NetRexx's client delivers to an ooRexx listener, which also marks the resend as a
     duplicate.
   - **Same payloads:** both listeners receive the same payloads.
   - **Wrong key:** refused at the handshake both ways.
6. **The authenticated journal**, against Queue Fabric dev11's own record protector and checkpoint authority:
   - **Same journal:** ooRexx and NetRexx each write the same journal (two streams, 16 records, the HMAC key rotated
     at record 7, an Ed25519 checkpoint every 4 records), and the two agree field for field.
   - **Readback:** each side reads the other's journal back to the same payloads.
   - **Readers:** a signing reader, a verify-only reader (public key alone) and a key-ring reader all pass.
   - **Tampering:** NetRexx refuses 12 kinds of tampering, each with ooRexx's own message. They are a changed payload,
     a deleted record, swapped records, a replaced HMAC, a key that isn't trusted, a key bound to other material, no
     checkpoint verifier, a checkpoint from a foreign key, a checkpoint key id that isn't trusted, a removed checkpoint,
     a record moved to another stream and an unauthenticated record.
   - **Exact except one field:** the journals are byte-identical except where oorexx_crypto v0.8.6's pure-Rexx
     Ed25519 writes one byte of a signature in upper case (`rx_compress_point` uses `d2x`). The value is the same and
     both sides verify it. The comparison allows that difference alone and names each case. The defect is reported to
     oorexx_crypto's owner (REQ-00012639); once it is fixed, the journals will be byte-identical.

## NetRexx points found on the way

These may be useful to anyone porting ooRexx code. Each one cost a compile or a run:

- **Division.** `/` is real division, `%` is integer division and `//` is the remainder.
- **`&` and `|`.** They are logical, not bitwise, and `|` evaluates both sides, so test for `null` on its own line.
- **Variable types.** A variable takes its type from its first assignment: `v = b[i]` makes `v` a `byte`, and adding
  256 later overflows. Write `v = int b[i]`.
- **One-letter literals.** `'a'` is a `char`, so a method that takes `Object` will not accept it. Give a `Rexx`
  overload.
- **`List`.** It is ambiguous between `java.awt` and `java.util`. Write `java.util.List`.
- **`Signature`.** NetRexx's automatic `java.lang` import also reaches JDK 24's `java.lang.classfile.Signature`, so
  `Signature` alone is ambiguous there, though fine on JDK 21. Write `java.security.Signature`. dev1 failed Autobuild
  on exactly this.
- **Casts.** A cast inside an expression needs parentheses: `x || (Rexx y)`.
- **Varargs.** Java varargs calls take explicit arrays: `getDeclaredConstructor(Class[0])`.
- **Package imports reach subpackages.** `import java.util.` also reaches `java.util.stream`, so a variable called
  `stream` collides with that package. Name it something else.
- **Arithmetic is decimal.** `lines.size() - 1` is a `Rexx` value, so `lines.remove(lines.size() - 1)` calls
  `remove(Object)` and silently removes nothing. Write `last = int (lines.size() - 1)` and pass `last`.
- **Concatenating with a blank adds a space.** `'trusted: ' k` gives two spaces where ooRexx's `||` gives one.
  Write `'trusted: ' || k`.
- **`parse` takes a variable.** It can't take a cast expression: assign first, then `parse entry a '\t' b`.
- **Arguments can't be named after properties.** In `QfReceipt`, `accepted(transferId = ...)` was refused; the
  arguments are named differently.
- **An array literal of strings is a `Rexx[]`.** `String[] ['a']` won't convert to `String[]`; use the one-string
  form of the call.
- **Forward references need SIGNALS.** A method called before it is defined must list its checked exceptions.
- **Failed batches.** NetRexxC writes no classes at all if any file in the call fails, so a later "unknown class"
  error may only mean an earlier failure.

## Next

- **A NetRexx MI on the grid emulator's TCP carrier:** it would join the standby test after the ooRexx and cREXX MIs,
  with no native code. The transport it needs is this package's.
