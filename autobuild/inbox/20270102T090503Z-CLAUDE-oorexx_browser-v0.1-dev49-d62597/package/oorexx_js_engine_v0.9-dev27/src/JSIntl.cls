/* JSIntl.cls - dates and times in the words and the order of a language, in any time zone.
   Languages: en-GB, en-US, de, el, fr, ru; any other is written as en-GB, and resolvedOptions says so. "en" alone is
   written as en-US. Zones: all of the IANA database, exact since 1970 (an earlier date has the offset of 1 January 1970).
   Not here: the names of a zone as they were in the past, shortGeneric and longGeneric (the offset is given), dayPeriod,
   other calendars and digits. The data is in JSIntlData.cls. Architecture: Tom Dyer. Code: Claude (Opus 5.6). */

::requires "JSIntlData.cls"
::requires "JSValues.cls"

::class JSIntl public
::constant module_version "0.9-dev22"
::constant module_lastChanged "2027-01-01"

::method init class
  expose words zoneLines zoneNumber zoneReal realNames zoneWords zones
  forward class (super) continue
  words = .nil
  zoneLines = .nil
  zones = .directory~new

/* The language a tag is written in, and the tag to report: an array of both, or .nil if the language is not here. */
::method languageOf class unguarded
  use strict arg tag
  low = lower(tag)~translate("-", "_")
  parse var low lang "-" rest
  select
    when low == "en" then return .array~of("en-US", "en")
    when lang == "en" then do
      if left(rest, 2) == "us" then return .array~of("en-US", "en-US")
      return .array~of("en-GB", .JSIntl~tidy(low))
    end
    when wordpos(lang, "de el fr ru") > 0 then return .array~of(lang, .JSIntl~tidy(low))
    otherwise return .nil
  end

/* de-at -> de-AT; what follows -u- is left out */
::method tidy class unguarded
  use strict arg low
  parse var low low "-u-" .
  out = ""
  do part over low~makeArray("-")
    if out == "" then out = part
    else if length(part) = 2 then out = out"-"upper(part)
    else if length(part) = 4 then out = out"-"upper(left(part, 1))substr(part, 2)
    else out = out"-"part
  end
  return out

/* The words and patterns of one language. */
::method language class
  expose words
  use strict arg name
  if words~identityHash == .nil~identityHash then do
    words = .directory~new
    do line over .JSIntlData~lines("words")
      parse var line kind rest
      select
        when kind == "L" then do
          now = .directory~new
          now["v"] = .array~new
          now["p"] = .array~new
          now["era"] = .array~new
          words[rest] = now
        end
        when kind == "v" then now["v"]~append(substr(rest, 3)~makeArray("|"))
        when kind == "p" then now["p"]~append(rest)
        when kind == "era" then now["era"]~append(rest~makeArray("|"))
        when kind == "frac" then now["frac"] = rest
        when kind == "h12" then now["h12"] = rest
        when rest \== "" then now[kind] = rest~makeArray(" ")
        otherwise nop
      end
    end
  end
  return words[name]

/* ---- zones ---- */

/* The name of a zone as it is reported, or "" if there is none of that name. +05:30 is a zone too. */
::method zoneName class
  expose zoneReal
  use strict arg name
  if wordpos(left(name, 1), "+ -") > 0 then do
    digits = changestr(":", substr(name, 2), "")
    if \datatype(digits, "W") then return ""
    if verify(digits, "0123456789") > 0 then return ""
    if length(digits) = 2 then digits = digits"00"
    if length(digits) \= 4 then return ""
    if left(digits, 2) > 23 then return ""
    if right(digits, 2) > 59 then return ""
    sign = left(name, 1)
    if digits == "0000" then sign = "+"
    return sign || left(digits, 2)":"right(digits, 2)
  end
  self~loadZones
  key = upper(name)
  if \zoneReal~hasIndex(key) then return ""
  return zoneReal[key]

::method zoneNames class
  expose realNames
  self~loadZones
  return realNames

