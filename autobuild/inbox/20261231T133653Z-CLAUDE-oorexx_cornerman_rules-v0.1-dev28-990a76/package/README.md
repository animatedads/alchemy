# oorexx_cornerman_rules v0.1-dev28

v0.1-dev28, 31 December 2026, Claude (Sonnet 5.6): records an approval in tests/expected.txt. No rule and no behaviour changed.

Architecture: Tom Dyer. Code and text: Claude (Opus 5.6), 23 December 2026.
Rule engine used, not changed: oorexx_business_rules v0.1-dev13, by ChatGPT.
Core: tested in oorexx_cornerman v0.1-dev43, and asks for that one or a newer one: older cores have no pages for plugins. Lane: cornerman-rules.

A Cornerman plugin. A customer makes a named decision endpoint, such as
`checkPermitted` or `SourceControlLocation`: its parameters, what comes back, and
groups of rules. Agents and programs call it and get a decision with its reasons.


## Try it on your own computer

    sh bin/try.sh

It starts the real Cornerman core with this plugin, on your computer only, with an example endpoint and a prompt.
Type `help`. `key anthropic` and then `message TEXT` asks a real model on your own key, at most 0.05 USD a question and
0.50 USD a day; the key is typed unseen and stays in the scratch node until `quit`. `code python` writes code that runs as it is in another terminal. It needs ooRexx, curl, openssl and the
repository of the estate; if this package is not in its `packages/`, set `ALCHEMY_REPO_ROOT`. `quit` stops it and deletes its keys.

## The page

Signed in to Cornerman, open `/plugin/rules/`. No LLM is needed for it. It shows every decision with the release in dev, live and prod,
and for each decision:

- **Holes**: one case at a time that the rules do not settle, with an example and choices. A choice becomes a rule.
- **Try it**: a field for each parameter, the answer in words and the rules behind it. A right answer can be kept as a case that must stay.
  A try that is decided counts as one decision of the allowance; others do not count.
- **Rules**: each with its sentence, days, areas, source and state.
- **Release**: check, put into dev, on to live and prod, and back to an earlier release. Live and prod ask twice; gaps need a tick.

What it does not do: write or change a rule by hand, make a decision endpoint, or set up a chain or a gateway. An agent does these over MCP.
It uses the same tools as an agent does, with the rights of the account: one that may only read can look and try. It keeps nothing in the browser.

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
  Signs: = != < <= > >= in ( ), not in ( ), is, is not, and, or, not, brackets. `code -> git` alone is always so.
- `when` and `then`: `{"when":{"age":"< 18"},"then":{"permitted":"no"}}`
- `language` and `definition`: any language below.

**Lists.** Tags, products in a basket, countries: `{"name":"tags","type":"STRING","list":true}`. The call sends `"tags":["red","new"]`, up to 1,000 items,
also `[]`. A rule asks what is in it:

    if tags has "red" and not (tags has "sold") then permitted -> yes
    if tags has any ("red", "blue") then permitted -> yes
    if tags has all ("red", "blue") then permitted -> yes
    if count(tags) > 10 then permitted -> no

With `when` it is a name: `{"when":{"tags has red":true}}`. Each item that a rule names is yes or no, so the check stays a proof whatever else is in the
list. `count` counts an item twice when it comes twice. The check knows that a list with "red" in it is not empty, so it reports no hole that cannot be.

**Baskets.** Rows with several columns, such as the lines of an order:

    {"name":"basket","type":"ROWS","columns":[{"name":"product","type":"STRING"},
      {"name":"price","type":"NUMBER","min":0},{"name":"quantity","type":"NUMBER","min":1,"whole":true}]}

The call sends `"basket":[{"product":"tea","price":2.5,"quantity":4}]`. A rule counts rows, or multiplies columns and adds up:

    if sum(basket.price * basket.quantity) > 100 then shipping -> free
    if count(basket where product = "wine" and price > 50) > 0 then checkAge -> yes
    if sum(basket.quantity where product in ("wine", "beer")) > 6 then permitted -> refer

