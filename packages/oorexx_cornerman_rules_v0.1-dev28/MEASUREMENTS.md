# Measurements, v0.1-dev27

dev27, 29 December 2026, Claude (Opus 5.6): from the trial oorexx_cornerman_build_trial, in which an agent on claude-haiku-5-5 set up endpoints from policies in plain words.
Ten policies that were held back, three times each: 16 of 30 whole with dev26, 22 of 30 with dev27. Calls for one endpoint 25.0 and 12.1, refused 4.3 and 0.5, cost 0.0117 and 0.0050 US
dollars. No endpoint gave a wrong decision, in 1,000 calls. New: rules.words; a parameter that is wrong is named, and no longer the rules that use it; description is allowed at a
parameter; endpoint_put asks about people at once; a name that was only published as a declaration says so.

---

# Measurements, v0.1-dev26

dev26, 29 December 2026, Claude (Opus 5.6): "not in" and "is not" in rules, and a mark for each answer (tests/unit_not.rex). Both came from the worked example
oorexx_cornerman_walkthrough. All else is dev25.

dev25, 29 December 2026, Claude (Opus 5.6): a digest comes from OpenSSL or there is an error. The slow way of the crypto package is closed (RulesDigest.cls, tests/unit_digest.rex). All else is dev24.

dev24, 29 December 2026, Claude (Opus 5.6): when nothing was decided, no meter is reported, also not the rules that were looked at. All else is dev23. Tested in core dev44.

---

# Measurements, v0.1-dev23

Architecture: Tom Dyer. Code, test programs and text: Claude (Opus 5.6). 28 December 2026. Core: oorexx_cornerman v0.1-dev43. New: a page for people, `/plugin/rules/`.
The rules, the check and the decisions are those of dev22.

- 47 checks of the page in the real core dev43 with real Chrome: 0 failed. Among them an account that may only read, an account with no decision yet, a basket with
  rows, a list, gaps that are accepted with a tick, HTML in a title, a call that fails, one press and one call, the keyboard alone, 360 pixels, light and dark.
- Found by the test and corrected: an account with no decision yet saw program text instead of how to begin.
- Not covered: Firefox, Safari, a real phone, a screen reader, and any person other than the one who directs the work. Autobuild may have no browser; then its log says
  that the page was not looked at, and only RP01 and RP13 are checked there.

---

# Measurements, v0.1-dev22

Architecture: Tom Dyer. Code, test programs and text: Claude (Opus 5.6). 27 December 2026. Core: oorexx_cornerman v0.1-dev42. New: a default for a column of a basket, a fixed factor
in a sum.

**A fault in dev20 and dev21: the check could call rules complete that were not.** It needs two sums over different columns of one basket, and a gap
exactly at a limit where the two are in a fixed proportion. The proportion was a quotient cut to a number of digits. For 2/13, 6/23, 7/33, 8/46, 21/17,
31/30, 35/24 and 38/27 the check found no gap and said PROVED, and a real call was answered with GAP. Decisions were not wrong: only the check was. The
two sums are now compared by multiplication, which is exact. If you have such rules from dev20 or dev21, release them again: the check runs then.

- 800 random rule sets in two runs with 11,011 calls, with factors and with rows that leave a column out, against the separate judge: 0 differences.
- 2,212 baskets for gaps and conflicts were sent back as calls; each showed what it was said to show. Nothing was left out in silence. In 1 set a real one was only
  a "maybe"; in 77 sets there was a "maybe" and no basket of up to 3 rows for it.
- Without the two new things: 12,190 answers over 360 random rule sets are the same as in dev21, apart from random numbers and the seals over them.

---

# Measurements, v0.1-dev21

Code, test programs and text: Claude (Opus 5.6). 27 December 2026. Core: oorexx_cornerman v0.1-dev42. Only limits changed since dev20.

