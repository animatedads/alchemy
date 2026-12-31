/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* build_rxa.rex: pack notNotes and its ooDialog front end as one .rxa.       */
/* usage: rexx tools/build_rxa.rex NOTNOTES_SRC RXA_TOOL OUT.rxa              */
/*   NOTNOTES_SRC  the src folder of alchemy_notnotes (holds AlchemyNotNotes.cls) */
/*   RXA_TOOL      tools/rxa.rex of oorexx_android                            */
/* The exit code is 0 when the archive is packed and passes the tool's check. */
parse arg notnotesSrc rxaTool out .
if out == "" then do
  say "usage: rexx tools/build_rxa.rex NOTNOTES_SRC RXA_TOOL OUT.rxa"
  return 2
end
parse source . . me
here = filespec("location", me)
stage = out || ".stage"
say "build_rxa: staging in" stage
call SysMkDir stage
call SysMkDir stage || "/RXA-INF"
files = .array~of(here || "../src/notNotes.rex", here || "../src/NotNotesDialogs.cls", here || "../src/NotNotesFrontEnd.cls", here || "../src/ServiceSalesTracker.cls", notnotesSrc || "/AlchemyNotNotes.cls")
do file over files
  target = stage || "/" || filespec("name", file)
  copied = SysFileCopy(file, target)
  if copied \= 0 then do
    say "build_rxa: could not copy" file "(" || copied || ")"
    return 1
  end
  say "build_rxa: copied" filespec("name", file)
end
manifest = .stream~new(stage || "/RXA-INF/MANIFEST")
manifest~open("write replace")
manifest~lineOut("Rxa-Version: 1")
manifest~lineOut("Name: notNotes")
manifest~lineOut("Version: 0.1-dev1")
manifest~lineOut("Main: notNotes.rex")
manifest~lineOut("Needs: ooDialog")
manifest~lineOut("Description: notNotes (documents, views, replication) with an ooDialog front end")
manifest~lineOut("Author: Architecture Tom Dyer; coding Claude (Fable 5.2); notNotes core coding ChatGPT")
manifest~lineOut("Licence: CPL v1.0")
manifest~close
say "build_rxa: manifest written"
call SysFileDelete out
address system 'rexx "' || rxaTool || '" pack "' || stage || '" "' || out || '"'
if rc \= 0 then do
  say "build_rxa: pack failed, rc" rc
  return 1
end
address system 'rexx "' || rxaTool || '" check "' || out || '"'
if rc \= 0 then do
  say "build_rxa: the archive did not pass the check, rc" rc
  return 1
end
say "build_rxa: done," out
return 0
