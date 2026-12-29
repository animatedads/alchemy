/* tables.rex -- writes VatTables.cls from the tables in data/: in the core a plugin reads no files. rexx bin/tables.rex, from the package folder.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27. */
o = .array~of("/* VatTables.cls -- made by bin/tables.rex from the tables in data/. Do not edit: edit the data and make it again.", " *  Architecture: Tom Dyer. Data and code: Claude (Opus 5.6), 2026-12-27. */", "::class VatTables public", '::constant module_version "0.1-dev11"', '::constant module_lastChanged "2026-12-27"', "::constant names ""au_digital rates rounding uk_rates uk_sale""", "/* the lines of a table, as they are in data/ */", "::method lines class", "  use strict arg name", "  return .resources[name~upper]")
do n over "au_digital rates rounding uk_rates uk_sale"~makeArray(" ")
  s = .stream~new("data/"n".txt"); o~append('::resource' n 'end "::END-T"'); do t over s~arrayIn; o~append(t); end; s~close; o~append("::END-T")
end
if arg(1) == "check" then do; f = .stream~new("VatTables.cls"); a = f~arrayIn; f~close; same = a~makeString("L", "0A"x) == o~makeString("L", "0A"x); say "AP10" word("FAIL PASS", 1 + same); exit \same; end
f = .stream~new("VatTables.cls"); f~open("write replace"); do t over o; f~lineOut(t); end; f~close; say "VatTables.cls:" o~items "lines"
