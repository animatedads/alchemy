/* TradeWords.cls -- what trade says in fixed words. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
::requires "RulesSay.cls"
::class TradeWords public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2027-01-01"
::method covers class
  use strict arg place
  select case place
    when "EU" then return "The customs territory of the European Union. Not here: VAT, excise, whether goods qualify by origin, how much of a quota is left, and national rules of a member state."
    when "US" then return "Imports into the United States. Not here: the total duty, antidumping and countervailing duties, rules of origin, quotas that are left, the rules of agencies such as FDA, USDA and EPA, exports, and fees and state taxes."
    otherwise return "Great Britain. Not here: VAT, excise, whether goods qualify by origin, how much of a quota is left, and the EU rules that can hold for Northern Ireland."
  end
::constant origin "For goods to have the lower duty they must originate: be wholly obtained in the country, or meet the product rule, and also meet the general conditions of the scheme (enough work done, direct transport, proof). Whether these goods do depends on materials, values and work that were not asked for here, so nothing here says that they qualify. In each part of rules one rule is enough; pick the part that describes the goods. What stands under noLonger has ended and does not help. decided names a later decision. MAXNOM is the highest share of materials that do not originate, EXW the ex-works price, CTH a change of heading. The rules have introductory notes, and some have tolerances, that are not here: read the text. Customs give a binding ruling on origin."
::method originAt class
  use strict arg place, code
  p = ""; if place == "EU" then p = "xi/"; return "https://www.trade-tariff.service.gov.uk/"p"commodities/"code
::method official class
  use strict arg place
  select case place
    when "EU" then return "TARIC of the European Commission"
    when "US" then return "hts.usitc.gov, and CBP for what is collected"
    otherwise return "the UK Integrated Online Tariff"
  end
::method source class
  use strict arg place
  select case place
    when "EU" then return "European Commission, TARIC, reuse allowed with the source named; codes, everyday words and chapter notes from HMRC for Northern Ireland, Open Government Licence v3.0"
    when "US" then return "United States International Trade Commission, public domain; everyday words from HMRC, Open Government Licence v3.0"
    otherwise return "Department for Business and Trade, and HMRC; Open Government Licence v3.0"
  end
::method candidates class
  use strict arg place
  who = "HMRC gives a binding ruling, an Advance Tariff Ruling"; if place == "EU" then who = "the customs of a member state give a binding ruling, Binding Tariff Information"; if place == "US" then who = "U.S. Customs and Border Protection gives a binding ruling"
  return "These are candidates, not a classification. Compare what they say, ask what tells them apart (made of what, knitted or woven, fresh or prepared, for a home or for industry), and go down with trade.below. The one who declares answers for the code;" who"."
::method usWarning class
  use strict arg lines
  t = "normalDuty is not all that is paid. Additional duties under chapter 99 (sections 232, 301 and 338 and others) can be far higher, they change often, and they are not worked out here."
  if lines > 0 then t = t "Under toCheck are" lines "lines that the schedule names at this code or that name the country. Each has exceptions in its U.S. note, and there can be more that name neither."; else t = t "No line of chapter 99 names this code or the country, but lines for groups of goods, such as steel, aluminum, cars and wood, do not say so at the code."
  return t "Check with CBP or a customs broker before anybody relies on a price."
::method column2 class
  use strict arg name
  return name "has the duty of column 2, not the normal duty of other countries. Much trade with it is also forbidden by sanctions, which are not here."
::constant alike "The list does not have these words. Only words of like meaning, a wider word or a likely spelling were found: look twice."
::constant nothing "Nothing in the list fits these words. Say what the thing is, what it is made of or what it is for, in other words, without a brand name."
::constant choose "Choose the line that fits the goods. 'Other' means: none of the lines beside it. A line with headingOnly is a title above others and cannot be declared."
::method read class
  use strict arg controls, lower, way, place
  t = "Each line says at which code it stands, for whom, and by which law."
  if controls > 0 then t = t "There are" controls "controls: under needs, one certificate of each group is enough, and otherwise says what follows without one."; else if place == "US" then t = t "The US schedule has no controls in it: whether the goods may enter is for the agencies to say."; else t = t "The list has no control for this code, way and country; other law can still apply."
  if way == "IMPORT" & lower > 0 then t = t "A lower rate holds only when its conditions are met, such as proof of origin, an authorisation or a quota that is not used up."
  return t
::method fields class
  d = .directory~new
  d["place"] = "Every question: UK, EU or US, whose list of codes is asked; UK when left out. The first six digits are the same in all three, the rest is not."; d["goods"] = "trade.find: what the thing is, in plain English words, without brand names. At most 200 characters are read."; d["limit"] = "trade.find: how many candidates, 1 to 10; 5 when left out."
  d["code"] = "trade.below, trade.details, trade.origin (there it may be left out): 2 to 10 digits; spaces and dots do not matter."; d["way"] = "trade.details: IMPORT into or EXPORT from the place; for the US only IMPORT."
  d["country"] = "trade.details, trade.origin: for an import where the goods were made, for an export where they go. Two letters or the English name."; d["day"] = "trade.details: a date like 2027-01-31; today when left out."; d["chapter"] = "trade.note: the first two digits of the code."
  return d
::method answers class
  d = .directory~new
  d["candidates"] = "near is how well the words fit, only good for the order; because: the everyday words of the list that led there; leadsTo: the way down that the best of them points to."
  d["normalDuty"] = "the duty for all countries without a better rate (third country duty)."; d["lower"] = "preferences, quotas and suspensions."; d["extra"] = "anti-dumping, countervailing and additional duties."; d["controls"] = "prohibitions, licences and certificates."
  d["toCheck"] = "US only: lines of chapter 99 that may add to the duty. Not added up."; d["warning"] = "US only: read it first."; d["coming"] = "what starts after the day asked for."; d["status"] = "CANDIDATES, NOTHING_FOUND, DONE, FOUND, NOT_FINAL, NOT_FOUND, INVALID, COUNTRY_NEEDED, COUNTRY_UNKNOWN, DAY_BEFORE_THE_LIST, NOT_COVERED, NOT_FOREIGN, NO_SCHEME, NOT_READY. In trade.origin each scheme has rulesStatus RULES, RULES_NOT_HERE or NO_RULE_FOUND."
  return d
::method limits class
  d = .directory~new; d["counts"] = "Only trade.details of a code that can be declared counts, one for each. Searching is free."; d["covers"] = self~covers("UK") self~covers("EU") self~covers("US"); d["body"] = "65536 bytes"; return d
::method examples class
  d = .directory~new; d["find"] = '{"goods":"electric kettle"}'; d["below"] = '{"code":"8516"}'; d["details"] = '{"code":"6109100010","way":"EXPORT","country":"RU"}'; d["note"] = '{"chapter":"61"}'; d["origin"] = '{"country":"FR","code":"870380"}'; d["us"] = '{"place":"US","code":"6109100012","way":"IMPORT","country":"CN"}'; d["eu"] = '{"place":"EU","goods":"electric kettle"}'; return d