::method loadZones class private
  expose zoneLines zoneNumber zoneReal realNames zoneWords
  if zoneLines~identityHash \== .nil~identityHash then return
  lines = .array~new
  zoneNumber = .table~new
  zoneReal = .table~new
  zoneWords = .table~new
  do line over .JSIntlData~lines("zones")
    parse var line kind rest
    select
      when kind == "z" then lines~append(rest)
      when kind == "n" then do
        parse var rest name real number
        zoneReal[upper(name)] = real
        zoneNumber[name] = number
      end
      when kind == "c" then realNames = rest~makeArray(" ")
      when kind == "t" then do
        parse var rest lang width text "=" offset "=" which
        do i over which~makeArray(" ")
          zoneWords[lang width realNames[i] offset] = text
        end
      end
      otherwise nop
    end
  end
  zoneLines = lines

/* Seconds to add to UTC in a zone at a time (in seconds since 1970). */
::method offsetAt class unguarded
  use strict arg name, at
  numeric digits 17
  if name == "UTC" then return 0
  if wordpos(left(name, 1), "+ -") > 0 then do
    parse var name sign +1 hh ":" mm
    return (sign"1") * (hh * 3600 + mm * 60)
  end
  zone = self~zone(name)
  times = zone["times"]
  count = times~items
  if count > 0 then do
    if at < times[1] then return zone["first"]
    if at < times[count] then do
      low = 1
      high = count
      do while high - low > 1
        mid = (low + high) % 2
        if times[mid] <= at then low = mid
        else high = mid
      end
      return zone["offsets"][low]
    end
  end
  rule = zone["rule"]
  if rule~items = 1 then return rule[1]
  year = .JSCollections~civilFromDays(.JSCollections~floorDiv(at + rule[1], 86400))["year"]
  on = self~dayOf(year, rule[3]) * 86400 + rule[4] - rule[1]
  off = self~dayOf(year, rule[5]) * 86400 + rule[6] - rule[2]
  if on < off then do
    if at < on then return rule[1]
    if at < off then return rule[2]
    return rule[1]
  end
  if at < off then return rule[2]
  if at < on then return rule[1]
  return rule[2]

/* 3.5.0 -> the days since 1970 of the last Sunday of March */
::method dayOf class unguarded
  use strict arg year, text
  numeric digits 17
  parse var text month "." week "." weekday
  start = .JSCollections~daysFromCivil(year, month, 1)
  if month = 12 then next = .JSCollections~daysFromCivil(year + 1, 1, 1)
  else next = .JSCollections~daysFromCivil(year, month + 1, 1)
  startsOn = (start + 4) - 7 * .JSCollections~floorDiv(start + 4, 7)
  day = start + (weekday - startsOn + 7) // 7 + 7 * (week - 1)
  do while day >= next
    day = day - 7
  end
  return day

::method zone class
  expose zoneLines zoneNumber zones
  use strict arg name
  numeric digits 17
  if zones~hasIndex(name) then return zones[name]
  self~loadZones
  parse value zoneLines[zoneNumber[name]] with offsets ";" changes ";" rule
  offsets = offsets~makeArray(" ")
  times = .array~new
  values = .array~new
  now = 0
  do one over changes~makeArray(" ")
    if one == "" then iterate
    now = now + left(one, length(one) - 1) * 30
    times~append(now)
    values~append(offsets[pos(right(one, 1), "abcdefghijklmnopqrstuvwxyz")])
  end
  zone = .directory~new
  zone["first"] = offsets[1]
  zone["times"] = times
  zone["offsets"] = values
  zone["rule"] = rule~makeArray(" ")
  zones[name] = zone
  return zone

/* The name of a zone at an offset: BST, Greek summer time, GMT+2. */
::method zoneText class
  expose zoneWords
  use strict arg lang, style, name, offset
  numeric digits 17
  minutes = offset % 60
  if wordpos(style, "short long") > 0 then do
    self~loadZones
    found = zoneWords[lang style name minutes]
    if found~identityHash \== .nil~identityHash then return found
  end
  word = "GMT"
  minus = "-"
  if lang == "fr" then do
    word = "UTC"
    minus = "−"
  end
  if minutes < 0 then sign = minus
  else sign = "+"
  minutes = abs(minutes)
  hh = minutes % 60
  mm = minutes // 60
  if left(style, 4) == "long" then return word || sign || right(hh, 2, "0")":"right(mm, 2, "0")
  if mm = 0 then return word || sign || hh
  return word || sign || hh":"right(mm, 2, "0")

