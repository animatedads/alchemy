# Relationship Case Service changelog

## v0.2

- Architecture: Tom Dyer. Corrections: Claude (Opus 5.6), 29 December 2026, by order of Tom Dyer. The model itself is by ChatGPT.
- Information barrier: `viewerRole` may narrow a view and never widen it. In v0.1 any actor could name another role and see a restricted case. Now both roles are projected and the narrower view is given.
- `tests/test_policy_barrier_service.rex` covers it. New: `integration.json`. API and state format unchanged.

