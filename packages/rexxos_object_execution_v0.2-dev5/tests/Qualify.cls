::requires '../src/Fabric.cls'
::requires '../src/Block.cls'

::class Qualify public
::method init
  expose base src job results log
  use strict arg base, src, job=''
  results = .array~new
  log = .RunLog~new('QUALIFY')
::method log
  expose log
  use arg kind, detail=''
  log~event(kind, detail)
::method check
  expose results
  use strict arg ok, label
  if ok then r = 'PASS' label
  else r = 'FAIL' label
  results~append(r)
  self~log(word(r, 1), label)
::method summary
  expose results base
  fails = 0
  do r over results
    if word(r, 1) == 'FAIL' then fails = fails + 1
  end
  self~log('SUMMARY', results~items - fails 'of' results~items 'checks passed; evidence in' base)
  s = .stream~new(base'/RESULTS.txt'); s~open('WRITE REPLACE')
  do r over results
    s~lineout(r)
  end
  s~close
  return fails > 0

::method sh                       -- run a shell command, return stdout lines
  expose base
  use strict arg cmd
  out = base'/.sh.out'
  address system cmd '>' out '2>&1'
  s = .stream~new(out); s~open('READ'); a = s~arrayin; s~close
  return a

::method reference
  expose src job
  a = self~sh('cd' src '&& rexx local.rex' job)
  parse value a[a~items] with 'rounds' r 'digest' d .
  self~check(datatype(d, 'W'), 'reference: single-process run of the unchanged script, digest='d)
  return d

::method localRun                 -- run a script in one process, return its output lines
  expose src
  use strict arg script, args
  return self~sh('cd' src '&& rexx local.rex' script args)

::method unitArena
  a = .ObjectArena~new(100)
  a~reserve(100)
  signal on syntax name rejected
  a~reserve(1)
  self~check(0, 'arena: managed object 101 rejected at MAXOBJ=100')
  return
rejected:
  self~check(a~used = 100 & a~peak = 100, 'arena: managed object 101 rejected at MAXOBJ=100')

::method unitStaleEpoch
  expose base
  dir = base'/unit-epoch'
  call SysMkDir dir
  f = .LocalFabric~new(dir)
  v = .array~of(1, 2, 3)
  f~publishOwner('P9', 'NodeA', 1, 0)
  do s = 0 to 2
    f~writeCheckpoint('P9', 1, 1, s, v)
  end
  f~publishOwner('P9', 'NodeB', 2, 1)        -- fence at epoch 2, resume from round 1
  f~writeCheckpoint('P9', 1, 1, 3, v)        -- late write by the fenced epoch-1 owner
  self~check(f~latestStep('P9') = 1 & f~loadCheckpoint('P9', 2) == .nil & f~loadCheckpoint('P9', 3) == .nil,,
             'epoch fence: epoch-1 rounds after the resume point are invisible to readers')
  f~writeCheckpoint('P9', 1, 2, 2, v)
  self~check(f~latestStep('P9') = 2, 'epoch fence: the epoch-2 owner extends history from the resume point')