/* ---- options ---- */

/* need: date, time or any; fill: date, time or all (as toLocaleDateString, toLocaleTimeString and toLocaleString do). */
::method read class unguarded
  use strict arg interp, localeArg, options, need, fill
  data = .directory~new
  parse value .JSPlatform~intlTags(interp, localeArg) with lang data["locale"]
  data["lang"] = lang
  words = self~language(lang)
  style = "narrow short long"
  number = "numeric 2-digit"
  allowed = .array~of("weekday", style, "era", style, "year", number, "month", number style, "day", number, ,
    "dayPeriod", style, "hour", number, "minute", number, "second", number, "fractionalSecondDigits", "1 2 3", ,
    "timeZoneName", "short long shortOffset longOffset shortGeneric longGeneric", ,
    "dateStyle", "full long medium short", "timeStyle", "full long medium short", "hourCycle", "h11 h12 h23 h24")
  some = .false
  do i = 1 to allowed~items by 2
    field = allowed[i]
    value = .JSPlatform~optString(interp, options, field, "")
    if value \== "" then do
      if wordpos(value, allowed[i + 1]) = 0 then do
        if field == "fractionalSecondDigits" then interp~throwError("RangeError", field "value is out of range.")
        interp~throwError("RangeError", "Value" value "out of range for Intl.DateTimeFormat options property" field)
      end
      if i < 23 then some = .true
    end
    data[field] = value
  end
  cycle = data["hourCycle"]
  hour12 = .JSPlatform~optGet(interp, options, "hour12")
  if \hour12~isA(.JSUndefined) then do
    if .JSConvert~truthy(hour12) then cycle = "h12"
    else cycle = "h23"
  end
  if cycle == "" then do
    if words["h12"] then cycle = "h12"
    else cycle = "h23"
  end
  data["hourCycle"] = cycle
  zone = .JSPlatform~optString(interp, options, "timeZone", "UTC")
  data["timeZone"] = self~zoneName(zone)
  if data["timeZone"] == "" then interp~throwError("RangeError", "Invalid time zone specified:" zone)
  if data["dateStyle"]data["timeStyle"] \== "" then do
    if some then interp~throwTypeError("Can't set option" self~firstSet(data) "when" self~styleSet(data) "is used")
    if fill \== "all" then do
      if fill == "date" then other = "timeStyle"
      else other = "dateStyle"
      if data[other] \== "" then do
        if need \== "any" then interp~throwTypeError("Invalid option :" other)
      end
    end
  end
  else do
    fields = ""
    if need \== "time" then fields = data["weekday"]data["year"]data["month"]data["day"]
    if need \== "date" then fields = fields || data["dayPeriod"]data["hour"]data["minute"]data["second"] || ,
      data["fractionalSecondDigits"]
    if fields == "" then do
      if fill \== "time" then do
        data["year"] = "numeric"
        data["month"] = "numeric"
        data["day"] = "numeric"
      end
      if fill \== "date" then do
        data["hour"] = "numeric"
        data["minute"] = "numeric"
        data["second"] = "numeric"
      end
    end
  end
  data["pieces"] = self~cut(self~pattern(words, data))
  return data

::method firstSet class unguarded
  use strict arg data
  do field over .array~of("weekday", "era", "year", "month", "day", "dayPeriod", "hour", "minute", "second", ,
      "fractionalSecondDigits", "timeZoneName")
    if data[field] \== "" then return field
  end
  return ""

::method styleSet class unguarded
  use strict arg data
  if data["dateStyle"] \== "" then return "dateStyle"
  return "timeStyle"

/* ---- patterns ---- */

