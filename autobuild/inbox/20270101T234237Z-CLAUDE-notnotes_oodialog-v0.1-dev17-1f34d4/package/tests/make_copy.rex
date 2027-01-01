/* make_copy: the copy that t14_join begins with, sealed with a code that is no secret. */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).   usage: rexx make_copy.rex FILE  */
parse arg file .
folder = "make-copy-data"
call SysMkDir folder
.NotNotesDevice~new(folder || "/PurchaseRequests.device", .array~of("PHONE", "OFFICE"))~keep("0123456789ABCDEF0123456789ABCDEF", "ABCD-EFGH-JKLM-NPQR-STUV", .array~of("PHONE", "OFFICE"))
workspace = .NotNotesWorkspace~new(.PurchaseRequests~new, folder)
workspace~open
return SysFileCopy(workspace~giveCopy("PHONE", "FIELD"), file)
::requires "NotNotesTemplates.cls"
