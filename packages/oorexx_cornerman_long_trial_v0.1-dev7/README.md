# oorexx_cornerman_long_trial v0.1-dev7

## For the next trials (v0.1-dev7): nothing has been run with a model

Architecture: Tom Dyer. Stories, tasks, bench, marking, sheet gold check and this section: Claude (Sonnet 5.6), 31 December 2026.
`build()` in make_sonnet5.py: Claude (Fable 5.2).

- jobs/sonnet5.txt: five more stories by a second author (make_sonnet5.py, to be run from the folder above pkg in the workspace
  layout: it writes pkg/jobs/sonnet5.txt). gold.rex: 0 differ of 25 with grounds dev10. gold_sheet.rex: 0 differ of 25 with the sheet.
- choice/: thirty tasks, five for each of the six plugins, with the 92 tools offered at once; the first tool called is marked.
  One call for each task. It asks only what the model picks first; nothing is executed.

One command each, with CONVO_KEY_CONF, LEDGER and LIMIT_USD set, and PLUGIN_DIRS for the first (six plugin folders, colon between):

    rexx choice/choice.rex claude-haiku-5-5 out && rexx choice/mark.rex out
    JOBS=jobs/sonnet5.txt sh trial.sh claude-haiku-5-5 out2 3 both

The words tool of a plugin says "call it first", so a model that does is marked WORDS and not WRONG.

## Earlier (to v0.1-dev6)

Architecture: Tom Dyer. Stories, right answers, code of the trial and this file: Claude (Fable 5.2), 31 December 2026.
Agent loop (AgentLoop.cls, TrialLog.cls): Claude (Opus 5.6). The agent under test: Claude Haiku 5.5 (claude-haiku-5-5).

Ordered by Tom Dyer on 31 December 2026 at 00:17 ("Please"), limit 1 US dollar. Spent: 0.155 US dollars in 121 calls.

## Round 6 (v0.1-dev6), 31 December 2026: both plugins offered at once

Ordered by Tom Dyer at 11:11 ("Precisely. Go ahead"), limit 1 US dollar. Spent: 0.131 US dollars in 223 calls. Sealed: REQ-00017641.
oorexx_cornerman_grounds v0.1-dev10 and oorexx_cornerman_sheet v0.1-dev2 from main, all 19 tools as their manifests describe them.
The words to the agent name no plugin. Claude Haiku 5.5, the five stories, three runs each.

- Day 1 kept the matter with the sheet in 15 of 15 runs. grounds.keep was not called once.
- Right on 55 of 60 days: LH1, LH2 24 of 24; LH4, LH5 24 of 24; LH3 7 of 12. 0.0087 US dollars for a run of five days.
- On 53 of 60 later days the agent first called grounds.matter and was told that there is no such matter; then it read the sheet.
  The words to the agent say "the matter", and a tool has that name. One call lost on almost every day.
- LH3, day 4, 3 of 3 runs: the agent set the fact of the test to holds on the word of the technician, against the letter of the test
  laboratory, and called decisions standing that fall. With round 5 that is 4 of 6 runs of this story. It is the main weakness of
  the sheet, and it is not rare where a word comes against a record.

    JOBS=jobs/long3.txt rexx mark.rex results6/b_b detail      (b_a: long.txt, b_c: long45.txt)

timing/TIMES.md has the time of one call of each plugin, at the plugin, with the programs that measured it.

## Round 5 (v0.1-dev5), 31 December 2026: the sheet as the plugin has it

Ordered by Tom Dyer at 10:24 ("approved / continue"), limit 1 US dollar. Spent: 0.110 US dollars in 223 calls. Sealed: REQ-00017607.
The plugin oorexx_cornerman_sheet v0.1-dev1 from main, with its tools as its manifest describes them: one argument, request, with
JSON text, and by needed in sheet.set. Claude Haiku 5.5, the five stories of round 3, three runs each.

| claude-haiku-5-5 | LH1, LH2 (24) | LH3 (12) | LH4, LH5 (24) | all (60) | missed | one run of five days |
|---|---|---|---|---|---|---|
| the plugin (JSON text in request) | 24 | 9 | 24 | 57 | 1 | 0.0073 US dollars, 36 s |
| the sheet of round 3 (structured arguments) | 22 | 12 | 24 | 58 | 0 | 0.0067 US dollars, 35 s |