After `where`: a column, a sign and a value, joined with `and`. Such a number also stands in `when`, in `applies` and at the head of a table column.
Sums are exact decimals: 0.1 + 0.2 is 0.3. Every row needs every column that has no default; a column that the endpoint does not know is not used, and is named in `ignored`.

- **The check** gives a basket for each hole and each conflict, and has tried it. Where it cannot rule one out and finds no such basket, a note says so
  (`MAYBE_GAP`, `MAYBE_CONFLICT`) and the check does not say PROVED.
- **How many rows.** Up to 1,000; fewer when the rules work out more than 20 numbers from them (20,000 divided by the numbers), and in a chain that asks
  more than one endpoint about one basket (400 divided by the steps). `rules.describe` names the number as `maxItems`. All kept cases of an endpoint
  together hold 1,000 rows.
- From the gateway a basket comes from a JSON body, not from an address.
- **A column that may be left out** has a default: `{"name":"quantity","type":"NUMBER","min":1,"default":1}`. A row without it, or with null, counts as if it
  said 1, and the receipt shows the 1. Only columns have this: a parameter that is left out is missing, and a rule says what holds then. To change or
  remove a default is told to you before it reaches prod; a new column with a default breaks no caller.
- **A fixed factor** in a sum: `sum(basket.price * basket.quantity * 1.2) > 100`. A number above 0, in any place of the product.
- Not there yet: the lowest, the highest or the average of a column; a sum minus another sum.

**Text.** Comparison is exact: "wales" is not "Wales". Give a parameter `values` and any other word is refused instead of not matching. Two ways to write the
same letter are the same: text is brought to Unicode form NFC. JSON with one name twice in an object is refused everywhere.

Every rule can have `title`, `source`, `owner`, `from` (the day it comes into force),
`until`, `regions`, `exceptRegions`, `applies`, `mandatory`, `priority`.

- **Dates.** A new revision with a later `from` leaves the old one in force until the
  day before. With the same or an earlier `from` it replaces the later ones. When a
  revision ends, the one before it does not come back.
- **LATEST** is how opinions are combined unless the endpoint says otherwise: the rule
  that came into force last counts, and where it has no opinion the earlier rule stands.
  Two rules of the same date that disagree are a conflict.
- **LATEST and regions.** The newest rule counts, not the narrowest: a UK rule of June overrules a rule for Wales of February. `rules.release`, `rules.holes` and
  `rules.coverage` warn when that happens, with an example. Use `exceptRegions` in the wider rule, a later day for the narrower one, or PRIORITY.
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

**What works today:** LLM, NOTED, ENDPOINT, and answers from a caller that may answer. API still needs a door in the core.

To let an endpoint ask an LLM, the customer puts a key of anthropic, openai or xai on the page `/keys` and a limit for this
plugin on `/questions`. Until then nothing is sent, and the answer says what is missing. In `from`, `provider`, `model` and
`maxOutputTokens` may be named. An account that may only read asks nothing. One question can take a minute.
**Tested against a provider on this computer. No model of a vendor has been called yet.**

How it asks: one question at a time, first the one on which most open rules rest, and it stops as soon as the decision is
known. The core gives four passes, so after two answers all questions that still matter go together; in a chain with
more than one step that asks they go together from the start. Nothing is written until no question is out.
A probability from an LLM is its opinion, not a measured frequency.

## A task for an LLM on a date

`rules.task_put`: a date, an instruction, the rule to set when the answer is yes, and when to
look again. Something must start the agent each day, for example its own scheduler:

    Call rules.tasks with due = true. Do each task. Report with rules.task_report.

The user writes the rule beforehand; the agent only reports YES, NO or CANNOT_TELL with
evidence. The rule goes to prod only when the task says so and nothing else is waiting.
Prefer a dated rule with a lookup when the state can be looked up: then no agent needs
the right to change rules.

## Answers that must stay

The check says whether rules agree and leave no gap. It cannot say whether they are right. The user can: "17 years old, in the UK: no".
Keep such answers beside the endpoint:

    rules.case_put  endpoint checkPermitted, case "17 in the UK", parameters {"age":17,"place":"UK"}, result {"permitted":"no"}

