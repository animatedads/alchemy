# Measurements, v0.1-dev1

29 December 2026, 15:11 to 15:16 UTC, Claude (Opus 5.6). Model claude-haiku-5-5 with its usual settings, over the Messages API, tools effects.words and effects.customer with the texts
of the manifest. The tools ran the real classes of the plugin, not a core. Conversations, right codes and expectations were sealed by SHA-256 before the first call; code and plugin again before the held-back part.

- D, 12 conversations for improving, three times: 30 of 36 on the right side with dev5, 36 of 36 with dev6.
- H, 28 held back, three times: 74 of 84 with dev5, 83 of 84 with dev6. Nothing was changed after H was seen.
- 806 calls, 0.39 US dollars by the list price of 0.10 and 0.50 dollars for a million tokens in and out. 0.0012 dollars and 5.7 seconds for one conversation with dev6.
- Predictions: PR1 (sensitive information missed) held for dev5: found 4 of 9 in H. PR2 (REVIEW and HOLD exchanged) was seen in one conversation of 28. PR3 (polite words that
  shut the customer out are missed more often) held: the one miss is of that kind.
- Added without need: POSSIBLE_DISENGAGEMENT in 25 answers of H, SERVICE_AS_SALES_TOUCHPOINT in 28. They changed the status in one conversation, H22: WARN once in place of CLEAR.
