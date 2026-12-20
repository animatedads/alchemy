# Rexx-tronics continuation state — v0.1-dev20

Rexx-tronics now has an explicit coherent freeze/restore boundary for long calculations.
It follows the Physics World rule: capture future-determining state, not an arbitrary object dump.

`TransientSolver~freeze` returns schema `rexxtronics.checkpoint/0.1`. The image includes the authoritative simulation clock and pending event queue, solver time/step/last solution/result history snapshot, exact component identity/kind/schema inventory, capacitor voltage history, inductor current history, 74HC logic propagation state, and feedback-regulator control state.

Restore is fail-closed. The complete component inventory and each component's continuation schema/kind are checked before live component state is changed. This prevents a checkpoint from being silently applied to a different circuit or incompatible state model.

The checkpoint is deliberately an in-memory semantic image. Durable storage/journaling is a separate adapter boundary so Journal Pointed State can persist this image without Rexx-tronics inventing a second journal authority or a private incompatible codec.

Qualification includes a deterministic continuation proof: run to T1, freeze, run to T2, restore T1, run again to T2, and compare future-determining capacitor state and simulation time. The existing persistent-stepper, RC and inductor qualifications remain green.

For Physics-coupled runs, a later coordination layer should checkpoint Physics and Rexx-tronics at one shared simulation safe point and persist references to both domain checkpoints as one coupled journal point. Neither package should copy the other's state.

## dev21 — Journal Pointed State participant

`RexxTronicsJournalParticipant` wraps an initialized `TransientSolver`. Each
`capture` stores one dev20 coherent `RexxTronicsCheckpoint` as the replacement
value in a `JournalPointedState`. The adapter implements `journalPoint`,
`journalCanMoveTo`, and `journalMoveTo`, so it can be registered in the supplied
`StateOfNationController`.

The participant **does not own a controller**. A coupled simulation should
register Rexx-tronics, Physics, and other domains in the same external
`StateOfNationController`, then checkpoint only at a cross-domain safe point.
This prevents individually valid but causally inconsistent per-domain rewinds.

Journal Pointed State v0.1 explicitly defines itself as an in-process branching
history primitive. It does not replace durable freeze/export. Process-exit
pause/reload therefore remains a separate codec/store boundary over the coherent
Rexx-tronics checkpoint.
