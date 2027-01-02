# oorexx_trade_tariff v0.1-dev7

v0.1-dev7, 2 January 2027: product rules of origin for the EU's schemes, as they hold for Northern Ireland. Ordered by Tom Dyer, 09:50: "Use the key to get the northern
Ireland rules". It also repairs a fault of dev4 to dev6: for New Zealand, Brazil, the United States, Armenia, Greenland and others the
library had no scheme with the EU although the tariff list has lower rates, and the plugin then said that origin gives nothing.

v0.1-dev6, 2 January 2027: product rules of origin for every UK scheme. Tom Dyer gave the access, 1 January, 21:15.

v0.1-dev5, 1 January 2027: Australia. Ordered by Tom Dyer, 19:53: "See about Australia as well."

v0.1-dev4, 1 January 2027: rules of origin (Tom Dyer, 13:12: "continue", to that proposal); books made in about 20 s here in place of 35; codes and
duties without a book; a short suite for Autobuild. dev3 was never on main: its tests needed more than the 600 seconds they had, because Autobuild is six to
seven times slower than the computer where they were written.

v0.1-dev3, 1 January 2027: the EU and the US beside the UK. Ordered by Tom Dyer, 1 January 2027, 11:43: "ok, extend to eu codes and then us codes".
dev2 had added `home`, `ready` and tools/make_book.rex.

What an importer or exporter needs to know about goods, from the official lists of the UK, the EU, the US and Australia: which commodity code may fit, and for that code the duty, the
prohibitions, the licences, and what changes soon.

1. Architecture: Tom Dyer.
2. Code and text: Claude (Opus 5.6), 1 January 2027.
3. Used, not changed: oorexx_text_extender v0.1-dev4 and nosqlserver v0.94-dev13.

Ordered by Tom Dyer on 1 January 2027: "Details for importers exporters / Lookup of codes for classification / Use the enhanced text database
features" and "UK has a lovely list / And an awful tool". Lane cornerman-effects.

## Use

    book = .TariffBook~open("/var/lib/me/tariff", "data")      -- made once from data, about 20 s here; later about 3 s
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

    book = .TariffBook~ofPlace("EU")           -- UK, EU, US or AU; `rexx tools/make_book.rex` makes all four, about 80 s here
    book = .TariffBook~ofPlace("EU", .false)   -- the codes only: no file is needed or made, and find is refused
    m = .TariffMeasures~new(book)

The first six digits of a code are the same in all four (Harmonized System), the rest is not. One process can hold all four: 763 MB at its highest.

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

## Australia

Imports only. Source: the Working Tariff of the Australian Border Force, 96 chapters with notes and the schedules of 18 trade agreements, read on 1 January 2027.

- A code is eight digits and a statistical code of two. Where there is one statistical code only, 0409.00.00 and 0409.00.00.25 are the same line.
- `duties` is the general rate on the day asked for. `lower` has a line for every class of countries and every agreement in force for the country, with its rate
  on that day; the steps that follow stand under `coming`. The rate under an agreement is Free where its schedule does not name the code.
- Goods of Russia and Belarus: 35% on top until 24 October 2027, under `extra`. Goods of Ukraine: Free, with exceptions, until 3 July 2028.
- Code 6815.99.00 has no rate on the page of the Border Force. The answer says so.
- Myanmar (RCEP) and Nauru (PACER Plus) have signed but the agreements were not in force for them on the Border Force's pages.
- Not here: GST, dumping duties, tariff concession orders, by-law items of Schedule 4, permits, prohibited imports, biosecurity, export codes (AHECC).

`tests/judge_au.py` reads the same pages with other code. Of 1,500 random codes and countries 1,479 could be compared and all agreed. Both programs had then the same
mistake of reading: Hong Kong, Korea, Singapore and Taiwan stand in two lists, and both gave two rates where the DCT rate comes before the DCS rate. A test
with a rate worked out by hand found it. After the repair 1,487 of 1,487 agreed for 1 January 2027, and 496 of 496 for 1 January 2028. No other source was compared.

Goods asked once in Australian words: of 50, the right heading was first for 20 and in the first five for 23. Then Australian words were added (data/au/own_words.txt),
and of 40 new goods 25 were first and 29 in the first five. With words added for those as well: 38 and 45 of 50, 26 and 33 of 40.

## Rules of origin

    o = .TariffOrigin~new
    s = o~schemes("UK", "FR")           -- each: scheme, title, countries, oneSided, proofs, links, document, rulesHere
    r = o~rules(s[1], "870380")         -- .nil: not in this version; empty: the source has none; else sets: range, part, rules

A lower duty for a country holds only when the goods originate there and the proof is given. Here are all 43 schemes of the UK with their proofs and their product
rules, and those of the EU, without proofs. A scheme's rules are read
when somebody asks for that scheme (data/origin/SCHEME.tsv). Source: HMRC's Trade Tariff API for registered users, read on 1 and 2 January 2027.

In a set one rule is enough. `ended` has alternatives whose last day has passed: the source still lists them beside the rules in force. So far: electric vehicles
and batteries with the EU (the source says 31 December 2023; they were extended and ended on 31 December 2026), batteries with Turkey (31 December 2026), and heading
8401 with Albania, Tunisia and Ukraine (2005). A last day that cannot be read stops the build. A rule can have `notes`. `notes(scheme, code)` of the class names later
decisions, by hand, in data/origin_notes.tsv: one so far, Decision 2/2026 of the UK-EU Partnership Council. Others may be missing. Nothing here says that goods qualify.

