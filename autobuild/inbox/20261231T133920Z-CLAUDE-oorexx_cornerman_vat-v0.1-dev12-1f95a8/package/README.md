# oorexx_cornerman_vat v0.1-dev12

v0.1-dev12, 31 December 2026, Claude (Sonnet 5.6): records an approval in tests/expected.txt. No rule and no behaviour changed.

Architecture: Tom Dyer. Design, data and code: Claude (Opus 5.6), 27 December 2026.
Uses oorexx_cornerman_rules v0.1-dev22 (Claude) and oorexx_business_rules v0.1-dev13 (ChatGPT). Neither was changed.
Holds all of oorexx_vat_sale v0.1-dev1, oorexx_cornerman_vat v0.1-dev1 and oorexx_vat_rounding_eu v0.1-dev2 and replaces them. A Cornerman plugin; core v0.1-dev42 or newer.

A seller abroad sells to a customer in the UK. One request in, one answer out: when the sale counts, whose VAT it is, the rate, the amount, the VAT
period and the last day for the return. This is not tax advice. It rests on GOV.UK pages that a tool read in summary; somebody who knows VAT has
to check the table before it is used for real sales.

v0.1-dev9, 28 December 2026: tested with oorexx_cornerman_rules v0.1-dev22 and core v0.1-dev43. No rule, rate or answer changed. The core test of dev6
loaded rules v0.1-dev21; now every test loads dev22.

v0.1-dev10, 29 December 2026: no rule and no rate changed. An answer to a sale now says what it hangs on (`restsOn`: each fact, and who would account for the VAT if it were
otherwise), what followed from the other facts (`taken`) and which fields it does not know (`notKnown`). A missing day is asked for like any other fact. An agent on Claude Haiku 5.5
used to fill in facts that the seller had not given; with dev10 it asks (oorexx_cornerman_vat_trial).

v0.1-dev11, 29 December 2026: six new rules for a digital service bought by a business outside the UK, which was a GAP before. It asks for `customerUKOffice` (bought for an office in the UK with
permanent staff), `usedInUK` (the people who use it are in the UK) and `customerVatNumber`. For a private customer the place of use does not count. The question came from Tom Dyer. Nobody with
knowledge of VAT has checked these rules. When only a part is used in the UK, UK VAT is due on that part, and the plugin does not divide the amount: the note says so.

## The addresses

    POST /api/vat/sale        a sale to the UK from end to end
    POST /api/vat/digital     a digital product with a buyer and a viewer
    POST /api/vat/invoice     work out or check the VAT of an invoice (27 EU states and the UK)
    GET  /api/vat/rules       every rule with its source

JSON in, JSON out, `Authorization: Bearer KEY`. A person makes the key for the plugin `vat` on Cornerman's page for programs; a read-only account is
enough. For agents the same over MCP: `vat.sale`, `vat.digital`, `vat.invoice` and `vat.rules`.

    curl -H "Authorization: Bearer $KEY" -H "Content-Type: application/json" -d @sale.json https://YOUR-CORNERMAN/api/vat/sale

Only DONE counts on the meter `vat.answers`: "No charge for no decision" (Tom Dyer, 29 December 2026). 200: an answer, also NEEDS (facts are missing), GAP and NOT_CHECKED (the rules do not say): look at `status` before you charge anything. 422: something in
the request is wrong, with the reason. 400, 404, 405: not a request. 401: no key. At most 200 lines and 65,536 bytes.

Each answer has the version and digest of the rules, and `checkedBy`: "nobody with knowledge of VAT yet". That line is to be changed only when it is no
longer true. Nothing of a request is stored; the log has the tool and the outcome, never what was sold. The plugin gives one fact for billing, `vat.answers`,
and no price.

To install: this folder in the plugins folder of Cornerman, the packages of the rules plugin and the rule engine on REXX_PATH, and a line in `plugins.book` signed
by Tom Dyer. Nothing is installed.

