/* t17_exchange.peer: the other device of t17_exchange, in a program of its own.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
/* It lets a device join, is called by it at once (it sends by itself from     */
/* then on), exchanges with it, and then calls it back.                       */
folder = value("NOTNOTES_PEER", , "ENVIRONMENT")
call SysMkDir folder
call SysFileTree folder || "/*", "FOUND.", "FO"
do i = 1 to found.0
  call SysFileDelete found.i
end
.NotNotesDevice~new(folder || "/PurchaseRequests.device", .array~of("PHONE", "OFFICE"))~keep("0123456789ABCDEF0123456789ABCDEF", "ABCD-EFGH-JKLM-NPQR-STUV", .array~of("PHONE", "OFFICE"))
workspace = .NotNotesWorkspace~new(.PurchaseRequests~new, folder)
workspace~open
people = .NotNotesPeople~new
people~keep("KEEPER", "Keeper", .NotNotesPeople~ROLES~makeArray(" "))
people~keep("FIELD", "Field engineer", .array~of("READER", "EDITOR"))
book = .NotNotesPasswordBook~new(folder || "/pw", 2)
say "PEER password:" book~set("FIELD", "demo-pass-1")
desk = .NotNotesDesk~new(workspace, book, 3600, people)
if \desk~signIn("FIELD", "demo-pass-1") then say "PEER not signed in:" desk~reason
do wish over .array~of("join", "sending by itself", "exchange")
  waiting = .NotNotesWires~classNamed("NOTNOTESWAITING")~new(desk, "PHONE")
  waiting~serve
  say "PEER after" wish || ":" waiting~said
end
/* something is changed here, and now it calls: until the other one waits */
do id over workspace~node("PHONE")~documentIds
  edit = workspace~beginEdit("PHONE", id)
  if edit~entry("Quantity") == .nil then iterate
  edit~entry("Quantity")~value = 3
  workspace~commitEdit(edit)
  leave
end
do 120
  call SysSleep 1
  if called(desk) then exit 0
end
say "PEER: nobody waited"
exit 1
called: procedure
  use arg desk
  signal on syntax name notYet
  say "PEER called:" .NotNotesWires~best~exchange("127.0.0.1", desk, "PHONE")~summary
  return .true
notYet:
  return .false
::requires "NotNotesTemplates.cls"
::requires "NotNotesSignIn.cls"
