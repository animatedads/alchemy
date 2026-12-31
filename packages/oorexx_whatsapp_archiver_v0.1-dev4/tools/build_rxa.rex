/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), Claude (Sonnet 5.6).  */
/*----------------------------------------------------------------------------*/
/* build_rxa.rex: pack the WhatsApp Archiver as one .rxa.                     */
/* usage: rexx tools/build_rxa.rex RXA_TOOL OUT.rxa                           */
/*   RXA_TOOL      tools/rxa.rex of oorexx_android                            */
/* The exit code is 0 when the archive is packed and passes the tool's check. */
parse arg rxaTool out .
if out == "" then do
  say "usage: rexx tools/build_rxa.rex RXA_TOOL OUT.rxa"
  return 2
end
parse source . . me
here = filespec("location", me)
stage = out || ".stage"
say "build_rxa: staging in" stage
call SysMkDir stage
call SysMkDir stage || "/RXA-INF"
files = .array~of("WhatsAppArchiver.rex", "WhatsAppArchiverDialogs.cls", "WhatsAppArchive.cls")
do file over files
  copied = SysFileCopy(here || "../src/" || file, stage || "/" || file)
  if copied \= 0 then do
    say "build_rxa: could not copy" file "(" || copied || ")"
    return 1
  end
  say "build_rxa: copied" file
end
manifest = .stream~new(stage || "/RXA-INF/MANIFEST")
manifest~open("write replace")
manifest~lineOut("Rxa-Version: 1")
manifest~lineOut("Name: WhatsAppArchiver")
manifest~lineOut("Version: 0.1-dev4")
manifest~lineOut("Main: WhatsAppArchiver.rex")
manifest~lineOut("Needs: ooDialog")
manifest~lineOut("Description: WhatsApp media moved to the SD card and back, by date and time; an ooDialog example for Android")
manifest~lineOut("Author: Architecture Tom Dyer; coding Claude (Fable 5.2), Claude (Sonnet 5.6)")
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
