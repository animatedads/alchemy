/* prepare.rex -- a COPY of the ooDialog Designer made ready for this package's tests in the running studio.
   usage: rexx prepare.rex DESIGNER_ROOT NEW_COPY
   The designer's package is read, not changed.  Designers since v0.85 have the two plugins; in the copy they are replaced by this package's,
   tools/plugins.rex lays out the engine named below, and the tests are put in tests/ood.
   Then the designer's own runner does the rest (tests/ui/README.md).
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg from to .
.local["WAS"] = "oorexx_asm_machine_v0.1-dev45"      -- what designers before v0.88 lay out for the page; later ones are left as they are
.local["NOW"] = "oorexx_asm_machine_v0.1-dev52"      -- the one these tests want
if to == "" then do; say "usage: rexx prepare.rex DESIGNER_ROOT NEW_COPY"; exit 1; end
if SysFileExists(to) then do; say "prepare: there is already a" to; exit 1; end
here = filespec("location", .context~package~name); if here~left(1) \== "/" then here = directory()"/"here
mine = here"../.."
call sh 'cp -r "'from'" "'to'"'
do p over .array~of("screens", "rpg")
  call sh 'rm -rf "'to'/plugins/'p'" && cp -r "'mine'/plugins/'p'" "'to'/plugins/'p'"'
end
f = to"/tools/plugins.rex"; text = textOf(f)
if text~countStr('layoutWhole "rpg", estate, "oorexx_asm_machine_v0.1-') = 0 then do; say "prepare: tools/plugins.rex lays out no oorexx_asm_machine for the page"; exit 1; end
text = text~changeStr(.WAS, .NOW)
call put f, text
call sh 'cp "'here'"sd0* "'to'/tests/ood/"'
say "prepare:" to "is ready"
exit 0
sh: procedure
  use arg command
  address system command
  if rc \= 0 then do; say "prepare: failed:" command; exit 1; end
  return
textOf: procedure
  use arg name
  s = .stream~new(name); s~open("read"); t = s~charIn(1, s~chars); s~close
  return t
put: procedure
  use arg name, t
  s = .stream~new(name); s~open("write replace"); s~charOut(t); s~close
  return
