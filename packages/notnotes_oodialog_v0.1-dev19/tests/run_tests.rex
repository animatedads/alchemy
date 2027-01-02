/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.     */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2, Sonnet 5.6, Opus 5.6). */
/*----------------------------------------------------------------------------*/
/* run_tests.rex: the tests of notNotes, on the shipped notNotes.rxa itself.  */
/* usage: rexx tests/run_tests.rex [OODIALOG_WASM_DIR [TEST ...]]             */
/*   OODIALOG_WASM_DIR  oodialog-wasm of animatedads/oorexx, with its site    */
/*                      built; given, the tests run again on ooRexx/WASM and  */
/*                      the screen tests run too (python3 with Playwright and */
/*                      a Chromium).  TEST names the screen tests to run.     */
/* usage: rexx tests/run_tests.rex desktop FOLDER [TEST ...]                  */
/*   FOLDER  made by tools/build_desktop.rex; the screen tests are played in  */
/*           its own windows with the system's mouse and keys (a display with */
/*           a window manager, Java 21).                                      */
/* The exit code is the number of runs that failed.                           */
parse arg wasmDir only
if wasmDir == "desktop" then return desktop(only)
if wasmDir == "rxa" then parse var only wasmDir only
parse source . . me
here = filespec("location", me)
failed = 0
work = directory() || "/notnotes-test-work"
call SysMkDir work
tree = work || "/tree"
address system 'rm -rf "' || tree || '"'
call SysMkDir tree
address system 'unzip -o -q "' || here || '../notNotes.rxa" -d "' || tree || '"'
if rc \= 0 then do
  say "run_tests: notNotes.rxa could not be unpacked, rc" rc
  return 1
end
address system 'rm -rf "' || tree || '/RXA-INF"'
/* the server is not in the app                                               */
call SysFileCopy here || "../src/NotNotesServer.cls", tree || "/NotNotesServer.cls"
model = .array~of("t01_model", "t04_signin", "t06_design", "t07_desk", "t10_ask", "t12_share", "t15_chart")
screen = .array~of("t02_ui", "t03_sites", "t05_signin", "t08_studio", "t09_wide", "t13_devices", "t14_join", "t20_file", "t21_date", "t22_fridge", "t25_site")
say "run_tests: without a screen, on this ooRexx" .rexxinfo~version
old = value("REXX_PATH", tree, "ENVIRONMENT")
home = directory()
call directory work
native = model~copy                            -- a web page has no sockets, and ooRexx 5.3 no checksum.cls
if hasPackage("checksum.cls") & hasPackage("socket.cls") then native~~append("t16_wire")~~append("t19_files")~~append("t23_sync")~~append("t24_site")~~append("t26_server")~~append("t27_android")~append("t28_native")
else say "run_tests: t16_wire, t19_files, t23_sync, t24_site and t26_server NOT RUN: this ooRexx has no checksum.cls or no socket.cls"
if only \== "" then native = .array~new       -- one screen test is asked for
do test over native
  address system 'rexx "' || here || test || '.rex"'
  if rc = 0 then say "run_tests:" test "passed"
  else do
    failed += 1
    say "run_tests:" test "FAILED, rc" rc
  end
end
call directory home
call value "REXX_PATH", old, "ENVIRONMENT"
if wasmDir == "" then do
  say "run_tests: the screen tests, NOT RUN: no OODIALOG_WASM_DIR given"
  return failed
end
say "run_tests: on ooRexx/WASM, and the screens in a page"
wanted = .array~new
if only == "" then do test over model
  call SysFileCopy here || test || ".rex", work || "/" || test || ".rex"
  call SysFileCopy here || test || ".expect", work || "/" || test || ".expect"
  if stream(here || test || ".steps", "c", "query exists") \== "" then call SysFileCopy here || test || ".steps", work || "/" || test || ".steps"
  wanted~append(test)
end
do test over screen
  if only \== "" then if only~wordPos(test) = 0 then iterate
  if stream(here || test || ".steps", "c", "query exists") == "" then iterate
  call SysFileCopy tree || "/notNotes.rex", work || "/" || test || ".rex"
  call SysFileCopy here || test || ".steps", work || "/" || test || ".steps"
  if SysIsFileDirectory(here || test || ".files") then address system 'cp -R "' || here || test || '.files" "' || work || '/"'
  wanted~append(test)
end
line = 'python3 "' || wasmDir || '/tools/oodtest.py" --tree "' || tree || '"'
do test over wanted
  line = line '"' || work || '/' || test || '.rex"'
end
address system line
if rc \= 0 then do
  failed += 1
  say "run_tests: the runs in the page FAILED, rc" rc
end
else say "run_tests: the runs in the page passed"
return failed

::routine hasPackage
  use strict arg name
  signal on syntax name hasNot
  .context~package~loadPackage(name)
  return .true
hasNot:
  return .false

/* the screen tests in desktop windows                                       */
::routine desktop
  use strict arg words
  parse var words folder only
  parse source . . me
  here = filespec("location", me)
  if SysIsFile(folder || "/notNotes") = 0 then do
    say "run_tests: no notNotes desktop folder in" folder
    return 1
  end
  if only == "" then only = "t02_ui t03_sites t05_signin t08_studio t09_wide t13_devices t14_join t17_exchange t18_larger t20_file t25_site"
  work = directory() || "/notnotes-desktop-work"
  shots = work || "/shots"
  call SysMkDir work
  call SysMkDir shots
  failed = 0
  address system 'NOTNOTES_PROGRAM="' || here || 't11_javakeys.rex" "' || folder || '/notNotes" "' || work || '/keys"'
  if rc = 0 then say "run_tests: t11_javakeys passed on the desktop"
  else do
    failed += 1
    say "run_tests: t11_javakeys FAILED on the desktop, rc" rc
  end
  do test over only~makeArray(" ")
    data = work || "/" || test || "-" || time("S")
    call SysMkDir data
    if SysIsFileDirectory(here || test || ".files") then address system 'cp -R "' || here || test || '.files/." "' || data || '/"'
    logFile = work || "/" || test || ".log"
    /* a test with a second device: PEER.rex of its own name, in a program of its own */
    if SysIsFile(here || test || ".peer.rex") then
      address system 'NOTNOTES_PEER="' || data || '-peer" NOTNOTES_PROGRAM="' || here || test || '.peer.rex" timeout -s KILL 170 "' || folder || '/notNotes" "' || data || '-peer" > "' || work || "/" || test || '.peer.log" 2>&1 &'
    /* the folder's own starter sets its environment, then runs the player  */
    address system 'HOME="' || data || '" NOTNOTES_PROGRAM="' || here || 'play_desktop.rex" "' || folder || '/notNotes" "' || data || '" "' || here || test || '.steps" "' || shots || '" "' || logFile || '"'
    if rc = 0 then say "run_tests:" test "passed on the desktop"
    else do
      failed += 1
      say "run_tests:" test "FAILED on the desktop, rc" rc
    end
    do line over .stream~new(logFile)~arrayIn
      if rc \= 0 then say "  " line~left(min(400, line~length))
    end
  end
  return failed