A changed table: edit `data/`, then

    rexx bin/tables.rex
    rexx bin/manifest.rex

## A sale, step by step

1. **Tax point.** Paid or invoiced before the supply: that day, for that amount. The rest: the day of the supply, or the day of a VAT invoice within 14 days
   after it. It comes first, because it says which day's rules hold.
2. **Who accounts** (`VatWho-SERVICES`, `-GOODS-GB`, `-GOODS-NI` and `-GOODS-EU`): SELLER, CUSTOMER (reverse charge), MARKETPLACE, IMPORT, NO_UK_VAT or SELLER_ABROAD (the VAT of an EU country).
3. **Rate** (`VatRate-GB`): 13 categories. The seller picks the category.
4. **Amount**, by a permitted UK method (`VatRoundingUK`).
5. **Period.** Monthly, quarterly (three groups) or yearly, and the last day: one month and 7 days after the end; yearly two months.

    rexx bin/vat.rex sale FILE.json

    {"sellerInBusiness":true,"supply":"GOODS","deliveredTo":"GB","goodsAt":"ELSEWHERE","exciseOrGift":false,"value":80,"marketplace":false,"customerVatNumber":false,
     "prices":"GROSS","lines":[{"price":45,"category":"STANDARD"},{"price":35,"category":"CHILD_CLOTHES"}],
     "supplied":"2027-01-15","registeredFrom":"2026-06-01","periods":"QUARTERLY","ends":2}

`status`: DONE; NEEDS, with the facts that are missing and matter; GAP, when the sources that were read do not say; INVALID, with the reason.
It also says whether the seller must register and by when: a seller without an establishment in the UK has no threshold.

## A card with a buyer and a viewer

    {"sellerInBusiness":true,"buyerIn":"AU","viewerIn":"GB","buyerIsBusiness":false,"marketplace":false,"turnoverAU":900}

A web page in California sells a digital Christmas card. What counts is where the consumer usually lives, and the consumer is taken to be the one who buys.

- Bought in Australia, opened in the UK: no UK VAT. Australian GST only once the seller reaches A$75,000 in 12 months.
- Bought in the UK, opened in Australia: UK VAT at 20%, from the first card: a seller abroad has no threshold. No Australian GST.

The sources do not speak of gifts, so "the buyer" is a reading, and the answer says so. A buyer in a country without a table: NOT_CHECKED. The same for the sales
taxes of the states of the USA. This holds for a card that delivers itself; one that a person makes and mails by hand is a service of another kind.

## Goods are not cards

For goods it counts where they are delivered (`deliveredTo`), whoever buys them. For services it counts where the buyer belongs or lives (`customerIn`). A child's
booster seat for a car, 40 pounds with VAT, sent from California to Great Britain: 5%, 1.90, and the seller accounts for it, also when an Australian paid. The
same seat sent to Australia: no answer here (GAP), and never UK VAT. In v0.1-dev1 goods asked for the buyer, which was wrong.

## Northern Ireland

For services it is as Great Britain. For goods it keeps the EU rules on movements, so `goodsAt` is GB, NI, EU or ELSEWHERE. Goods delivered to Northern Ireland:

| Goods come from | Consumer | Customer with a UK VAT number |
|---|---|---|
| ELSEWHERE, to 135 pounds | seller, or the marketplace | customer, on his own return |
| ELSEWHERE, above | import | import |
| EU, seller in the EU (`sellerBase` EU) who sends from his own country (`sentFromHome`) | to 8,818 pounds of `distanceSales`, this calendar year and also the one before (`distanceSalesLastYear`): the VAT of the country they leave; above it in either year UK VAT | customer (acquisition, XI number) |
| EU, seller in the EU who sends from another country | above 8,818 pounds UK VAT; below GAP: EU law gives no threshold here, UK law names no such condition | customer |
| EU, seller not in the EU (`sellerBase` OTHER) | the marketplace; without one GAP | customer |
| GB | seller, or the marketplace | seller |
| NI | seller; the marketplace, when the seller is not in the EU | seller |

