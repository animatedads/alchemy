# oorexx_cornerman_effects v0.1-dev8

v0.1-dev8, 31 December 2026, Claude (Sonnet 5.6): records an approval in tests/expected.txt. No rule and no behaviour changed.

v0.1-dev7, 29 December 2026: no question and no answer changed. dev4, dev5 and dev6 FAILED on Autobuild, so none of them is on main:
the core test asked the largest question to take less than 1 second, and on the Autobuild machine it took 1.9. A limit of speed in a
pass-or-fail test on a shared machine was a wrong design decision. The times are printed as before; the test now only stops a run that hangs
(60 seconds). Code of dev7: Claude (Fable 5.2).

Architecture: Tom Dyer. This package, its tests and this text: Claude (Opus 5.6), 28 December 2026. The five models it uses: ChatGPT; three of them corrected by Claude.
Lane: cornerman-effects. Core: oorexx_cornerman v0.1-dev44 or newer. Nothing is installed: a line in plugins.book needs the signature of Tom Dyer.

A Cornerman plugin with five questions about effects. Fixed rules answer them; no language model takes part.

| Question | What it answers | Model |
|---|---|---|
| `customer` | What a conversation did to the relationship: a hard reply before a customer leaves, selling right after a warning, use of sensitive information to sell, recovery | brand_interaction_effect_v0.6 |
| `reputation` | What a planned action or reply risks, in which region, and why | reputation_effect_v0.3 |
| `legal` | What the caller's own rules and contracts say to an action, and which missing fact would settle it | legal_effect_v0.15 |
| `intervention` | Did a measure go along with what was wanted, and did something else get worse | brand_intervention_effectiveness_v0.2 |
| `security` | What may be done now, action by action, with what the caller found out, and what is missing for a clear answer | security_effect_v0.15.1 |

## Ask

Over MCP: `effects.words` first, with `question` set to the one that you will ask: it gives every field, every allowed word and an example. Then `effects.customer`, `effects.reputation`, `effects.legal`, `effects.intervention` or `effects.security` with `request`, JSON text.
As a program, with a key of the page /programs: `POST /api/effects/NAME` with the JSON as body. `GET /api/effects/words` gives every word and an example of each question.
At a shell, with REXX_PATH as in integration.json:

    rexx bin/effects.rex example legal > ask.json
    rexx bin/effects.rex legal ask.json

An answer has `mark`, a code of 26 characters to attach it to a case or a file (the answer itself is yours to keep; nothing is kept here), `status`, `inWords`, what led to it, `notSaid` or `missingFacts`, and `modelStatus`, the status of the model itself.

## What this package adds to the models

- The models pass over a word that they do not know in silence. Here it is refused with 422, its place and the words that count.
- Nothing given that could be judged is NOT_ASSESSED, and an action that no rule is about is NO_RULE. The models say CLEAR and ADMISSIBLE.
- `matchedNothing` and `factsNotUsed` name what met nothing. Look there for a name that was spelt in two ways.

Faults of the models that dev1 and dev2 worked around are corrected in the models since 29 December 2026 (legal_effect_v0.15, reputation_effect_v0.3; Claude,
by order of Tom Dyer), and the workarounds are gone.

## security

    {"actions":[{"id":"buy","does":"PURCHASE","details":{"AMOUNT":20000}},{"id":"ask","does":"READ_BOOKING"}],
     "findings":[{"id":"jump","what":"PLACE_JUMP","state":"CONCERN","confidence":95}],
     "rules":[{"id":"large","about":"PURCHASE","then":"HOLD","findings":[{"what":"PLACE_JUMP","atLeast":80}],"details":[{"name":"AMOUNT","atLeast":5000}],
               "unless":[{"what":"TRAVEL_CONFIRMED","state":"SUPPORT"}],"require":["CONFIRM_BY_KNOWN_CHANNEL"]},
              {"id":"reading","about":"READ_BOOKING","then":"ALLOW"}]}

The purchase is held and the booking can be read. Each action has an answer of its own, so one suspicion does not close everything.

- A finding is CONCERN, SUPPORT (it speaks for the customer) or UNKNOWN. SUPPORT never holds anything back, unless a rule asks for it.
- **What is not known is never a silent yes.** A finding that is UNKNOWN, a detail or a confidence that was not given: the answer is REVIEW_REQUIRED, and `open` names the
  rule, what is missing and what it would say. A finding that nobody sent counts as not there; `findingsNotGiven` names those that your rules ask for.
- `about` left out means every action. The strictest rule holds; ALLOW lifts nothing. All findings and details of a rule must be met, and none of `unless`.
- **There is no field for who somebody is**, no score, and nothing is kept. Which findings you may collect about people, and for how long, is a matter of the law where you
  are. Somebody who is held back or refused must be able to reach a human; the answer says so each time.
- It finds out nothing itself. Whether a finding is right is not checked, and neither is whether your rules are fair.

## What counts

`effects.answers` counts one for an answer that decides something. Tom Dyer, 29 December 2026: "No charge for no decision". So these do not count: NOT_ASSESSED,
NO_RULE, REVIEW_REQUIRED (the rules leave it open, or a fact is missing), INSUFFICIENT, HOLD_REFRESH_REQUIRED, and a question that was refused. REVIEW, WARN, HOLD and
CLEAR are findings and count. `security` counts only when every action in the question was decided and none is open.

## What it does not do

- It gives no legal advice and holds no law. `legal` applies the rules that the caller sends.
- It gives no score of a person. `customer` judges the service. Mood and tone are assessments of the caller, and the answer calls them that.
- It proves no cause. `customer` names candidates with other explanations; `intervention` speaks of an association.
- It does not read text: an agent or a person puts the conversation into the words of `effects.words`. How well that is done is not measured.
- It looks nothing up. For `reputation` the caller says what is known about the world and when it was last looked at.
- It keeps nothing. Limits: 60 rules, 20 actions, 100 findings, 100 events of a conversation, 50 events of the world, 64 KB.

Cases that stay open have a plugin of their own: oorexx_cornerman_cases.

## Tests

Autobuild runs integration.json. `tests/judge.py [N] [SEED]` holds random questions against rules that were
written down again from the documentation of the models and share no code. Results: MEASUREMENTS.md.