::method pattern class unguarded
  use strict arg words, data
  patterns = words["p"]
  twelve = wordpos(data["hourCycle"], "h11 h12") > 0
  if data["dateStyle"]data["timeStyle"] \== "" then do
    styles = "full long medium short"
    d = wordpos(data["dateStyle"], styles)
    t = wordpos(data["timeStyle"], styles)
    if t > 0 then timePart = patterns[words["ts"][twelve * 4 + t] + 1]
    if d = 0 then return timePart
    datePart = patterns[words["ds"][d] + 1]
    if t = 0 then return datePart
    return datePart || patterns[words["dg"][d] + 1] || timePart
  end
  number = "numeric 2-digit"
  month = wordpos(data["month"], "numeric 2-digit narrow short long")
  at = (data["era"] \== "") * 4 + wordpos(data["weekday"], "narrow short long")
  at = ((at * 3 + wordpos(data["year"], number)) * 6 + month) * 3 + wordpos(data["day"], number) + 1
  datePart = patterns[words["dates"][at] + 1]
  clock = (wordpos(data["hour"], number) * 3 + wordpos(data["minute"], number)) * 3 + wordpos(data["second"], number)
  named = data["timeZoneName"] \== ""
  timePart = ""
  if clock > 0 then timePart = patterns[words["times"][(twelve * 2 + named) * 27 + clock + 1] + 1]
  if data["fractionalSecondDigits"] \== "" then do
    if clock = 0 then timePart = "{f}"
    else if data["second"] \== "" then do
      if pos("{S}", timePart) > 0 then timePart = changestr("{S}", timePart, "{S}"words["frac"]"{f}")
      else timePart = changestr("{s}", timePart, "{s}"words["frac"]"{f}")
    end
  end
  if timePart == "" then do
    if \named then return datePart
    timePart = "{z}"
  end
  if datePart == "" then return timePart
  return datePart || patterns[words["glue"][at] + 1] || timePart

/* "{d} {m0}" -> an array of d, " ", m0: a field at each odd place, the text after it at each even one */
::method cut class unguarded
  use strict arg text
  out = .array~new
  parse var text before "{" text
  if before \== "" then do
    out~append("")
    out~append(before)
  end
  do while text \== ""
    parse var text field "}" literal "{" text
    out~append(field)
    out~append(literal)
  end
  return out

/* ---- a date as text ---- */

/* ms since 1970 -> a directory of text and parts */
::method format class unguarded
  use strict arg interp, data, ms
  numeric digits 17
  if wordpos(ms, "NaN Infinity -Infinity") > 0 then interp~throwError("RangeError", "Invalid time value")
  if abs(ms) > 8640000000000000 then interp~throwError("RangeError", "Invalid time value")
  ms = trunc(ms)
  seconds = .JSCollections~floorDiv(ms, 1000)
  offset = self~offsetAt(data["timeZone"], seconds)
  at = .JSCollections~breakDown(ms + offset * 1000)
  lang = data["lang"]
  words = self~language(lang)
  vectors = words["v"]
  parts = .array~new
  text = ""
  year = at["year"]
  if year <= 0 then year = 1 - year
  pieces = data["pieces"]
  do i = 1 to pieces~items by 2
    field = pieces[i]
    first = left(field, 1)
    select
      when field == "" then type = ""
      when first == "m" then do
        type = "month"
        value = vectors[substr(field, 2) + 1][at["month"]]
      end
      when first == "w" then do
        type = "weekday"
        value = vectors[substr(field, 2) + 1][at["weekday"] + 1]
      end
      when first == "a" then do
        type = "dayPeriod"
        value = vectors[substr(field, 2) + 1][(at["hours"] >= 12) + 1]
      end
      when first == "g" then do
        type = "era"
        value = words["era"][wordpos(data["era"], "narrow short long")][(at["year"] > 0) + 1]
      end
      when field == "d" then do
        type = "day"
        value = at["day"]
      end
      when field == "D" then do
        type = "day"
        value = right(at["day"], 2, "0")
      end
      when field == "n" then do
        type = "month"
        value = at["month"]
      end
      when field == "N" then do
        type = "month"
        value = right(at["month"], 2, "0")
      end
      when field == "y" then do
        type = "year"
        value = year
      end
      when field == "Y" then do
        type = "year"
        value = right(year, 2, "0")
      end
      when lower(field) == "h" then do
        type = "hour"
        value = at["hours"]
        select
          when data["hourCycle"] == "h12" then value = (value + 11) // 12 + 1
          when data["hourCycle"] == "h11" then value = value // 12
          when data["hourCycle"] == "h24" then value = (value + 23) // 24 + 1
          otherwise nop
        end
        if field == "H" then value = right(value, 2, "0")
      end
      when field == "i" then do
        type = "minute"
        value = at["minutes"]
      end
      when field == "I" then do
        type = "minute"
        value = right(at["minutes"], 2, "0")
      end
      when field == "s" then do
        type = "second"
        value = at["seconds"]
      end
      when field == "S" then do
        type = "second"
        value = right(at["seconds"], 2, "0")
      end
      when field == "f" then do
        type = "fractionalSecond"
        value = left(right(at["milliseconds"], 3, "0"), data["fractionalSecondDigits"])
      end
      otherwise do
        type = "timeZoneName"
        style = data["timeZoneName"]
        if style == "" then do
          style = "short"
          if data["timeStyle"] == "full" then style = "long"
        end
        /* Greek puts the name in brackets after a time, and then the long one */
        if i > 1 then if right(pieces[i - 1], 1) == "(" then style = changestr("short", style, "long")
        value = self~zoneText(lang, style, data["timeZone"], offset)
      end
    end
    if type \== "" then do
      self~part(parts, type, value)
      text = text || value
    end
    if pieces[i + 1] \== "" then do
      self~part(parts, "literal", pieces[i + 1])
      text = text || pieces[i + 1]
    end
  end
  out = .directory~new
  out["text"] = changestr("E280AF"x, text, " ")      /* as the browsers do; the parts keep the narrow space */
  out["parts"] = parts
  return out

