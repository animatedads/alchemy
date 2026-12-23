# oorexx_cornerman_rules v0.1-dev3

Architecture: Tom Dyer. Code and text: Claude (Opus 5.6), 23 December 2026.
Rule engine used, not changed: oorexx_business_rules v0.1-dev13, by ChatGPT.
Core: tested in oorexx_cornerman v0.1-dev32. Lane: cornerman-rules.

A Cornerman plugin. A customer makes a named decision endpoint, such as
`checkPermitted` or `SourceControlLocation`: its parameters, what comes back, and
groups of rules. Agents and programs call it and get a decision with its reasons.

## The shortest path

    rules.rule_put      group src, rule {"id":"now","rule":"code -> git"}
    rules.endpoint_put  {"endpoint":"SourceControlLocation","groups":["src"],
                         "returns":[{"name":"code","type":"STRING","values":["git","sourceforge"]}]}
    rules.release       endpoint SourceControlLocation      (into dev)
    rules.promote       to live, then to prod
    rules.call          endpoint SourceControlLocation      -> {"code":"git"}

`examples/permitted.rex` runs a larger one from first rule to coverage page.

## Rules

One of three forms:

- a sentence: `if age < 18 and not (place = "Wales") then permitted -> no`.
  Signs: = != < <= > >= in ( ), and, or, not, brackets. `code -> git` alone is always so.
- `when` and `then`: `{"when":{"age":"< 18"},"then":{"permitted":"no"}}`
- `language` and `definition`: any language below.

Every rule can have `title`, `source`, `owner`, `from` (the day it comes into force),
`until`, `regions`, `exceptRegions`, `applies`, `mandatory`, `priority`.

- **Dates.** A new revision with a later `from` leaves the old one in force until the
  day before. With the same or an earlier `from` it replaces the later ones. When a
  revision ends, the one before it does not come back.
- **LATEST** is how opinions are combined unless the endpoint says otherwise: the rule
  that came into force last counts, and where it has no opinion the earlier rule stands.
  Two rules of the same date that disagree are a conflict.
- **History.** Every revision is kept with who, when and why, in a chain of digests.
  `rules.history` says INTACT, or BROKEN and where. Somebody who can write the store could
  rewrite the whole chain; the core's own journal has the digest of every change.
- **Branches.** `rules.branch`, `rules.compare`, `rules.merge`. Where both sides changed one
  rule the merge stops and asks. An endpoint can use a group under a condition
  (`{"group":"eu","applies":{"place":["France"]}}`): a branch of the decision.

## dev, live, prod

`rules.release` puts a release into dev. `rules.promote` moves the same release to live,
then prod. dev takes conflicts and gaps, to try them. live and prod refuse conflicts, and
refuse gaps or an unfinished check unless somebody accepts that. A call goes to prod
unless it names a stage, and never falls back to another. `rules.rollback` goes back to a
release that was in the stage before. `rules.impact` says what would change, with example calls.

## Questions and lookups

A rule can need a value that somebody else must give.

- `questions`: YESNO, LIKELIHOOD (the PHIA words, in order), PROBABILITY, CHOICE, NUMBER.
- `lookups`: `project("sourceforge migration").state` in a sentence.
- `from`, for all stages or for each: LLM, API, PERSON, ENDPOINT (another endpoint of the
  same customer) or NOTED (the last `rules.note` about it, with `maxAgeDays`).

A question is put only when its answer can change the decision, and only the
parameters in `sends` go with it. A reply that is not one of the allowed answers is no
answer. Then `ifNoAnswer` is used and marked as assumed, or the call answers QUESTIONS.
A caller may answer only questions with `callerMayAnswer`: otherwise an agent that asks for
permission would judge its own case.

**What works today:** NOTED, ENDPOINT, and answers from a caller that may answer. LLM and API
need a door in the core that a plugin can use; `RulesDesk~answerer` is where it goes.
A probability from an LLM is its opinion, not a measured frequency.

## A task for an LLM on a date

`rules.task_put`: a date, an instruction, the rule to set when the answer is yes, and when to
look again. Something must start the agent each day, for example its own scheduler:

    Call rules.tasks with due = true. Do each task. Report with rules.task_report.

