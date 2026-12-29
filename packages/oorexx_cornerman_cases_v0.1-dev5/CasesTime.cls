/* CasesTime.cls -- when a time is up. Moments are text such as 2026-12-29T11:41:00Z, so that they compare as text. CA16.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::requires "EffectsForm.cls"
::class CasesTime public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2026-12-29"
::constant units "HOURS DAYS WORKDAYS MONTHS"
::constant week "MON TUE WED THU FRI SAT SUN"
::method endOf class
  use strict arg day
  return day"T23:59:59Z"
::method dayOf class private
  use strict arg base
  return date("I", base, "B")
/* workdays: names of days. holidays: a directory with a day as index */
::method after class
  use strict arg start, n, unit, workdays, holidays
  if unit == "HOURS" then do; t = .EffectsForm~momentOf(start)~addHours(n)~isoDate; return t~left(19)"Z"; end
  if unit == "MONTHS" then do
    m = start~left(4) * 12 + start~substr(6, 2) - 1 + n; y = m % 12; m = m // 12 + 1; last = 31; if wordpos(m, "4 6 9 11") > 0 then last = 30; if m = 2 then do; last = 28; if (y // 4 = 0 & y // 100 \= 0) | y // 400 = 0 then last = 29; end
    return self~endOf(y"-"m~right(2, 0)"-"min(last, start~substr(9, 2) + 0)~right(2, 0))
  end
  b = date("B", start~left(10), "I"); if unit == "DAYS" then return self~endOf(self~dayOf(b + n))
  do while n > 0; b = b + 1; if wordpos(self~week~word(b // 7 + 1), workdays) = 0 then iterate; if holidays~hasIndex(self~dayOf(b)) then iterate; n = n - 1; end; return self~endOf(self~dayOf(b))
/* when a reminder is ripe. By days: from the beginning of the day. CA23 */
::method reminder class
  use strict arg due, when, n, unit, workdays, holidays
  sign = 1; if when == "BEFORE" then sign = -1
  if unit == "HOURS" then return .EffectsForm~momentOf(due)~addHours(sign * n)~isoDate~left(19)"Z"
  b = date("B", due~left(10), "I"); if unit == "DAYS" then return self~dayOf(b + sign * n)"T00:00:00Z"
  do while n > 0; b = b + sign; if wordpos(self~week~word(b // 7 + 1), workdays) = 0 then iterate; if holidays~hasIndex(self~dayOf(b)) then iterate; n = n - 1; end; return self~dayOf(b)"T00:00:00Z"
