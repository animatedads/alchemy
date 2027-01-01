/* sd09_exec.rex -- REXX for TSO in the running studio: checked without an MVS, a fault at its line, punched
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.OodUi~use("en")
here = directory(); dir = here"/sd09_shop"; call SysMkDir dir
p = .OodProject~new("Shop"); d = .OodDesign~new("Shopfront"); p~addForm(d)
p~addDoc("BILL", "BILL.exec", .resources["BILL"]~makeString || "0a"x)
why = p~save(dir"/shop.oodproj"); if why \== "" then say "not saved:" why
.local["SD.PICKS"] = .queue~of("Programs (AS/400, MVS)")
studio = .TestStudio~new(dir"/shop.oodproj")
studio~execute("SHOWTOP")
say "sd09 ended"
return 0
::requires "OodStudio.cls"
-- Plugin views... chosen without its list's window, as in the designer's own tests (st20_views)
::class TestStudio subclass OodStudio
::method pickOne
  use strict arg title, names
  want = .local["SD.PICKS"]~pull; i = names~index(want); if i == .nil then i = 0
  if i = 0 then say "offered:" names~makeString("L", "; ")
  say "chosen:" want (i > 0)
  return i
::resource BILL
/* REXX: orders are read, priced, kept in a data set and listed */
/*% vat 20 */
/*< bolts 120 0.25 */
/*< nuts  300 0.10 */
/*< hinge  12 4.50 */
arg word rate .
total = 0; n = 0
do forever
  pull item qty price .
  if item = '' then leave
  value = qty * price
  total = total + value
  n = n + 1
  o.n = left(item, 8) right(qty, 6) money(value)
end
o.0 = n
"ALLOC FI(BILL) UNIT(SYSDA) SPACE(1,1) TRACKS NEW DELETE",
  "RECFM(F,B) LRECL(80) BLKSIZE(800)"
"EXECIO * DISKW BILL (STEM O. FINIS"
"EXECIO * DISKR BILL (STEM R. FINIS"
do i = 1 to r.0
  say strip(r.i, 'T')
end
say left('TOTAL', 15) money(total)
say left(word rate'%', 15) money(total * rate / 100)
x = outtrap('L.')
"LISTDS 'SYS1.PARMLIB'"
x = outtrap('OFF')
say 'TSO KNOWS' strip(l.1)
if total > 100 then exit 4
exit 0
::END
