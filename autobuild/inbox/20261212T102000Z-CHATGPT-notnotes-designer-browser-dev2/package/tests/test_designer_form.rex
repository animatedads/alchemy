/* Native no-dialog qualification of accepted Designer-generated form. */
fails=0; checks=0
d=.NotNotesBrowserDesign~build
s=d~generate
call check "plain upstream ooDialog class", s~pos("::class NotNotesBrowser subclass UserDialog")>0
call check "uses generated listbox", s~pos("self~createListBox(")>0
call check "read-only document details", s~pos("READONLY MULTILINE")>0
call check "Designer stores oodDesign resource", s~caselessPos("::resource oodDesign")>0
call check "host-injected model has a generated attribute", s~pos("::attribute uiModel")>0
call check "form event calls secured read model", d~getEventCode("form","INIT")~pos("NOTNOTES.UI.MODEL")>0
call check "refresh calls model, not raw application", d~getMethod("reloadPage")~pos("self~uiModel~refresh(0,50)")>0
call check "selection checks identity", d~getMethod("showSelected")~pos('row["KEY"],row["IDENTITY"]')>0
call check "no approver mutation", s~caselessPos("~approve(")=0 & s~caselessPos("~sign(")=0
call check "round-trip exact bytes", .OodDesign~fromSource(s)~generate==s
say "NOTNOTES_DESIGNER_FORM" checks-fails "/" checks "PASS"
if fails>0 then exit 1
exit 0
check: procedure expose checks fails
  use strict arg message, passed
  checks+=1
  if passed then say "PASS" message
  else do
    say "FAIL" message
    fails+=1
  end
  return
::requires "NotNotesBrowserDesign.cls"
