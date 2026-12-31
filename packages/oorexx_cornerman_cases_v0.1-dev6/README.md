# oorexx_cornerman_cases v0.1-dev6

v0.1-dev6, 31 December 2026, Claude (Sonnet 5.6): the test CC10 mixed the date of the machine with the fixed clock of the test and failed from 30 December on. Test only; no rule and no behaviour changes.

Architecture: Tom Dyer. This package, its tests and this text: Claude (Opus 5.6), 29 December 2026. The model, relationship_case_v0.2: ChatGPT, not changed.
Lane: cornerman-effects. Core: oorexx_cornerman v0.1-dev44 or newer. Nothing is installed: a line in plugins.book needs the signature of Tom Dyer.

A Cornerman plugin for complaints, referrals and other cases. A company writes down its way of working once. From then on every case says which step is open now,
what is missing, who may take it, who may see it, what was promised and what is overdue. Fixed rules decide; no language model takes part.

## Begin

1. `cases.words` gives the words and two policies, COMPLAINTS and REFERRALS, that can be sent as they are. They are examples, no law and nobody's real way of working.
2. `cases.policy_put` with `{"by":"T-1","try":true,"policy":{...}}` checks a policy; without `try` it publishes it.
3. `cases.open`, then `cases.next`: what can happen now, and what is missing.
4. `cases.attach` and `cases.step`. `cases.promise` records a promise such as a callback, `cases.settle` keeps, moves or cancels it, and
   `cases.due` lists what is overdue and what comes next. `cases.get`, `cases.find`, `cases.policies` look; `cases.erase` erases for good.

For a program, with a key of the page /programs: `POST /api/cases/` get, next, find, due, reminders, policies (and `GET /api/cases/words`), and `POST /api/casework/` open, attach, step,
promise, settle, reminded, erase, policy. The JSON is the same as `request` over MCP.

    {"case":"K-1","policy":"COMPLAINTS","kind":"COMPLAINT","by":"S-1","role":"SERVICE","key":"a1"}
    {"case":"K-1","role":"COMPLAINTS"}
    {"case":"K-1","by":"B-1","role":"COMPLAINTS","do":"TAKE_UP","ifState":"NEW","key":"a2"}

## A policy

`opens` (kind, by, state, priority, secrecy, owner), `attach` (kind, state, what, sort, by, allow), `steps` (kind, from, do, to, by, needs), `views` (kind, role, upTo,
above) and `ends`. A field that is left out means any. The most specific rule holds, then the smaller id.

It is not published when it cannot work, and each problem is named: a state without a way to an end, a step that needs what nobody may attach, a state that no case
reaches, a step that is never used, a role that a rule names and that does not see the case.

A version that was published never changes. A case keeps the version under which it was opened. Who sees what always follows the newest version, at once.

## Deadlines and promises

    "calendar":{"workdays":["MON","TUE","WED","THU","FRI"],"holidays":["2027-01-01"]},
    "deadlines":[{"id":"answered","stops":["CLOSED"],"within":56,"unit":"DAYS"}],
    "promises":[{"id":"call-back","what":"CALLBACK","do":"MAKE","within":5,"unit":"WORKDAYS"},{"id":"keep","do":"KEEP"}]

A **deadline** runs by itself, from the opening of a case or from the state in `starts`, until one of the states in `stops` or the end of the case. It is worked out
from the history each time, so nobody can forget to start it. RUNNING, OVERDUE, MET or MISSED.

A **promise** is made by somebody: what, until when, whose. Give `due`, or `within` and `unit`, such as `"within":1,"unit":"WORKDAYS"`: then the calendar of the policy finds the day. The policy says who may make, keep, move or cancel it and how far ahead it may lie. OPEN, OVERDUE, KEPT,
KEPT_LATE or CANCELLED. A promise that was moved shows its first date and how often it was moved. A case may end while a promise is open; the answer then says so.

