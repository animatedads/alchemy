/* VatUk.cls -- the United Kingdom: not one rule but a list of permitted methods. VAT Notice 700, 17.5 to 17.6, and the HMRC manual VATREC12000.
 *  Each method is a rule of the endpoint VatRoundingUK, with its paragraph. This class works each of them out.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27. */
::options digits 60
::requires "VatMoney.cls"
::class VatUk public
::constant module_version "0.1-dev12"
::constant module_lastChanged "2026-12-27"
::constant sellers "INVOICE_TRADER RETAILER RETAIL_SCHEME"
::constant bases "WHOLE_INVOICE LINE UNIT"
/* seller|basis|method|source */
::method table class
  return .array~of("INVOICE_TRADER|WHOLE_INVOICE|TOTAL_DOWN|Notice 700, 17.5: the total VAT may go down to a whole penny",,
    "INVOICE_TRADER|WHOLE_INVOICE|TOTAL_NEAREST|VATREC12030: below half a penny down, from half a penny up. 17.5 permits rounding down and does not demand it",,
    "INVOICE_TRADER|LINE|LINE_TENTH_DOWN|Notice 700, 17.5.1: each line down to 0.1p",,
    "INVOICE_TRADER|LINE|LINE_HALF|Notice 700, 17.5.1: each line to the nearest 0.5p",,
    "INVOICE_TRADER|LINE|LINE_PENNY|Notice 700, 17.5.1: each line to the nearest 1p",,
    "INVOICE_TRADER|UNIT|UNIT_THREE|Notice 700, 17.5.2: each unit to 4 decimals of a pound and then to 3",,
    "INVOICE_TRADER|UNIT|UNIT_HALF|Notice 700, 17.5.2: each unit to the nearest 0.5p, and never to nil",,
    "INVOICE_TRADER|UNIT|UNIT_PENNY|Notice 700, 17.5.2: each unit to the nearest 1p, and never to nil",,
    "RETAILER|WHOLE_INVOICE|TOTAL_NEAREST|Notice 700, 17.6: up or down, and not always down",,
    "RETAILER|LINE|LINE_PENNY|Notice 700, 17.6 and VATREC12020: each line up or down to the nearest 1p",,
    "RETAILER|LINE|LINE_FOUR|VATREC12020: at least 5 decimals of a pound, rounded to 4",,
    "RETAILER|LINE|LINE_SIX_CUT|VATREC12020: cut off at 6 decimals of a pound or later",,
    "RETAIL_SCHEME|WHOLE_INVOICE|USE_THE_SCHEME|Notice 700, 17.6: does not apply to who uses a retail scheme")
/* the totals a method can give: an array, because the notice lets the last step go down to a whole penny and does not demand it */
::method totals class
  use strict arg method, lines, seller, prices = "NET"
  parse var method level "_" kind; t = 0
  do l over lines
    q = 1; if l["quantity"] \== .nil then q = l["quantity"]~string; p = l["price"]~string; r = l["rate"]~string
    if level == "UNIT" then do
      x = .VatMoney~taxIn(p, r, prices)
      select
        when kind == "THREE" then x = .VatMoney~to(.VatMoney~to(x, 0.0001), 0.001)
        when kind == "HALF" then do; y = x; x = .VatMoney~to(x, 0.005); if x = 0 & y \= 0 then x = 0.005 * sign(y); end
        otherwise do; y = x; x = .VatMoney~to(x, 0.01); if x = 0 & y \= 0 then x = 0.01 * sign(y); end
      end
      t = t + x * q; iterate
    end
    x = .VatMoney~taxIn(.VatMoney~to(p * q, 0.01), r, prices)
    select
      when kind == "TENTH_DOWN" then x = .VatMoney~to(x, 0.001, "DOWN")
      when kind == "HALF" then x = .VatMoney~to(x, 0.005)
      when kind == "PENNY" then x = .VatMoney~to(x, 0.01)
      when kind == "FOUR" then x = .VatMoney~to(x, 0.0001)
      when kind == "SIX_CUT" then x = .VatMoney~to(x, 0.000001, "DOWN")
      when kind == "PENNY_DOWN" then x = .VatMoney~to(x, 0.01, "DOWN")      /* not permitted: here to recognise it */
      otherwise nop                                                          /* TOTAL: nothing is rounded before the end */
    end
    t = t + x
  end
  t = t~format(, 30) + 0; down = .VatMoney~to(t, 0.01, "DOWN"); near = .VatMoney~to(t, 0.01)
  if method == "TOTAL_DOWN" then return .array~of(down); if level == "TOTAL" | seller == "RETAILER" | down = near then return .array~of(near)
  return .array~of(down, near)
/* a stated VAT against the permitted methods */
::method check class
  use strict arg methods, lines, stated, seller, prices = "NET"
  d = .directory~new; d["methods"] = .array~new; v = stated["vat"]~string
  do m over methods; do t over self~totals(m, lines, seller, prices); if t = v then do; d["methods"]~append(m); leave; end; end; end
  if d["methods"]~items > 0 then return self~said(d, "RIGHT", "", "a permitted method gives this VAT. Use the same method always")
  if seller == "RETAILER" then if self~totals("TOTAL_DOWN", lines, seller, prices)[1] = v then return self~said(d, "WRONG", "RETAILER_ROUNDED_DOWN", "a retailer may not round the VAT down (Notice 700, 17.6)")
  if self~totals("LINE_PENNY_DOWN", lines, "RETAILER", prices)[1] = v then return self~said(d, "WRONG", "LINE_DOWN_TO_PENNY", "each line was rounded down to a whole penny. By line, only 0.1p may be rounded down to (Notice 700, 17.5.1)")
  if seller == "RETAILER" then do m over .array~of("LINE_TENTH_DOWN", "LINE_HALF", "UNIT_THREE", "UNIT_HALF", "UNIT_PENNY"); do t over self~totals(m, lines, "INVOICE_TRADER", prices); if t = v then return self~said(d, "WRONG", "METHOD_OF_INVOICE_TRADERS", m "is for invoice traders and not for retailers"); end; end
  r = .directory~new; r["level"] = "LINE_OR_RATE"; r["unit"] = 0.01; r["direction"] = "NEAREST"; only = .directory~new; only["vat"] = v
  z = .VatMoney~check(lines, only, r, prices); if z["verdict"] == "RIGHT" then return self~said(d, "WRONG", "ROUNDED_BY_RATE", "VAT was rounded once for each rate, and the notice speaks of the whole invoice, a line or a unit. HMRC can accept another method that is fair")
  return self~said(d, "WRONG", z["fault"], z["says"])
::method said class private
  use strict arg d, v, f, t
  d["verdict"] = v; d["fault"] = f; d["says"] = t; return d
