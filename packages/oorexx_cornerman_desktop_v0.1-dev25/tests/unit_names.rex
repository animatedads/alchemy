/* unit_names.rex -- no class of this app takes the place of a method of the class under it without meaning to (dev17: DeskRun~answered did, and
 * every answer was lost). A method that is meant to is named here, with its class. Private ones count too: ooRexx finds them all the same.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 26 Dec 2026. */
meant = .set~of("INIT", "UNINIT", "UNKNOWN", "MODULE_VERSION", "MODULE_LASTCHANGED")
do m over .array~of("DESKPAGE.MOUSEMOVE", "DESKPAGE.MOUSEUP", "DESKPAGE.MOUSEDOWN", "DESKPAGE.WHEEL", "DESKVIEW.MOUSEMOVE", "DESKVIEW.MOUSEUP", "DESKVIEW.ATTACH", "DESKVIEW.SHOWSFOCUS", "DESKVIEW.PAINT", "DESKAGENTS.STOP", "DESKRUN.RUNCOMMAND", "DESKRUN.LOGLINE", "DESKRUN.GOTLINE", "DESKRUN.PROMPT", "DESKRUN.STEPS", "DESKLASTFIRST.COMPARE", "DESKNEWEST.COMPARE"); meant~put(m~upper); end
parse source . . me; src = filespec("location", me)"../src/"; n = 0; bad = 0
call SysFileTree src"*.cls", "f.", "FO"
do i = 1 to f.0
  p = load(f.i); if p == .nil then do; say "not looked at, it needs the window:" filespec("name", f.i); iterate; end
  do name over p~classes~allIndexes~sort
    c = p~classes[name]; b = c~superClass; if b == .Object | b == .nil then iterate
    own = c~methods(.nil); do while own~available; m = own~index; own~next
      if meant~hasIndex(m) | meant~hasIndex(name"."m) | \has(b, m) then iterate
      bad = bad + 1; say "FAIL" name"~"m "takes the place of a method of" b~id
    end
    n = n + 1
  end
end
if n < 2 then do; say "FAIL DeskRun and DeskAgents were not looked at"; bad = 1; end
say n "checks," bad "failed"; exit bad > 0
has: procedure                          -- does the class, or one under it, have that method for its instances? Object's own do not count
  use arg c, m
  do while c \== .Object & c \== .nil
    s = c~methods(.nil); do while s~available; if s~index == m then return .true; s~next; end
    c = c~superClass
  end
  return .false
::routine load                          -- a file whose own needs are not here (the window) is not looked at, and that is said
  use arg file; signal on syntax name no
  return .Package~new(file)
no:
  return .nil
