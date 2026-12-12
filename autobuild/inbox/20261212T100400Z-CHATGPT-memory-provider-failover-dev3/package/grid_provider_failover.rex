/* Architecture: Tom Dyer. Test supervisor using the accepted emulator's public process-mode API. */
parse arg work script rexx
numeric digits 30
signal on syntax name failed
cut=value('MF_KILL_AFTER',,'ENVIRONMENT'); if cut=='' then cut=5
if \datatype(cut,'W') | cut<1 | cut>31 then raise syntax 88.900 array('invalid MF_KILL_AFTER')
cut=cut+0
say 'MF_TEST_CUT' cut
if gridInstallCrypto()\=='foreign.openssl.crypto' then raise syntax 88.900 array('Foreign Runtime crypto required')
ignore=gridSerializeResolver()
grid=.Grid~new(work||'/events.log','foreign.openssl.crypto',0)
grid~useClock('REAL',4242)
grid~processMode(work,rexx,script,.false,512)
grid~addMu('MU-LON','uk-london'); grid~addMu('MU-EDI','uk-edinburgh'); grid~addMu('MU-JOB','uk-manchester')
mis=.array~of(grid~addMi('MI-MF-LIVE','MU-LON'),grid~addMi('MI-MF-BACKUP','MU-EDI'),grid~addMi('MI-JOB','MU-JOB'))
grid~addClient('SUP','MU-JOB')
grid~addMu('MU-A-US','us-atlanta'); grid~addMu('MU-B-BRI','uk-bristol'); grid~addMu('MU-C-CAR','uk-cardiff')
grid~addMu('MU-LON-AUX','uk-london')
do relay over .array~of('MU-A-US','MU-B-BRI','MU-C-CAR')
  do endpoint over .array~of('MU-LON','MU-EDI','MU-JOB'); grid~link(relay,endpoint); end
end
grid~link('MU-LON-AUX','MU-B-BRI')
call must grid~route('MU-JOB','MU-LON','ANY')[2]=='MU-A-US','US route is preferred without residency'
call must grid~route('MU-JOB','MU-LON','UK-RESIDENT')[2]=='MU-B-BRI','UK route initially goes through Bristol'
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
call must grid~publish('SVC.MEMORY.BLOCK.READ','MI-MF-LIVE',1,'MI-MF-LIVE'),'publish live service in owner MU table'
call awaitBinding 'MI-MF-LIVE',1
call send 'MI-JOB','START',cut
m=nextEvent(120); call must m['type']=='READ_BARRIER' & m['from']=='MI-JOB' & m['details']==cut,'job reached planned cut on original MF'
/* Consumer paused in its trusted adapter, no native page request during route fault. */
call ping 'before-relay-loss'
call must relayCount('MU-B-BRI')>0,'Bristol actually carried restricted control frames'
call must grid~command('scenario','KILL SITE uk-bristol')=='OK KILL SITE uk-bristol','bulldozer destroys active UK relay'
call must grid~muDead('MU-B-BRI'),'Bristol MU is dead'
call must grid~route('MU-JOB','MU-LON','UK-RESIDENT')[2]=='MU-C-CAR','lawful route changed to Cardiff'
call ping 'after-relay-loss'
call must relayCount('MU-C-CAR')>0,'Cardiff actually carried restricted control frames'
call must grid~command('scenario','CUT MU-JOB MU-C-CAR')=='OK CUT MU-JOB MU-C-CAR','cut last lawful client route'
call must grid~route('MU-JOB','MU-LON','UK-RESIDENT')==.nil,'no UK route remains'
call must grid~route('MU-JOB','MU-LON','ANY')[2]=='MU-A-US','US route physically remains in model'
probe=.directory~new; probe['type']='PING'; probe['details']='must-never-arrive'; probe['label']='UK-RESIDENT'
call must \grid~send('SUP','SVC.MEMORY.BLOCK.READ',probe),'actual grid send refuses restricted control when only US route exists'
call must \dead(jobPid) & \dead(livePid) & \dead(backupPid),'all three processes survive network fault'
call must grid~command('scenario','HEAL MU-JOB MU-C-CAR')=='OK HEAL MU-JOB MU-C-CAR','restore lawful route'
call ping 'after-route-heal'
call must grid~command('scenario','KILL SITE uk-london')=='OK KILL SITE uk-london','whole live provider site destroyed'
call must grid~muDead('MU-LON') & grid~muDead('MU-LON-AUX'),'both London MUs destroyed'
/* Process-mode KILL SITE sends SIGKILL; independently verify the original PID is dead. */
 do 100
   if dead(livePid) then leave
   call SysSleep 0.05
 end