Two pages disagree with others. GOV.UK's page for sellers from the EU still gives a threshold of 70,000 pounds, which held from January to June 2021; Finance Act 2021 Schedule 18 and HMRC's manual say
8,818, and that is used. For goods in Northern Ireland that a marketplace sells there, one page names the seller and the page for marketplaces names the marketplace. The law decides: section 5B of the VAT Act
1994, by Schedule 9ZC paragraph 1B, makes it the marketplace when the seller is established neither in Northern Ireland nor in the EU.

## From Northern Ireland to the EU

`deliveredTo` EU with `deliveredToCountry`, `goodsAt` NI. For this direction only, the seller may be established in the UK (`sellerBase` NI or GB).

| Customer | Seller established in | Answer |
|---|---|---|
| VAT number of an EU country (`customerEUVatNumber`) | anywhere | CUSTOMER: 0%, with an XI number, the customer's number on the invoice and proof within 3 months |
| Consumer | Northern Ireland, to 8,818 pounds in this year and the last | UK VAT if he is registered (`sellerRegistered`), else none |
| Consumer | Northern Ireland, or Great Britain without a marketplace, above it | SELLER_ABROAD: the VAT of the country of delivery |
| Consumer | Great Britain, through a marketplace | the marketplace |
| Consumer | Great Britain without a marketplace, below it | GAP: HMRC's pages speak of businesses in Northern Ireland only |
| Consumer | the EU or elsewhere | SELLER_ABROAD from the first sale; the marketplace, when it sells for a seller outside the EU |

SELLER_ABROAD gives the country, its currency and its rates, and in `next` the request for `/api/vat/invoice` that works out the amount by that country's
rounding. It is there only when every line is STANDARD: which goods have a lower rate is for that country to say, and nothing was read about it.
The threshold is for sales that leave from the country where the seller is established. EU law says so in words from 1 January 2027 (Directive (EU) 2025/516).

## In business or not, and gold

`sellerInBusiness` comes first. It is true for whoever sells to earn an income, and a side gig is that; it is false for private things of his own and for a pure
hobby. A private seller charges no VAT and does not register. When his goods come from abroad, import VAT is due all the same. The plugin does not decide
whether somebody is in business: HMRC's test is in its manual, VBNB30200 and VBNB30300.

- INVESTMENT_GOLD (bars and coins as in VAT Notice 701/21) is exempt, also when it is imported. A dealer who has opted to tax is not covered.
- GOLD (a gold record, jewellery) is 20%. Sold in the UK for no more, or barely more, than the gold is worth (`goldAtMetalValue`) to a customer with a VAT number,
  the customer accounts for the VAT: the special accounting scheme. `customerVat` is the amount that the invoice names and leaves out of the total. Finished or
  half-made jewellery is not in the scheme. Only the day of the supply is a tax point. Such gold goes on a sale of its own.
- Platinum and silver have neither: STANDARD.

## Rules, not code

Who accounts is 47 rules in `data/uk_sale.txt`, each with its source and dates. From 1 April 2027 an overseas supplier of services has to charge a UK business
that is not registered (Brief 17 of 2026). That is announced and not law yet: the rule is there with its date, and the answer says ANNOUNCED.
The questions and the five answers are meant to serve for any country. Another country is another table: `data/au_digital.txt` is Australia, for
digital products to consumers only.

## Not there yet

- Goods sold from the EU to Northern Ireland by a seller outside the EU without a marketplace; goods from Great Britain to the EU; new cars, boats and aircraft; excise goods and gifts.
- Credit notes, currencies other than the pound, continuous services, schemes (retail, cash accounting, flat rate, payments on account), VAT to reclaim.
- Rates that are only for a time (domestic electricity, energy-saving materials), and every category not in the table.
- Whether a VAT number is valid: ask HMRC's checker first.
- For goods up to 135 pounds from outside the UK the VAT is due at the point of sale: give that day as `supplied`. Which moment that is was not read in the sources.

