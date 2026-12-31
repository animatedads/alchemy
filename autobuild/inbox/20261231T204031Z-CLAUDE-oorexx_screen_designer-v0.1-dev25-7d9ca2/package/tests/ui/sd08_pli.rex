/* sd08_pli.rex -- PL/I in the running studio: run, stepped to inside a called procedure
   Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6). */
.OodUi~use("en")
here = directory(); dir = here"/sd08_shop"; call SysMkDir dir
p = .OodProject~new("Shop"); d = .OodDesign~new("Shopfront"); p~addForm(d)
p~addDoc("PAY", "PAY.pli", .resources["PAY"]~makeString || "0a"x)
why = p~save(dir"/shop.oodproj"); if why \== "" then say "not saved:" why
.local["SD.PICKS"] = .queue~of("Programs (RPG, COBOL, CL, PL/I)")
studio = .TestStudio~new(dir"/shop.oodproj")
studio~execute("SHOWTOP")
say "sd08 ended"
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
::resource PAY
 PAY: PROCEDURE OPTIONS(MAIN);
   /* THREE WAGES AND THEIR TOTAL */
   DCL NAMES(3) CHAR(8) INIT('SMITH','JONES','BROWN');
   DCL HOURS(3) FIXED DEC(5,2) INIT(40, 37.5, 42);
   DCL RATES(3) FIXED DEC(5,2) INIT(12.50, 10, 15);
   DCL (GROSS, TOTAL) FIXED DEC(9,2);
   DCL I FIXED BIN(31);
   TOTAL = 0;
   DO I = 1 TO 3;
     CALL ONE(HOURS(I), RATES(I));
     PUT SKIP EDIT(NAMES(I), GROSS) (A(8), F(10,2));
     TOTAL = TOTAL + GROSS;
   END;
   PUT SKIP EDIT('TOTAL', TOTAL) (A(8), F(10,2));
 ONE: PROCEDURE(H, R);
   DCL (H, R) FIXED DEC(5,2);
   GROSS = H * R;
 END ONE;
 END PAY;
::END
