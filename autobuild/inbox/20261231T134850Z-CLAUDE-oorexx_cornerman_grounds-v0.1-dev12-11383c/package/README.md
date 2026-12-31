# oorexx_cornerman_grounds v0.1-dev12: what a decision rests on

v0.1-dev12, 31 December 2026, Claude (Sonnet 5.6): the words of grounds.weigh and the limits say that 64 KB is normally met before 1,000 pieces (200 claims, 200 decisions: 693). No number and no rule changed. Ruled by lane clarify (REQ-00017747); Tom may change it.

v0.1-dev11, 31 December 2026, Claude (Sonnet 5.6): records an approval in tests/expected.txt. No rule and no behaviour changed.

v0.1-dev10, 31 December 2026: where this plugin stands, and one name. Tom Dyer, 04:26: grounds is the tool for a matter that must be
argued, and is not offered to a small model as its day-to-day memory; for that there is the sheet plugin (oorexx_cornerman_sheet,
sphere cornerman-sheet). The descriptions of `grounds.keep` and `grounds.add` and the limits in `grounds.words` say so. `grounds.add`
takes `evidence` as another name for `then`: in round 4 of the long trial Claude Sonnet 5.6 sent `evidence` first on each of 8 days.
In that round Sonnet used the model as it is meant: right on 8 of 8 days. Lists GJ20, GJ21, GC14, sealed before the code
(REQ-00017517). The lists of dev9 were approved by Tom Dyer at 04:26. No status of an older request changes.

v0.1-dev9, 31 December 2026: two things from round 2 of the long trial (sphere cornerman-long-trial, article round2). `noEffect`: the
answer of `revise` and of `grounds.add` names each new piece after which the status of its claim is as it was, and why; for example a
REBUT of class TESTIMONY against a record. In the trial a letter was kept as somebody's word, nothing moved, nothing was said, and the
agent answered that every decision stands. The plugin does not change a class; it says that nothing happened. `reword` in
`grounds.add`: the words of a kept claim or decision, said again; no status moves, and the history has the number, not the words.
Lists GR31, GR32, GJ17 to GJ19, GC13; sealed before the code (REQ-00017465). The lists of dev8 were approved by Tom Dyer at 03:40.
What the trials say about this plugin: with a small model it did not give better decisions than a note in a fixed form. What it gives
is a state that can be checked afterwards.

v0.1-dev8, 31 December 2026: a newer record in the place of an older one. A piece of evidence of kind SUPPORT or REBUT may name in
`replaces` the older pieces of the same claim whose place it takes. Those leave the count and stay in the answer and in a kept matter
with the state REPLACED; what undercut them is MOOT. The newer piece must be of the same class or higher. Nothing checks that it is
about the same thing: the caller says so, as with the class. A claim that is DISPUTED by for and against of the same class says so
in `ifNewer`. Found by the long trial (sphere cornerman-long-trial): a new certificate did not bring a claim back in 3 of 3 runs,
because the letter that spoke against the old certificate still counted. Lists GR24 to GR30, GJ14 to GJ16, GC12; sealed before the
code (REQ-00017415). GR23 was approved by Tom Dyer on 31 December 2026 at 02:10. No status of an older request changes.

v0.1-dev7, 31 December 2026: no status changed. A claim that is DISPUTED only because one of its pieces of evidence is in dispute
now names that piece (`heldBackBy`), says what the claim would be without it (`without`), and says that the piece can be taken back.
By the rule of the model a piece in dispute holds its claim back even when new evidence came: a new certificate does not bring a
claim back while the old one, which turned out not to cover the product, is still in the matter. Found by the gold check of the
long trial, before any call to a model.
v0.1-dev6, 30 December 2026: how long a matter is kept is set by the policy of the company (`grounds.policy_put`, `grounds.policy`), and
without a policy no matter is kept. Tom Dyer, 23:24: "Needs to be set by policy". The model is now `oorexx_reasoned_thought` v0.2-dev7,
in which a claim is settled only when it may also be said; no status of any test changed.
v0.1-dev5 added matters: `grounds.keep`, `grounds.add`, `grounds.matter`, `grounds.matters`, `grounds.forget`.
v0.1-dev4 changed no status: descriptions that name every field, refusals that say what a field takes, and a `caution` on a claim that
may be said on a resemblance alone. v0.1-dev3 added `grounds.compare`. v0.1-dev2: its tests no longer fail on speed.

1. Architecture: Tom Dyer.
2. Code of this plugin and its tests: Claude (Fable 5.2), 29 December 2026, lane cornerman-effects.
   The model underneath is `oorexx_reasoned_thought` v0.2-dev7, used unchanged: object model and journal by Claude (Opus 4.8), combiner by ChatGPT,
   one line of dev7 by Claude (Fable 5.2).
   The Cornerman core (v0.1-dev44) is by the Cornerman chat, used unchanged.
3. This file: Claude (Fable 5.2).

What was expected was written before the code: `tests/expected.txt`. GR01 to GR20 and GC01 to GC08 (REQ-00017105) were approved by
Tom Dyer on 30 December 2026. GP01 to GP12 and GC09 (REQ-00017191) were approved on 30 December 2026, 22:07.
GR21, GR22, GJ01 to GJ13 and GC10 (REQ-00017301) were approved on 30 December 2026, 23:24.
GK01 to GK10 and GC11 are a DRAFT until he approves them.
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

