/* VatTables.cls -- made by bin/tables.rex from the tables in data/. Do not edit: edit the data and make it again.
 *  Architecture: Tom Dyer. Data and code: Claude (Opus 5.6), 2026-12-27. */
::class VatTables public
::constant module_version "0.1-dev11"
::constant module_lastChanged "2026-12-27"
::constant names "au_digital rates rounding uk_rates uk_sale"
/* the lines of a table, as they are in data/ */
::method lines class
  use strict arg name
  return .resources[name~upper]
::resource au_digital end "::END-T"
# Who accounts for Australian GST when a seller outside Australia sells a digital product to a consumer. Same form as uk_sale.txt.
# Architecture: Tom Dyer. Data: Claude (Opus 5.6), 27 December 2026.
au-elsewhere|sellerInBusiness=true customerIn=ELSEWHERE|NO_GST|IN_FORCE|||ATO: GST is for sales of digital products to Australian consumers
au-market|sellerInBusiness=true customerIn=AU marketplace=true customerIsBusiness=false|MARKETPLACE|IN_FORCE|||ATO, If you are a merchant: the operator of the platform is generally responsible
au-seller|sellerInBusiness=true customerIn=AU marketplace=false customerIsBusiness=false turnover>=75000|SELLER|IN_FORCE|||ATO and business.gov.au: register from A$75,000 in 12 months of sales connected with Australia
au-below|sellerInBusiness=true customerIn=AU marketplace=false customerIsBusiness=false turnover<75000|NOT_REGISTERED|IN_FORCE|||ATO: below A$75,000 a seller need not register and charges no GST
au-private|sellerInBusiness=false|NO_GST|IN_FORCE|||A New Tax System (Goods and Services Tax) Act 1999, section 9-5: a taxable supply is made in the course of an enterprise
::END-T
::resource rates end "::END-T"
# state|currency|standard|other rates. Your Europe (European Commission), last checked there 13 July 2026. No regions such as the Azores
# or the Canary Islands. A rate that is not here may still have been right on an earlier day.
AT|EUR|20|10 13
BE|EUR|21|6 12
BG|EUR|20|9
CY|EUR|19|3 5 9
CZ|CZK|21|12
DE|EUR|19|7
DK|DKK|25|
EE|EUR|24|9
EL|EUR|24|4 6 13 17
ES|EUR|21|4 10
FI|EUR|25.5|10 13.5
FR|EUR|20|2.1 5.5 10
HR|EUR|25|5 13
HU|HUF|27|5 18
IE|EUR|23|9 13.5
IT|EUR|22|4 5 10
LT|EUR|21|5 12
LU|EUR|17|3 8 14
LV|EUR|21|5 12
MT|EUR|18|5 7 12
NL|EUR|21|9
PL|PLN|23|5 8
PT|EUR|23|6 13
RO|RON|21|11
SE|SEK|25|6 12
SI|EUR|22|5 9.5
SK|EUR|23|5 19
::END-T
::resource rounding end "::END-T"
# VAT rounding by state and use. Architecture: Tom Dyer. Data and code: Claude (Opus 5.6), 27 December 2026.
# state|use|from|until|level|direction|unit|evidence|source
# evidence: LAW (the text of the law was seen quoted), AUTHORITY (tax authority or ministry, seen quoted), SECONDARY (one article that
# names a law or an authority; the original was not read), STANDARD (no national rule was found: the method of EN 16931 is used)
# level: LINE_OR_RATE, RATE, NOT_SAID (the source gives no level: both are tried). direction: NEAREST, DOWN, UP, OWN_FAVOUR, NOT_SAID
AT|INVOICE|||RATE|NEAREST|0.01|STANDARD|no national rule found
BE|INVOICE|||RATE|NEAREST|0.01|SECONDARY|accountable.eu: once on the total of each rate. RSM Belgium: line by line was often done
BG|INVOICE|2026-01-01||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: ZDDS. In euro from 1 January 2026
CY|INVOICE|||RATE|NEAREST|0.01|STANDARD|no national rule found
CZ|INVOICE|2019-04-01||NOT_SAID|NEAREST|0.01|SECONDARY|Act 235/2004 s 37 as changed on 1 April 2019; portal.pohoda.cz
DE|INVOICE|||NOT_SAID|NEAREST|0.01|SECONDARY|vat-calculator.net: UStH 14.5
DK|INVOICE|||LINE_OR_RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: Momsloven s 57
EE|INVOICE|||LINE_OR_RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: KMS s 37; no explicit rule
EL|INVOICE|||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: Law 5144/2024, myDATA
ES|INVOICE|||NOT_SAID|NEAREST|0.01|SECONDARY|vat-calculator.net: DGT opinion of 29 June 2018; the law is silent
FI|INVOICE|||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: guidance of Verohallinto
FR|INVOICE|||LINE_OR_RATE|NOT_SAID|0.01|SECONDARY|vat-calculator.net: CGI annex II art 242 nonies A; the law is silent on the method
HR|INVOICE|||RATE|NEAREST|0.01|STANDARD|no national rule found
HU|INVOICE|||LINE_OR_RATE|NEAREST|1|SECONDARY|vat-calculator.net: practice, no explicit rule
IE|INVOICE|||RATE|NEAREST|0.01|STANDARD|no national rule found
IT|INVOICE|||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: DPR 633/1972 art 21, Circolare 106/E/2001
LT|INVOICE|||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: PVM law; some software rounds each line
LU|INVOICE|||RATE|NEAREST|0.01|STANDARD|no national rule found
LV|INVOICE|||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: PVN law, Regulation 40 of 2013
MT|INVOICE|||RATE|NEAREST|0.01|STANDARD|no national rule found
NL|INVOICE|||LINE_OR_RATE|NEAREST|0.01|LAW|Uitvoeringsbesluit OB 1968 art 5a (Stb. 2004, 267); one method, used consistently
PL|INVOICE|||LINE_OR_RATE|NEAREST|0.01|LAW|VAT Act art 106e(11), as quoted by rp.pl
PT|INVOICE|||LINE_OR_RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: CIVA; used consistently
RO|INVOICE|||LINE_OR_RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: OUG 59/2005
SE|INVOICE|||RATE|NEAREST|0.01|AUTHORITY|Skatteverket, as quoted by faronline.se: third decimal 5 to 9 goes up
SI|INVOICE|||LINE_OR_RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: DURS 4230-117/2007; by rate is recommended
SK|INVOICE|||LINE_OR_RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: Act 222/2004
*|EINVOICE|||RATE|NEAREST|0.01|STANDARD|EN 16931 BR-CO-17 and BR-DEC-20: tax amount of a rate, two decimals
*|OSS_RETURN|||RATE|NEAREST|0.01|LAW|Implementing Regulation (EU) 282/2011 art 60: never to a whole unit, the exact amount
BG|RETURN_VAT|2026-01-01||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net
CZ|RETURN_VAT|||RATE|UP|1|SECONDARY|vat-calculator.net: Tax Procedure Act s 146
DE|RETURN_VAT|||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: ELSTER. The net amounts are in whole euro, cents left out
DK|RETURN_VAT|||RATE|DOWN|1|SECONDARY|vat-calculator.net
EE|RETURN_VAT|||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net
EL|RETURN_VAT|||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net
ES|RETURN_VAT|||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: Modelo 303
FR|RETURN_VAT|||RATE|NEAREST|1|SECONDARY|vat-calculator.net: CGI art 1724
HU|RETURN_VAT|||RATE|NEAREST|1000|SECONDARY|vat-calculator.net: form 65; some pages are to the forint
IT|RETURN_VAT|||RATE|NEAREST|1|SECONDARY|vat-calculator.net: Modello IVA
LT|RETURN_VAT|||RATE|NEAREST|1|SECONDARY|vat-calculator.net: FR0600
LV|RETURN_VAT|||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net
NL|RETURN_VAT|||RATE|OWN_FAVOUR|1|SECONDARY|vat-calculator.net: Belastingdienst
PL|RETURN_VAT|||RATE|NEAREST|1|LAW|Ordynacja podatkowa art 63, as quoted by rp.pl
PT|RETURN_VAT|||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net
RO|RETURN_VAT|||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net: form 300
SE|RETURN_VAT|||RATE|DOWN|1|AUTHORITY|whole kronor, ore left out: Skatteverket, as quoted by faronline.se
SI|RETURN_VAT|||RATE|NOT_SAID|1|SECONDARY|vat-calculator.net: DDV-O
SK|RETURN_VAT|||RATE|NEAREST|0.01|SECONDARY|vat-calculator.net
BE|CASH|||RATE|NEAREST|0.05|AUTHORITY|Circular 2019/C/123: 1, 2, 6, 7 cents down and 3, 4, 8, 9 up
CZ|CASH|||RATE|NEAREST|1|LAW|Act 634/1992 s 3, as quoted by dauc.cz; outside the taxable amount, Act 235/2004
DK|CASH|||RATE|NEAREST|0.50|SECONDARY|vat-calculator.net
EE|CASH|2025-01-01||RATE|NEAREST|0.05|SECONDARY|vat-calculator.net: VAT is not touched
FI|CASH|||RATE|NEAREST|0.05|AUTHORITY|SWD(2013) 175: binding rules for cash
HU|CASH|2008-03-01||RATE|NEAREST|5|LAW|Act III of 2008
IE|CASH|2015-10-28||RATE|NEAREST|0.05|SECONDARY|Wikipedia, Irish euro coins: both sides must accept it
IT|CASH|||RATE|NEAREST|0.05|SECONDARY|Wikipedia, Euro coins
LT|CASH|2025-05-01||RATE|NEAREST|0.05|SECONDARY|vat-calculator.net
NL|CASH|||RATE|NEAREST|0.05|AUTHORITY|SWD(2013) 175: voluntary
SE|CASH|||RATE|NEAREST|1|AUTHORITY|avrundningslagen s 2, as quoted by faronline.se; not on the tax or the taxable amount
SK|CASH|||RATE|NEAREST|0.05|SECONDARY|vat-calculator.net: VAT is worked out before
::END-T
::resource uk_rates end "::END-T"
# category|treatment|rate|source. A seller picks the category. GOV.UK, VAT rates on different goods and services (updated 10 July 2026, read 24 December 2026).
STANDARD|TAXED|20|standard rate: whatever has no rate of its own
FOOD|TAXED|0|food for people. Not: alcohol, confectionery, crisps, hot food, soft drinks, ice cream, catering, pet food
BOOK_PRINTED|TAXED|0|books, booklets, magazines, newspapers, maps, printed music. Not: exercise books, posters
CHILD_CLOTHES|TAXED|0|babywear, children's clothes and footwear
CYCLE_HELMET|TAXED|0|cycle helmets with a CE mark
SANITARY|TAXED|0|sanitary products
CHILD_CAR_SEAT|TAXED|5|children's car seats, booster seats and booster cushions for use in a road vehicle (VAT Notice 701/23). Not: prams, pushchairs, a booster for a dining chair
MOBILITY_AID|TAXED|5|mobility aids for older people
NICOTINE_PATCH|TAXED|5|nicotine patches and gum
INSURANCE|EXEMPT|0|insurance and reinsurance
FINANCE|EXEMPT|0|most financial services
GOLD|TAXED|20|gold and things that contain gold, such as a gold record or jewellery (VAT Notice 701/21). Not: investment gold
INVESTMENT_GOLD|EXEMPT|0|bars and wafers of at least 995 thousandths in a weight that the bullion markets accept, and investment gold coins (VAT Notice 701/21, 2.1, and 701/21A). Not: when the seller has opted to tax. Platinum and silver are STANDARD
::END-T
::resource uk_sale end "::END-T"
# Who accounts for UK VAT when a seller without an establishment in the UK sells to a customer in the UK. One line is one rule.
# Architecture: Tom Dyer. Data: Claude (Opus 5.6), 27 December 2026. id|when (fact=value, ...)|answer|state of the law|from|until|source|note (optional, said with the answer)
# state: IN_FORCE, ANNOUNCED (not law yet on 27 December 2026)
goods-over-135|sellerInBusiness=true supply=GOODS deliveredTo=GB goodsAt=EU,ELSEWHERE exciseOrGift=false value>135|IMPORT|IN_FORCE|||GOV.UK, VAT and overseas goods sold directly to customers in the UK: over 135 pounds the normal import rules apply
goods-to-135-direct|sellerInBusiness=true supply=GOODS deliveredTo=GB goodsAt=EU,ELSEWHERE exciseOrGift=false value<=135 marketplace=false customerVatNumber=false|SELLER|IN_FORCE|||GOV.UK, VAT and overseas goods sold directly to customers in the UK: the seller charges VAT at the point of sale
goods-to-135-market|sellerInBusiness=true supply=GOODS deliveredTo=GB goodsAt=EU,ELSEWHERE exciseOrGift=false value<=135 marketplace=true customerVatNumber=false|MARKETPLACE|IN_FORCE|||GOV.UK, goods sold using online marketplaces: the marketplace charges VAT at the point of sale
goods-to-135-business|sellerInBusiness=true supply=GOODS deliveredTo=GB goodsAt=EU,ELSEWHERE exciseOrGift=false value<=135 customerVatNumber=true|CUSTOMER|IN_FORCE|||GOV.UK, VAT and overseas goods sold directly to customers in the UK: reverse charge when the customer gives a VAT number
goods-in-uk-direct|sellerInBusiness=true supply=GOODS deliveredTo=GB,NI goodsAt=GB,NI marketplace=false goldAtMetalValue=false|SELLER|IN_FORCE|||GOV.UK, VAT and overseas goods sold directly to customers in the UK: goods of any value that are in the UK
goods-in-uk-direct-gold|sellerInBusiness=true supply=GOODS deliveredTo=GB,NI goodsAt=GB,NI marketplace=false customerVatNumber=false goldAtMetalValue=true|SELLER|IN_FORCE|||GOV.UK, VAT and overseas goods sold directly to customers in the UK: goods of any value that are in the UK
goods-in-uk-market|sellerInBusiness=true supply=GOODS deliveredTo=GB goodsAt=GB,NI marketplace=true customerVatNumber=false|MARKETPLACE|IN_FORCE|||GOV.UK, goods sold using online marketplaces: the seller is not established in the UK
goods-in-uk-market-business|sellerInBusiness=true supply=GOODS deliveredTo=GB goodsAt=GB,NI marketplace=true customerVatNumber=true goldAtMetalValue=false|SELLER|IN_FORCE|||GOV.UK, goods sold using online marketplaces: the seller stays liable for a business customer with a VAT number
services-registered|sellerInBusiness=true supply=SERVICES customerIn=GB,NI serviceKind=GENERAL,DIGITAL,LAND,EVENT,RESTAURANT customerVatNumber=true|CUSTOMER|IN_FORCE|||VAT Notice 741A, 5.1 and 5.9: reverse charge
services-business-now|sellerInBusiness=true supply=SERVICES customerIn=GB,NI serviceKind=GENERAL,DIGITAL customerVatNumber=false customerIsBusiness=true|CUSTOMER|IN_FORCE||2027-03-31|VAT Notice 741A, 5.1 and 6.3: reverse charge, also for a business that is not registered
services-business-2027|sellerInBusiness=true supply=SERVICES customerIn=GB,NI serviceKind=GENERAL,DIGITAL customerVatNumber=false customerIsBusiness=true|SELLER|ANNOUNCED|2027-04-01||Revenue and Customs Brief 17 (2026): from 1 April 2027 only registered customers account. Not law yet
services-consumer|sellerInBusiness=true supply=SERVICES customerIn=GB,NI serviceKind=GENERAL customerVatNumber=false customerIsBusiness=false|NO_UK_VAT|IN_FORCE|||VAT Notice 741A, 6.2: supplied where the supplier belongs
services-digital-consumer|sellerInBusiness=true supply=SERVICES customerIn=GB,NI serviceKind=DIGITAL customerVatNumber=false customerIsBusiness=false marketplace=false|SELLER|IN_FORCE|||VAT Notice 741A, 14: digital services to consumers are supplied where the consumer is
services-digital-market|sellerInBusiness=true supply=SERVICES customerIn=GB,NI serviceKind=DIGITAL customerVatNumber=false customerIsBusiness=false marketplace=true|MARKETPLACE|IN_FORCE|||GOV.UK, The VAT rules if you supply digital services to private consumers|The seller accounts after all when the contracts and the receipts name him as the supplier, and the marketplace neither authorises the payment or the delivery nor sets the terms. Who only processes payments is no marketplace
services-in-uk|sellerInBusiness=true supply=SERVICES customerIn=GB,NI serviceKind=LAND,EVENT,RESTAURANT customerVatNumber=false|SELLER|IN_FORCE|||VAT Notice 741A, 5.11, 7 and 9: supplied where the land or the event is, and the customer gives no VAT number
services-digital-abroad|sellerInBusiness=true supply=SERVICES customerIn=OUTSIDE_UK serviceKind=DIGITAL customerIsBusiness=false|NO_UK_VAT|IN_FORCE|||GOV.UK, digital services to private consumers: supplied where the consumer usually lives. Where it is used does not count for a private customer (HMRC manual VATPOSS15500)
services-digital-business-abroad|sellerInBusiness=true supply=SERVICES customerIn=OUTSIDE_UK serviceKind=DIGITAL customerIsBusiness=true customerUKOffice=false usedInUK=false|NO_UK_VAT|IN_FORCE|||VAT Notice 741A, 6.3 and 13: supplied where the business customer belongs, and not used in the UK
services-digital-uk-office|sellerInBusiness=true supply=SERVICES customerIn=OUTSIDE_UK serviceKind=DIGITAL customerIsBusiness=true customerUKOffice=true customerVatNumber=true|CUSTOMER|IN_FORCE|||VAT Notice 741A, 3.4, 4.1 to 4.3 and 5.1: the customer belongs at its UK office for this purchase; reverse charge
services-digital-uk-office-now|sellerInBusiness=true supply=SERVICES customerIn=OUTSIDE_UK serviceKind=DIGITAL customerIsBusiness=true customerUKOffice=true customerVatNumber=false|CUSTOMER|IN_FORCE||2027-03-31|VAT Notice 741A, 3.4, 4.1 to 4.3 and 6.3: the customer belongs at its UK office for this purchase; reverse charge, also for a business that is not registered
services-digital-uk-office-2027|sellerInBusiness=true supply=SERVICES customerIn=OUTSIDE_UK serviceKind=DIGITAL customerIsBusiness=true customerUKOffice=true customerVatNumber=false|SELLER|ANNOUNCED|2027-04-01||Revenue and Customs Brief 17 (2026): from 1 April 2027 only registered customers account. Not law yet
services-digital-used-in-uk|sellerInBusiness=true supply=SERVICES customerIn=OUTSIDE_UK serviceKind=DIGITAL customerIsBusiness=true customerUKOffice=false usedInUK=true customerVatNumber=true|CUSTOMER|IN_FORCE|||VAT Notice 741A, 5.9 and 13.5: used and enjoyed in the UK; reverse charge for a registered customer
services-digital-used-in-uk-unregistered|sellerInBusiness=true supply=SERVICES customerIn=OUTSIDE_UK serviceKind=DIGITAL customerIsBusiness=true customerUKOffice=false usedInUK=true customerVatNumber=false|SELLER|IN_FORCE|||VAT Notice 741A, 5.10, 5.11 and 13, and HMRC manual VATPOSS15500: used and enjoyed in the UK, and the customer is not registered|UK VAT is due only on the part that is used in the UK. The amount here is for all of it
ni-over-135|sellerInBusiness=true supply=GOODS deliveredTo=NI goodsAt=ELSEWHERE exciseOrGift=false value>135|IMPORT|IN_FORCE|||GOV.UK, How VAT will apply for goods imported into Northern Ireland from outside the UK or EU
ni-to-135-direct|sellerInBusiness=true supply=GOODS deliveredTo=NI goodsAt=ELSEWHERE exciseOrGift=false value<=135 marketplace=false customerVatNumber=false|SELLER|IN_FORCE|||GOV.UK, How VAT will apply for goods imported into Northern Ireland from outside the UK or EU|It is import VAT, and the seller puts it into his UK return. A seller in the Import One Stop Shop accounts there instead
ni-to-135-market|sellerInBusiness=true supply=GOODS deliveredTo=NI goodsAt=ELSEWHERE exciseOrGift=false value<=135 marketplace=true customerVatNumber=false|MARKETPLACE|IN_FORCE|||GOV.UK, How VAT will apply for goods imported into Northern Ireland from outside the UK or EU
ni-to-135-business|sellerInBusiness=true supply=GOODS deliveredTo=NI goodsAt=ELSEWHERE exciseOrGift=false value<=135 customerVatNumber=true|CUSTOMER|IN_FORCE|||GOV.UK, How VAT will apply for goods imported into Northern Ireland from outside the UK or EU|It is import VAT, with postponed accounting, and not the reverse charge of Great Britain
ni-from-gb-market|sellerInBusiness=true supply=GOODS deliveredTo=NI goodsAt=GB marketplace=true customerVatNumber=false|MARKETPLACE|IN_FORCE|||GOV.UK, How VAT will apply for goods imported into Northern Ireland from outside the UK or EU
ni-from-gb-market-business|sellerInBusiness=true supply=GOODS deliveredTo=NI goodsAt=GB marketplace=true customerVatNumber=true goldAtMetalValue=false|SELLER|IN_FORCE|||GOV.UK, How VAT will apply for goods imported into Northern Ireland from outside the UK or EU
ni-in-ni-market|sellerInBusiness=true supply=GOODS deliveredTo=NI goodsAt=NI marketplace=true customerVatNumber=false sellerBase=OTHER|MARKETPLACE|IN_FORCE|||VAT Act 1994, section 5B (Schedule 9ZC paragraph 1B), and GOV.UK, Charging VAT when goods are sold if you're an online marketplace operator
ni-in-ni-market-eu|sellerInBusiness=true supply=GOODS deliveredTo=NI goodsAt=NI marketplace=true customerVatNumber=false sellerBase=EU|SELLER|IN_FORCE|||VAT Act 1994, section 5B (Schedule 9ZC paragraph 1B), and GOV.UK, Charging VAT when goods are sold if you're an online marketplace operator
ni-in-ni-market-business|sellerInBusiness=true supply=GOODS deliveredTo=NI goodsAt=NI marketplace=true customerVatNumber=true goldAtMetalValue=false|SELLER|IN_FORCE|||GOV.UK, How VAT will apply for goods imported into Northern Ireland from outside the UK or EU
ni-from-eu-business|sellerInBusiness=true supply=GOODS deliveredTo=NI goodsAt=EU exciseOrGift=false customerVatNumber=true|CUSTOMER|IN_FORCE|||VAT Notice 725, movements of goods between Northern Ireland and the EU|It is an acquisition from the EU: the customer needs a number that begins with XI
ni-from-eu-under|sellerInBusiness=true supply=GOODS deliveredTo=NI goodsAt=EU exciseOrGift=false customerVatNumber=false sellerBase=EU sentFromHome=true distanceSales<=8818 distanceSalesLastYear<=8818|NO_UK_VAT|IN_FORCE|||VAT Act 1994, Schedule 9ZB paragraph 29 and Schedule 9ZA paragraph 48, with the threshold of Finance Act 2021 Schedule 18 and HMRC manual VATNIEU3720|It is a distance sale under the threshold in both years, by a seller established in one EU country only: the VAT of the country that the goods leave is due. The seller can choose UK VAT
ni-from-eu-over|sellerInBusiness=true supply=GOODS deliveredTo=NI goodsAt=EU exciseOrGift=false customerVatNumber=false sellerBase=EU distanceSales>8818|SELLER|IN_FORCE|||VAT Act 1994, Schedule 9ZB paragraph 29 and Schedule 9ZA paragraph 48, with the threshold of Finance Act 2021 Schedule 18 and HMRC manual VATNIEU3720|It is a distance sale over the threshold: UK VAT, by a UK registration or by the One Stop Shop
ni-from-eu-over-last-year|sellerInBusiness=true supply=GOODS deliveredTo=NI goodsAt=EU exciseOrGift=false customerVatNumber=false sellerBase=EU distanceSales<=8818 distanceSalesLastYear>8818|SELLER|IN_FORCE|||VAT Act 1994, Schedule 9ZB paragraph 29 and Schedule 9ZA paragraph 48, with the threshold of Finance Act 2021 Schedule 18 and HMRC manual VATNIEU3720|It is a distance sale by a seller who was over the threshold last year: UK VAT, by a UK registration or by the One Stop Shop
ni-from-eu-market|sellerInBusiness=true supply=GOODS deliveredTo=NI goodsAt=EU exciseOrGift=false customerVatNumber=false sellerBase=OTHER marketplace=true|MARKETPLACE|IN_FORCE|||GOV.UK, EU VAT e-commerce package
goods-in-uk-gold-business|sellerInBusiness=true supply=GOODS deliveredTo=GB,NI goodsAt=GB,NI customerVatNumber=true goldAtMetalValue=true|CUSTOMER|IN_FORCE|||VAT Notice 701/21, section 11: the special accounting scheme for gold|It is the special accounting scheme for gold: the invoice states the VAT and says that the customer pays it to HMRC, and leaves it out of the VAT charged. The seller still makes a taxable sale and has to be registered
private-goods-abroad-gb|sellerInBusiness=false supply=GOODS deliveredTo=GB goodsAt=EU,ELSEWHERE|IMPORT|IN_FORCE|||HMRC manual VBNB28000 and VBNB30300: the sale of private things is no business|The seller is not in business, so he charges no VAT and does not register
private-goods-abroad-ni|sellerInBusiness=false supply=GOODS deliveredTo=NI goodsAt=ELSEWHERE|IMPORT|IN_FORCE|||HMRC manual VBNB28000 and VBNB30300: the sale of private things is no business|The seller is not in business, so he charges no VAT and does not register
private-goods-eu-ni|sellerInBusiness=false supply=GOODS deliveredTo=NI goodsAt=EU|NO_UK_VAT|IN_FORCE|||HMRC manual VBNB28000 and VBNB30300: the sale of private things is no business|The seller is not in business. A new car, boat or aircraft has rules of its own
private-goods-in-uk|sellerInBusiness=false supply=GOODS deliveredTo=GB,NI goodsAt=GB,NI|NO_UK_VAT|IN_FORCE|||HMRC manual VBNB28000 and VBNB30300: the sale of private things is no business|The seller is not in business
private-services|sellerInBusiness=false supply=SERVICES|NO_UK_VAT|IN_FORCE|||HMRC manual VBNB28000 and VBNB30300: the sale of private things is no business|The seller is not in business
eu-from-ni-business|sellerInBusiness=true supply=GOODS deliveredTo=EU goodsAt=NI exciseOrGift=false customerEUVatNumber=true|CUSTOMER|IN_FORCE|||GOV.UK, Charging VAT on goods dispatched from Northern Ireland to the EU|It is a dispatch at 0%: the seller is registered in the UK with an XI number, puts the VAT number of the customer with its country code on the invoice, and has proof within 3 months that the goods left. Else UK VAT is due
eu-from-ni-market|sellerInBusiness=true supply=GOODS deliveredTo=EU goodsAt=NI exciseOrGift=false customerEUVatNumber=false marketplace=true sellerBase=OTHER,GB|MARKETPLACE|IN_FORCE|||VAT Act 1994, section 5B (Schedule 9ZC paragraph 1B), and GOV.UK, EU VAT e-commerce package|The marketplace accounts for the VAT of the country of delivery
eu-from-ni-other|sellerInBusiness=true supply=GOODS deliveredTo=EU goodsAt=NI exciseOrGift=false customerEUVatNumber=false marketplace=false sellerBase=OTHER|SELLER_ABROAD|IN_FORCE|||VAT Act 1994, Schedule 9ZB paragraph 29(2) (HMRC manual VATPOSG3530), and VAT Directive article 59c with the Explanatory Notes of the Commission for 1 January 2027|It is a distance sale: the VAT of the country of delivery is due, by a registration there or by the One Stop Shop. The threshold is not for a seller who is established outside the EU and Northern Ireland
eu-from-ni-eu|sellerInBusiness=true supply=GOODS deliveredTo=EU goodsAt=NI exciseOrGift=false customerEUVatNumber=false sellerBase=EU|SELLER_ABROAD|IN_FORCE|||VAT Act 1994, Schedule 9ZB paragraph 29(2) (HMRC manual VATPOSG3530), and VAT Directive article 59c with the Explanatory Notes of the Commission for 1 January 2027|It is a distance sale: the VAT of the country of delivery is due, by a registration there or by the One Stop Shop. The threshold is only for goods that leave from the country where the seller is established
eu-from-ni-over|sellerInBusiness=true supply=GOODS deliveredTo=EU goodsAt=NI exciseOrGift=false customerEUVatNumber=false sellerBase=NI distanceSales>8818|SELLER_ABROAD|IN_FORCE|||GOV.UK, Charging VAT on goods dispatched from Northern Ireland to the EU|It is a distance sale: the VAT of the country of delivery is due, by a registration there or by the One Stop Shop
eu-from-ni-over-gb|sellerInBusiness=true supply=GOODS deliveredTo=EU goodsAt=NI exciseOrGift=false customerEUVatNumber=false marketplace=false sellerBase=GB distanceSales>8818|SELLER_ABROAD|IN_FORCE|||GOV.UK, Charging VAT on goods dispatched from Northern Ireland to the EU|It is a distance sale: the VAT of the country of delivery is due, by a registration there or by the One Stop Shop
eu-from-ni-over-last-year|sellerInBusiness=true supply=GOODS deliveredTo=EU goodsAt=NI exciseOrGift=false customerEUVatNumber=false sellerBase=NI distanceSales<=8818 distanceSalesLastYear>8818|SELLER_ABROAD|IN_FORCE|||VAT Act 1994, Schedule 9ZB paragraph 29(2) (HMRC manual VATPOSG3530), and VAT Directive article 59c with the Explanatory Notes of the Commission for 1 January 2027|It is a distance sale: the VAT of the country of delivery is due, by a registration there or by the One Stop Shop. The seller was over the threshold last year
eu-from-ni-over-last-year-gb|sellerInBusiness=true supply=GOODS deliveredTo=EU goodsAt=NI exciseOrGift=false customerEUVatNumber=false marketplace=false sellerBase=GB distanceSales<=8818 distanceSalesLastYear>8818|SELLER_ABROAD|IN_FORCE|||VAT Act 1994, Schedule 9ZB paragraph 29(2) (HMRC manual VATPOSG3530), and VAT Directive article 59c with the Explanatory Notes of the Commission for 1 January 2027|It is a distance sale: the VAT of the country of delivery is due, by a registration there or by the One Stop Shop. The seller was over the threshold last year
eu-from-ni-under|sellerInBusiness=true supply=GOODS deliveredTo=EU goodsAt=NI exciseOrGift=false customerEUVatNumber=false sellerBase=NI distanceSales<=8818 distanceSalesLastYear<=8818 sellerRegistered=true|SELLER|IN_FORCE|||GOV.UK, Charging VAT on goods dispatched from Northern Ireland to the EU|It is a distance sale under the threshold: UK VAT. The seller can choose the VAT of the country of delivery, and tells HMRC so in writing
eu-from-ni-under-small|sellerInBusiness=true supply=GOODS deliveredTo=EU goodsAt=NI exciseOrGift=false customerEUVatNumber=false sellerBase=NI distanceSales<=8818 distanceSalesLastYear<=8818 sellerRegistered=false|NO_UK_VAT|IN_FORCE|||GOV.UK, Charging VAT on goods dispatched from Northern Ireland to the EU|It is a distance sale under the threshold by a seller who is not registered for VAT. It counts towards the 90,000 pounds from which a seller established in the UK has to register
private-goods-ni-to-eu|sellerInBusiness=false supply=GOODS deliveredTo=EU goodsAt=NI|NO_UK_VAT|IN_FORCE|||HMRC manual VBNB28000 and VBNB30300: the sale of private things is no business|The seller is not in business. A new car, boat or aircraft has rules of its own
::END-T