**dev20 failed in Autobuild.** rules.examples for a basket took 1.13 s there; the limit is 1 s. It took 0.38 to 0.42 s here, and I had counted on
Autobuild being up to 1.9 times slower. In that run it was about 2.7 times slower.

- rules.examples gives at most 24 cases for an endpoint with a basket, and looks for baskets half as long.
- A chain reads at most 400 rows, divided by its steps (600 in dev20).
- Three runs in the core here: examples 0.26, 0.29 and 0.30 s; a call with 1,000 rows 0.28 to 0.29 s; a chain of ten steps with 40 rows 0.21 to 0.29 s;
  slowest call of each run 0.32, 0.32 and 0.35 s. Whether that is enough is for Autobuild to say.

---

# Measurements, v0.1-dev20

Code, test programs and text: Claude (Opus 5.6). 27 December 2026. Core: oorexx_cornerman v0.1-dev42. Baskets: rows with columns, and numbers worked out from them.

- 700 random rule sets in two runs (400 and 300) with 9,806 calls, against a separate judge that adds up itself: 0 differences.
- Each gap and each conflict comes with a basket: 2,035 of them were sent back as calls, and each showed what it was said to show.
- Every basket of up to 3 rows out of 6 kinds of rows was tried for each set. No gap or conflict that is there was left out in silence, and no set with one was
  called PROVED. In 1 of the 700 sets a real one was only a "maybe". In 52 sets there was a "maybe" and no such small basket; larger ones were not tried.
- Endpoints without rows: 4,045 answers over 90 random rule sets are the same as in dev19 to the last character.
- In the core, two runs, 12 rules on 7 numbers from one basket: a call with 1,000 rows 0.28 and 0.24 s; 46 examples 0.42 and 0.38 s, the slowest call of
  each run; a chain of ten steps with 60 rows 0.32 and 0.31 s.

**Found while measuring, and changed before the first delivery.** A chain of ten steps with 200 rows took 1.34 s in the core, and the examples for 40 rules on
120 numbers 2 s outside it. The search for baskets now counts its work and shares it between the places it looks for, a chain reads the same basket once, and the
number of rows has the limits that the README names. Sharing the work also brought the "maybe" from 39 sets of 700 down to 1.

**Not good yet.** Limits that need a basket which the search does not find are met only nearby in the examples, and a note says so.

---

# Measurements, v0.1-dev19

Code, test programs and text: Claude (Opus 5.6). 24 December 2026. Core: oorexx_cornerman v0.1-dev38. Ruling: Tom Dyer, 24 December 2026, 21:20.

- A receipt also when nothing was decided. Seven kinds of call and two kinds of chain, with a mark in each place where a caller, a model or a target can
  write: the mark stood in no receipt.
- Nothing else changed: 3,600 answers over 80 random rule sets are the same as in dev18 to the last character.
- In the core the slowest call was 0.41, 0.50 and 0.52 s in three runs, before the last small change below.

**A fault that was there before.** A chain that was only tried, and was stopped by a decision, gave a sealed receipt as if it had been a real run. A try gives none now.

**A test that could fail by chance.** RC02 looked for an income of 900 in all that is stored, and the random seal key can hold these digits: 2 of 60 runs
failed. The key is taken out of the search now. The plugin was not at fault.

---

# Measurements, v0.1-dev18

Code, test programs and text: Claude (Opus 5.6). 24 December 2026. Core: oorexx_cornerman v0.1-dev38. The five points come from questions that Gemini asked
about dev17; they were put to dev17 as calls, and the answers were wrong or weak in these places.

| In dev17 | Now |
|---|---|
| `{"age":17,"age":40}` decided on 40 (the gateway refused it already) | refused everywhere, also with `\u` or in another Unicode form |
| "Café" in its two Unicode forms gave two decisions | one decision (form NFC) |
| the notice said "with fixed rules" when an LLM had answered a question | it names the model, the question and the answer |
| the program for old code did not run the old code where no rule decides, and could end with 0 | it prints what the old code says there, and ends with 2 |
| a newer rule for the UK overruled an older one for Wales without a word | a warning with both rules and an example |