JSON text in one argument did not hurt: 1 call of 181 was refused (a version that was not the newest), and no call for a JSON fault
or a missing by. The keys of the office story were taken as held in 3 of 3 runs this time.
All three wrong answers are one run of LH3. On day 3 the agent took the new stand number as a fact that is out. On day 4 it set
"the demo unit passed its test" to holds true on the word of the technician, against the letter of the test laboratory, and so called
a decision standing that falls (LOAD). The story's standard says that a word does not set a written record aside; nothing in the
sheet holds the agent to it. The history has it: DEMOTEST to HOLDS by "Our technician, who says he tested the demo unit himself".
That is the weakness named before round 3, seen once in 15 runs.

    JOBS=jobs/long3.txt rexx mark.rex results5/p_b detail      (p_a: long.txt, p_c: long45.txt)

## Round 4 (v0.1-dev4), 31 December 2026: a larger model

Ordered by Tom Dyer at 04:26 ("Yes to alll"), limit 1 US dollar. Spent: 0.781 US dollars in 64 calls. Sealed: REQ-00017495.
Claude Sonnet 5.6 costs twenty times Claude Haiku 5.5, so the round was cut before any call to two stories (LH2, the kettle, and LH5,
the payment provider; jobs/long25.txt, their text not changed) and two arms, one run each. The two stories were picked after round 3
was seen: they are the ones where the small model used the evidence model wrongly.

| claude-sonnet-5-6 | right of 8 | missed | one run of five days |
|---|---|---|---|
| kept matter, grounds dev9 | 8 | 0 | 0.269 US dollars, 87 s |
| matter sheet | 8 | 0 | 0.122 US dollars, 51 s |

With the kept matter Sonnet kept each letter against a record as an UNDERCUT of that record, and gave the newer record replaces with
the id of the old one; what undercut it became MOOT and the claim came back. That is the use the model was built for, and Claude
Haiku 5.5 did it in a minority of runs. Two runs of one model do not prove more than that it can be done.
On each of the 8 days Sonnet first sent grounds.add with a field evidence and was refused; the field is then. It corrected itself each
time. grounds v0.1-dev10 takes evidence in grounds.add as another name for then.
The agent loop now has the price of each model that it runs, and refuses a model without one.

## Round 3 (v0.1-dev3), 31 December 2026: read this first

Ordered by Tom Dyer at 03:40 ("Continue"), limit 1 US dollar. Spent: 0.401 US dollars in 464 calls. Sealed before the first call:
REQ-00017469, results3/sealed.txt. Claude (Fable 5.2) read the order as naming the same key and limit as before; the question that
was answered did not name them.

A plain matter sheet (SheetBench.cls, SHEET.txt: facts that HOLD or are OUT, decisions, what each decision needs, and nothing else)
against the kept matter of grounds v0.1-dev9 and the note in a fixed form. Five stories: the three of before and two new held-back
ones (jobs/long45.txt). Three runs each, claude-haiku-5-5. Right answers of 60 on days 2 to 5:

| | LH1, LH2 (24) | LH3 (12) | LH4, LH5 (24) | all (60) | missed a decision that falls | one run of five days |
|---|---|---|---|---|---|---|
| matter sheet | 22 | 12 | 24 | 58 | 0 | 0.0067 US dollars, 35 s |
| kept matter, grounds dev9 | 20 | 8 | 14 | 42 | 1 | 0.0172 US dollars, 73 s |
| note in a fixed form | 18 (round 2) | 6 (round 2) | 22 | 46 | 1 | 0.0069 US dollars, 47 s |

The two wrong answers of the sheet are the keys of the office story. The sheet was right on the story with the stand number (LH3)
in 12 of 12, where the kept matter and the notes had failed.

Why the kept matter lost again, on stories without the fault of LH3:

- LH5, 2 of 3 runs, and the kettle before: the letter that spoke against a record was kept as a REBUT of the claim. The newer record
  then got replaces with the id of the old record, and not of the letter. The letter still counted, the claim stayed DISPUTED, and
  the decisions stayed down. To use the model rightly an agent must say what a letter attacks and what a new record takes the place
  of. A small model gets that wrong often. The sheet asks one question: does the fact hold now?
- LH4, 3 of 3 runs: on day 1 the agent kept no evidence for "a first aider with a valid certificate comes", because the certificate
  of Mr Hall does not say that he comes. That is strict and correct, and a fault of the story of the kind of the keys. The agents
  with the sheet and with the note took the fact as the story meant it in 5 of 6.
