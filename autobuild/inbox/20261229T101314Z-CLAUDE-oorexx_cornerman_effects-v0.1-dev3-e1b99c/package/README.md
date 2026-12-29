# oorexx_cornerman_effects v0.1-dev3

Architecture: Tom Dyer. This package, its tests and this text: Claude (Opus 5.6), 28 December 2026. The four models it uses: ChatGPT; two of them corrected by Claude.
Lane: cornerman-effects. Core: oorexx_cornerman v0.1-dev44 or newer. Nothing is installed: a line in plugins.book needs the signature of Tom Dyer.

A Cornerman plugin with four questions about effects. Fixed rules answer them; no language model takes part.

| Question | What it answers | Model |
|---|---|---|
| `customer` | What a conversation did to the relationship: a hard reply before a customer leaves, selling right after a warning, use of sensitive information to sell, recovery | brand_interaction_effect_v0.6 |
| `reputation` | What a planned action or reply risks, in which region, and why | reputation_effect_v0.3 |
| `legal` | What the caller's own rules and contracts say to an action, and which missing fact would settle it | legal_effect_v0.15 |
| `intervention` | Did a measure go along with what was wanted, and did something else get worse | brand_intervention_effectiveness_v0.2 |

## Ask

Over MCP: `effects.words` first, then `effects.customer`, `effects.reputation`, `effects.legal` or `effects.intervention` with `request`, JSON text.
As a program, with a key of the page /programs: `POST /api/effects/NAME` with the JSON as body. `GET /api/effects/words` gives every word and an example of each question.
At a shell, with REXX_PATH as in integration.json:

    rexx bin/effects.rex example legal > ask.json
    rexx bin/effects.rex legal ask.json

An answer has `status`, `inWords`, what led to it, `notSaid` or `missingFacts`, and `modelStatus`, the status of the model itself.

## What this package adds to the models

- The models pass over a word that they do not know in silence. Here it is refused with 422, its place and the words that count.
- Nothing given that could be judged is NOT_ASSESSED, and an action that no rule is about is NO_RULE. The models say CLEAR and ADMISSIBLE.
- `matchedNothing` and `factsNotUsed` name what met nothing. Look there for a name that was spelt in two ways.

Faults of the models that dev1 and dev2 worked around are corrected in the models since 29 December 2026 (legal_effect_v0.15, reputation_effect_v0.3; Claude,
by order of Tom Dyer), and the workarounds are gone.

## What counts

`effects.answers` counts one for an answer that decides something. Tom Dyer, 29 December 2026: "No charge for no decision". So these do not count: NOT_ASSESSED,
NO_RULE, REVIEW_REQUIRED (the rules leave it open, or a fact is missing), INSUFFICIENT, HOLD_REFRESH_REQUIRED, and a question that was refused. REVIEW, WARN, HOLD and
CLEAR are findings and count.

## What it does not do

- It gives no legal advice and holds no law. `legal` applies the rules that the caller sends.
- It gives no score of a person. `customer` judges the service. Mood and tone are assessments of the caller, and the answer calls them that.
- It proves no cause. `customer` names candidates with other explanations; `intervention` speaks of an association.
- It does not read text: an agent or a person puts the conversation into the words of `effects.words`. How well that is done is not measured.
- It looks nothing up. For `reputation` the caller says what is known about the world and when it was last looked at.
- It keeps nothing. Limits: 60 rules, 100 events of a conversation, 50 events of the world, 64 KB.

Not here yet: cases that stay open (relationship_case_v0.2 and its service) and security_effect_v0.14. Both keep a state and need a store for each customer.

## Tests

Autobuild runs integration.json. `tests/judge.py [N] [SEED]` holds random questions against rules that were
written down again from the documentation of the models and share no code. Results: MEASUREMENTS.md.
