/* make_book.rex -- rexx tools/make_book.rex [UK EU US AU] : makes the books of this node, all four when none is named. The plugin trade only reads them.
 *  For the operator. TRADE_TARIFF_BOOK, or the folder book of this package, says where; .eu, .us and .au stand behind the name. src must be on REXX_PATH.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
parse upper arg places; if places~strip == "" then places = .TariffBook~places
do place over places~makeArray(" ")
  if wordPos(place, .TariffBook~places) = 0 then do; say "no list for" place || ": there are" .TariffBook~places; exit 1; end
  file = .TariffBook~home(place); p = file~lastPos("/"); if p > 1 then call SysMkDir file~left(p - 1)
  if .TariffBook~ready(file, .TariffBook~data(place)) then do; say file "is there already"; iterate; end
  call time "R"; b = .TariffBook~ofPlace(place); if b~made then say "made" file "in" time("E")~format(, 0) "seconds:" b~list; else say file "is there already:" b~list
end
::requires "TariffBook.cls"
