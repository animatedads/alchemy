/* OcDate.cls -- time zones with their summer time, date formatters with every
 *  letter and with styles, calendars and their components, predicates with
 *  variables, joined ones and their text.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-26.
 *  Checked against ICU and gnustep-base; which parts were asked for: Muse's list of Apple's API.
 *
 *  A zone is, in o~data["off"], seconds from GMT or the name of a zone in OcZones. */
::requires "OcOwn.cls"
::requires "OcZones.cls"
::options digits 60

::class OcDate public subclass OcOwn
::constant module_version "0.39"
::constant module_lastChanged "2026-12-26"
::constant DI_NSTimeZone "initWithName: isDaylightSavingTime isDaylightSavingTimeForDate: secondsFromGMTForDate: abbreviationForDate: daylightSavingTimeOffset daylightSavingTimeOffsetForDate: nextDaylightSavingTimeTransition nextDaylightSavingTimeTransitionAfterDate: isEqualToTimeZone: isEqual: description copy hash"
::constant DC_NSObject "keyPathsForValuesAffectingValueForKey: accessInstanceVariablesDirectly resolveClassMethod: automaticallyNotifiesObserversForKey:"
::constant DI_NSKeyedArchiver "initRequiringSecureCoding: initForWritingWithMutableData: finishEncoding encodedData requiresSecureCoding setRequiresSecureCoding: containsValueForKey:"
::constant DI_NSKeyedUnarchiver "initForReadingFromData:error: initForReadingWithData: finishDecoding requiresSecureCoding setRequiresSecureCoding: error"
::constant DI_NSOperationQueue "qualityOfService"
::constant DI_NSMethodSignature "isOneway"
::constant DI_NSLock "name setName:"
::constant DI_NSProcessInfo "processorCount activeProcessorCount physicalMemory operatingSystemVersionString"
::constant DC_NSTimeZone "knownTimeZoneNames setDefaultTimeZone: resetSystemTimeZone abbreviationDictionary"
::constant DI_NSDateFormatter "setDateStyle: dateStyle setTimeStyle: timeStyle setLenient: isLenient setCalendar: calendar setAMSymbol: AMSymbol setPMSymbol: PMSymbol monthSymbols shortMonthSymbols weekdaySymbols shortWeekdaySymbols setDoesRelativeDateFormatting: doesRelativeDateFormatting setLocalizedDateFormatFromTemplate: setFormatterBehavior:"
::constant DC_NSDateFormatter "localizedStringFromDate:dateStyle:timeStyle: dateFormatFromTemplate:options:locale:"
::constant DI_NSCalendar "calendarIdentifier locale setLocale: firstWeekday setFirstWeekday: minimumDaysInFirstWeek setMinimumDaysInFirstWeek: isDateInToday: isDateInYesterday: isDateInTomorrow: isDateInWeekend: isDate:equalToDate:toUnitGranularity: compareDate:toDate:toUnitGranularity: rangeOfUnit:inUnit:forDate: rangeOfUnit:startDate:interval:forDate: ordinalityOfUnit:inUnit:forDate: minimumRangeOfUnit: maximumRangeOfUnit: dateWithEra:year:month:day:hour:minute:second:nanosecond: dateBySettingHour:minute:second:ofDate:options: nextDateAfterDate:matchingComponents:options: nextDateAfterDate:matchingUnit:value:options: nextDateAfterDate:matchingHour:minute:second:options: componentsInTimeZone:fromDate: components:fromDateComponents:toDateComponents:options: getEra:year:month:day:fromDate: getHour:minute:second:nanosecond:fromDate: date:matchesComponents: monthSymbols shortMonthSymbols weekdaySymbols shortWeekdaySymbols veryShortWeekdaySymbols veryShortMonthSymbols AMSymbol PMSymbol isEqual: hash copy"
::constant DC_NSCalendar "autoupdatingCurrentCalendar"
::constant DI_NSDateComponents "era setEra: setWeekday: weekdayOrdinal setWeekdayOrdinal: quarter setQuarter: weekOfMonth setWeekOfMonth: yearForWeekOfYear setYearForWeekOfYear: nanosecond setNanosecond: timeZone setTimeZone: calendar setCalendar: date isValidDate isValidDateInCalendar: valueForComponent: setValue:forComponent: isLeapMonth setLeapMonth: isEqual: hash copy copyWithZone:"
::constant DI_NSObject "setNilValueForKey: willChange:valuesAtIndexes:forKey: didChange:valuesAtIndexes:forKey:"
::constant DI_NSTextCheckingResult "resultType regularExpression rangeWithName:"
::constant DI_NSPredicate "predicateWithSubstitutionVariables: evaluateWithObject:substitutionVariables: allowEvaluation copy isEqual: hash description"
::constant DC_NSPredicate "predicateWithValue: predicateWithFormat:argumentArray:"
::constant DI_NSCompoundPredicate "initWithType:subpredicates: compoundPredicateType subpredicates"
::constant DC_NSCompoundPredicate "andPredicateWithSubpredicates: orPredicateWithSubpredicates: notPredicateWithSubpredicate:"
::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass); k = "DI_"; if ofClass then k = "DC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" "))
  return l
::constant dateAnswers "processorCount=ulong activeProcessorCount=ulong physicalMemory=ulong initRequiringSecureCoding:=@NSKeyedArchiver initForWritingWithMutableData:=@NSKeyedArchiver finishEncoding=void encodedData=@NSData requiresSecureCoding=bool setRequiresSecureCoding:=void initForReadingFromData:error:=@NSKeyedUnarchiver initForReadingWithData:=@NSKeyedUnarchiver finishDecoding=void qualityOfService=long isOneway=bool setNilValueForKey:=void accessInstanceVariablesDirectly=bool resolveClassMethod:=bool keyPathsForValuesAffectingValueForKey:=@NSSet automaticallyNotifiesObserversForKey:=bool rangeWithName:=struct:_NSRange willChange:valuesAtIndexes:forKey:=void didChange:valuesAtIndexes:forKey:=void isDaylightSavingTime=bool isDaylightSavingTimeForDate:=bool secondsFromGMTForDate:=long daylightSavingTimeOffset=double daylightSavingTimeOffsetForDate:=double isEqualToTimeZone:=bool setDefaultTimeZone:=void resetSystemTimeZone=void setDateStyle:=void dateStyle=ulong setTimeStyle:=void timeStyle=ulong setLenient:=void isLenient=bool setCalendar:=void setAMSymbol:=void setPMSymbol:=void setDoesRelativeDateFormatting:=void doesRelativeDateFormatting=bool setLocalizedDateFormatFromTemplate:=void setFormatterBehavior:=void firstWeekday=ulong setFirstWeekday:=void minimumDaysInFirstWeek=ulong setMinimumDaysInFirstWeek:=void isDateInToday:=bool isDateInYesterday:=bool isDateInTomorrow:=bool isDateInWeekend:=bool isDate:equalToDate:toUnitGranularity:=bool compareDate:toDate:toUnitGranularity:=long rangeOfUnit:inUnit:forDate:={NSRange} rangeOfUnit:startDate:interval:forDate:=bool ordinalityOfUnit:inUnit:forDate:=ulong minimumRangeOfUnit:={NSRange} maximumRangeOfUnit:={NSRange} getEra:year:month:day:fromDate:=void getHour:minute:second:nanosecond:fromDate:=void date:matchesComponents:=bool era=long setEra:=void setWeekday:=void weekdayOrdinal=long setWeekdayOrdinal:=void quarter=long setQuarter:=void weekOfMonth=long setWeekOfMonth:=void yearForWeekOfYear=long setYearForWeekOfYear:=void nanosecond=long setNanosecond:=void isValidDate=bool isValidDateInCalendar:=bool valueForComponent:=long setValue:forComponent:=void isLeapMonth=bool setLeapMonth:=void resultType=ulong evaluateWithObject:substitutionVariables:=bool allowEvaluation=void compoundPredicateType=ulong"
::method nativeAnswer unguarded
  use strict arg sel
  p = (" "self~dateAnswers" ")~pos(" "sel"="); if p > 0 then return self~dateAnswers~substr(p + sel~length + 2)~word(1)
  return self~nativeAnswer:super(sel)

/* ---- time zones ---- */
::method openMore unguarded
  expose usual
  usual = 0; self~openMore:super
::method usualZone private unguarded              /* that of the machine: GMT here, unless the program sets another */
  expose usual
  return usual
::method offsetOf private unguarded                /* seconds, or a name */
  use strict arg o
  if o~data~hasIndex("off") then return o~data["off"]; u = self~usualZone
  if u == 0 then self~note("TIME_ZONE", "no time zone is set: here it is GMT, elsewhere it is that of the machine"); return u
::method offAt private unguarded                   /* the offset of a zone at a time */
  use strict arg z, secs
  if z~datatype("W") then return z; self~early(z, secs); return .OcZones~at(z, secs)[1]
::method early private unguarded
  use strict arg z, secs
  if secs < -2208988800 then self~note("ZONE_EARLY", "the time zones are known here from 1900 on")
/* the calendar changed from Julian to Gregorian after 4 October 1582, day -141427, as NSCalendar has it */
::method dayOf private unguarded
  use strict arg z
  if z >= -141427 then return self~dayOf:super(z)
  c = z + 719470; f = 4 * c + 3; y = (f / 1461)~floor; e = c - (1461 * y / 4)~floor
  m = (5 * e + 2) % 153; d = e - (153 * m + 2) % 5 + 1; m = m + 3; if m > 12 then do; m = m - 12; y = y + 1; end
  if y < 1 then self~refuse("NOT_HERE", "years before the year 1"); return .array~of(y, m, d)
::method daysTo private unguarded
  use strict arg y, m, d
  r = self~daysTo:super(y, m, d); if r >= -141427 then return r
  k = ((m - 1) / 12)~floor; y = y + k; m = m - 12 * k; if m <= 2 then do; y = y - 1; m = m + 12; end
  return (1461 * y / 4)~floor + (153 * (m - 3) + 2) % 5 + d - 1 - 719470
/* the time of a clock on the wall, given as if it were GMT: [time, "" or "SKIPPED" or "TWICE"] */
::method fromWall private unguarded
  use strict arg z, local, last = .false
  numeric digits 40
  if z~datatype("W") then return .array~of(local - z, "")
  a = local - self~offAt(z, local - 90000); b = local - self~offAt(z, local + 90000)
  okA = self~offAt(z, a) = local - a; okB = self~offAt(z, b) = local - b
  if okA & okB & a \= b then do; if last then return .array~of(max(a, b), "TWICE"); return .array~of(min(a, b), "TWICE"); end
  if okA then return .array~of(a, ""); if okB then return .array~of(b, ""); return .array~of(a, "SKIPPED")
::method wall private unguarded                    /* year month day hour minute second weekday milli */
  use strict arg z, secs
  return self~clockOf(secs, self~offAt(z, secs))
::method timeOf private unguarded
  use strict arg z, local
  numeric digits 40; r = self~fromWall(z, local)
  if r[2] == "TWICE" then self~note("TIME_TWICE", "the clocks were put back: this time of day comes twice, and here it is the first")
  if r[2] == "SKIPPED" then self~note("TIME_SKIPPED", "the clocks were put forward: this time of day does not exist, and here it is moved on by the hour that is missing")
  return r[1]
::method zoneSpec private unguarded
  use strict arg x
  if x~v == .nil then return self~usualZone; if x~v~data~hasIndex("name") then return x~v~data["name"]; return x~v~data["secs"]
::method zoneFor private unguarded
  use strict arg z, o = .nil
  if o == .nil then o = self~boxFor("NSTimeZone"); else self~boxFor("NSTimeZone", o)
  if z~datatype("W") then o~data["secs"] = z; else do; o~data["name"] = z; o~data["secs"] = self~offAt(z, self~clockBase + self~clockAt / 1000000000); end
  return .OcV~new("@NSTimeZone", o)
::constant shortZones "ADT=America/Halifax AKDT=America/Juneau AKST=America/Juneau ART=America/Argentina/Buenos_Aires AST=America/Halifax BDT=Asia/Dhaka BRST=America/Sao_Paulo BRT=America/Sao_Paulo BST=Europe/London CAT=Africa/Harare CDT=America/Chicago CEST=Europe/Paris CET=Europe/Paris CLST=America/Santiago CLT=America/Santiago COT=America/Bogota CST=America/Chicago EAT=Africa/Addis_Ababa EDT=America/New_York EEST=Europe/Athens EET=Europe/Athens EST=America/New_York GST=Asia/Dubai HKT=Asia/Hong_Kong HST=Pacific/Honolulu ICT=Asia/Bangkok IRST=Asia/Tehran IST=Asia/Calcutta JST=Asia/Tokyo KST=Asia/Seoul MDT=America/Denver MSD=Europe/Moscow MSK=Europe/Moscow MST=America/Phoenix NDT=America/St_Johns NST=America/St_Johns NZDT=Pacific/Auckland NZST=Pacific/Auckland PDT=America/Los_Angeles PET=America/Lima PHT=Asia/Manila PKT=Asia/Karachi PST=America/Los_Angeles SGT=Asia/Singapore TRT=Europe/Istanbul UTC=UTC GMT=GMT WAT=Africa/Lagos WEST=Europe/Lisbon WET=Europe/Lisbon WIT=Asia/Jakarta"
::method byAbbreviation private unguarded
  use strict arg n
  p = (" "self~shortZones" ")~pos(" "n"="); if p = 0 then return ""; return self~shortZones~substr(p + n~length + 1)~word(1)
::method gmtText private unguarded                 /* GMT+5:30, GMT-0800, GMT+05 : seconds, or "" */
  use strict arg n
  if n~left(3) \== "GMT" & n~left(3) \== "UTC" then return ""; t = n~substr(4); if t == "" then return 0
  s = 1; if t~left(1) == "-" then s = -1; if "+-"~pos(t~left(1)) = 0 then return ""; t = t~substr(2)
  if t~pos(":") > 0 then parse var t h ":" m; else if t~length > 2 then do; h = t~left(t~length - 2); m = t~right(2); end; else do; h = t; m = 0; end
  if \h~datatype("W") | \m~datatype("W") then return ""; if h > 18 | m > 59 then return ""; return s * (h * 3600 + m * 60)