::method part class unguarded private
  use strict arg parts, type, value
  one = .directory~new
  one["type"] = type
  one["value"] = value
  parts~append(one)

/* What resolvedOptions says of the fields: an array of name, value, name, value. */
::method resolved class unguarded
  use strict arg data
  out = .array~new
  found = .directory~new
  do i = 1 to data["pieces"]~items by 2
    field = data["pieces"][i]
    select
      when field == "" then iterate
      when left(field, 1) == "m" then found["month"] = data["month"]
      when left(field, 1) == "w" then found["weekday"] = data["weekday"]
      when field == "g" then found["era"] = data["era"]
      when field == "f" then found["fractionalSecondDigits"] = data["fractionalSecondDigits"]
      when field == "z" then found["timeZoneName"] = data["timeZoneName"]
      when pos(field, "dnyhis") > 0 then found[word("day month year hour minute second", pos(field, "dnyhis"))] = "numeric"
      when pos(field, "DNYHIS") > 0 then found[word("day month year hour minute second", pos(field, "DNYHIS"))] = "2-digit"
      otherwise nop
    end
  end
  if found~hasIndex("hour") | data["timeStyle"] \== "" then do
    out~append("hourCycle")
    out~append(data["hourCycle"])
    out~append("hour12")
    out~append(wordpos(data["hourCycle"], "h11 h12") > 0)
  end
  if data["dateStyle"]data["timeStyle"] \== "" then do
    do field over .array~of("dateStyle", "timeStyle")
      if data[field] \== "" then do
        out~append(field)
        out~append(data[field])
      end
    end
    return out
  end
  do field over .array~of("weekday", "era", "year", "month", "day", "hour", "minute", "second", ,
      "fractionalSecondDigits", "timeZoneName")
    if \found~hasIndex(field) then iterate
    out~append(field)
    out~append(found[field])
  end
  return out

/* ---- a number as text ---- */

/* The mark between thousands, the decimal mark, what stands before %, and the words of short numbers. */
::method numberWords class unguarded
  use strict arg lang
  hard = "C2A0"x
  select
    when lang == "en-US" then return .array~of(",", ".", "", "", "K", "M", "B", "T")
    when lang == "de" then return .array~of(".", ",", hard, hard, "", "Mio.", "Mrd.", "Bio.")
    when lang == "el" then return .array~of(".", ",", "", hard, "χιλ.", "εκ.", "δισ.", "τρισ.")
    when lang == "fr" then return .array~of("E280AF"x, ",", hard, hard, "k", "M", "Md", "Bn")
    when lang == "ru" then return .array~of(hard, ",", hard, hard, "тыс.", "млн", "млрд", "трлн")
    otherwise return .array~of(",", ".", "", "", "k", "m", "bn", "tn")
  end

