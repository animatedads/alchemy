/* Standalone dependency admission regression. Architecture Tom Dyer.
   Test-only, ChatGPT, 8 Dec 2026. No estate access. */
parse arg src fixture root
if src='' | fixture='' | root='' then exit 2
allowed='abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_./-'
do path over .array~of(src,fixture,root)
  if left(path,1) \== '/' | verify(path,allowed)>0 then exit 2
end
if .File~new(root)~exists then do
  say 'REFUSE_EXISTING_ROOT' root
  exit 2
end
call SysMkDir root
call SysMkDir root'/fabric'
call lineout root'/fabric/topology', '3'
call lineout root'/fabric/topology'
pids = .directory~new
signal on syntax name failed
do spec over .array~of('Node1 LIVE 1','Node2 LIVE 2','Node3 SPARE 1')
  parse var spec node role cap
  cwd = root'/'node
  call SysMkDir cwd
  address system 'ln -s' src cwd'/source'
  address system 'ln -s' fixture'/ProbeGate.cls' cwd'/ProbeGate.cls'
  address system 'cd' cwd '&& REXX_PATH='cwd':"$REXX_PATH" rexx source/runner.rex' node role 'maxobj='cap root'/fabric mu='node '< /dev/null > log 2>&1 &'
end
do node over .array~of('Node1','Node2','Node3')
  reg = root'/fabric/registration.'node
  if \waitFile(reg,15) then raise syntax 93.900 array('registration timeout' node)
  parse value linein(reg) with . . . . pid .
  call linein reg
  pids[node]=pid
end
call SysMkDir root'/submit'
address system 'ln -s' src root'/submit/source'
address system 'ln -s' fixture'/probe_job.rex' root'/submit/probe_job.rex'
address system 'cd' root'/submit && (rexx source/submit.rex' root'/fabric' root'/submit/probe_job.rex < /dev/null > log 2>&1; echo $? > exit.rc) &'
if \waitFile(root'/Node1/probe.entered',15) then raise syntax 93.900 array('capability marker timeout')
if \waitFile(root'/fabric/ack.Node3.P1',5) then raise syntax 93.900 array('standby acknowledgement timeout')
say 'CONTROL: Node1 is inside package initialization during CAPABILITY'
say 'CONTROL: kill Node1 after marker, leave Node2 and spare running'
address system 'kill -KILL' pids['Node1']
if rc \= 0 then raise syntax 93.900 array('could not kill Node1')
pids~remove('Node1')
start=time('E')
do while time('E')-start < 25
  if SysFileExists(root'/fabric/result') | SysFileExists(root'/fabric/failed') then leave
  call SysSleep .05
end
if \waitFile(root'/submit/exit.rc',10) then raise syntax 93.900 array('submit exit missing')
submitRc=readFirst(root'/submit/exit.rc')
say 'SUBMIT_EXIT' submitRc
say 'ELAPSED_FROM_KILL_SECONDS' format(time('E')-start,,2)
if SysFileExists(root'/fabric/failed') then say 'JOB_FAILURE' linein(root'/fabric/failed')
if SysFileExists(root'/fabric/result') then say 'JOB_RESULT_DIGEST' readFirst(root'/fabric/result')
promoted=SysFileExists(root'/fabric/own.P1.2')
say 'SPARE_PROMOTED' promoted
ok=SysFileExists(root'/fabric/result') & promoted & \SysFileExists(root'/fabric/failed') & submitRc=0
if ok then do
  s=.stream~new(root'/submit/log')
  a=s~arrayin
  s~close
  found=0
  do line over a
    if line='PROBE_RESULT 11 12' then found=1
  end
  ok=ok & found & readFirst(root'/fabric/result')='38'
  s=.stream~new(root'/Node3/log'); a=s~arrayin; s~close
  n3=a~makeString('L','0a'x)
  s=.stream~new(root'/Node2/log'); a=s~arrayin; s~close
  n2=a~makeString('L','0a'x)
  ok=ok & pos('PROMOTED',n3)>0 & pos('COMPUTED P1 round=1',n3)>pos('PROMOTED',n3)
  ok=ok & pos('COMPUTED P2 round=1',n2)>0
  ok=ok & readFirst(root'/fabric/task.P1.1.1')='Node3 1'
end
say 'QUALIFICATION' word('FAIL PASS', ok+1)
call cleanup pids,root
exit 1-ok
failed:
  say 'HARNESS_FAILURE' condition('O')~message
  call cleanup pids,root
  exit 2
waitFile: procedure
  use strict arg path,seconds
  t0=time('E')
  do while time('E')-t0<seconds
    if SysFileExists(path) then return 1
    call SysSleep .02
  end
  return 0
cleanup: procedure
  use strict arg pids,root
  if \SysFileExists(root'/fabric/stop') then do
    call lineout root'/fabric/stop','STOP'
    call lineout root'/fabric/stop'
  end
  call SysSleep .3
  do pid over pids
    if datatype(pid,'W') then address system 'kill -TERM' pid '2>/dev/null'
  end
  return
readFirst: procedure
  use strict arg path
  s=.stream~new(path)
  s~open('READ')
  l=s~linein
  s~close
  return l
