/* Architecture: Tom Dyer. Test supervisor using the accepted emulator's public process-mode API. */
parse arg work script rexx
numeric digits 30
signal on syntax name failed
cut=value('MF_KILL_AFTER',,'ENVIRONMENT'); if cut=='' then cut=5
if \datatype(cut,'W') | cut<1 | cut>31 then raise syntax 88.900 array('invalid MF_KILL_AFTER')
cut=cut+0
say 'MF_TEST_CUT' cut
if gridInstallCrypto()\=='foreign.openssl.crypto' then raise syntax 88.900 array('Foreign Runtime crypto required')
grid=.Grid~new(work||'/events.log','foreign.openssl.crypto',0)
grid~processMode(work,rexx,script,.false,512)
grid~addMu('MU-LON','uk-london'); grid~addMu('MU-EDI','uk-edinburgh'); grid~addMu('MU-JOB','uk-manchester')
mis=.array~of(grid~addMi('MI-MF-LIVE','MU-LON'),grid~addMi('MI-MF-BACKUP','MU-EDI'),grid~addMi('MI-JOB','MU-JOB'))
grid~addClient('SUP','MU-JOB')
grid~link('MU-LON','MU-EDI'); grid~link('MU-LON','MU-JOB'); grid~link('MU-EDI','MU-JOB')
grid~ticker
 do mi over mis; mi~start; end
ready=.directory~new; replicaSent=.false
 do 4
   m=nextEvent(120)
   select
     when m['type']=='MF_READY' then ready[m['from']]=m['details']
     when m['type']=='JOB_READY' then ready[m['from']]=m['details']
     when m['type']=='REPL_SENT' then do; replicaSent=(m['from']=='MI-MF-LIVE' & word(m['details'],2)==32 & word(m['details'],3)==2097152); end
     otherwise raise syntax 88.900 array('unexpected startup event' m['type'])
   end
 end
call must ready~items==3 & replicaSent,'live snapshot delivered and independent native replica ready'
parse value ready['MI-MF-LIVE'] with livePid liveInc liveEpoch liveBytes
parse value ready['MI-MF-BACKUP'] with backupPid backupInc backupEpoch backupBytes
parse value ready['MI-JOB'] with jobPid jobInc
call must livePid\==backupPid & livePid\==jobPid & backupPid\==jobPid,'three separate OS processes'
call must liveEpoch==1 & backupEpoch==2 & liveBytes==2097152 & backupBytes==2097152,'provider epochs and actual native capacities'
reg=.MemoryFabricRegistry~new('MF-FAILOVER')
a=.MemoryFabricProvider~new('MI-MF-LIVE','MI','MU-LON','MI-MF-LIVE','UK','LON','memory.block.read',2097152,2097152,'ACTIVE','ACCEPTING',1,1,'pid-'livePid)
b=.MemoryFabricProvider~new('MI-MF-BACKUP','MI','MU-EDI','MI-MF-BACKUP','UK','EDI','memory.block.read',2097152,2097152,'SPARE','RESERVED',2,1,'pid-'backupPid)
call must reg~registerProvider(a) & reg~registerProvider(b),'register actual provider pair'
call must reg~publishBlock(.MemoryFabricBlockRef~new('DATA',1,'MI-MF-LIVE',0,2097152,'REPLICATED','MI-MF-BACKUP',1)),'publish generation 1'
grid~publish('MEMORY.BLOCK.READ','MI-MF-LIVE',1)
call send 'MI-JOB','START',cut
m=nextEvent(120); call must m['type']=='READ_BARRIER' & m['from']=='MI-JOB' & m['details']==cut,'job reached planned cut on original MF'
call must grid~command('scenario','KILL MI-MF-LIVE')=='OK KILL MI-MF-LIVE','emulator killed live MF only'
/* Grid dev2 KILL sends SIGKILL; independently check that the original process is absent or zombie. */
 do 100
   if dead(livePid) then leave
   call SysSleep 0.05
 end
