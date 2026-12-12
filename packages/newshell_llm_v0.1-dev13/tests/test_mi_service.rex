/* test_mi_service.rex ROOT - newshell_llm v0.1-dev13: MiShell, NewShell as a service in an MI.
   Run with NEWSHELL_PROFILE=MI and PATH=/nonexistent. Requests are (principal, code);
   the answer is RAN, REJECTED, REFUSED or FAILED with a text. Two MIs in one process
   keep their own policies. Starts no programs itself.
   Architecture: Tom Dyer. Coding: Claude (Opus 5.5). No network. */
use strict arg root
b = root'/build/mi_service'
call SysFileTree b'/*', 'old.', 'FSO'
do i = 1 to old.0; call SysFileDelete old.i; end
mi1 = b'/MN1'; mi2 = b'/MN2'
.File~new(mi1'/notes')~makeDirs; .File~new(mi2'/notes')~makeDirs
call put mi1'/mi.policy', 'allow sysop FileSystem create' mi1'/notes' || '0a'x || 'allow sysop JobBoard submit *' || '0a'x || 'deny * * * *'
call put mi2'/mi.policy', 'deny * * * *'
sh1 = .MiShell~new(.FakeMiRuntime~new('MN1', mi1), mi1'/mi.policy', b'/state1')
sh2 = .MiShell~new(.FakeMiRuntime~new('MN2', mi2), mi2'/mi.policy', b'/state2')

a = sh1~answer('sysop', 'return mi~services')
call check a['state'] == 'RAN' & a['text']~pos('SVC.ACCOUNTS') > 0 & a['text']~pos('SPARE') > 0, 'RAN: mi~services as a table'
a = sh1~answer('user', 'return mi~name mi~zone')
call check a['state'] == 'RAN' & a['text'] == 'MN1 EU', 'RAN: a string answer ('a['text']')'
a = sh1~answer('user', "return .File~new('/etc/hostname')")
call check a['state'] == 'REJECTED' & a['text']~pos('.file is not allowed') > 0, 'REJECTED: a dot name ('a['text']~left(40)')'
a = sh1~answer('user', "address system 'id'")
call check a['state'] == 'REJECTED', 'REJECTED: address ('a['text']~left(50)')'
a = sh1~answer('user', 'return mi~nosuch')
call check a['state'] == 'REJECTED' & a['text']~pos('nosuch') > 0, 'REJECTED: a method no object has'
a = sh1~answer('user', "return fs~create('notes/u.txt')")
call check a['state'] == 'REFUSED' & \.File~new(mi1'/notes/u.txt')~exists, 'REFUSED: user may not create; no file ('a['text']~left(60)')'
a = sh1~answer('sysop', "f = fs~create('notes/s.txt'); return f~relPath")
call check a['state'] == 'RAN' & .File~new(mi1'/notes/s.txt')~exists, 'RAN: sysop creates notes/s.txt on MN1'
a = sh2~answer('sysop', "f = fs~create('notes/s.txt'); return f~relPath")
call check a['state'] == 'REFUSED' & \.File~new(mi2'/notes/s.txt')~exists, 'REFUSED: the same request on MN2, whose policy denies it'
a = sh1~answer('sysop', 'x = 0; return 1 / x')
call check a['state'] == 'FAILED' & a['text']~pos('42') = 1, 'FAILED: the code raised ('a['text']~left(40)')'
a = sh1~answer('a b', 'return 1')
call check a['state'] == 'REFUSED' & a['text'] == 'bad principal name', 'REFUSED: a principal name with a space'
code = "plan = jobs~plan('make notes'); s = plan~step('one'); s~does(fs, 'create', .Array~of('notes/p.txt')); return jobs~submit(plan)"
a = sh1~answer('sysop', code)
call check a['state'] == 'RAN' & a['jobs']~items = 1 & a['jobs'][1] == 'make notes', 'RAN: a plan submitted (jobs: make notes)'
do 100 while \.File~new(mi1'/notes/p.txt')~exists; call SysSleep 0.05; end
call check .File~new(mi1'/notes/p.txt')~exists, 'the plan ran: notes/p.txt'
n = sh1~answered
do 100
  a = sh1~answer('sysop', "return jobs~find('make notes')~state")
  if a['text'] \== 'RUNNING' then leave
  call SysSleep 0.05
end
call check a['state'] == 'RAN' & a['text'] == 'PASSED', 'a later request sees the same JobBoard: make notes' a['text']
call check sh2~answered = 1 & sh1~answered > n, 'answers counted per MI'
call check .ShellPlatform~spawned = 0, 'no program was started'
say 'TEST_MI_SERVICE: ALL OK'
exit 0

put: procedure
  use strict arg path, text
  s = .Stream~new(path); s~open('WRITE REPLACE'); s~charOut(text'0a'x); s~close
  return

check: procedure
  use arg ok, label
  if \ok then do; say 'FAILED:' label; exit 85; end
  say 'ok  ' label
  return

::requires 'ShellMiService.cls'

::class FakeMiRuntime
::method init
  expose name root
  use strict arg name, root
::method context
  expose name root
  c = .Directory~new
  c['mi'] = name; c['mu'] = 'MU-TEST'; c['incarnation'] = 1; c['location'] = 'LON1'
  c['zone'] = 'EU'; c['service'] = 'MI.'name; c['root'] = root
  return c
::method services
  a = .Array~new
  do x over .Array~of('SVC.ACCOUNTS LIVE RUNNING 4', 'SVC.LEDGER SPARE FOLLOWING 4')
    d = .Directory~new
    parse var x d['name'] d['role'] d['state'] d['epoch']
    a~append(d)
  end
  return a