call must dead(livePid) & \dead(jobPid) & \dead(backupPid),'live PID dead, same job and backup PIDs alive'
/* The native test bag lives in private host staging, outside the emulator's storage catalogue.
   Remove that test-owned file after process death; no recovery may reopen it. */
oldBag=work||'/MI-MF-LIVE.bag'
call must SysFileExists(oldBag),'live test bag existed'
call must SysFileDelete(oldBag)==0,'destroy live native bag backing file'
call must \SysFileExists(oldBag),'live bag no longer exists'
call must reg~transitionProvider('MI-MF-LIVE',1,'OFFLINE','CLOSED')\==.nil,'registry fences failed provider'
call must reg~resolveBlock('DATA',1)==.nil,'old logical generation inaccessible'
call send 'MI-JOB','KILLED',''
m=nextEvent(60); call must m['type']=='DEAD_PATH_REFUSED' & m['from']=='MI-JOB','actual old XTP route unavailable'
call send 'MI-MF-BACKUP','PROMOTE','2'
m=nextEvent(60); call must m['type']=='MF_PROMOTED' & m['from']=='MI-MF-BACKUP' & m['details']==(backupPid backupInc 2 2097152),'verified resident spare promoted without recreating data'
call must reg~transitionProvider('MI-MF-BACKUP',2,'ACTIVE','ACCEPTING')\==.nil,'activate backup registry provider'
call must reg~publishBlock(.MemoryFabricBlockRef~new('DATA',2,'MI-MF-BACKUP',0,2097152,'REPLICATED','',2)),'publish same logical block at generation 2'
call must reg~resolveBlock('DATA',2)~providerId=='MI-MF-BACKUP' & reg~resolveBlock('DATA',1)==.nil,'new owner resolves and old generation stays fenced'
call must grid~publish('SVC.MEMORY.BLOCK.READ','MI-MF-BACKUP',2,'MI-MF-BACKUP'),'publish promoted owner at epoch two'
call awaitBinding 'MI-MF-BACKUP',2
call must \grid~publish('SVC.MEMORY.BLOCK.READ','MI-MF-LIVE',1,'SUP'),'stale service publication rejected at consumer MU'
call ping 'after-provider-site-loss'
call send 'MI-JOB','RESUME',''
m=nextEvent(120); call must m['type']=='STALE_DENIED' & m['from']=='MI-JOB','promoted native service refuses old generation'
m=nextEvent(120); call must m['type']=='JOB_DONE' & m['from']=='MI-JOB','same MI completed job'
call must m['details']==(jobPid jobInc 32 2097152 34603008 cut (32-cut)),'same PID/incarnation, exact reduction and planned live/backup reads'
say 'MF_JOB_DONE' m['details']
call send 'MI-MF-BACKUP','STOP',''
m=nextEvent(60); call must m['type']=='MF_RELEASED' & m['from']=='MI-MF-BACKUP' & m['details']==(backupPid (32-cut) 0),'backup released to zero, exact actual served reads'
call send 'MI-JOB','STOP',''
call must relayCount('MU-A-US')==0,'zero UK-labelled control frames relayed through US MU'
say 'MF_RELAY_CONTROL_COUNTS' relayCount('MU-B-BRI') relayCount('MU-C-CAR') relayCount('MU-A-US')
call must grid~resolve('SVC.MEMORY.BLOCK.READ','SUP')=='MI-MF-BACKUP','consumer table names surviving provider'
call must \SysFileExists(oldBag),'destroyed live bag never reopened'
call SysSleep 0.2
grid~stop
say 'PASS MF site and control-relay failure; same job process; direct encrypted XTP payload'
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
awaitBinding: procedure expose grid
  use strict arg peer,epoch
  do 200
    if grid~resolve('SVC.MEMORY.BLOCK.READ','SUP')==peer & grid~liveEpoch('SVC.MEMORY.BLOCK.READ','SUP')==epoch then return
    call SysSleep 0.05
  end
  raise syntax 88.900 array('consumer MU table did not converge' peer epoch)
ping: procedure expose grid
  use strict arg tag
  call send 'SVC.MEMORY.BLOCK.READ','PING',tag
  m=nextEvent(30)
  call must m['type']=='PONG' & m['details']==tag,'actual named control round trip' tag
  return
relayCount: procedure expose grid
  use strict arg mu
  r=grid~relayed
  if \r~hasIndex(mu) then return 0
  if \r[mu]~hasIndex('UK-RESIDENT') then return 0
  return r[mu]['UK-RESIDENT']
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