- Form NFC in ooRexx against Python's unicodedata 15.1: 73,841 strings, 0 different. 64,000 bytes of Greek take less than 0.001 s, 63,000 bytes of letters and
  accents apart 0.35 s. More than 30 marks in a row are left as they are, so nobody can make the sorting slow.
- The regional warning: 400 random rule sets (seed 424242, not used before) against trying every place, day and age: 146 pairs of rules, 0 differences.
- Nothing else changed: 5,444 answers over 120 random rule sets are the same as in dev17 to the last character.
- In the core the slowest call was 0.39 to 0.41 s in three runs.

---

# Measurements, v0.1-dev17

Code, test programs and text: Claude (Opus 5.6). 24 December 2026. Core: oorexx_cornerman v0.1-dev38.

- **count(tags).** 600 random rule sets that mix has and count (seed 556677, not used before), a third each with free text, with the numbers 1 to 3 and with
  three allowed values: 18,877 calls against a separate judge, 0 differences. All 600 were PROVED, and gaps (493 sets) and conflicts (243) were there
  exactly where trying every kind of list of 0 to 7 items finds them.
- Each of the 2,778 examples in the findings was sent as a call, and each got the gap or the conflict that it was the example for.
- The test has teeth: with the rule for impossible lists switched off it fails.
- Without count nothing changed: 5,344 answers over 120 random rule sets are the same as in dev16 to the last character, and so is the test of rules.examples on 20 sets.
- In the core: the slowest call was 0.57, 0.45 and 0.43 s in three runs.

**rules.coverage** took 0.94 s in Autobuild in dev15. Looked at: in the core here the report takes 0.18 to 0.32 s, packing the answer 0.02 to 0.05 s, and
about 0.10 s is the core's own work. Two guesses were tested and not supported: the plugin guard, and a large memory. In that run most tools were slower
than usual, so a busy machine is the likely reason. Nothing was changed. The limit of 1 s is measured on the clock, so a busy machine can still fail a run.

---

# Measurements, v0.1-dev16

Code, test programs and text: Claude (Opus 5.6). 24 December 2026. Core: oorexx_cornerman v0.1-dev38.

- **Lists.** 500 random rule sets with two list parameters and a number (seed 918273, not used before), 2 to 6 rules each: 20,023 calls against a separate
  judge that reads the lists itself, 0 differences. The lists had items in any order, some twice, some that no rule names.
- The proof: for each of the 500 sets every combination of the named items and every number was tried. All 500 were reported as PROVED, and gaps (393 sets)
  and conflicts (226 sets) were there exactly where the separate judge has them.
- Without lists nothing changed: 5,385 answers over 120 random rule sets are the same as in dev15 to the last character, and so is the test of
  rules.examples on 20 sets.
- In the core the slowest call of all tools was 0.38 to 0.50 s in three runs, and rules.examples took 0.35 to 0.45 s.
- Text of strangers: 29 answers looked at. It comes out of rules.process_run, rules.process_continue and the doors decide and process, which are marked,
  and nowhere else.

**The fault that led here.** At least since dev4 (tried there) a parameter with "list": true was accepted when an endpoint was made, and each list in a call was then refused. No
test had one. It was found while the open point of dev14 (examples for lists) was looked at.

**dev15 in Autobuild:** PASS, 29 of 29. rules.examples took 0.71 and 0.79 s there; the slowest call was rules.coverage with 0.94 s, near the limit of 1 s.

---

# Measurements, v0.1-dev15

Code, test program and text: Claude (Opus 5.6). 24 December 2026. Core: oorexx_cornerman v0.1-dev37.

dev14 needed 0.49 to 0.61 s for rules.examples in the core. That is too near the limit of 1 s on a slower machine, and it was seen only after dev14 was
delivered. dev15 has about half the work for a large set, and a better search: the rules that have beaten a rule are remembered, and the next request avoids them.

