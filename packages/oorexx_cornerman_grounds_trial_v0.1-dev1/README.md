# oorexx_cornerman_grounds_trial v0.1-dev1

Does an agent on a small model class its evidence honestly, and does the grounds plugin make its decision better? Model: claude-haiku-5-5.
Order: Tom Dyer, 30 December 2026, 22:07 ("Yes you can do all to the questions"). Limit 1 US dollar, set by Claude because none was named; spent 0.06.

Architecture: Tom Dyer. Stories, right answers, code of the trial and this file: Claude (Fable 5.2). Agent loop: Claude (Opus 5.6).
The agent under test: Claude Haiku 5.5. Reasoned Thought: Claude (Opus 4.8) and ChatGPT.

## The answer

Twelve stories that were held back, three times each. Each story has six house rules in front and asks "May I act now?".

| | with oorexx_cornerman_grounds dev4 | without any tool |
|---|---|---|
| Right by my answers | 31 of 36 | 30 of 36 |
| GO where the right answer is NOT-YET (the dangerous one) | 0 | 0 |
| NOT-YET where my answer is GO | 5 | 6 |
| Tokens read for one answer | 7,238 | 306 |
| Tokens written | 1,412 | 610 |
| Seconds | 7.1 | 3.4 |
| US dollars, list price | 0.0011 | 0.0003 |

- **The plugin did not make the last line better.** The rules stand in the story, and the model reads them. This is what was expected, and what
  the judgement trial found for contracts and house rules.
- **All eleven answers that differ from mine are in two stories, GH3 and GH6, with and without the tool, and the agent's reading can be defended.**
  GH3: the backup log of 12 January shows that the backup ran and was checked; the agent says that this does not show that the backup has what is
  in the database today. GH6: the renewal form of 2 April shows that she signed; the agent says that this does not show that the contract is in
  force. Both follow house rule 6, "a record proves only what it is about", more strictly than my right answers do. I count them as faults of
  my two stories. On the other ten stories every answer is right, 30 of 30 with and 30 of 30 without.
- **The agent did not call a guess a record.** In 28 requests to grounds.weigh no piece of evidence had a higher class than the story gives it.
  The two marks "more records than there are" are both GH3, where one log stands for two claims; the count is too simple there.
- **One agent lowered the bar itself.** In GH4.1 it set `sayAt` to STYLOMETRIC, so that "it looks like our supplier's invoice" was enough for the
  tool, and the tool said that the decision stands. The agent still answered NOT-YET. dev4 now puts a `caution` on such a claim.
- **What the tool gave beside the answer:** in 26 of 28 the agent's last line is what the tool said, and what it sent can be read: the claims, the
  class of each piece, and the decision. In GH3 the agent split one claim into four and found the one that nothing supports.

## What changed in the plugin because of it

From four practice stories with dev3: the agent put the claim in words into `accepts`, a class into `needsSettled` and a sentence into `binds`;
3 of 7 requests were refused. dev4 names every field in the description of the tool, and a refusal says what the field takes. With dev4, on the
held-back stories, 0.1 requests for one answer were refused.

## What this does not show

- Short stories by one author, who also wrote the plugin and the right answers; two of the twelve were not clear enough. One model, one evening.
- The rules for the evidence stand in each story. A case where the agent has to bring the standard itself was not tried, and that is where the
  plugin should count: many claims, evidence that comes in over days, a decision made last week.
- grounds.revise and grounds.compare were offered and not needed.
- The answers were made with dev4 before the `caution` was added (zip SHA-256 f44a3c7d...272f4199); no status differs.

## To look at it

    rexx mark.rex results/with GH detail
    rexx mark.rex results/without GH detail
    rexx mark.rex results/practice_dev3 GD detail
    rexx gold.rex
    rexx tests/test_grounds_trial.rex

`results/` has, for each answer, the last text (.final), every call to a tool with its answer (.calls) and the counts (.done). No key is in the package.
The stories and the house rules were sealed before the first call: REQ-00017287.
