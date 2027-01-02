/* sheet.rex CARDS EXAMPLES - the test sheet by itself: nothing runs (B33 to B36, B41).  Claude (Opus 5.6), 1 January 2027 */
parse arg folder ex .; n = 0; bad = 0; nl = "0A"x; cards = .CageCards~new(folder)
do f over .array~of("3am", "blackout", "build"); t = cageRead(ex"/"f".cage"); d = .CageDesign~new(cards, t); call check "B33 the example" f "is read and written the same", .CageDesign~new(cards, d~text)~text == d~text & d~sheet~checks~items > 0 & all(d) == "", all(d); end
d = .CageDesign~new(cards, cageRead(ex"/office.cage")); call check "B33 a design without a sheet has no line of one", d~text~pos("#!") = 0, d~text
d = .CageDesign~new(cards, cageRead(ex"/3am.cage")); s = d~sheet; before = s~checks~items
call check "B41 the text without the faults", d~text(.false, "", .true)~pos("15 deny") = 0 & d~text(.false, "", .true)~pos("#! fault (hidden) 2") > 0, d~text(.false, "", .true)
e = .CageDesign~new(cards, d~text(.false, "", .true)); e~sheet~unhide(s); call check "B41 written back, they are there again", e~text == d~text, ""
call refused "B41 a hidden fault that nobody knows", "INVALID_ARGUMENT", "hidden fault", .CageDesign~new(cards, d~text(.false, "", .true))~sheet, "unhide"
c = s~check("two words  here", "web", " ls -l ", "a => b"~left(1), "HAS"); call check "B35 a check is kept in plain form", c~text == "check two words here = WEB: ls -l => a", c~text
c = s~check("Two Words Here", "WEB", "ls", "x", "not", .true); call check "B35 the same name changes it", s~checks~items = before + 1 & c~text == "late Two Words Here = WEB: ls !> x", c~text s~checks~items
s~noCheck("two words here"); call check "B35 and it is removed", s~checks~items = before, s~checks~items; call refused "B35 one that is not there", "NOT_FOUND", "no check", s, "noCheck", "nobody"
c = s~check("arrow", "WEB", "echo 'a => b' | cat", "b", "has"); z = .CageSheet~fromText(s~lines~toString("L", nl)); call check "B33 a line that has an arrow in it", z~checks~lastItem~line == "echo 'a => b' | cat" & z~checks~lastItem~expect == "b", z~checks~lastItem~text
call refused "B35 an arrow in what is expected", "INVALID_ARGUMENT", "cannot hold", s, "check", "a", "WEB", "ls", "x => y"; call refused "B35 nothing expected", "INVALID_ARGUMENT", "no text to look for", s, "check", "a", "WEB", "ls", ""; call refused "B35 a kind", "INVALID_ARGUMENT", "has, not or same", s, "check", "a", "WEB", "ls", "x", "maybe"; call refused "B35 a name with =", "INVALID_ARGUMENT", "without the sign", s, "check", "a = b", "WEB", "ls", "x"
call refused "B34 two lines in one", "INVALID_ARGUMENT", "one line", s, "check", "a", "WEB", "ls" || nl || "rm x", "x"
do x over .array~of("WEB", "shutdown", "power off", "power half WEB", "cut", "cut A B", "cut ../x", "save: ", "/etc: x", "rewind 3", "(something) 1"); call refused "B34 no step:" x, "INVALID_ARGUMENT", "", s, "step", x; end
do x over .array~of("web: ls|WEB: ls", "POWER OFF web|power off WEB", "Cut core1-core2|cut CORE1-CORE2", "spoil WEB loss 20 7|spoil WEB loss 20 7", "mend edge:2|mend EDGE:2"); parse var x a "|" b; call check "B34 a step:" a, s~step(a) == b, s~step(a); end
many = .array~new; do 201; many~append("WEB: ls"); end; call refused "B35 201 steps", "RATE_LIMITED", "at most 200", s, "part", "setup", many; call check "B35 and the setup is as it was", s~setup~items = 6, s~setup~items
do 50 - s~checks~items; x = s~check("n" || s~checks~items, "WEB", "ls", "x"); end; call refused "B35 the 51st check", "RATE_LIMITED", "at most 50", s, "check", "one more", "WEB", "ls", "x"
d = .CageDesign~new(cards, cageRead(ex"/blackout.cage")); x = d~change("NODEB", "name", "BACKUP"); call check "B36 a new name goes into checks and steps", d~text~pos("NODEB:") = 0 & d~text~pos("#! fault power off BACKUP") > 0 & d~text~pos("= BACKUP: RUNSQL") > 0 & all(d) == "", d~text all(d)
d~remove("BACKUP"); call check "B34 what is not there any more is a hint, and stops nothing", all(d)~pos("BACKUP is not there") > 0 & stops(d) == "", all(d)
d~sheet~part("faults", .array~of("cut NOBODY", "power off CORE1")); call check "B34 a cable that is not there, too", all(d)~pos("the cable NOBODY") > 0, all(d)
do x over .array~of("#! bomb X", "#! check a = B", "#! check a B: ls => x", "#! setup", "#! fault rm -rf /"); call text x; end
say n - bad "of" n "passed"; exit bad > 0
all: o_ = ""; do p_ over arg(1)~problems; o_ = o_ p_[2]; end; return o_~strip
stops: o_ = ""; do p_ over arg(1)~problems; if p_[3] = 1 then o_ = o_ p_[2]; end; return o_~strip
refused: signal on syntax name no; w_ = arg(5); a_ = .array~new; do i_ = 6 to arg(); a_~append(arg(i_)); end; r_ = arg(4)~sendWith(w_, a_); call check arg(1), .false, "it was done"; return
no: y_ = cageWhy(condition("O")); call check arg(1), y_~code == arg(2) & (arg(3) == "" | y_~detail~pos(arg(3)) > 0), y_ y_~where; return
text: signal on syntax name no2; r_ = .CageDesign~new(cards, "switch A" || nl || arg(1)); call check "B33 refused:" arg(1), .false, "read"; return
no2: y_ = cageWhy(condition("O")); call check "B33 refused:" arg(1), y_~code == "INVALID_ARGUMENT" & y_~detail~abbrev("line 2:"), y_ y_~where; return
check: n += 1; if arg(2) then say "   ok   " arg(1); else do; bad += 1; say "   FAILED" arg(1) "|" arg(3); end; return
::requires "CageDesign.cls"