| Run (seed), 200 rule sets | Cases against rules.call | Faults that change an answer | Seen |
|---|---|---|---|
| 818283, used while the search was made | 21,684, 0 different | 209 | 207 (99.0 %) |
| 131719, **not used before** | 21,335, 0 different | 232 | **229 (98.7 %)** |

- **EX11:** 0.32 to 0.41 s for the call in three runs; the slowest call of all tools was 0.40 to 0.44 s.
- **EX12 is missed in part.** Up to 9 rules everything is met. In the unused run 2 of 80 rules in sets of 20 that can decide had no case, and 2 of 73 in
  sets of 40, where 4 limit values were absent too. The notes name each. With seed 818283 it was 0 of 107 and 7 of 153.
- EX13: the run in the core now demands 11 results, EX09 among them. In dev14 a failure of EX09 would have been printed and not counted.

---

# Measurements, v0.1-dev14

Code, test program and text: Claude (Opus 5.6). 24 December 2026. Core: oorexx_cornerman v0.1-dev37.

Random rule sets, 200 in each run: 2 to 9 rules, and in every tenth 20 and in every tenth 40. Each run has its own seed. The code was changed after the
first two runs for EX02, so EX07 was measured three times and not once, as the list says. Only the third is dev14.

| Run (seed) | Cases against rules.call | Faults that change an answer | Seen |
|---|---|---|---|
| 770031, first version | 19,306, 0 different | 240 | 233 (97.1 %) |
| 440917, second version | 18,877, 0 different | 203 | 200 (98.5 %) |
| 660214, **dev14** | 19,136, 0 different | 191 | **190 (99.5 %)** |

- In the first run there were no sets of 20 rules. Faults were planted only in the sets of 2 to 9 rules. For larger sets there is no figure.
- **EX02 is met up to 20 rules and missed at 40.** In the third run each rule that can decide had a case, also at 40, but 10 limit values of the sets of 40
  were not in 200 cases. In the second run 6 rules of the sets of 40 had none. Nothing is missing in silence: the notes name it.
  More work would find them, at 0.7 s and more for a call; the limit for a call is 1 s, on slower machines too.
- 60 rules on 10 parameters, 200 cases asked: 0.19 to 0.35 s outside the core. It gives about 100 then, because the work for a call has a limit.
- The four programs were run with old code that is right, has one fault, stops, or was not put in, and with text that has quotes, line signs and ends of comments in it.

---

# Measurements, v0.1-dev13

Code, judge program and text: Claude (Opus 5.6). 24 December 2026. Core: oorexx_cornerman v0.1-dev37.

- A release compiles nothing that its draft has compiled. A test of a rule remembers its answer for each value.
- **QK03 was missed.** The aim was at most 0.45 s for the slowest call in the core in each of three runs. The first two gave 0.42 and 0.48 s. dev11 gave 0.41 to
  0.48 s here and 0.86 s in Autobuild, so on this machine no gain can be shown for that call. Outside the core, promotion with 50 broken cases took
  0.084 to 0.098 s in three runs right after the change, and 0.112 and 0.127 s in dev12.
- 240 random rule sets (seeds 90125 and 31337), 10,852 answers: the same as in dev12 to the last character, receipts left out.
- 500 rounds of damaged cases: the program never stopped, and a case kept before stayed as it was.

---

# Measurements, v0.1-dev12

Code, judge program and text: Claude (Opus 5.6). 24 December 2026. Core: oorexx_cornerman v0.1-dev37.

- The pasted Python, JavaScript, PHP and ooRexx against the real core over TLS: no key, a wrong key and an endpoint that is not there. Each stops, and
  prints the reason; for the first two it names CORNERMAN_KEY.
