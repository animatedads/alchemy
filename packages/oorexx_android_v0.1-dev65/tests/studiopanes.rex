/* studiopanes.rex: the ooDialog Designer's studio on a phone's screen, one pane after another:
   each is opened by its button and measured where it stands (oodplacewatch.cls).
   usage (stand-in, OOD_RENDERER=native ANDROIDFAKE=1, ANDROIDFAKE_ROOT="824 1600"), from the
   unpacked samples/OodStudio.rxa:
     hosttest FILES studiopanes.rex --dir DIR --arg DIR/oodstudio.rex
   The last line: PANES opened N of 5, text S sp, faults F
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
parse arg program
watch = .PaneWatch~new
watch~start('go')
call (program~strip)
return 0
::requires 'oodplacewatch.cls'
::class PaneWatch subclass PlaceWatch
::method go unguarded
  signal on any name broke
  opened = 0; size = '?'
  do 200
    r = self~renderer
    if r \== .nil then if r~keys~items > 0 then leave
    call SysSleep 0.1
  end
  call SysSleep 3
  d = r~dialog(r~keys[1])
  do name over .array~of('Design', 'Add', 'Props', 'Editor', 'Output')
    do c over d~all
      if c~kind == 'BUTTON' & c~shownText == name then do
        c~touch
        leave
      end
    end
    call SysSleep 1.2
    marked = .false
    do c over d~all
      if c~kind == 'BUTTON' & c~shownText == '[' name ']' then marked = .true
    end
    if marked then opened = opened + 1
    size = d~sp
    self~look(r, name)
    say 'PANE' name 'open' marked 'text' size
  end
  say 'PANES opened' opened 'of 5, text' size 'sp, faults' self~faults
  do 12                             -- Back closes the studio
    if r~keys~items == 0 then leave
    .local~alchemy.android~inject(.nil, 'back')
    call SysSleep 0.5
  end
  return
broke:
  say 'PANES BROKE' condition('O')~message 'line' condition('O')~position