call must dead(livePid) & \dead(jobPid) & \dead(backupPid),'live PID dead, same job and backup PIDs alive'
call must reg~transitionProvider('MI-MF-LIVE',1,'OFFLINE','CLOSED')\==.nil,'registry fences failed provider'
call must reg~resolveBlock('DATA',1)==.nil,'old logical generation inaccessible'
call send 'MI-JOB','KILLED',''
m=nextEvent(60); call must m['type']=='DEAD_PATH_REFUSED' & m['from']=='MI-JOB','actual old XTP route unavailable'
call send 'MI-MF-BACKUP','PROMOTE','2'
m=nextEvent(60); call must m['type']=='MF_PROMOTED' & m['from']=='MI-MF-BACKUP' & m['details']==(backupPid backupInc 2 2097152),'verified resident spare promoted without recreating data'
call must reg~transitionProvider('MI-MF-BACKUP',2,'ACTIVE','ACCEPTING')\==.nil,'activate backup registry provider'
call must reg~publishBlock(.MemoryFabricBlockRef~new('DATA',2,'MI-MF-BACKUP',0,2097152,'REPLICATED','',2)),'publish same logical block at generation 2'
call must reg~resolveBlock('DATA',2)~providerId=='MI-MF-BACKUP' & reg~resolveBlock('DATA',1)==.nil,'new owner resolves and old generation stays fenced'
grid~publish('MEMORY.BLOCK.READ','MI-MF-BACKUP',2)
call send 'MI-JOB','RESUME',''
m=nextEvent(120); call must m['type']=='STALE_DENIED' & m['from']=='MI-JOB','promoted native service refuses old generation'
m=nextEvent(120); call must m['type']=='JOB_DONE' & m['from']=='MI-JOB','same MI completed job'
call must m['details']==(jobPid jobInc 32 2097152 34603008 cut (32-cut)),'same PID/incarnation, exact reduction and planned live/backup reads'
say 'MF_JOB_DONE' m['details']
call send 'MI-MF-BACKUP','STOP',''
m=nextEvent(60); call must m['type']=='MF_RELEASED' & m['from']=='MI-MF-BACKUP' & m['details']==(backupPid (32-cut) 0),'backup released to zero, exact actual served reads'
call send 'MI-JOB','STOP',''
call SysSleep 0.2
grid~stop
say 'PASS actual emulator MF provider failover; job MI never killed or restarted'
exit 0
failed:
  say 'FAIL supervisor' condition('O')['ADDITIONAL']~makeString
  if symbol('grid')=='VAR' then grid~stop
  exit 1
must: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array(label)
  say 'PASS' label
  return
nextEvent: procedure expose grid
  use strict arg seconds
  numeric digits 30
  deadline=.DateTime~new~ticks+seconds
  do while .DateTime~new~ticks<deadline
    m=grid~recv('SUP')
    if m\==.nil then do
      if m['type']=='MI_ERROR' then raise syntax 88.900 array('child failure' m['from'] m['details'])
      return m
    end
    call SysSleep 0.05
  end
  raise syntax 88.900 array('control timeout')
send: procedure expose grid
  use strict arg target,kind,details
  m=.directory~new; m['type']=kind; m['details']=details; m['label']='UK-RESIDENT'
  if \grid~send('SUP',target,m) then raise syntax 88.900 array('control send failed' target kind)
  return
dead: procedure
  use strict arg pid
  if \datatype(pid,'W') | pid<2 then raise syntax 88.900 array('invalid test PID')
  f='/proc/'||pid||'/stat'
  if \SysFileExists(f) then return .true
  signal on syntax name gone
  s=linein(f); call stream f,'c','close'
  state=word(substr(s,lastpos(')',s)+1),1)
  return state=='Z' | state=='X'
gone:
  return \SysFileExists(f)
::requires 'GridEmulator.cls'
::requires 'MemoryFabric.cls'