- Each release is held against them, and says which are broken, what came instead and which rule said it. dev takes it; **live and prod do not,
  and no flag gets round that.** Correct the rule, or change the case when the new answer is the right one. The history has both.
- `as_of` keeps a case for one day, for example the day on which a new rule starts. Without it the case is run for today.
- A case asks no LLM and nobody else: what a question would have answered goes in `answers`.
- `rules.cases` runs them against main, a stage or a release. At most 50 for an endpoint. A rollback is never held up.
- Ask the user for the right result. A case that only repeats what the rules say now protects a mistake as well as a truth.
- For decisions about people, use invented people.

## Leaving old code

The rule is in old code already. Does the endpoint decide the same?

    rules.examples  endpoint checkPermitted, language python      (or javascript, php, oorexx)

- It gives a program with up to 200 cases in it. Put the old rule into `old()` and run it. It needs no key and no network, and the old code stays with you.
- The cases are chosen: one that each rule decides, and each limit at the limit itself and right beside it. That is where `<` and `<=` differ.
- Each difference is printed with the case, both answers and the rule. It ends with 1 when there is one, so a build can run it.
- What no rule covers is printed as not decided, with what the old code says there: that may be the rule that is missing. Without a difference it then ends
  with 2, so a build does not go green while something is not decided.
- **A difference does not say who is wrong.** The user says it: correct the rule, or keep the case with `rules.case_put`.
- No difference is not a proof. Of faults planted in small rule sets, 97 to 99 in 100 were seen (MEASUREMENTS.md). What could not be tried is in the notes.
- Without `language` the cases come back as data. Lists come with items that no rule names and in another order: old code often trips over that.

## Who may do what through MCP

- An agent that **requests** has a read-only account: `rules.call`, `rules.describe`. The core has
  two roles, so it can also read groups, history and reports. It cannot change anything.
- An agent that **configures for a user** works in the user's account and names itself in
  `agent`. History records both. The name is what the agent says; it is not proved.

**Text of strangers.** What an API answers in a chain can hold text that somebody else wrote. `rules.process_run` and `rules.process_continue` carry the
core's mark for that. In `rules.call` the sentence of reason of an LLM or an API is left out, because an agent could take it for an instruction; a program
that calls `/api/decide/` gets it. The mark stops nobody from obeying: what acts needs a person's yes. `tests/check_strangers.rex` sends a mark through every way in.

## Code to paste

`rules.snippet` with an endpoint and a language gives code with the endpoint's own names in it. Show it to the
user as it is. Python, with `clients/cornerman_rules.py` beside the program:

    from cornerman_rules import decide

    if decide("checkPermitted", age=44, place="Wales")["permitted"] == "yes":

The answer has `files`: what goes beside the code (`cornerman_rules.py`, `decide.cls`, `decide.js`). For a number,
a date or free text the code keeps the value; it compares nothing.

A web page, with `decide.js` on your own site. **Not yet:** Cornerman has no address for web pages, so it shows nothing today.

    <script src="/decide.js" data-url="https://..." data-key="YOUR-PUBLIC-KEY" defer></script>
    <div data-decide="checkPermitted" data-with="age: #age, place: #place" data-show="permitted = yes" hidden> ... </div>

Also javascript (on a server), php, curl, oorexx, and `ai`: a text for CLAUDE.md or AGENTS.md that tells an AI
which writes code to call the endpoint and never to copy its rules.

- Without a decision each of them stops or stays hidden. None says yes by default.
- `rules.snippet`, `rules.describe` and the receipt and review tools work when the allowance is used up, and are not charged.
- Each says why: the words of this plugin or of Cornerman, or the HTTP status when a proxy answered. Without a key, or with a wrong one, it names
  `CORNERMAN_KEY`. No message prints the key.
- What a page hides is still in the page. The server must ask again before it does anything.
- A page may only ask an endpoint with `"public":{"sites":["https://shop.example"],"results":["permitted"]}`. It gets those results and nothing else.
- Every answer has `rulesChangeOn` when the rules in force change on a known day.
- A release that would break code already pasted goes to prod only with `accept_breaks`.

## Talk through the holes