::method zoneNamed private unguarded               /* .nil when there is none */
  use strict arg n
  if n == "GMT" then return 0; if .OcZones~known(n) then return n; s = self~gmtText(n); if s \== "" & n~length > 3 then return s
  return .nil
::method xc_nstimezone_timeZoneWithName_ unguarded
  use strict arg c, args
  z = self~zoneNamed(self~needText(args, 1, "timeZoneWithName:")); if z == .nil then return .OcV~new("@NSTimeZone", .nil); return self~zoneFor(z)
::method xi_nstimezone_initWithName_ unguarded
  use strict arg o, args
  z = self~zoneNamed(self~needText(args, 1, "initWithName:")); if z == .nil then return .OcV~new("@NSTimeZone", .nil); return self~zoneFor(z, o)
::method xc_nstimezone_timeZoneWithAbbreviation_ unguarded
  use strict arg c, args
  n = self~needText(args, 1, "timeZoneWithAbbreviation:"); z = self~byAbbreviation(n); if z == "GMT" then z = 0; if z == "" then z = self~gmtText(n); if z == "" then return .OcV~new("@NSTimeZone", .nil); return self~zoneFor(z)
::method xc_nstimezone_abbreviationDictionary unguarded
  use strict arg c, args
  d = self~freshTable(.nil); do w over self~shortZones~makeArray(" "); parse var w a "=" b; self~tablePut(d, self~strObj(a), self~strObj(b)); end; return .OcV~new("@NSDictionary", d)
::method xc_nstimezone_knownTimeZoneNames unguarded
  use strict arg c, args
  l = .array~new; do n over .OcZones~all; if n~pos("/") > 0 | n == "GMT" then if n~left(4) \== "Etc/" then l~append(n); end; return self~textsOf(l)
::method xc_nstimezone_localTimeZone unguarded
  use strict arg c, args
  if self~usualZone == 0 then self~note("TIME_ZONE", "the local time zone is GMT here"); return self~zoneFor(self~usualZone)
::method xc_nstimezone_setDefaultTimeZone_ unguarded
  expose usual
  use strict arg c, args
  if args[1]~v == .nil then usual = 0; else usual = self~zoneSpec(args[1]); return self~void
::method xc_nstimezone_resetSystemTimeZone unguarded
  use strict arg c, args
  return self~void
::method specOf private unguarded
  use strict arg o
  if o~data~hasIndex("name") then return o~data["name"]; return o~data["secs"]
::method dateArg private unguarded
  use strict arg x, who
  if x~v == .nil then self~throwNew("NSInvalidArgumentException", "***" who || ": the date is nil"); return x~v~data~v
::method xi_nstimezone_secondsFromGMT unguarded
  use strict arg o, args
  return .OcV~new("long", self~offAt(self~specOf(o), self~dateNow))
::method xi_nstimezone_secondsFromGMTForDate_ unguarded
  use strict arg o, args
  return .OcV~new("long", self~offAt(self~specOf(o), self~dateArg(args[1], "secondsFromGMTForDate:")))
::method xi_nstimezone_name unguarded
  use strict arg o, args
  return self~ns(self~nameOfZone(self~specOf(o)))
