/* run_all.rex: the tests that need no screen.  Finds the ooDialog Designer's classes, which docking is built on.
   usage: rexx tests/run_all.rex          ESTATE_PACKAGES names the folder of packages (default: beside this one)
   Copyright (c) 2026-2027 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 January 2027. */
parse source . . me
root = .File~new(me)~absoluteFile~parentFile~parent
packages = value("ESTATE_PACKAGES", , "ENVIRONMENT")
if packages == "" then packages = .File~new(root)~parent
designer = packages"/oorexx_oodialog_designer_v0.101/src"
if \SysFileExists(designer"/OodSplitter.cls") then do
  say "run_all: no" designer
  return 2
end
call value "REXX_PATH", root"/src:"designer, "ENVIRONMENT"
failed = 0
do test over .array~of("t01_dock", "t02_entry", "t03_sign", "t04_reading", "t05_tabs", "t06_sections")
  say test
  address system 'rexx "'root'/tests/'test'.rex"'
  if rc \= 0 then failed += 1
end
return failed
