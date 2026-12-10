# alchemy_rto_pair v0.1-dev1: the RTO2 LIVE/SPARE pair as a runtime that does not know its transport

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), Estate Jobs chat, 10 Dec 2026.
The protocol is the grid emulator's (rexxos_grid_emulator, Claude (Opus 5.5), grid chat).
The core is `alchemy_rto_core` v0.1-dev6, unchanged (dev3 by ChatGPT; dev4 to dev6 by Claude).
Crypto: `oorexx_crypto_v0.8.6` through `foreign.openssl.crypto`.

## Why

Tom Dyer, 9 Dec 2026: jobs run on RTO2 with failover. The LIVE mirrors every committed step
to a SPARE that holds state and runs nothing. When the LIVE is lost the SPARE is promoted at
a higher epoch from its last commit, a new SPARE is brought up, and the job does not notice.

`alchemy_rto_core` has the pieces (envelopes, fencing, promotion). The code that drives them
existed only inside the grid emulator's MI class and inside the QEMU failover packages. This
package is that driver on its own, so that one implementation can be required by anything
that runs a pair: Estate Jobs over Queue Fabric first. It speaks the grid emulator's message
types and fields, so the two can be compared line by line (REQ-00009343).

## Use

```rexx
live  = .RTO2PairLive~new(part, partId, sender, sealer [, protection [, resendSeconds]])
spare = .RTO2PairSpare~new(part, partId, sender, verifier)
```

**The part** is any subclass of `AlchemyClusteredApp` that also answers `finished`,
`proposeNext` (the next step as a state image; changes nothing), `commitMirrored(state, seq)`
and `commitLocal(state)`. The grid emulator's `ClusterPart` is one.

**The sender** is any object that answers `pairSend(toRole, type, partId, fields)`, where
toRole is `SPARE` or `LIVE`. Delivery may lose, repeat or delay a message.

| LIVE | |
|---|---|
| `pairWith(now)` | a SPARE was hosted: send it a BASELINE; nothing steps until it answers |
| `step(now)` | `FINISHED`, `STOOD_DOWN`, `WAITING`, `SUSPENDED`, `ALONE` or `SENT` |
| `onAck(seq, epoch)` | `COMMITTED` (and a COMMIT goes to the SPARE), `IGNORED` or `REFUSED` |
| `onBaselineAck(seq, epoch)` | `PAIRED` or `IGNORED` |
| `tick(now)` | resends an image unanswered for resendSeconds (3): `RESENT` or `""` |
| `loseSpare` | the SPARE is gone; an uncommitted step is forgotten and proposed again |
| `onFenced(epoch)` | a higher epoch holds the part: `STOOD_DOWN` |

| SPARE | |
|---|---|
| `onImage(type, wire)` | `APPLIED`, `REPEAT`, or `REFUSED` and the `RTO_` reason; a refused image changes nothing and gets no answer |
| `onCommit(seq, epoch)` | `COMMITTED` or `REFUSED` |
| `promote(newEpoch, sender, sealer [, protection])` | the LIVE runtime that carries on from the last commit, or `.nil` if newEpoch is not higher |

Messages: `DELTA` and `BASELINE` carry `env`, `seq`, `epoch`; `ACK`, `BASELINE_ACK` and
`COMMIT` carry `seq`, `epoch`.

**Protection.** `REQUIRED` (the default): with no SPARE a step does nothing and answers
`SUSPENDED`. `PREFERRED`: the step is committed locally, answers `ALONE` and is counted.

**Who decides the LIVE is lost** is not in this package: heartbeats in the grid emulator,
Job-to-Node leases in Estate Jobs, the dead-MU quorum later. That authority calls `promote`
with an epoch higher than any the old LIVE held. Epoch fencing protects a pair from a deposed
LIVE; it does not by itself prevent two sides of a partition each believing they are LIVE.
That needs the authority to be single (a lease, a quorum).

## Tests

```
bash tests/run_tests.sh
```

`tests/pair.rex`, 39 checks, against a wire the test drives by hand (lose, repeat, alter).
A job that sums k*k for k = 1 to 12:
- undisturbed; `REQUIRED` and `PREFERRED` with no SPARE;
- a lost DELTA and a lost ACK: resent after 3 s, answered as a REPEAT, committed once;
- stray, late and wrong-epoch ACKs ignored;
- the LIVE lost with an uncommitted image at the SPARE: promotion at the old epoch refused;
  at epoch 2 the image is rolled back, a new SPARE is brought up from a BASELINE, the job
  finishes with the right sum, the promoted LIVE itself committed 7 steps, and every step
  1 to 12 was committed exactly once;
- the deposed LIVE's image and COMMIT refused (`RTO_FENCED`); told of epoch 2 it stands down;
- the LIVE lost after its own commit but before its COMMIT arrived: the step is redone;
- an altered image, a seal by an untrusted key, no seal, and another part's image: each
  refused, with the SPARE's state unchanged.

Every digest, seal and check in the tests must leave Runtime Reference evidence COMPLETED
by `foreign.openssl.crypto` (`alchemy_rto_core`'s `tests/RtoFastCrypto.cls`, read from that
package, not copied). Passed here on ooRexx 5.3.0.

## Not in dev1

- A part whose step has outside effects (the grid emulator's `DurablePart`: write-ahead
  intent, then the write). The step-fold contract only.
- Quorum. See "Who decides" above.
