/* test_gsm_units.rex -- the conversion table checked against itself: every
 *  factor must agree with the relations that define the units.
 *  Architecture: Tom Dyer. Code and cases: Claude (Fable 5.2), 2026-12-22.
 *  Written after three factors were entered a thousand times out.
 */
numeric digits 30
g = .GsmTyped~new
none = .directory~new
fails = 0; n = 0
rel = .array~of( -
  "2000 lb:avoirdupois = 1 ton:short", "2240 lb:avoirdupois = 1 ton:long", "1000 kg = 1 ton:tonne", -
  "16 ounce:weight = 1 pound:weight", "7000 grain:troy = 1 pound:weight", "14 pound:weight = 1 stone", -
  "16 dram:avoirdupois = 1 ounce:weight", "8 dram:apothecary = 1 ounce:troy", "12 ounce:troy = 1 pound:troy", -
  "480 grain:troy = 1 ounce:troy", "60 grain:troy = 1 dram:apothecary", -
  "12 inch = 1 foot", "3 foot = 1 yard", "22 yard = 1 chain", "5280 foot = 1 mile:statute", "80 chain = 1 mile:statute", -
  "20 ounce:fluid_imperial = 1 pint:imperial", "16 ounce:fluid_us = 1 pint:us_liquid", -
  "8 dram:fluid_us = 1 ounce:fluid_us", "8 dram:fluid_imperial = 1 ounce:fluid_imperial", -
  "2 tablespoon:us = 1 ounce:fluid_us", "8 pint:imperial = 1 gallon:imperial", "8 pint:us_liquid = 1 gallon:us_liquid", -
  "2 pint:imperial = 1 quart:imperial", "2 pint:us_liquid = 1 quart:us_liquid", "8 ounce:fluid_us = 1 cup:us_customary", -
  "10 ounce:fluid_imperial = 1 cup:imperial", "231 inch3 = 1 gallon:us_liquid")
do r over rel
  parse var r ka ua "=" kb ub
  ua = ua~strip; ub = ub~strip
  if ua == "inch3" then va = (254 / 10000) ** 3 * 1000
  else do
    fa = g~factor(ua, none)
    if fa == .nil then do; n = n + 1; fails = fails + 1; say "FAIL no factor for" ua; iterate; end
    parse value fa[1] with p "/" q; va = p / q
  end
  fb = g~factor(ub, none)
  if fb == .nil then do; n = n + 1; fails = fails + 1; say "FAIL no factor for" ub; iterate; end
  parse value fb[1] with p "/" q; vb = p / q
  n = n + 1
  if abs(ka * va - kb * vb) > vb / 100000000 then do; fails = fails + 1; say "FAIL" r "(" || ka * va "against" kb * vb || ")"; end
end
if fails = 0 then say "PASS test_gsm_units:" n "relations"
else say "FAIL test_gsm_units:" fails "of" n
exit (fails > 0)
::requires "GsmTyped.cls"
