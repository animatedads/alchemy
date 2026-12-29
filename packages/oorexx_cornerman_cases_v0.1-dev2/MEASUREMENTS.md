# Measurements, v0.1-dev2

dev2, 29 December 2026: digests by OpenSSL only, or an error (RulesDigest.cls of oorexx_cornerman_rules v0.1-dev25). All else is dev1, whose figures follow.

Architecture: Tom Dyer. Test programs and text: Claude (Opus 5.6), 29 December 2026. Model: ChatGPT.

- Final code, seeds 31, 32 and 33: 36,391 calls against the separate judge, 0 wrong. Among them more than 8,000 random policies that must not be published.
- Is the judge awake? Six faults were planted one after the other: views by the old version, steps by the newest version, no check for an end, no check of who sees, the other
  rule at a tie, no check whether something can be attached. Each was noticed. The last one only after the judge was given many more policies.
- Real core dev44, over TLS and over MCP: 9 of 9. Slowest call 0.22 s inside the plugin, with the largest policy; a call of the example takes about 0.01 s.

Not covered: a real way of working of a real company; thousands of cases in one account; two calls at the same moment for one case. One author wrote the package and the judge.
