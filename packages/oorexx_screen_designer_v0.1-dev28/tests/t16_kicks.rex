/* t16_kicks.rex -- COBOL with EXEC CICS: what can be said without MVS, and examples/SHOP.kicks whole when KICKS is there.
   For the second part: AOS_HOME, AOS_VOLUMES, and KICKS_WORK, a work folder of AlchemyOS3xx with the overlay 40-kicks and aos.state.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~n = 0; .local~bad = 0; here = filespec("location", .context~package~name); if here~left(1) \== "/" then here = directory()"/"here; ex = here"../examples/"
f = .Bms3270Target~new~read("SHOPSET", linesOf(ex"SHOPSET.bms")); r = f~record("SHOPMAP")
call check "the map has nothing wrong", .Bms3270Target~new~problems(f)~items = 0, .Bms3270Target~new~problems(f)~toString
k = .KicksSystem~new(.nil); call check "a send before a screen", k~send("X=1")~pos("Which map") > 0
k~fields(r)
do x over .array~of("NOTHERE=1|no entry field NOTHERE", "BALANCE=1|no entry field BALANCE", "CUSTNO=1234567|has 6 places", "CUSTNO=1; F99X|No key of a 3270"); parse var x a "|" b; call check "refused:" a, k~send(a)~pos(b) > 0, k~send(a); end
src = linesOf(ex"SHOPCUST.cob"); long = 0; do l over src; if l~length > 72 then long += 1; end; call check "no line of the program goes past column 72", long = 0
signal on syntax name refused; ignore = os3Deck(.RpgUnit~new("SHOPCUST", "cob", src~makeString("L", "0a"x))); call check "a deck does not take EXEC CICS", .false; signal live
refused: call check "a deck does not take EXEC CICS, and says where it goes", condition("O")~message~pos("Kicks.rex") > 0, condition("O")~message
live:
w = value("KICKS_WORK", , "ENVIRONMENT"); h = value("AOS_HOME", , "ENVIRONMENT"); v = value("AOS_VOLUMES", , "ENVIRONMENT")
if w == "" | h == "" | v == "" then say "t16: KICKS itself not run: KICKS_WORK, AOS_HOME or AOS_VOLUMES is not set"
else do
  o = .array~new; p = here"../plugins/"
  root = h"/.."; if SysIsFileDirectory(h"/../oorexx_logging_stream_target_v0.1") then root = h"/../.."                      -- (a package beside the others, or the older folder)
  address system "QUIET=1 AOS_PROGRAM='"p"rpg/Kicks.rex' ALCHEMY_REPO_ROOT='"root"' REXX_PATH='"p"rpg:"p"screens:'$REXX_PATH sh '"h"/aos.sh' kicks '"v"' '"w"' '"ex"SHOP.kicks' 2>&1" with output using (o)
  call check "in KICKS: the map, the program and 23 answers of examples/SHOP.kicks", o~toString("L", "|")~pos("kicks: 23 as said, 0 not") > 0, o~toString("L", "0a"x)
end
say "t16:" .n "checks," .bad "wrong"; exit .bad > 0
linesOf: procedure; s = .stream~new(arg(1)); a = s~arrayIn; s~close; return a
check: .local~n = .n + 1; if arg(2) then say "  ok   " arg(1); else do; .local~bad = .bad + 1; say "  WRONG" arg(1); if arg(3, "E") then say arg(3)~string~right(1500)~strip; end; return
::requires "Kicks.cls"
::requires "Bms3270Target.cls"
::requires "RpgEngine.cls"
::requires "Decks.cls"
