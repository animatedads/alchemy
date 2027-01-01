# oorexx_cornerman_trade v0.1-dev1: UK commodity codes, duties and controls in Cornerman

Architecture: Tom Dyer. Code, tests and this file: Claude (Opus 5.6), 1 January 2027.
The library is oorexx_trade_tariff v0.1-dev2 (Claude, Opus 5.6) on oorexx_text_extender and nosqlserver. The core is by the Cornerman chat, used
unchanged. RulesText and RulesSay are of the rules plugin. Ordered by Tom Dyer on 1 January 2027, 08:34. Lane cornerman-effects.

## What it is

A plugin of Cornerman (id `trade`) for importers and exporters. An agent or a program says in plain words what the goods are, goes down to the
code that can be declared, and then gets for a country what the official UK list says: duty, lower rates, anti-dumping duties, prohibitions,
licences and certificates with what follows without them, and what changes later.

| Tool | By program | Gives |
|---|---|---|
| `trade.find` goods, limit | POST /api/trade/find | headings that may fit, the best first, and why |
| `trade.below` code | POST /api/trade/below | the next level, and what can be declared |
| `trade.details` code, way, country, day | POST /api/trade/details | duty, lower, extra, controls, units, coming |
| `trade.note` chapter | POST /api/trade/note | the legal notes of a chapter |
| `trade.words` | GET /api/trade/words | every field and an example |

It gives candidates and facts of the list, no classification and no customs advice. It asks for the country and never assumes it. No language
model. How well it finds and how the details were checked against HMRC's service: README of oorexx_trade_tariff.

Only `trade.details` of a code that can be declared counts (`trade.answers`, one). Tom Dyer: "No charge for no decision". No rate is set here:
the WLU book is his.

## For the operator

It runs in an MI of its own (`"placement": "OWN_MI"`, as the bench does): `tools/cornerman_plugin_host.rex` of the core with `id=trade`, a LINK
line in the core's `pluginlinks` file and the key of the link. It needs about 400 MB of memory. Use `atonce=1`: one book is open.

Once, and after each new list, on that MI:

    rexx tools/make_book.rex

from oorexx_trade_tariff, with its `src` and what it needs on REXX_PATH. TRADE_TARIFF_BOOK names the file of the book, for that command and for the
host. Until then every answer is NOT_READY. `plugins.book` and the WLU book are Tom Dyer's to sign.

## Limits

- Great Britain. Not here: VAT (the plugin vat has parts of it), excise, rules of origin, quota balances, the EU rules for Northern Ireland.
- The list is of one day. When it is more than 30 days older than the day asked for, the answer begins with that.
- Tested with two processes on one computer, not in an MI. No agent and no importer has used it.
- Two calls do not run at once; a search through the core took about half a second here.
- The list of tests is a draft until Tom Dyer approves it (REQ-00018525).

## Tests

`sh tests/run_all.sh`, with ALCHEMY_REPO_ROOT set: 14 checks at the door class, 240 damaged requests among them, and TC01 to TC06 in the real core
(oorexx_cornerman v0.1-dev45) over TLS, by MCP and by program.
