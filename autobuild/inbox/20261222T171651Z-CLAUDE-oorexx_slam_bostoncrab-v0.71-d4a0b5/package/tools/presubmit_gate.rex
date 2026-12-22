/* presubmit_gate.rex - Boston Crab's pre-submit gate (v0.49).              */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                         */
/* usage:                                                                   */
/*   rexx tools/presubmit_gate.rex check <packageDir> <bodySlamDb> [hours]  */
/*     before submitting: blasts every changed class with Body Slam, looks  */
/*     for hand-rolled crypto, writes PRESUBMIT_GATE.json and the README    */
/*     section. Needs oorexx_slam_v0.1/src and the Rexx/SQL backend on      */
/*     REXX_PATH, librexxsql.so on LD_LIBRARY_PATH.                         */
/*   rexx tools/presubmit_gate.rex verify <packageDir>                      */
/*     the Autobuild test: the gate ran on this code and passed.            */
/* The repository is $ALCHEMY_REPO_ROOT. Exit 0 on PASS, 1 on FAIL.         */
parse arg mode pkg db hours .
repo = value('ALCHEMY_REPO_ROOT', , 'ENVIRONMENT')
if pkg == '' | repo == '' | wordpos(mode, 'check verify') = 0 then do
  say 'usage: rexx tools/presubmit_gate.rex check <packageDir> <bodySlamDb> [hours] | verify <packageDir>  (ALCHEMY_REPO_ROOT set)'
  exit 2
end
how = bostonFastCrypto()
if how~word(1) == 'native' then .error~lineout('crypto:' how)
pkg = .File~new(pkg)~absolutePath
g = .PresubmitGate~new(pkg, repo)
if mode == 'check' then do
  if db == '' then do
    say 'check needs the Body Slam database path'
    exit 2
  end
  if hours == '' then hours = 12
  ok = g~check(db, hours)
end
else ok = g~verify
if ok then exit 0
exit 1
::requires 'PresubmitGate.cls'
