# Scotty Computer v0.1-dev12r1: the operating contract tells agents about preauthorised jobs

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 17 December 2026.

Documentation only; no code changed. `Computer instructions` prints AGENTS.md.

The dev12 contract still described dev10:
- its header said dev10
- it said every job needs per-run confirmation
- it told agents to ask the operator

On 17 Dec, Codex using dev12 read that contract and asked Tom to approve each step of an order he had already
authorised.

r1 has three changes:
1. The AGENTS.md header says dev12.
2. A new "Dev12: preauthorised jobs" section says that a `preauthorised`/`VALID` job is run with `job run` alone,
   with no token and no question to the operator. It also says how a refusal for a changed binding or an expiry
   is reported (and never worked round), that manual jobs keep their per-run confirmation, and that repeat test
   orders go to ALCHEMYTEST.
3. CLAUDE.md gets the same section, shorter.