- The same four against a stand-in that refuses with 429, answers 502 without JSON, and with keys that end in a line end or have one inside:
  each stops and says why, a line end at the end does no harm, and no key is printed.

**The fault.** Found by the Teach chat, which used the files (REQ-00015059): without a key the Python file said "the answer cannot be read". The test for a wrong key
only looked whether the program stops, and not at what the person reads. A key with a line end inside made Python print the whole key.

---

# Measurements, v0.1-dev11

Code, judge program and text: Claude (Opus 5.6). 24 December 2026. Core: oorexx_cornerman v0.1-dev36.

- **A kept case says broken exactly when a call would give another result.** 460 random rule sets (seeds 2412 and 31), three random changes each: 1,719
  cases, 912 of them broken, 0 different from a call. Before that the same test found that results which are lists could not be kept.
- In the core, 60 rules and 50 cases, all broken: the slowest call 0.41 to 0.48 s in three runs. With 100 cases it was up to 0.86 s, so the most is 50.
- Rules that say nothing are now found by their first failed test. 240 random rule sets (seeds 5150 and 616), 10,904 answers: the same as in dev10.
  Those runs were made before the work for one check went from 7,000 to 5,000 rules heard; larger sets answer SAMPLED a little earlier.

**A fault found on the way.** Kept cases were first stored under a key that another class had already (`C|`). The test CO05 of the core found it: a release of an
endpoint about loans failed. `tests/check_keys.rex` now looks for a key prefix with two writers.

---

# Measurements, v0.1-dev10

Code, judge program and text: Claude (Opus 5.6). 24 December 2026. Core: oorexx_cornerman v0.1-dev36.

Autobuild passed dev9 with the slowest call at 0.87 s of the 1 s allowed. That is little room, so the work went on.

- Outside the core, 60 rules, dev9 and this version in turn, best of seven: fill a hole 0.157 to 0.115 s; release 0.188 to 0.166 s; the first call
  0.033 to 0.021 s; coverage 0.115 to 0.107 s. Taken before the list of endpoint names was added.
- To put a rule, or to list the endpoints, opened every entry that a customer has. Now it reads the same few with 2,000 entries more.
- 300 random rule sets (seeds 1203 and 88001), 13,567 answers: the same as in dev9 to the last character, receipts left out.
- The JSON writer gave the same text as before for 20,000 random strings with control characters.

**Where the time in the core goes.** The same work takes about 1.7 times as long in the core's process as alone, most likely because ooRexx looks through
all living objects when it collects garbage. A call of any plugin tool through `mcpToolCall` costs 32 ms at best and 64 ms on average before the plugin does anything.

---

# Measurements, v0.1-dev9

Code, judge program and text: Claude (Opus 5.6). 24 December 2026. Core: oorexx_cornerman v0.1-dev36.

**Why.** Autobuild refused dev5, dev6 and dev7 for one line, DP28: no call over 60 rules on 10 parameters takes a second. It measured 1.56, 1.46
and 1.24 s. On the machine where the code is written the same calls took 0.74 to 1.06 s, and that was put down to a busy hour. The fault was in
that reading: a limit that passes with nothing to spare fails on the next machine. The limit was not changed.

| In the real core, 60 rules | dev8 | dev9 |
|---|---|---|
| The slowest of the calls that change or check rules | 0.81 to 0.87 s | 0.37 and 0.46 s |
| A gateway call, without TLS | 59 ms | 9.5 ms |

**What it was.** The same 60 rules were read and compiled again for each call, three times to fill one hole; and the search for gaps settled the
same small question again for each box. A first guess, the loop that hears the rules, was wrong: made quicker, it changed nothing that could be measured.

**Same answers.** 300 random rule sets (seeds 77 and 4242), 13,584 answers with changes, branches, releases, rollbacks, holes and reports: the same
to the last character with the shelf, without it, and in dev8. Receipts are left out, because each holds a random number.

**Not covered.** Many customers at once. The time on a node of the grid.

---

