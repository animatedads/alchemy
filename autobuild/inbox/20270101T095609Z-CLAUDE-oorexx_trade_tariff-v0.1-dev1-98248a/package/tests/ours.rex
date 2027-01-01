/* ours.rex -- rexx tests/ours.rex BOOK < lines "CODE COUNTRY": for each the measures of the two ways, for tests/judge.py.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
parse arg file day .; b = .TariffBook~open(file, "data"); m = .TariffMeasures~new(b, "data")
do while lines() > 0
  parse linein c k; l = c k"|"
  do w over .Array~of("IMPORT", "EXPORT"); d = m~details(c, w, k, day); do g over .Array~of("duties", "lower", "extra", "controls", "units"); do z over d[g]; l = l || w~left(1)":"z["type"]":"z["area"]":"z["quota"]":"z["duty"]~space(0)";"; end; end; end
  say l
end
::requires "TariffBook.cls"
::requires "TariffMeasures.cls"