# The rounding rules

## Why this goes wrong

EU law gives no method. The Court of Justice left it to each state, within fiscal neutrality and proportionality (C-484/06 Ahold,
C-302/07 Wetherspoon). So one program with one way of rounding is wrong somewhere. Three things are easily taken for one:

1. **The invoice.** Is VAT rounded on each line or once for each rate? To the cent, or to the whole forint?
2. **The return.** Some states want whole units, some cents; some go down, one goes up. One-stop-shop returns are never to a whole unit.
3. **The cash total.** 5 cents, 50 ore, 1 koruna, 5 forints. That is about coins. It never touches net or VAT.

## The rules

One endpoint, `VatRounding`. In: `country` and `use` (INVOICE, EINVOICE, RETURN_VAT, OSS_RETURN, CASH), and a day. Out:

- `level`: RATE (once for each rate), LINE_OR_RATE (both are used; keep to one), NOT_SAID (the source gives none)
- `direction`: NEAREST (a half goes up), DOWN, UP, OWN_FAVOUR, NOT_SAID
- `unit`: 0.01, 0.05, 1, 1000 ...
- `evidence`: LAW, AUTHORITY, SECONDARY, STANDARD

Each line of `data/rounding.txt` is one rule with its source and its dates. A state changes its law: add a line with the new `from`, and an
invoice of last year still gets last year's answer. No rule means no answer (GAP), never a guess.

## The calculator

`VatMoney.cls`, exact decimals, no binary fractions. Line amounts are rounded first, as an invoice shows them; then VAT by the rule. With
prices that include VAT, net is what is left after the VAT, so that both always make the price. A half goes away from zero, so a credit
note is the mirror of its invoice. A discount over several rates is shared so that the shares make it to the last cent.

A stated invoice gets RIGHT or WRONG, and the fault:

- ROUNDED_BY_LINE: each line, where the state wants it once for each rate
- HALF_TO_EVEN: what the standard round() of several programming languages does
- HALF_WENT_DOWN: typical for binary fractions
- ROUNDED_DOWN, ROUNDED_UP, WHOLE_UNITS, TOO_FINE
- NET_AND_GROSS_MIXED, ONE_RATE_FOR_ALL, RATES_DO_NOT_ADD, DOES_NOT_ADD
- ROUNDING_UNEXPLAINED: small enough to be rounding, but no known method gives it
- NOT_ROUNDING: too large to be rounding

Several faults can give the same amount. Then the first in the list that fits is named.

## The United Kingdom

Not one rule but a list of permitted methods, so it has an endpoint of its own, `VatRoundingUK`: `seller` (INVOICE_TRADER, RETAILER,
RETAIL_SCHEME) and `basis` (WHOLE_INVOICE, LINE, UNIT) in, all permitted methods out, each with its paragraph.

- Invoice trader, whole invoice (17.5): TOTAL_DOWN to a whole penny. TOTAL_NEAREST as well.
- Invoice trader, by line (17.5.1): LINE_TENTH_DOWN to 0.1p, LINE_HALF to the nearest 0.5p, LINE_PENNY to the nearest 1p. The total may then go down
  to a whole penny.
- Invoice trader, by unit (17.5.2): UNIT_THREE decimals of a pound, UNIT_HALF, UNIT_PENNY; the last two never to nil, so 0.24p becomes 0.5p.
- Retailer (17.6): never always down. TOTAL_NEAREST, LINE_PENNY, and from the HMRC manual LINE_FOUR and LINE_SIX_CUT.

An invoice of 8.94 pounds net at 20% (six lines of 0.99, and 25 pieces at 0.12) may have 1.70, 1.78, 1.79, 1.80, 1.82 or 1.83 pounds of VAT.
1.74, each line down to a whole penny, is not permitted.

