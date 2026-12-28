/* prepare.rex -- a COPY of the ooDialog Designer made ready for this package's tests in the running studio.
   usage: rexx prepare.rex DESIGNER_ROOT NEW_COPY
   The designer's package is read, not changed.  In the copy: the two plugins, their entries in plugins/index.txt, the lay-out lines
   tools/plugins.rex needs (LAYOUT below: the same lines the designer's lane is asked for), and the tests in tests/ood.
   Then the designer's own runner does the rest (tests/ui/README.md).
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg from to .
if to == "" then do; say "usage: rexx prepare.rex DESIGNER_ROOT NEW_COPY"; exit 1; end
if SysFileExists(to) then do; say "prepare: there is already a" to; exit 1; end
here = filespec("location", .context~package~name); if here~left(1) \== "/" then here = directory()"/"here
mine = here"../.."
call sh 'cp -r "'from'" "'to'"'
do p over .array~of("screens", "rpg")
  call sh 'rm -rf "'to'/plugins/'p'" && cp -r "'mine'/plugins/'p'" "'to'/plugins/'p'"'
  index = to"/plugins/index.txt"; text = textOf(index)
  if text~pos("0a"x"plugin" p || "0a"x) = 0 then call put index, text || "0a"x || textOf(mine"/plugins/"p"/index-entry.txt")
end
f = to"/tools/plugins.rex"; text = textOf(f)
do e over .array~of(.array~of('"clouseau", "rules")', '"clouseau", "rules", "screens", "rpg")'), -
    .array~of('  use arg lwId, estate, lwDir' || "0a"x, '  use arg lwId, estate, lwDir, lwWhat = "*.cls"' || "0a"x), -
    .array~of('estate"/"lwDir"/*.cls", "lw."', 'estate"/"lwDir"/"lwWhat, "lw."'), -
    .array~of('call log "plugins: laid out in" dst', .resources["LAYOUT"]~makeString || "0a"x'call log "plugins: laid out in" dst'))
  if text~countStr(e[1]) \= 1 then do; say "prepare: tools/plugins.rex is another version; not found once:" e[1]; exit 1; end
  text = text~changeStr(e[1], e[2])
end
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
::resource LAYOUT
call layoutWhole "screens", estate, "oorexx_crypto_v0.1/src"        -- the screens and RPG views load these by path
call layoutWhole "screens", estate, "alchemy_objects_v0.8/src"
call layoutWhole "screens", estate, "oorexx_terminal_machine_v0.22-candidate27/src"
call layoutWhole "rpg", estate, "oorexx_asm_machine_v0.1-dev45/src"
call layoutWhole "rpg", estate, "oorexx_asm_machine_v0.1-dev45/isa", "ibm-*.isa"      -- (the instruction sets are data)
::END
