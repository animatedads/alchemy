# Rexx-tronics Intentions — v0.1-dev26

Rexx-tronics is a domain capability provider, not a natural-language dispatcher.
The estate Intention Service owns interpretation, clarification, policy and READY
gating. Rexx-tronics owns the live electrical/electronic objects and whether an
operation is meaningful against them.

Discovery is refreshed for every proposal. A removed meter/pickup/control therefore
cannot remain actionable because an earlier conversation mentioned it. Structured
plans retain native ooRexx target objects rather than serialising them into strings.

Initial capability vocabulary is deliberately small: OBSERVE, READ, SELECT,
SET_TONE and SET_VOLUME. Future instrumentation, journal, simulation and explanation
capabilities should be discovered from the actual objects present in the simulation.

## dev27 experiment plans

`RexxTronicsExperimentPlan` groups discovered native-object proposals into an
ordered experiment.  It validates the complete plan against the current live
workspace before the first step, so a topology change cannot leave a half-run
experiment based on stale discovery.  READ steps capture typed Rexx-tronics
values; mutation steps remain READY-gated and execute through the domain
provider.  The plan deliberately does not own journal authority: checkpoint /
rewind will be composed with the shared external StateOfNationController.

## dev28 — journal-aware experiments

A workspace entry with kind `STATE_OF_NATION_CONTROLLER` dynamically exposes `CHECKPOINT` and `REWIND`. These actions operate on the existing shared `StateOfNationController`; the intention layer does not own a journal or create a private rewind authority.

`CHECKPOINT` returns the native `StateOfNationCheckpoint` object as an experiment observation. A later `REWIND` proposal carries that same object as its value. This deliberately preserves the ooRexx object graph across discovery, planning, execution and observation.

The experiment performs whole-plan freshness validation before executing any step. A workspace generation change therefore invalidates a pending checkpoint/rewind experiment before state is mutated.