# Measurements, v0.1-dev8

Code, judge program and text: Claude (Opus 5.6). 24 December 2026. Core: oorexx_cornerman v0.1-dev36.

- `tests/unit_live.rex`: the plugin asks through the core's own `context~ask`, over TLS, with the core's fixture provider on 127.0.0.1. Seven of
  seven: the HTTP address and MCP, no key or limit set, a chain with a person and two endpoints that ask, a provider that fails, a read-only account.
- One decision with two questions is charged as one decision and two questions sent. A provider that fails: nothing is charged.
- Two endpoints of a chain that put the same words to the same model: the core sends the question once for one request.
- `bin/try.sh` with a made-up key and a closed port: the question goes out, the caller reads why there is no answer, and the key is in no file and no log.

**Not covered.** A model of a vendor: its answers, price and time. A chain that asks and then changes something outside: the core has no carrier yet, so
that is tested with a stand-in only (`tests/unit_ask.rex`).

---

# Measurements, v0.1-dev7

Code, judge program and text: Claude (Opus 5.6). 24 December 2026. Core: oorexx_cornerman v0.1-dev35.

- **Questions to an LLM, with a stand-in for `context~ask`. No model was called.** One question that decides: 2 passes. Four questions in
  one endpoint: 4 passes. A chain of two endpoints with four questions each: 3 passes, 8 questions. Writes in a pass that waits: 0.
- In the core, with the stand-in put into its context class: `rules.call` and `POST /api/decide/` ask, wait and decide; the waiting pass is not charged.
- With the allowance used up, the five receipt and review tools work and the charge stays the same; `rules.call` is refused.
- `bin/try.sh`: a session over MCP and the pasted code run as it is (`tests/test_try.sh`). After quit no key is left in the folder.
- 60 rules in the core, slowest call: 0.87, 0.86 and 0.81 s in three runs. The same machine gave 0.74 s in the morning; dev6 took 1.05 s when
  measured in turn with dev7. The work that one check may do is now 7,000 rules heard (was 9,000), so that a slow hour stays under a second.
  Larger rule sets answer SAMPLED a little earlier.

**Faults found on the way.** Among questions of one kind the first by name was asked, not the one that settles most: an example needed two questions
where one was enough. A chain with two steps that ask ran out of passes and used the assumed answer. A mark that a state was used was written before
the question went out, so the second pass would have refused itself. The code for a number result compared it with an invented value.

**Not covered.** A real model, its price and its time. Load from many programs at once. A node on the internet.

---

# Measurements, v0.1-dev6

Code, judge program and text: Claude (Opus 5.6). 24 December 2026. All over TLS from the real listener of Cornerman v0.1-dev34.

- The snippets for Python, JavaScript, PHP, ooRexx and curl, as `rules.snippet` gives them: yes for yes, no for no, and they stop with a wrong key.
- 200 hostile addresses sent as raw bytes (`tests/roads.py`, seed 24122): 101 redirected, 99 refused, 0 broken out or changed. Addresses that no HTTP request line can hold are left out.
- A gateway call with one rule, with a new TLS connection each time: 97 ms in the middle, 130 ms at the slowest, on this machine.

**Faults found on the way.** The receipt in one header would have made every decision about a person a 500 (the core takes 2,048
characters). A gateway that reads a header which the core does not hand over would have decided as if it were absent. Three tool
descriptions had a digest in place of the word "new" since dev2; bin/manifest.rex looks for that now.

**Not covered.** Load from many programs at once. A node on the internet: this was the loopback address.

---

# Measurements, v0.1-dev5

Code, judge program and text: Claude (Opus 5.6). 23 December 2026.