## A matter that is kept

The refund is refused on Monday. The next Monday something new comes up. Without a kept state the agent has to remember what the
refusal stood on, and an agent does not remember.

    rexx bin/grounds.rex example keep        the state of Monday, under the name refund-4471
    rexx bin/grounds.rex example add         the mail log that turned up a week later

`grounds.add` answers with `moved`, `fell` and `standAgain`, as revise does, and with the version of the matter. `grounds.matter` gives the
state, the answer to it now and the history: one line for each change, with the time, how many pieces came and went, and the ids of
the claims that moved and of the decisions that fell or stand again. `expectedVersion` refuses a change when somebody else changed
the matter in between.

**What is kept:** the state as it was sent, with the words of the claims and the sources, in the store that the core gives to the
plugin for the account, in the zone of the account (store `matters`, ZONED). The history has ids, statuses and counts, and no words.
Nothing of a matter goes to a log. `grounds.forget` takes the state, the history and the name away for good. At most 200 matters for an
account, each as large as one request. To keep, change or forget needs the scope `grounds.write` (role USER); to read, `grounds.read`.

**How long:** the company sets it, and nobody else. `grounds.policy_put` takes `keepDays` (1 to 3,650) and `countFrom` (FIRST_KEPT or
LAST_CHANGE). Before a policy is set, `grounds.keep` is refused with POLICY_NEEDED. Every answer about a matter names `keptUntil`. After
that time the matter is not given (NOT_FOUND, "the keep time is over"), and it is taken out of the store, with its history and its
name. A new policy holds for every matter at once: fewer days take matters away. The policy has a version and a history.

    rexx bin/grounds.rex example policy_put

**Not there:**
- Nothing runs by itself. A matter whose time is over is never given again, but its text stays in the store until somebody of that
  company next uses the journal; then every matter that is over is taken away. A sweep on a clock needs a task of the core.
- Who may set the policy is everybody with the scope `grounds.write` (role USER). A role only for the person who answers for the
  records would need a scope of its own.
- No list of who read a matter.
- A matter and the list of names are two entries of the store, written one after the other; if the second fails, the answer says
  so and the request can be sent again.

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
    POST /api/grounds/matter    one kept matter;  POST /api/grounds/matters  the names
    POST /api/groundwork/keep   keep a state under a name;  /add  new evidence to it;  /forget  take it away
    POST /api/grounds/policy    how long a matter is kept;  POST /api/groundwork/policy_put  set it
    GET  /api/grounds/words     every field, every word with its meaning, the limits, what is kept, six examples

Over MCP: `grounds.weigh`, `grounds.revise`, `grounds.compare`, `grounds.keep`, `grounds.add`, `grounds.matter`, `grounds.matters`, `grounds.forget`, `grounds.policy`, `grounds.policy_put`, `grounds.words`, with JSON text in `request`.
200 is an answer; 422 names every fault of a request at once. Only an answer in which something was judged counts for the meter
(`grounds.answers`): no charge for no decision (Tom Dyer, 29 December 2026).

## What it does not do

- **No likelihood.** No percentage, no score. The model is ordinal on purpose. It does not give a PHIA yardstick term and does not check one.
- **Nothing checks a source.** The class and the binding are what the caller says. An agent that calls its own guess a record gets a wrong answer.
  This is the weak point, and the place where a person or a second check belongs.
- It does not read text. Somebody has to say which evidence is for which claim.
- weigh, revise and compare keep nothing. A matter is kept only on `grounds.keep`.
- compare matches the pieces of evidence by their id. Two sides that name the same piece differently look as if each had a piece of its own.
- compare takes the two readings as they are sent. It does not ask a model for the second one: that is the second opinion of the core.
- SETTLED is settled by the caller's own rule (`settleAt`). It is not proof.
- At most 200 claims, 1,000 pieces of evidence, 60 for one claim, 200 decisions and 65,536 bytes.

## A finding in the model, and its end

The separate judge (`tests/judge.py`) found that the combiner of Reasoned Thought v0.2-dev6 called a claim SETTLED when it had support at
`settleFloor` and below `assertFloor`: settled, and yet it may not be said; a decision that needed it settled would stand. It was sent to
the lane of the model (REQ-00017195); no chat answered, and on the word of Tom Dyer the change was made as v0.2-dev7. The door still
refuses a request with `settleAt` weaker than `sayAt` (GR20), because such a request says nothing useful.

## Tests

    rexx tests/unit_grounds.rex            GR01 to GR18 and GR20
    rexx tests/unit_compare.rex            GP01 to GP12
    rexx tests/unit_journal.rex            GJ01 to GJ13 and GK01 to GK10, with a store in memory (needs tests/ on REXX_PATH)
    python3 -I tests/judge.py 300 7        GR19: a second reading of the rule in Python, 300 random sets
    rexx bin/manifest.rex check
    rexx tests/test_core.rex               GC01 to GC11 in the real Cornerman core, over TLS and MCP

The judge was written by the author of the plugin after reading the model. It shows faults of the plugin's plumbing, and one
fault of the model; it does not show that the rule is the right rule.

Measured here: 1,000 pieces of evidence on 20 claims take 1.4 seconds at a shell and 3.3 seconds inside the core. The Autobuild machine is about twice as slow.

## To install

Nothing is installed. The line in plugins.book is Tom Dyer's to sign.