::method scenario
  expose base src job
  use strict arg name, specs, ref, fault, script=(job), scriptArgs='', killNode='Node1', killAfter='blk.P1.1.3', killDelay=0
  run = base'/'name
  call SysMkDir run
  call SysMkDir run'/fabric'
  f = .LocalFabric~new(run'/fabric')
  self~log('SCENARIO', name 'nodes='specs~items 'fault='fault)
  do spec over specs
    parse var spec node role cap mu
    call SysMkDir run'/'node
    address system 'ln -s' src run'/'node'/source'
    address system 'cd' run'/'node '&& exec rexx source/runner.rex' node role 'maxobj='cap run'/fabric' mu '> log 2>&1 &'
  end
  f~publish(run'/fabric/topology', specs~items)
  call SysMkDir run'/submit'
  address system 'ln -s' src run'/submit/source'
  address system 'cd' run'/submit && exec rexx source/submit.rex' run'/fabric' script scriptArgs '> log 2>&1 &'
  started = time('E')
  faulted = 0; resumed = 0
  t0 = time('E')
  do while \f~exists(run'/fabric/result') & \f~exists(run'/fabric/failed') & time('E') - t0 < 400
    if fault == 'KILL' & \faulted then if f~exists(run'/fabric/'killAfter) then do
      call SysSleep killDelay
      pid = self~pidOf(f, killNode)
      address system 'kill -KILL' pid
      self~log('FAULT', 'SIGKILL' killNode 'pid='pid killDelay's after' killAfter)
      faulted = 1
    end
    if fault == 'STOP' & \faulted then if f~exists(run'/fabric/blk.P1.1.1') then do
      pid = self~pidOf(f, 'Node1')
      address system 'kill -STOP' pid
      self~log('FAULT', 'SIGSTOP Node1 pid='pid 'after P1 round 1 committed (process alive, not progressing)')
      faulted = 1; stoppedAt = time('E')
    end
    if fault == 'STOP' & faulted & \resumed then if f~highest('own.P1') >= 2 then do
      address system 'kill -CONT' self~pidOf(f, 'Node1')
      fencedIn = format(time('E') - stoppedAt,,1)
      self~log('FAULT', 'SIGCONT Node1; P1 was promoted elsewhere' fencedIn's after the stop')
      resumed = 1
    end
    call SysSleep .1
  end
  elapsed = format(time('E') - started,,1)
  call SysSleep 1.5                         -- let runners see stop and log their peaks
  address system 'pkill -f "'run'/fabric"'
  d = f~read(run'/fabric/result')
  self~check(d == ref, name': digest' d 'equals reference' ref '('elapsed's)')
  self~checkPeaks(run, specs)
  if script \== job then return run
  if name == 'locality' then do
    pl = self~planOf(run)
    self~check(pl['P1.1'] == 'Node1' & pl['P1.2'] == 'Node1', 'locality: P1 runs on its own node in NEIGHBOUR rounds 1-2')
    self~check(pl['P1.3'] == 'Node2' & pl['P1.4'] == 'Node2' & pl['P1.5'] == 'Node2', 'locality: P1 runs on Node2 in SCATTER rounds 3-5 (execution follows memory)')
    self~check(self~grep(run'/fabric/plan.txt', 'MOVE Node1->Node2') > 0, 'locality: planner recorded the move with its costs')
    self~check(self~grep(run'/Node2/log', 'replicas=100') = 3, 'locality: P1 state travelled to Node2 as 100 replicas per SCATTER round')
  end
  if name == 'capacity' then do
    pl = self~planOf(run)
    self~check(pl['P1.3'] == 'Node1' & pl['P1.5'] == 'Node1', 'capacity: P1 stays on Node1 when Node2 has no MAXOBJ headroom')
    self~check(self~grep(run'/fabric/plan.txt', 'Node2:BLOCKED(free=0<100)') > 0, 'capacity: plan records the move as BLOCKED by MAXOBJ')
  end
  if fault == 'KILL' then do
    self~check(self~grep(run'/submit/log', 'FENCED Node1 process exited') > 0, 'kill: manager fenced the dead node')
    self~check(self~grep(run'/submit/log', 'PROMOTE P1 to=Node3 epoch=2') > 0, 'kill: spare Node3 promoted for P1 at epoch 2')
    self~check(self~grep(run'/Node3/log', 'PROVIDE P1 epoch=2') > 0, 'kill: Node3 restored P1 from its last committed round')
  end
  if fault == 'STOP' then do
    self~check(self~grep(run'/submit/log', 'FENCED Node1 lease expired') > 0, 'hung: stopped node fenced by lease expiry, not by process death')
    self~check(fencedIn < 10, 'hung: fenced and replaced within 10s of the stop (lease 3s), took' fencedIn's')
    self~check(self~grep(run'/submit/log', 'PROMOTE P1 to=Node3 epoch=2') > 0, 'hung: spare Node3 promoted for P1 at epoch 2')
    self~check(self~grep(run'/Node1/log', 'SELF_FENCED') > 0, 'hung: resumed Node1 saw its fence and stopped')
    self~check(self~grep(run'/Node1/log', 'COMMIT P1 round=2') = 0, 'hung: resumed Node1 committed nothing after the fence')
    -- dev4: Node1 was fenced while round 2 was being profiled; no round-2 grant may name it
    self~check(self~grep(run'/fabric/plan.txt', 'PLAN P1 round=2 exec=Node1') = 0, 'hung: no round-2 grant to the node fenced during profiling')
    pl = self~planOf(run)
    self~check(pl['P1.2'] == 'Node3', 'hung: round 2 of P1 planned on the promoted Node3 (was' pl['P1.2']')')
  end
  return run

::method pidOf
  use strict arg f, node
  parse value f~read(f~root'/registration.'node) with . . . . pid .
  return pid

::method planOf                   -- 'P.round' -> executor, last decision wins
  use strict arg run
  decided = .directory~new
  s = .stream~new(run'/fabric/plan.txt'); s~open('READ')
  do l over s~arrayin
    parse var l 'PLAN' blk 'round=' r 'exec=' nd .
    decided[strip(blk)'.'strip(r)] = strip(nd)
  end
  s~close
  return decided

::method grep
  use strict arg path, text
  if \SysFileExists(path) then return 0
  s = .stream~new(path); s~open('READ'); a = s~arrayin; s~close
  n = 0
  do l over a
    if pos(text, l) > 0 then n = n + 1
  end
  return n

::method checkPeaks
  use strict arg run, specs
  do spec over specs
    parse var spec node role cap .
    s = .stream~new(run'/'node'/log'); s~open('READ'); a = s~arrayin; s~close
    peak = .nil
    do l over a
      if pos(' PEAK ', l) > 0 then parse var l . . . 'resident=' peak .
    end
    if peak == .nil then iterate          -- fenced/killed nodes log no peak
    self~check(peak <= cap, run~substr(run~lastpos('/') + 1)':' node 'peak resident' peak '<= maxobj' cap)
  end

::method grepLine                 -- last line containing text, or ''
  use strict arg path, text
  if \SysFileExists(path) then return ''
  s = .stream~new(path); s~open('READ'); a = s~arrayin; s~close
  found = ''
  do l over a
    if pos(text, l) > 0 then found = l
  end
  return found
