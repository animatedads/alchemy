/* test_save.rex - save files: there and back, to another system, and what a restore must not give away.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
here = filespec("location", .context~package~name); tmp = SysTempFileName("/tmp/as400-test-??????"); call SysMkDir tmp
s = .As400System~new(tmp"/one", "ONE"); j = s~newJob("H", "QSECOFR"); .local~j = j
ignore = s~attach(j, here"../examples/SHOP"); call ok "CHGCURLIB SHOP"; call ok "CALL STOCKRUN"
call put "SCOTS.lf", .array~of("     A          R STOCKR                    PFILE(STOCK)", "     A          K ITEM", "     A          S WAREHOUSE                 COMP(EQ 'GLA')"); say "  " s~attach(j, tmp"/SCOTS.lf", "SHOP")~toString("L", " ")
call put "BUMP.rpgle", .array~of("     FSCOTS     UF   E             DISK", rpg("READ", "SCOTS", 90), rpg("DOW", "NOT *IN90"), rpg("EVAL", "ONHAND = ONHAND + 1"), rpg("UPDATE", "STOCKR"), rpg("READ", "SCOTS", 90), rpg("ENDDO"), rpg("EVAL", "*INLR = *ON")); say "  " s~attach(j, tmp"/BUMP.rpgle", "SHOP")~toString("L", " ")
call ok "CRTDTAARA NEXT *DEC (5 0) VALUE(17)"; call ok "CRTDTAQ Q"; call ok "CALL QSNDDTAQ PARM(Q SHOP 'it''s & <one>')"; call ok "CRTMSGQ M"; call ok "SNDMSG 'private' TOMSGQ(M)"; call ok "CRTUSRPRF ANN"; call ok "CRTUSRPRF APPOWN"; call ok "GRTOBJAUT STOCK *FILE ANN *ALL"
call ok "CRTLIB SAVES"; call ok "CRTSAVF SAVES/A"

say "there and back"
call refuses "RSTLIB SHOP SAVES/A", "CPF3782", "nothing is saved in it"; call ok "SAVLIB SHOP SAVES/A"; call refuses "SAVLIB SHOP SAVES/A", "CPF3782", "it is not written over by accident"; call ok "SAVLIB SHOP SAVES/A CLEAR(*ALL)"
call shows "DSPSAVF SAVES/A", "STOCKRUN"; call shows "DSPSAVF SAVES/A", "library SHOP"
stock = rows("SHOP", "STOCK"); call SysSleep 1.2                        /* so a time that is not kept shows */
call ok "RSTLIB SHOP SAVES/A RSTLIB(COPY)"
call check "the same objects, but the private authority", picture("COPY") == picture("SHOP"), differs(picture("COPY"), picture("SHOP"))
call check "the same records", rows("COPY", "STOCK") == stock, rows("COPY", "STOCK")
call check "a data queue with its entries, a message queue without its messages", .j~libraryNamed("COPY")~find("Q", "*DTAQ")~entries[1]~data == "it's & <one>" & .j~libraryNamed("COPY")~find("M", "*MSGQ")~messages~items = 0
call check "the logical file is over the copy", .j~libraryNamed("COPY")~find("SCOTS", "*FILE")~baseNames[1] == "COPY/STOCK"
call ok "CHGCURLIB COPY"; call ok "CALL BUMP"; call check "a restored program works on the copy, and only there", rows("COPY", "STOCK") \== stock & rows("SHOP", "STOCK") == stock; call ok "CHGCURLIB SHOP"
call ok "CALL BUMP"; call ok "CHGDTAARA NEXT 99"; call ok "RSTLIB SHOP SAVES/A"; call check "restored over what is there: the records as they were saved", rows("SHOP", "STOCK") == stock; call shows "DSPDTAARA NEXT", "'17'"
call check "  and what is there keeps its private authorities", .j~libraryNamed("SHOP")~find("STOCK", "*FILE")~authorities["ANN"] == "*ALL"
call ok "CHGDTAARA NEXT 5"; call ok "RSTOBJ NEXT SHOP SAVES/A"; call shows "DSPDTAARA NEXT", "'17'"; call refuses "RSTOBJ NOTHING SHOP SAVES/A", "CPF3770", "an object that is not in it"; call refuses "RSTLIB OTHER SAVES/A", "CPF3780", "another library"
call ok "CRTSAVF SAVES/B"; call ok "SAVOBJ SHOP/S* OBJTYPE(*FILE) SAVF(SAVES/B)"; call ok "RSTLIB SHOP SAVES/B RSTLIB(PART)"; call check "a part: names that begin so", names("PART") == "SCOTS STOCK", names("PART")
call ok "CRTSAVF SAVES/C"; call ok "SAVOBJ SHOP/SCOTS *FILE SAVF(SAVES/C)" ; call ok "SAVOBJ OBJ(SHOP/SCOTS) OBJTYPE(*FILE) SAVF(SAVES/C) CLEAR(*ALL)"; call ok "RSTLIB SHOP SAVES/C RSTLIB(ALONE)"
call check "a logical file alone stays over the file where it was", .j~libraryNamed("ALONE")~find("SCOTS", "*FILE")~baseNames[1] == "SHOP/STOCK"

