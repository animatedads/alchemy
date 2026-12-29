/* VatMoney.cls -- VAT amounts in exact decimals: rounding, invoices, credit notes, cash, a discount over several rates, and
 *  a check that names the fault in a stated amount.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27. */
::options digits 60
::class VatMoney public
::constant module_version "0.1-dev11"
::constant module_lastChanged "2026-12-27"

/* x to a multiple of unit. NEAREST: a half goes away from zero, so a credit note is the mirror of its invoice.
   UP and DOWN are away from zero and to zero. EVEN and HALFDOWN are here only to recognise a fault */
::method to class
  use strict arg x, unit, direction = "NEAREST"
  q = abs(x) / unit; n = trunc(q); rest = q - n
  select
    when direction == "NEAREST" | direction == "NOT_SAID" then if rest >= 0.5 then n = n + 1
    when direction == "DOWN" then nop
    when direction == "UP" then if rest > 0 then n = n + 1
    when direction == "EVEN" then if rest > 0.5 | (rest = 0.5 & n // 2 = 1) then n = n + 1
    when direction == "HALFDOWN" then if rest > 0.5 then n = n + 1
    otherwise raise syntax 93.900 array("a direction is NEAREST, DOWN, UP or EVEN, and not" direction)
  end
  r = n * unit; if x < 0 then r = -r
  return self~plain(r)
::method plain class
  use strict arg x
  x = x + 0; if x~pos("E") > 0 then x = x~format(, 20, 0); if x~pos(".") > 0 then x = x~strip("T", "0")~strip("T", "."); if x == "-0" | x == "" then x = 0; return x
/* an amount as it is written: 12.5 -> 12.50, for a unit of 0.01 */
::method said class
  use strict arg x, unit = 0.01
  if unit < 1 then return x~format(, 2)~strip; return x~format(, 0)~strip

/* "" or what is wrong with the lines. A line: price, quantity (1 when absent), rate */
::method problem class
  use strict arg lines
  if \lines~isA(.Array) then return "lines is a list"; if lines~items = 0 then return "there are no lines"
  do i = 1 to lines~items; l = lines[i]
    if \l~isA(.Directory) then return "line" i "is an object with price, quantity and rate"
    do k over .array~of("price", "rate"); if l[k] == .nil then return "line" i "has no" k; if \l[k]~string~datatype("N") then return "line" i || ":" k "is not a number"; end
    if l["quantity"] \== .nil then if \l["quantity"]~string~datatype("N") then return "line" i || ": quantity is not a number"
    if l["rate"]~string < 0 | l["rate"]~string > 100 then return "line" i || ": rate is a percentage, 0 to 100"
  end
  return ""

/* the amounts. level: LINE or RATE. prices: NET or GROSS (with VAT in them). Each line amount is rounded first, as an invoice shows it.
   With GROSS the net is what is left after the VAT, so that both always make the price. Answers rate -> net, vat, gross; and the totals */
::method amounts class
  use strict arg lines, level, unit = 0.01, direction = "NEAREST", prices = "NET"
  base = .directory~new; tax = .directory~new
  do l over lines
    q = 1; if l["quantity"] \== .nil then q = l["quantity"]~string; r = self~plain(l["rate"]~string); a = self~to(l["price"]~string * q, unit)
    if \base~hasIndex(r) then do; base[r] = 0; tax[r] = 0; end; base[r] = base[r] + a
    if level == "LINE" then tax[r] = tax[r] + self~to(self~taxIn(a, r, prices), unit, direction)
  end
  d = .directory~new; d["rates"] = .array~new; n = 0; t = 0
  do r over base~allIndexes~sortWith(.NumericComparator~new)
    if level == "RATE" then tax[r] = self~to(self~taxIn(base[r], r, prices), unit, direction)
    x = .directory~new; x["rate"] = r; x["vat"] = self~plain(tax[r]); if prices == "GROSS" then x["net"] = self~plain(base[r] - tax[r]); else x["net"] = self~plain(base[r]); x["gross"] = self~plain(x["net"] + x["vat"]); d["rates"]~append(x); n = n + x["net"]; t = t + x["vat"]
  end
  d["net"] = self~plain(n); d["vat"] = self~plain(t); d["gross"] = self~plain(n + t); return d
::method taxIn class
  use strict arg a, r, prices
  if prices == "GROSS" then return a * r / (100 + r); return a * r / 100

/* what is paid in cash: the total goes to a coin that is there, and the difference is a line of its own. VAT and net stay */
::method cash class
  use strict arg total, coin
  d = .directory~new; d["pay"] = self~to(total, coin); d["difference"] = self~plain(d["pay"] - total); return d

/* an amount (a discount, a delivery charge) over parts, so that the shares make the amount to the last cent: what is left
   over goes to the parts that lost most, and of equal ones to the first */
::method share class
  use strict arg amount, parts, unit = 0.01
  all = 0; do p over parts; if p < 0 then raise syntax 93.900 array("a part is not below 0"); all = all + p; end; if all = 0 then raise syntax 93.900 array("the parts are all 0")
  s = 1; if amount < 0 then s = -1; amount = self~to(abs(amount), unit); out = .array~new; lost = .array~new; left = amount
  do i = 1 to parts~items; x = amount * parts[i] / all; out[i] = self~to(x, unit, "DOWN"); lost[i] = x - out[i]; left = left - out[i]; end
  do while left > 0; best = 1; do i = 2 to parts~items; if lost[i] > lost[best] then best = i; end; out[best] = out[best] + unit; lost[best] = -1; left = left - unit; end
  do i = 1 to out~items; out[i] = self~plain(out[i] * s); end; return out

/* A stated invoice against the rule of a state. stated: vat, and optional net, gross, rates (list of rate, vat). rule: level, direction, unit.
   Answers verdict, fault, difference, says. A fault is named only when it gives the stated amounts exactly */
::method check class
  use strict arg lines, stated, rule, prices = "NET"
  u = rule["unit"]~string; dir = rule["direction"]; d = .directory~new; d["faults"] = .array~new; d["note"] = ""
  allowed = .array~of("RATE", "LINE"); if rule["level"] == "RATE" then allowed = .array~of("RATE")
  want = self~amounts(lines, "RATE", u, dir, prices); d["expected"] = want; d["difference"] = self~plain(stated["vat"]~string - want["vat"])
  if stated["net"] \== .nil & stated["gross"] \== .nil then if stated["net"]~string + stated["vat"]~string \= stated["gross"]~string then return self~verdict(d, "WRONG", "DOES_NOT_ADD", "net and VAT do not make the gross amount: rounded each for itself, or cash rounding was put into them")
  do l over allowed
    if \self~same(self~amounts(lines, l, u, dir, prices), stated) then iterate; d["method"] = l
    if l == "LINE" then return self~verdict(d, "RIGHT", "", "VAT was rounded on each line. That is allowed here, or not ruled out; use one method always")
    return self~verdict(d, "RIGHT", "", "VAT was rounded once for each rate")
  end
  if allowed~items = 1 then if self~same(self~amounts(lines, "LINE", u, dir, prices), stated) then return self~verdict(d, "WRONG", "ROUNDED_BY_LINE", "VAT was rounded on each line, and here it is rounded once for each rate")
  if stated["rates"] \== .nil then do; t = 0; do x over stated["rates"]; t = t + x["vat"]~string; end; if t \= stated["vat"]~string then return self~verdict(d, "WRONG", "RATES_DO_NOT_ADD", "the VAT of the rates does not make the total VAT"); end
  do f over .array~of("EVEN HALF_TO_EVEN a_half_to_the_even_neighbour,_as_some_programming_languages_do", "HALFDOWN HALF_WENT_DOWN with_a_half_going_down,_as_binary_floating_point_often_does", "DOWN ROUNDED_DOWN always_down", "UP ROUNDED_UP always_up")
    parse var f m code words; if m == dir then iterate
    do l over .array~of("RATE", "LINE"); if self~same(self~amounts(lines, l, u, m, prices), stated) then return self~verdict(d, "WRONG", code, "VAT was rounded" words~translate(" ", "_") || ", by" l~lower); end
  end
  if u \= 1 then if self~same(self~amounts(lines, "RATE", 1, "NEAREST", prices), stated) | stated["vat"]~string = self~to(want["vat"], 1) then return self~verdict(d, "WRONG", "WHOLE_UNITS", "VAT was rounded to a whole unit of the currency")
  if u = 1 then if self~same(self~amounts(lines, "RATE", 0.01, "NEAREST", prices), stated) then return self~verdict(d, "WRONG", "TOO_FINE", "VAT has decimals, and this currency is used without them here")
  other = "GROSS"; if prices == "GROSS" then other = "NET"
  if self~same(self~amounts(lines, "RATE", u, dir, other), stated) then return self~verdict(d, "WRONG", "NET_AND_GROSS_MIXED", "VAT was worked out as if the prices were" word("with without", 1 + (other == "NET")) "VAT")
  /* one rate for all lines */
  if want["rates"]~items > 1 then do x over want["rates"]; one = .array~new; do l over lines; y = l~copy; y["rate"] = x["rate"]; one~append(y); end; if self~amounts(one, "RATE", u, dir, prices)["vat"] = stated["vat"]~string then return self~verdict(d, "WRONG", "ONE_RATE_FOR_ALL", "VAT was worked out at" x["rate"] || "% for every line"); end
  /* can rounding explain it at all? Each line can lose or win one unit at most */
  if abs(d["difference"]) < u * (lines~items + want["rates"]~items) then return self~verdict(d, "WRONG", "ROUNDING_UNEXPLAINED", "the difference is small enough to come from rounding, and no method that is known here gives it")
  return self~verdict(d, "WRONG", "NOT_ROUNDING", "the difference is too large to come from rounding: look at the rates, the prices and the discounts")
::method verdict class private
  use strict arg d, v, f, t
  d["verdict"] = v; d["fault"] = f; d["says"] = t; return d
::method same class private
  use strict arg a, stated
  do k over .array~of("vat", "net", "gross"); if stated[k] \== .nil then if stated[k]~string \= a[k] then return .false; end
  if stated["rates"] \== .nil then do; if stated["rates"]~items \= a["rates"]~items then return .false; do x over stated["rates"]; hit = .false; do y over a["rates"]; if y["rate"] = x["rate"]~string & y["vat"] = x["vat"]~string then hit = .true; end; if \hit then return .false; end; end
  return .true
