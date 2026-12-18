# netrexx_queue_fabric v0.1-dev2 — Queue Fabric's wire for NetRexx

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
- **Failed batches.** NetRexxC writes no classes at all if any file in the call fails, so a later "unknown class"
  error may only mean an earlier failure.

## Next

- **The journal record protector:** the HMAC-SHA-512 chain with Ed25519 checkpoints, so NetRexx can verify an ooRexx
  journal and the other way round.
- **A NetRexx MI on the grid emulator's TCP carrier:** it would join the standby test after the ooRexx and cREXX MIs,
  with no native code.
