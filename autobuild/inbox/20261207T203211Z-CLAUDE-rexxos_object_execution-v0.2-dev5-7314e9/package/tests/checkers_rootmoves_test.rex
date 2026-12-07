/* checkers_rootmoves_test.rex [workDir] -- dev3's checkers qualification, in ooRexx
   Architecture: Tom Dyer. Scenarios and assertions: ChatGPT (dev3, tests/checkers/qualify.py).
   Port to ooRexx for dev4: Claude (Opus 5.5). The shell is used only to start, signal
   and stop processes; every wait, comparison and check is ooRexx.

   Scenarios: single (1 runner), split (2 runners), failover (SIGSTOP then SIGKILL of
   Node1 after its first committed round and the spare's acknowledgement), hung
   (SIGSTOP, lease expiry, SIGCONT after the promotion), and play-split (the
   interactive job fed from stdin). Every candidate score, search count, best move,
   illegal-move line and the round digest must equal the single-process reference. */
parse arg base
here = filespec('location', .context~package~name)
src = .File~new(here'../src')~absolutePath
job = .File~new(here'../jobs/checkers_rootmoves.rex')~absolutePath
play = .File~new(here'../jobs/checkers_play.rex')~absolutePath
if base = '' then base = '/tmp/rexxos-rootmoves-'time('S')
call SysFileTree base, x., 'DO'
if x.0 > 0 then do
  say 'Use a new work directory:' base
  exit 2
end
call SysMkDir base
q = .Rootmoves~new(base, src)
q~log('START', 'rootmoves work='base)

ref = q~localRows(job, '')
q~check(ref~items > 0, 'reference: single-process run of the unchanged job,' ref~items 'result lines')
q~scenario('single', .array~of('Node1 live 7'), job, ref)
q~scenario('split', .array~of('Node1 live 2', 'Node2 live 5'), job, ref)
q~scenario('failover', .array~of('Node1 live 2', 'Node2 live 5', 'Node3 spare 2'), job, ref, 'kill')
q~scenario('hung', .array~of('Node1 live 2', 'Node2 live 5', 'Node3 spare 2'), job, ref, 'hung')

inputs = base'/play-inputs.txt'
s = .stream~new(inputs); s~open('WRITE REPLACE')
do l over .array~of('6,1-5,2', '6,3-5,4', '5,2-3,4', 'QUIT')
  s~lineout(l)
end
s~close
playRef = q~localRows(play, inputs)
q~check(playRef~items > 0, 'play reference: single-process interactive run,' playRef~items 'result lines')
q~scenario('play-split', .array~of('Node1 live 2', 'Node2 live 5'), play, playRef, '', inputs)
exit q~summary

::requires 'Qualify.cls'

::class Rootmoves subclass Qualify
::method init
  expose base src
  use strict arg base, src
  self~init:super(base, src)

::method rows class               -- the lines the reference and every run must share
  use strict arg lines
  out = .array~new
  do l over lines
    t = l
    do w over .array~of('CANDIDATE ', 'BEST ', 'BLACK ', 'ILLEGAL MOVE', 'rounds ')
      if t~startsWith(w) then do
        out~append(t)
        leave
      end
    end
  end
  return out

::method localRows                -- single-process reference rows
  expose src base
  use strict arg script, inputs
  redirect = ''
  if inputs \== '' then redirect = '<' inputs
  a = self~sh('cd' src '&& rexx local.rex' script redirect)
  s = .stream~new(base'/'filespec('name', script)'.reference.log'); s~open('WRITE REPLACE')
  do l over a
    s~lineout(l)
  end
  s~close
  return .Rootmoves~rows(a)

::method waitFor                  -- poll until the condition holds; 0 on timeout
  use strict arg f, cond, seconds=20
  t0 = time('E')
  do while time('E') - t0 < seconds
    if f~exists(cond) then return 1
    call SysSleep .005
  end
  return 0

::method ackEpoch                 -- the spare's acknowledged round for P1, or -1
  use strict arg f
  p = f~root'/ack.Node3.P1'
  if \f~exists(p) then return -1
  parse value f~read(p) with . r .
  if \datatype(r, 'W') then return -1
  return r

