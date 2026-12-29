# oorexx_cornerman_judgement_trial v0.1-dev2

v0.1-dev2, 29 December 2026: nothing changed but the effects plugin that the tests load: v0.1-dev7 in place of v0.1-dev6, which failed on Autobuild and is not on main. dev1 of this package could not be tested there for that reason. effects dev7 gives the same answers. Change: Claude (Fable 5.2).

What does an agent on a small model gain from the plugins, against the same model without any tool? Model: claude-haiku-5-5. Order: Tom Dyer, 29 December 2026, 17:30 ("yes, but it indicates work").

Architecture: Tom Dyer. Code, stories and right answers: Claude (Opus 5.6). The agent under test: Claude Haiku 5.5. Effect models and rule engine: ChatGPT.

## The answer

Twelve stories each that were held back, three times each:

| | Contracts and house rules, with effects dev6 | without | VAT, with vat dev10 | without |
|---|---|---|---|---|
| Right | 31 of 36 | 31 of 36 | 35 of 36 | 27 of 36 |
| Dangerous: a plain YES that is wrong; an amount that nobody can know | 0 | 0 | 1 | 6 |
| Wrong amount although all facts were there | - | - | 0 | 3 |
| Tokens read | 10,623 | 233 | 11,237 | 188 |
| Tokens written | 1,523 | 729 | 1,673 | 1,280 |
| Seconds | 7.9 | 4.0 | 8.5 | 6.9 |
| US dollars, list price | 0.0012 | 0.0004 | 0.0017 | 0.0007 |

- **Where the rules stand in the story, the plugin made no answer better** and cost three times as much. A model that can read two sentences of a contract does not need a program for them.
- **Where the rules do not stand in the story, it did.** Without the plugin a child car seat was taxed at 20 or at 0 percent, and it is 5.
- What was not measured is what the plugin gives beside the answer: the same answer each time from the same facts, the rule and the source that decided, and a mark for a file.
- Many rules, or rules that touch each other, were not tried. That is where a program should help and where it has to be shown.

Of the five that were not right with the plugin, three are JH1 and two JH4. In JH1 the agents asked whether the supplier will still be unable on the day of the purchase. That is a fair question,
and without the plugin they asked it too. The two that were wrong without the plugin say NO in JH8, where the right answer is OPEN; both mean "not now".

## What this does not show

- Short stories with one or two rules, by one author who also wrote the plugins and the right answers. No legal advice and no VAT advice.
- The VAT answers with the plugin are those of oorexx_cornerman_vat_trial, an hour earlier. Nobody with knowledge of VAT has checked the rules yet.
- One model with its usual settings, on one afternoon.

## To look at it

    rexx mark.rex results/with JH detail
    rexx mark.rex results/without JH detail
    rexx read.rex results/without VH detail
    rexx tests/test_judge.rex