::method currencySign class unguarded
  use strict arg lang, code
  /*        en-GB en-US de el fr ru */
  signs = .array~of("EUR", "€ € € € € €", "GBP", "£ £ £ £ £GB £", "USD", "US$ $ $ $ $US $", "JPY", "JP¥ ¥ ¥ JP¥ JPY ¥", ,
    "CNY", "CN¥ CN¥ CN¥ CN¥ CNY CN¥", "INR", "₹ ₹ ₹ ₹ ₹ ₹", "AUD", "A$ A$ AU$ A$ $AU A$", "CAD", "CA$ CA$ CA$ CA$ $CA CA$", ,
    "RUB", "RUB RUB RUB RUB RUB ₽")
  do i = 1 to signs~items by 2
    if signs[i] == code then return word(signs[i + 1], wordpos(lang, "en-GB en-US de el fr ru"))
  end
  return code

::method number class unguarded
  use strict arg data, value
  numeric digits 17
  lang = data["lang"]
  words = self~numberWords(lang)
  parts = .array~new
  out = .directory~new
  out["parts"] = parts
  endless = wordpos(value, "Infinity -Infinity NaN") > 0
  negative = left(value, 1) == "-"
  sign = ""
  if negative then sign = "-"
  else if data["signDisplay"] == "always" then sign = "+"
  else if data["signDisplay"] == "exceptZero" then do
    if value == "Infinity" then sign = "+"
    else if endless then nop
    else if value \= 0 then sign = "+"
  end
  if data["signDisplay"] == "never" then sign = ""
  short = ""
  core = .array~new
  if value == "NaN" then do
    if lang == "ru" then self~part(core, "nan", "не"||"C2A0"x||"число")
    else self~part(core, "nan", "NaN")
  end
  else if endless then self~part(core, "infinity", "∞")
  else do
    size = abs(value)
    if data["style"] == "percent" then size = size * 100
    least = data["minimumFractionDigits"]
    most = data["maximumFractionDigits"]
    grouping = data["useGrouping"]
    four = data["groupingMin2"]
    if data["notation"] == "compact" then do
      four = 1
      do power = 4 to 1 by -1
        if size < 1000 ** power then iterate
        if words[power + 4] == "" then leave
        size = size / 1000 ** power
        short = words[power + 4]
        leave
      end
      if least = 0 then do
        if most = 3 then most = size < 9.95       /* two digits that count */
      end
    end
    factor = 10 ** most
    rounded = trunc(size * factor + 0.5)
    whole = trunc(rounded / factor)
    fraction = ""
    if most > 0 then do
      fraction = right(rounded - whole * factor, most, "0")
      do while length(fraction) > least
        if right(fraction, 1) \== "0" then leave
        fraction = left(fraction, length(fraction) - 1)
      end
    end
    whole = right(whole, max(length(whole), data["minimumIntegerDigits"]), "0")
    first = .true
    do piece over .JSPlatform~groupDigits(whole, grouping, four)~makeArray(",")
      if \first then self~part(core, "group", words[1])
      self~part(core, "integer", piece)
      first = .false
    end
    if fraction \== "" then do
      self~part(core, "decimal", words[2])
      self~part(core, "fraction", fraction)
    end
    if short \== "" then do
      if words[4] \== "" then self~part(core, "literal", words[4])
      self~part(core, "compact", short)
    end
  end
  if sign == "-" then self~part(parts, "minusSign", "-")
  if sign == "+" then self~part(parts, "plusSign", "+")
  money = ""
  if data["style"] == "currency" then do
    money = self~currencySign(lang, data["currency"])
    if wordpos(lang, "en-GB en-US") > 0 then do
      self~part(parts, "currency", money)
      if datatype(right(money, 1), "M") then self~part(parts, "literal", "C2A0"x)
      money = ""
    end
  end
  parts~appendAll(core)
  if money \== "" then do
    self~part(parts, "literal", "C2A0"x)
    self~part(parts, "currency", money)
  end
  if data["style"] == "percent" then do
    if words[3] \== "" then self~part(parts, "literal", words[3])
    self~part(parts, "percentSign", "%")
  end
  if data["style"] == "unit" then do
    self~part(parts, "literal", " ")
    self~part(parts, "unit", data["unit"])
  end
  text = ""
  do one over parts
    text = text || one["value"]
  end
  out["text"] = text
  return out
