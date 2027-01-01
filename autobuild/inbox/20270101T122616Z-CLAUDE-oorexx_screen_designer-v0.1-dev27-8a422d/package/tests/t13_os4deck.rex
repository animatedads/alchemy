/* t13_os4deck.rex -- decks as Punch writes them, given to AlchemyOS4 by its own command and submitted with its own SBMDBJOB.
   usage: rexx t13_os4deck.rex ESTATE
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg estate .
here = filespec("location", .context~package~name); if here~left(1) \== "/" then here = directory()"/"here
os4 = "oorexx_as400_platform_v0.1-dev64"; q = "'"
path = estate"/"os4"/src"; s = .stream~new(estate"/"os4"/integration.json")~~open("read")
do while s~lines > 0                       -- the path AlchemyOS4 asks for, from its own integration.json
  parse value s~lineIn with '"${REPO_ROOT}/packages/' f '"'; if f == "" then iterate
  if f~abbrev("oorexx_asm_machine") then f = "oorexx_asm_machine_v0.1-dev76/src"
  if SysIsFileDirectory(estate"/"f) then path = path":"estate"/"f
end
s~close
member = .array~new; do n over .array~of("WAGES4", "WTAX4"); s = .stream~new(here"../examples/"n".cbl"); member~append(.array~of(n, "cbl", s~charIn(1, s~chars))); s~close; end
work = SysTempFileName("/tmp/os4-??????"); call SysMkDir work; bad = 0
say "COBOL, a program and what it calls"
good = .RpgUnit~new("WAGES4", "cbl", member[1][3], .array~of(member[2]))
call punch "GOOD", os4Deck(good, .true, "shop"), .array~of("SMITH         420.00      64.00", "JONES", "BROWN          80.00       0.00", "TOTAL       1,046.00", "Object . . . : SHOP/WTAX4", "WAGES4 ended normally"), .array~of("Commands not done")
say "a fault in the called program"
wrong = .RpgUnit~new("WAGES4", "cbl", member[1][3], .array~of(.array~of("WTAX4", "cbl", member[2][3]~changeStr("ZERO TO TAX.", "ZERO TO TAXX."))))
call punch "WRONG", os4Deck(wrong), .array~of("TAXX", "Commands not done: 2", "WAGES4 ended abnormally"), .array~of("TOTAL       1,046.00")
say "RPG IV with a remark in places 1 and 2"
d = os4Deck(.RpgUnit~new("REMARK", "rpgle", "**FREE" || "0a"x || "// a remark" || "0a"x || "dsply 'it ran';" || "0a"x || "*inlr = *on;" || "0a"x), .true, "SHOP")
call punch "REMARK", d, .array~of("it ran", "REMARK ended normally"), .array~new
say "no such library"
signal on syntax name refused; ignore = os4Deck(good, .true, "MY SHOP"); call check .false, "refused by name", "it was taken"
refused:
if condition("C") == "SYNTAX" then call check condition("O")~message~pos("MY SHOP") > 0, "refused by name", condition("O")~message
address system "rm -rf" q || work || q
say "t13:" word("fine FAILED", 1 + (bad > 0)); exit bad > 0
punch:                                     -- a new system each time; what the person would type
  use arg name, cards, wanted, never
  file = work"/"name".jobs"; s = .stream~new(file); s~open("write replace"); s~arrayOut(cards); s~close; sys = q || work"/"name || q
  shell = "cd" q || estate"/"os4 || q "&& export REXX_PATH="q || path || q "&&"
  as = "rexx as400.rex" sys
  out = .array~new
  address system shell as 'run "CRTLIB SHOP" "CRTSRCPF QGPL/DECKS RCDLEN(112)" 2>&1 &&' as "source" q || file || q "QGPL/DECKS 2>&1 &&" as 'run "SBMDBJOB QGPL/DECKS' name'" "DSPOBJD SHOP/*ALL *PGM" "DSPMSG" "WRKSPLF" 2>&1' with output using (out)
  o = out~makeString("L", "0a"x)
  do i = 1 to 9; f = .array~new; address system shell as 'run "DSPSPLF' i'" 2>&1' with output using (f); if rc \= 0 then leave; o = o || "0a"x || f~makeString("L", "0a"x); end
  if value("T13_SAY", , "ENVIRONMENT") \== "" then say o
  do w over wanted; call check o~pos(w) > 0, w, o; end
  do w over never; call check o~pos(w) = 0, "not:" w, o; end
  return
check:
  if arg(1) then say "  ok    " arg(2); else do; bad += 1; say "  WRONG " arg(2); say arg(3); end
  return
::requires "RpgEngine.cls"
::requires "Decks.cls"
