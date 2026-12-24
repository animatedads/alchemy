/* today.rex -- a true case of 24 Dec 2026, told in branches: which rules plugin to test the desktop app with on Cornerman core dev37.
 * REXX_PATH=../src rexx today.rex       Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
b = .BranchBook~new("Test kept answers on core dev37", .Clock~new)
call e "plan", "with the newest rules plugin"
call e "option", "P1", "plugin", "rules dev17"
call e "block", "S1", "core dev37 may not load dev17", "GUESSED"
say b~show; say "->" b~next["SAYS"]; say
call e "check", "B1", "TESTED", "live run: no business rules on the page"
say "->" b~next["SAYS"]; say
call e "plan", "with the plugin made for dev37"
call e "option", "P2", "plugin", "rules dev12"
call e "option", "P2", "plugin", "rules dev9"
call e "requirement", "P2", "the plugin has kept answers"
call e "block", "S3", "dev9 has no kept answers", "TESTED", "the tool is not there"
call e "meet", "R1", "TESTED", "rules.cases answers in dev12"
call e "option", "P1", "plugin", "Rules DEV17."          -- the way back into the dead end
call e "choose", "P2"
say b~show(.true)
exit
e: procedure expose b
  a = arg(1, "A"); r = b~do("Claude", a[1], a~section(2)); say a~makeString("L", " | ")~left(66) r["CODE"]":" r["SAYS"]
  return
::class Clock
::method now; return "24 Dec"
::requires "BranchBook.cls"
