/* ooRexx-only harness; shell is used solely to launch processes and symlink
   source. Run in a fresh work directory. Architecture: Tom Dyer. */
parse arg src package work
src = .File~new(src)~absolutePath
package = .File~new(package)~absolutePath
work = .File~new(work)~absolutePath
allowed = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_./-'
do path over .array~of(src, package, work)
  if verify(path, allowed) > 0 then do
    say 'Use shell-safe absolute paths for this local harness'
    exit 2
  end
end
if SysIsFileDirectory(work) then do
  say 'Use a new work directory'
  exit 2
end
call SysMkDir work
q = .Qualification~new(src, package, work)
q~reference
q~scenario('node2-only', 0, 1, 'LIVE', 4, 1)
q~reverse
q~scenario('node1-only', 1, 0, 'LIVE', 4, 0)
q~scenario('both', 1, 1, 'LIVE', 4, 1)
q~scenario('neither', 0, 0, 'LIVE', 4, 0)
q~scenario('no-headroom', 0, 1, 'LIVE', 2, 0)
q~scenario('spare-only', 0, 1, 'SPARE', 4, 0)
q~scenario('wrong-class', 0, 2, 'LIVE', 4, 0)
q~revoked
exit q~summary

::class Qualification
::method init
  expose src package work job ref checks fails
  use strict arg src, package, work
  job = package'/jobs/homeable.rex'
  checks = 0; fails = 0

::method check
  expose checks fails
  use strict arg ok, label
  checks = checks + 1
  if ok then say 'PASS' label
  else do
    say 'FAIL' label
    fails = fails + 1
  end

::method text
  use strict arg path
  if \SysFileExists(path) then return ''
  s = .stream~new(path)
  s~open('READ')
  t = s~arrayin~makeString('L','0a'x)
  s~close
  return t

::method write
  use strict arg path, value
  s = .stream~new(path)
  s~open('WRITE REPLACE')
  s~lineout(value)
  s~close

::method reference
  expose src package work job ref
  address system 'REXX_PATH='src':'package'/fixture rexx' src'/local.rex' job '>'work'/reference.log 2>&1'
  self~check(rc = 0, 'single-instance reference completes')
  s = self~text(work'/reference.log')
  self~check(pos('values 140 143 146', s) > 0, 'single-instance values match hand calculation')
  self~check(pos('digest 870', s) > 0, 'single-instance digest 870')
  ref = '870'

::method launch
  expose src package
  use strict arg run, nd, role, cap, installed
  dir = run'/'nd
  call SysMkDir dir
  call SysMkDir dir'/extensions'
  address system 'ln -s' src dir'/source'
  if installed == 1 then address system 'ln -s' package'/fixture/Homeable.cls' dir'/extensions/Homeable.cls'
  if installed == 2 then self~write(dir'/extensions/Homeable.cls', '::class NotHomeable public')
  address system 'cd' dir '&& REXX_PATH='dir'/source:'dir'/extensions rexx source/runner.rex' nd role 'maxobj='cap run'/fabric mu=A > log 2>&1 &'

::method scenario
  expose src package work job ref
  use strict arg name, install1, install2, role2, cap2, expected
  say 'SCENARIO' name
  run = work'/'name
  call SysMkDir run
  call SysMkDir run'/fabric'
  call SysMkDir run'/submit'
  self~write(run'/fabric/topology', 2)
  cap1 = 2
  if role2 == 'SPARE' then cap1 = 3
  self~launch(run, 'Node1', 'LIVE', cap1, install1)
  self~launch(run, 'Node2', role2, cap2, install2)
  address system 'ln -s' src run'/submit/source'
  address system 'cd' run'/submit && REXX_PATH='src 'rexx source/submit.rex' run'/fabric' job '> log 2>&1 &'
  self~waitStop(run)
  plan = self~text(run'/fabric/plan.txt')
  n1 = self~text(run'/Node1/log'); n2 = self~text(run'/Node2/log')
  manager = self~text(run'/submit/log')
  self~check(pos('PLAN P1 round=1 exec=Node1', plan) > 0, name': independent round on Node1')
  if expected then do
    self~check(strip(self~text(run'/fabric/result')) == ref, name': same distributed digest')
    self~check(pos('PLAN P1 round=3 exec=Node1', plan) > 0, name': execution returns to memory home')
    self~check(pos('values 140 143 146', manager) > 0, name': exact values')
    if install1 == 0 then do
      self~check(pos('PLAN P1 round=2 exec=Node2', plan) > 0, name': P1 dependency moves execution')
      self~check(pos('Node1:BLOCKED(dependency)', plan) > 0, name': hard exclusion of cheaper Node1')
      self~check(pos('COMPUTED P1 round=2 objects=2 replicas=2', n2) > 0, name': actual transient execution on Node2')
      self~check(pos('COMMIT P1 round=2 epoch=1 from=Node2', n1) > 0, name': result committed at original home')
      self~check(pos('COMPUTED P1 round=2', n1) = 0, name': no restricted execution on incapable home')
    end
    else self~check(pos('PLAN P1 round=2 exec=Node1', plan) > 0, name': home preferred when eligible')
  end
  else do
    self~check(pos('NO_ELIGIBLE_EXECUTOR', manager) > 0, name': explicit no eligible executor')
    self~check(\SysFileExists(run'/fabric/result'), name': no success receipt')
    self~check(pos('COMPUTED P1 round=2', n1||n2) = 0 & pos('COMPUTED P2 round=2', n1||n2) = 0, name': no restricted computation')
    self~check(pos('FENCED', manager) = 0 & pos('PROMOTE', manager) = 0, name': no liveness fence or spare promotion')
  end
  self~check(pos('PEAK resident='cap1' maxobj='cap1, n1) > 0, name': Node1 cap enforced and healthy shutdown')
  peakLine = ''
  do line over n2~makeArray('0a'x)
    if pos('PEAK resident=',line) > 0 then peakLine = line
  end
  parse var peakLine . 'resident=' peak 'maxobj=' maximum
  self~check(datatype(strip(peak),'W') & datatype(strip(maximum),'W'), name': Node2 peak reported')
  if datatype(strip(peak),'W') then self~check(peak <= cap2, name': Node2 cap enforced')

