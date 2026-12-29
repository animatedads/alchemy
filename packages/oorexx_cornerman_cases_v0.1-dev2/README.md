# oorexx_cornerman_cases v0.1-dev2

Architecture: Tom Dyer. This package, its tests and this text: Claude (Opus 5.6), 29 December 2026. The model, relationship_case_v0.2: ChatGPT, not changed.
Lane: cornerman-effects. Core: oorexx_cornerman v0.1-dev44 or newer. Nothing is installed: a line in plugins.book needs the signature of Tom Dyer.

A Cornerman plugin for complaints, referrals and other cases. A company writes down its way of working once. From then on every case says which step is open now,
what is missing, who may take it and who may see it. Fixed rules decide; no language model takes part.

## Begin

1. `cases.words` gives the words and two policies, COMPLAINTS and REFERRALS, that can be sent as they are. They are examples, no law and nobody's real way of working.
2. `cases.policy_put` with `{"by":"T-1","try":true,"policy":{...}}` checks a policy; without `try` it publishes it.
3. `cases.open`, then `cases.next`: what can happen now, and what is missing.
4. `cases.attach` and `cases.step`. `cases.get`, `cases.find`, `cases.policies` look; `cases.erase` erases for good.

For a program, with a key of the page /programs: `POST /api/cases/` get, next, find, policies (and `GET /api/cases/words`), and `POST /api/casework/` open, attach, step,
erase, policy. The JSON is the same as `request` over MCP.

    {"case":"K-1","policy":"COMPLAINTS","kind":"COMPLAINT","by":"S-1","role":"SERVICE","key":"a1"}
    {"case":"K-1","role":"COMPLAINTS"}
    {"case":"K-1","by":"B-1","role":"COMPLAINTS","do":"TAKE_UP","ifState":"NEW","key":"a2"}

## A policy

`opens` (kind, by, state, priority, secrecy, owner), `attach` (kind, state, what, sort, by, allow), `steps` (kind, from, do, to, by, needs), `views` (kind, role, upTo,
above) and `ends`. A field that is left out means any. The most specific rule holds, then the smaller id.

It is not published when it cannot work, and each problem is named: a state without a way to an end, a step that needs what nobody may attach, a state that no case
reaches, a step that is never used, a role that a rule names and that does not see the case.

A version that was published never changes. A case keeps the version under which it was opened. Who sees what always follows the newest version, at once.

## What a step answers

| Status | Meaning | Counts |
|---|---|---|
| MOVED | the step was taken | yes |
| FORBIDDEN | a rule forbids to attach this | yes |
| MISSING | something must be attached first; it is named | no |
| OTHER_ROLE | the policy leaves the step to other roles; they are named | no |
| NO_RULE | the policy does not say | no |
| RESTRICTED | there is such a case, and this role may know no more | no |

Meter: `cases.decisions`. "No charge for no decision" (Tom Dyer, 29 December 2026). Opening, attaching, asking, reading, policies and wrong input do not count.

## People and data

- **The role is what the caller says.** The caller's own system must know who its people are. This plugin cannot check it.
- A case holds references only: a kind, a system and a number there. No text, no name; an address with @ is refused. A number can still point to a person.
- A role that may not see a case gets the same answer as for a case that does not exist, and cannot act on it. One exception: whoever opens a case with a number that
  is taken learns that it is taken.
- The history names who, in which role, when, under which version and by which rule. Its entries are chained by SHA-256, and `chainWhole` says whether the chain fits.
  This finds a change of an entry, not somebody who can write to the store and computes the whole chain again.
- `cases.erase` removes everything but the number and the day. Send the same `key` when you repeat a call; the last 50 answers of a case are kept for this.

## Limits

5,000 cases, 50 policies; 300 things and 1,000 entries for a case; a policy with 20 opens, 60 attach, 60 steps, 30 views, 12 kinds; 50 cases in a list; 64 KB.

## Not there yet

Dates by which something must happen, promises and callbacks (relationship_crm_v0.1), moving an open case to a newer version, a page for people, a language for the words.

## Tests

`tests/judge.py [N] [SEED]` makes random policies and random work and holds the answers against a second account of the rules that shares no code with the package or the model.
Results: MEASUREMENTS.md.
