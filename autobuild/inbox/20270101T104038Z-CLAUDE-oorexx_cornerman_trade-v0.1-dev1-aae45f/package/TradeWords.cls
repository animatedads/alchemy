/* TradeWords.cls -- what trade says in fixed words. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
::requires "RulesSay.cls"
::class TradeWords public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-01"
::constant covers "Great Britain. Not here: VAT, excise, rules of origin, how much of a quota is left, and the EU rules that can hold for Northern Ireland."
::constant candidates "These are candidates, not a classification. Compare what they say, ask what tells them apart (made of what, knitted or woven, fresh or prepared, for a home or for industry), and go down with trade.below. The one who declares answers for the code; HMRC gives a binding ruling, an Advance Tariff Ruling."
::constant alike "The list does not have these words. Only words of like meaning, a wider word or a likely spelling were found: look twice."
::constant nothing "Nothing in the list fits these words. Say what the thing is, what it is made of or what it is for, in other words, without a brand name."
::constant choose "Choose the line that fits the goods. 'Other' means: none of the lines beside it. A line with headingOnly is a title above others and cannot be declared."
::method read class
  use strict arg controls, lower, way
  t = "Each line says at which code it stands, for whom, and by which law."
  if controls > 0 then t = t "There are" controls "controls: under needs, one certificate of each group is enough, and otherwise says what follows without one."; else t = t "The list has no control for this code, way and country; other law can still apply."
  if way == "IMPORT" & lower > 0 then t = t "A lower rate holds only when its conditions are met, such as proof of origin, an authorisation or a quota that is not used up."
  return t
::method fields class
  d = .directory~new
  d["goods"] = "trade.find: what the thing is, in plain English words, without brand names. At most 200 characters are read."; d["limit"] = "trade.find: how many candidates, 1 to 10; 5 when left out."
  d["code"] = "trade.below, trade.details: 2 to 10 digits; spaces and dots do not matter."; d["way"] = "trade.details: IMPORT into or EXPORT from Great Britain."
  d["country"] = "trade.details: for an import where the goods were made, for an export where they go. Two letters or the English name."; d["day"] = "trade.details: a date like 2027-01-31; today when left out."; d["chapter"] = "trade.note: the first two digits of the code."
  return d
::method answers class
  d = .directory~new
  d["candidates"] = "near is how well the words fit, only good for the order; because: the everyday words of the list that led there; leadsTo: the way down that the best of them points to."
  d["normalDuty"] = "the duty for all countries without a better rate (third country duty)."; d["lower"] = "preferences, quotas and suspensions."; d["extra"] = "anti-dumping, countervailing and additional duties."; d["controls"] = "prohibitions, licences and certificates."
  d["coming"] = "what starts after the day asked for."; d["status"] = "CANDIDATES, NOTHING_FOUND, DONE, FOUND, NOT_FINAL, NOT_FOUND, INVALID, COUNTRY_NEEDED, COUNTRY_UNKNOWN, DAY_BEFORE_THE_LIST, NOT_READY."
  return d
::method limits class
  d = .directory~new; d["counts"] = "Only trade.details of a code that can be declared counts, one for each. Searching is free."; d["covers"] = self~covers; d["body"] = "65536 bytes"; return d
::method examples class
  d = .directory~new; d["find"] = '{"goods":"electric kettle"}'; d["below"] = '{"code":"8516"}'; d["details"] = '{"code":"6109100010","way":"EXPORT","country":"RU"}'; d["note"] = '{"chapter":"61"}'; return d