| What | Seed | Result |
|---|---|---|
| HO06 random rule sets walked from holes to none (`tests/unit_holes.rex 400 9041`) | 9041 | 400 sets, 1,214 holes filled, 0 wrong, 4 sets left to a person because two rules start on the same day |
| M5 hostile addresses again, because RulesGateway.cls has a new method | 880011 | 60,000 calls: 28,890 carried or redirected, 31,110 refused, 0 broken out or changed |
| Damaged processes, data statements, receipts, states and choices (`tests/fuzz_people.rex 1500`) | 1223 | the program never stopped; 4,456 damaged receipts and 591 damaged states or answers, none taken |

- Snippets over HTTP against the real desk (`tests/client_server.py`): Python, JavaScript, PHP and ooRexx each say yes, no, and stop when nobody answers; curl.
- The HTML snippet in Chromium (`tests/browser_decide.mjs`): 9 of 9. This test needs Playwright and is not in integration.json.
- In the core dev33 with OpenSSL, 60 rules: a hole filled in 0.76 to 0.79 s with another program keeping the processor busy; that is the slowest call. A gateway call 42 ms on average.
- Three wrong version numbers of other packages were found on 24 December, made by bulk edits; one had been in the README since dev2. The test named-packages looks for them now.
- HO06 found a fault: a rule that settles two rules without a date had no date itself, and changed nothing. It is dated today now.

**Not covered.** No process has called a real API: the carrier is a stand-in. No route serves the snippets yet. No lawyer has
read the data checks or the notice. No customer has been talked through real rules.

---

# Measurements, v0.1-dev4

Code, judge program and text: Claude (Opus 5.6). 23 December 2026.

| What | Seed | Result |
|---|---|---|
| M5 hostile paths, queries and values (`tests/roads.py`, Python urllib as judge) | 777001 | 60,000 calls: 29,000 carried or redirected, 31,000 refused, 0 broken out or changed |

RulesGateway.cls as measured: SHA-256 455cba001fe315973141453a99a4b4c22de81e2a82b89bd7c49f0dab0151dfa1.
Five faults were planted. The judge saw four; for the fifth (a client setting a name that the target's own
address sets) it had no check, and one was added before the run above. unit_gateway.rex tests that case too.

500 rounds of damaged definitions and calls: the program never stopped, and no call went to another host.

Time of one gateway call with Cornerman's own OpenSSL, 60 rules, 100 calls, the target's time not included:
52 ms on average, 73 ms at the slowest (`tests/time_gateway.rex`). All plugin work runs on one activity, so
that is about 20 calls a second for a node.

One SHA-256 of 1,500 bytes on this machine: 1,085 ms in pure ooRexx, 0.09 ms by OpenSSL through Foreign
Runtime. A gateway call with one rule: 507 ms and 4.4 ms. Up to dev3 the tests of this package, except the one in the
real core, used pure ooRexx, against the circular of 9 December 2026. From dev4 all use Foreign Runtime.

**Not covered.** No call has been carried over a network: the carrier in every test is a stand-in. How a real
target reads an address that is correct but unusual. Response splitting in a real server.

The measurements of dev2 (rules, branches, impact) were not repeated. The classes that they measured changed in
version numbers, and RulesMake.cls, RulesQuestions.cls and RulesBook.cls in lines for the gateway.

---

# Measurements, v0.1-dev2

Code, judge programs and text: Claude (Opus 5.6). 23 December 2026. Frozen code: SHA-256 of
Book, Plain, Questions, Make, Endpoint, Cells, Judge, Check, Decide, Impact, Tests, Table, Fields, Say
(Rules*.cls, in that order) 6b8faaa2515ac1d1b05d457164e2ff2abc809f6fcbe8957a078da5ea1ac46b12.
RulesDesk.cls and RulesReport.cls were changed after the freeze in one thing: in an example, answers to
questions are listed apart from parameters.

| What | Seed | Compared with a separate Python judge | Differences |
|---|---|---|---|
| M3 branches, merges, dates, regions | 90210 | 500 histories, 4,576 steps, 25,700 calls: the answer, the rule and its revision | 0 |
| M4 impact | 90211 | 600 pairs, 2,082,297 requests (669,849 changed), 2,195 examples | 0 |
| M1 again, now with LATEST | 90212, 90213 | 750 rule sets, 2,064,902 requests, 44,478 decisions | 0 |

