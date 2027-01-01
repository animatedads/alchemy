/* make_book.rex -- rexx tools/make_book.rex [FILE] : makes the book of this node, which the plugin trade only reads. For the operator.
 *  FILE, or TRADE_TARIFF_BOOK, or the folder book of this package. src must be on REXX_PATH. About 40 seconds.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
parse arg file; file = file~strip; if file == "" then file = .TariffBook~home
p = file~lastPos("/"); if p > 1 then call SysMkDir file~left(p - 1)
call time "R"; b = .TariffBook~open(file); if b~made then say "made" file "in" time("E")~format(, 0) "seconds:" b~list; else say file "is there already:" b~list
::requires "TariffBook.cls"
