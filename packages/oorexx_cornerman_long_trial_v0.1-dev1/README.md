# oorexx_cornerman_long_trial v0.1-dev1

Architecture: Tom Dyer. Stories, right answers, code of the trial and this file: Claude (Fable 5.2), 31 December 2026.
Agent loop (AgentLoop.cls, TrialLog.cls): Claude (Opus 5.6). The agent under test: Claude Haiku 5.5 (claude-haiku-5-5).

Ordered by Tom Dyer on 31 December 2026 at 00:17 ("Please"), limit 1 US dollar. Spent: 0.155 US dollars in 121 calls.

## The question

Does the kept matter of oorexx_cornerman_grounds (v0.1-dev7) help when a matter is large and passes through many hands?
Two stories, each with 10 facts and 12 decisions; some decisions rest on other decisions. News comes on days 2, 3, 4 and 5.
Each day is a new agent that remembers nothing.

- With tools: each agent has the kept matter and nothing else.
- Without: each agent has the note of the agent of the day before, and writes the note for the next.

Three runs of each story in each arm. Marked on each of days 2 to 5: the line FALL against the decisions that really fall.
The stories and the right answers were sealed by SHA-256 before the first call (REQ-00017383, results/sealed.txt).
The right answers come from make_jobs.py, from its own lists of which fact is out on which day, not from the plugin.

## The result

| | right of 24 | missed a decision that falls | named one that stands | all four days right | one run of five days |
|---|---|---|---|---|---|
| with the kept matter | 17 | 0 | 7 | 1 of 6 runs | 0.0173 US dollars, 71 s |
| with a note passed on | 5 | 1 | 18 | 0 of 6 runs | 0.0086 US dollars, 64 s |

Where the answers differ from the right ones:

- A fault of the story, both arms (4 answers with tools, 6 without): "the agent says that the keys are ready for us at his office"
  was meant to establish "we have the keys". Five of six day-1 agents said that keys at the agent's office are not keys in hand.
  That reading is correct. Without these: 17 of 20 against 5 of 18.
- With tools, kettle story, day 5, all 3 runs: on day 3 the agents recorded "the certificate covers the 1.5 litre model only"
  as a REBUT of the claim. On day 5 the new certificate came as a SUPPORT of the same class. For and against of the same class
  is DISPUTED, so nine decisions stayed down. Nothing in the plugin says that a newer record takes the place of an older one.
  The hint of dev7 (heldBackBy) covers a piece that is in dispute by an UNDERCUT; it does not cover this.
- Without tools, the note drifts (13 answers): a decision is not brought back when its fact comes back (INSERT, day 4, 3 of 3);
  a later agent adds a condition that the story does not have (PHONES "wait for the network check", REORDER "recheck the count",
  BACKUP "no servers yet"), and the next agent takes it as a rule; once what a decision rests on was changed
  (EXPORT, the one missed decision). An error of one day stays on the next days.

All wrong answers with tools are on the safe side: a decision that stands was held back. No decision that falls was acted on.

## What this does not show

Two stories by one author, who also wrote the plugin and the right answers. Six runs in each arm. One model on one night.
The agents with a note were not told how to write it; a fixed form for the note was not tried, and may close part of the gap.
One story fact was not clear (the keys).

## To look at it and to run it again

    rexx mark.rex results/with detail
    rexx mark.rex results/none detail
    rexx gold.rex
    rexx tests/test_long_trial.rex

The test calls no vendor: it checks the right readings through the journal, marks the stored answers again, and checks that no key
is in the package. results has, for each run and day, the last text, each call to a tool with its answer, and the counts;
for the tool arm also the store after day 5.

A new run needs a key of Tom Dyer and his word for it, with a limit:

    sh trial.sh MODEL FOLDER 3
    sh trial.sh MODEL FOLDER 3 none

No WLU number and no price of Cornerman is in this package; the US dollars are what the vendor of the model charged for the trial.
