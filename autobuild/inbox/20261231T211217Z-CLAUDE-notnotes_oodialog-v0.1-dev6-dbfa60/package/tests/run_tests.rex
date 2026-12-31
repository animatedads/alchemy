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
/* The exit code is the number of runs that failed.                           */
parse arg wasmDir only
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
model = .array~of("t01_model", "t04_signin", "t06_design", "t07_desk", "t10_ask")
screen = .array~of("t02_ui", "t03_sites", "t05_signin", "t08_studio", "t09_wide")
say "run_tests: without a screen, on this ooRexx" .rexxinfo~version
old = value("REXX_PATH", tree, "ENVIRONMENT")
home = directory()
call directory work
do test over model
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
  wanted~append(test)
end
do test over screen
  if only \== "" then if only~wordPos(test) = 0 then iterate
  if stream(here || test || ".steps", "c", "query exists") == "" then iterate
  call SysFileCopy tree || "/notNotes.rex", work || "/" || test || ".rex"
  call SysFileCopy here || test || ".steps", work || "/" || test || ".steps"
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
