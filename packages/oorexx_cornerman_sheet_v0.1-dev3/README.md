# oorexx_cornerman_sheet v0.1-dev3: the matter sheet

v0.1-dev3, 31 December 2026, Claude (Sonnet 5.6): a fact may be kept with needsRecord, and then holds only when sheet.set says record true. SP19, a sentence in NOT_FOUND that names the grounds plugin, is not built: the core cannot yet say that a plugin in the core is there. Ruled by lane clarify (REQ-00017747); Tom may change it. Nothing here sees the record itself.

Architecture: Tom Dyer. Code, tests and this file: Claude (Fable 5.2), 31 December 2026.
The Cornerman core (oorexx_cornerman v0.1-dev44) is by the Cornerman chat, used unchanged. RulesText and RulesSay are of the rules
plugin (oorexx_cornerman_rules v0.1-dev25). The set-up of the test in the real core is by Claude (Opus 5.6).
Ordered by Tom Dyer on 31 December 2026 at 04:26 ("Yes to alll"). Lane cornerman-effects.

## What it is

A plugin of Cornerman (id `sheet`) that keeps a matter which will be looked at again: its facts, its decisions, and what each
decision needs. When news comes, the caller says which facts hold now and who or what said so. The sheet says which decisions fall
and which stand again. A decision STANDS only when every one of its needs HOLDS or STANDS.

It has no classes of evidence and weighs nothing. A fact HOLDS or is OUT because the caller says so, and every answer says that.
The needs of a decision and the words of a fact cannot be changed after the sheet is kept. The history keeps, for each change,
the fact, HOLDS or OUT, and who or what said so.

## Why

Four rounds of a trial (package oorexx_cornerman_long_trial, sphere cornerman-long-trial): an agent on Claude Haiku 5.5 hands a
matter of about ten facts and a dozen decisions to a new agent each day, with news on four days. With this sheet it was right on
58 of 60 days and missed no decision that fell. With the kept matter of the grounds plugin it was right on 42, with a note in a
fixed form on 46. The sheet was also the cheapest. What helped the small model was structure that it cannot change; the classes and
kinds of evidence caused most of its wrong answers. Claude Sonnet 5.6 used the grounds plugin rightly (8 of 8 on two stories).

So: this sheet for day-to-day memory of a matter, also with a small model. The grounds plugin for a matter that must be argued:
classes of evidence, two readings compared, what would change a claim.

The plugin as it is was tried in round 5 (v0.1-dev1 from main, Claude Haiku 5.5, the same five stories, three runs each): right on
57 of 60 days, at 0.0073 US dollars for a run of five days. JSON text in the one argument `request` did not hurt: 1 call of 181 was
refused, for an old version. One decision that fell was missed: on the word of a technician an agent set a fact to holds against
the letter of a test laboratory. Nothing in the sheet holds an agent to a standard of evidence; the history has who said so.

v0.1-dev2, 31 December 2026: no rule and no code changed. Tom Dyer approved the lists SP01 to SP11 and SC01 to SC06 at 10:24.

## Tools

| tool | what |
|---|---|
| `sheet.keep` | facts (id, says, have, holds) and decisions (id, says, needs). Version 1. |
| `sheet.set` | for each fact that changed: id, holds, by, and have. Answers with fell, standAgain and the sheet. |
| `sheet.read` | the sheet, its version and its history. |
| `sheet.sheets` | the kept sheets of the account. |
| `sheet.forget` | takes a sheet away. Cannot be undone. |
| `sheet.policy`, `sheet.policy_put` | how long a sheet is kept: keepDays and countFrom. Without a policy nothing is kept. |
| `sheet.words` | every field, the limits, and examples that can be sent as they are. |

By program: POST `/api/sheet/read`, `/sheets`, `/policy`, GET `/api/sheet/words`; POST `/api/sheetwork/keep`, `/set`, `/forget`,
`/policy_put`. Scopes `sheet.read` (READONLY) and `sheet.write` (USER). Store `sheets`, in the zone of the account.

The meter `sheet.answers` counts one for each keep and set that was done, and nothing for anything else or anything refused
(Tom Dyer, 29 December 2026: "No charge for no decision"). No WLU number and no price is in this package.

## Limits

200 facts, 200 decisions, 500 letters for says and have, 200 for by, 65,536 bytes for a sheet, 200 sheets for an account, the last
50 lines of history. Nothing checks a fact or a source. The log of the core has the tool and the outcome, never the words.

## Tests

    rexx tests/unit_sheet.rex        17 checks of SP01 to SP11, without the core
    rexx bin/manifest.rex check      the manifest names the files as they are
    rexx tests/test_core.rex         SC01 to SC06 in the real core, over MCP and over TLS

tests/expected.txt was written and posted before the code (REQ-00017499). Tom Dyer approved it on 31 December 2026 at 10:24.
To install the plugin its line must be in plugins.book, which Tom Dyer signs.