Read into the notice, because it does not say: by unit and by line the total may also go to the nearest penny; "to 4 decimals and then to 3" is
rounded to the nearest both times. HMRC can accept any other method that is fair, so WRONG here means: not one of the methods in the notice.

## Use

    rexx bin/vat.rex ask SE INVOICE
    rexx bin/vat.rex ask CZ INVOICE 2019-03-31
    rexx bin/vat.rex uk RETAILER
    rexx bin/vat.rex gaps
    rexx bin/vat.rex rules
    rexx bin/vat.rex invoice FILE.json

    {"country":"SE","prices":"NET","lines":[{"price":0.33,"quantity":3,"rate":25}],"stated":{"vat":0.24}}

`rules` prints the rules and the endpoint as JSON for `rules.rule_put` and `rules.endpoint_put` in Cornerman. Then the question works over
MCP like any other endpoint. The calculator is not a Cornerman tool yet.

## Sources, and how good they are

- LAW: the text was seen quoted: Netherlands, Poland (invoice and return), Hungary (cash), Czechia (cash), one-stop shop (Regulation 282/2011 art 60).
- United Kingdom: VAT Notice 700 (17.5 to 17.6) and VATREC12010 to 12030 on GOV.UK, read in summary by a tool and not word for word.
- AUTHORITY: Sweden (Skatteverket), Belgium (cash circular), Finland and the Netherlands (cash, paper of the European Commission).
- SECONDARY: one article (vat-calculator.net/art/vat-rounding-eu-uk-europe) for most states. It names the law; the law itself was not read.
  Belgium: two pages of firms. Cash in Ireland and Italy: Wikipedia.
- STANDARD: no national rule was found for Austria, Croatia, Cyprus, Ireland, Luxembourg and Malta. The method of the e-invoice
  standard EN 16931 is used (rule BR-CO-17: once for each rate, two decimals), and the answer says so.
- Rates (`data/rates.txt`): Your Europe, European Commission, last checked there on 13 July 2026. Used only for a warning.

## Not there yet

- Returns: no rule was found for Austria, Belgium, Croatia, Cyprus, Finland, Ireland, Luxembourg and Malta.
- Cash: 15 states have no answer. In most of them cash is probably not rounded, but no source was read that says so.
- Net amounts in a return can follow another rule than the VAT (Germany: whole euro, cents left out). Only the VAT is in the table.
- Tolerances of a tax authority, exchange rates, margin schemes, the regions with rates of their own, and Bulgaria before the euro.
- The e-invoice standard was revised in 2026: decimals will follow the currency. The table has the rule that is in use now.
- United Kingdom: the return (VAT in pounds and pence, sales in whole pounds), retail schemes, and older versions of the notice. A day is
  not looked at: the notice was read as it stood on 25 December 2026.

## Tests

`rexx tests/unit_vat.rex SETS SEED`. The judge is `tests/judge.py`: Python on purpose, whole numbers only, no shared code.
2,700 random invoices with seed 27 and 810 with seed 99: every amount the same, every right invoice called right, every wrong one wrong.

`rexx tests/unit_uk.rex SETS SEED`, with `tests/judge_uk.py`: 1,000 random UK invoices with seed 700, every method and every verdict the same.
The list for the UK (UK01 to UK06) was written before the code; the list for the EU (VR01 to VR08) after its first run.

`rexx tests/unit_sale.rex SETS SEED`, with `tests/judge_sale.py`: 4,640 combinations of facts and 2,000 random sets of dates (seed 135), all the same.
`tests/expected_sale.txt` was written before the code, SA09 to SA26 before theirs.

`sh tests/run_core.sh WORKDIR`: the plugin in the real core, over TLS and MCP, with `tests/expected_api.txt`, which was written before the code. Two runs: slowest
request 0.34 and 0.33 s, with the connection and with 200 lines.
