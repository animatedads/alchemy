# oorexx_cornerman_build_trial v0.1-dev1

Can an agent on a small model set up business rules and ways of working in Cornerman, from what a company writes in plain words? Model: claude-haiku-5-5. Order: Tom Dyer, 29 December 2026, 15:38.

Architecture: Tom Dyer. Code, jobs and right results: Claude (Opus 5.6). The agent under test: Claude Haiku 5.5. Rule engine and case model: ChatGPT.

## The answer

What the agent built was used by a program with every combination of a grid, or along written stories, and compared with results that were written first. Jobs that were held back, three times each:

| | cases dev5 | rules dev26 | rules dev27 |
|---|---|---|---|
| Everything right | 18 of 18 | 16 of 30 | 22 of 30 |
| Single calls that were decided wrongly | 0 | 0 | 0 |
| Decided where the text is open | - | 0 | 0 |
| Calls of tools for one job | 3.3 | 25.0 | 12.1 |
| Refused by the plugin | 0 | 4.3 | 0.5 |
| Seconds | 16 | 51 | 21 |
| US dollars, list price | 0.0031 | 0.0117 | 0.0050 |

- **cases explains itself**: two example policies in cases.words were enough, also for a text in Spanish.
- **rules did not**: an agent had to find the shape of an endpoint from error messages, began with tools that lead nowhere, and was told that a rule was wrong when a parameter was. Corrected in dev27.
- **Nobody guessed.** Where a text was silent or contradicted itself, the agent left the case open and said so.

The eight that were not whole with dev27: three times the text really did not say what holds (RH2: a basket below 50 pounds), once the agent stopped at the contradiction and asked, and four times
it gave the endpoint or the result another name, because "Endpoint signature." can be read as a heading. With the names in quotation marks 12 of 12 came out right.

## Advice for whoever writes the text

1. Put names in quotation marks: the endpoint is called "signature".
2. Say what holds in all other cases, or it is left open.
3. Say whether it is a decision about a person. The plugin asks before prod, and the agent will not answer for you.
4. "10 days" beside "we work Monday to Friday" can be read in two ways. Say calendar days or working days.

## What this does not show

- The policies are short and invented, and one author wrote them, the results and the plugins.
- The texts of the practice jobs were made clearer after agents had stumbled over them; tests/expected.txt says where. Those of the held-back jobs got one sentence more, before any model saw them.
- The first run (results/first) is in the package too: 3 of 12 for rules and 3 of 6 for cases, because the texts left out what the plugins must know.
- One model with its usual settings, on one afternoon; the tools ran the real classes of the plugins, not a core.

## To look at it

    rexx use.rex results/after RH detail
    rexx use.rex results/after RH each
    rexx tests/test_build.rex

They call nobody. To ask a model again: CONVO_KEY_CONF, RULES_PLUGIN, CASES_PLUGIN, LEDGER and LIMIT_USD, then sh trial.sh claude-haiku-5-5 NEWFOLDER RH 3.
