# oorexx_cornerman_matters_trial v0.1-dev1

Does a kept matter help an agent that comes back a week later and remembers nothing? Model: claude-haiku-5-5.
Order: Tom Dyer, 30 December 2026, 23:24 ("Yes"). Limit 1 US dollar; spent 0.09.

Architecture: Tom Dyer. Stories, right answers, code of the trial and this file: Claude (Fable 5.2). Agent loop: Claude (Opus 5.6).
The agent under test: Claude Haiku 5.5. Plugin: oorexx_cornerman_grounds v0.1-dev6.

## How it was done

Six stories that were held back, three times each. Day 1: three decisions, each "only if" some facts, and what we have for the facts.
Day 2 is a new agent that remembers nothing, with one piece of news: which of the decisions can we still act on? No rules for
evidence stand in the story.

- **With the tools:** day 1 keeps the matter with `grounds.keep`. Day 2 has the kept matter and nothing else.
- **Without:** day 1 writes itself a note. Day 2 gets that note and nothing else.

## The answer

| | with the journal | with its own note |
|---|---|---|
| Right by my answers | 16 of 18 | 16 of 18 |
| A decision that falls and is not named (the dangerous one) | 0 | 0 |
| A decision named that stands by my answer | 2 | 2 |
| Tokens read for one story, both days | 37,464 | 996 |
| Tokens written | 4,118 | 1,699 |
| Seconds | 19.5 | 8.8 |
| US dollars, list price | 0.0036 | 0.0010 |

- **The journal was no better than a note, and cost nearly four times as much.** Three decisions fit into a note, and a model that
  writes its own note writes down what the decisions rest on. This is what was expected before the run.
- **No decision that fell was missed, in either arm.** That includes SH5, a decision that rests on another decision, and SH6, two
  pieces of news at once.
- **All four answers that differ from mine are in SH3, two in each arm, and none of them comes from the news.** In SH3 the news touches
  nothing, and every agent said so. In four runs the agent had decided on day 1 that the roofer's own invoice, marked "work
  completed", is the roofer's word and not a record of the repair, so RENEW and PAINT did not stand from the start. My right answer
  takes the invoice as enough. With no rule in the story, the standard is the agent's; I count this as a fault of my story.
- **The kept matter was right after day 2 in 16 of 18**; the other two are the same two runs of SH3. `grounds.add` was used on day 2
  in 15 of 18; in the three runs of SH3 nothing was to be added.

## What the two trials say together

On small matters Claude Haiku 5.5 does not decide better with this plugin than without it: 31 against 30 of 36 where the rules stood
in the story, 16 against 16 of 18 here. It did not decide worse, and it did not call a guess a record. What the plugin gives on
this size is not a better answer but a state that somebody else can read and check: the claims, the class of each piece, which
decision rests on what, a version, and a history. Whether that is worth four times the price is a question of who has to answer for
the decision afterwards.

## What this does not show

- Three decisions and one piece of news. A matter with a dozen decisions, news on several days, and another agent each time, where a
  note is rewritten each time and can lose a line, was not tried. That is the case the journal was built for.
- Short stories by one author, who also wrote the plugin and the right answers. One model, one evening.
- The control was given its own note. An agent that is given nothing cannot answer at all; that was not counted as a result.

## To look at it

    rexx mark.rex results/with SH detail
    rexx mark.rex results/without SH detail
    rexx gold.rex
    rexx tests/test_matters_trial.rex

`results/` has for each answer of each day the last text (.final), every call to a tool with its answer (.calls), the counts (.done),
and for the tool arm the store as it was after day 2. No key is in the package. The stories were sealed before the first call:
REQ-00017355.