The user writes the rule beforehand; the agent only reports YES, NO or CANNOT_TELL with
evidence. The rule goes to prod only when the task says so and nothing else is waiting.
Prefer a dated rule with a lookup when the state can be looked up: then no agent needs
the right to change rules.

## Who may do what through MCP

- An agent that **requests** has a read-only account: `rules.call`, `rules.describe`. The core has
  two roles, so it can also read groups, history and reports. It cannot change anything.
- An agent that **configures for a user** works in the user's account and names itself in
  `agent`. History records both. The name is what the agent says; it is not proved.

## Plain HTTP

`RulesDesk~bodyFor(verb, path, body)` gives the status code and JSON for
`POST /api/decide/NAME`. The core has no such route yet. `rules.describe` gives the OpenAPI text.

## The call gateway

A client's program calls `/api/gateway/NAME/...` as if it were the API behind it. The rules
decide what happens to the call. In the definition of the endpoint (`examples/gateway.json`):

    "gateway": {
      "read":    {"repo":"path.1", "amount":"body.order.amount", "region":"header.x-region",
                  "tag":{"from":"query.tag","ifAbsent":"none"}},
      "by":      "code",
      "do":      {"git":{"action":"PASS","target":"git"},
                  "sourceforge":{"action":"REDIRECT","target":"sf"}},
      "targets": {"git":{"url":{"dev":"https://dev.git.example.org/api","prod":"https://git.example.org/api"},
                         "rest":true,"query":true,"credential":"git-key"},
                  "sf":{"url":"https://sourceforge.example.org/p/{repo}"}}}

| Action | What the client gets |
|---|---|
| PASS | the target's own answer, unchanged: also its redirects and its own questions |
| REDIRECT | 307, 302 or 303 and Location. Never a permanent one: rules have dates |
| ANSWER | the decision |
| REFUSE | 403, or the status and message of the endpoint |
| clarify | 422 `application/problem+json` with `needs`: each has name, `in` (where to put it), a JSON schema, and the question. The client sends the whole call again. Nothing is kept, and the rules are asked afresh |

- No decision means that nothing is carried (503). There is no default target.
- A parameter that is absent is not known, and the client is asked when it matters. `ifAbsent` says what absence means.
- `Decision-Stage` picks dev, live or prod; `Decision-Answers` holds answers as JSON. Every answer names endpoint, stage, release and digest.
- The client cannot choose the host. Parameters go into path and query only, encoded.
- A call that can be read in two ways is refused: a JSON name twice, a query name or header that is read and comes twice, a number such as 1e3 or 007. Otherwise the rules could judge one value and the target act on another.
- `Authorization`, `Cookie` and hop-by-hop headers are not passed on. `credential` is the name of a key; the carrier adds it.
- When a target fails after it may have acted, the answer says `mayHaveActed` and nothing is sent again.
- `rules.gateway_try` shows over MCP what would happen, without carrying and without the target's host.

**Meters.** The plugin reports facts, never WLU or a price: `rules.decisions` (1 when the rules decided, also
when they decided to refuse), `rules.evaluated` (rules looked at, in every round, also for a try) and
`rules.carried` (1 when a target answered). A bad parameter, a call that needs more, a gap or a conflict is no
decision. An endpoint that asks another one counts as one decision. The core does the rest. The core's route
will read them from `RulesDesk~work`; the MCP tools report them already.

**The carrier.** The plugin carries nothing itself. `RulesDesk~carrier` is an object with the method
`carry(packet)`. The packet has method, url, headers, body, credential (a name), timeoutSeconds, maxBody,
`publicOnly` (after looking up the name, refuse a private address) and `followRedirects` (always false).
It answers a directory: status, headers, body; or failed (TIMEOUT, CONNECT, ...) and sent. The core has no such
door yet, so PASS answers 503 there. The other four work without one, once the core has the route.

## Coverage

`rules.coverage`: for each period and region covered, gaps, conflict or not proved; every rule
with its state and warnings; counts of real calls. As data or one HTML page
(`examples/coverage.html`). Counts only: no parameters and no answers.

---

A release made by dev2 is refused by dev3, because the digest now covers questions, lookups and gateway too: release it again.

