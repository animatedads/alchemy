/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* build_desktop.rex: one folder that runs notNotes in desktop windows.       */
/* usage: rexx tools/build_desktop.rex RENDERER BSF OOREXX OUT                */
/*   RENDERER  oodialog-java, after its build.sh and stage.sh                 */
/*   BSF       BSF4ooRexx: lib/ (libBSF4ooRexx850.so), classes/, rexx/        */
/*   OOREXX    an ooRexx 5.3 or later, installed: bin/ and lib/               */
/*   OUT       the folder to make; it must not exist                          */
/* The person then needs only Java 21 or later. Linux, 64-bit Intel or AMD.   */
parse arg renderer bsf oorexx out .
if out == "" then do
  say "usage: rexx tools/build_desktop.rex RENDERER BSF OOREXX OUT"
  return 2
end
parse source . . me
here = filespec("location", me) || "../"
if SysIsFileDirectory(out) then do
  say "build_desktop:" out "is there already; nothing done"
  return 2
end
work = .DesktopFolder~new(out)
work~folder("app")
work~run('unzip -q "' || here || 'notNotes.rxa" -x "RXA-INF/*" -d "' || out || '/app"')
work~copy(here || "src/notNotesDesktop.rex", "app/")
work~copy(here || "src/NotNotesJavaKeys.cls", "app/")
work~copy(here || "src/notNotesServer.rex", "app/")
work~copy(here || "src/NotNotesServer.cls", "app/")
/* the ooDialog layer and the renderer that draws it */
work~folder("layer")
do name over .array~of("ooDialog.cls", "oodWeb.cls", "ooShapes.cls", "oodPrint.cls", "winsystm.cls", "js.cls", "oodKdeIcons.txt")
  work~copy(renderer || "/build/kit/" || name, "layer/")
end
work~folder("java")
work~run('cp -R "' || renderer || '/build/classes/." "' || out || '/java/"')
work~folder("bsf")
work~folder("bsf/lib")
work~folder("bsf/rexx")
work~copy(bsf || "/lib/libBSF4ooRexx850.so", "bsf/lib/")
work~run('cp -R "' || bsf || '/classes" "' || out || '/bsf/"')
work~copy(bsf || "/rexx/BSF.CLS", "bsf/rexx/")
work~folder("rexx")
work~run('cp -R "' || oorexx || '/bin" "' || oorexx || '/lib" "' || out || '/rexx/"')
work~folder("licences")
work~copy(renderer || "/LICENSE", "licences/oodialog-java-CPL.txt")
work~copy(here || "desktop/notNotes", "")
work~copy(here || "desktop/README.txt", "")
work~copy(here || "desktop/notNotes-server", "")
work~run('chmod +x "' || out || '/notNotes" "' || out || '/notNotes-server" "' || out || '/rexx/bin/rexx"')
if work~failed > 0 then say "build_desktop:" work~failed "steps failed"
else say "build_desktop: made" out
return work~failed

::class DesktopFolder
::attribute failed get
::method init
  expose root failed
  use strict arg root
  failed = 0
  self~folder("")
::method folder
  expose root failed
  use strict arg name
  if SysMkDir(root || "/" || name) \= 0 then failed += 1
::method copy
  expose root
  use strict arg from, to
  self~run('cp "' || from || '" "' || root || "/" || to || '"')
::method run
  expose failed
  use strict arg command
  address system command
  if rc \= 0 then do
    failed += 1
    say "build_desktop: failed, rc" rc":" command
  end
