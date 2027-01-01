# oorexx_trade_tariff v0.1-dev2

v0.1-dev2, 1 January 2027: says where the book of a node is (`home`) and whether it is `ready`, and `rexx tools/make_book.rex` makes it. For the
Cornerman plugin trade, which never makes it while a caller waits. Nothing else changed.

What an importer or exporter needs to know about goods, from the UK's own list: which commodity code may fit, and for that code the duty, the
prohibitions, the licences, and what changes soon.

1. Architecture: Tom Dyer.
2. Code and text: Claude (Opus 5.6), 1 January 2027.
3. Used, not changed: oorexx_text_extender v0.1-dev4 and nosqlserver v0.94-dev13.

Ordered by Tom Dyer on 1 January 2027: "Details for importers exporters / Lookup of codes for classification / Use the enhanced text database
features" and "UK has a lovely list / And an awful tool". Lane cornerman-effects.

## Use

    book = .TariffBook~open("/var/lib/me/tariff", "data")      -- made once from data, about 40 s here; later about 1 s
    do x over book~find("electric kettle"); say x["code"] x["title"] x["words"][1]; end
    do c over book~below("8516"); say c~code c~says; end
    m = .TariffMeasures~new(book, "data")
    d = m~details("6109100010", "EXPORT", "RU", "2027-01-01")

`find` gives headings (four digits), the best first, with the words that led there. `how` is WORDS when the list has the words, ALIKE when only
synonyms, a wider word or a likely spelling were found: then look twice. Go down with `below` until `isFinal`.

`details` gives duties, lower (preferences, quotas, suspensions), extra (anti-dumping and the like), controls, units and coming (what starts
after the day asked for). Each says at which code it stands, for which countries, by which law. Conditions: under each letter the certificates,
one of which is enough, and `otherwise`, what follows when there is none. The status NOT_FINAL means that the code cannot be declared yet.

## How well it finds

Goods were written down with their right headings before the search was asked about them (Claude's knowledge; nobody from customs checked them).

| Goods | Right at first place | In the first five |
|---|---|---|
| goods_test3, 50 goods, asked once when the search was finished | 42 | 48 |
| goods_test, 63, asked once before the last changes | 46 | 58 |
| goods_test2, 63, asked once before the last changes | 45 | 53 |
| all four sets, 228, with this version; 178 of them were used to improve it | 190 | 214 |

Many second places are questions that must be asked anyway: knitted or woven, fresh or prepared, household or industrial.

## How right the details are

`tests/judge.py` asks HMRC's own Trade Tariff service, which has another data feed and other code, about random codes and countries, and compares
every duty, quota and control. Last run, 150 questions: 146 the same. Three lacked an old "supplementary unit import" line that the Department's
report leaves out; one was the same duty in another notation. Faults it found, now mended: codes that ended on 31 December, 217 codes and about
1,800 measures that began on 1 January, a country group that had changed, and a steel quota that had ended without its measures saying so.

## Limits

- **It names candidates; it does not classify.** The one who declares answers for the code. HMRC gives a binding ruling (Advance Tariff Ruling).
- The list is of one day, in `data/list.txt`. It changes many times a month. A day before it is refused.
- Great Britain. Goods into or out of Northern Ireland can fall under EU rules; those are not here.
- VAT and excise are not in the list. Whether goods qualify for a preference (rules of origin) and how much of a quota is left are not here.
- A supplementary unit may be missing for some codes. Chapter notes can send goods elsewhere: read `chapterNote` before deciding.
- English only.

## Data

Contains public sector information licensed under the Open Government Licence v3.0.
Tariff: Department for Business and Trade, "Tariffs to trade with the UK from 1 January 2021", v4.0.1697, https://data.api.trade.gov.uk.
Everyday words and chapter notes: HM Revenue and Customs, https://www.trade-tariff.service.gov.uk. `own_words.txt` is ours: add to it.

To take a newer list: fetch the files named in the heads of the tools, then, with `tools` on REXX_PATH, run `build_coming.rex` (day of the report:
the newest start in measures-as-defined.csv), `build_codes.rex` and `build_measures.rex`, and write `data/list.txt`.
