# oorexx_vat_rounding_eu v0.1-dev2

Architecture: Tom Dyer. Design, data and code: Claude (Opus 5.6), 27 December 2026.
Uses oorexx_cornerman_rules v0.1-dev21 (Claude) and oorexx_business_rules v0.1-dev13 (ChatGPT). Neither was changed.

How VAT is rounded in the 27 EU states and in the United Kingdom, as business rules, and a calculator that works an invoice out and names the fault in a wrong one.
This is not tax advice. Most of the table rests on one article and has to be checked against the national texts: see Sources.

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