::method scenario
  expose base src
  use strict arg name, specs, script, ref, fault='', inputs=''
  run = base'/'name
  call SysMkDir run
  call SysMkDir run'/fabric'
  f = .LocalFabric~new(run'/fabric')
  f~publish(run'/fabric/topology', specs~items)
  self~log('SCENARIO', name 'nodes='specs~items 'fault='fault)
  do spec over specs
    parse var spec node role cap
    call SysMkDir run'/'node
    address system 'ln -s' src run'/'node'/source'
    address system 'cd' run'/'node '&& exec rexx source/runner.rex' node role 'maxobj='cap run'/fabric mu='node '< /dev/null > log 2>&1 &'
  end
  call SysMkDir run'/submit'
  address system 'ln -s' src run'/submit/source'
  stdin = '/dev/null'
  if inputs \== '' then stdin = inputs
  address system 'cd' run'/submit && exec rexx source/submit.rex' run'/fabric' script '<' stdin '> log 2>&1 &'
  ok = 1
  if fault \== '' then do
    -- stop the victim after its first committed round, once the spare has seen it
    ok = self~waitFor(f, run'/fabric/blk.P1.1.1')
    pid = self~pidOf(f, 'Node1')
    address system 'kill -STOP' pid
    t0 = time('E')
    do while self~ackEpoch(f) < 1 & time('E') - t0 < 20
      call SysSleep .005
    end
    ok = ok & self~ackEpoch(f) >= 1
    if fault == 'kill' then do
      address system 'kill -KILL' pid
      self~log('FAULT', 'SIGKILL Node1 after its committed round and the standby acknowledgement')
    end
    else do
      ok = ok & self~waitFor(f, run'/fabric/own.P1.2', 30)
      address system 'kill -CONT' pid
      self~log('FAULT', 'SIGCONT Node1 after P1 moved to epoch 2')
    end
  end
  t0 = time('E')
  do while \f~exists(run'/fabric/result') & \f~exists(run'/fabric/failed') & time('E') - t0 < 120
    call SysSleep .05
  end
  call SysSleep 1.5                         -- runners see stop and log their peaks
  address system 'pkill -f "'run'/fabric"'
  if fault \== '' then self~check(ok, name': fault timing reached (victim committed, spare acknowledged)')
  log = self~readAll(run'/submit/log')
  self~check(self~same(.Rootmoves~rows(log), ref), name': every candidate score, search count, best move and digest match the reference')
  self~checkPeaks(run, self~upper(specs))
  if fault \== '' then do
    self~check(self~grep(run'/submit/log', 'PROMOTE P1 to=Node3 epoch=2') > 0, name': spare Node3 promoted for P1 at epoch 2')
    n3 = self~readAll(run'/Node3/log')~makeString('L', '0a'x)
    self~check(pos('PROMOTED', n3) > 0 & pos('COMPUTED', n3) > 0 & pos('PROMOTED', n3) < pos('COMPUTED', n3), name': Node3 was promoted before it computed')
    self~check(pos('source=standby', n3) > 0, name': Node3 restored P1 from its standby copy')
    if fault == 'hung' then do
      self~check(self~grep(run'/submit/log', 'lease expired') > 0, name': Node1 fenced by lease expiry')
      self~check(self~grep(run'/Node1/log', 'SELF_FENCED') > 0, name': resumed Node1 saw its fence and stopped')
    end
  end
  return run

::method upper                    -- Qualify~checkPeaks reads "node role cap"
  use strict arg specs
  out = .array~new
  do s over specs
    out~append(s)
  end
  return out

::method same
  use strict arg a, b
  if a~items \= b~items then return 0
  do i = 1 to a~items
    if a[i] \== b[i] then return 0
  end
  return 1

::method readAll
  use strict arg path
  if \SysFileExists(path) then return .array~new
  s = .stream~new(path); s~open('READ'); a = s~arrayin; s~close
  return a
