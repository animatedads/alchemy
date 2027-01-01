/* t19_files: files in documents: attached, kept, copied to another device, settled, taken out.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
/* Not run in a web page: hashing in ooRexx alone is too slow there.          */
.local~notnotes.log = .QuietLog~new
passed = 0; failed = 0
folder = "t19first"; away = "t19second"
do name over .array~of(folder, away)
  call SysMkDir name
  call SysFileTree name || "/*", "OLD.", "FSO"
  do i = 1 to old.0
    call SysFileDelete old.i
  end
end
quote = xrange("00"x, "ff"x)~copies(8) || "the price holds until March"
call put folder"/The quote (2).pdf", quote
call put folder"/other.txt", "another"
call put folder"/empty.txt", ""
people = .array~of("PHONE", "OFFICE")
.NotNotesDevice~new(folder"/PurchaseRequests.device", people)~keep("0123456789ABCDEF0123456789ABCDEF", "ABCD-EFGH-JKLM-NPQR-STUV", people)
here = .NotNotesWorkspace~new(.PurchaseRequests~new, folder)
here~open

/* choosing */
value = .NotNotesAttachment~read(folder"/The quote (2).pdf")
call check "a file is read", .NotNotesPack~items(value)[2] (.NotNotesPack~items(value)[3] == quote), "The quote (2).pdf 1"
call check "no file", .NotNotesAttachment~read(folder"/nothing.pdf"), " There is no such file."
call check "an empty one", .NotNotesAttachment~read(folder"/empty.txt"), " This file is empty."
call check "a name from Windows, and a wild one", .NotNotesAttachment~nameOf("C:\Papers\a b.doc") .NotNotesAttachment~nameOf("x/evil" || "0a"x || "name"), "a b.doc evil name"
call check "what may be opened", .NotNotesAttachment~opens("a.PDF") .NotNotesAttachment~opens("a.pdf.exe") .NotNotesAttachment~opens("run.sh"), "1 0 0"

picture = .NotNotesPicture
call check "a png's size", picture~sizeOf("89504E470D0A1A0A0000000D49484452000002580000019008020000"x), "600 400"
call check "a gif's", picture~sizeOf("4749463839615802900100"x), "600 400"
call check "a jpeg's", picture~sizeOf("FFD8FFE000104A46494600010100000100010000FFDB004300080606070605080707070909080A0C140D0C0B0B0C1912130F141D1A1F1E1D1A1C1C20242E2720222C231C1C2837292C30313434341F27393D38323C2E333432FFDB0043010909090C0B0C180D0D1832211C213232323232323232323232323232323232323232323232323232323232323232323232323232323232323232323232323232FFC000110801C2012C030122"x), "300 450"
call check "no picture, a cut one, a mad one", "[" || picture~sizeOf("words") || picture~sizeOf("FFD8FFE00010"x) || picture~sizeOf("FFD8FFE00000FFC000000000000000"x) || "]", "[]"

/* attaching */
id = "PHONE/DOC/4"
edit = here~beginEdit("PHONE", id)
entry = edit~entry("Quote")
call check "the field is there, empty", entry~kind "[" || entry~shown || "]", "FILE []"
entry~value = value
document = here~commitEdit(edit, "FAY")
entry = here~beginEdit("PHONE", id)~entry("Quote")
call check "attached", entry~kind entry~shown entry~changed, "FILE The quote (2).pdf 0"
last = here~journal~entries(id, 1)[1]
call check "the journal says it", last~action last~details~makeString("L", "|"), "CHANGED Quote: The quote (2).pdf, 2 KB"
call check "its bytes are in a file of their own", get(folder"/PurchaseRequests.files/PHONE-EXT-1") == quote, 1
call check "and not in the node's file", get(folder"/PurchaseRequests.PHONE.notnotes.json")~pos(quote~left(40)~c2x), 0
file = here~takeFile("PHONE", id, "Quote", "FAY")
call check "a copy of it", (get(file) == quote) file~substr(file~lastPos(".")), "1 .pdf"
call check "a rule can ask for it", .NotNotesRuleBook~new(here~application~design)~try("Request", "CHECK", "Quote.given = 1", .NotNotesDocumentReader~new(here~node("PHONE")~document(id)))~value, 1