say "to another system"
say "  " s~export(j, .As400Qualified~new("SAVES/A"), tmp"/carry"); t = .As400System~new(tmp"/two", "TWO"); k = t~newJob("H", "QSECOFR"); .local~j = k
say "  " t~attach(k, tmp"/carry.as4sav", "SAVES")~toString("L", " "); call ok "RSTLIB SHOP SAVES/CARRY"; call ok "CHGCURLIB SHOP"; call check "the records", rows("SHOP", "STOCK") == stock; call ok "CALL BUMP"; call ok "CALL STOCKRUN"
say "damage"
raw = read(tmp"/carry.as4sav")
call damaged "one letter", raw~changeStr("OBJECT", "OBJECX", 1); call damaged "the end is missing", raw~left(raw~length % 2); call damaged "one record taken out", cut(raw); call damaged "something else", "PK" || copies("x", 50)
say "what a restore must not give away"
.local~j = j; call ok "CHGOBJOWN SHOP/BUMP *PGM APPOWN"; call ok "CHGPGM SHOP/BUMP *OWNER"; call ok "SAVLIB SHOP SAVES/A CLEAR(*ALL)"; op = s~newJob("O", "QSYSOPR"); ann = s~newJob("A", "ANN")
.local~j = ann; call refuses "SAVLIB SHOP SAVES/A", "CPF3782", "ANN"; o = ann~do("RSTLIB SHOP SAVES/A")
call check "ANN may replace the one file she has *ALL on, and none of the others", o~message~id == "CPF3773" & o~text~pos("1 objects are restored") > 0 & o~text~pos("SHOP/STOCK *FILE: ") = 0, o~text
.local~j = j; call ok "GRTOBJAUT SHOP/STOCK *FILE *PUBLIC *EXCLUDE"; .local~j = op; call refuses "DSPPFM SHOP/STOCK", "CPF9802", "the operator may not read it"; call ok "CRTSAVF QGPL/OPS"; call ok "SAVLIB SHOP QGPL/OPS"; call ok "RSTLIB SHOP QGPL/OPS RSTLIB(MINE)"
call refuses "DSPPFM MINE/STOCK", "CPF9802", "with *SAVSYS he saves and restores it, and still cannot read it"
b = s~library("MINE")~find("BUMP", "*PGM"); call check "the program keeps its owner, and does not lend his authority", b~owner == "APPOWN" & \b~adopts, b~owner b~adopts
.local~j = j; call ok "RSTLIB SHOP SAVES/A RSTLIB(REAL)"; b = s~library("REAL")~find("BUMP", "*PGM"); call check "  the security officer's restore does", b~adopts
say "  " s~export(j, .As400Qualified~new("SAVES/A"), tmp"/second"); .local~j = k; say "  " t~attach(k, tmp"/second.as4sav", "SAVES")~toString("L", " "); call ok "RSTLIB SHOP SAVES/SECOND RSTLIB(NEW)"
b = t~library("NEW")~find("BUMP", "*PGM"); call check "an owner that is not here: QDFTOWN, and *PUBLIC is out of a program that lends his authority", b~owner == "QDFTOWN" & b~public == "*EXCLUDE", b~owner b~public
say "a forged file"
lines = raw~makeArray("0A"x); f = .As400SaveFile~new("X")
call forged "a type that is no type", "OBJECT AS400USERPROFILE *USRPRF ROOT", .directory~of(.array~of("NAME", "ROOT"), .array~of("SPECIAL", "*ALLOBJ")), "no type that is restored"
call forged "a class of the interpreter", "OBJECT STREAM *PGM X", .directory~of(.array~of("NAME", "X")), "no type that is restored"
call forged "a name that leaves the library", "OBJECT AS400DATAAREA *DTAARA ../../X", .directory~of(.array~of("NAME", "../../X")), "is no name"
say "a restore that fails"
.local~j = j; was = rows("SHOP", "STOCK"); x = s~library("SHOP")~find("STOCK", "*FILE"); o = f~class~new("Y"); o~save(s~library("SHOP"), .array~of(x), s); a = o~objects; a[1][5]~append(.array~of("GLA", "SHORT"))
r = .As400Restore~new(j, s~library("SHOP"), "SHOP")~run(a); call check "a record with too few values: refused, and the records that were there are back", r~failed~items = 1 & rows("SHOP", "STOCK") == was, r~failed~toString rows("SHOP", "STOCK")
call put "UNI.pf", .array~of("     A                                      UNIQUE", "     A          R UNIR", "     A            K1             4A", "     A          K K1"); say "  " s~attach(j, tmp"/UNI.pf", "SHOP")~toString("L", " ")
x = s~library("SHOP")~find("UNI", "*FILE"); x~add(.array~of(.array~of("AAAA"), .array~of("BBBB"))); was = rows("SHOP", "UNI"); o = .As400SaveFile~new("Z"); o~save(s~library("SHOP"), .array~of(x), s); a = o~objects; a[1][5]~append(.array~of("AAAA"))
r = .As400Restore~new(j, s~library("SHOP"), "SHOP")~run(a); call check "the same key twice in a file that is UNIQUE: refused by the database, and the records are back", r~failed~items = 1 & rows("SHOP", "UNI") == was, r~failed~toString rows("SHOP", "UNI")
r = .As400Restore~new(j, s~createLibrary("FRESH"), "SHOP")~run(a); call check "  into a library without it: no half a file is left", r~failed~items = 1 & s~library("FRESH")~objects~items = 0, r~failed~toString
a = o~objects; r = .As400Restore~new(j, s~library("FRESH"), "SHOP")~run(a); call check "  and a good one after it works", r~done = 1 & rows("FRESH", "UNI") == was, r~failed~toString
call ok "CRTLIB OLD"; call put "STOCK.pf", .array~of("     A          R STOCKR", "     A            ITEM           8A"); say "  " s~attach(j, tmp"/STOCK.pf", "OLD")~toString("L", " "); o = j~do("RSTOBJ STOCK SHOP SAVES/A RSTLIB(OLD)"); call check "a file with another format is not replaced", o~message~id == "CPF3773" & o~text~pos("CPF3283") > 0, o~text
s~powerDown; s = .As400System~new(tmp"/one", "ONE"); .local~j = s~newJob("H", "QSECOFR"); call ok "RSTLIB SHOP SAVES/A RSTLIB(AFTER)"; call check "a save file over a power down", rows("AFTER", "STOCK") == rows("REAL", "STOCK")
s~powerDown; t~powerDown; address system "rm -rf '"tmp"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0

