# oorexx_trade_tariff v0.1-dev3

v0.1-dev3, 1 January 2027: the EU and the US beside the UK. Ordered by Tom Dyer, 1 January 2027, 11:43: "ok, extend to eu codes and then us codes".
dev2 had added `home`, `ready` and tools/make_book.rex.

What an importer or exporter needs to know about goods, from the official lists of the UK, the EU and the US: which commodity code may fit, and for that code the duty, the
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

## Three places

    book = .TariffBook~ofPlace("EU")           -- UK, EU or US; `rexx tools/make_book.rex` makes all three, about 90 s here
    m = .TariffMeasures~new(book)

The first six digits of a code are the same in all three (Harmonized System), the rest is not. One process can hold all three: about 560 MB.

| | UK | EU | US |
|---|---|---|---|
| List | v4.0.1697, Department for Business and Trade | TARIC files of December 2026, European Commission, with the codes of 1 January 2027 from HMRC for Northern Ireland | 2027HTSBasic, USITC |
| Codes, lines | 26,021 and 90,543 | 25,940 and 164,590 | 32,651 and 162,385 |
| Export | yes | yes | no: Schedule B and the export control lists are not here |
| Controls, licences | yes | yes | no: they are not in the US schedule |
| Chapter notes | yes | yes | no |
| Right heading first / in the first five, of 50 goods asked once | 42 / 48 | 42 / 46 | 30 / 41; with American words added afterwards 32 / 46 |
| Checked | 146 of 150 the same as HMRC's service | 289 of 300 the same as HMRC's service for Northern Ireland | rates of 1,500 random codes read from the schedule in a second way: all the same |

**EU.** Of the 11 that differ 4 are the same duty in other words; the others changed after the files of December were made, among them prices of fruit
that change daily, and one control on steel from Russia. 36 more had an EU quota that HMRC does not list for Northern Ireland; the Commission's file has it, and so has this. The
50% duty on steel outside the quotas is from HMRC's service, because a regulation of 17 December 2026 gave the quotas out anew from 1 January. The
quotas themselves are still those of December and say so in a footnote. Take the January files when the Commission has put them up.

**US. The normal duty is not all that is paid.** `toCheck` has the lines of chapter 99 that the schedule names at a code, or that name the country
(types 695, 696). They are not added up: what each is for stands in the U.S. notes, which are not data. Lines for goods, such as steel, aluminum and
cars, are often named nowhere at the code. 9903.01 to 9903.03 are left out: they are still printed, but no longer collected since 24 February and
24 July 2026. Cuba, North Korea, Russia and Belarus have the duty of column 2. Programmes for many countries are named with their general note.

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
- For the UK: Great Britain. Goods into or out of Northern Ireland can fall under EU rules.
- VAT and excise are not in the list. Whether goods qualify for a preference (rules of origin) and how much of a quota is left are not here.
- A supplementary unit may be missing for some codes. Chapter notes can send goods elsewhere: read `chapterNote` before deciding.
- English only.

## Data

UK, and everyday words and chapter notes for all: contains public sector information licensed under the Open Government Licence v3.0. Department for
Business and Trade, "Tariffs to trade with the UK from 1 January 2021", v4.0.1697, https://data.api.trade.gov.uk. HM Revenue and Customs,
https://www.trade-tariff.service.gov.uk.
EU: European Commission, TARIC data, https://circabc.europa.eu (Taric and Quota Data & Information), put into another form here. Only the electronic
Official Journal is authentic.
US: United States International Trade Commission, Harmonized Tariff Schedule, 2027 Basic Edition, https://hts.usitc.gov, public domain.
`own_words.txt` in each folder is ours: add to it.

To take a newer list: fetch the files named in the heads of the tools, then, with `tools` on REXX_PATH:

    UK: build_coming.rex, build_codes.rex, build_measures.rex     EU: xl2tsv.py, build_eu.rex     US: build_us.rex

write `list.txt`, run tests/judge.py (UK, EU) or tests/judge_us.py, and make the books again. xl2tsv.py is Python because it reads .xlsx; it runs only
where the lists are made, never where they are used.