/* what a screen could not send is refused */
edit = here~beginEdit("PHONE", "PHONE/DOC/5")
edit~entry("Quote")~value = .NotNotesPack~of(.array~of("PHONE/EXT/1", "x.pdf"))
call check "the file of another document", refused(here, edit), "Quote must be a file chosen here."
edit~entry("Quote")~value = "words"
call check "not a file at all", refused(here, edit), "Quote must be a file chosen here."
edit~entry("Quote")~value = .NotNotesPack~of(.array~of("", "../x.pdf", "abc"))
call check "a name with a way in it", refused(here, edit), "Quote has a name that cannot be used."
edit~entry("Quote")~value = .NotNotesPack~of(.array~of("", "x.pdf", copies("x", .NotNotesAttachment~most + 1)))
call check "too long", refused(here, edit)~left(21), "Quote has more than" .NotNotesAttachment~size(.NotNotesAttachment~most)~left(1)

/* nodes here, and started again */
here~replicate("PHONE", "OFFICE", "FAY")
call check "the other node has it", get(here~takeFile("OFFICE", id, "Quote")) == quote, 1
here = .NotNotesWorkspace~new(.PurchaseRequests~new, folder)
here~open
call check "after a start", here~beginEdit("OFFICE", id)~entry("Quote")~shown (get(here~takeFile("PHONE", id, "Quote")) == quote), "The quote (2).pdf 1"

/* through the guard, as the screens do it */
call SysFileDelete folder"/notNotes.passwords"
book = .NotNotesPasswordBook~new(folder"/notNotes.passwords", 2)
people = .NotNotesPeople~new
people~keep("TOM", "Tom", .array~of("READER", "EDITOR", "ADMIN")); people~keep("AUD", "Auditor", .array~of("READER"))
book~set("TOM", "tom-password"); book~set("AUD", "aud-password")
desk = .NotNotesDesk~new(here, book, 3600, people)
desk~signIn("TOM", "tom-password")
edit = desk~beginEdit("PHONE", "PHONE/DOC/5")
edit~entry("Quote")~value = .NotNotesAttachment~read(folder"/other.txt")
saved = desk~commitEdit(edit)
call check "saved through the guard", desk~code saved~revision, "OK 2"
edit = desk~beginEdit("PHONE", "PHONE/DOC/5")
call check "and opened again", desk~code (edit \== .nil), "OK 1"
if edit \== .nil then call check "its name only", edit~entry("Quote")~shown .NotNotesPack~items(edit~entry("Quote")~value)~items, "other.txt 2"
reader = .NotNotesDesk~new(here, book, 3600, people)
call check "without signing in", reader~takeFile("PHONE", "PHONE/DOC/5", "Quote") reader~code, " AUTHENTICATION_REQUIRED"
reader~signIn("AUD", "aud-password")
call check "a reader takes a copy", get(reader~takeFile("PHONE", "PHONE/DOC/5", "Quote")) reader~code, "another OK"
edit = desk~beginEdit("PHONE", "PHONE/DOC/5"); edit~entry("Quote")~value = ""; desk~commitEdit(edit)