The judges see faults: seven were planted. Five gave differences and two stopped the program with an error.
For M3, M4 and M1 a cheap digest stood in for SHA-256, for speed; no answer depends on it.
In 63 of the 750 sets of M1 a value is computed and the check said SAMPLED.

Damaged input: 400 rounds through rules, endpoints, notes, releases, calls, tasks, reports and the HTTP
answer. The program never stopped.

In the real core (v0.1-dev31, OpenSSL), 60 rules on 10 parameters: the slowest of all calls 0.67 s
(release); a decision about 4 ms after the rules are read. The check is SAMPLED at that size and the release says so.

DMN kit repeated as a regression check: 28 of 36 and 40 of 98, as in dev1, 0 wrong. The second half is no longer unseen.

**Not covered.** No customer's rules. No real LLM and no real API: a stand-in gave the replies. Questions
in M3 and M4. One author wrote the program and the judges, so a shared misunderstanding would not show.

---

# Measurements of v0.1-dev1

Code: Claude (Opus 5.6). Judge program and this text: Claude (Opus 5.6). 23 December 2026.
All on the frozen code; SHA-256 of the files Rules*.cls together bd9e290f58491464099eeb637227fbc761b08afcb5dc25535a6d417b20263811.
CmRulesSurface.cls was corrected after the freeze (two version methods); no measurement below runs it.

## M1. Random rule sets against a separate judge

`tests/brute.py` decides every request one at a time and shares no code with the
package. Random tables, expressions, scopes, dates, priorities, mandatory rules.

| Run (seed) | Rule sets | Requests against the reported ranges | Decisions | Disagreements |
|---|---|---|---|---|
| plain (414243) | 1,000 | 2,803,584 | 59,136 | 0 |
| with computed values (515253) | 600 | 1,119,650 | 35,442 | 0 |
| first 400 of the plain run, gaps and conflicts searched apart | 400 | 1,015,602 | 23,514 | 0 |

6,809 examples given with gaps and conflicts: each shows what it says.
136 of the 600 computed sets were SAMPLED and said so; their ranges are not in
the count, their examples and decisions are. In the third run conflicts were not
proved for 168 sets, which said so; 7,106 conflicting requests were not reported there.

Does the comparison see faults? Five were planted, one at a time; all five were seen.
It found two real faults during the work: conflicts left out while the answer said PROVED, and
(from an example, after which the sets with computed values were added) a sampled gap written as if it held for every value.

Not covered by M1: Datalog, obligations, COLLECT, SEVEREST with lists, DMN import.
One author wrote both programs, so a shared misunderstanding would not show.

## M2. DMN Technology Compatibility Kit (dmn-tck, Apache 2.0, commit 83608b15)

31 models with decision tables, split by a hash of the folder name before any
was read. Results compared, not only models.

| Half | Models complete | Results right | Wrong answers |
|---|---|---|---|
| development (12) | 9 | 28 of 36 | 0 |
| held, one run after freezing (19) | 9 | 40 of 98 | 0 |

All 18 complete models are simple decision tables: every hit policy tried passed. The rest
use functions, contexts, invocations, lists, times or durations. Those were
named as not supported. This is not DMN conformance.

## Speed (2 cores, ooRexx 5.3)

- One decision, rules read again each time: about 30 ms to read a table of 200 rows or
  60 rules, then 2 to 8 ms to decide. The digest adds seconds without OpenSSL.
- Check of 60 rules on 10 fields: 13,585,151,250 cases, gaps and conflicts
  PROVED in 9 seconds, 13,311 steps.
- 1,500 rounds of damaged input: every one answered, no stop. (Before the last two corrections; the
  package test repeats 60 rounds.)