Units: HOURS to the second; DAYS, WORKDAYS and MONTHS until 23:59:59 **UTC** of the last day, and the day of the start is not counted. In a British summer that is one
hour after local midnight. The plugin knows no public holidays: name them in `calendar`. A working-day date after the last holiday named has `beyondHolidays`.
A case keeps the calendar of its own policy version. The numbers in the examples are examples and no legal advice about any deadline.

`cases.due` is the list to look at. With `more`, put `next` into `from` of the next call. `more` can also be true when
100 cases were looked at and nothing in them was for this role; go on until it is false.

## Reminders

    "reminders":[{"id":"soon","about":"DEADLINE","what":"ANSWERED","when":"BEFORE","count":5,"unit":"WORKDAYS"},
                 {"id":"call-late","about":"PROMISE","when":"AFTER","count":1,"unit":"WORKDAYS","to":"COMPLAINTS"}]

A reminder goes to the role in `to`, or to the role whose the deadline or the promise is. By days it is ripe from the beginning of that day in UTC. When a promise
is moved, kept or cancelled its old reminders are gone, and a moved one is reminded of by its new date.

`cases.reminders` gives what is ripe for a role and changes nothing. A reminder comes again at every call until `cases.reminded` says that it arrived.

**The plugin does not start itself and sends nothing.** Something has to ask. `bin/remind.rex` does this today, from cron, on Linux with curl. It hands each reminder
to your command: one sentence on standard input, the parts in the environment (REMIND_TO, REMIND_CASE, REMIND_DUE and others). Only when the command ends with 0
the reminder is acknowledged. A crash in between can send up to ten of them twice; it loses none.

    CORNERMAN_KEY_FILE=$HOME/cornerman.key rexx bin/remind.rex SERVICE,COMPLAINTS 'mail -s "Reminder" "$REMIND_TO@example.com"'

It needs oorexx_logging v0.7 (LoggingCore.cls) and json.cls on REXX_PATH. The key file must be readable by you alone. One sender at a time for each user.

## What a step answers

| Status | Meaning | Counts |
|---|---|---|
| MOVED | the step was taken | yes |
| FORBIDDEN | a rule forbids to attach this | yes |
| MISSING | something must be attached first; it is named | no |
| OTHER_ROLE | the policy leaves the step to other roles; they are named | no |
| NO_RULE | the policy does not say | no |
| RESTRICTED | there is such a case, and this role may know no more | no |

Meter: `cases.decisions`. "No charge for no decision" (Tom Dyer, 29 December 2026). Opening, attaching, asking, reading, policies and wrong input do not count. Making, keeping, moving or cancelling a promise does not count; a rule that
forbids it, or a limit of a rule that it goes over, does.

## People and data

- **The role is what the caller says.** The caller's own system must know who its people are. This plugin cannot check it.
- A case holds references only: a kind, a system and a number there. No text, no name; an address with @ is refused. A number can still point to a person.
- A role that may not see a case gets the same answer as for a case that does not exist, and cannot act on it. One exception: whoever opens a case with a number that
  is taken learns that it is taken.
- The history names who, in which role, when, under which version and by which rule. Its entries are chained by SHA-256, and `chainWhole` says whether the chain fits.
  This finds a change of an entry, not somebody who can write to the store and computes the whole chain again.
- `cases.erase` removes everything but the number and the day. Send the same `key` when you repeat a call; the last 50 answers of a case are kept for this.

## Limits

5,000 cases, 50 policies; 300 things, 100 promises and 1,000 entries for a case; a policy with 20 opens, 60 attach, 60 steps, 30 views, 12 kinds, 10 deadlines, 40 rules for promises, 20 reminders, 400 holidays; 50 cases in a list; 64 KB.

## Not there yet

A start by the clock inside Cornerman (asked of the core), time zones, moving an open case to a newer version, a page for people, a language for the words.

## Tests

`tests/judge.py [N] [SEED]` makes random policies and random work and holds the answers against a second account of the rules that shares no code with the package or the model.
Results: MEASUREMENTS.md.

The promise rules of relationship_crm_v0.1 are not used: they look at the state, the action and the role, and not at what is promised or how far ahead.
