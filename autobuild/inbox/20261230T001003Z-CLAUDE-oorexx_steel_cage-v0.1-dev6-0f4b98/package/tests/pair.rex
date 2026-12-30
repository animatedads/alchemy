/* pair.rex MODEL FOLDER - two AlchemyOS4 at two switches as a PowerHA pair.  Claude (Opus 5.6) */
parse arg model root; n = 0; bad = 0; c = .SteelCage~fromFile(model, root); x = c~do("NODEA: DSPCLUINF")
call check "HA1 both nodes are ACTIVE", x~pos("NODEA      ACTIVE") > 0 & x~pos("NODEB      ACTIVE") > 0, x; clean = c~digest; at = c~steps~items
call row "NODEA", "BOLT", 10; call check "HA3 the clerk reaches the primary by the address that goes with it", system() == "NODEA", system()
x = c~do("NODEA: CHGCRGPRI SHOPCLU SHOPCRG"); call check "HA2 after a switchover the row is at the other one", rows("NODEB")~pos("BOLT") > 0, rows("NODEB")
x = c~do("CLERK: show"); y = c~do("CLERK: ENTER 8 52 QSECOFR"); call check "HA3 the clerk's old session is over", x~abbrev("THE LINE") | y~abbrev("THE LINE"), y; call check "HA3 the same address is NODEB now", system() == "NODEB", system()
x = c~do("NODEB: CHGCRGPRI SHOPCLU SHOPCRG"); call check "and back", system() == "NODEA" & rows("NODEA")~pos("BOLT") > 0, system()
x = c~do("power off NODEA"); x = c~do("NODEB: DSPCLUINF"); call check "HA4 the partner says PARTITION", x~pos("NODEA      PARTITION") > 0, x; call check "HA4 and does nothing by itself", rows("NODEB")~pos("BOLT") = 0, rows("NODEB")
x = c~do("NODEB: CHGCLUNODE SHOPCLU NODEA *CHGSTS"); x = c~do("NODEB: VRYCFG IASP1 *DEV *ON"); x = c~do("NODEB: STRTCPIFC '10.0.10.10'"); call check "HA4 a person says that it has failed: the rows are there", rows("NODEB")~pos("BOLT") > 0, x rows("NODEB"); call check "HA4 and the clerk works on", system() == "NODEB", system()
x = c~do("power on NODEA"); x = c~do("NODEA: DSPCLUINF"); call check "HA7 the lost system comes back from its disk and knows that it is not active", x~pos("NODEA      INACTIVE") > 0, x; x = c~do("NODEB: DSPCLUINF"); call check "HA7 and the other one still holds it for failed", x~pos("NODEA      FAILED") > 0, x
x = c~do("NODEA: STRCLUNOD SHOPCLU NODEA"); x = c~do("NODEB: DSPCLUINF"); call check "HA7 its node is started again", x~pos("NODEA      ACTIVE") > 0 & rows("NODEB")~pos("BOLT") > 0, x
x = c~do("NODEB: CHGCRGPRI SHOPCLU SHOPCRG"); call check "HA7 no way back before the copy is made again", x~pos("ALC0378") > 0 & system() == "NODEB", x
x = c~do("NODEB: CHGASPSSN SSN(SHOPSSN) OPTION(*RESUME)"); r = x; x = c~do("NODEB: CHGCRGPRI SHOPCLU SHOPCRG"); call check "HA7 with the copy made again the shop goes home, with its rows", system() == "NODEA" & rows("NODEA")~pos("BOLT") > 0, r "|" x "|" system()
x = c~rematch(c~steps~items - at); call check "HA6 a rematch makes the same pair", c~digest == clean, ""
call row "NODEA", "OLD", 1; x = c~do("cut LEFT-RIGHT"); x = c~do("NODEB: DSPCLUINF"); x = c~do("NODEB: CHGCLUNODE SHOPCLU NODEA *CHGSTS"); x = c~do("NODEB: VRYCFG IASP1 *DEV *ON"); call row "NODEB", "NEW", 2
x = c~do("mend LEFT-RIGHT"); call row "NODEA", "GHOST", 3; call check "HA5 the old primary writes first: the new one still has its row", rows("NODEB")~pos("NEW") > 0 & rows("NODEB")~pos("GHOST") = 0, rows("NODEB")
say n - bad "of" n "passed"; exit bad > 0
row: x = c~do(arg(1)": RUNSQL SQL('INSERT INTO SHOPHA/STOCK VALUES(''"arg(2)"'', "arg(3)")')"); return
rows: return c~do(arg(1)": RUNSQL SQL('SELECT * FROM SHOPHA/STOCK')")
system: x = c~do("CLERK: connect 10.0.10.10"); parse var x "System " ":" s "0A"x; if s~strip == "" then return x~left(80); return s~strip
check: n += 1; if arg(2) then say "   ok   " arg(1); else do; bad += 1; say "   FAILED" arg(1) "|" arg(3); end; return
::requires "SteelCage.cls"