The API answers for one six-digit code. The harvest asks the first and the last code of each heading, and all of them where these differ or a rule is for less than
the heading. That missed special rules inside some headings (1 wrong of 4,300). So headings with "ex" rules were then asked in full for 17 schemes, and the 25 headings
where that showed a difference for all. `tests/judge_origin.py` compares ranges, parts and every word with the API: with new random codes 110 of 110 for each of the
43 schemes, codes that had not been fetched where there were enough of them. A special rule inside a heading can still be missing in a scheme that was not asked in full.

To renew: a key from https://hub.trade-tariff.service.gov.uk in a curl configuration file, its name in TRADE_TARIFF_KEY; origin_api.py says how. Never put it in a package.
harvest_origin.py, origin_json.py, build_origin.rex. About 130,000 requests, four hours at 600 a minute; the limit is 750.

### The EU's side

`rulesFrom` says whose text a list is. tools/origin_by_hand.tsv decides it for each scheme, with the countries and, where there is no list here, why.

| Source | Schemes |
| --- | --- |
| Official Journal L 2024/390, revised pan-Euro-Mediterranean rules | 17: the Western Balkans, EFTA, Ukraine, Moldova, Georgia, Jordan, Egypt, Morocco, Tunisia, Palestine, the Faroe Islands |
| Annex 22-03 of Regulation 2015/2446, text of 1 November 2026 | the GSP, and Everything But Arms, which has easier rules |
| HMRC's service for Northern Ireland | 18 agreements, and the UK's with the EU |
| none, with the reason | Eastern and Southern Africa (HMRC has none), Chile, Turkey, New Zealand, Mercosur, Armenia, Andorra, San Marino, the United States, Western Sahara, the overseas countries, Ceuta and Melilla, Indonesia |

HMRC's text was not used for the first two rows. For the convention it is the older list (a car 40% foreign materials; the list in force says 45%). For the GSP it mixes up
the two groups of countries and has headings without a rule, all of chapter 61 among them. Where it is used it has holes: nothing for chapters 95 to 97, for most of 94, and
for codes that began in 2022. Then the answer is an empty list, not a rule. It gives no date; an agreement changed since can be wrong here without a sign of it.

Egypt, Morocco, Palestine and Tunisia still send goods under transitional rules that were not compared; data/origin_notes.tsv says so in the answer. Membership of the GSP and
of the UK's DCTS is that of the tariff lists, not HMRC's scheme list: Indonesia, Viet Nam, Algeria and Samoa are out of the GSP, Bhutan is no longer with the
least-developed countries of the DCTS. `linesWithout(place, country)` counts the lower rates of a country that has no scheme here.

tools/oj_list.py reads the two lists of the Official Journal, tests/judge_oj.py reads them again by other code: every heading, every word, and the rows of each of 6,569
codes are the same. HMRC's part was compared with its API by tests/judge_origin.py (JUDGE_PLACE=EU), headings, descriptions and words: 300 random codes that had not been fetched
for seven agreements, 110 for the other eleven, which were fetched in full; 3,310 of 3,310 the same. The first harvest, of the first and the last code of each heading, had
missed codes new in 2022 and special rules inside headings, most of them for Korea and Canada. In the seven (Algeria, CARIFORUM, Côte d'Ivoire, Ghana, Kenya, Lebanon, SADC)
one may still be missing.

To renew HMRC's part: harvest_origin_xi.py, harvest_origin_more_xi.py, origin_json_xi.py, build_origin.rex; about 90,000 requests, three hours. Then oj_list.py for the other
two lists, from https://publications.europa.eu/resource/celex/22024D0390 and the newest 02015R2446 there.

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
- VAT and excise are not in the list. Whether goods qualify for a preference and how much of a quota is left are not here.
- A supplementary unit may be missing for some codes. Chapter notes can send goods elsewhere: read `chapterNote` before deciding.
- English only.

## Tests

`rexx tests/test_tariff.rex`, about 12 s here, is for Autobuild: a book of six chapters, the whole lists without books. `rexx tests/test_tariff.rex whole`, three minutes
here, also makes the four whole books and counts how often the right heading is found; it was run before this version was sent, and all passed.

## Data

UK, and everyday words and chapter notes for all: contains public sector information licensed under the Open Government Licence v3.0. Department for
Business and Trade, "Tariffs to trade with the UK from 1 January 2021", v4.0.1697, https://data.api.trade.gov.uk. HM Revenue and Customs,
https://www.trade-tariff.service.gov.uk.
EU: European Commission, TARIC data, https://circabc.europa.eu (Taric and Quota Data & Information), put into another form here. Only the electronic
Official Journal is authentic.
AU: Australian Government Department of Home Affairs (Australian Border Force), Working Tariff, https://www.abf.gov.au, Creative Commons Attribution 3.0 Australia;
changed in form: tables made into lists, capitals made small, rates worked out by day and country.
US: United States International Trade Commission, Harmonized Tariff Schedule, 2027 Basic Edition, https://hts.usitc.gov, public domain.
`own_words.txt` in each folder is ours: add to it.

To take a newer list: fetch the files named in the heads of the tools, then, with `tools` on REXX_PATH:

    UK: build_coming.rex, build_codes.rex, build_measures.rex     EU: xl2tsv.py, build_eu.rex     US: build_us.rex     AU: fetch_au.sh, htm2tsv.py, build_au.rex

Origin: see above. Then
write `list.txt`, run tests/judge.py (UK, EU) or tests/judge_us.py, and make the books again. xl2tsv.py is Python because it reads .xlsx; it runs only
where the lists are made, never where they are used.
