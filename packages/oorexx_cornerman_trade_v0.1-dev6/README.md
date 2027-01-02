# oorexx_cornerman_trade v0.1-dev6: commodity codes, duties, controls and rules of origin of the UK, the EU, the US and Australia in Cornerman

v0.1-dev6, 2 January 2027: product rules of origin for the EU's schemes, as for Northern Ireland. Ordered by Tom Dyer, 09:50. In dev3 to dev5 `trade.origin` said NO_SCHEME, and that
origin gives nothing, for countries with lower rates in the EU, such as New Zealand, Brazil and the United States. That was wrong and is repaired: NO_SCHEME now needs a
tariff list without a lower rate as well; otherwise the answer is SCHEME_NOT_HERE.
v0.1-dev5, 2 January 2027: product rules of origin for all 43 UK schemes. Tom Dyer gave the access, 1 January, 21:15.
MANIFEST.sha256 agrees with the files again; in dev3 and dev4 it was that of an older version.
v0.1-dev4, 1 January 2027: `place` may be AU. Ordered by Tom Dyer, 19:53: "See about Australia as well."
v0.1-dev3, 1 January 2027: `trade.origin` (Tom Dyer, 13:12: "continue", to that proposal). Without a book all but `trade.find` now work. dev2 was never on main: the
library it needs was not there.
v0.1-dev2, 1 January 2027: every question may say `place`, UK, EU or US; UK when it is left out. Ordered by Tom Dyer, 11:43.

Architecture: Tom Dyer. Code, tests and this file: Claude (Opus 5.6), 1 January 2027.
The library is oorexx_trade_tariff v0.1-dev7 (Claude, Opus 5.6) on oorexx_text_extender and nosqlserver. The core is by the Cornerman chat, used
unchanged. RulesText and RulesSay are of the rules plugin. Ordered by Tom Dyer on 1 January 2027, 08:34. Lane cornerman-effects.

## What it is

A plugin of Cornerman (id `trade`) for importers and exporters. An agent or a program says in plain words what the goods are, goes down to the
code that can be declared, and then gets for a country what the official list says: duty, lower rates, anti-dumping duties, prohibitions,
licences and certificates with what follows without them, and what changes later.

| Tool | By program | Gives |
|---|---|---|
| `trade.find` goods, limit | POST /api/trade/find | headings that may fit, the best first, and why |
| `trade.below` code | POST /api/trade/below | the next level, and what can be declared |
| `trade.details` code, way, country, day | POST /api/trade/details | duty, lower, extra, controls, units, coming |
| `trade.note` chapter | POST /api/trade/note | the legal notes of a chapter |
| `trade.origin` country, code | POST /api/trade/origin | the schemes of preference, their proofs, and the product rule where it is here |
| `trade.words` | GET /api/trade/words | every field and an example |

**Australia:** imports only, with the rate of every agreement in force for the country and its later steps. Read `warning`: GST, dumping duty, permits and biosecurity
are not here.

**US:** imports only. `normalDuty` is not all that is paid: read `warning`. `toCheck` has lines of chapter 99 that may add to the duty; they are not added
up, because what they are for stands in notes that are not data. **EU:** a country of the Union answers NOT_FOREIGN.

It gives candidates and facts of the list, no classification and no customs advice. It asks for the country and never assumes it. No language
model. How well it finds and how the details were checked against HMRC's service: README of oorexx_trade_tariff.

Only `trade.details` of a code that can be declared counts (`trade.answers`, one). Tom Dyer: "No charge for no decision". No rate is set here:
the WLU book is his.

## For the operator

It runs in an MI of its own (`"placement": "OWN_MI"`, as the bench does): `tools/cornerman_plugin_host.rex` of the core with `id=trade`, a LINK
line in the core's `pluginlinks` file and the key of the link. It needs about 800 MB of memory with all four lists, and about 400 MB with one: `trade.find` for a place whose book is not made
answers NOT_READY. Use `atonce=1`: one book is open.

Once, and after each new list, on that MI:

    rexx tools/make_book.rex            all three, or: rexx tools/make_book.rex UK

from oorexx_trade_tariff, with its `src` and what it needs on REXX_PATH. TRADE_TARIFF_BOOK names the file of the book (with .eu and .us behind it for the others), for that command and for the
host. Until then `trade.find` is NOT_READY; the rest works. `plugins.book` and the WLU book are Tom Dyer's to sign.

## Limits

- Each answer says what its list does not cover. For none: VAT (the plugin vat has parts of it), excise, whether goods qualify by origin, quota balances.
- Product rules of origin are here for every UK scheme and for most of the EU's. Chile, Turkey, New Zealand, Mercosur, Eastern and Southern Africa and some others of the EU, and all of Australia, say RULES_NOT_HERE
  with the reason and an address. `rulesFrom` says whose text a list is; that of 18 EU agreements is HMRC's, without a date, and has holes (NO_RULE_FOUND). `decided` names doubts.
- The list is of one day. When it is more than 30 days older than the day asked for, the answer begins with that.
- Tested with two processes on one computer, not in an MI. No agent and no importer has used it.
- Two calls do not run at once; a search through the core took about half a second here.
- The list of tests is a draft until Tom Dyer approves it (REQ-00018525, REQ-00018579, REQ-00018657, approved by Tom Dyer on 1 January 2027; REQ-00018915 and REQ-00018939, and that this plugin runs in an MI of its own with about 800 MB, approved on 2 January; REQ-00019209 and REQ-00019217, drafts).

## Tests

`sh tests/run_all.sh`, with ALCHEMY_REPO_ROOT set, is for Autobuild: lists cut to seven chapters. `sh tests/run_all.sh whole` uses the whole lists and was run before this
version was sent. Both: 42 checks at the door class, with damaged and random requests (940 in the whole run), and TC01 to TC06 and TE02 in the real core
(oorexx_cornerman v0.1-dev45) over TLS, by MCP and by program.