`rules.holes` gives one hole at a time: a case that no rule covers, two rules that disagree, or something about the
data that nobody has said. It has the words to read out, an example and the choices. The user chooses, never the
agent. `rules.hole_fill` tries the choice on a copy, writes it as a rule for exactly those cases and days when the
example then gets that answer, and gives the next hole. Nothing is live before a release.

A hole that was only sampled gets no rule from samples. Two rules that come into force on the same day and disagree
cannot be settled by a later rule: that is said, and a person changes one of them.

## A chain of checks and API calls

`examples/process.json`. A process has steps:

| Step | What it does |
|---|---|
| `ask` | one of your endpoints decides. `go` lists the results that go on; every other result stops |
| `get` | reads from your API. `take` names each value, its type and limits; anything else stops |
| `person` | the run waits. The answer has `state`; your program keeps it and sends it back with the answer |
| `do` | an API call that changes something. Sent once, with an Idempotency-Key |

- Every check comes before the first `do`. A process that checks later is refused when it is put.
- A step gets what its `with` lists and nothing else. `whoGetsWhat` shows it for the whole chain.
- The result is DONE, STOPPED, WAITING, COULD_NOT_CHECK, NOT_DONE, PARTLY_DONE, UNSURE, ALREADY_SENT or INVALID. UNSURE: it may have been done, and it is not sent again.
- Give a `key`, for example the order number: the same key changes something once.
- `try` runs the checks, carries every `get`, and shows the first `do` without sending it.

## For an agent that sets rules up

`rules.words` first: the calls in their order, every field, and an example that can be sent as it is. With it an agent on Claude Haiku 5.5 needs 12 calls for an endpoint in place of
25, at less than half the cost (oorexx_cornerman_build_trial). For the user who writes the text: put the names in quotation marks (the endpoint is called "signature"), or a model may read
them as a heading; and say what holds in all other cases, or it is left open.

## Decisions about people

In an endpoint or a process:

    "data":{"about":"PEOPLE","effect":"SIGNIFICANT","decides":"MACHINE","law":["UK"],"basis":"CONTRACT",
            "purpose":"...","contact":"rights@bank.example.org","keepDays":400,"children":false,
            "fields":{"income":"PERSONAL","illness":"SPECIAL"},"condition":"EXPLICIT_CONSENT","withhold":["fraud-rule"]}

What follows from it. Sources: UK GDPR 22A to 22D (in force since 5 February 2026), EU GDPR 22, and the Information
Commission's guidance on automated decisions of 9 December 2026. **This is a tool, not legal advice.**

- Refused for live and prod, and nobody can accept it here: special category data without a condition; recognised legitimate interests as the basis (UK); no contract, law or explicit consent (EU); no contact; "a person decides" where the machine acts before a person has seen the case.
- Setting rules beforehand does not make a decision a person's decision. In a chain, a step that can say no before the person is named: there the machine decided.
- Data that is asked for and used by nothing is named, and so is sensitive data that goes to an API or an LLM.
- What nobody has said is asked, by `rules.holes` too.
- Each answer of `rules.call` and `/api/decide/` has a **mark**, such as D-4F0C..., 26 characters. Attach it to a case, and keep the answer yourself under that name: we keep neither. The same
  call gives the same mark. It is made from the parameters too, so somebody who can guess them can check the guess: treat it like a customer number, not like something anonymous.
- Each decision has a **receipt** and a **notice** in plain words. Keep the receipt; send the notice. We keep neither, only the key that seals receipts. Who can read the library can make a seal, so it proves nothing to a third party.
- `rules.receipt_check` decides again with the same release, day and answers.
- **A receipt also when nothing was decided:** something was missing or not allowed, a question had no answer, no rule covers the case, or rules disagree.
  It has the status, the time, the release and the names of what was in the way, and nothing that the caller sent. It can start a review too: whoever
  was held up can ask for a person. In Python it is `e.receipt` of `NoDecision`.
- `rules.review_open`, `rules.reviews`, `rules.review_delay`, `rules.review_close`: due in one month, put off once by at most two. Only a person closes one. A call that names an agent is refused; an agent that does not name itself cannot be seen here.

