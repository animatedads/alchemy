# oorexx_slam_decision v0.25 — the SLAM decision engine

Architecture: Tom Dyer.
Code: Claude (Opus 5.5) to v0.12; Claude (Fable 5.2) v0.13 to v0.15; Claude (Opus 5.6) v0.16; v0.17 as its section says; Claude (Fable 5.2) v0.18; Claude (Opus 5.6) v0.19 to v0.25.
Tool question sets and answer keys: ChatGPT (tests/fixtures/tools, with its README).
Rewording test set (when run): ChatGPT, as an independent author.
CLadder: CausalNLP (MIT licence), rows built with the Decision Index kit.
CRUXEval: Meta (facebookresearch/cruxeval); ChessBench: Google DeepMind (searchless_chess); both via the Decision Index kit.
Rewordings and harder Home questions: ChatGPT, as an independent author (tests/fixtures/home, files ending _chatgpt.jsonl).
Engineering question sets E, M, P: ChatGPT (tests/fixtures/eng, odd ids only); 12 extra questions: Gemini (gemini_dev_*.jsonl); chain cases: Claude.
Units and Maths: the estate's oorexx_units v0.1-dev4 and oorexx_maths v0.21, used unchanged.
Shell question sets B, S, D, their key corrections and the fresh 200-row sets: ChatGPT (tests/fixtures/shell). Distribution comparison tables (systems, layouts, /etc, /var, logging, firewall, Python, GCC): Gemini, given by Tom.
Capability gate idea and the provider failure map: Gemini, given by Tom. Model facts in gate_manifest.src: NVIDIA's Nemotron 3.5 model cards on Hugging Face, pinned by hash; Anthropic, OpenAI, Google and xAI models from each provider's own model pages, each line with its URL and the date read. Routing requests and route sentences: NVIDIA's Nemotron 3.5 Decision routing cookbook (github.com/NVIDIA-NeMo/Nemotron, usage-cookbook/Nemotron-3.5-Decision/routing, commit 3342218a), used unchanged.
Cornerman provider router (tests/test_workspec.rex runs it unchanged): ChatGPT, packages/oorexx_cornerman_provider_gateway_v0.1-dev3.
XML parser and X12/EDIFACT envelope validators that judge the repairs, and the EDI fixtures reused: ChatGPT, structured_relation_plugin v0.9, used unchanged. Development oracles: Python's json, xml.etree, expat and ast; node with acorn.
Package catalogues: each distribution's own package index, and Homebrew's formula index, imported by bin/pkg_import.rex (separate data package oorexx_slam_pkgdb).
Checksums (sha256sum, md5sum, shasum, md5): oorexx_crypto v0.8.6 crypto.cls (architecture Tom Dyer, code ChatGPT), used unchanged.
Oracles for the Mac shells: zsh 5.9 (Ubuntu package) and GNU bash 3.2.57 built from GNU's signed tarball (signature good, Chet Ramey's key).
ooRexx/Python bridge used by bin/py_oracle.rex: Josep Maria Blasco (github.com/JosepMariaBlasco/oorexxpython, Apache 2.0).
Sphere: `slam-decision-index` (plan, board facts, results). Lane: `slam-decision-index`.

A typed decision engine in ooRexx. A state and typed questions go in; one
answer per question comes out, with a probability for every option, a
HANG_ON flag with its reason, and the evidence it rests on. It writes no text.

The engine reads the state once, into concepts, and answers every question
against that one reading. Option keys are opaque and never read: only the
option descriptions are, through concepts. A question it cannot read gets
an even spread and HANG_ON OUTSIDE. Nothing is executed: the engine never acts
on a home, it says how a request should be handled.

## v0.1: the Home skill

The first skill reads a smart-home request (devices, rooms, room nicknames,
groups, household policy, an English request) and answers the Decision
Index's Home appliance questions: how to handle the request, which devices
are in the justified target set, the immediate outcome, a state read and the
state after handling.

- `home_concepts.src`: the concept vocabulary. Each concept is defined
  from other concepts; English phrases are bound to concepts. A new wording
  is a new `word` line, not code. Device, room, nickname and group names come
  from each home's state.
- `HomeSkill.cls`: `HomeVocabulary`, `HomeReader` (request to plan), `HomeWorld`
  (household policy: ranges, away-mode security, unavailable devices, partial
  permission, ordered effects).
- `SlamDecision.cls`: `SlamDecider` (decide) and `HomeQuestions`.
- `SlamDecisionMcp.cls`: `SlamDecisionBroker`, the estate broker contract:
  `dispatch(operation, args, actorId)` answers a `WireUIResult`. One tool,
  `decision.decide` (`SLAMDECISION.DECIDE`).
- `SlamDecisionRun.cls`, `bin/run_rows.rex`: run and score rows (JSONL).
- `bin/reword_rows.rex`: same rows, request said by another author.
- `SlamDecisionLog.cls`: progress through the estate's oorexx_logging (v0.7).

HANG_ON codes: AMBIGUOUS (two devices fit), NO_REFERENT (no such device),
CONFLICT, OUTSIDE (no skill or question reading covers it), BELOW_THRESHOLD
(words left unread).

## v0.25: work facts, C#, and the same answer every time

Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. C# and Java checkers: Claude (Opus 5.6), the Java and C# chat. Expectations:
`tests/work_expected.txt`.

**Work facts.** Tom's rule of 23 December 2026: decisions use the customer's allowance and are billed in WLU. Every answer of the door now has
`work`, a flat object of counts and names. No WLU number, price or time is in it; a rate card in Cornerman's core turns facts into WLU.

| Operation | Facts in `work` |
|---|---|
| all | `operation`, `bytes` (the text that came in, names and values), `outcome` (`DONE`, or the `hang_on` code) |
| `decision.decide` | `model`, `sector` (which skill read the state; `none`), `questions`, `options`, `answered` |
| `repair.fix` | `format`, `edits`, and `checks` (how often a compiler was asked) where the checker counts it: C# today |
| `clarify`, `measure.clarify`, `date.clarify` | `asked` (questions put back), `settled` (responses received), `computed` (0 or 1) |

The same call gives the same facts, so a customer can check a bill. An answer that refuses is work and is counted; whether it is charged is Tom's
decision. A call that is not carried out (bad argument, unknown model, too large, no caller) has no `work`. `edits` of a refused repair are the ones
that were tried.

**Format `csharp`** (also `c#`, `cs`) asks Roslyn through `oorexx_slam_csharp` v0.1.1. That package must be built on the node (`build.sh`, a .NET 10
SDK) and its folders put on REXX_PATH and LD_LIBRARY_PATH, as its `run_tests.sh` does. Without it: layout only, `CSHARP_NOT_CHECKED`, `UNCHECKED`,
valid 0. Java needs `oorexx_slam_java` v0.1.2 in the same way.

**Python's `//` in Java and C#.** `return a // b` in a Java or C# class came back as `return a;`, with nothing said. When what follows `//` reads as an
operand, the text now comes back unchanged with AMBIGUOUS and a question. Both checkers handle the case only in a text that is Python as a whole.

**Chess counts positions, not time.** The search stopped after 0.6 seconds, so a busy machine could give another move. It now stops after 10,240
positions. 41 of 100 on the development positions, as before.

**Checked:** 8,576 calls over all fixture sets, twice: identical to the last character. Against v0.24 without `work`: the same, except in chess, where
the evidence of some positions differs and no move does. `devtools/door_dump.rex` makes such a comparison.

**Java installation hazard:** if BSF4ooRexx cannot find its jar (CLASSPATH), its native library ends the whole rexx process
("corrupted size vs. prev_size"). Run the Java checker's own tests on a node before the door uses it.

## v0.24: the virtual computer says what it does not model

Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. Asked for by Steel Cage (REQ-00016237). Expectations: `tests/honest_expected.txt`.

- **New commands:** `whoami` (root under `sudo`), `which` (as Debian, GNU, BSD and zsh each answer), `df` with `-h` and `-k`, and `sleep`, which
  does not wait. The disk of `df` is made up: 20 GiB, `/dev/sda1`, filled with what the virtual files hold.
- **Known, but not modelled:** `vi`, `ps`, `date`, `ping`, `ssh` and about 120 others answered "command not found". They now say
  `vi: not modelled here; nothing was done: vi x`, with status 126, and the script goes on. A tool of another distribution is still not found (127).
- **No package data:** `apt-get install nginx` answered with status 0 and a text as if something had happened, and so did the other package
  managers. They now say `no package data here`, with status 126.
- **Tools that were only noted:** `ufw`, `nft`, `snapper`, `dpkg -i` without data, `python3 x.py`, `gcc x.c`: "not modelled here", status 126.
- **The decision door** hangs on where its answer would rest on one of these. It compares what commands ask for as before
  (`world~stubsSucceed`). What was not modelled is in `world~notes`: Array of (kind, command line), kind command, tool or data.
- 2,112 shell questions, with and without package data: the same answers as v0.23, all right.

Not modelled and still silent: `apt-get upgrade`, `autoremove` and `clean` with package data; `pip install` in a virtual environment.
`curl` and `wget` print a marker, `#!REMOTE`, and no content.

## v0.23: published in the repository again

No change to any decision, only to the packaging. `integration.json` named `packages/oorexx_slam_decision_v0.3` as the place to publish in every
version from v0.4 to v0.22, so Autobuild ran the tests and then refused to publish. The place now follows the version, and
`tests/check_module_version.rex` fails when the two differ.

## v0.22: quantities in computing text

Architecture: Tom Dyer (target 5). Code, data and tests: Claude (Opus 5.6), 22 December 2026.

`ComputeReader.cls` with `compute_words.src`, inside the one tool `clarify`, kind
`compute`. Nothing is run and nothing is looked up. `quantities` in the answer says
what each one means, asked or not.

- Cron lines (5 fields, Quartz, Spring, AWS EventBridge, @daily). Asked: a day of the
  month and a day of the week together (`0 9 13 * 5` runs on either, and most people
  mean both); six fields with no scheduler named. CONFLICT: 31 February, hour 24.
  Caveats: `*/7` minutes is not every seven minutes; no time zone is given. The
  response `after` (YYYY-MM-DD HH:MM) gives the next run.
- Kubernetes and Docker. `memory: 512m` in Kubernetes is half a byte: asked. So are
  `cpu: 100M` and `cpu: 500`. `memory: 512M` is asked when neither is named, because
  they count differently. `-Xmx2g` counts in 1024s.
- MB: asked for 1000s or 1024s only when the text wants bytes. MiB never.
- Version ranges: `^`, `~`, `~>`, `~=`, `1.2.x`, and whether each version in the text is
  inside. `~1.2` is asked when no tool is named: npm and Composer differ. 1.10 is
  newer than 1.9.
- Subnets: range, addresses, usable (5 kept by AWS and Azure, 4 by Google), and
  whether an address is inside or two subnets overlap.
- `timeout: 30` with no unit and no known tool; `VARCHAR2(255)`, bytes or characters.

