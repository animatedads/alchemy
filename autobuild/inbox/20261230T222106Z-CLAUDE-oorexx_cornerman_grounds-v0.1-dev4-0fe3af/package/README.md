# oorexx_cornerman_grounds v0.1-dev4: what a decision rests on

v0.1-dev4, 30 December 2026: no answer changed. The descriptions of the tools now name every field with what goes in it, and a refused
request says what the field takes. From four practice stories with Claude Haiku 5.5: it put the claim in words into `accepts`, a class
into `needsSettled` and a sentence into `binds`, because the description of dev3 named `accepts` and did not name `says`.
A claim that may be said on a resemblance alone, because the request set `sayAt` to STYLOMETRIC, now carries a `caution`: in one held-back
story the agent had lowered the bar itself.
v0.1-dev3 added `grounds.compare`. v0.1-dev2 changed no answer: its tests no longer fail on speed.

1. Architecture: Tom Dyer.
2. Code of this plugin and its tests: Claude (Fable 5.2), 29 December 2026, lane cornerman-effects.
   The model underneath is `oorexx_reasoned_thought` v0.2-dev6, used unchanged: object model and journal by Claude (Opus 4.8), combiner by ChatGPT.
   The Cornerman core (v0.1-dev44) is by the Cornerman chat, used unchanged.
3. This file: Claude (Fable 5.2).

What was expected was written before the code: `tests/expected.txt`. GR01 to GR20 and GC01 to GC08 (REQ-00017105) were approved by
Tom Dyer on 30 December 2026. GP01 to GP12 and GC09 (REQ-00017191) are a DRAFT until he approves them.
"grounds" is a working name.

## What it is for

An agent decides on what it holds to be true. Most wrong decisions of an agent are not wrong sums: they stand on something that
nobody checked, that only one person said, or that somebody has since taken back. This plugin keeps the three things apart:

- **claims**: what is held to be true;
- **evidence**: what speaks for or against a claim, and how strong it is by its class;
- **decisions**: what is done because of the claims.

It answers by fixed rules, without a language model:

- what may be said (`SUPPORTED`, `REBUTTED`), what is in dispute, what is only a hint, and what is settled;
- which decisions stand and which fall, and on which claim;
- the weakest new evidence that would change each claim (`wouldChange`) and bring down each decision (`fallsIf`);
- after new evidence, or after evidence is taken back: what moved, what fell, what stands again (`grounds.revise`).

## An example

A support agent wants to refuse a refund. It holds that the customer was told of the price rise (a colleague's note says so; the
customer's mail says nobody told her) and that she used the service afterwards (the usage log shows it). The refusal cannot be
undone easily, so it needs the first claim settled by a record.

    rexx bin/grounds.rex example weigh > refund.json
    rexx bin/grounds.rex weigh refund.json

`TOLD` is DISPUTED, statement against statement. `REFUSE` FALLS: "the claim is DISPUTED, and this decision needs it SETTLED".
`wouldChange` says that one record for it settles the claim. Then the mail log turns up:

    rexx bin/grounds.rex example revise > refund2.json
    rexx bin/grounds.rex revise refund2.json

`moved`: TOLD from DISPUTED to SETTLED. `standAgain`: REFUSE. `fallsIf` of REFUSE names what it now hangs on: a record against
either claim.

## Two readings

An agent that is stuck asks for a second opinion. Two essays come back that talk past each other. `grounds.compare` takes both
readings in the same form, the same claims and decisions and each side's evidence, and says where they part:

    rexx bin/grounds.rex example compare > two.json
    rexx bin/grounds.rex compare two.json

The agent took the note in the customer file for a record; the second opinion took it for somebody's word, written down. `differsIn`
is CATEGORISATION, `classedDifferently` names NOTE with both classes, the claim TOLD is SETTLED for one and SUPPORTED for the other,
the decision REFUSE stands for one and falls for the other, and `turnsOn` is NOTE: the one thing to talk about is what kind of
evidence that note is. The comparison is `ProofReview` of Reasoned Thought, used unchanged. The door adds the source of a piece,
which the review does not look at, the decisions, and `turnsOn`.

## The classes of evidence

Weakest first: `STYLOMETRIC` (it looks or sounds like it), `TESTIMONY` (somebody says so), `DOCUMENTARY` (a dated record),
`PROVENANCE` (a record whose origin is proven). The order is the rule:

- many weak pieces never make a strong one: ten statements do not settle what needs a record;
- the same source counts once for a claim in one direction;
- evidence proves what it binds and no more (`binds`, `accepts`): a signed delivery note proves that the parcel came, and not that it was whole;
- `UNDERCUT` attacks the step from a piece of evidence to the claim (the witness was not in the room), and says nothing on the claim.

## The addresses and tools

    POST /api/grounds/weigh     claims, evidence, decisions
    POST /api/grounds/revise    the same, and then (new evidence), withdraw (ids taken back)
    POST /api/grounds/compare   claims, decisions, a and b (each with evidence), objections
    GET  /api/grounds/words     every field, every word with its meaning, the limits, three examples

Over MCP: `grounds.weigh`, `grounds.revise`, `grounds.compare`, `grounds.words`, the first three with JSON text in `request`.
200 is an answer; 422 names every fault of a request at once. Only an answer in which something was judged counts for the meter
(`grounds.answers`): no charge for no decision (Tom Dyer, 29 December 2026).

## What it does not do

- **No likelihood.** No percentage, no score. The model is ordinal on purpose. It does not give a PHIA yardstick term and does not check one.
- **Nothing checks a source.** The class and the binding are what the caller says. An agent that calls its own guess a record gets a wrong answer.
  This is the weak point, and the place where a person or a second check belongs.
- It does not read text. Somebody has to say which evidence is for which claim.
- Nothing is kept. The whole state is sent each time.
- compare matches the pieces of evidence by their id. Two sides that name the same piece differently look as if each had a piece of its own.
- compare takes the two readings as they are sent. It does not ask a model for the second one: that is the second opinion of the core.
- SETTLED is settled by the caller's own rule (`settleAt`). It is not proof.
- At most 200 claims, 1,000 pieces of evidence, 60 for one claim, 200 decisions and 65,536 bytes.

## A finding in the model

The separate judge (`tests/judge.py`) found that the combiner of Reasoned Thought calls a claim SETTLED when it has support at
`settleFloor` and below `assertFloor`: settled, and yet it may not be said; a decision that needs it settled would stand.
The model is not changed here. The door refuses a request with `settleAt` weaker than `sayAt` (GR20).

## Tests

    rexx tests/unit_grounds.rex            GR01 to GR18 and GR20
    rexx tests/unit_compare.rex            GP01 to GP12
    python3 -I tests/judge.py 300 7        GR19: a second reading of the rule in Python, 300 random sets
    rexx bin/manifest.rex check
    rexx tests/test_core.rex               GC01 to GC09 in the real Cornerman core, over TLS and MCP

The judge was written by the author of the plugin after reading the model. It shows faults of the plugin's plumbing, and one
fault of the model; it does not show that the rule is the right rule.

Measured here: 1,000 pieces of evidence on 20 claims take 1.4 seconds at a shell and 3.3 seconds inside the core. The Autobuild machine is about twice as slow.

## To install

Nothing is installed. The line in plugins.book is Tom Dyer's to sign.