/* to another device */
copy = here~giveCopy("PHONE", "FAY")
text = get(copy)
call check "the copy", text~left(15) text~pos("the price holds"), "notNotes copy 3 0"
keys = .NotNotesKeys~best
call check "the stream, both ways", keys~streamCipher(keys~streamCipher(quote, copies("ab", 32), copies("01", 12)), copies("ab", 32), copies("01", 12)) == quote, 1
call check "the stream, as Python has it", keys~streamCipher(copies("00"x, 40), copies("ab", 32), copies("01", 12))~c2x~lower, "3fcc0eaa0ac83a9f7ba58e85cb4b01de7639568f968efae62534e8eae6847618ca7344c0bdba9f6e"
code = "ABCD-EFGH-JKLM-NPQR-STUV"
at = text~lastPos("-" || "0a"x) + 20
letter = "A"
if text~subChar(at) == "A" then letter = "B"
call check "a changed file is refused", .NotNotesCopy~fromText(text~overlay(letter, at), code), "The code does not fit this copy, or the copy was changed."
call check "the files left off are refused", .NotNotesCopy~fromText(text~left(text~lastPos("-" || "0a"x) - 1), code), "The code does not fit this copy, or the copy was changed."
join = .NotNotesJoin~new(copy, code, "Laptop")
call check "a device joins", join~reason, ""
join~keep(away)
there = .NotNotesWorkspace~new(.NotNotesShelf~new(away)~application("PurchaseRequests"), away)
there~open
laptop = there~nodeIds[1]
call check "and has the file", get(there~takeFile(laptop, id, "Quote")) == quote, 1

/* both change it, and it is settled for the one with the new file */
edit = here~beginEdit("PHONE", id); edit~entry("Quantity")~value = 7; here~commitEdit(edit, "FAY")
edit = there~beginEdit(laptop, id); edit~entry("Quote")~value = .NotNotesAttachment~read(folder"/other.txt"); there~commitEdit(edit, "TOM")
there~giveCopy(laptop, "TOM")
report = here~takeCopy("PHONE", there~copies[1], "FAY")
call check "a conflict", report~conflicts~items, 1
here~settle(id, laptop, "PHONE", "FAY")
call check "the other device's file is here now", here~beginEdit("PHONE", id)~entry("Quote")~shown get(here~takeFile("PHONE", id, "Quote")), "other.txt another"
here = .NotNotesWorkspace~new(here~application, folder)
here~open
call check "and after a start", get(here~takeFile("PHONE", id, "Quote")), "another"

/* taken out: gone when no node here has it */
here~replicate("PHONE", "OFFICE", "FAY")
edit = here~beginEdit("PHONE", id); edit~entry("Quote")~value = ""; here~commitEdit(edit, "FAY")
call check "taken out", "[" || here~beginEdit("PHONE", id)~entry("Quote")~shown || "]" here~journal~entries(id, 1)[1]~details~makeString("L", "|"), "[] Quote: other.txt was taken out"
call check "OFFICE still has it", names(folder"/PurchaseRequests.files"), 1
here~replicate("PHONE", "OFFICE", "FAY")
call check "then nobody, and its bytes are gone", names(folder"/PurchaseRequests.files"), 0
call check "a copy carries no file now", get(here~giveCopy("PHONE", "FAY"))~left(15), "notNotes copy 2"
call check "nothing to give back", problem(here, id), "There is no file in this field."
say "FILECHECK" passed "passed," failed "failed"
return failed

put: procedure
  use strict arg file, text
  stream = .stream~new(file); stream~open("write replace"); stream~charOut(text); stream~close
  return
get: procedure
  use strict arg file
  stream = .stream~new(file); stream~open("read"); text = stream~charIn(1, stream~chars); stream~close
  return text
names: procedure
  use strict arg folder
  call SysFileTree folder || "/*", "FOUND.", "FO"
  return found.0
refused: procedure
  use strict arg workspace, edit
  signal on syntax name said
  workspace~commitEdit(edit, "FAY")
  return "it was taken"
said:
  return condition("O")~additional[1]
problem: procedure
  use strict arg workspace, id
  signal on syntax name said2
  return workspace~takeFile("PHONE", id, "Quote")
said2:
  return condition("O")~additional[1]
check: procedure expose passed failed
  use arg what, got, want
  if got == want then passed += 1
  else do
    failed += 1
    say "FAILED:" what "- got [" || got || "] wanted [" || want || "]"
  end
  return
::class QuietLog
::method info
::method warn
::requires "NotNotesTemplates.cls"
::requires "NotNotesSignIn.cls"
::requires "NotNotesPicture.cls"