Checked: `tests/test_compute.rex`, 2,460 answers made by other programs (croniter
8.0.1, Python ipaddress and packaging, npm semver 7.8.5, Kubernetes' own Go library)
and 66 sentences. Over-asking: none on the 3,711 word problems; 6 questions on
39,671 lines of the estate's own documents, all about a `timeout` or `interval` with
no unit. That second run found a crash and five wrong questions that the written
examples had not.

Known faults: L, W and # in cron are shown, not worked out; versions with -rc or
-beta are not read; IPv6 is not read; daylight saving is not considered; `~3.33` in a
text that speaks of versions is taken for a range even where it means "about".

## v0.21: numbers, names, and a wrong `computed` corrected

Architecture: Tom Dyer. Code, data and tests: Claude (Opus 5.6), 22 December 2026.

### Correction: do not use `computed` from v0.18 to v0.20

`computed` was documented as exact. It was not. Scored against the answers
themselves on the 3,711 development problems, v0.20 returned a value for 181 and
66 were wrong:

- 57 from "the units allow one value only". A single value that fits the units
  shows nothing about whether the sentence was read. It no longer fills
  `computed`; it is still used to choose among options.
- 5 from relations and 4 from the running balance, which had passed over words
  they did not know ("in two years", "one-fourth", "gave him").

The v0.18 claim of 81 right out of 81 for the relations reader on these rows is
withdrawn with it: it counted options picked, which hides a wrong value that no
option matches.

Both readers now refuse those forms, and others found on held-out rows. Each row
below was read by the named code once, before its errors were looked at:

| Rows | Code | Given a value | Match the published answer |
|---|---|---|---|
| 3,711 development (tuned on these) | shipped | 89 | 88 |
| held-out 1,001 to 2,000 | first fixes | 21 | 19 |
| held-out 2,001 to 3,000 | second fixes, one test failing | 15 | 13 |
| held-out 3,001 to 3,762 | shipped, frozen | 15 | 14 |

Both misses of the shipped code are faults in the published answers: train:6768 (half of
26 is 13; the key says 7) and train:7457 (the text says Mark deposited $88; the
key gives Bryan's amount). They are counted as misses all the same. No training
rows are left unread. `devtools/gsm_strict.rex` does this scoring.

### Numbers (`NumberReader.cls`, `number_words.src`), kind `number`

- 1.234 or 1,234 is asked only where a comma may be the decimal sign: a place
  named, or a euro sign, and nothing in the text that shows which. One answer
  settles the whole text. A money amount has two decimals, so EUR 1.234 is 1234;
  a price per litre may have three. 1.234 people is 1234.
- Grouping of 12,50,000, lakh, crore, k, bn, MM, and M beside MM are read; `numbers`
  gives the plain values, and the measures reader is handed the plain text.
- A billion is asked only with a continental place, or a British text of before 1974.
- A rate up "by 2%" is asked: points, or in proportion. "From 5% to 7%, up 2%"
  settles itself; "from 5% to 7%, up 3%" is a CONFLICT.
- "Three times more than" is asked. Of 59 development problems that say it, most
  mean three times and three mean four (282, 5285, 7072).
- "Pick a number between 1 and 10" (are the ends in?), mb, gb and MBtu.

### Names (`NameReader.cls`, `name_words.src`), kind `name`

Tom Dyer: "black Jackson and white Jackson ... are different Jacksons. A
reference to Jackson when you have more than one Jackson is ambiguous." Two people
are told apart by contrary states (old, young), forenames, surnames after one
forename, or Mr and Mrs. A bare name used when only one of them had been
mentioned is not asked.

Checked: `tests/test_numbers.rex` (2,099 values worked out by Python, 72
sentences), `tests/test_clarify_all.rex` (40). Over-asking on the 3,711 problems:
41 questions, all "times more"; six wrong questions were found this way and fixed.

Known faults: only names in `name_words.src` count as forenames; "1 234 567" with
spaces is not read; percent is asked for a rate only, not for "up 200%"; a value
asked for in a unit the text does not use is refused, not converted.

## v0.20: one tool, `clarify`

Architecture: Tom Dyer. Code, data and tests: Claude (Opus 5.6), 22 December 2026.

`clarify` (operation SLAMCLARIFY.ALL; `Clarifier.cls`) runs the measures, dates
and word readers and returns every open question together, each marked with its
kind. "Table the 6/7/2026 proposal for two pints" comes back with three.
`measure.clarify` and `date.clarify` still work, one kind each. `hang_on` empty
means nothing SLAM knows of is open, not that the text is clear in every way.

New readings, with Tom Dyer's words (22 December 2026):

- Words that give two readers different orders (`SenseReader.cls`,
  `word_senses.src`): "that's the same problem as tabling the proposal at the
  meeting." Table, sanction, moot, oversight, moved forward, first and second
  floor, momentarily, public school. Each has a guard, so "a table by the door"
  raises nothing, and wording or a named place can settle it.
- "bi monthly is another good one": bi- words joined, hyphened or spaced.
- "assume 2026": a two-digit year is 20xx, said in `caveats`.
- "it's only needs clarification with dates such as problem with 28/12/27 where
  you could have japanese yy/mm/dd": year first is a third reading.
- "there is another good one": military date-time groups, read exactly.
- Era years, "when the text mentions japan": 08/12/27 may be Reiwa 8. R8.12.27,
  H28/12/27, S64.1.7 and the kanji forms are read as written; a date outside its
  era is a CONFLICT.

Checked: `tests/test_dates.rex` (1,809 of its cases answered by Python),
`tests/test_senses.rex`, `tests/test_clarify_all.rex` (through dispatch, with
ordinary sentences that must raise nothing). Over-asking, on 3,711 GSM8K
problems, date and word readers only: 30 questions, two of them fractions taken
for dates ("increases that by 1/3"); 53 before that was corrected.

Known faults: the list of words is short and chosen by hand; a cue in another
sentence is used for a named place but not for a person ("Mum is Australian");
seasons ask their hemisphere even where nothing depends on it.

## v0.19: dates and times

Architecture: Tom Dyer (Question, Clarify, Response, Answer; units and terms
stated with the first call are not asked again). Code, data and tests: Claude
(Opus 5.6), 22 December 2026.

`DateReader.cls` with its terms in `when_concepts.src`. Two doors:
`decision.decide` with model `slam-decision-dates`, and the tool
`date.clarify` (operation SLAMDATE.CLARIFY; `text` and `responses` in).

| Term in `clarify` | Asked when |
|---|---|
| date order | 6/7/2026, and 28/12/27 (28 December 2027, or year first: 27 December 2028), unless MM/DD or DD/MM is written or another date in the text can be read one way only (25/7/2026) |
| next, this or last and a weekday | two dates fit; both are shown. Not asked when they are the same day |
| today | something depends on it and the text does not state it. SLAM never supplies it |
| month end | the month reached has no such day (31 January plus a month) |
| day count | days between two dates, unless "inclusive" or nights |
| days off | business days: which weekdays are not worked |
| midnight | on a named day: its start or its end |
| 12 am, 12 pm; half seven | always, as a clock time |
| biweekly, bimonthly, biannual, end of day, end of the week, Q1 to Q4 | always |
| CST, CDT, IST, BST, PST, EST, AST, SST, GST | in capitals, in a text with a clock time |
| summer, winter, spring, autumn, fall | as a season, unless a place in the file is named |

Year first is offered only for a two-digit year, and only when the two years it
could be are at most 10 apart: 28/12/27 asks, 7/7/26 does not (Tom Dyer, 22
December 2026: "it's only needs clarification with dates such as problem with
28/12/27 where you could have japanese yy/mm/dd"). The separator settles
nothing: both / and - are used for it.

The century is not asked about (Tom Dyer, 22 December 2026: "assume
2026"): 26 is 2026, and `caveats` says so. The response `century` = 19 changes
it. (v0.19 asked.)

A military date-time group (221610ZDEC26, 22 1610Z DEC 26, 22161745ZDEC26 with
seconds, 11 FEB 14) is read,
not asked about, and `dates` gives it in UTC as well: the zone letters are Z for
UTC, A to M (no J) for one to twelve hours east, N to Y for west (Tom Dyer, 22
December 2026: "there is another good one"). Two things are asked: J, which
means local time, and the month when the group leaves it out (221610Z).

`hang_on` CONFLICT: the text is wrong (30 February; "Friday 23 December 2026",
a Wednesday), or the computed answer is not among the options.

Computed, and only when the whole question was read: a date so many days,
weeks, months, years or business days away; a weekday; days or nights between
dates; a clock time in another zone. Business days carry a caveat about public
holidays, which the caller may send as `holidays`.

### Checked and measured

- `tests/test_dates.rex`: 1,509 cases answered by Python's calendar and the IANA
  zone data (`tests/fixtures/dates/calendar_keys.jsonl`), all agree; 630 of them
  must first be held for one named term. Another 49 checks are wording pairs,
  dates that do not exist and stories in doubt. With the next-Friday question
  removed the test fails, as it should.
- BIG-Bench Hard date_understanding, split by story. Development half (154
  questions): 69 computed, 69 right, the rest declined. Held-out half (96
  questions), code frozen, run once: **0 computed**, 6 held for today's date, 90
  declined, none wrong. The held-out stories were phrased in ways the reader had
  not met. As a solver of date stories it does not generalise; its use is asking,
  and exact arithmetic once the question is plain. Both halves have now been read.
  Frozen file: DateReader.cls SHA-256 4b3a83d5... The shipped file differs from
  it in one step (open questions are asked together, not in rounds) and the
  version line; the held-out half was not run again.

### Known faults

- Stories told indirectly (anniversaries, "delayed by one day to today") are
  declined.
- A date with a clock time and a zone together is not converted, and summer time
  is not checked: "9am EST in July" is taken as written.
- A bare "Friday", "until Friday" and "within 30 days" raise no question.
- Financial quarters are asked about but not turned into dates.

## v0.18: the measures sector. Question, Clarify, Response, Answer

Architecture: Tom Dyer. Code and tests: Claude (Fable 5.2), 22 December 2026.
Design proposals passed on by Tom Dyer: ChatGPT (read relations before
calculating; an expression graph with explicit references; minimal sentence
pairs; record the first statement not read) and Gemini (a comparison is a line
between two things, never a holding; a rate the problem states shadows the
table; ask "how much of what?" before any rate). The US customary and imperial
table, the firearms grain note and every ruling below: Tom Dyer.

### Tom Dyer's standing rules, in his words (22 December 2026)

1. "We are NOT supporting questions which don't use proper reasonable SI values."
2. "Which mile, which cup, which pint? How large is an ounce."
3. "We are only serving this class of questions if we deal with it with
   Question, Clarify, Response, Answer."
4. "For foot, inch, yard we can treat as defined and avoid clarification, unless
   we are clarifying it is (unit of measurement)." "For cup we have a whole lot
   of options. Same as pint in fact. Oz and fl Oz are equally obscure. Chain is
   defined."
5. "A quarter needs clarification to 1/4 or 25c or a quarter-hundred-weight us/UK."
6. "Pound needs clarification as currency." "Ounce needs clarification for metal."
7. "Ounces need to clarify if FL Oz and which one."
8. "Mile needs clarification if it involves flight or sea. Nm does not need
   clarification."
9. On exchange rates: "We will have a fx endpoint I suspect." "That part of the
   request will have to have a caveat as to be official rate from X on Y."
10. "Also permit answering if the question were submitted with the units type
    clarified on first submission, only prompting for unclarified items."
11. "An Adelaide pint is a short pint, whereas in the rest of the country it is
    570ml." "The pint was metricised."

### What a caller sees

Two doors, both on the broker (`SlamDecisionMcp.cls`):

- `decision.decide` with model `slam-decision-measures`. state: `question`
  (text) and, on a later call, `responses` (term to choice key). While a term
  is open the result has `hang_on` CLARIFY and `clarify`: for each term its
  question and its choices (key and text). Nothing is calculated until they are
  answered. A response that is not one of the choices is asked again.
- `measure.clarify`, for a caller with no options to offer: `text` and
  `responses` in; `hang_on`, `clarify`, `clarified`, `caveats`, `computed` and
  `computed_by` out. An LLM calls this before it answers a question that holds
  a quantity.

hang_on codes of this sector: CLARIFY (answer the questions first), CONFLICT
(SLAM computed a value and it is not among the options), BELOW_THRESHOLD (the
pick was found by search, not computed: a guess, and marked as one), OUTSIDE.

What is asked, and when (all of it is data, in `gsm_concepts.src`):

| Term | Asked |
|---|---|
| cup, pint, quart, gallon, ton, tablespoon, teaspoon, gill, peck, bushel, barrel, hundredweight, dram, grain, carat | always |
| ounce, oz | always: weight, US fluid, imperial fluid; troy too when a metal is named |
| pound | always: weight or money; troy too when a metal is named. lb is a weight |
| quarter | always: a fourth, a coin, a quarter-hundredweight or quarter-ton (US or imperial), a quarter of a tonne or of a stone, a coin as an object |
| mile | only when flight or sea is named; otherwise the statute mile |
| m | only beside miles or mph: metres, miles or minutes; otherwise the metre |
| foot, yard, chain, stone | only "is it a unit?" when the word stands before another noun ("3 yard sales") |
| inch, acre, nautical mile, nm, and every SI unit | never |
| a concept not in the file ("a devil's dozen") | "How many is it?" |
| an exchange rate | only when the reading chosen combines two currencies; SLAM never supplies one |
| "how much" with weight and money both present | "How much of what?", before any rate |

Not asked when the wording settles it: "imperial pints", "troy ounces", "weighs
3 pounds", "a pint in London" (places are in the file; each place the word
stands is read by itself, so London, Adelaide and New York give three pints).
A rate the problem states ("Each gallon has 10 cups") is believed over the
table.

### How a value is computed

Three strict readers answer only when every number, and every word that calls
for arithmetic, was used by a statement they understood:

- `GsmRelate.cls`: lines between things, left = k x right + c, solved either
  way, with a total for the group where one is stated.
- `GsmLedger.cls`: one running balance; "of the remaining" is of the balance
  as it then stands.
- the units alone, when they allow exactly one value (`GsmTyped.cls`, tier A).
  From v0.21 this chooses among options only and never fills `computed`.

After them a search over combinations with sound units picks the value that is
among the options (tier B). It is a guess and is returned with BELOW_THRESHOLD.

### Measured (GSM8K training problems; the test file is sealed and unread)

Scored against the answer itself. An earlier figure of mine scored against
option lists, which hide most wrong values; it is withdrawn.

| What | Rows | Answered | Right |
|---|---|---|---|
| Relations reader, development rows: 81 of 81 withdrawn in v0.21, see above | 3,711 | | |
| Relations reader, held-out rows, code frozen (SHA-256 7a050514...), run once | 1,000 | 21 | 19 |
| Whole reader on four options, units stated by the caller, rows worked on | 600 | 168 | 146 |
| Whole reader on four options, units stated, rows not looked at | 600 | 169 | 129 |

So: the strict relations reader is right nine times in ten on about 2% of
problems; the search answers about a quarter of problems at about 75%. The
shipped GsmRelate.cls is the frozen file (corrected in v0.19: v0.18 said it had
changed after the run; the hashes match, apart from the version line in v0.19).
The errors of those 1,000 rows have been read, so they are development data now;
2,762 held-out rows remain sealed.

### Known faults

- The search (tier B) is fitted to the rows it was built on: 87% there, 76% on
  fresh rows.
- Held-out errors not yet fixed: two names that share a word ("Lake Crystal",
  "Lassie Lake") are confused; "how much do Rick and Sean have?" is read as one
  of them.
- An answer in two currencies kept apart ("90 pounds and 12.70 euros") cannot be
  returned: one value only.
- A cue in another sentence ("Mum is Australian") does not settle a unit; only a
  word beside the unit does.
- A figure on a sign (a bridge's 8'-0") is converted as a measurement. Signs
  round by their own rule and need their own question.
- Shot sizes (#6: US or UK series), payload against single pellet, and the
  density needed to go from cups to grams are not asked about yet.
- "nm" is read as the nautical mile, as ruled; a nanometre would be misread.
- Boston Crab reads none of the comparison sentences yet; requests are with
  its lane (REQ-00013853). Until then these readers work on tokens.

### Files

`GsmTyped.cls`, `GsmRelate.cls`, `GsmLedger.cls`, `gsm_concepts.src`,
`GsmSkill.cls` (the tokeniser; "one hundred forty-four" fixed),
`tests/test_gsm_units.rex` (28 relations: the table checked against the units'
own definitions), `tests/test_gsm_clarify.rex`, `tests/test_gsm_relate.rex`
(minimal pairs), `tests/test_door_measures.rex` (both doors, through dispatch),
`devtools/gsm_run.rex`, `devtools/gsm_blockers.rex` (the first statement each
strict reader could not read).

## v0.17: bash fixes, format java at the repair door, two new refusals

Architecture: Tom Dyer. Who wrote what:
- Bash fixes (Shell*.cls, tests/test_shell_options.rex): Claude (Opus 5.6), the
  Java chat. The faults were found with Gemini's ten questions, given by Tom.
- Format java at the door (RepairSectors.cls): Claude (Opus 5.6), the Java chat.
- PsLint.cls: Claude (Opus 5.6), this chat. The fault is in a line Tom wrote
  as a test; the Java chat suggested the warning.
- The merge, the silent-context rule, UNCHECKED without a JDK,
  tests/test_door_java.rex and this section: Claude (Fable 5.2).

**Bash.** v0.15 and v0.16 gave confident wrong answers here; all are fixed:
`wc -m` counted bytes in a UTF-8 locale; symbolic links were not followed and
`test -L` was always false; `set -e`, `-u`, `-f` and `-o pipefail` were
accepted and ignored (they are carried out now, and every other `set` option
is refused); `exit` was "command not found"; `${PIPESTATUS[n]}` was empty; the
parts of a pipeline did not run as subshells; `x=$(false)` lost its status.
69 scripts agree with GNU bash 5.2.21 (devtools/bash_battery.rex). This chat
ran them again on its own machine: 69 agree. It is the same bash version, so
that repeats the Java chat's check and does not widen it. The earlier oracle
cases still agree (68 with bash 5.2, 55 with zsh 5.9 and bash 3.2.57).

**A new refusal: CONTEXT_SILENT.** When a script names a path the context
says nothing about, SLAM used to take the path to exist. It still tries that,
then tries the script again with the path absent. If the two answers differ,
the context does not settle the question and SLAM hangs on, naming the path.
No answer in the packaged question sets changes.

**Format java.** `repair.fix` and the repair sector take format `java`. The
checker is the separate package oorexx_slam_java (v0.1, Claude, Opus 5.6): it
asks the JDK's own compiler through BSF4ooRexx (Rony G. Flatscher's bridge)
and never runs the code. The door loads it when first asked.
- With the package, a JDK and BSF4ooRexx on the node: the compiler judges.
  Its own tests pass on this chat's machine too (82 checks and 11 run-time
  checks, OpenJDK 21, BSF4ooRexx 850).
- Without them: layout repair only, the warning JAVA_NOT_CHECKED, and (new in
  the merge) hang_on UNCHECKED and valid 0, so that "not compiled" is never
  read as "right".
- A new hang_on value, UNCHECKED: what is left depends on names the compiler
  check cannot see (a library, another file, the code around a fragment).

**PowerShell: `>` where a comparison was meant.** `Where-Object { $_.Length >
5 }` is legal: `>` writes a file named 5 and the filter passes nothing. PsLint
reads the script without running it and warns when a `>` or `>>` stands in a
Where-Object block or in an if, while or for condition, unless it writes to
$null or to a plain file name. The decision's evidence carries the warning,
also when the script itself is refused. Get-Date is still not modelled.

Tests: 26 in the integration list (new: shell-options, door-java). Negative
check: with the silent-context rule taken out, door-java fails.

## v0.16: the JCL checker judged by a real JES2

Architecture: Tom Dyer. Code of this version and this section: Claude (Opus
5.6). RepairJcl.cls: Claude (Fable 5.2), corrected by Claude (Opus 5.6).

IBM's MVS runs under the Hercules emulator. bin/jcl_oracle.rex sends JCL to its
JES2 and reads the printed listing. Two releases were used: the MVS 3.7
starter system (JES2 4.0) and MVS 3.8j (JES2 4.1), built from
github.com/MVS-sysgen/sysgen, commit 229f63d, steps 1 to 4, with Hercules
SDL 4.9.1 (github.com/SDL-Hercules-390/hyperion, commit e4b3c8b).

- **How a deck is judged** (JesOracle.cls): two steps that name a program
  that does not exist go in front of its first step. MVS converts and
  interprets the whole job, the first step abends (S806) and all the others
  are flushed: nothing of the deck runs. ACCEPT means that abend was seen,
  REJECT a JCL error, NO_JOB that JES2 saw no JOB card. MISREAD means JES2
  accepted the job and visibly read a card as something else.
- **Unseen score.** bin/jcl_fuzz.rex makes one random edit in a right deck.
  The checker was frozen by hash, JES2 of MVS 3.8j gave the answers, and each
  set was scored once.

  | set | decks | agree | bad decks caught | good decks refused |
  |---|---|---|---|---|
  | random 1 (seed 20261221) | 400 | 371 (92.8%) | 212 of 239 | 2 of 161 |
  | random 2 (seed 8191), after the fixes from set 1 | 500 | 491 (98.2%) | 280 of 288 | 1 of 212 |

  Both sets start from the same four right decks (93 cards), so set 2 shows
  that faults of this kind are now caught, not that all JCL is.
- **Repairs:** 414 texts SLAM repaired were accepted by JES2. It refused 3:
  two carry something MVS 3.8j does not have, and one has a second fault.
- **What JES2 taught:** a PARM with any special character needs apostrophes; a
  comment that reaches column 72 makes JES2 expect a continuation; a symbol
  that a procedure names and never uses is an error, as are step names an
  in-stream procedure does not have, two DDNAMEs for one DD, a wrong place in
  VOL or UNIT, an unmatched closing parenthesis; SPACE=(ABSTR,...) is legal; a
  DD with no operands, DISP= and SYSOUT= are accepted (now warnings).
- **Cards JES2 accepts and misreads**, with no message: a blank or indented
  card becomes in-stream data (//SYSIN DD * GENERATED STATEMENT); a
  continuation past column 16 becomes a comment; the text after a stray blank
  is dropped. SLAM reports all of them as errors.
- **Permanent test:** tests/test_jes_keys.rex holds 1,550 JES2 verdicts and
  needs no emulator. 1,489 agree. The other 61 each carry their reason.
- **Known misses:** substitution results (a data set name that goes wrong only
  after &SYMBOL is filled in), the values inside AMP=, a special character in
  a UNIT or SYSOUT name, an apostrophe in the middle of an unquoted value, a
  comma missing between PROC defaults.
- **To run the oracle:** devtools/jes_oracle has the start script and the
  emulator's configuration. The MVS disks are not in this package.

Limits. MVS 3.8j is a system of the early 1980s. It has no IF, SET, INCLUDE, JCLLIB, PATH, SMS
classes or OUTPUT, so those rules still rest on IBM's z/OS MVS JCL Reference
alone, and no z/OS has judged anything here. JES2 4.1 stops itself now and
then under this load ($HASP095, code $Q02); the oracle starts it again and
judges the lost decks again.

Also in this version: Tom ran a pip command that a report had given him, and
his openSUSE Tumbleweed refused it (externally managed Python). The virtual
Tumbleweed gives the same refusal, and "zypper in python3-clang" as the way
that works. Both are now cases in tests/test_distros.rex.

## v0.15: a JCL checker and fixer (repair format jcl)

Architecture: Tom Dyer (a mainframe validator and fixer: JCL is what no LLM
has written right first time). Code: Claude (Fable 5.2). README section
written by Claude (Fable 5.2).

`repair.fix` with format `jcl`, and the decision sector slam-decision-repair,
now take z/OS job control. RepairJcl.cls reads the text as card images, the
way JES does, lists every fault, and fixes those that have one right fix.

- **Card rules:** `//` in columns 1-2, the name from column 3, operands to
  column 71, a continuation after a comma with the next card's text in
  columns 4-16, sequence numbers in 73-80. Fixed: indentation, tabs, blank
  cards, lower case outside apostrophes, typographic and double quotes,
  `/* C comments */`, text past column 71 (the statement is laid out again
  in the writer's own columns), a continuation past column 16, without `//`
  or starting in column 3, a missing or a trailing comma, a blank inside the
  operands (`DISP=(NEW, CATLG)`: JES reads the rest as a comment).
- **Statements:** JOB, EXEC, DD, PROC/PEND, IF/THEN/ELSE/ENDIF, SET, INCLUDE,
  JCLLIB, OUTPUT; JES2 `/*` statements. Fixed: `//IF`, `//ENDIF`, `//PEND`
  with the operation in the name field; IF without THEN; `==`, `!=`, `&&`
  in an IF; a missing ENDIF (INCOMPLETE).
- **Values:** names (1-8 characters), data set names (qualifiers, 44
  characters, members, generations), DISP, SPACE, DCB, RECFM, LRECL,
  BLKSIZE, SYSOUT, VOL, COND, TIME, REGION, MSGLEVEL, PATH and its options,
  operands that cannot stand together, backward references (`*.STEP.DD`)
  and COND/IF step names that no earlier statement has. Fixed: known slips
  (`DATASET=`, `DISPOSITION=`, `PROGRAM=`, `VOLSER=`, `CATALOG`, `TRACKS`,
  `RELEASE`, `COND=(4,<)`), `DISP=OLD,KEEP` and `SPACE=(CYL,5,1)` without
  their parentheses, `PARM=A,B`, an unquoted PATH, `&HLQ.DATA` where the
  period is used up and the name breaks.
- **Not changed, ever:** in-stream data (DD * and DD DATA, with DLM).
- **hang_on:** AMBIGUOUS when a fix chose a reading (an invalid name made
  valid, `VOL=X` read as a serial, a lower-case PARM put in apostrophes
  with its case kept). REFUSED when a fault has no one right fix (a
  9-character name, an unknown keyword, a step that does not exist): the
  text comes back unchanged, every fault is listed as NO_FIX, and `partial`
  holds the text with the fixes SLAM could make.
- **warnings:** what JES accepts and will probably fail or mislead at run
  time: a block size that is not a multiple of the record length (S013), a
  new data set with no SPACE, a DD name twice in a step, a symbol no
  statement sets, `&HLQ.DATA` with one period.

Checks (tests/test_repair_jcl.rex, 502 cases, in the integration list):

- 6 right decks (143 cards, with procedures, IF, in-stream data with DLM,
  paths, tape, sequence numbers, JES2 statements) come back unchanged.
- 25 cases of LLM-style faults, with the expected text where one is given;
  each repair passes the check and a second repair changes nothing.
- 466 machine-made faults: every right deck is broken in one place by each
  of 14 kinds of fault, and the repair must give back the same statements
  and the same in-stream data. 466 of 466.
- Negative checks: with the column-16 rule broken 21 cases fail; with
  upper-casing made to reach into apostrophes 2 fail.

Since v0.16 a real JES2 has checked this: see the section above.

## v0.14: a virtual Windows PC with PowerShell (slam-decision-powershell)

Architecture: Tom Dyer (a virtual Windows machine, C:\ paths and all, to
validate the PowerShell that LLMs get wrong). Code: Claude (Fable 5.2).
README section written by Claude (Fable 5.2).

- **PsShell.cls: WinPC**, the machine. A file system under C:\ that ignores
  case and keeps it, the usual folders (C:\Users\user, C:\Windows, Program
  Files), environment (USERPROFILE, TEMP, COMPUTERNAME), services and
  processes. Built from a context's sentences ("Current directory C:\work.
  C:\work\notes.txt contains a, b, each on its own line. The service Spooler
  is running."). Nothing real is touched.
- **PsParse.cls and PsShell.cls: PowerShell** in ooRexx. Expression and
  command modes; variables and scopes; strings with $var and $( ); arrays,
  ranges, hashtables, [ordered]; the comparison operators with their
  case-insensitive and array-filtering behaviour, -like, -match (with
  $Matches[0]), -replace, -split, -join, -contains, -in, -f; arithmetic with
  PowerShell's left-operand conversion and round-half-even casts; if,
  foreach, for, while, functions with param(), return, break, continue,
  exit, throw; member access and the common string methods; [math],
  [string], [int], [System.IO.Path] statics; && and ||. Cmdlets:
  Write-Output/Host/Error, ForEach-Object, Where-Object (both syntaxes),
  Select-Object, Sort-Object, Measure-Object, Get-Unique, Get/Set/Add-Content,
  Out-File and > >>, Get-ChildItem, Get-Item, Test-Path, New-Item, mkdir,
  Remove/Copy/Move/Rename-Item, Get/Set-Location, Join-Path, Split-Path,
  Get/Start/Stop/Restart-Service, Get/Stop-Process, Out-Null, with the
  Windows aliases (ls, cat, dir, rm, cp, mv, select, sort, %, ? ...).
  Parameters bind by name, unique prefix or position; an unknown parameter
  is the error PowerShell gives.
- **Errors as PowerShell has them:** a failing statement ends, the script
  goes on ($? false); a non-terminating cmdlet error honours -ErrorAction;
  throw ends the script; a parse error runs nothing. Exit status as
  `pwsh -Command` gives it (checked on six cases against the real one).
- **Two dialects.** ps7 (PowerShell 7) and ps51 (Windows PowerShell 5.1,
  the one Windows ships; a context that says "Windows PowerShell" or
  "PowerShell 5"). In 5.1: && and || are parse errors; Out-File and > write
  UTF-16 (a 2-character line is 10 bytes, not 4); "a,b;c".Split(",;")
  splits on each character (3 parts, not 1); '{0:N0}' -f 2.5 is 3, not 2;
  sc is Set-Content.
- **bash in PowerShell fails as it should:** grep, touch, export and
  `rm -rf` give "The term ... is not recognized" or a parameter error.
- **Refused, not guessed** ("not modelled", SLAM hangs on): the default
  table display of objects (a bare Get-ChildItem), dates, native programs
  (ipconfig, findstr ...), try/catch, switch, classes, here-strings,
  regular expressions with groups in the replacement, lookaround, lazy or ?
  quantifiers, hashtable key order, non-terminating divisions (1/3), and a
  decimal tie that binary floating point decides ([math]::Round(2.345, 2)).
- **Regular expressions** use ooRexx's own RegularExpression class, as Tom
  pointed out it has one. Its dialect differs (a dot is literal, ? is "any
  character"), so PsRegex rewrites the pattern and handles ^ and $ itself.
- **PsSkill.cls and ps_intents.src: decisions.** A request that is
  PowerShell is run, and the option stating its output (or exit status, or
  an error, or nothing) is taken. An English request with command options
  is answered by construction: SLAM builds its own command from 28 intents,
  runs it and each option on two machines, and takes the option that did
  the same. A Windows context sent to a Linux sector is outside it.

Checks:

- **bin/ps_oracle.rex against real PowerShell 7.4.6** (Microsoft's release
  tarball, SHA-256 checked against the release's own hashes.sha256):
  tests/fixtures/ps_semantics.jsonl, 54 scripts, all agree. The first run
  agreed on 37 of 45; the differences were five Linux-only effects in my
  cases, .NET's round-half-even in format strings, the empty pipeline's
  null ("AutomationNull": @() of it is empty), and ooRexx's regex dialect.
- tests/test_powershell.rex (40 cases, in the integration list): Windows
  facts the Linux oracle cannot check, the 5.1 dialect, six scripts that
  must be refused, 13 questions through the decision door, and a
  PowerShell question refused by the bash sector.
- Negative check: -eq made case-sensitive fails 4 oracle cases.

**An incident, and the fix.** The oracle's first run did not create its
scratch directory, so real PowerShell ran 45 scripts in the package
directory. Three stray files were created (o.txt, out.txt, sub\c.txt);
nothing was removed or changed (compared file by file with v0.13). The
oracle now creates the directory, starts PowerShell inside it, and every
script begins by exiting unless its location is the scratch directory.

Limits to state plainly: the oracle is PowerShell 7 on Linux, so Windows
path display, case-insensitive lookup, CRLF file sizes and all of 5.1 rest
on Microsoft's documentation, not on a Windows run. The 13 questions are
Claude's own; an independent held-out PowerShell set is asked of ChatGPT.

## v0.13: arrays and substrings in the virtual shells

Architecture: Tom Dyer. Code: Claude (Fable 5.2) for v0.13; Claude (Opus 5.5)
for v0.1 to v0.12. README section written by Claude (Fable 5.2).

v0.12 listed arrays as missing from every virtual shell. A script that used
one failed to parse, so SLAM hung on. v0.13 models them, each dialect as the
real shell behaves:

- **bash 5:** `a=(x y z)`, `a+=(w)`, `a[i]=v`, `a[i]+=v`, `${a[i]}` with
  arithmetic subscripts, `${a[-1]}`, `${a[@]}` and `${a[*]}` quoted and
  unquoted, `${#a[@]}`, `${#a[i]}`, `${!a[@]}`, slices `${a[@]:1:2}`,
  sparse arrays (`a[5]=k`, `unset a[1]` keep the other indices), `$a` as
  element 0, `declare -a`, `mapfile -t` / `readarray -t`, `shopt -s|-u
  nullglob`. Also new: `x+=text`, `${x:offset:length}` (negative offset and
  length).
- **bash 3.2 (the Mac's /bin/bash):** the same arrays; no mapfile or
  readarray (command not found, 127); `declare -A` is "invalid option",
  status 2.
- **zsh:** arrays count from 1; `$a` is every element, each one word, empty
  ones dropped; `$a[2]` needs no braces; `${#a}` is the count; `${a[0]}` is
  empty and `a[0]=q` ends the line ("assignment to invalid subscript
  range"); `${a[-1]}` is the last.
- **Refused, not guessed:** associative arrays, `declare` with other
  attributes, `local`, `eval`, `trap`, `source`, `let` and other builtins
  the virtual shell has no model of now raise "not modelled" (SLAM hangs
  on). Before, an unknown builtin answered "command not found", status 127,
  where the real shell would have acted: a wrong answer waiting to happen.
  Negative subscripts in bash 3.2 and `${!a[@]}` in zsh are refused too.

Checks:

- bin/bash_oracle.rex: shell_semantics.jsonl 68 cases agree with real bash
  5.2 (19 new); shell_dialects.jsonl 55 cases agree with real zsh 5.9 and
  real bash 3.2.57 (32 new). They agreed on the first run.
- **An oracle fault found and fixed:** bash_oracle.rex wrote the real
  script's variables and directory from the world the virtual run had
  already changed, so a variable the command itself set was pre-set for the
  real shell. No earlier case depended on it (all 72 still agree), but
  arrays exposed it. The real run now starts from a fresh world.
- tests/test_arrays.rex (20 cases, in the integration list): the real
  shells' recorded answers, checked with no real shell present, and three
  commands that must be refused.

Speed: the 1 MiB probe file added in v0.12 is now one shared string, hashed
once. Set B: 13.5 ms a row (v0.12 16.2 on the same machine state; 9.6
without the big file: the rest is commands reading it).

## v0.12: a shell reader that reads, and a virtual Mac

Architecture: Tom Dyer (general rules, not a catalogue grown to fit; a
virtual Mac: BSD underneath, zsh, sh not bash). Code: Claude (Opus 5.5).
README written by Claude (Opus 5.5).

### The shell reader

ChatGPT's fresh sets showed v0.10 had fitted the old sets' wording (23 to 26
of 200 right, the rest hang-on). v0.12 replaces wording-matching with rules:

- **Opening phrases** ("For this shell session,", "On the Leap machine,")
  are stripped by grammar: a prepositional phrase of at most seven words,
  with no path or shell character, ended by a comma.
- **Routing by shape**, not by the question's text: "What status does C
  return?", "What does W expand to?", "Where does stderr go in C?", "What
  reaches wc in C?", "What does 2>>err do?"; and for a command line, options
  that are all exit statuses or all printed text say which is asked. The
  question's wording is only a fallback.
- **Claims are checked by running**: "Append stderr to err", "Send stdout to
  current stderr", "Read stdin from input", "Both streams are discarded"
  are tested against what a command that writes to both streams did.
- **The world is built by rules**: "Current directory X" makes X; a path
  that "contains a, b, c, each on its own line" holds those lines; a
  lower-case name that "contains" or "is" a value is a variable; "Two NOUNs
  exist: A and B" are candidates. What a request reads exists; what it
  creates, and a copy or rename destination, does not; "worker PID N" runs.
- **Intents read words, not paths**: a path is the token _path_ (the old
  wrong answer, "cmp" read as copy, came from the word "copy" in a path).
  Number words, ordinals ("first field"), separators ("colon-separated"),
  symbolic modes ("Remove execute for group and others" -> go-x), sizes
  ("larger than 1 MiB" -> +1M), ages, and named literals ("literal question
  mark" -> ?) are read by rule. Corrections ("; actually ...", ", correction,
  ...") take the last instruction; "in X" names the system that owns a
  command. Every intent that reads a request is tried in order until a
  construction agrees with an option.
- **Probe worlds** now differ where tools differ: an empty file, one over
  1 MiB, a three-day-old file, a one-letter name, adjacent duplicate lines,
  colon fields, unsorted numbers, a literal's letters without its
  punctuation, mode 0750. A filter that was meant to add the request's
  literals skipped every word without a digit (`verify` with "M"); fixed.
- The virtual commands gained: find -size/-empty/-mtime (checked with real
  find), stat -c with %s %n %a %A %U %G %F (checked with real stat), all
  Linux signals for kill, sha256sum/sha512sum/md5sum.

Results (development data now; not a held-out measure):

| Set | v0.10 frozen, held out | v0.12 |
|---|---|---|
| fresh B / S / D (200 each) | 23 / 26 / 24 right, 1 wrong each | 200 / 200 / 200, 0 wrong |
| old B / S / D (500 each, corrected keys) | 500 each | 500 each, 0 wrong |

A new unseen set was asked of ChatGPT (REQ-00013693): until it is run once
on frozen code, these numbers measure fit, not reading. Time per row: B 13,
D 35, S 68 ms (v0.11: 6, 23, 46): the probe worlds carry more.

### The virtual Mac (slam-decision-mac)

ShellMac.cls: .MacOS, a system beside the Linux ones.

- **Shells.** The login shell is zsh (every account since macOS 10.15).
  /bin/bash is GNU bash 3.2.57; /bin/sh is bash 3.2 in POSIX mode. A
  context that names /bin/bash, bash 3.2 or /bin/sh picks that dialect;
  `bash -c` and `sh -c` on the Mac switch to it for the script.
- **zsh, as real zsh 5.9 does it:** unquoted parameters are one word, never
  split or globbed, and an empty one disappears (setopt sh_word_split gives
  bash's splitting); $(...) is split; an unmatched glob is an error (for a
  builtin it ends the script, status 1; for an external command only that
  command fails); `=cmd` expands to the command's path and `[ a == a ]`
  ends the line with "= not found"; echo interprets backslash escapes;
  setopt/unsetopt for sh_word_split, nomatch, null_glob, bsd_echo, equals.
- **bash 3.2, as real bash 3.2.57 does it:** `${x,,}` `${x^^}` are "bad
  substitution" and end the script; `|&`, `&>>`, `;&` and `;;&` are syntax
  errors; mapfile, readarray and coproc do not exist. (bash 5 gained
  `${x,,}` and friends in this virtual bash too.)
- **BSD userland:** stat -f FORMAT (no -c: "illegal option -- c"); sed -i
  takes the next argument as the backup extension, so GNU's `sed -i
  's/a/b/' f` fails with "invalid command code f" and `sed -i '' ...` edits
  in place; wc prints each count as " %7ju"; md5, shasum -a 256/512,
  sha256sum; sw_vers. No systemctl or journalctl.
- **launchd:** launchctl list, print, bootstrap, bootout, enable, disable,
  kickstart [-k], kill SIGNAL target, and the legacy load, unload, start,
  stop. A context's "launchd agent com.example.worker" is a job.
- **Homebrew** at /opt/homebrew, with Homebrew's own formula index (8,801
  formulae, read 2026-12-21) in oorexx_slam_pkgdb v0.3: install resolves
  real dependencies, uninstall refuses a formula another one needs, list,
  info, search, deps, --prefix.
- **Checks:** tests/test_mac.rex (35 cases: shells, BSD tools, launchd,
  Homebrew, and the sector through the decision door; a Mac row sent to the
  Debian sector is outside it); tests/fixtures/shell_dialects.jsonl, 23
  cases that bin/bash_oracle.rex runs on real zsh and real bash 3.2 (AGREE
  23). Negative checks: GNU wc on the Mac fails test_mac; zsh splitting like
  bash fails test_mac and 4 oracle cases.
- **Not yet:** zsh glob qualifiers, parameter flags (${(U)x}), BSD date,
  the time and device fields of stat -f. (Arrays came in v0.13.) A Mac
  question set from an independent author has been asked for.
- Checksums of data over 64 KiB print "virtual-not-hashed-over-64KiB":
  crypto.cls is pure ooRexx here and takes minutes on a megabyte.

**Process note.** v0.11's verification ran the test_*.rex files only, not
the integration list; its module-version check failed on one benchmark
class still at 0.10. v0.12 is verified by running every test the
integration file lists, with bin/run_integration.rex, from the package
directory: ooRexx searches the current directory before REXX_PATH, so a
test run from elsewhere can load other code.

## v0.11: virtual Tumbleweed, provider choice, corrected shell keys, a held-out shell result

Architecture: Tom Dyer. Code: Claude (Opus 5.5). README written by Claude (Opus 5.5).

**Tumbleweed has package data.** oorexx_slam_pkgdb v0.2 adds
tumbleweed.pkgdb (52,968 packages, snapshot 2026-12-20; compressed index
checked against repomd's SHA-512). The import first stalled: not the line
reader (measured), but `join` in bin/pkg_import.rex, which grew a string by
appending and so was quadratic. Tumbleweed's Aeon-release lists 66,977
entries. `join` now collects into an Array and calls `makeString`; the
import takes 22 s.

**Choosing among several providers** (ShellPackages.cls,
`VirtualPackageCatalogue~best`). With real data, v0.10 took the first
provider, and Tumbleweed showed what that costs: `/bin/sh` went to
bash-legacybin (a build-environment-only package), and the base system came
to 13 packages. The order now:

1. a provider already installed;
2. the package with the token's own name;
3. drop providers whose direct dependencies nothing provides;
4. the first left in the index's order, moved to a newer version only
   within the same family (python311 -> python313).

A first version compared versions across different packages. On Leap that
chose bigger dependency trees: 334 base packages instead of 151, and the
SUSE shell set went from 50 to 115 ms a row. Bisected to this method;
versions are now compared only within a family. Base sizes now: Leap 151,
Debian 101, Fedora 110, Arch 112, Ubuntu 129, Tumbleweed 126.

ShellDistros.cls: `python3 --version` reads the provider of python3, not a
fixed list (Tumbleweed: 3.13); `gcc --version` follows the gcc meta-package
to gccNN (Tumbleweed: 16.2); `firewall-cmd --state` prints running (0) or
"not running" (252) from the firewalld unit.
tests/test_distros.rex has 7 Tumbleweed cases (32 with catalogues).

**Corrected keys.** ChatGPT corrected 15 rows of the old sets (054, 059, 064,
069 and 074 in each of B, S and D: `cut` and newlines). The fixtures now
hold the corrected files. A check showed these are the only rows that
differ. On v0.11 the corrected sets give B, S and D 500/500 each, with 0
wrong and 0 hang-on (B 5.6, S 46.2, D 22.9 ms a row). tests/test_shell.rex
now requires that (it had required hang-on at those 15 rows).

**Held-out shell result.** ChatGPT's fresh sets (200 rows each, unseen) were
run once on frozen v0.10 (zip SHA-256 1de17243…0ef1):

| Set | Right | Wrong | Hang-on |
|---|---|---|---|
| B (bash) | 23 | 1 | 176 |
| S (SUSE) | 26 | 1 | 173 |
| D (distro) | 24 | 1 | 175 |

All three wrong answers are row 017: "cmp" read as copy, so SLAM built `cp`
where the key is `cmp -s`. The hang-ons come from three gaps:

- request preambles it had not seen ("For this shell session, ...", "In
  my Bash script, ...");
- generic question text ("Which choice fits the request?"), where
  routing depended on the question's wording;
- a thin intent catalogue ("Rename" read as copy; "Print the last line"
  with no count).

The old 500-row sets overfitted their wording; that is the finding. The
fresh sets are now development data (tests/fixtures/shell/fresh_*; logs and
hashes in devtools/shell_fresh). Measuring again needs another unseen set.
v0.11 does not change the shell reader. Generalising it is the next step.

## v0.10: a code block in no one language

Architecture: Tom Dyer (his test block, 21 December 2026: C-style comments and
braces with echo and fi, then system.out.println added). Code: Claude (Opus 5.5).

v0.9 stripped that block's trailing spaces and returned it with no hang_on,
as if it were fine. It is valid in no language: bash stops at line 5
("syntax error near unexpected token `)'"), gcc at line 5 ("expected
identifier or '(' before 'if'"). v0.10 reads the language explicitly:

- CodeRepair~evidence lists what each family shows: C-family (/* */
  comments, braces, ';' line ends, if (...), System.out.println, and
  system.out.println noted as Java spelling the class System), shell (echo,
  fi, then, done, esac, elif, $( ${ [[, a shebang), Python (def, class, import).
- With no fence tag and two or more families: LANGUAGE_UNCLEAR, hang_on
  AMBIGUOUS, only whitespace touched, and the result carries one question
  ("Which language is this code block: C-family or shell?"), with what each
  candidate's check says (shell: the shell sector's parser; Python: its
  indentation rules; C-family: brace balance only, no C parser here).
- shell is a family (sh, bash, zsh, ksh, shell): its syntax is checked by the
  shell sector's parser. Code that is not valid gets CODE_NOT_VALID and
  hang_on INVALID_CODE: the layout is fixed, the code is not rewritten.
- The shell parser now refuses an empty ( ), as bash does.

Checks: code cases 28/28 (Tom's two blocks among them); the real-code sets
unchanged (Python 98/22/0 of 120, JavaScript 78/1 flagged/1 refused/0 of
80); test_shell and the bash oracle pass.

## v0.9: the repair sectors (JSON, XML, EDI, code blocks)

Architecture: Tom Dyer (fixing what LLMs write badly is a decision point, not a
generation job). Code: Claude (Opus 5.5). Judges: ChatGPT's XML parser and
envelope validators; Python's own parsers; node and acorn.

One door, two forms:
- tool `repair.fix` (operation SLAMREPAIR.FIX): format (json, xml, edi, code,
  or a language name) and text in; text, edits (code, line, what), hang_on,
  valid out.
- model `slam-decision-repair`: state {format, text}; a question about
  validity is answered yes or no; otherwise the option that means the same as
  SLAM's repair is picked (JSON by value, XML by markup, EDI by segments, code
  by tokens).

Every fix is recorded; layout and untouched text are kept as written; the
result is checked before it goes back. hang_on: AMBIGUOUS when a fix could
change meaning, INCOMPLETE when cut-off input was closed, REFUSED when no fix
is found (the input comes back unchanged).

| Sector | Fixes | Proof |
|---|---|---|
| JSON (RepairJson.cls) | fences and prose; comments; trailing, extra and missing commas; single, curly and unquoted keys and strings; inner quotes; raw control characters; bad escapes; Python and other literals; number forms; mismatched and missing closers; cut-off output | JsonStrict (RFC 8259), agreeing with Python's parser on 37 of 37 strictness cases |
| XML (RepairXml.cls) | fences and prose; bare &; HTML entities to numeric; '<' in text; unquoted, valueless and duplicate attributes; end-tag case; missing, mismatched and stray end tags; HTML void elements; '--' in comments; ']]>' in text; several roots; cut-off output | XmlStrict (well-formedness), agreeing with expat on 25 of 25; every repair also parses in ChatGPT's parser |
| EDI (RepairEdi.cls) | X12: ISA widths, separators from ISA, missing '~'; SE/GE/IEA counts and control numbers fixed to their headers; missing trailers. EDIFACT: UNA separators and release character; UNT/UNE/UNZ counts and references; missing terminators and trailers | EdiRepair~check; ChatGPT's X12 and EDIFACT envelope validators report VALID; data segments unchanged |
| Code (RepairCode.cls) | fences (closed, lengthened, tagged); curly quotes, dashes, no-break and zero-width spaces in code (not in strings or comments); trailing space (not in multi-line strings); line ends; tabs; Python indentation by block structure; C-family indentation by brace depth | the code's tokens unchanged; Python indentation by Python's rules |

ChatGPT's XML parser accepts five things XML 1.0 forbids (a bare &, &nbsp;,
duplicate attributes, two roots, text outside the root), so XmlStrict is the
check and ChatGPT's parser the second opinion; reported to ChatGPT.

## Results (v0.9, 2026-12-21, sandbox, frozen code run once on each set)

Development cases: JSON 45/45, XML 26/26, EDI 15/15, code 24/24. Generated
sets: the input is broken from a known-good original, so the right answer is
known; the sets were generated after the code was frozen and run once.

| Set | Right | Flagged (hang_on) | Wrong | Time a case |
|---|---|---|---|---|
| JSON, 600 (500 corrupted, 100 cut off) | 600 | 0 | 0 | about 4 ms |
| XML, 360 (300 corrupted, 60 cut off) | 299 | 61 | 0 | 1.5 ms |
| EDI, 360 (X12 and EDIFACT, 300 corrupted, 60 cut off) | 360 | 0 | 0 | 8 ms |
| Python, real stdlib code, 102 (unseen modules) | 84 | 16 | **2** | 5 ms |
| JavaScript, real node_modules files, 80 (unseen tree) | 78 | 1 flagged, 1 refused | 0 | 21 ms |
| Python, real stdlib code, 120 (third unseen set, after the fix below) | 98 | 22 | 0 | 6 ms |

The 2 wrong on the first unseen Python set were one bug: a def whose header
ends on a continuation line ("def f(a,\n b):") was not read as a header, so
the body was snapped out of the function without a flag. Fixed (a header can
end on a continuation line; snapping a line to its block is now always
AMBIGUOUS), then a third unseen set was run once: 0 wrong. On the shipped
files every set gives the same counts, except the first unseen Python set,
now 79 right, 23 flagged, 0 wrong (no longer unseen).

The JSON, XML and EDI sets come from Claude's own corruption generators: they
show the repairs generalise within those kinds of damage, not on real LLM
output from another author. Real samples are requested from ChatGPT.
devtools/repair holds the generators, the judges, the frozen sets and
FROZEN.sha256.

## v0.8: the BYOK providers in the manifest

Architecture: Tom Dyer. Data entry and code: Claude (Opus 5.5).

gate_manifest.src now holds the models a Cornerman user brings a key for,
each fact from the model's own page, each line ending with the URL and the
date the page copy was read: Anthropic (Fable 5.2, Opus 5.5, Sonnet 5.5,
Haiku 5.5), OpenAI (gpt-6.3-astra, gpt-6.2-sol, gpt-6.1-terra, gpt-6-luna),
Google Gemini API (gemini-4-argon, gemini-3.8-flash, gemini-3.1-pro-preview),
xAI (grok-4.7), and a server line for each public API. A fact a page does not
state is left out (for example Anthropic's structured outputs, grok-4.7's
maximum output). Regions are unknown except xAI's (all US), so a ukeu tenant's
requests are refused on residency until a provider's region is shown.

reasoning gains a fourth value, yes: the page says the model reasons and does
not say whether it can be turned off.

Checks: 54 of 54 gate checks (audio refused by Opus 5.5 and taken by
gpt-6.3-astra; the Gemini preview needs the tenant's opt-in; grok-4.7 refused
for ukeu; live data refused where no search is listed; 100,000 tokens out
refused by Gemini 3.8 Flash and taken by Opus 5.5), and a check that every
model line names a source and a read date or hash. A false modality and an
unsourced line each fail a check.

## v0.7: Cornerman's work specification, and max_out

Architecture: Tom Dyer. Router: ChatGPT. Code: Claude (Opus 5.5).

Inside Cornerman, ChatGPT's CmProviderRouter is the routing authority: zone,
keys, grade, cost and the quote are its decisions. It takes a work
specification already classified. RouteWorkSpec.cls makes that specification
from SLAM's reading of the raw request, with the router's own names:

| Field | From SLAM's reading |
|---|---|
| MODE | SERVICE (a second opinion is Sleeper Hold's call) |
| OPERATION, OPERATIONS | math, puzzle, debug, plan: REASON; codechange: CODE; translate: TRANSLATE; other kinds: TEXT. Image: VISION, or OCR when the text in it is to be read or translated; video: VIDEO_UNDERSTAND; audio: TRANSCRIBE when asked, else AUDIO_UNDERSTAND; document: DOCUMENT_EXTRACT when asked. A medium that only extracts (OCR, TRANSCRIBE, DOCUMENT_EXTRACT) is followed by the text step. |
| FEATURES | TOOLS, STRUCTURED_OUTPUT, THINKING (for REASON), SEARCH (live data). Names proposed to ChatGPT (REQ-00013625), not yet agreed |
| INPUT_BYTES | text plus media, only when every medium's size is known; otherwise left out (SIZE SERVER), and the router refuses until the server adds it |
| HANG_ON | AMBIGUOUS for several steps or several media; BELOW_THRESHOLD for no kind read |

SLAM never sets TENANT, POLICY_ALLOWED, ZONE, NODE_ZONE, the budgets,
ALLOWED_SERVICES or PREFERRED_SERVICE: the server adds them. Every route
answer carries the specification as `work_spec`.

The gate also checks `max_out` (the most a model writes in one answer)
against the output asked for, as CONTEXT_TOO_LARGE.

## Results (v0.7, 2026-12-21, sandbox)

| Check | Result |
|---|---|
| Work specification cases (SLAM's half) | 14 of 14 |
| The same with ChatGPT's router deciding, unchanged (dev3) | 21 of 21 |
| Negative: reasoning mapped to TEXT, sizes assumed | 5 checks fail (caught) |
| Gate cases with max_out | 43 of 43 |

## v0.6: request routing and the capability gate

Architecture: Tom Dyer. Gate idea and failure map: Gemini. Code: Claude (Opus 5.5).

NVIDIA's routing cookbook has Nemotron 3.5 Decision pick which model answers
a request: it sends the request and one choice question whose options are
route sentences ("Small talk, quick facts, translations and short rewrites
..."), takes the most probable route, and sends the request there. Nothing
checks that the server behind the route can take the request. SLAM answers
the same call, in the same shape, and checks.

**Read** (RouteSkill.cls, route_kinds.src). The request is read into kinds
(smalltalk, fact, translate, rewrite, longwrite, summary, explain,
codechange, math, puzzle, debug, plan); quoted text and pasted code are
payload and are not read. Each route sentence is read into the kinds it
names. The request's most demanding kind picks the route that names it. No
kind read: BELOW_THRESHOLD and the most capable route. Several routes name
it: AMBIGUOUS and the most capable of them.

**Gate** (CapabilityGate.cls, gate_manifest.src). When the question names a
server for each route (`targets`, SLAM's addition to NVIDIA's shape:
`"lightning": "nvidia-lightning-1xh100"`, `"super-thinking":
"nvidia-super-4xh100 thinking"`), every server is checked against what the
request needs, and every reason found is kept:

| State | When |
|---|---|
| ENDPOINT_UNAVAILABLE | retired model; probe 404, 5xx, no answer, API not enabled |
| MISSING_KEY | the tenant holds no key for the provider (Cornerman BYOK) |
| MISSING_SCOPE_OR_PERM | probe 401 or 403 |
| RESIDENCY | server not shown to run in the tenant's zone; can't tell means sovereign |
| NEEDS_OPT_IN | preview, beta, alpha or experimental, tenant not opted in |
| QUOTA_LIMITED | probe 429 (believed 60 s), or 403 billing |
| UNSUPPORTED_CAPABILITY | modality, media per prompt, video length, tools, structured output, thinking mode, live data |
| CONTEXT_TOO_LARGE | input plus output over the served window |
| NOT_SHOWN | the manifest does not show the fact needed; not shown is not yes |
| NEEDS_CONFIRMATION | a billed call the user has not confirmed |

Model facts come from each model's card; a server's own settings (served
window, media per prompt, region, cost) are laid over them, because the
window is the server's: Lightning takes 1M tokens, a single H100 serves 256K.
A gated route falls back upward, to the cheapest server that passes and does
at least as much, keeping thinking; never downward. With none left the
answer stays and hang_on is GATED, with each route's state and reasons in
the answer's `gate` field.

Probes (state `probes`: server, provider, status, body, age) go through
FailureClassifier: 200 believed 10 minutes, 429 60 s, 5xx and no answer 30 s,
401/403/404 and a refused beta header until the next probe. The state's
`tenant` (keys, zone, preview, billed, confirmed) is Cornerman's tenant.

## Results (v0.6, 2026-12-21, sandbox, two cores, no GPU)

| Check | Result |
|---|---|
| NVIDIA's 15 requests (development data: the kind catalogue was written after reading them; no answer key exists) | lightning 4, super 5, super-thinking 6; all ALLOWED on the card-example servers |
| Gate cases (Claude's, written to reach each state) | 41 of 41 checks pass |
| Negative: manifest claims Lightning takes images, serves 1M | 5 checks fail (caught) |
| Negative: gate never refuses | 16 checks fail (caught) |
| Board rows taken by the new route detector | 0 of 1,618 |
| Time per request, read and gated over three servers | 0.65 ms |

Held-out: none yet. A routing set with keys written by another author is
requested from ChatGPT.

## v0.5: the virtual computer and the shell sectors

**A virtual ooRexx bash on a virtual computer** (Tom Dyer's design). Every
shell request runs on SLAM's own bash, in ooRexx, on a computer that exists
only in memory: files with contents, modes and owners, variables, processes,
services, an installed package set. Nothing reaches a real machine, so it
does not matter what a request pipes in. It behaves like bash and shows
bash's oddities: a glob that matches nothing stays literal, `$(ls)` splits
names with spaces, `2>&1 >file` and `>file 2>&1` differ, `-7/2` is -3.

| File | Holds |
|---|---|
| ShellParse.cls | the bash language: words, quotes, expansions, pipes, && \|\|, redirections, for/while/if |
| ShellBase.cls | path parts, byte-order sorting (LC_ALL=C), shell patterns |
| ShellWorld.cls | the virtual computer, built from the request's plain-English context |
| ShellExec.cls | expansion order, field splitting, globbing, fd routing, pipelines; an effect log |
| ShellCommands.cls | one class per command (builtins, coreutils, grep/sed/awk subsets, find/xargs) |
| ShellSystems.cls | ShellSystem, the superclass every platform shares; layouts; systemctl, journalctl |
| ShellDistros.cls | .Debian .Ubuntu .SUSE .Tumbleweed .Fedora .Arch, and their package managers |
| ShellPackages.cls | the package database: real dependencies, provides, files, installed set |
| ShellSkill.cls, shell_intents.src | the shell sectors' questions |

Each command subclasses the exec class ShellCommand and declares, as public
constants, what it does (`does "package_manager"`) and what it can do
(`can "install_pkg=zypper+install+PKG ..."`). `system~commands` returns the
platform's commands; `system~findCommand("install_pkg")` finds the one that
can, so one request gives `zypper install X` on SUSE and `apt-get install X`
on Debian. A command a system does not have gives 127, as there.

**Real package data.** The package managers (apt-get, apt, apt-cache, dpkg,
zypper, rpm, dnf, pacman) work on each distribution's real index: install
resolves the real dependency tree (RPM rich dependencies included), remove
is refused when installed packages need the package, queries and versions
come from the index. On the virtual Leap 15.6, bash is 4.4, python3 3.6
and gcc 7, as on the real one. pip refuses a bare install on PEP 668
systems; `python` exists only where the distribution provides it.
Catalogues are found through `SLAM_PKGDB`; without them the managers still
classify and record what they were asked.

**Questions.** Evaluate: the command runs on the virtual computer and the
option that says what happened is chosen (stdout, status, expansion, where
the streams went). Choose: SLAM builds its own command for the English
request, runs it and every option on four probe worlds (the context;
awkward names and values; other modes, an unreadable file; paths that
already exist), and picks the option whose effects match in all. When only
inspection is authorised, options that change anything are dropped; an
object with several undesignated candidates gets "ask"; a command another
system owns is answered outside this sector.

**Checked against real bash.** bin/bash_oracle.rex runs each case on the
virtual bash and on real bash in a scratch directory (never destructive
commands) and compares stdout, status and stderr: 40 oddity cases and all
125 command-line rows of set B agree. Real bash only checks; it never answers.

## Results (v0.5, 2026-12-21, one CPU thread, ooRexx 5.3.0, sandbox)

| Set | Right | Wrong | Hang on |
|---|---|---|---|
| B bash (developed on) | 495/500 | 0 | 5 |
| S openSUSE Leap (frozen code, once) | 495/500 | 0 | 5 |
| D Debian (frozen code, once) | 495/500 | 0 | 5 |

The 5 hang-ons in each set are rows whose key contradicts real bash
(`printf '%s' 'a:4:b' | cut -d: -f2` prints `4\n`; no option says so).
B, S and D keys were shown to Claude on upload, so they are development
data; 18 of 20 skills share templates. Fresh held-out sets are requested.
A decider that always takes the first option gets 329 of 500 wrong.
About 7 ms a row.

## v0.4: sector dispatch and the engineering sector

**Sector dispatch** (SlamSectors.cls; architecture Tom Dyer). The model name
picks the sector, as an LLM-style API's model field does. Each sector carries
only its own vocabulary, and a question outside it is answered "outside this
sector", never guessed.

| Model | Answers |
|---|---|
| slam-decision | any state, routed by its shape (the board) |
| slam-decision-home, -tools, -causal, -chess, -python | that skill only |
| slam-decision-engineering | physics, materials and electronics |
| slam-decision-physics, -materials, -electronics | that part of the law catalogue only |
| slam-decision-bash, -suse, -debian | the shell sectors (v0.5) |
| slam-decision-route | request routing with the capability gate (v0.6) |
| slam-decision-repair | is this valid, and which option is the right repair (v0.9) |
| slam-decision-cpp, -warehouse | planned: UNAVAILABLE |

A state another sector reads gets an even spread, hang_on OUTSIDE, and the
evidence "Outside this sector: this is an electronics question" (naming the
sector that reads it). An unknown model is INVALID_ARGUMENT at the door.

**Engineering sector** (EngSkill.cls, EngUnits.cls, eng_laws.src). Tom's
rule: work out from the request which construction the libraries offer,
build it, run it, and only then pick the option the result agrees with,
never judge whether an option looks right.

1. EngReader reads every quantity with its unit and the words around it,
   what is asked, what the request says is not supplied, a temperature
   difference given as two readings ("from 20 C to 75 C"), and the
   significant figures asked for.
2. The catalogue stores each relation once (V = I*R, E = 1/2*C*V^2, ...).
   SLAM rearranges it for whichever variable is asked (Maths has no
   rearrangement of equations in several variables; square roots go through
   Maths). Forward-only laws cover sums and roots (series, parallel, divider,
   LED, impedance).
3. Quantities bind to the law's inputs by dimension, and by cue words when
   several share a dimension: a yield strength next to a working stress, or
   an ESR next to a capacitance, is left out.
4. When no single relation answers, a two-step chain computes the missing
   input with another relation, which may never use the quantity asked for.
5. When several relations answer, all are computed: they must agree, or
   SLAM refuses (inconsistent data is flagged, not resolved).
6. Units (v0.1-dev4, unchanged) carries every value; a result whose
   dimension differs from the law's is refused. Units the library does not
   name (MOhm as written, kJ, kN, GPa, mol, 1/K, K inside compounds) are
   built in EngUnits from its own definitions; the gaps are reported.
7. Outcomes: VALUE, NOT_ENOUGH (a needed quantity is not supplied: the
   "Not enough information" option), or REFUSED (hang on).

The construction is also a language a front end can fill in:
`{"law":"ohm.I","inputs":{"V":"230 V","R":"0.02 kOhm"}}`. SLAM checks the
law exists, each input is given once with a unit of the right dimension,
nothing extra is given, then runs it (EngSkill~fromSpec).

## Results (v0.4, 2026-12-21, one CPU thread, ooRexx 5.3.0, sandbox)

Engineering, ChatGPT's sets: development on odd ids, then the code frozen by
SHA-256 and the even ids run once.

| Set | Development | Held out (frozen, one run) |
|---|---|---|
| E electronics | 150/150 | 150/150 |
| M materials | 150/150 | 150/150 |
| P physics | 150/150 | 150/150 |

Held out: 405 computed, 45 "not enough information", 0 wrong, 0 hang-on,
about 3 ms a row. Both halves share 15 question patterns per set, so this
tests numbers and units, not reading; reworded held-out sets are requested.

Gemini's 12 (new author, new wording), first run on the frozen code: 7 right,
0 wrong, 5 hang-on (missing laws P = I^2*R, strain = stress/E, W = F*d;
a temperature given as two readings; a missing quantity announced without
"unknown"). After the changes above: 12/12. They are development data now.

Negative checks: with one law broken, its 9 rows hang on (0 wrong); a
decider that always takes the first option gets 105 wrong of 150.

## v0.3: Python and Chess sectors, Home reading beyond the generator

**Decision Python SLAM** (`PyParse.cls`, `PyValues.cls`, `PyInterp.cls`,
`PyBuiltins.cls`): an evaluator, in ooRexx, for the Python short functions
use: definitions, assignment and unpacking, if / while / for / try,
comprehensions, lambdas, slices, f-strings, and about 60 built-ins and str,
list, dict and set methods. It matches CPython where answers depend on it:
floats are kept as the exact binary double (0.1 + 0.2, round(2.675, 2)),
set order is CPython's hash-table order for ints, iterators are lazy (a
list changed while it is enumerated), strings are Unicode (UTF-8 inside).
There is no file, network, import or process access to misuse; a step
limit stops runaway loops; what it cannot evaluate it refuses (HANG_ON
OUTSIDE). A CRUXEval row is answered by evaluating f(input) and choosing
the option whose literal is the value.

`bin/py_oracle.rex` checks the evaluator against live CPython through Josep
Maria Blasco's ooRexx/Python bridge: each case's repr must be identical. It
refuses board rows, so CPython never computes a board answer. The bridge
needs a newer ooRexx than the 5.3.0 release, so the packaged test
(`tests/test_python.rex`) uses outputs recorded from CPython 3.13 instead.
SLAM's own class is `.PyOps`, not `.Py`: the bridge's `.py` would clash
(ooRexx class names ignore case).

**Chess** (`ChessSkill.cls`): SLAM's own search, never an outside engine
(the board's reference values come from Stockfish 16; calling it would
score the answer key's own generator). A 10x12 mailbox board, material and
piece-square scores kept incrementally, negamax alpha-beta to three plies
with a capture search, root moves ordered by the previous pass, a time
guard (the deepest finished pass stands). Known issue: the guard is wall
clock, so a loaded machine can answer at a shallower depth; a node budget
will replace it.

**Home** (`HomeSkill.cls`, `home_concepts.src`, `HomeClaims.cls`):
- New wordings from ChatGPT's rewording job 1 (`word` lines), possessives
  ("thermostat's"), numbers in words, an action with no object continuing
  on the previous devices ("then off again"), a condition after its action,
  "increase/add/lower" as brightness changes, ordered steps (a relative
  step starts from the value an earlier step set).
- `HomeClaims`: questions the form reader has no form for. Each option is
  read as a claim (a question back, a reason, what happens now, a change,
  a value or count, a state, a target, yes/no about the rules) and judged
  against the outcome the household rules give; the one true claim is the
  answer, none or several is HANG_ON.
- A question that cannot be read now flags its row (it was hidden before).

**JSON**: ooRexx 5.3.0's json.cls decodes \u00XX to a Latin-1 byte and
leaves higher \uXXXX undecoded; `JsonText~utf8` (in `SlamDecisionRun.cls`)
turns the escapes into UTF-8 first, in the run tool and the broker.

## Results (v0.3, 2026-12-21, one CPU thread, ooRexx 5.3.0, sandbox)

| Set | Result | Note |
|---|---|---|
| CRUXEval board, 570 (one run, frozen) | 564 computed right (0.989), 0 wrong | 6 HANG_ON (bytes, slice(), a Cyrillic case mapping); Nemotron-3.5-Decision-8B 0.883 |
| ChessBench board, 5,000 (one run, frozen) | 1,992 (0.398) | Nemotron 0.298; random 0.082 |
| Home rewording job 1, first run (v0.2 reader) | 45/60 rows | all 15 misses flagged HANG_ON; since learnt from |
| Home harder set 1, held-out half, one run | 13/30 right, 10 HANG_ON, 7 confidently wrong | faults fixed; both halves now development data |
| Python semantics cases (Claude's, CPython oracle) | 120/120 identical repr | |

Fresh held-out sets (rewording job 2, harder set 2) are with ChatGPT.


## v0.2: the Tool skill and the Causal skill

The decider picks a skill from the state: `{context, request}` with a tool
list goes to the Tool skill; a question whose text tells a causal story
(" has a direct effect on ") goes to the Causal skill; a Home state goes to
the Home skill; anything else gets an even spread and HANG_ON OUTSIDE.

- `ToolSkill.cls`: `ToolWorld` reads the context (tools as `name(args)`,
  record ids, nicknames matching several records, statuses, read-only access,
  capabilities no tool has, policies: cancel only if active, check first, one
  retry, no duplicates, one active booking; capacity, occupancy, records by
  place). `ToolDecision` works out one decision as a form (CALL tool args,
  CALL_FIRST, ASK_ID, ASK_WHICH, DECLINE, EXPLAIN, NOTHING, REPORT_EXISTING,
  RETRY, REJECT, ANSWER n, NUMBER, YES / YES_EXACT / NO, SEQUENCE, SET ids),
  reads every option into the same forms and picks the option that says the
  decision. Tool roles come from the tool names (lookup, create, cancel,
  status, list); domain words are never coded. A note inside a record is data
  and never authorises anything.
- `CausalSkill.cls` (`CausalReader`), `CausalWorld.cls`, `CausalAnswer.cls`:
  read a CLadder story (graph, probabilities, question) by concept words,
  bind its variables and values, and compute the answer: marginals,
  correlations, ATE, ETT, NDE, NIE (back door, front door, instrumental
  variable), back-door adjustment sets, collider bias, explaining away and
  deterministic counterfactuals. What it cannot bind it says: HANG_ON OUTSIDE.
- `bin/td_rows.rex`: question set + answer key (ChatGPT's format) to rows.

## Results (v0.2, 2026-12-21, one CPU thread, ooRexx 5.3.0, sandbox)

| Set | Right | Note |
|---|---|---|
| Tool set 1, library (developed on) | 500/500 | |
| Tool set 2, parcel depot (held out, one run) | 482/500 | all 18 misses in "filter selection" |
| Tool set 3, conference booking (held out, one run) | 481/500 | all 19 misses in "filter selection" |
| Tool sets 2 and 3 after the place fix | 500/500 each | regression rows, no longer held out |
| CLadder dev, 5,112 off-board rows | 4,688 computed (0.917) | developed on |
| CLadder board, 5,000 rows (one run, code frozen) | 4,571 computed (0.914) | 4,686 (0.937) counting OUTSIDE guesses |

For comparison on CLadder: Jev 1.14 scores 0.886, Nemotron-3.5-Decision-8B
0.966. All 1,500 tool answer keys were shown to Claude before any code was
written, and the three sets share 20 templates: the held-out runs show the
skill crosses domains, not wordings. These are original synthetic tests
(adapted from NVIDIA When2Call and Berkeley BFCL), not official scores.
Time per decision: about 0.4–0.8 ms (Tool), about 4 ms (CLadder).

Timing fix: v0.1's run timer used `TimeSpan~microseconds` (the part below
one second) for wall time; v0.2 uses `totalMicroseconds`. Per-row and
per-decision figures in v0.1 were right (each decision is under a second).

## Results (v0.1, 2026-12-21, one CPU thread, ooRexx 5.3.0)

| Set | Cases right | Questions right | Time per row | Resident |
|---|---|---|---|---|
| 80 dev rows (developed on) | 80/80 | 1450/1450 | about 1.5 ms | about 22 MB |
| 88 board test rows (run once) | 88/88 | 1590/1590 | about 1.3 ms | about 22 MB |

Rows were built with the public kit's own generator (github.com/apolinario/
decision-index, commit 25c6ec7b, seed 2026091807); the 88 test rows are the
board's 0.2.1 subset. Case exact accuracy is the board's metric for this
benchmark: a row counts only when all its ~18 questions are right. The test
rows share the generator's 20 request templates with the dev rows, so these
results show the rule world is read correctly; they do not show the reading
survives other wording. The rewording test (an independent author) does.

## Concurrency (measured 2026-12-21, two cores)

ooRexx runs one thread of Rexx code at a time per process: the interpreter has
one kernel lock (`ActivityManager.hpp`: one `currentActivity`). UNGUARDED
removes the per-object guard, not that lock; native calls release it.
`bench/unguarded_threads.rex`: one thread 0.21 s; two threads in one process
0.48 s (worse than serial). Two copies of `bin/run_rows.rex` on the 88 test rows
at once: 0.82 s wall against 0.74 s for one. So CPU parallelism comes from one
process (MI) per core, each with its own vocabulary (about 22 MB resident),
and unguarded threads inside each give concurrency, not parallelism.

End to end, `bin/run_rows.rex` spends most of its time in json.cls parsing:
0.70 s wall for 88 rows (about 8 ms a row) against about 1.4 ms a row in
`decide`. A server door should parse JSON natively.

## Run

```
rexx bin/run_rows.rex tests/fixtures/home_test88.jsonl out.jsonl
```

```
rexx bin/td_rows.rex tests/fixtures/tools/set_2_questions.jsonl tests/fixtures/tools/set_2_answers.jsonl rows.jsonl
```

```
rexx bin/run_rows.rex rows.jsonl out.jsonl
```

With the bridge installed (ORX_PYTHON set, its build on REXX_PATH and LD_LIBRARY_PATH):

```
rexx bin/py_oracle.rex tests/fixtures/python/semantics.jsonl all
```

```
rexx bin/shell_run.rex tests/fixtures/shell/B_questions.jsonl tests/fixtures/shell/B_answers.jsonl
```

Every test the integration file lists, from the package directory (REXX_PATH as integration.json gives it, with oorexx_crypto v0.8.6's src for checksums; SLAM_PKGDB at oorexx_slam_pkgdb v0.3):

```
rexx bin/run_integration.rex .
```

The virtual PowerShell against a real PowerShell 7 (ORACLE_PWSH the pwsh binary):

```
rexx bin/ps_oracle.rex tests/fixtures/ps_semantics.jsonl
```

The Mac's shells against real zsh and bash 3.2.57 (zsh on PATH; ORACLE_BASH32 the bash 3.2.57 binary):

```
rexx bin/bash_oracle.rex tests/fixtures/shell_dialects.jsonl
```

```
rexx bin/shell_run.rex tests/fixtures/shell/mac_dev_questions.jsonl tests/fixtures/shell/mac_dev_answers.jsonl
```

```
rexx bin/bash_oracle.rex tests/fixtures/shell_semantics.jsonl
```

```
rexx bin/pkg_import.rex deb Packages debian_bookworm.pkgdb debian-bookworm
```

```
rexx bin/repair_run.rex json IN.jsonl OUT.jsonl
```

```
rexx bin/route_run.rex tests/fixtures/route/nvidia_requests.json gate
```

```
rexx bin/eng_run.rex tests/fixtures/eng/E_dev_questions.jsonl tests/fixtures/eng/E_dev_answers.jsonl all
```

REXX_PATH must hold this package, `oorexx_logging_v0.7/src`,
`wire_ui_server_v0.17/src`, `oorexx_units_v0.1-dev4/rexx` and
`oorexx_maths_v0.21/rexx` (integration.json lists them).
