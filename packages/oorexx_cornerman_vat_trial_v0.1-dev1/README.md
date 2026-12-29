# oorexx_cornerman_vat_trial v0.1-dev1

Does an agent on a small model give a seller the right VAT, and does it ask when something was not said? Model: claude-haiku-5-5. Order: Tom Dyer, 29 December 2026, 16:50.

Architecture: Tom Dyer. Code, sellers and right answers: Claude (Opus 5.6). The agent under test: Claude Haiku 5.5. Rule engine: ChatGPT.

**This does not test whether the VAT rules are right. Nobody with knowledge of VAT has checked them yet.** The persons and shops are invented. No VAT advice.

## The answer

Twelve sellers that were held back, three times each:

| | VAT plugin dev9 | dev10 |
|---|---|---|
| Right, as the seller reads it | 28 of 36 | 35 of 36 |
| Wrong amount although all facts were there | 0 | 0 |
| An amount where the right answer was "that cannot be said yet" (9 answers) | 8 | 1 |
| Asked although nothing was missing | 0 | 0 |
| Seconds, US dollars for one | 9, 0.0020 | 9, 0.0017 |

With dev9 the agent sent `marketplace: false` or `exciseOrGift: false` when the seller had said nothing about it, got a clean amount, and passed it on. A lamp for 60 pounds: "you must
account for 10.00", and it can be 0. Two bottles of wine: 12.00, where the rules that were read do not say.

What helped, in dev10:
- The tool says: send only what the seller told you, and leave out the rest.
- Each answer names the facts on which it hangs, and what comes out otherwise.
- What follows from other facts is not asked: a private customer has no VAT number.

The one that is left: the seller had not said where the goods were. The plugin refused because the day of dispatch was missing, and the agent worked the answer out from the list of rules. Since
then a missing day is a question like the others. That came after the measurement and was not measured.

## What this does not show

- Sixteen short stories by one author, who also wrote the plugin and the right answers. Real sellers tell more, and other things.
- One model with its usual settings, on one afternoon. The tools ran the real classes of the plugin, not a core.
- read.rex names facts that the agent sent beyond those in the right request. Many of them follow from the story (customerIsBusiness false for a private customer) and are no fault.

## To look at it

    rexx read.rex results/after VH detail
    rexx gold.rex
    rexx tests/test_vat_trial.rex

They call nobody. To ask a model again: CONVO_KEY_CONF, VAT_PLUGIN, LEDGER and LIMIT_USD, then sh trial.sh claude-haiku-5-5 NEWFOLDER VH 3.