::method nameOfZone private unguarded
  use strict arg z
  if \z~datatype("W") then return z; if z = 0 then return "GMT"; a = abs(z); r = "GMT" || word("+ -", 1 + (z < 0)) || (a % 3600)~right(2, 0) || (a // 3600 % 60)~right(2, 0); if a // 60 > 0 then r = r || (a // 60)~right(2, 0); return r
::method gmtShort private unguarded                /* GMT+5:30, or GMT+05:30 */
  use strict arg s, long = .false
  if s = 0 then return "GMT"; a = abs(s); h = a % 3600; m = a // 3600 % 60; r = "GMT" || word("+ -", 1 + (s < 0))
  x = a // 60; if x = 0 then x = ""; else x = ":" || x~right(2, 0); if long then return r || h~right(2, 0) || ":" || m~right(2, 0) || x; if m = 0 & x == "" then return r || h; return r || h || ":" || m~right(2, 0) || x
::method zoneWords private unguarded               /* EST, Eastern Standard Time */
  use strict arg z, secs, long, gb = .false
  if z~datatype("W") then do; if z = 0 & long then return "Greenwich Mean Time"; return self~gmtShort(z, long); end
  self~early(z, secs); a = .OcZones~at(z, secs); w = a[3 + long]; if secs < 0 & \(long & wordpos(a[4]~word(1), "Coordinated British Irish") > 0) & \(\long & wordpos(a[3], "UTC HST HDT") > 0) then w = ""    /* ICU has names from 1970 on */
  if gb & \long then select                                /* what is short and known differs by country */
    when wordpos(a[3], "GMT UTC") > 0 & a[1] = 0 then w = a[3]; when a[4]~pos(" European ") > 0 & "CEW"~pos(a[4]~left(1)) > 0 & a[4]~words = 4 then w = a[4]~left(1) || "E" || word("T ST", 1 + a[2]); when a[4] == "British Summer Time" then w = "BST"; otherwise w = ""
  end
  if w == "" then return self~gmtShort(a[1], long); return w
::method xi_nstimezone_abbreviation unguarded
  use strict arg o, args
  return self~ns(self~zoneWords(self~specOf(o), self~dateNow, .false))
::method xi_nstimezone_abbreviationForDate_ unguarded
  use strict arg o, args
  return self~ns(self~zoneWords(self~specOf(o), self~dateArg(args[1], "abbreviationForDate:"), .false))
::method inSummer private unguarded
  use strict arg z, secs
  if z~datatype("W") then return .false; return .OcZones~at(z, secs)[2]
::method xi_nstimezone_isDaylightSavingTime unguarded
  use strict arg o, args
  return self~bool(self~inSummer(self~specOf(o), self~dateNow))
::method xi_nstimezone_isDaylightSavingTimeForDate_ unguarded
  use strict arg o, args
  return self~bool(self~inSummer(self~specOf(o), self~dateArg(args[1], "isDaylightSavingTimeForDate:")))
::method summerBy private unguarded                /* by how much the clocks are forward */
  use strict arg z, secs
  if \self~inSummer(z, secs) then return .OcV~new("double", 0); n = .OcZones~nextAfter(z, secs); if n == "" then return .OcV~new("double", 3600)
  d = self~offAt(z, secs) - self~offAt(z, n); if d <= 0 then d = 3600; return .OcV~new("double", d)
::method xi_nstimezone_daylightSavingTimeOffset unguarded
  use strict arg o, args
  return self~summerBy(self~specOf(o), self~dateNow)
::method xi_nstimezone_daylightSavingTimeOffsetForDate_ unguarded
  use strict arg o, args
  return self~summerBy(self~specOf(o), self~dateArg(args[1], "daylightSavingTimeOffsetForDate:"))
::method nextChange private unguarded
  use strict arg z, secs
  n = ""; if \z~datatype("W") then n = .OcZones~nextAfter(z, secs); if n == "" then return .OcV~new("@NSDate", .nil); return self~dated(n)
::method xi_nstimezone_nextDaylightSavingTimeTransition unguarded
  use strict arg o, args
  return self~nextChange(self~specOf(o), self~dateNow)
::method xi_nstimezone_nextDaylightSavingTimeTransitionAfterDate_ unguarded
  use strict arg o, args
  return self~nextChange(self~specOf(o), self~dateArg(args[1], "nextDaylightSavingTimeTransitionAfterDate:"))
::method sameZone private unguarded
  use strict arg o, x
  if x == .nil then return .false; if \x~isA(.OcObject) then return .false; if x~cls~name \== "NSTimeZone" then return .false; return self~specOf(o) == self~specOf(x)
::method xi_nstimezone_isEqual_ unguarded
  use strict arg o, args
  return self~bool(self~sameZone(o, args[1]~v))
::method xi_nstimezone_isEqualToTimeZone_ unguarded
  use strict arg o, args
  return self~bool(self~sameZone(o, args[1]~v))
::method xi_nstimezone_hash unguarded
  use strict arg o, args
  return self~send(self~ns(self~nameOfZone(self~specOf(o))), "hash", .array~new)
::method itself private unguarded                  /* copy of what does not change */
  use strict arg o
  self~keep(o); if self~arc then self~later(o); return .OcV~new("@" || o~cls~name, o)
::method xi_nstimezone_copy unguarded
  use strict arg o, args
  return self~itself(o)
::method xi_nstimezone_description unguarded
  use strict arg o, args
  z = self~specOf(o); s = self~dateNow; t = ""; if self~inSummer(z, s) then t = " (Daylight)"
  return self~ns(self~nameOfZone(z) "(" || self~zoneWords(z, s, .false) || ") offset" self~offAt(z, s) || t)

/* ---- date formatters ---- */
::method xi_nsdateformatter_init unguarded
  use strict arg o, args
  self~boxFor("NSDateFormatter", o); o~data["ds"] = 0; o~data["ts"] = 0; return .OcV~new("@NSDateFormatter", o)
::method xi_nsdateformatter_setDateFormat_ unguarded
  use strict arg o, args
  f = self~text(args[1]~v); if args[1]~v == .nil then o~data~remove("format"); else o~data["format"] = f; return self~void
::method placeOf private unguarded                 /* the locale of a formatter or calendar */
  use strict arg o
  if o~data~hasIndex("locale") then return o~data["locale"]~data["id"]; return "en_US"
::method british private unguarded
  use strict arg o
  return self~placeOf(o)~translate("_", "-")~left(5) == "en_GB"
::method styled private unguarded                  /* the format two styles stand for */
  use strict arg o
  ds = 0; ts = 0; if o~data~hasIndex("ds") then ds = o~data["ds"]; if o~data~hasIndex("ts") then ts = o~data["ts"]; if ds = 0 & ts = 0 then return ""
  n = self~placeOf(o)~translate("_", "-"); if wordpos(n, "en en_US en_US_POSIX en_GB") = 0 then self~refuse("NOT_HERE", "date styles in the locale" n || ": en_US and en_GB are here")
  if ds < 0 | ds > 4 | ts < 0 | ts > 4 then self~refuse("OUT_OF_BOUNDS", "a date style is 0 to 4")
  nn = "e280af"x
  if n == "en_GB" then do; d = "dd/MM/y;d MMM y;d MMMM y;EEEE d MMMM y"; t = "HH:mm;HH:mm:ss;HH:mm:ss z;HH:mm:ss zzzz"; end
  else do; d = "M/d/yy;MMM d, y;MMMM d, y;EEEE, MMMM d, y"; t = "h:mm" || nn || "a;h:mm:ss" || nn || "a;h:mm:ss" || nn || "a z;h:mm:ss" || nn || "a zzzz"; self~note("DATE_STYLE", "the texts of date and time styles differ between systems: here as on macOS 14, with a narrow space before AM and PM; before macOS 14 it was a blank"); end
  d = d~makeArray(";"); t = t~makeArray(";")
  if ds = 0 then return t[ts]; if ts = 0 then return d[ds]
  if ds = 2 & n \== "en_US_POSIX" then self~note("DATE_JOINED", "a medium date and a time are joined by 'at' here, as Apple's systems were seen to do it; ICU has a comma")
  if ds = 1 | ds = 2 & n == "en_US_POSIX" then return d[ds] || ", " || t[ts]; return d[ds] "'at'" t[ts]
::method formatOf private unguarded
  use strict arg o
  if o~data~hasIndex("format") then return o~data["format"]; return self~styled(o)
::method xi_nsdateformatter_dateFormat unguarded
  use strict arg o, args
  return self~ns(self~formatOf(o))
::method xi_nsdateformatter_setTimeZone_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then o~data~remove("off"); else o~data["off"] = self~zoneSpec(args[1]); return self~void
::method xi_nsdateformatter_timeZone unguarded
  use strict arg o, args
  return self~zoneFor(self~offsetOf(o))
::method setStyle private unguarded
  use strict arg o, k, args
  o~data[k] = self~convert(args[1], "ulong"); o~data~remove("format"); return self~void
::method styleOf private unguarded
  use strict arg o, k
  if o~data~hasIndex(k) then return .OcV~new("ulong", o~data[k]); return .OcV~new("ulong", 0)
::method xi_nsdateformatter_setDateStyle_ unguarded
  use strict arg o, args
  return self~setStyle(o, "ds", args)
::method xi_nsdateformatter_dateStyle unguarded
  use strict arg o, args
  return self~styleOf(o, "ds")
::method xi_nsdateformatter_setTimeStyle_ unguarded
  use strict arg o, args
  return self~setStyle(o, "ts", args)
::method xi_nsdateformatter_timeStyle unguarded
  use strict arg o, args
  return self~styleOf(o, "ts")
::method xi_nsdateformatter_setLenient_ unguarded
  use strict arg o, args
  if args[1]~v \= 0 then self~refuse("NOT_HERE", "a lenient NSDateFormatter"); return self~void
::method xi_nsdateformatter_isLenient unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsdateformatter_setFormatterBehavior_ unguarded
  use strict arg o, args
  return self~void
::method xi_nsdateformatter_setCalendar_ unguarded
  use strict arg o, args
  self~put2(o, "calendar", args[1]~v); return self~void
::method xi_nsdateformatter_calendar unguarded
  use strict arg o, args
  if o~data~hasIndex("calendar") then return self~lent(o~data["calendar"]); return self~xc_nscalendar_currentCalendar(.nil, .array~new)
::method xi_nsdateformatter_setDoesRelativeDateFormatting_ unguarded
  use strict arg o, args
  if args[1]~v \= 0 then self~refuse("NOT_HERE", "relative dates of an NSDateFormatter"); return self~void
::method xi_nsdateformatter_doesRelativeDateFormatting unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsdateformatter_setLocalizedDateFormatFromTemplate_ unguarded
  use strict arg o, args
  self~refuse("NOT_HERE", "a date format made from a template")
::method xc_nsdateformatter_dateFormatFromTemplate_options_locale_ unguarded
  use strict arg c, args
  self~refuse("NOT_HERE", "a date format made from a template")
::method xc_nsdateformatter_localizedStringFromDate_dateStyle_timeStyle_ unguarded
  use strict arg c, args
  f = self~boxFor("NSDateFormatter"); f~data["ds"] = self~convert(args[2], "ulong"); f~data["ts"] = self~convert(args[3], "ulong"); return self~xi_nsdateformatter_stringFromDate_(f, .array~of(args[1]))
::method halfDay private unguarded
  use strict arg o, k
  if o~data~hasIndex("half" || k) then return o~data["half" || k]; w = word("AM PM", k); if self~british(o) then w = w~lower; return w
::method xi_nsdateformatter_setAMSymbol_ unguarded
  use strict arg o, args
  o~data["half1"] = self~needText(args, 1, "setAMSymbol:"); return self~void
::method xi_nsdateformatter_setPMSymbol_ unguarded
  use strict arg o, args
  o~data["half2"] = self~needText(args, 1, "setPMSymbol:"); return self~void
::method xi_nsdateformatter_AMSymbol unguarded
  use strict arg o, args
  return self~ns(self~halfDay(o, 1))
::method xi_nsdateformatter_PMSymbol unguarded
  use strict arg o, args
  return self~ns(self~halfDay(o, 2))
::method monthWord private unguarded
  use strict arg o, m, short
  w = self~months~word(m); if \short then return w; if m = 9 then if self~british(o) then return "Sept"; return w~left(3)
::method wordsOf private unguarded
  use strict arg o, what, n = 0
  l = .array~new; if what == "m" then do i = 1 to 12; if n = 1 then l~append(self~months~word(i)~left(1)); else l~append(self~monthWord(o, i, n = 3)); end
  else do i = 1 to 7; w = self~weekDays~word(i); if n > 0 then w = w~left(n); l~append(w); end; return self~textsOf(l)
::method xi_nsdateformatter_monthSymbols unguarded
  use strict arg o, args
  return self~wordsOf(o, "m")
::method xi_nsdateformatter_shortMonthSymbols unguarded
  use strict arg o, args
  return self~wordsOf(o, "m", 3)
::method xi_nsdateformatter_weekdaySymbols unguarded
  use strict arg o, args
  return self~wordsOf(o, "w")
::method xi_nsdateformatter_shortWeekdaySymbols unguarded
  use strict arg o, args
  return self~wordsOf(o, "w", 3)
::method fields private unguarded                 /* letters with their count, and "'" text */
  use strict arg f
  r = .array~new; i = 1
  do while i <= f~length
    c = f~subchar(i)
    if c == "'" then do
      if f~substr(i + 1, 1) == "'" then do; r~append(.array~of("'", "'")); i = i + 2; iterate; end
      t = ""; i = i + 1; do while i <= f~length; if f~subchar(i) == "'" then do; if f~substr(i + 1, 1) \== "'" then leave; i = i + 1; end; t = t || f~subchar(i); i = i + 1; end
      i = i + 1; r~append(.array~of("'", t)); iterate
    end
    if \c~datatype("M") then do; r~append(.array~of("'", c)); i = i + 1; iterate; end
    n = 1; do while f~substr(i + n, 1) == c; n = n + 1; end; if "yYuMLdDFgEecahHkKmsSAZzOXxVGQqwW"~pos(c) = 0 then self~refuse("NOT_HERE", "the letter" c "in a date format"); r~append(.array~of(c, n)); i = i + n
  end
  return r
::method padded private unguarded
  use strict arg x, n
  if x < 0 then return "-" || self~padded(-x, n); return x~right(max(n, x~length), 0)
::method isoOffset private unguarded               /* +01, +0100, +01:00 */
  use strict arg s, n, z
  if z & s = 0 then return "Z"; a = abs(s); h = (a % 3600)~right(2, 0); m = (a // 3600 % 60)~right(2, 0); r = word("+ -", 1 + (s < 0)) || h
  select case n; when 1 then do; if m \= 0 then r = r || m; return r; end; when 2 then return r || m; when 4 then do; r = r || m; if s // 60 \= 0 then r = r || (abs(s) // 60)~right(2, 0); return r; end; otherwise r = r || ":" || m; end; if n > 4 & s // 60 \= 0 then r = r || ":" || (abs(s) // 60)~right(2, 0); return r
::method xi_nsdateformatter_stringFromDate_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return .OcV~new("@NSString", .nil)
  z = self~offsetOf(o); secs = args[1]~v~data~v; off = self~offAt(z, secs); t = self~clockOf(secs, off); s = ""; c0 = self~weekRules(o)
  do x over self~fields(self~formatOf(o))
    c = x[1]; n = x[2]
    select case c
      when "'" then s = s || n
      when "y", "u" then do; if n = 2 & c == "y" then s = s || (t[1] // 100)~right(2, 0); else s = s || self~padded(t[1], n); end
      when "Y" then do; y = self~weekIn(t, c0)[2]; if n = 2 then s = s || (y // 100)~right(2, 0); else s = s || self~padded(y, n)
        if y \= t[1] then self~note("WEEK_YEAR", "YYYY is the year the week belongs to:" y "for a day in" t[1] || "; yyyy is the year of the day"); end
      when "M", "L" then do; if n = 5 then s = s || self~months~word(t[2])~left(1); else if n > 2 then s = s || self~monthWord(o, t[2], n = 3); else s = s || self~padded(t[2], n); end
      when "d" then s = s || self~padded(t[3], n)
      when "D" then do; s = s || self~padded(self~dayInYear(t), n); if n < 3 & s~pos("'") = 0 then self~note("DAY_OF_YEAR", "D counts the days of the year; d is the day of the month"); end
      when "F" then s = s || self~padded((t[3] - 1) % 7 + 1, n)
      when "g" then s = s || self~padded(self~daysTo(t[1], t[2], t[3]) + 2440588, n)
      when "w" then s = s || self~padded(self~weekIn(t, c0)[1], n)
      when "W" then s = s || self~padded(self~weekIn(t, c0)[3], n)
      when "H" then s = s || self~padded(t[4], n)
      when "k" then s = s || self~padded((t[4] + 23) // 24 + 1, n)
      when "h" then s = s || self~padded((t[4] + 11) // 12 + 1, n)
      when "K" then s = s || self~padded(t[4] // 12, n)
      when "m" then s = s || self~padded(t[5], n)
      when "s" then s = s || self~padded(t[6], n)
      when "S" then s = s || (t[8]~right(3, 0) || "0"~copies(n))~left(n)
      when "A" then s = s || self~padded(((t[4] * 60 + t[5]) * 60 + t[6]) * 1000 + t[8], n)
      when "a" then do; w = self~halfDay(o, 1 + (t[4] >= 12)); if n = 5 then w = w~left(1)~lower; s = s || w; end
      when "E", "e", "c" then do
        if n < 3 & c \== "E" then do; k = (t[7] - c0[1] + 7) // 7 + 1; if c == "c" then n = 1; s = s || self~padded(k, n); end
        else do; w = self~weekDays~word(t[7]); if n = 5 then w = w~left(1); else if n = 6 then w = w~left(2); else if n \= 4 then w = w~left(3); s = s || w; end
      end
      when "G" then do; w = "AD"; if t[1] < 1 then w = "BC"; if n = 4 then w = word("Anno Before", 1 + (w == "BC")) word("Domini Christ", 1 + (w == "BC")); if n = 5 then w = w~left(1); s = s || w; end
      when "Q", "q" then do; q = (t[2] + 2) % 3; if n < 3 then s = s || self~padded(q, n); else if n = 3 then s = s || "Q" || q; else if n = 4 then s = s || word("1st 2nd 3rd 4th", q) "quarter"; else s = s || q; end
      when "Z" then do; if n < 4 then s = s || self~isoOffset(off, 4, .false); else if n = 4 then s = s || self~gmtShort(off, .true); else s = s || self~isoOffset(off, 5, .true); end
      when "z" then s = s || self~zoneWords(z, secs, n > 3, self~british(o))
      when "O" then s = s || self~gmtShort(off, n > 3)
      when "X" then s = s || self~isoOffset(off, n, .true)
      when "x" then s = s || self~isoOffset(off, n, .false)
      when "V" then do; if n < 2 | n > 3 then self~refuse("NOT_HERE", "V" || "V"~copies(n - 1) "in a date format"); w = self~nameOfZone(z); if n = 3 then do; if z~datatype("W") then self~refuse("NOT_HERE", "VVV for a zone without a city"); w = w~substr(w~lastPos("/") + 1)~translate(" ", "_"); end; s = s || w; end
      otherwise nop
    end
  end
  return self~ns(s)
/* what stands at p: [its number, where it ends] or .nil */
::method anOffset private unguarded
  use strict arg s, p, colon
  if s~substr(p, 1) == "Z" then return .array~of(0, p + 1); g = "+-"~pos(s~substr(p, 1)); if g = 0 then return .nil
  if s~substr(p, 1) == "" then return .nil; d = s~verify("0123456789:", "N", p + 1); if d = 0 then d = s~length + 1; w = s~substr(p + 1, d - p - 1); e = d
  if w~pos(":") > 0 then parse var w h ":" m; else do; h = w~left(2); m = w~substr(3); if m == "" then m = 0; end
  if \h~datatype("W") | \m~datatype("W") then return .nil; if h > 23 | m > 59 | h~length > 2 | m~length > 2 then return .nil
  v = h * 3600 + m * 60; if g = 2 then v = -v; return .array~of(v, e)
::method aZone private unguarded
  use strict arg s, p
  e = s~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz/_", "N", p); if e = 0 then e = s~length + 1; w = s~substr(p, e - p); if w == "" then return self~anOffset(s, p, .true)
  if (w == "GMT" | w == "UTC") & "+-"~pos(s~substr(e, 1)) > 0 & e <= s~length then do; x = self~anOffset(s, e, .true); return x; end
  if w == "Z" | w == "GMT" | w == "UTC" then return .array~of(0, e); if .OcZones~known(w) then return .array~of(w, e)
  z = self~byAbbreviation(w); if z == "" then return .nil; a = .OcZones~at(z, 1767225600); b = .OcZones~at(z, 1782864000)      /* the abbreviation says summer or winter, whatever the date */
  if a[3] == w then return .array~of(a[1], e); if b[3] == w then return .array~of(b[1], e); if wordpos(w, "BST CEST EEST WEST NZDT") > 0 then return .array~of(max(a[1], b[1]), e); return .array~of(min(a[1], b[1]), e)
::method xi_nsdateformatter_dateFromString_ unguarded
  use strict arg o, args
  none = .OcV~new("@NSDate", .nil); s = self~text(args[1]~v); if args[1]~v == .nil then return none
  numeric digits 40; f = self~formatOf(o); if f == "" then return none
  l = self~fields(f); z = .nil; do x over l; if wordpos(x[1], "Z X x z O V") > 0 & \o~data~hasIndex("off") then z = self~usualZone; end; if z == .nil then z = self~offsetOf(o); y = 2000; mo = 1; d = 1; h = 0; mi = 0; sec = 0; ms = 0; pm = -1; p = 1; wd = 0; doy = 0; q = 0; l = self~fields(f); s = s~changeStr("e280af"x, " "); half = .false; week = .false
  do i = 1 to l~items
    x = l[i]; c = x[1]; n = x[2]
    if c == "'" then do
      n = n~changeStr("e280af"x, " ")
      if n~strip == "" & n \== "" then do; if s~substr(p, 1) \== " " then return none; do while s~substr(p, 1) == " " & p <= s~length; p = p + 1; end; iterate; end
      if s~substr(p, n~length) \== n then return none; p = p + n~length; iterate
    end
    if c == "a" then do
      hit = .false; do k = 1 to 2; w = self~halfDay(o, k); if s~substr(p, w~length)~upper == w~upper then do; pm = k - 1; p = p + w~length; hit = .true; leave; end; end; if \hit then return none; iterate
    end
    if (wordpos(c, "M L") > 0 & n > 2) | c == "E" | (wordpos(c, "e c") > 0 & n > 2) then do
      m = wordpos(c, "M L") > 0; k = 0; top = 7; if m then top = 12
      do full over .array~of(.true, .false); do j = 1 to top; if m then w = self~monthWord(o, j, \full); else do; w = self~weekDays~word(j); if \full then w = w~left(3); end; if s~substr(p, w~length)~lower == w~lower then do; k = j; p = p + w~length; leave full; end; end; end
      if k = 0 then return none; if m then mo = k; else wd = k; iterate
    end
    if c == "G" then do; if s~substr(p, 2)~upper \== "AD" then return none; p = p + 2; iterate; end
    if wordpos(c, "Z X x z O V") > 0 then do; r = .nil; if p <= s~length then r = self~aZone(s, p); if r == .nil then return none; z = r[1]; p = r[2]; iterate; end
    if wordpos(c, "Y w W Q q F g A k K u") > 0 then do; if wordpos(c, "k K u") = 0 then self~refuse("NOT_HERE", "reading a date with the letter" c "in its format"); end
    if s~substr(p, 1) == " " & p <= s~length then do; do while s~substr(p, 1) == " " & p <= s~length; p = p + 1; end; end
    e = s~verify("0123456789", "N", p); if e = 0 then e = s~length + 1; k = e - p; if i < l~items then if l[i + 1][1] \== "'" & wordpos(l[i + 1][1], "a Z X x z E O V G") = 0 then k = min(k, n); if k = 0 | p > s~length then return none
    v = s~substr(p, k) + 0; p = p + k
    select case c
      when "y", "u" then do; y = v; if n = 2 & k = 2 & c == "y" then do; now = self~wall(z, self~dateNow)[1]; y = (now - 80) % 100 * 100 + v; if y <= now - 80 then y = y + 100; end; end      /* from 80 years ago on */
      when "M", "L" then mo = v; when "d" then d = v; when "D" then doy = v; when "H" then do; h = v; end; when "h" then do; h = v; half = .true; if v < 1 | v > 12 then return none; end
      when "k" then do; if v < 1 | v > 24 then return none; h = v // 24; end; when "K" then do; if v > 11 then return none; h = v; half = .true; end
      when "m" then mi = v; when "s" then sec = v
      when "S" then ms = (v~right(k, 0) || "000")~left(3)
      otherwise nop
    end
  end
  if s~substr(p)~strip \== "" & p <= s~length then return none
  if half then h = h // 12; if pm >= 0 then do; if half then h = h + 12 * pm; end
  if mo < 1 | mo > 12 | d < 1 | h > 23 | mi > 59 | sec > 59 then return none
  if doy > 0 then do; if doy > self~daysTo(y + 1, 1, 1) - self~daysTo(y, 1, 1) then return none; day = self~daysTo(y, 1, 1) + doy - 1; end
  else do; last = self~daysTo(y, mo + 1, 1) - self~daysTo(y, mo, 1); if d > last then return none; day = self~daysTo(y, mo, d); end
  if wd > 0 then do; has = .false; do x over l; if wordpos(x[1], "d D") > 0 then has = .true; end; if \has then day = day + (wd - 1 - (day + 4) // 7 + 7) // 7; else if (day + 4) // 7 + 1 \= wd then self~note("WEEKDAY_WRONG", "the text says" self~weekDays~word(wd) "and that day is a" self~weekDays~word((day + 4) // 7 + 1) || ": what an NSDateFormatter makes of it is not promised"); end
  r = self~fromWall(z, day * 86400 + h * 3600 + mi * 60 + sec + ms / 1000, .true)
  if r[2] == "SKIPPED" then do; self~note("TIME_SKIPPED", "the clocks were put forward: this time of day does not exist, and the formatter answers nil"); return none; end
  if r[2] == "TWICE" then self~note("TIME_TWICE", "the clocks were put back: this time of day comes twice, and here it is the second")
  return self~dated(r[1])
::method xi_nsiso8601dateformatter_setTimeZone_ unguarded
  use strict arg o, args
  if args[1]~v \== .nil then self~inner(o)~data["off"] = self~zoneSpec(args[1]); else self~inner(o)~data["off"] = 0; return self~void
::method xi_nsiso8601dateformatter_stringFromDate_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return .OcV~new("@NSString", .nil); f = self~inner(o)
  return self~ns(self~text(self~send(.OcV~new("@", f), "stringFromDate:", args)~v) || self~isoOffset(self~offAt(f~data["off"], args[1]~v~data~v), 3, .true))

/* ---- calendars ---- */
::constant dateUnits "2 era 4 year 8 month 16 day 32 hour 64 minute 128 second 512 weekday 1024 weekdayOrdinal 2048 quarter 4096 weekOfMonth 8192 weekOfYear 16384 yearForWeekOfYear 32768 nanosecond"
::method unitName private unguarded
  use strict arg u
  p = self~dateUnits~wordpos(u); if p // 2 = 0 then self~refuse("NOT_HERE", "the calendar unit" u); return self~dateUnits~word(p + 1)
::method weekRules private unguarded               /* [the first day of a week, the days a first week must have] */
  use strict arg o
  if self~kindOf(o, "NSDateFormatter") then if o~data~hasIndex("calendar") then return self~weekRules(o~data["calendar"])
  f = 1; m = 1; n = self~placeOf(o)~translate("_", "-")~substr(4, 2); if wordpos(n, "GB IE") > 0 then do; f = 2; m = 4; end; if wordpos(n, "AU NZ") > 0 then f = 2
  if o~data~hasIndex("iso") then do; f = 2; m = 4; end
  if o~data~hasIndex("first") then f = o~data["first"]; if o~data~hasIndex("least") then m = o~data["least"]; return .array~of(f, m)
::method dayInYear private unguarded
  use strict arg t
  return self~daysTo(t[1], t[2], t[3]) - self~daysTo(t[1], 1, 1) + 1
::method yearDays private unguarded
  use strict arg y
  return self~daysTo(y + 1, 1, 1) - self~daysTo(y, 1, 1)
::method weekNumber private unguarded
  use strict arg n, wd, c                          /* which week the n-th day of a year or month is in, a day of the week wd */
  s = (wd - c[1] - n + 1) // 7; if s < 0 then s = s + 7; w = (n + s - 1) % 7; if 7 - s >= c[2] then w = w + 1; return w
::method weekIn private unguarded                  /* week of the year, the year it belongs to, week of the month */
  use strict arg t, c
  n = self~dayInYear(t); y = t[1]; w = self~weekNumber(n, t[7], c)
  if w = 0 then do; y = y - 1; w = self~weekNumber(n + self~yearDays(y), t[7], c); end
  else do; last = self~yearDays(y); if n >= last - 5 then do; r = (t[7] + 7 - c[1]) // 7; e = (r + last - n) // 7; if 6 - e >= c[2] & n + 7 - r > last then do; w = 1; y = y + 1; end; end; end
  return .array~of(w, y, self~weekNumber(t[3], t[7], c))
::method aCalendar private unguarded
  use strict arg o, id
  if wordpos(id, "gregorian iso8601") = 0 then self~refuse("NOT_HERE", "a calendar other than the Gregorian"); self~boxFor("NSCalendar", o); if id == "iso8601" then o~data["iso"] = 1; return .OcV~new("@NSCalendar", o)
::method xi_nscalendar_initWithCalendarIdentifier_ unguarded
  use strict arg o, args
  return self~aCalendar(o, self~text(args[1]~v))
::method xc_nscalendar_autoupdatingCurrentCalendar unguarded
  use strict arg c, args
  return self~xc_nscalendar_currentCalendar(c, args)
::method xi_nscalendar_calendarIdentifier unguarded
  use strict arg o, args
  return self~ns(word("gregorian iso8601", 1 + o~data~hasIndex("iso")))
::method xi_nscalendar_locale unguarded
  use strict arg o, args
  return self~localeOf(o)
::method xi_nscalendar_setLocale_ unguarded
  use strict arg o, args
  self~localeFor(o, args[1]~v); return self~void
::method xi_nscalendar_setTimeZone_ unguarded
  use strict arg o, args
  o~data["off"] = self~zoneSpec(args[1]); return self~void
::method xi_nscalendar_timeZone unguarded
  use strict arg o, args
  return self~zoneFor(self~offsetOf(o))
::method xi_nscalendar_firstWeekday unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~weekRules(o)[1])
::method xi_nscalendar_setFirstWeekday_ unguarded
  use strict arg o, args
  o~data["first"] = self~convert(args[1], "ulong"); return self~void
::method xi_nscalendar_minimumDaysInFirstWeek unguarded
  use strict arg o, args
  return .OcV~new("ulong", self~weekRules(o)[2])
::method xi_nscalendar_setMinimumDaysInFirstWeek_ unguarded
  use strict arg o, args
  o~data["least"] = self~convert(args[1], "ulong"); return self~void
::method xi_nscalendar_monthSymbols unguarded
  use strict arg o, args
  return self~wordsOf(o, "m")
::method xi_nscalendar_shortMonthSymbols unguarded
  use strict arg o, args
  return self~wordsOf(o, "m", 3)
::method xi_nscalendar_veryShortMonthSymbols unguarded
  use strict arg o, args
  return self~wordsOf(o, "m", 1)
::method xi_nscalendar_weekdaySymbols unguarded
  use strict arg o, args
  return self~wordsOf(o, "w")
::method xi_nscalendar_shortWeekdaySymbols unguarded
  use strict arg o, args
  return self~wordsOf(o, "w", 3)
::method xi_nscalendar_veryShortWeekdaySymbols unguarded
  use strict arg o, args
  return self~wordsOf(o, "w", 1)
::method xi_nscalendar_AMSymbol unguarded
  use strict arg o, args
  return self~ns(self~halfDay(o, 1))
::method xi_nscalendar_PMSymbol unguarded
  use strict arg o, args
  return self~ns(self~halfDay(o, 2))
::method xi_nscalendar_copy unguarded
  use strict arg o, args
  n = self~create("NSCalendar"); self~boxFor("NSCalendar", n); do k over o~data~allIndexes; if o~data[k]~isA(.OcObject) then self~put2(n, k, o~data[k]); else n~data[k] = o~data[k]; end
  if self~arc then self~later(n); return .OcV~new("@NSCalendar", n)
::method xi_nscalendar_isEqual_ unguarded
  use strict arg o, args
  b = args[1]~v; if \b~isA(.OcObject) then return self~bool(.false); if b == o then return self~bool(.true); if b~cls~name \== "NSCalendar" then return self~bool(.false)
  return self~bool(self~offsetOf(o) == self~offsetOf(b) & o~data~hasIndex("iso") = b~data~hasIndex("iso") & self~weekRules(o)~toString("L", " ") == self~weekRules(b)~toString("L", " ") & self~placeOf(o) == self~placeOf(b))
::method xi_nscalendar_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", 4)
/* the units a mask names, out of a time on the wall */
::method partsAt private unguarded
  use strict arg o, z, secs, w
  t = self~wall(z, secs); r = self~boxFor("NSDateComponents"); c = .nil; numeric digits 40
  do i = 1 to self~dateUnits~words by 2
    u = self~dateUnits~word(i); if w % u // 2 = 0 then iterate; w = w - u; k = self~dateUnits~word(i + 1)
    select case k
      when "era" then v = 1; when "year" then v = t[1]; when "month" then v = t[2]; when "day" then v = t[3]; when "hour" then v = t[4]; when "minute" then v = t[5]; when "second" then v = t[6]; when "weekday" then v = t[7]
      when "weekdayOrdinal" then v = (t[3] - 1) % 7 + 1; when "quarter" then v = (t[2] + 2) % 3
      when "nanosecond" then v = ((secs - secs~floor) * 1000000000)~trunc
      otherwise do; if c == .nil then c = self~weekIn(t, self~weekRules(o)); v = c[wordpos(k, "weekOfYear yearForWeekOfYear weekOfMonth")]; end
    end
    r~data[k] = v
  end
  if w % 1048576 // 2 = 1 then do; self~put2(r, "calendar", o); w = w - 1048576; end
  if w % 2097152 // 2 = 1 then do; self~put2(r, "timeZone", self~zoneFor(z)~v); w = w - 2097152; end
  if w \= 0 then self~refuse("NOT_HERE", "the calendar unit" w); return r
::method xi_nscalendar_components_fromDate_ unguarded
  use strict arg o, args
  return .OcV~new("@NSDateComponents", self~partsAt(o, self~offsetOf(o), self~dateArg(args[2], "components:fromDate:"), args[1]~v))
::method xi_nscalendar_componentsInTimeZone_fromDate_ unguarded
  use strict arg o, args
  return .OcV~new("@NSDateComponents", self~partsAt(o, self~zoneSpec(args[1]), self~dateArg(args[2], "componentsInTimeZone:fromDate:"), 3210238))
::method xi_nscalendar_component_fromDate_ unguarded
  use strict arg o, args
  k = self~unitName(args[1]~v); return .OcV~new("long", self~partsAt(o, self~offsetOf(o), self~dateArg(args[2], "component:fromDate:"), args[1]~v)~data[k])
::method given private unguarded
  use strict arg p, values
  do i = 1 to p~items; if p[i]~v \== .nil then self~store(self~pointed(p[i]), .OcV~new("long", values[i])); end; return self~void
::method xi_nscalendar_getEra_year_month_day_fromDate_ unguarded
  use strict arg o, args
  t = self~wall(self~offsetOf(o), self~dateArg(args[5], "getEra:..")); return self~given(args~section(1, 4), .array~of(1, t[1], t[2], t[3]))
::method xi_nscalendar_getHour_minute_second_nanosecond_fromDate_ unguarded
  use strict arg o, args
  s = self~dateArg(args[5], "getHour:.."); t = self~wall(self~offsetOf(o), s); return self~given(args~section(1, 4), .array~of(t[4], t[5], t[6], ((s - s~floor) * 1000000000)~trunc))
/* components to days since 1970, by the calendar o */
::method dayFor private unguarded
  use strict arg o, d
  has = .directory~new; do k over .array~of("year", "month", "day", "weekday", "weekdayOrdinal", "weekOfYear", "weekOfMonth", "yearForWeekOfYear"); has[k] = d~hasIndex(k); end
  y = 1; if has["year"] then y = d["year"]; m = 1; if has["month"] then m = d["month"]; c = self~weekRules(o)
  if has["weekOfYear"] | has["yearForWeekOfYear"] & \has["month"] & \has["day"] then if \has["day"] then do
    if has["yearForWeekOfYear"] then y = d["yearForWeekOfYear"]; w = 1; if has["weekOfYear"] then w = d["weekOfYear"]
    a = self~daysTo(y, 1, 1); wd = (a + 4) // 7; if wd < 0 then wd = wd + 7; s = (wd + 1 - c[1] + 7) // 7; a = a - s; if 7 - s < c[2] then a = a + 7
    k = c[1]; if has["weekday"] then k = d["weekday"]; return a + (w - 1) * 7 + (k - c[1] + 7) // 7
  end
  if has["weekday"] & has["weekdayOrdinal"] & \has["day"] then do
    n = d["weekdayOrdinal"]; a = self~daysTo(y, m, 1); if n < 0 then do; a = self~daysTo(y, m + 1, 1); wd = (a + 4) // 7 + 1; return a + (d["weekday"] - wd + 7) // 7 + n * 7; end
    wd = (a + 4) // 7 + 1; if wd < 1 then wd = wd + 7; return a + (d["weekday"] - wd + 7) // 7 + (n - 1) * 7
  end
  if has["weekOfMonth"] & \has["day"] then do
    a = self~daysTo(y, m, 1); wd = (a + 4) // 7 + 1; if wd < 1 then wd = wd + 7; s = (wd - c[1] + 7) // 7; a = a - s; if 7 - s < c[2] then a = a + 7; k = c[1]; if has["weekday"] then k = d["weekday"]; return a + (d["weekOfMonth"] - 1) * 7 + (k - c[1] + 7) // 7
  end
  day = 1; if has["day"] then day = d["day"]; r = self~daysTo(y, m, 1) + day - 1
  if has["weekday"] & has["day"] then do; wd = (r + 4) // 7 + 1; if wd < 1 then wd = wd + 7; if wd \= d["weekday"] then self~note("WEEKDAY_WRONG", "the components say weekday" d["weekday"] "and that day has weekday" wd || ": the day counts here"); end
  return r
::method secsFor private unguarded
  use strict arg o, d
  numeric digits 40; z = self~offsetOf(o); if d~hasIndex("timeZone") then z = self~specOf(d["timeZone"])
  s = self~dayFor(o, d) * 86400; do w over .array~of("hour 3600", "minute 60", "second 1"); parse var w k n; if d~hasIndex(k) then s = s + d[k] * n; end
  if d~hasIndex("nanosecond") then s = s + d["nanosecond"] / 1000000000; return self~timeOf(z, s)
::method xi_nscalendar_dateFromComponents_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then return .OcV~new("@NSDate", .nil); return self~dated(self~secsFor(o, args[1]~v~data))
::method xi_nscalendar_dateWithEra_year_month_day_hour_minute_second_nanosecond_ unguarded
  use strict arg o, args
  d = .directory~new; do i = 2 to 8; d[word("era year month day hour minute second nanosecond", i)] = self~convert(args[i], "long"); end; return self~dated(self~secsFor(o, d))
::method onBy private unguarded                /* later by so many years and months, on the same day or the last there is; the clock on the wall stays */
  use strict arg secs, z, years, months, days = 0
  numeric digits 40; if years = 0 & months = 0 & days = 0 then return secs
  off = self~offAt(z, secs); t = self~clockOf(secs, off); m = t[2] + months; y = t[1] + years; local = secs + off - self~daysTo(t[1], t[2], t[3]) * 86400; day = t[3]
  if years \= 0 | months \= 0 then day = min(day, self~daysTo(y, m + 1, 1) - self~daysTo(y, m, 1))
  local = (self~daysTo(y, m, 1) + day - 1 + days) * 86400 + local; r = self~fromWall(z, local); if r[2] == "TWICE" & local - off = max(r[1], self~fromWall(z, local, .true)[1]) then return local - off
  return self~timeOf(z, local)
::method xi_nscalendar_dateByAddingComponents_toDate_options_ unguarded
  use strict arg o, args
  numeric digits 40; if args[1]~v == .nil then return args[2]; d = args[1]~v~data; g = .directory~new; do w over .array~of("year", "month", "day", "hour", "minute", "second", "weekOfYear", "weekOfMonth", "quarter", "nanosecond", "yearForWeekOfYear", "weekday", "weekdayOrdinal"); g[w] = 0; if d~hasIndex(w) then g[w] = d[w]; end
  z = self~offsetOf(o); at = self~dateArg(args[2], "dateByAddingComponents:toDate:options:")
  at = self~onBy(at, z, g["year"] + g["yearForWeekOfYear"], 0)      /* the years first, then the months: a 29 February is a 28th in between */
  at = self~onBy(at, z, 0, g["month"] + g["quarter"] * 3); at = self~onBy(at, z, 0, 0, g["day"] + g["weekday"] + (g["weekOfYear"] + g["weekOfMonth"] + g["weekdayOrdinal"]) * 7)
  return self~dated(at + g["hour"] * 3600 + g["minute"] * 60 + g["second"] + g["nanosecond"] / 1000000000)
::method xi_nscalendar_dateByAddingUnit_value_toDate_options_ unguarded
  use strict arg o, args
  k = self~unitName(args[1]~v); if k == "era" then self~refuse("NOT_HERE", "adding eras"); r = self~boxFor("NSDateComponents"); r~data[k] = self~convert(args[2], "long")
  return self~xi_nscalendar_dateByAddingComponents_toDate_options_(o, .array~of(.OcV~new("@", r), args[3], args[4]))
::method between private unguarded                 /* a mask of units between two times */
  use strict arg o, w, a, b
  numeric digits 40; z = self~offsetOf(o); r = self~boxFor("NSDateComponents"); sign = 1; if b < a then sign = -1; at = a
  do u over .array~of(4, 8, 2048, 8192, 4096, 16, 32, 64, 128, 32768)
    if w % u // 2 = 0 then iterate; w = w - u; k = self~unitName(u)
    if u >= 32 & wordpos(u, "2048 4096 8192") = 0 then do
      size = word("3600 60 1", wordpos(k, "hour minute second")); if k == "nanosecond" then n = ((b - at) * 1000000000)~trunc; else do; n = (b - at) % size; at = at + n * size; end
      r~data[k] = n; iterate
    end
    f = self~wall(z, at); t = self~wall(z, b)
    select case k
      when "year" then n = t[1] - f[1]; when "month" then n = (t[1] - f[1]) * 12 + t[2] - f[2]; when "quarter" then n = ((t[1] - f[1]) * 12 + t[2] - f[2]) % 3
      when "day" then n = self~daysTo(t[1], t[2], t[3]) - self~daysTo(f[1], f[2], f[3]); otherwise n = (self~daysTo(t[1], t[2], t[3]) - self~daysTo(f[1], f[2], f[3])) % 7
    end
    do while n * sign > 0; if (self~stepOn(at, z, k, n) - b) * sign <= 0 then leave; n = n - sign; end
    if n * sign < 0 then n = 0; r~data[k] = n; at = self~stepOn(at, z, k, n)
  end
  if w \= 0 then self~refuse("NOT_HERE", "the calendar unit" w "between dates"); return .OcV~new("@NSDateComponents", r)
::method stepOn private unguarded
  use strict arg at, z, k, n
  select case k; when "year" then return self~onBy(at, z, n, 0); when "month" then return self~onBy(at, z, 0, n); when "quarter" then return self~onBy(at, z, 0, 3 * n); when "day" then return self~onBy(at, z, 0, 0, n); otherwise return self~onBy(at, z, 0, 0, 7 * n); end
::method xi_nscalendar_components_fromDate_toDate_options_ unguarded
  use strict arg o, args
  return self~between(o, args[1]~v, self~dateArg(args[2], "components:fromDate:toDate:options:"), self~dateArg(args[3], "components:fromDate:toDate:options:"))
::method xi_nscalendar_components_fromDateComponents_toDateComponents_options_ unguarded
  use strict arg o, args
  return self~between(o, args[1]~v, self~secsFor(o, args[2]~v~data), self~secsFor(o, args[3]~v~data))
::method beginning private unguarded               /* where the unit a time is in begins */
  use strict arg o, k, secs
  numeric digits 40; z = self~offsetOf(o); t = self~wall(z, secs); d = self~daysTo(t[1], t[2], t[3])
  select case k
    when "year" then d = self~daysTo(t[1], 1, 1); when "month" then d = self~daysTo(t[1], t[2], 1); when "quarter" then d = self~daysTo(t[1], (t[2] + 2) % 3 * 3 - 2, 1); when "day", "weekday" then nop
    when "weekOfYear", "weekOfMonth" then d = d - (t[7] - self~weekRules(o)[1] + 7) // 7
    when "hour" then return secs~floor - t[5] * 60 - t[6]; when "minute" then return secs~floor - t[6]; when "second" then return secs~floor; when "nanosecond" then return secs
    otherwise self~refuse("NOT_HERE", "where a" k "begins")
  end
  return self~fromWall(z, d * 86400)[1]
::method xi_nscalendar_startOfDayForDate_ unguarded
  use strict arg o, args
  return self~dated(self~beginning(o, "day", self~dateArg(args[1], "startOfDayForDate:")))
::method sameUnit private unguarded
  use strict arg o, k, a, b
  return (self~beginning(o, k, a) - self~beginning(o, k, b))~sign
::method xi_nscalendar_isDate_inSameDayAsDate_ unguarded
  use strict arg o, args
  return self~bool(self~sameUnit(o, "day", self~dateArg(args[1], "isDate:.."), self~dateArg(args[2], "isDate:..")) = 0)
::method xi_nscalendar_isDate_equalToDate_toUnitGranularity_ unguarded
  use strict arg o, args
  return self~bool(self~sameUnit(o, self~unitName(args[3]~v), self~dateArg(args[1], "isDate:.."), self~dateArg(args[2], "isDate:..")) = 0)
::method xi_nscalendar_compareDate_toDate_toUnitGranularity_ unguarded
  use strict arg o, args
  return .OcV~new("long", self~sameUnit(o, self~unitName(args[3]~v), self~dateArg(args[1], "compareDate:.."), self~dateArg(args[2], "compareDate:..")))
::method daysFromNow private unguarded
  use strict arg o, x
  z = self~offsetOf(o); a = self~wall(z, self~dateArg(x, "isDateIn..")); b = self~wall(z, self~dateNow); return self~daysTo(a[1], a[2], a[3]) - self~daysTo(b[1], b[2], b[3])
::method xi_nscalendar_isDateInToday_ unguarded
  use strict arg o, args
  return self~bool(self~daysFromNow(o, args[1]) = 0)
::method xi_nscalendar_isDateInTomorrow_ unguarded
  use strict arg o, args
  return self~bool(self~daysFromNow(o, args[1]) = 1)
::method xi_nscalendar_isDateInYesterday_ unguarded
  use strict arg o, args
  return self~bool(self~daysFromNow(o, args[1]) = -1)
::method xi_nscalendar_isDateInWeekend_ unguarded
  use strict arg o, args
  return self~bool(wordpos(self~wall(self~offsetOf(o), self~dateArg(args[1], "isDateInWeekend:"))[7], "1 7") > 0)
::method unitLength private unguarded
  use strict arg o, k, start
  z = self~offsetOf(o); select case k; when "hour" then return 3600; when "minute" then return 60; when "second" then return 1; when "weekOfYear", "weekOfMonth" then k = "week"; when "weekday" then k = "day"; otherwise nop; end
  return self~stepOn(start, z, k, 1) - start
::method xi_nscalendar_rangeOfUnit_startDate_interval_forDate_ unguarded
  use strict arg o, args
  k = self~unitName(args[1]~v); s = self~beginning(o, k, self~dateArg(args[4], "rangeOfUnit:..")); if args[2]~v \== .nil then self~store(self~pointed(args[2]), self~dated(s)); if args[3]~v \== .nil then self~store(self~pointed(args[3]), .OcV~new("double", self~unitLength(o, k, s))); return self~bool(.true)
::method xi_nscalendar_rangeOfUnit_inUnit_forDate_ unguarded
  use strict arg o, args
  a = self~unitName(args[1]~v); b = self~unitName(args[2]~v); t = self~wall(self~offsetOf(o), self~dateArg(args[3], "rangeOfUnit:..")); c = self~weekRules(o); len = self~daysTo(t[1], t[2] + 1, 1) - self~daysTo(t[1], t[2], 1)
  select case a "in" b
    when "day in month" then return self~range2(1, len)
    when "day in year" then return self~range2(1, self~yearDays(t[1])); when "month in year" then return self~range2(1, 12); when "month in quarter" then return self~range2((t[2] + 2) % 3 * 3 - 2, 3); when "quarter in year" then return self~range2(1, 4)
    when "hour in day" then return self~range2(0, 24); when "minute in hour", "second in minute" then return self~range2(0, 60); when "weekday in weekOfYear", "weekday in weekOfMonth", "weekday in month", "weekday in year" then return self~range2(1, 7)
    when "weekOfMonth in month" then do; wd = (t[7] - t[3] + 1) // 7; if wd < 1 then wd = wd + 7; f = self~weekNumber(1, wd, c); wl = (wd + len - 2) // 7 + 1; return self~range2(f, self~weekNumber(len, wl, c) - f + 1); end
    otherwise self~refuse("NOT_HERE", "the range of" a "in" b)
  end
::method xi_nscalendar_minimumRangeOfUnit_ unguarded
  use strict arg o, args
  return self~widest(args[1]~v, "1 1 12 28 24 60 60 7 4 4 4 52")
::method xi_nscalendar_maximumRangeOfUnit_ unguarded
  use strict arg o, args
  return self~widest(args[1]~v, "1 1 12 31 24 60 60 7 5 4 6 53")
::method widest private unguarded
  use strict arg u, sizes
  k = self~unitName(u); i = wordpos(k, "era year month day hour minute second weekday weekdayOrdinal quarter weekOfMonth weekOfYear"); if i = 0 | i < 3 then self~refuse("NOT_HERE", "the range of" k)
  return self~range2(wordpos(k, "hour minute second") = 0, sizes~word(i))
::method xi_nscalendar_ordinalityOfUnit_inUnit_forDate_ unguarded
  use strict arg o, args
  a = self~unitName(args[1]~v); b = self~unitName(args[2]~v); t = self~wall(self~offsetOf(o), self~dateArg(args[3], "ordinalityOfUnit:..")); c = self~weekRules(o); w = self~weekIn(t, c)
  select case a "in" b
    when "day in month" then n = t[3]; when "day in year" then n = self~dayInYear(t); when "month in year" then n = t[2]; when "quarter in year" then n = (t[2] + 2) % 3; when "hour in day" then n = t[4] + 1; when "minute in hour" then n = t[5] + 1; when "second in minute" then n = t[6] + 1
    when "minute in day" then n = t[4] * 60 + t[5] + 1; when "second in day" then n = (t[4] * 60 + t[5]) * 60 + t[6] + 1; when "weekOfYear in year" then n = w[1]; when "weekOfMonth in month" then n = w[3]; when "day in weekOfYear", "weekday in weekOfYear", "day in weekOfMonth" then n = (t[7] - c[1] + 7) // 7 + 1
    when "day in era" then n = self~daysTo(t[1], t[2], t[3]) - self~daysTo(1, 1, 1) + 1
    otherwise self~refuse("NOT_HERE", "the place of a" a "in" b)
  end
  return .OcV~new("ulong", n)
::method xi_nscalendar_dateBySettingHour_minute_second_ofDate_options_ unguarded
  use strict arg o, args
  z = self~offsetOf(o); t = self~wall(z, self~dateArg(args[4], "dateBySettingHour:..")); h = self~convert(args[1], "long"); m = self~convert(args[2], "long"); s = self~convert(args[3], "long")
  if h < 0 | h > 23 | m < 0 | m > 59 | s < 0 | s > 59 then return .OcV~new("@NSDate", .nil); return self~dated(self~timeOf(z, self~daysTo(t[1], t[2], t[3]) * 86400 + h * 3600 + m * 60 + s))
/* the next time all the components given are met: units below the smallest one given are at their beginning */
::method nextLike private unguarded
  use strict arg o, d, from, opt
  numeric digits 40; z = self~offsetOf(o); back = opt % 4 // 2 = 1; none = .OcV~new("@NSDate", .nil); step = 1; if back then step = -1
  do k over d~allIndexes; if wordpos(k, "year month day weekday weekdayOrdinal hour minute second nanosecond") = 0 then self~refuse("NOT_HERE", "looking for a date by" k); end
  days = .false; do k over .array~of("year", "month", "day", "weekday", "weekdayOrdinal"); if d~hasIndex(k) then days = .true; end
  g = .array~new; do k over .array~of("hour", "minute", "second"); if d~hasIndex(k) then g~append(d[k]); else g~append(.nil); end
  if days & g[1] == .nil & g[2] == .nil & g[3] == .nil then g = .array~of(0, 0, 0)
  if g[3] == .nil then g[3] = 0; if g[2] == .nil & g[1] \== .nil then g[2] = 0; if days & g[1] == .nil & g[2] \== .nil then nop
  if g[1] \== .nil then if g[1] < 0 | g[1] > 23 then return none; if g[2] \== .nil then if g[2] < 0 | g[2] > 59 then return none; if g[3] < 0 | g[3] > 59 then return none
  t = self~wall(z, from); day = self~daysTo(t[1], t[2], t[3])
  do i = 0 to 15000
    if days then do
      a = self~dayOf(day); wd = (day + 4) // 7 + 1; if wd < 1 then wd = wd + 7; hit = .true
      if d~hasIndex("year") then do; if a[1] \= d["year"] then do; if (d["year"] - a[1]) * step < 0 then return none; hit = .false; end; end
      if d~hasIndex("month") then if a[2] \= d["month"] then hit = .false; if d~hasIndex("day") then if a[3] \= d["day"] then hit = .false
      if d~hasIndex("weekday") then if wd \= d["weekday"] then hit = .false; if d~hasIndex("weekdayOrdinal") then if (a[3] - 1) % 7 + 1 \= d["weekdayOrdinal"] then hit = .false
      if \hit then do; day = day + step; iterate; end
    end
    lh = 0; hh = 23; if g[1] \== .nil then do; lh = g[1]; hh = g[1]; end; if back then do; x = lh; lh = hh; hh = x; end
    do h = lh to hh by step
      lm = 0; hm = 59; if g[2] \== .nil then do; lm = g[2]; hm = g[2]; end; if back then do; x = lm; lm = hm; hm = x; end
      do m = lm to hm by step
        r = self~fromWall(z, day * 86400 + h * 3600 + m * 60 + g[3]); if (r[1] - from) * step <= 0 then iterate
        if r[2] == "SKIPPED" then do; self~note("TIME_SKIPPED", "the clocks were put forward: this time of day does not exist that day, and the next one that does is given"); if opt % 2 // 2 = 1 then iterate; r[1] = .OcZones~nextAfter(z, r[1] - 86400); end
        return self~dated(r[1])
      end
    end
    day = day + step
  end
  return none
::method xi_nscalendar_nextDateAfterDate_matchingComponents_options_ unguarded
  use strict arg o, args
  return self~nextLike(o, args[2]~v~data, self~dateArg(args[1], "nextDateAfterDate:.."), args[3]~v)
::method xi_nscalendar_nextDateAfterDate_matchingUnit_value_options_ unguarded
  use strict arg o, args
  d = .directory~new; d[self~unitName(args[2]~v)] = self~convert(args[3], "long"); return self~nextLike(o, d, self~dateArg(args[1], "nextDateAfterDate:.."), args[4]~v)
::method xi_nscalendar_nextDateAfterDate_matchingHour_minute_second_options_ unguarded
  use strict arg o, args
  d = .directory~new; do i = 1 to 3; d[word("hour minute second", i)] = self~convert(args[i + 1], "long"); end; return self~nextLike(o, d, self~dateArg(args[1], "nextDateAfterDate:.."), args[5]~v)
::method xi_nscalendar_date_matchesComponents_ unguarded
  use strict arg o, args
  d = args[2]~v~data; w = 0; do k over d~allIndexes; p = wordpos(k, self~dateUnits); if p > 0 then w = w + self~dateUnits~word(p - 1); end; r = self~partsAt(o, self~offsetOf(o), self~dateArg(args[1], "date:.."), w)~data
  do k over r~allIndexes; if r[k] \= d[k] then return self~bool(.false); end; return self~bool(.true)

/* ---- components ---- */
::method setPart private unguarded
  use strict arg o, k, args
  v = self~convert(args[1], "long"); if v = 9223372036854775807 then o~data~remove(k); else o~data[k] = v; return self~void
::method xi_nsdatecomponents_era unguarded
  use strict arg o, args
  return self~partOf(o, "era")
::method xi_nsdatecomponents_setEra_ unguarded
  use strict arg o, args
  return self~setPart(o, "era", args)
::method xi_nsdatecomponents_weekdayOrdinal unguarded
  use strict arg o, args
  return self~partOf(o, "weekdayOrdinal")
::method xi_nsdatecomponents_setWeekdayOrdinal_ unguarded
  use strict arg o, args
  return self~setPart(o, "weekdayOrdinal", args)
::method xi_nsdatecomponents_quarter unguarded
  use strict arg o, args
  return self~partOf(o, "quarter")
::method xi_nsdatecomponents_setQuarter_ unguarded
  use strict arg o, args
  return self~setPart(o, "quarter", args)
::method xi_nsdatecomponents_weekOfMonth unguarded
  use strict arg o, args
  return self~partOf(o, "weekOfMonth")
::method xi_nsdatecomponents_setWeekOfMonth_ unguarded
  use strict arg o, args
  return self~setPart(o, "weekOfMonth", args)
::method xi_nsdatecomponents_yearForWeekOfYear unguarded
  use strict arg o, args
  return self~partOf(o, "yearForWeekOfYear")
::method xi_nsdatecomponents_setYearForWeekOfYear_ unguarded
  use strict arg o, args
  return self~setPart(o, "yearForWeekOfYear", args)
::method xi_nsdatecomponents_nanosecond unguarded
  use strict arg o, args
  return self~partOf(o, "nanosecond")
::method xi_nsdatecomponents_setNanosecond_ unguarded
  use strict arg o, args
  return self~setPart(o, "nanosecond", args)
::method xi_nsdatecomponents_setWeekday_ unguarded
  use strict arg o, args
  return self~setPart(o, "weekday", args)
::method xi_nsdatecomponents_timeZone unguarded
  use strict arg o, args
  if o~data~hasIndex("timeZone") then return self~lent(o~data["timeZone"]); return .OcV~new("@NSTimeZone", .nil)
::method xi_nsdatecomponents_setTimeZone_ unguarded
  use strict arg o, args
  self~put2(o, "timeZone", args[1]~v); return self~void
::method xi_nsdatecomponents_calendar unguarded
  use strict arg o, args
  if o~data~hasIndex("calendar") then return self~lent(o~data["calendar"]); return .OcV~new("@NSCalendar", .nil)
::method xi_nsdatecomponents_setCalendar_ unguarded
  use strict arg o, args
  self~put2(o, "calendar", args[1]~v); return self~void
::method xi_nsdatecomponents_date unguarded
  use strict arg o, args
  if \o~data~hasIndex("calendar") then return .OcV~new("@NSDate", .nil); return self~dated(self~secsFor(o~data["calendar"], o~data))
::method isValidBy private unguarded
  use strict arg o, c
  if c == .nil then return self~bool(.false); d = o~data; if d~hasIndex("nanosecond") then if d["nanosecond"] < 0 | d["nanosecond"] > 999999999 then return self~bool(.false); z = self~offsetOf(c); if d~hasIndex("timeZone") then z = self~specOf(d["timeZone"]); w = 0; do k over d~allIndexes; p = wordpos(k, self~dateUnits); if p > 0 & k \== "nanosecond" then w = w + self~dateUnits~word(p - 1); end
  r = self~partsAt(c, z, self~secsFor(c, d), w)~data; do k over r~allIndexes; if r[k] \= d[k] then return self~bool(.false); end; return self~bool(.true)
::method xi_nsdatecomponents_isValidDate unguarded
  use strict arg o, args
  c = .nil; if o~data~hasIndex("calendar") then c = o~data["calendar"]; return self~isValidBy(o, c)
::method xi_nsdatecomponents_isValidDateInCalendar_ unguarded
  use strict arg o, args
  return self~isValidBy(o, args[1]~v)
::method xi_nsdatecomponents_valueForComponent_ unguarded
  use strict arg o, args
  return self~partOf(o, self~unitName(args[1]~v))
::method xi_nsdatecomponents_setValue_forComponent_ unguarded
  use strict arg o, args
  return self~setPart(o, self~unitName(args[2]~v), args)
::method xi_nsdatecomponents_isLeapMonth unguarded
  use strict arg o, args
  return self~bool(.false)
::method xi_nsdatecomponents_setLeapMonth_ unguarded
  use strict arg o, args
  return self~void
::method xi_nsdatecomponents_copyWithZone_ unguarded
  use strict arg o, args
  n = self~create("NSDateComponents"); self~boxFor("NSDateComponents", n); do k over o~data~allIndexes; if o~data[k]~isA(.OcObject) then self~put2(n, k, o~data[k]); else n~data[k] = o~data[k]; end
  if self~arc then self~later(n); return .OcV~new("@NSDateComponents", n)
::method xi_nsdatecomponents_copy unguarded
  use strict arg o, args
  return self~xi_nsdatecomponents_copyWithZone_(o, args)
::method xi_nsdatecomponents_isEqual_ unguarded
  use strict arg o, args
  b = args[1]~v; if \b~isA(.OcObject) then return self~bool(.false); if \self~kindOf(b, "NSDateComponents") then return self~bool(.false); if b~data~items \= o~data~items then return self~bool(.false)
  do k over o~data~allIndexes; if \b~data~hasIndex(k) then return self~bool(.false); x = o~data[k]; if x~isA(.OcObject) then do; if \self~same(x, b~data[k]) then return self~bool(.false); end; else if x \= b~data[k] then return self~bool(.false); end; return self~bool(.true)
::method xi_nsdatecomponents_hash unguarded
  use strict arg o, args
  h = 0; do k over .array~of("year", "month", "day", "hour", "minute", "second"); if o~data~hasIndex(k) then h = h * 31 + o~data[k]; end; return .OcV~new("ulong", self~wrap(h, "ulong"))
/* what a method that is called changes: its key, the kind of change, and what its arguments are; or .nil */
::method changeOf private unguarded
  use strict arg sel
  n = sel~countStr(":"); if n = 0 | n > 2 then return .nil
  p = sel~length
  select
    when sel~startsWith("set") & n = 1 then return self~changeNamed(sel~substr(4, p - 4), 1, "")
    when sel~startsWith("insertObject:in") & sel~right(8) == "AtIndex:" then return self~changeNamed(sel~substr(16, p - 23), 2, "at 2")
    when sel~startsWith("removeObjectFrom") & sel~right(8) == "AtIndex:" & n = 1 then return self~changeNamed(sel~substr(17, p - 24), 3, "at 1")
    when sel~startsWith("replaceObjectIn") & sel~right(19) == "AtIndex:withObject:" then return self~changeNamed(sel~substr(16, p - 34), 4, "at 1")
    when sel~startsWith("insert") & sel~right(11) == ":atIndexes:" then return self~changeNamed(sel~substr(7, p - 17), 2, "all 2")
    when sel~startsWith("remove") & sel~right(10) == "AtIndexes:" & n = 1 then return self~changeNamed(sel~substr(7, p - 16), 3, "all 1")
    when sel~startsWith("replace") & sel~pos("AtIndexes:with") > 8 then return self~changeNamed(sel~substr(8, sel~pos("AtIndexes:with") - 8), 4, "all 1")
    when n > 1 then return .nil
    when sel~startsWith("add") & sel~right(7) == "Object:" then return self~changeNamed(sel~substr(4, p - 10), 2, "member")
    when sel~startsWith("remove") & sel~right(7) == "Object:" then return self~changeNamed(sel~substr(7, p - 13), 3, "member")
    when sel~startsWith("add") then return self~changeNamed(sel~substr(4, p - 4), 2, "members")
    when sel~startsWith("remove") then return self~changeNamed(sel~substr(7, p - 7), 3, "members")
    when sel~startsWith("intersect") then return self~changeNamed(sel~substr(10, p - 10), 3, "others")
    otherwise return .nil
  end
::method changeNamed private unguarded
  use strict arg n, kind, how
  if n~length = 0 then return .nil; return .array~of(n~left(1)~lower || n~substr(2), kind, how, n)
::method watchedChange private unguarded
  use strict arg o, sel
  x = self~changeOf(sel); if x == .nil then return .nil
  if self~watching(o, x[1])~items = 0 then do; x[1] = x[4]; if self~watching(o, x[1])~items = 0 then return .nil; end      /* setURL: is of URL */
  return x
::method watchedSetter unguarded
  expose quiet
  use strict arg o, sel
  x = self~watchedChange(o, sel); if x == .nil then return ""
  if var("quiet") then if quiet[1] == o & quiet[2] == x[1] then return ""
  if \self~tells(o~cls, x[1]) then return ""; return x[1]
::method toldSetter unguarded
  use strict arg r, c, m, args, sel
  o = r~v; x = self~watchedChange(o, sel); spots = .nil
  parse value x[3] with w n
  select case w
    when "at" then spots = self~indexes(.array~of(self~convert(args[n], "ulong")))~v
    when "all" then do; spots = args[n]~v; if spots \== .nil then spots = self~indexes(self~atOf(spots)~copy)~v; end
    when "member", "members", "others" then do                       /* only what really comes or goes */
      had = self~valueOf(o, x[1]); l = .array~new
      if w == "member" then given = .array~of(args[1]~v); else if args[1]~v == .nil then given = .array~new; else given = args[1]~v~data~keys~makeArray
      if \self~kindOf(had, "NSSet") then return self~sendUser(r, c, m, args, sel, "-")
      if w == "others" then do g over had~data~keys; if args[1]~v == .nil then l~append(g); else if args[1]~v~data~at(g) = 0 then l~append(g); end
      else do g over given; if (had~data~at(g) = 0) = (x[2] = 2) then l~append(g); end
      spots = self~create("NSSet"); spots~data = .OcTable~new(self); self~fresh(spots); self~setOf(spots, l)
    end
    otherwise nop
  end
  self~willChange(o, x[1], x[2], spots); v = self~sendUser(r, c, m, args, sel, "-"); self~didChange(o, x[1]); return v
/* mutableArrayValueForKey: was and now are two arrays; one change is told, the one between them */
::method putBack unguarded
  expose quiet
  use strict arg o, k, up, was, now, n, sel
  head = 0; do while head < min(was~items, now~items); if was[head + 1] \== now[head + 1] then leave; head = head + 1; end
  tail = 0; do while tail < min(was~items, now~items) - head; if was[was~items - tail] \== now[now~items - tail] then leave; tail = tail + 1; end
  gone = was~items - head - tail; come = now~items - head - tail
  if wordpos(sel, "addObject: insertObject:atIndex: removeLastObject removeObjectAtIndex: replaceObjectAtIndex:withObject: setObject:atIndexedSubscript:") = 0 then if self~watching(o, k)~items > 0 then self~note("CHANGES_JOINED", sel "on what mutableArrayValueForKey: answers is told as one change here; Foundation may tell it as several")
  ins = "insertObject:in" || up || "AtIndex:"; del = "removeObjectFrom" || up || "AtIndex:"; r = .OcV~new("@", o)
  own = self~finds2(o~cls, ins) & self~finds2(o~cls, del); every = self~finds2(o~cls, "insert" || up || ":atIndexes:") & self~finds2(o~cls, "remove" || up || "AtIndexes:")
  if own | every then do                                              /* the author's own methods, which tell of it themselves */
    swap = "replaceObjectIn" || up || "AtIndex:withObject:"
    if gone = come & self~finds2(o~cls, swap) then do i = 1 to gone; if was[head + i] \== now[head + i] then self~send(r, swap, .array~of(.OcV~new("ulong", head + i - 1), .OcV~new("@", now[head + i]))); end
    else if own then do
      do i = gone to 1 by -1; self~send(r, del, .array~of(.OcV~new("ulong", head + i - 1))); end
      do i = 1 to come; self~send(r, ins, .array~of(.OcV~new("@", now[head + i]), .OcV~new("ulong", head + i - 1))); end
    end
    else do
      if gone > 0 then self~send(r, "remove" || up || "AtIndexes:", .array~of(self~indexes(self~run2(head, gone))))
      if come > 0 then self~send(r, "insert" || up || ":atIndexes:", .array~of(self~arrayOf(now~section(head + 1, come)), self~indexes(self~run2(head, come))))
    end
    return
  end
  kind = 1; spots = .nil
  if gone = 0 then do; kind = 2; spots = self~indexes(self~run2(head, come))~v; end
  else if come = 0 then do; kind = 3; spots = self~indexes(self~run2(head, gone))~v; end
  else if gone = come then do; kind = 4; spots = self~indexes(self~run2(head, gone))~v; end
  self~putWhole(o, k, up, kind, spots, n)
::method putWhole unguarded                         /* the new array or set goes where the old one was */
  expose quiet
  use strict arg o, k, up, kind, spots, n
  r = .OcV~new("@", o)
  tell = self~tells(o~cls, k); if tell then self~willChange(o, k, kind, spots)
  if var("quiet") then before = quiet; else before = .array~of(.nil, ""); quiet = .array~of(o, k)
  if self~finds2(o~cls, "set" || up || ":") then self~send(r, "set" || up || ":", .array~of(.OcV~new("@", n)))
  else do; c = self~keyIvar(o, k); if c == .nil then self~send(r, "setValue:forUndefinedKey:", .array~of(.OcV~new("@", n), self~ns(k))); 
    else do; h = self~load(c)~v; there = .false; if h~isA(.OcObject) then there = self~kindOf(h, "NSMutableArray") | self~kindOf(h, "NSMutableSet")
      if there & h~data~isA(.OcTable) then do; was = h~data; h~data = .OcTable~new(self); self~setOf(h, n~data~keys); self~changed(h); self~markTouched(h); do x over was~keys; self~drop(x); end; do x over was~values; self~drop(x); end; end
      else if there then do; new = n~data~copy; do x over new; self~keep(x); end; old = h~data; h~data = new; self~changed(h); self~markTouched(h); do x over old; self~drop(x); end; end      /* the array itself is changed */
      else self~intoIvar(c, .OcV~new("@", n))
    end
  end
  quiet = before; if tell then self~didChange(o, k)
::method run2 private unguarded
  use strict arg a, n
  l = .array~new; do i = a to a + n - 1; l~append(i); end; return l
::method xc_nsobject_automaticallyNotifiesObserversForKey_ unguarded
  use strict arg c, args
  k = self~text(args[1]~v); s = "automaticallyNotifiesObserversOf" || k~left(1)~upper || k~substr(2)
  if self~lookupOwn(c, s) then return self~send(.OcV~new("#", c), s, .array~new); return .OcV~new("bool", 1)
::method xc_nsobject_keyPathsForValuesAffectingValueForKey_ unguarded
  use strict arg c, args
  k = self~text(args[1]~v); s = "keyPathsForValuesAffecting" || k~left(1)~upper || k~substr(2)
  if self~lookupOwn(c, s) then return self~send(.OcV~new("#", c), s, .array~new)
  return self~send(.OcV~new("#", self~classNamed("NSSet")), "set", .array~new)
::method xc_nsobject_accessInstanceVariablesDirectly unguarded
  use strict arg c, args
  return .OcV~new("bool", 1)
::method xc_nsobject_resolveClassMethod_ unguarded
  use strict arg c, args
  return .OcV~new("bool", 0)
::method keyIvar private unguarded                 /* the variable for a key, if the class lets it be used */
  use strict arg o, k
  up = k~left(1)~upper || k~substr(2)
  do n over .array~of("_" || k, "_is" || up, k, "is" || up)
    if \o~ivars~hasIndex(n) then iterate
    s = "accessInstanceVariablesDirectly"; if self~lookupOwn(o~cls, s) then if \self~truth(self~send(.OcV~new("#", o~cls), s, .array~new)) then return .nil
    return o~ivars[n]
  end
  return .nil
/* the setter first, then the variable; a number is made of an object by what either takes */
::method xi_nsobject_setValue_forKey_ unguarded
  use strict arg o, args
  if self~kindOf(o, "NSArray") | (o~cls~builtin & o~cls~name \== "NSObject") then return self~xi_nsobject_setValue_forKey_:super(o, args)
  k = self~text(self~obj(args, 2)); up = k~left(1)~upper || k~substr(2); c = .nil; t = ""; m = .nil
  do s over .array~of("set" || up || ":", "_set" || up || ":"); if self~finds2(o~cls, s) then do; m = self~lookup(o~cls, s, .false); leave; end; end
  if m \== .nil then do
    c = self~keyIvarAny(o, k); if c \== .nil then t = c~t
    d = self~implOf(m); l = self~typesOf(d); if l~items > 3 then if l[4] \== "" then t = l[4]
  end
  else do
    c = self~keyIvar(o, k)
    if c == .nil then do; self~send(.OcV~new("@", o), "setValue:forUndefinedKey:", .array~of(args[1], args[2])); return self~void; end
    t = c~t
  end
  x = args[1]
  if t \== "" then do
    if x~v == .nil then do
      if self~number(t) | t~left(1) == "{" then return self~send(.OcV~new("@", o), "setNilValueForKey:", .array~of(args[2]))
    end
    else if self~number(t) & self~boxed(x~v) then x = x~v~data
    else if self~number(t) & self~isText(x~v) then do
      i = wordpos(t, "int long double float bool"); if i = 0 then self~refuse("NOT_HERE", "setValue:forKey: with a text for" self~words(t))
      x = self~send(x, word("intValue longLongValue doubleValue floatValue boolValue longLongValue", i), .array~new)
    end
    else if t~left(1) == "{" & x~v~isA(.OcObject) then x = self~unboxStruct(x~v, t)
  end
  if m \== .nil then do; self~send(.OcV~new("@", o), s, .array~of(x)); return self~void; end
  tell = self~tells(o~cls, k); if tell then self~willChange(o, k); self~intoIvar(c, x); if tell then self~didChange(o, k); return self~void
::method intoIvar private unguarded                /* key-value coding keeps what it stores, with manual counting too */
  use strict arg c, x
  if self~arc | \self~objectType(c~t) then do; self~store(c, x); return; end
  old = self~load(c)~v; if x~v~isA(.OcObject) then self~keep(x~v); self~store(c, x); if old~isA(.OcObject) then self~later(old)
::method keyIvarAny private unguarded
  use strict arg o, k
  up = k~left(1)~upper || k~substr(2)
  do n over .array~of("_" || k, "_is" || up, k, "is" || up); if o~ivars~hasIndex(n) then return o~ivars[n]; end
  return .nil
::method xi_nsobject_setNilValueForKey_ unguarded
  use strict arg o, args
  self~throwNew("NSInvalidArgumentException", "[<" || o~cls~name self~address(o) || "> setNilValueForKey]: could not set nil as the value for the key" self~text(args[1]~v) || ".")
::method xi_nsobject_willChange_valuesAtIndexes_forKey_ unguarded
  use strict arg o, args
  self~willChange(o, self~text(args[3]~v), args[1]~v, args[2]~v); return self~void
::method xi_nsobject_didChange_valuesAtIndexes_forKey_ unguarded
  use strict arg o, args
  self~didChange(o, self~text(args[3]~v)); return self~void
::method xi_nstextcheckingresult_rangeWithName_ unguarded
  use strict arg o, args
  n = self~text(args[1]~v); k = 0; if o~data~hasIndex("r") then k = o~data["r"]~named(n)
  if k = 0 then self~throwNew("NSInvalidArgumentException", "no group is named" n); return self~spanOf(o~data["m"][k + 1])
::method xi_nstextcheckingresult_resultType unguarded
  use strict arg o, args
  return .OcV~new("ulong", 1024)
::method xi_nstextcheckingresult_regularExpression unguarded
  use strict arg o, args
  if o~data~hasIndex("re") then return self~lent(o~data["re"]); return .OcV~new("@NSRegularExpression", .nil)

/* ---- predicates: variables, values, joined ones, and their text ---- */
::attribute bound unguarded
::method predicateFrom private unguarded
  use strict arg tree
  o = self~boxFor("NSPredicate"); o~data["tree"] = tree; return .OcV~new("@NSPredicate", o)
::method xc_nspredicate_predicateWithValue_ unguarded
  use strict arg c, args
  return self~predicateFrom(.array~of(word("false true", 1 + (self~convert(args[1], "bool") = 1))))
::method xc_nspredicate_predicateWithFormat_argumentArray_ unguarded
  use strict arg c, args
  l = .array~of(args[1]); if args[2]~v \== .nil then do x over args[2]~v~data; l~append(.OcV~new("@", x)); end; return self~xc_nspredicate_predicateWithFormat_(c, l)
::method pNot private unguarded
  if self~pIs("FALSEPREDICATE") then return .array~of("false"); return self~pNot:super
::method pHolds private unguarded
  use strict arg t, x
  select case t[1]
    when "false" then return .false
    when "pred" then return self~holds(t[2], x)
    when "all" then do; do i = 2 to t~items; if \self~pHolds(t[i], x) then return .false; end; return .true; end
    when "any" then do; do i = 2 to t~items; if self~pHolds(t[i], x) then return .true; end; return .false; end
    otherwise return self~pHolds:super(t, x)
  end
/* the variables a predicate is asked with: they hold for the predicates inside it too */
::method holds unguarded
  expose bound
  use strict arg p, x
  if \var("bound") then bound = .nil; if p~data~isA(.directory) then if p~data~hasIndex("vars") then do; was = bound; bound = p~data["vars"]; r = self~holds:super(p, x); bound = was; return r; end
  if p~data~isA(.array) & bound \== .nil then return self~truth(self~callBlock(p~data[1], .array~of(.OcV~new("@", x), .OcV~new("@NSDictionary", bound))))
  return self~holds:super(p, x)
::method xi_nspredicate_evaluateWithObject_substitutionVariables_ unguarded
  expose bound
  use strict arg o, args
  if \var("bound") then bound = .nil; was = bound; bound = args[2]~v; r = self~holds(o, args[1]~v); bound = was; return self~bool(r)
::method xi_nspredicate_predicateWithSubstitutionVariables_ unguarded
  use strict arg o, args
  if \o~data~isA(.directory) then return self~itself(o)
  n = self~predicateFrom(.array~of("pred", o)); self~put2(n~v, "inner", o); self~put2(n~v, "vars", args[1]~v); return n
::method xi_nspredicate_allowEvaluation unguarded
  use strict arg o, args
  return self~void
::method pValue private unguarded
  expose bound
  use strict arg a, x
  if a[1] == "path" then if a[2]~left(1) == "$" then do
    parse value a[2] with "$" n "." rest; v = .nil; if var("bound") then if bound \== .nil then do; i = bound~data~at(self~strObj(n)); if i > 0 then v = bound~data~values[i]; end
    if v == .nil then self~throwNew("NSInvalidArgumentException", "Can't get value for '" || n || "' in bindings" self~plain(.nil) || ".")
    if rest \== "" then v = self~follow(.OcV~new("@", v), rest)~v; return self~pValue(.array~of("object", v), x)
  end
  return self~pValue:super(a, x)
::method pCompare private unguarded                /* [c], [d], [cd] and [n] behind an operator */
  expose marks
  marks = ""; r = self~pCompare:super; if r[4] \== .false | marks \== "" then r[4] = marks; else r[4] = ""; return r
::method pIs private unguarded
  expose marks
  use strict arg words
  if words == "]" then return self~pIs:super(words)
  r = self~pIs:super(words); if r & words == "[" then marks = self~pNext~lower; return r
::method pTest private unguarded
  use strict arg a, op, fold, b
  if fold~pos("d") > 0 then do; if a[1] == "t" then a = .array~of("t", self~plainLetters(a[2])); if b[1] == "t" then b = .array~of("t", self~plainLetters(b[2])); end
  if fold~isA(.string) & \fold~datatype("O") then fold = fold~pos("c") > 0; return self~pTest:super(a, op, fold, b)
::method plainLetters private unguarded
  use strict arg s
  return self~text(self~send(self~ns(s), "stringByFoldingWithOptions:locale:", .array~of(.OcV~new("ulong", 128), .OcV~new("@", .nil)))~v)
::method pText private unguarded                   /* the text of a tree; level 0 whole, 1 inside AND, 2 behind NOT */
  use strict arg t, level = 0
  select case t[1]
    when "true" then return "TRUEPREDICATE"; when "false" then return "FALSEPREDICATE"; when "pred" then return self~pText(self~treeOf(t[2]), level)
    when "or", "any" then do; if t~items = 1 then return "FALSEPREDICATE"; r = ""; do i = 2 to t~items; if i > 2 then r = r "OR "; r = r || self~pText(t[i], 0); end; if t~items > 2 & level > 0 then r = "(" || r || ")"; return r; end
    when "and", "all" then do; if t~items = 1 then return "TRUEPREDICATE"; r = ""; do i = 2 to t~items; if i > 2 then r = r "AND "; r = r || self~pText(t[i], 1); end; if t~items > 2 & level > 1 then r = "(" || r || ")"; return r; end
    when "not" then return "NOT" self~pText(t[2], 2)
    when "block" then self~refuse("NOT_HERE", "the text of a predicate made of a block")
    otherwise do
      f = ""; if t[4] \== "" then f = "[" || t[4] || "]"; m = ""; if t[6] \== "" then m = t[6]~upper || " "; return m || self~pSide(t[2]) t[3] || f self~pSide(t[5])
    end
  end
::method treeOf private unguarded
  use strict arg p
  if p~data~isA(.array) then return .array~of("block"); return p~data["tree"]
::method pSide private unguarded
  use strict arg a
  select case a[1]
    when "text" then return '"' || a[2]~changeStr("\", "\\")~changeStr('"', '\"') || '"'
    when "number" then return a[2]
    when "self" then return "SELF"; when "path" then return a[2]
    when "list" then do; r = ""; do i = 2 to a~items; if i > 2 then r = r || ", "; r = r || self~pSide(a[i]); end; return "{" || r || "}"; end
    otherwise nop
  end
  v = a[2]; if v == .nil then return "nil"; if self~isText(v) then return self~pSide(.array~of("text", v~data~string)); if self~boxed(v) then return self~plain(v)
  if self~kindOf(v, "NSArray") then do; r = ""; do x over v~data; if r \== "" then r = r || ", "; r = r || self~pSide(.array~of("object", x)); end; return "{" || r || "}"; end
  self~refuse("NOT_HERE", "the text of a predicate with" self~article(v~cls~name) "in it")
::method xi_nspredicate_predicateFormat unguarded
  use strict arg o, args
  return self~ns(self~pText(self~treeOf(o)))
::method xi_nspredicate_description unguarded
  use strict arg o, args
  return self~xi_nspredicate_predicateFormat(o, args)
::method xi_nspredicate_isEqual_ unguarded
  use strict arg o, args
  b = args[1]~v; if b == o then return self~bool(.true); if \b~isA(.OcObject) then return self~bool(.false); if \self~kindOf(b, "NSPredicate") then return self~bool(.false); if \b~data~isA(.directory) | \o~data~isA(.directory) then return self~bool(.false)
  return self~bool(self~pText(self~treeOf(o)) == self~pText(self~treeOf(b)))
::method xi_nspredicate_hash unguarded
  use strict arg o, args
  if \o~data~isA(.directory) then return .OcV~new("ulong", 1); return self~send(self~ns(self~pText(self~treeOf(o))), "hash", .array~new)
::method xi_nspredicate_copy unguarded
  use strict arg o, args
  return self~itself(o)
::method compounded private unguarded
  use strict arg how, list, o = .nil
  if o == .nil then o = self~boxFor("NSCompoundPredicate"); else self~boxFor("NSCompoundPredicate", o)
  t = .array~of(word("not all any", how + 1)); i = 0; l = .array~new; if list~isA(.OcObject) then l = list~data; if how = 0 & l~items \= 1 then self~throwNew("NSInvalidArgumentException", "NSNotPredicateType takes one predicate")
  do p over l; i = i + 1; if p == .nil then nop; else if \self~kindOf(p, "NSPredicate") then self~refuse("WRONG_ARGUMENT", "an NSCompoundPredicate is made of predicates, and is given" self~article(self~shownName(p))); self~put2(o, "sub" || i, p); t~append(.array~of("pred", p)); end
  o~data["tree"] = t; o~data["how"] = how; o~data["subs"] = i; return .OcV~new("@NSCompoundPredicate", o)
::method xc_nscompoundpredicate_andPredicateWithSubpredicates_ unguarded
  use strict arg c, args
  return self~compounded(1, args[1]~v)
::method xc_nscompoundpredicate_orPredicateWithSubpredicates_ unguarded
  use strict arg c, args
  return self~compounded(2, args[1]~v)
::method xc_nscompoundpredicate_notPredicateWithSubpredicate_ unguarded
  use strict arg c, args
  return self~compounded(0, self~arrayOf(.array~of(args[1]~v))~v)
::method xi_nscompoundpredicate_initWithType_subpredicates_ unguarded
  use strict arg o, args
  how = self~convert(args[1], "ulong"); if how > 2 then self~throwNew("NSInvalidArgumentException", "no such type of NSCompoundPredicate"); return self~compounded(how, args[2]~v, o)
::method xi_nscompoundpredicate_compoundPredicateType unguarded
  use strict arg o, args
  return .OcV~new("ulong", o~data["how"])
::method xi_nscompoundpredicate_subpredicates unguarded
  use strict arg o, args
  l = .array~new; do i = 1 to o~data["subs"]; l~append(o~data["sub" || i]); end; return self~arrayOf(l)

/* ---- an archiver one makes oneself ---- */
::method xi_nskeyedarchiver_initRequiringSecureCoding_ unguarded
  use strict arg o, args
  o~data = .directory~new; o~data["fields"] = .directory~new; o~data["seen"] = .identityTable~new; o~data["secure"] = self~truth(args[1]); return .OcV~new("@NSKeyedArchiver", o)
::method xi_nskeyedarchiver_initForWritingWithMutableData_ unguarded
  use strict arg o, args
  self~xi_nskeyedarchiver_initRequiringSecureCoding_(o, .array~of(.OcV~new("bool", 0))); self~put2(o, "into", args[1]~v); return .OcV~new("@NSKeyedArchiver", o)
::method xi_nskeyedarchiver_requiresSecureCoding unguarded
  use strict arg o, args
  return self~bool(o~data~hasIndex("secure") & o~data["secure"] == .true)
::method xi_nskeyedarchiver_setRequiresSecureCoding_ unguarded
  use strict arg o, args
  o~data["secure"] = self~truth(args[1]); return self~void
::method xi_nskeyedarchiver_containsValueForKey_ unguarded
  use strict arg o, args
  return self~bool(o~data["fields"]~hasIndex(self~text(args[1]~v)))
::method xi_nskeyedarchiver_encodeObject_forKey_ unguarded
  use strict arg o, args
  if o~data~hasIndex("done") then self~throwNew("NSInvalidArchiveOperationException", "*** -[NSKeyedArchiver encodeObject:forKey:]: archive already finished, cannot encode anything more")
  x = args[1]~v; if o~data~hasIndex("secure") then if o~data["secure"] == .true then if x~isA(.OcObject) then if \x~cls~builtin then do
    ok = self~finds(x~cls, "supportsSecureCoding", .true); if ok then ok = self~truth(self~send(.OcV~new("#", x~cls), "supportsSecureCoding", .array~new))
    if \ok then self~throwNew("NSInvalidArchiveOperationException", "This decoder will only decode classes that adopt NSSecureCoding. Class '" || x~cls~name || "' does not adopt it.")
  end
  if o~data~hasIndex("secure") then self~archiving(o~data["secure"] == .true, o); r = self~xi_nskeyedarchiver_encodeObject_forKey_:super(o, args)
  if o~data~hasIndex("secure") then do; w = self~archiveFault; if w \== "" then self~throwNew("NSInvalidArchiveOperationException", w); end; return r
::method xi_nskeyedarchiver_finishEncoding unguarded
  use strict arg o, args
  if o~data~hasIndex("done") then return self~void
  d = self~archiveOf(.array~of("FIELDS", o~data["fields"])); self~put2(o, "done", d~v); if o~data~hasIndex("into") then self~send(.OcV~new("@", o~data["into"]), "appendData:", .array~of(d)); return self~void
::method xi_nskeyedarchiver_encodedData unguarded
  use strict arg o, args
  self~xi_nskeyedarchiver_finishEncoding(o, args); return .OcV~new("@NSData", self~lent(o~data["done"])~v)
::method openArchive private unguarded
  use strict arg o, d
  p = self~fromArchive(d); if p == .nil then return .false; p = p[1]
  if p == .nil then f = .directory~new; else if p[1] == "FIELDS" then f = p[2]; else do; f = .directory~new; f["root"] = p; end
  made = .identityTable~new; made[.OcMirror] = .array~new; o~data = .directory~new; o~data["fields"] = f; o~data["made"] = made; o~data["opened"] = .true; o~data["secure"] = .false; return .true
::method partsMore unguarded                           /* an unarchiver keeps what it has made */
  use strict arg o
  r = .array~new; d = o~data
  if d~isA(.directory) then if d~hasIndex("opened") then do k over d["made"][.OcMirror]; r~append(d["made"][k]); end
  return r
::method xi_nskeyedunarchiver_initForReadingWithData_ unguarded
  use strict arg o, args
  if \self~openArchive(o, args[1]~v) then self~throwNew("NSInvalidArgumentException", "*** -[NSKeyedUnarchiver initForReadingWithData:]: incomprehensible archive"); return .OcV~new("@NSKeyedUnarchiver", o)
::method xi_nskeyedunarchiver_initForReadingFromData_error_ unguarded
  use strict arg o, args
  if self~openArchive(o, args[1]~v) then do; o~data["secure"] = .true; o~data["policy"] = 1; return .OcV~new("@NSKeyedUnarchiver", o); end
  self~failed(args[2], "NSCocoaErrorDomain", 4864, "The data couldn" || "e28099"x || "t be read because it isn" || "e28099"x || "t in the correct format."); return .OcV~new("@NSKeyedUnarchiver", .nil)
::method xi_nskeyedunarchiver_finishDecoding unguarded
  use strict arg o, args
  if o~data~hasIndex("opened") then do; m = o~data["made"]; l = m[.OcMirror]; m = .identityTable~new; m[.OcMirror] = .array~new; old = o~data["made"]; o~data["made"] = m; do k over l; self~drop(old[k]); end; end
  return self~void
::method xi_nskeyedunarchiver_error unguarded
  use strict arg o, args
  return self~decodeError(o)
::method xi_nskeyedunarchiver_requiresSecureCoding unguarded
  use strict arg o, args
  return self~bool(self~readingSafely(o))
::method xi_nskeyedunarchiver_setRequiresSecureCoding_ unguarded
  use strict arg o, args
  o~data["secure"] = self~truth(args[1]); return self~void
::method xi_nsoperationqueue_setQualityOfService_ unguarded
  use strict arg o, args
  if o~data~isA(.directory) then o~data["qos"] = args[1]~v; return self~void
::method xi_nsoperationqueue_qualityOfService unguarded
  use strict arg o, args
  if o~data~isA(.directory) then if o~data~hasIndex("qos") then return .OcV~new("long", o~data["qos"]); return .OcV~new("long", -1)
::method xi_nsmethodsignature_isOneway unguarded
  use strict arg o, args
  return self~bool(.false)

/* ---- the order of bytes: a Mac and an iPhone have the low byte first ---- */
::method swapOf private unguarded                   /* [bytes, does it turn them round], or .nil */
  use strict arg w
  if w == "htonll" | w == "ntohll" then return .array~of(8, .true)
  if w~left(6) \== "NSSwap" & w~left(9) \== "CFSwapInt" & w~left(6) \== "OSSwap" then return .nil
  r = w~substr(7); turn = .true
  do x over .array~of("Host", "To", "Big", "Little"); if r~pos(x) > 0 then do; if x == "Little" then turn = .false; r = r~changeStr(x, "", 1); end; end
  if (w~pos("Host") > 0) \= (w~pos("Big") + w~pos("Little") > 0) then return .nil
  if w~left(2) == "NS" then n = wordpos(r, "Short Int Long LongLong"); else n = wordpos(r, "Int16 Int32 Int64")
  if n = 0 then return .nil; return .array~of(word("2 4 8 8", n), turn)
::method cFunction unguarded
  use strict arg w
  if w == "NSHostByteOrder" | w == "CFByteOrderGetCurrent" | w == "OSHostByteOrder" then return .true
  if self~swapOf(w) \== .nil then return .true; return self~cFunction:super(w)
::method callC unguarded
  use strict arg w, nodes
  if w == "NSHostByteOrder" | w == "CFByteOrderGetCurrent" | w == "OSHostByteOrder" then return .OcV~new("long", 1)
  x = self~swapOf(w); if x == .nil then return self~callC:super(w, nodes)
  if nodes~items \= 1 then self~refuse("ARGUMENTS", w "is given" nodes~items "argument(s)")
  numeric digits 60; t = word("ushort uint ulong", x[1]~abbrev("2") + 2 * x[1]~abbrev("4") + 3 * x[1]~abbrev("8")); v = self~convert(self~eval(nodes[1]), t)
  if x[2] then v = v~d2c(x[1])~reverse~c2d; return .OcV~new(t, v)

/* ---- what a program asks of its machine: made up, and said so ---- */
::method madeUp private unguarded
  self~note("MACHINE", "the number of processors, the memory and the version of the system are made up here")
::method xi_nsprocessinfo_processorCount unguarded
  use strict arg o, args
  self~madeUp; return .OcV~new("ulong", 8)
::method xi_nsprocessinfo_activeProcessorCount unguarded
  use strict arg o, args
  self~madeUp; return .OcV~new("ulong", 8)
::method xi_nsprocessinfo_physicalMemory unguarded
  use strict arg o, args
  self~madeUp; return .OcV~new("ulong", 17179869184)
::method xi_nsprocessinfo_operatingSystemVersionString unguarded
  use strict arg o, args
  self~madeUp; return self~ns("Version 14.0 (Build 23A344)")
::method xi_nslock_name unguarded
  expose lockNames
  use strict arg o, args
  if var("lockNames") then if lockNames~hasIndex(o) then return self~ns(lockNames[o]); return self~nilObject
::method xi_nslock_setName_ unguarded
  expose lockNames
  use strict arg o, args
  if \var("lockNames") then lockNames = .identityTable~new; if args[1]~v == .nil then lockNames~remove(o); else lockNames[o] = self~text(args[1]~v); return self~void
