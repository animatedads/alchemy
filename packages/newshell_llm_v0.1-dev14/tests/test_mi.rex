/* test_mi.rex ROOT - newshell_llm v0.1-dev12: NewShell on an MI.
   Run with NEWSHELL_PROFILE=MI and PATH=/nonexistent (run_tests.sh does), so
   nothing can be found by name. Every object an MI needs answers from /proc,
   /sys, the native providers or the MI runtime; every host-only action is
   refused with the reason; and .ShellPlatform counts no program started.
   This test starts no programs itself (no address commands).
   Architecture: Tom Dyer. Coding: Claude (Opus 5.5). No network. */
use strict arg root
say 'profile' .ShellPlatform~profile', native' .ShellNative~mode', PATH='value('PATH',, 'ENVIRONMENT')
call check .ShellPlatform~profile == 'MI', 'the profile is MI (NEWSHELL_PROFILE=MI)'
call check .ShellPlatform~which('rexx') == '' & .ShellPlatform~which('sh') == '', 'which finds no program on an MI'

-- 1. the MI without a runtime: still answers from /proc
mi = .Mi~new(.nil)
call check mi~name == mi~hostname & mi~kernel \== '' & mi~uptimeSeconds > 0, 'no runtime: name is the hostname, kernel' mi~kernel
s = mi~services
call check \s~ok & s~error~pos('no MI runtime') > 0 & s~count = 0, 'no runtime: services says why ('s~error')'

-- 2. with a runtime (what the RexxOS MI or the grid emulator's MI gives)
rt = .FakeMiRuntime~new(root)
.local['NEWSHELL.MI.RUNTIME'] = rt
mi = .Mi~new
call check mi~name == 'MN1-TEST' & mi~mu == 'MU-TEST' & mi~incarnation == 3 & mi~zone == 'EU', 'runtime: name, mu, incarnation, zone'
c = mi~context; c['mi'] = 'changed'
call check mi~name == 'MN1-TEST', 'context is a copy: a job cannot change the MI''s names'
s = mi~services
call check s~ok & s~count = 2 & s~items[1]~name == 'SVC.ACCOUNTS' & s~items[1]~role == 'LIVE' & s~items[2]~role == 'SPARE', 'runtime: services, LIVE and SPARE'
call check mi~asTable~pos('MN1-TEST') > 0 & s~asTable~pos('SVC.LEDGER') > 0, 'mi and its services print as tables'

-- 3. processes, network, storage, files: no programs
ps = mi~computer~processes
me = readOne('/proc/self/stat')~word(1)
found = .false
do p over ps; if p~pid = me then found = .true; end
call check found, 'processes from /proc include this one (pid' me')'
net = mi~net
call check net~interfaces~items~items >= 1, 'interfaces from /sys/class/net:' net~interfaces~items~items
a = net~addresses~items
lo = .false
do x over a; if x~address == '127.0.0.1' then lo = .true; end
call check lo, 'addresses from /proc (no ip): 127.0.0.1 among' a~items
call check net~routes~items~isA(.Array) & net~listening~items~isA(.Array), 'routes and listening sockets from /proc/net'
fw = net~firewall
call check \fw~ok & fw~error~pos('MI profile') = 1, 'firewall: refused with the reason ('fw~error~left(50)')'
st = mi~storage
m = st~mounts~items
call check m~items >= 1, 'mounts from mountinfo (no df):' m~items
r = st~free('/')
call check r~mount == '/' | r~mount~left(1) == '/', 'free(/) is on mount' r~mount
if .ShellNative~mode == 'native' then
  call check r~sizeMb > 0 & r~freeMb >= 0 & r~sizeMb >= r~freeMb & r~usedMb = r~sizeMb - r~freeMb, 'statvfs (native providers):' r~freeMb 'MB free of' r~sizeMb
else say 'SKIP sizes: native providers not loaded ('.ShellNative~whyNot')'
call check st~memoryMb > 0 & st~cpus > 0, 'memory and cpus from /proc'
call check mountRowFor('/proc/x', root'/tests/fixtures/dev12')~mount == '/proc', 'mountinfo fixture: /proc/x is on /proc'
call check mountRowFor('/srv/a b/c', root'/tests/fixtures/dev12')~mount == '/srv/a b', 'mountinfo fixture: \040 decodes to a space'
rows = mountRows(root'/tests/fixtures/dev12')
call check rows~items = 4, 'mountinfo fixture: four real file systems, pseudo ones left out'
call check rows[4]~mount == '/opt/claude-code' & rows[4]~filesystem == '/dev/vdd', 'mountinfo fixture: a dash in a mount point is not the separator'
fs = mi~files
n = fs~files~items~items
call check n >= 1, 'files: the MI root lists' n

-- 4. host-only actions are refused, with the reason
call raises 'SystemPackager: an MI has no package manager', .SystemPackager~new, 'installed', 'bash'
call check \.Services~new~ok, 'Services (systemctl) is not ok on an MI: ' .Services~new~error
call value 'NEWSHELL_DF', '/bin/df', 'ENVIRONMENT'           -- even when told which program
call raises 'a program named outright is still refused', .ShellPlatform, 'run', .ShellPlatform~spec(.Array~of('/bin/df', '/'))
call value 'NEWSHELL_DF', '', 'ENVIRONMENT'

-- 5. the gate's count
call check .ShellPlatform~spawned = 0, 'no program was started'
call check .ShellPlatform~refused >= 1, 'refusals counted:' .ShellPlatform~refused '(last: '.ShellPlatform~lastRefusal')'
say 'TEST_MI: ALL OK'
exit 0

raises: procedure
  use strict arg label, target, msg, arg1
  signal on syntax name raised
  target~send(msg, arg1)
  say 'FAILED:' label '(no error)'; exit 85
raised:
  m = condition('O')~message
  if m~pos('MI profile') = 0 then do; say 'FAILED:' label '(wrong error:' m')'; exit 85; end
  say 'ok  ' label '('m~left(70)')'
  return

check: procedure
  use arg ok, label
  if \ok then do; say 'FAILED:' label; exit 85; end
  say 'ok  ' label
  return

::requires 'ShellMi.cls'
::requires 'ShellHost.cls'

::class FakeMiRuntime
::method init
  expose root
  use strict arg root
::method context
  expose root
  c = .Directory~new
  c['mi'] = 'MN1-TEST'; c['mu'] = 'MU-TEST'; c['incarnation'] = 3; c['location'] = 'LON1'
  c['zone'] = 'EU'; c['service'] = 'MI.MN1-TEST'; c['root'] = root'/tests'
  return c
::method services
  a = .Array~new
  do x over .Array~of('SVC.ACCOUNTS LIVE RUNNING 4', 'SVC.LEDGER SPARE FOLLOWING 4')
    d = .Directory~new
    parse var x d['name'] d['role'] d['state'] d['epoch']
    a~append(d)
  end
  return a
