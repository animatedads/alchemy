# Socket write compatibility

Queue Fabric v0.9-dev15 preserves the queue.transport/2 wire protocol.
StreamSocket charOut has returned different numeric values across ooRexx builds.
For StreamSocket instances the framer calls it once and checks its completion condition and READY:
description. A NOTREADY or syntax condition or non-ready state fails the write.
No bytes are retransmitted on an ambiguous failure. The channel retains the
unacknowledged transfer for its normal retry path.

The deadline stream also implements the charOut completion contract. Its
monotonic deadline and socket send loop remain unchanged. The new contract
test covers both numeric conventions and failure conditions. Existing native
socket transport, security and deadline gates remain enabled.

The default dev13 QueueSocketByteStream continues to use Socket~send byte counts.
This change also covers injected streams that implement the StreamSocket contract.

Other queue adapters retain the bytes-remaining contract and may make partial progress. The existing partial-write test remains mandatory.
