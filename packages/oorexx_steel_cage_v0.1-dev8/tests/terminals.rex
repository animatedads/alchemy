/* terminals.rex MODEL FOLDER - a 5250 and a 3270 at the same AS/400, by the lines of a person and as a picture for a page.  Claude (Opus 5.6) */
parse arg model root; n = 0; bad = 0; c = .SteelCage~fromFile(model, root)
do k over .array~of("GREEN", "BLUE")
  x = c~do(k": connect PROD"); call check k "the sign on screen", x~pos("Sign On") > 0, x; p = c~thing(k)~screen; f = p["FIELDS"]
  call check k "24 rows of 80", p["ROWS"]~items = 24 & p["ROWS"][1]~length = 80, p["ROWS"]~items p["ROWS"][1]~length
  user = f[1]; pw = f[2]; call check k "the user is the first field, the password is hidden", f~items >= 2 & \user["HIDDEN"] & pw["HIDDEN"] & pw["TEXT"] == "", f~items; call check k "the cursor is in the first field", p["CURSOR"] == user["ROW"] user["COL"], p["CURSOR"] "/" user["ROW"] user["COL"]
  x = c~do(k": ENTER" user["ROW"] user["COL"] "QSECOFR /" pw["ROW"] pw["COL"] "x'"c2x("SESAME")"'"); call check k "signed on, one text in hexadecimal", x~pos("Main Menu") > 0, x
  f = c~thing(k)~screen["FIELDS"]; x = c~do(k": ENTER" f[1]["ROW"] f[1]["COL"] "x'"c2x("CRTDTAARA QGPL/"k "VALUE('7 / 7')")"'"); x = c~do("PROD: DSPDTAARA QGPL/"k); call check k "a slash with blanks around it arrives", x~pos("7 / 7") > 0, x
end
x = c~do("BLUE: PA9"); call check "a key that a 3270 does not have", x~pos("PA1 to PA3") > 0, x; x = c~do("cut BLUE"); x = c~do("BLUE: ENTER"); call check "a cut cable is felt at the 3270", x~abbrev("THE LINE IS GONE"), x; call check "and there is no picture", c~thing("BLUE")~screen == .nil, ""
say n - bad "of" n "passed"; exit bad > 0
check: n += 1; if arg(2) then say "   ok   " arg(1); else do; bad += 1; say "   FAILED" arg(1) "|" arg(3); end; return
::requires "SteelCage.cls"