::method reverse
  expose src package work job ref
  say 'SCENARIO reversed'
  run = work'/reversed'
  call SysMkDir run
  call SysMkDir run'/fabric'
  call SysMkDir run'/submit'
  self~write(run'/fabric/topology', 2)
  self~launch(run, 'Node1', 'LIVE', 4, 1)
  self~launch(run, 'Node2', 'LIVE', 2, 0)
  address system 'ln -s' src run'/submit/source'
  address system 'cd' run'/submit && REXX_PATH='src 'rexx source/submit.rex' run'/fabric' job '> log 2>&1 &'
  self~waitStop(run)
  plan = self~text(run'/fabric/plan.txt')
  n1 = self~text(run'/Node1/log'); n2 = self~text(run'/Node2/log')
  self~check(strip(self~text(run'/fabric/result')) == ref, 'reversed: same unchanged job digest')
  self~check(pos('PLAN P1 round=1 exec=Node2',plan)>0, 'reversed: first block owned by Node2')
  self~check(pos('PLAN P1 round=2 exec=Node1',plan)>0 & pos('Node2:BLOCKED(dependency)',plan)>0, 'reversed: capability follows installation, not node identity')
  self~check(pos('COMPUTED P1 round=2 objects=2 replicas=2',n1)>0, 'reversed: Node1 performs migrated computation')
  self~check(pos('COMMIT P1 round=2 epoch=1 from=Node1',n2)>0, 'reversed: original provider commits results')
  self~check(pos('COMPUTED P1 round=2',n2)=0, 'reversed: no restricted execution on incapable home')
  self~check(pos('PLAN P1 round=3 exec=Node2',plan)>0, 'reversed: ordinary operation returns home')
  self~check(pos('PEAK resident=3 maxobj=4',n1)>0 & pos('PEAK resident=2 maxobj=2',n2)>0, 'reversed: both managed-object limits respected')

::method waitStop
  use strict arg run
  do i = 1 to 3000
    if SysFileExists(run'/fabric/stop') then leave
    call SysSleep .02
  end
  if \SysFileExists(run'/fabric/stop') then do
    self~check(0, run': bounded wait timed out')
    self~write(run'/fabric/stop','STOP')
  end
  do i = 1 to 150
    if pos(' STOP',self~text(run'/Node1/log')) > 0 & pos(' STOP',self~text(run'/Node2/log')) > 0 then leave
    call SysSleep .02
  end

/* Deliberately send a stale grant to a real runner with no dependency.
   No actual manager involved; the test constructs the same local queue
   messages and durable grant/requirement files. */
::method revoked
  expose work
  say 'SCENARIO revoked-grant'
  run = work'/revoked-grant'
  call SysMkDir run
  call SysMkDir run'/fabric'
  self~launch(run, 'Node1', 'LIVE', 2, 0)
  self~launch(run, 'Node2', 'LIVE', 4, 1)
  f = run'/fabric'
  do i = 1 to 500
    if SysFileExists(f'/registration.Node1') & SysFileExists(f'/registration.Node2') then leave
    call SysSleep .02
  end
  self~write(f'/population','2')
  self~write(f'/blocks','P1 1 2')
  self~write(f'/requirements.1','Homeable.cls:Homeable')
  self~write(f'/task.P1.1.1','Node1 1')
  call SysMkDir f'/inbox.Node1'
  self~write(f'/inbox.Node1/0001.MANAGER.1.msg','TASK P1 1 1 EXTERNAL')
  do i = 1 to 500
    if SysFileExists(f'/dependency-refusal.P1.1.1') then leave
    call SysSleep .02
  end
  self~check(SysFileExists(f'/dependency-refusal.P1.1.1'), 'revoked-grant: incapable executor rejects grant before application code')
  self~write(f'/stop','STOP')
  self~waitStop(run)
  n1 = self~text(run'/Node1/log')
  self~check(pos('DEPENDENCY_REFUSED P1 round=1',n1)>0 & pos('COMPUTED P1', n1)=0, 'revoked-grant: no computation, runner stays alive')

::method summary
  expose checks fails
  say 'SUMMARY' checks-fails'/'checks 'checks passed'
  return fails > 0