Notices are in English only. The program makes no impact assessment and keeps no register of processing.

## Over HTTPS, with a key

With Cornerman v0.1-dev37 a person makes a key for this plugin on the page `/programs`. A program sends it as
`Authorization: Bearer cmk_...`. The code of `rules.snippet` works as it is, with the key in the environment as `CORNERMAN_KEY`.

| Address | What it does |
|---|---|
| `POST /api/decide/NAME` | Decides. Body: `{"parameters":{...}}`, optional `answers`, `stage`, `asOf`. `GET` describes the endpoint |
| any method `/api/gateway/NAME/...` | The call gateway, below |
| `POST /api/process/NAME` | Runs a chain. Body: `{"parameters":{...}}`, optional `stage`, `key`, `try` |
| the same address | Goes on after a person: `{"state":{...},"answer":"yes","person":"Ann","reason":"..."}` |

- **Read `status`, not only the HTTP code.** A GAP or a CLARIFY of `/api/decide` is a 200 with no decision. The clients in `clients/` do this.
- A chain answers 200 however it ends, also UNSURE. Many programs repeat every 5xx by themselves, and this one must not be repeated blindly.
- A chain that changes something needs `key`, your own name for the run, such as the order number. The same key changes it once.
- `person` says who gave the answer. It is what your program says; it cannot be checked here.
- A gateway may read only these headers here: Decision-Stage, Decision-Answers, X-Region, X-Country, X-Language, X-Channel, X-Client, X-Version, Accept-Language. The core hands over no others, so a gateway that reads another one answers 501 and decides nothing. For something else use the query or the body.
- A header sent twice arrives as one value with a comma. It matches no rule that names a value, but `otherwise` would answer.
- The receipt of a decision about a person is in the body, with the notice. With a redirect it comes in the headers Decision-Receipt, Decision-Receipt-2 and so on: put them together, then decode base64.
- PASS, and the steps `get` and `do` of a chain, wait for the carrier of the core: 503, or NOT_DONE.
- Web pages (`/api/public/`) have no address in the core yet.
- A read-only account cannot make a key.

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
when they decided to refuse), `rules.evaluated` (rules looked at, only when they decided) and
`rules.carried` (1 when a target answered). A bad parameter, a call that needs more, a gap or a conflict is no
decision, and then nothing is reported at all: "No charge for no decision" (Tom Dyer, 29 December 2026). An endpoint that asks another one counts as one decision. The core does the rest. The core's route
will read them from `RulesDesk~work`; the MCP tools report them already.

**The carrier.** The plugin carries nothing itself. `RulesDesk~carrier` is an object with the method
`carry(packet)`. The packet has method, url, headers, body, credential (a name), timeoutSeconds, maxBody,
`publicOnly` (after looking up the name, refuse a private address) and `followRedirects` (always false).
It answers a directory: status, headers, body; or failed (TIMEOUT, CONNECT, ...) and sent. The core has no such
door yet, so PASS answers 503 there. The other four work over HTTPS.

## Digests

SHA-256 is computed by OpenSSL through Foreign Runtime: inside Cornerman by the core, and in the tests and
`bin/rules.rex` by `RulesCrypto.cls`. Your own program outside Cornerman should also have
`::requires "RulesCrypto.cls"`. Without OpenSSL the program stops and says what is missing; there is no slow way round.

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

The plugin needs `oorexx_business_rules_v0.1-dev13` on Cornerman's REXX_PATH and a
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
on purpose: a judge that shares no code with the thing it judges. `sh tests/test_page.sh` drives the page in the real core and needs
Playwright for Python with Chrome or Chromium; without a browser it says that the page was not looked at, and passes. Results:
`MEASUREMENTS.md`. DMN models of the kit are not in the package.

## Speed

What was compiled once is kept (`RulesShelf.cls`), keyed by the SHA-256 of its whole content and never by a name, so a change is seen at
once and two customers never share a rule that differs. At most 48 of each kind and 4,000,000 characters. A release is checked against
its digest at each call. `tests/walk_same.rex` compares the answers with and without it.
