/* t13_os4deck.rex -- a deck of COBOL/400 read into AlchemyOS4 itself: CRTCBLPGM twice, CALL, and what the job said.
   usage: rexx t13_os4deck.rex ESTATE
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg estate .
here = filespec("location", .context~package~name); if here~left(1) \== "/" then here = directory()"/"here
os4 = "oorexx_as400_platform_v0.1-dev40"; q = "'"
path = estate"/"os4"/src"; s = .stream~new(estate"/"os4"/integration.json")~~open("read")
do while s~lines > 0                       -- the path AlchemyOS4 asks for, from its own integration.json
  parse value s~lineIn with '"${REPO_ROOT}/packages/' f '"'; if f == "" then iterate
  if f~abbrev("oorexx_asm_machine") then f = "oorexx_asm_machine_v0.1-dev52/src"
  if SysIsFileDirectory(estate"/"f) then path = path":"estate"/"f
end
s~close
member = .array~new; do n over .array~of("WAGES4", "WTAX4"); s = .stream~new(here"../examples/"n".cbl"); member~append(.array~of(n, "cbl", s~charIn(1, s~chars))); s~close; end
deck = SysTempFileName("/tmp/deck-??????"); bad = 0
call punch member[2][3], 0, .array~of("SMITH         420.00      64.00", "BROWN          80.00       0.00", "TOTAL       1,046.00")
call punch member[2][3]~changeStr("ZERO TO TAX.", "ZERO TO TAXX."), 1, .array~of("TAXX", "*** not done: CRTCBLPGM PGM(WTAX4)")
call SysFileDelete deck
say "t13:" word("fine FAILED", 1 + (bad > 0)); exit bad > 0
punch:
  use arg sub, code, wanted
  s = .stream~new(deck); s~open("write replace"); s~arrayOut(os4Deck(.RpgUnit~new("WAGES4", "cbl", member[1][3], .array~of(.array~of("WTAX4", "cbl", sub))))); s~close
  out = .array~new
  address system "cd" q || estate"/"os4 || q "&& REXX_PATH="q || path || q "rexx" q || here"../plugins/rpg/Os4Deck.rex" || q deck "2>&1" with output using (out)
  ended = rc; o = out~makeString("L", "0a"x)
  if ended \= code then do; bad += 1; say "  WRONG it ended with" ended", not" code; say o; end
  do w over wanted; if o~pos(w) > 0 then say "  ok    " w; else do; bad += 1; say "  WRONG not said:" w; say o; end; end
  return
::requires "RpgEngine.cls"
::requires "Decks.cls"