---

The rest describes a whole declaration in one JSON text, for `rules.check` and `rules.decide`.

## A declaration

See `examples/loan.json`.

- `fields`: name, type (NUMBER, STRING, BOOLEAN, DATE, RELATION), and limits:
  `values`, `min`, `max`, `whole`. Limits matter: they say which requests are
  allowed, so the check looks for gaps there and nowhere else.
- `outputs`: name, type, `values`, and `combine`, how several opinions become one.
- `rules`: `id`, `language`, `version`, `definition`, `output`. Optional:
  `applies` (field to test; the rule is used only then), `from` and `until`
  (first and last day, both included), `priority`, `mandatory`, `map` (what the
  rule says, to a value of the output). A rule that says `NONE` has no opinion.
- `derived`: a name given by one rule and read by others.
- `otherwise`: the value of an output when no rule speaks. The answer says so.

`combine`: ANY (all must agree), UNIQUE (only one may speak), SEVEREST (first in
`values`), PRIORITY (highest number), SUM, MIN, MAX, COLLECT (a list). For the
first four a `mandatory` rule that speaks silences those that are not mandatory.

## Languages

| Language | Reads | For |
|---|---|---|
| DECISION-TABLE 1 | numbers, text, true/false, dates | tables with the DMN hit policies (this package) |
| FEEL 1.5-profile2, profile1 | numbers | one expression. Not full FEEL |
| DATALOG positive-2, positive-1 | relations, numbers | facts and clauses with one query |
| NORMATIVE snapshot-1 | numbers, dates | oblige, prohibit, permit |
| NUMERIC-DECISION 1, LITERAL-DECISION 1 | numbers; nothing | one limit; a constant |

"Numbers" includes true/false as 1/0 and a date as YYYYMMDD. A rule that reads
text in a language that has none is refused with that reason. A new language needs
the engine's plugin contract and one line in `RulesLanguages`.

    policy UNIQUE
    age | country || decision
    < 18 | - || "REJECT"
    [18..65) | "UK","IE" || "APPROVE"

## What PROVED means

A rule that only compares facts with limits says the same everywhere between two
limits, so one request for each interval stands for all of them. The check runs
the real rules on those: that is PROVED. Where a rule calculates with a fact that has no
short list of values, compares two facts, or the cases are too many, the answer is SAMPLED: what is
reported is real, and something may be missing. Relations are NOT_ANALYSED.
`proof` is about gaps, `conflicts` about conflicts; they can differ.
Conflicts under PRIORITY or with mandatory rules are SAMPLED when the cases are
too many to walk.

## Publishing

An endpoint with an error is not published. One with gaps needs `accept_gaps`. A
published version never changes; every decision names its version and SHA-256.
Each customer's library is in that customer's own zoned store.

## Install

The plugin needs `oorexx_business_rules_v0.1-dev23` on Cornerman's REXX_PATH and a
line in `plugins.book`, signed by Tom Dyer. Nothing is installed or sealed yet.

## At a shell

    rexx bin/rules.rex check examples/loan.json
    rexx bin/rules.rex decide examples/loan.json examples/loan.facts.json
    rexx bin/rules.rex dmn examples/approval.dmn holiday 1

## Limits

- The core passes scalar arguments, so declarations and facts travel as JSON text.
- The store has no "write only if absent": two publishes of one new version at the
  same moment could both be accepted, and the later text would stand.
- DMN import takes decision tables and simple expressions. Contexts, functions,
  invocations and imported models are named and left out.
- One tool call does a limited amount of work, under one second here for 60 rules on 10 parameters. Beyond it the check says SAMPLED. `bin/rules.rex check` has no limit.
- Without OpenSSL the digest runs in Rexx and takes seconds. In the core it does not.
- It tells whether rules are consistent and complete, not whether they are right
  or lawful.

## Tests

`rexx bin/run_integration.rex .` with ALCHEMY_REPO_ROOT set. The Cornerman core
test builds librexxsql.so unless REXXSQL_LIB names one. `tests/brute.py` is Python
on purpose: a judge that shares no code with the thing it judges. Results:
`MEASUREMENTS.md`. DMN models of the kit are not in the package.