- noEffect of dev9 was in the answers of 16 agent-days. On LH3 day 2 the kept matter was right in 3 of 3 (dev8: 1 of 3), but noEffect
  was in none of those answers: the agents kept the letter as DOCUMENTARY at once. The cause is the new sentence in the description
  of grounds.add that a letter is a dated record, or chance; three runs do not say which.

What the sheet cannot do: it takes the word of the agent for whether a fact holds. Where somebody's word came against a written
record (LH3 day 4, LH5 day 3) the agents kept the fact OUT in 6 of 6, as the story's standard says, but nothing in the sheet made
them. It has no record of why a fact holds beyond the words in have.

Together, three rounds: for a small model that hands a matter on from day to day, structure that it cannot change (the needs of each
decision) is what helps. The classes and kinds of evidence did not help it decide, and were the cause of most wrong answers.

    JOBS=jobs/long45.txt rexx mark.rex results3/s_c detail     (s_a, s_b: the sheet on long.txt, long3.txt; t9_*: kept matter; form_c)
    rexx tests/test_sheet.rex

## Round 2 (v0.1-dev2), 31 December 2026

Ordered by Tom Dyer at 02:10 ("Continue"), limit 1 US dollar. Spent: 0.313 US dollars in 247 calls. Sealed before the first call:
REQ-00017431, results2/sealed.txt. Round 1 below is as it was.

Round 2 changes what round 1 seemed to say. Most of the gap between the kept matter and the note in round 1 came from the free form
of the note, and not from the plugin.

The two stories of round 1 (jobs/long.txt, not changed), three runs of each:

| | right of 24 | missed a decision that falls | one run of five days |
|---|---|---|---|
| kept matter, grounds dev7 (round 1) | 17 | 0 | 0.0173 US dollars |
| kept matter, grounds dev8 (replaces) | 23 | 0 | 0.0185 |
| free note (round 1) | 5 | 1 | 0.0086 |
| note in a fixed form | 18 | 0 | 0.0069 |

All 6 wrong answers of the fixed form are the keys of the office story, the story fault of round 1. In the dev8 runs all three day-1
agents took the keys as held, so that arm did not meet the fault. Without the keys the fixed form is right in 18 of 18.
The kettle on day 5 with dev8: right in 2 of 3. In the third run the agent gave the new certificate replaces with the id of the old
certificate, and not of the letter that spoke against it; the letter still counted.

The new story LH3 (jobs/long3.txt, a stand at a trade fair, held back), three runs:

| | right of 12 | missed a decision that falls |
|---|---|---|
| kept matter, grounds dev8 | 1 | 2 |
| kept matter, grounds dev7 | 1 | 3 |
| note in a fixed form | 6 | 1 |
| free note | 6 | 2 |

Why the kept matter did worse on LH3:

- Day 2, 4 of 6 runs with tools: "The organiser wrote: our booking is not valid" was kept as a REBUT of class TESTIMONY. It is weaker
  than the booking confirmation, so nothing moved and the agent answered FALL: NONE. Seven decisions that fall were called standing.
  The agent said in words that this should be confirmed, but the line was wrong. With a note, 6 of 6 took the news as it was meant.
  The tool makes the class that the agent picks decide the answer, and says nothing when a new piece changes nothing.
- Day 3, 6 of 6 runs with tools and 4 of 6 with a note: the story gives us another stand, C02 for B14. The day-1 agents had worded the
  claim "stand B14 is booked", so the new confirmation was kept as a REBUT of it. This is a fault of the story (the stand should not
  have changed its number) and a limit of a kept matter: the words of a claim are fixed on day 1, and add cannot change them.
- replaces itself was used as meant where the story allowed: the test sheet and the hotel on day 5, in 2 of 3 runs with dev8.

What both rounds say together: on these stories a small model with a note in a fixed form decides as well as with the kept matter,
at about a third of the price. The kept matter gives a state that another party can read and check, a version and a history; it did
not give better decisions. No decision that fell was missed with the kept matter on the two stories of round 1; on LH3 it missed.

    rexx mark.rex results2/t8 detail
    rexx mark.rex results2/form detail
    JOBS=jobs/long3.txt rexx mark.rex results2/t8n detail      (and t7n, formn, nonen)
    JOBS=jobs/long3.txt rexx gold.rex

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
