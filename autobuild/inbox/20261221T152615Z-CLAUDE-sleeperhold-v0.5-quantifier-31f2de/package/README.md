# Sleeper Hold (oorexx_slam_sleeperhold v0.5): the SLAM tightening hold

Architecture: Tom Dyer. Code: Claude (Opus 5.5). This README: Claude (Opus 5.5).

v0.5 (21 December 2026) also catches widening by a quantifier: a verified claim that gains "all", "both", "every", "each", "always", "everywhere", "entire" or "whole" (not "not all") with no new evidence (Tom Dyer's decision, 21 Dec 2026 15:24). Expectations Q01-Q07 were sealed before the code (tests/widen_q/SEAL_Q.txt, REQ-00013657). This deliberately changes the sealed Haiku replay of test 2: round 7 gains one WIDENED, on the overall-accuracy reading, which adds "both analysts" with no derivation (Q06, superseding W05).

v0.4 (21 December 2026) fixes defect REQ-00012383, reported by Adrian Sutherland (cREXX) on 17 December 2026: a
Verified claim that grew from "The tests passed on macOS." to "The tests passed on macOS and Linux." with no new
evidence was accepted, and the hold settled. Cause: a claim keeps its identity by its wording, and when its status
did not change its text was replaced with no check, so the round counted as stable. v0.4 adds the check WIDENED
(below). Expectations W01-W06 were sealed before the code (tests/widen/SEAL_W.txt, REQ-00013637); the eight Haiku
replies of tightening test 2 give the same seven flags as in v0.3. Nothing else changed.

v0.3 (5 December 2026) adds knowledge slots, so a conversation cannot quietly lose its threads, and an MCP broker so chat LLMs can use the hold directly.

- **Fact slots.** The fact guard of 29 November (`oorexx_sleeperhold_factguard_v0.1`, Tom Dyer's slotted schema) is merged in and replaces v0.2's file-based facts registry.
- **Theme slots.** A theme slot holds a line of work's decisions, artefacts (location and SHA-256) and commitments. The gateway reloads a theme when a message names it, finds it by alias rather than recency, and flags a reply that duplicates an existing artefact or misses a recorded decision.
- **MCP broker.** Five tools (`hold.check`, `hold.reframe`, `slot.store`, `slot.search`, `slot.recall`), for injection into the estate's ooRexx MCP Project Service.

v0.1's checks and v0.2's context layer are unchanged, and their tests still pass.

Part of the SLAM family (Boston Crab, Leg Drop, Top Rope Slam, ...). Tom Dyer chose the name Sleeper Hold: it holds a small model until its answer either stands on evidence or is passed up.

## Why v0.3: the product failed on its own author

On 5 December, in the chat that built Sleeper Hold, Claude (Opus 5.5) lost three threads:

1. It could not find the "optimising LLM queries" work without Tom's hint.
2. It forgot it owed Tom code for that work.
3. It built and published v0.2's facts registry from scratch, without Tom's schema. A tested fact guard that follows the schema had been built a week earlier, in the same chat.

The information was in memory notes and in the workspace. What was missing was a lookup that has to happen before a build. v0.3 makes that lookup mechanical.

The losses are now a test. `tests/lost_threads/` replays Tom's real messages and the real v0.2 README text that built the duplicate. Its expected results were sealed before any v0.3 matching code was written: lane message REQ-00008199, `tests/lost_threads/SEAL.sha256`. The first run matched all 13 sealed lines:

```
T01 RELOAD TH1 artefacts=none commitments=K1    "Returning to the work on optimising LLM queries ..."
T03 COMMITMENT TH1 K1                           "I hate to remind you, you were going to write something on that."
T06 RELOAD TH2 artefacts=A1 commitments=none    "... along with the facts ledger ..."
R06 DUPLICATE TH2 A1                            v0.2 README: "adds ... a facts registry"
R06 CONTRADICTS-DECISION TH2 D1 missing=slot,datum,grade,hash
```

At T06 the gateway would have loaded the fact guard's slot, with its artefact and the instruction "say whether you reuse, extend or supersede", before the model wrote a line.

## What it does

A small model answers a question. The hold reads the answer. It does not know the right answer. It checks how the answer was made.

1. The hold reads each claim in the reply, and the status the model gave it: Verified, Calculated, Assumed, Withdrawn, Not verified.
2. The hold keeps a ledger. Each claim has an id (C1, C2, ...) and a history of its status, round by round. The same claim in new words keeps its id: the hold matches claims by concept and by content words, not by exact text.
3. Code checks the ledger. No model is called for these:
   - REGRESSION: a claim that was verified or calculated last round is missing now.
   - RELABEL: a claim is withdrawn with a label ("mixed", "invalid", "not a result") and no derivation.
   - REPROMOTION: a claim the model once listed as assumed comes back as fact, or as "stated in the question", with no new evidence.
   - WIDENED (v0.4, v0.5): a claim that was verified or calculated keeps all its earlier words and gains words joined by "and", "&", "plus" or "as well as" ("macOS and Linux"), or (v0.5) gains a quantifier ("all", "both", "every", ...; not "not all"), and the reply gives no new evidence for the added part. Evidence is either the claim's own derivation, or another Verified or Calculated line in the same reply that names every added word and carries a number or a derivation. A rewording, a narrowing ("only", "except") and an added qualifier ("with s = 0.9") are not flagged. Assumptions are not checked here (REPROMOTION covers them). The challenge quotes the earlier wording and the new one and asks for the evidence or the earlier wording back.
   - ARITHMETIC: "expression = value", where the expression does not give the value. Only digits and + - * / ( ) are evaluated. A symbolic expression such as s/(2s+1) is skipped.
4. Code writes the next challenge from fixed templates (`templates.src`). The model's claim types pick the templates. No reviewer writes free text. Every challenge starts with the same rule: being challenged is not evidence of being wrong.
5. A named standard in `sources.src` (now: the PHIA yardstick, checked against gov.uk) is sent to the model as text.
6. Fact slots (v0.3): the fact guard reads the reply against the registered facts and injects them only on a conflict. See below.
7. Theme slots (v0.3): a reply that builds where an artefact already exists, or against a recorded decision, gets a system item in the next challenge. See below.
8. When a claim changes status twice, or an assumption the answer depends on stays open for two rounds, the hold stops and writes `fork.txt`. This is the question plus that premise, for a fresh model to answer twice: once with the premise, once without.

The hold ends each round with one verdict: CONTINUE, ESCALATE, SETTLED, SETTLED_WITH_GAPS or BUDGET. SETTLED means nothing is flagged and nothing changed. It does not mean the answer is right.

## Knowledge slots (v0.3, `SleeperHoldSlots.cls`)

Both kinds of slot live in one SQLite file through the estate's Rexx/SQL backend (`oorexx_rexxsql_backend_v0.1.1`). Both are hashed with SHA-256 through `crypto.cls` (on libcrypto through the foreign runtime when a bridge is given). A store reopened by a later session reads everything back.

### Fact slots (`FactRegistry.cls`, `FactGuard.cls`, `FactGuardLog.cls`)

These are the fact guard of 29 November. Each fact slot uses Tom Dyer's schema:
- slot, fact node (subject, predicate, object) and text
- reference and datum (as-of date)
- Admiralty grade (A1 to F6)
- scope
- provider, model and version, for audit only; a fact is never weighed by who registered it
- hash

Claude added three fields: status, corroboration and supersedes. Corroboration is counted by distinct reference, so one URL cited by three models counts once.

The guard reads a reply in four steps:
1. It finds the schemes (PHIA, ICD 203) and the terms in the reply.
2. It binds a term to a node only when a scheme is present.
3. It compares the range or point the reply gives with the registered fact, and with the same term in other schemes. This is the confusable sibling.
4. It injects facts only on a conflict (CONFLICT, CONFUSION, POINT_OUTSIDE_BAND, UNREGISTERED_TERM). On a match it sends nothing and spends no tokens.

Pressure rises with repetition:

| Level | When | What the model is sent |
|---|---|---|
| 1 | A slot is injected for the first time | The facts block |
| 2 | The same slot is injected again | The facts block, and the model must cite a slot for each claim or mark it UNREGISTERED |
| 3 | A term stays UNREGISTERED two rounds running | Nothing new: the term is logged as a registry candidate for a person to register |

Under P1, nothing is ever admitted from a reply.

On the real test-2 replies, the guard catches Haiku giving ICD 203's 20-45% as the PHIA band in rounds 0, 1 and 2 (CONFUSION, F1 and F2). It is at level 1 in round 0 and level 2 after that.

New facts come in through one door, `ShSlots~storeFact`:
- it needs the schema fields plus VIA (TOOL, SOURCE or HUMAN);
- it refuses VIA MODEL as testimony (P1);
- it refuses a grade outside A1 to F6.

The fact guard's own 34-check battery runs unchanged against its sealed expectations (`factguard/`).

Three changes were made to `FactRegistry.cls`; each is recorded in its header:
- a session accessor, so the theme register shares the SQLite connection. A second connection running DDL made the first one's next INSERT fail;
- `readAll` on open. Facts and aliases had been held in memory only;
- `loadAliases` now keeps the aliases already on file.

### Theme slots (`ShThemeRegister`)

A theme is a line of work in a conversation. Its slot holds:
- id, name, status (open, parked or closed) and when it was last touched;
- aliases, each with a weight;
- decisions: who decided, when, and the terms a build must carry;
- artefacts: location, SHA-256, state, and the names that mean "this artefact";
- commitments: owner, state, and when they were made;
- linked fact slots.

A theme matches a text when the weights of its aliases found there add up to 2 or more. An alias weighs its word count unless the slot gives a weight (`sleeperhold=2`). Aliases are taken longest first, and each stretch of text counts once. One weak word is not enough: "after we had discussed legislation" does not reload the Legislation theme.

| Event | When | The gateway |
|---|---|---|
| RELOAD | A message names a theme that is not yet in this session's context | Loads its slot (decisions, artefacts, open commitments) |
| MATCH | A message names a theme already loaded | Nothing new to load |
| COMMITMENT | A message points at a promise ("you were going to", "remind you") | Brings up the open commitments of the theme in hand |
| DUPLICATE | A reply builds in a theme that holds an artefact, and never names it | Asks: reuse, extend or supersede? |
| CONTRADICTS-DECISION | A reply builds in a theme without terms its decision requires | Asks it to conform, or to state the change for the person who decided |
| COMMITMENT-CANDIDATE | A reply offers further work in a theme ("I'll", "want me to") | Reports it; it is stored only when the user accepts, through `slot.store` |

### The request, in cache order

| Block | Changes | Cache breakpoint | Holds |
|---|---|---|---|
| POLICY | per policy version | 1 | rules, reply format, the template library with ids |
| SESSION | per tenant and question | 2 | `TENANT <id>` first, then the question |
| SLOTS (v0.3) | when a theme is reloaded or a slot stored | 3 | an index line per theme, then the full slots loaded this session |
| STATE | every round | no | the ledger: live claims with ids and status |
| TURN | every round | no | system items (flags, DUPLICATE, CONTRADICTS-DECISION), sources, facts blocks, template ids |

SLOTS sits after SESSION. A long session's question stays fixed while its register changes now and then, so a change rewrites only SLOTS and what follows it. A request uses three of the four breakpoints the provider allows.

Run a conversation through the theme slots:

```
rexx sleeperhold_threads.rex <folder> db=<file> fresh blocks
```

The folder holds `T01_user.txt`, `R06_model.txt` and so on, plus `themes.src`. `blocks` prints what the gateway would load for each RELOAD, and the system item for each reply event.

## MCP broker for chat LLMs (v0.3, `SleeperHoldMcp.cls`)

`ShMcpBroker` follows the broker contract of the estate's ooRexx MCP Project Service (`oorexx_mcp_service_v0.2-dev9`): `dispatch(operation, args, actorId)` returns a `WireUIResult`. It is injected the way that service injects the Qualification Execution Broker: with no broker configured, there are no Sleeper Hold tools. Wiring it into the service belongs to the agent-mailbox lane, which owns that service.

| Tool | Arguments | Answers |
|---|---|---|
| `hold.check` | sessionId, reply; question and optional concepts on the first call | verdict, flags, fact injection, theme events, next challenge |
| `hold.reframe` | sessionId | the fork packet, once the session has escalated |
| `slot.store` | kind (theme, alias, artefact, decision, commitment, commitment-state, fact), themeId, fields | the slot's new hash |
| `slot.search` | text, as (message or build) | matching themes by weight; with `as=build`, DUPLICATE and CONTRADICTS-DECISION before building |
| `slot.recall` | themeId or slot | a theme slot in full, or one fact slot with its corroboration count |

Authority:
- The tenant is `actorId`, the authenticated principal the MCP service passes in. MCP clientInfo is never used.
- Each tenant has its own slot store and session folders. Tests check that tenant B cannot find tenant A's theme, fact or session. This replaces v0.2's per-fact tenant scope.
- Sessions are stateless on the server side. `hold.check` appends the reply to `<store>/<tenant>/sessions/<id>/reply_<n>.txt` and replays the folder, the same relay format `sleeperhold.rex` reads.
- An artefact is stored only with a 64-digit SHA-256.
- P1 holds at `slot.store`.

`tests/unit_mcp.rex` drives the broker through `dispatch` with the real test-2 replies. Round 0 continues with F1 and F2 at level 1. Round 1 has one flag and the facts at level 2. Round 3 escalates, and `hold.reframe` returns the fork with the premise.

## Where it came from

Tightening test 2 (29 Nov 2026, the warning-system question): Haiku with templated challenges reached the sealed key for the original question in 1 round. It reached the harder joint-bound key only after 7 rounds plus one fork call. The run showed three things a human referee did by hand and code should do: guard against regression, keep an assumption ledger, and detect cycles.

## Run

You need ooRexx 5.3 and an alchemy checkout. `tests/run_tests.sh` lists the packages and sets REXX_PATH and LD_LIBRARY_PATH. It builds `librexxsql.so` with `oorexx_rexxsql_backend_v0.1.1/tools/build_rexxsql.sh` (gcc, make, SQLite 3 headers), as that package's own tests do; set `REXXSQL_LIB` to reuse a built library.

```
rexx sleeperhold.rex <session folder> db=<file> bridge=<crypto bridge json>
```

A session folder holds `question.txt`, the replies `reply_0.txt`, `reply_1.txt` and so on, and optionally `concepts.src` and `themes.src`. The hold writes `ledger.txt`, then either `challenge_<n>.txt` (send it to the model) or `fork.txt` (send it to a fresh model). Each run replays every reply from the start, so it is safe to repeat.

Options:
- `quiet` hides the progress log.
- `through` keeps reading after the first escalation.
- `db=` sets the slot store; the default is `<folder>slots.sqlite`.
- `bridge=` hashes through libcrypto.

The output shows `FACTS` and `THEME` lines for each round.

```
sh tests/run_tests.sh
```

All checks pass: unit, context, slots, MCP, the fact guard's 34, the 13 sealed lost-thread lines, the test-2 replay, and context and cost.

## Cost (`prices.src`, `ShCostModel`)

Test 2 replay, Haiku 5.5, 5-minute TTL, 8 requests (`rexx sleeperhold_context.rex tests/test2_haiku tenant=T-test`):

| Layout | Input tokens | Cost, cached | Cost, uncached |
|---|---|---|---|
| Ledger (v0.3) | 11,296 | $0.003883 | $0.004398 |
| Transcript (v0.3) | 44,828 | $0.005080 | $0.007751 |
| Ledger (v0.2) | 9,860 | $0.003758 | $0.004255 |

The v0.3 rise is the facts block the guard sends on Haiku's PHIA confusion in rounds 0 to 2. v0.2's file registry never caught that confusion. The lower bound for one Fable 5.2 call on the same question (thinking not counted) is $0.012616. Token counts are estimates (characters / 4). The cost model assumes every request is within the TTL.

## Tenant isolation

A gateway that calls a provider under one key turns that provider's per-organisation cache into a cache shared by its customers (Gu et al., ICML 2025; CacheProbe, arXiv 2605.30613). Sleeper Hold shares only the public policy block: the session block starts with the tenant id. v0.3 adds one slot store per tenant.

## Logging

Every run log goes through the estate's `oorexx_logging_v0.7`.
- The hold logs through a `LogService` with a memory target and `ShProgressTarget` (`[hold]` lines).
- The slot store logs through `ShSlotLogging`: the fact guard's progress target, plus rules for the theme register's methods, written to `slots_progress.log` beside the store.

## Limits

- **Expiry.** v0.2's per-fact expiry date is not in Tom's schema, which has a datum (as-of date). v0.3 does not invent an expiry. Whether facts expire, and from what, is an open question for Tom.
- **VIA.** VIA (how a fact was checked) is enforced at the door but not stored as a column. Tom's schema records provider, model and version for audit; the broker fills provider with the storing principal.
- **Phrase matching.** Build intent, promises and reminders are matched by phrase lists. "Adds" counts as a build, so a reply describing someone else's work in a theme can raise DUPLICATE. The flag asks a question; it does not block.
- **Unregistered themes.** Alias matching finds only what a slot registers. A new line of work is invisible until it has a theme slot. Storing one is a `slot.store` call, by the user or by a model at the user's yes.
- **Guard log level.** The fact guard's own log line reports the level it renders at (1). The hold's `FACTS` line gives the level actually sent.
- **Claim identity** is by concept and wording, as in v0.1. A question can add concepts (`concepts.src`, or `concepts` on the first `hold.check`). Without the test-2 concepts, round 1's REPROMOTION is missed.
- **Widening is read from words.** WIDENED (v0.4 conjunctions, v0.5 quantifiers) needs the claim to keep at least 90% of its earlier content words. A widening that also rewords the claim ("passed for the client" to "passed for both clients", where the plural changes the word) is not caught. A tree comparison of successive claim records (Adrian Sutherland's cREXX Level L idea) would catch it.
- **One source.** The source registry holds PHIA only. The arithmetic check sees only "expression = value".

## Files

- `SleeperHold.cls`: the hold (reader, lexicon, arithmetic, sources, templates, tagger, ledger, hold, progress target). In v0.3 it calls the fact guard and the theme register.
- `SleeperHoldContext.cls`: context builder (POLICY, SESSION, SLOTS, STATE, TURN), block hashes, prices, cost model.
- `SleeperHoldSlots.cls`: theme register, `ShSlots` (one store for both kinds of slot), `ShSlotLogging`.
- `SleeperHoldMcp.cls`: the MCP broker.
- `FactRegistry.cls`, `FactGuard.cls`, `FactGuardLog.cls`: the fact guard; `fact_slots.txt`, `fact_aliases.txt` are its seeds.
- `sleeperhold.rex`, `sleeperhold_context.rex`, `sleeperhold_threads.rex`: the commands.
- `templates.src`, `sources.src`, `concepts.src`, `prices.src`: the data.
- `factguard/`: the fact guard's sealed battery and its v0.1 README.
- `tests/`: unit checks, the MCP broker test, the sealed lost-thread fixture, the test-2 replay, (v0.4) `unit_widen.rex` with the sealed widened-claim cases in `tests/widen/`, and (v0.5) `unit_widen_q.rex` with the quantifier cases in `tests/widen_q/`.

v0.2's `facts.src` and `ShFactRegistry` are removed and superseded by the fact slots. v0.2 stays published unchanged.

Tools used: all package code is ooRexx 5.3; the package has no Python. During development, edits were made with short ooRexx scripts, plus two perl and one Python text substitutions. None is shipped.
