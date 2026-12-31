# --compatibility and invalid specs (plan42_alchemy_bridge 0.1-dev27)

Architecture: Tom Dyer. Code and this note: Claude (Opus 5.5), plan42-harvest
chat, 24 Dec 2026. Instruction: Tom Dyer, 24 Dec 2026 18:14, make sure that
free-coder has the appropriate new Plan42 before the Haiku Rosetta run.

## The fault

`plan42c.py --compatibility` judged only what the target backend can carry.
It did not check the spec against the node specification. A spec that fails
`--validate` could therefore be reported `native` and `deliverable`.

Example: a model-written spec gives `invoke` the field `routine` instead of
`callee`. `--validate` gives rc 4, with two field problems. `--compatibility`
gave `native`. The python3 lowering raised `NotImplementedError` when it ran.

The free-coder Rosetta run (`oorexx_freecoder_rosetta`) records both results
beside every Haiku spec. It would have counted such specs as native.

## The repair

`target_compatibility` now runs `validate_vocabulary` first. If the spec is
invalid, the report gets the high-severity issue `invalid_spec`. Its reason
counts the unknown ops, the field problems, the nodes newer than the spec
label, and the unknown capabilities. The status is `runtime_unresolved`, the
contract status is `unsupported`, and `deliverable` is false.

The harvest does not call `--compatibility`, so its tables do not change.

## Checks

| check | dev26 | dev27 |
|---|---|---|
| unit tests | 246 | 249, all pass |
| conformance; estate qualification | PASS; PASS | PASS; PASS |