forged: procedure expose lines k t; use arg what, head, d, wants
  a = .array~of(lines[1], head); do n over d~allIndexes; a~append("" n~c2x d[n]~c2x); end; a~append(.As400SaveFile~seal(a)); f = .As400SaveFile~new("F"); f~take(a)
  r = .As400Restore~new(k, t~library("QGPL"), "SHOP")~run(f~objects); call check "  " || what, r~done = 0 & r~failed~toString~pos(wants) > 0, r~failed~toString; return
damaged: procedure expose tmp t k; p = .stream~new(tmp"/bad.as4sav"); p~open("write replace"); p~charOut(arg(2)); p~close; call check "  " || arg(1), late(t, k, tmp"/bad.as4sav") == "ALC0015" & t~library("SAVES")~find("BAD", "*FILE") == .nil, late(t, k, tmp"/bad.as4sav"); return
late: procedure; use arg t, k, p; signal on syntax name l1; x = t~attach(k, p, "SAVES"); return x~toString; l1: return as400Caught(condition("O"))~id
cut: procedure; use arg raw; a = raw~makeArray("0A"x); do i over a~allIndexes; if a[i]~left(4) == "ROW " then do; a~delete(i); leave; end; end; return a~toString("L", "0A"x)
read: procedure; p = .stream~new(arg(1)); t = p~charIn(1, p~chars); p~close; return t
rows: procedure; t = ""; do r over .j~libraryNamed(arg(1))~find(arg(2), "*FILE")~rows; t = t r~toString("L", "|"); end; return t~strip
differs: procedure; parse arg a, b; n = compare(a, b); return "at" n":" a~substr(max(1, n - 60), 160) "<>" b~substr(max(1, n - 60), 160)
names: procedure; t = ""; do o over .j~libraryNamed(arg(1))~objects; t = t o~name; end; return t~strip
picture: procedure; t = ""; do o over .j~libraryNamed(arg(1))~objects; d = o~state; if o~isA(.As400LogicalFile) then d~remove("BASE"); if o~isA(.As400MessageQueue) then iterate; t = t o~type o~name; do i over d~allIndexes~sort; if i~left(4) \== "AUT." then t = t i"="d[i]; end; end; return t
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; c = arg(1); o = .j~do(c); m = "nothing"; if o~message \== .nil then m = o~message~id; call check "  " || arg(2) || ":" arg(3), m == arg(2), c "->" o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~ok & o~text~pos(arg(2)) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(1200)~strip
  return
put: procedure expose tmp; f = .stream~new(tmp"/"arg(1)); f~open("write replace"); do l over arg(2); f~lineOut(l); end; f~close; return
rpg: procedure; l = "     C"~left(25) || arg(1)~left(10) || arg(2); if arg(3, "E") then l = l~left(74) || arg(3); return l
::requires "As400System.cls"
