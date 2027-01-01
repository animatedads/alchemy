/* oodrescheck.rex: a dialog kept in a compiled Windows resource file (ResDialog).  The reader
   is WinResources.cls of oorexx_win_resources, given by js.cls; toolbar.res is upstream's
   toolBar sample, compiled.  Run with the stand-in, OOD_RENDERER=native.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
parse source . . me
folder = filespec('location', me)
dialog = .ResCheck~new(folder'toolbar.res', 101)
dialog~library = folder'toolbar.res'
passed = 0; failed = 0
if dialog~initCode == 0 then do; passed = passed + 1; say 'PASS  the dialog is read from the file'; end
else do; failed = failed + 1; say 'FAIL  the dialog is read from the file:' dialog~initCode; end
ended = dialog~execute('SHOWTOP')
if \dialog~results~isA(.array) then dialog~results = .array~of('0 the dialog was shown')
do line over dialog~results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
if ended == 1 then do; passed = passed + 1; say 'PASS  the dialog ended with OK'; end
else do; failed = failed + 1; say 'FAIL  the dialog ended with OK:' ended; end
say
say 'OODRESCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class ResCheck subclass ResDialog
::attribute results unguarded
::attribute library unguarded
::method initDialog
  self~results = .array~new
  self~start('drive')
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  kinds = ''
  do c over top~all
    kinds = kinds c~kind
  end
  self~note(top~caption \== '', 'it has its title:' top~caption)
  self~note(kinds~wordPos('TOOLBAR') > 0 & kinds~wordPos('BUTTON') > 0, 'and its controls:' kinds)
  self~note(.oodn~resourceProvider~menuTemplate(self~library, 1) == .nil, 'it has no menu')
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
