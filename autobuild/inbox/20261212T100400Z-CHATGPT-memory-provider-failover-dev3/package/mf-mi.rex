/* Architecture: Tom Dyer. Trusted test bootstrap of actual emulated MI processes.
   Same GridQf/GridProxy boot contract as dev17 bin/mi-process.rex. */
parse arg name mu loc inc dir muPort .
dir=dir~strip('B',"'")
numeric digits 30
signal on syntax name failed
if loc~upper~left(2)\=='UK' then raise syntax 88.900 array('unexpected test zone')
if gridInstallCrypto()\=='foreign.openssl.crypto' then raise syntax 88.900 array('Foreign Runtime crypto required')
ignore=gridSerializeResolver()
qf=.GridQf~new(name,dir,value('GRID_PSK',,'ENVIRONMENT')); qf~site=loc
port=qf~listen(.array~of(mu)); if port<1 then raise syntax 88.900 array('MI listener failed')
pf=dir||'/'||name||'.'||inc||'.port'; call lineout pf||'.tmp',port; call lineout pf||'.tmp'
if SysFileMove(pf||'.tmp',pf)\==0 then raise syntax 88.900 array('MI port publication failed')
proxy=.GridProxy~new(name,mu,qf,muPort,'foreign.openssl.crypto',value('GRID_SEAL',,'ENVIRONMENT'))
proxy~beater
ctl=.MFTestControl~new(proxy,name)
keys=.XtpServiceKeys~new(.array~of(.XtpFileKeySource~new(value('MF_KEYS',,'ENVIRONMENT'))))
e=keys~refresh
if e['SOURCE']\=='file' | e['COUNT']\==2 then raise syntax 88.900 array('test keys not loaded')
pid=SysGetpid()
if name=='MI-JOB' then do
  ctl~notice('JOB_READY',pid inc)
  cut=ctl~wait('START')
  adapter=.MFTestReader~new(ctl,cut)
  sm=.MiSecurityManager~new(ctl,'ProviderJob','MF-CONSUMER',dir||'/units/'||name||'/root.'||inc)
  ignore=.ProviderJob~method('RUN')~setSecurityManager(sm)
  resultValue=.ProviderJob~new~run(adapter)
  ctl~notice('JOB_DONE',pid inc resultValue adapter~counts)
  ignore=ctl~wait('STOP')
  exit 0
end
if name\=='MI-MF-LIVE' & name\=='MI-MF-BACKUP' then raise syntax 88.900 array('unknown MI role')
epoch=1; if name=='MI-MF-BACKUP' then epoch=2
resident=.ReplicaBag~new(name,mu,dir||'/'||name||'.bag',epoch)
if epoch==1 then do
  resident~seed
  if \resident~verify then raise syntax 88.900 array('live native seed failed')
end
else do
  /* No seed or file reopen on backup. The only source of these bytes is live XTP. */
  s=retryOpen('MI-MF-LIVE','memory.block.replica')
  .MFTestWire~write(s,'REPL DATA 1')
  if .MFTestWire~read(s,256)\=='SNAPSHOT DATA 1 32' then raise syntax 88.900 array('bad snapshot header')
  do p=1 to 32
    bytes=.MFTestWire~read(s,65536)
    if bytes\==copies(d2c(p),65536) then raise syntax 88.900 array('replica corruption')
    resident~put(p,bytes)
  end
  ignore=s~close(5000)
  if \resident~verify then raise syntax 88.900 array('backup native replica incomplete')
  ignore=resident~spare
end
listener=.XtpSessionListener~new(name,'memory.block.read,memory.block.replica',.true)
active=(epoch==1)
ctl~notice('MF_READY',pid inc epoch resident~allocated)
reads=0
/* Before promotion the spare will not accept application read requests. */
do forever
  m=ctl~poll
  if m\==.nil then do
    if m['from']\=='SUP' then raise syntax 88.900 array('unexpected provider control sender')
    select
      when m['type']=='PING' then ctl~notice('PONG',m['details'])
      when m['type']=='PROMOTE' then do
        if active | epoch\==2 | m['details']\=='2' then raise syntax 88.900 array('invalid promotion')
        if \resident~verify then raise syntax 88.900 array('replica verification failed at promotion')
        if \resident~activate then raise syntax 88.900 array('native replica promotion refused')
        active=.true
        ctl~notice('MF_PROMOTED',pid inc epoch resident~allocated)
      end
      when m['type']=='STOP' then do
        ignore=listener~close
        if \resident~close then raise syntax 88.900 array('native close failed')
        ctl~notice('MF_RELEASED',pid reads 0)
        exit 0
      end
      otherwise raise syntax 88.900 array('unknown provider control' m['type'])
    end
  end
  s=listener~accept(100)
  if s==.nil then iterate
  service=s~evidence['SERVICE']
  if \.MFTestWire~protected(s,service) then do; ignore=s~abort; iterate; end
  request=.MFTestWire~read(s,256)
  if service=='memory.block.replica' & active & epoch==1 & request=='REPL DATA 1' then do
    .MFTestWire~write(s,'SNAPSHOT DATA 1 32')
    do p=1 to 32; .MFTestWire~write(s,resident~readPage(p)); end
    ctl~notice('REPL_SENT',pid 32 2097152)
  end
  else if service=='memory.block.read' & active then do
    parse var request verb block gen p extra
    if verb=='READ' & block=='DATA' & gen==epoch & extra=='' & datatype(p,'W') then do
      if p>=1 & p<=32 then do
        bytes=resident~readPage(p)
        .MFTestWire~write(s,'PAGE DATA' epoch p name)
        .MFTestWire~write(s,bytes)
        reads+=1
      end
      else .MFTestWire~write(s,'DENIED')
    end
    else .MFTestWire~write(s,'DENIED')
  end
  else .MFTestWire~write(s,'DENIED')
  ignore=s~close(5000)
end
failed:
  say 'FAIL MI' name condition('O')['ADDITIONAL']~makeString
  if symbol('ctl')=='VAR' then ctl~notice('MI_ERROR',condition('O')['ADDITIONAL']~makeString)
  exit 1
retryOpen: procedure
  use strict arg peer,service
  do 30
    s=tryOpen(peer,service)
    if s\==.nil then return s
    call SysSleep 0.2
  end
  raise syntax 88.900 array('MF service unavailable' peer)
tryOpen: procedure
  use strict arg peer,service
  signal on syntax name unavailable
  return .MFTestWire~open(peer,service)
unavailable:
  return .nil
::requires 'GridEmulator.cls'
::requires 'ReplicaBag.cls'
::requires 'mf_protocol.cls'
::requires 'ProviderJob.cls'
::requires 'XtpServiceKeys.cls'
::requires 'rxunixsys' LIBRARY

/* The job sees readPage(block,page). All test choreography and named-service rebind are in this trusted adapter. */
::class MFTestReader
::method init
  expose ctl first second cut
  use strict arg ctl,cut
  if \datatype(cut,'W') | cut<1 | cut>31 then raise syntax 88.900 array('invalid cut')
  cut=cut+0; first=0; second=0
::method counts
  expose first second
  return first second
::method readPage
  expose ctl first second cut
  use strict arg block,p
  if block\=='DATA' then raise syntax 88.900 array('unknown logical block')
  if p==cut+1 then do
    /* Test barrier: the job remains in this process, suspended inside its memory client only. */
    ctl~notice('READ_BARRIER',cut)
    ignore=ctl~wait('KILLED')
    if self~tryDead then raise syntax 88.900 array('dead provider still reachable')
    ctl~notice('DEAD_PATH_REFUSED','1')
    ignore=ctl~wait('RESUME')
  end
  want=1; if p>cut then want=2
  do 300
    ignore=ctl~poll
    peer=ctl~resolve; epoch=ctl~epoch
    if epoch==want & peer\=='MEMORY.BLOCK.READ' then leave
    call SysSleep 0.1
  end
  if epoch\==want then raise syntax 88.900 array('new owner binding not observed')
  if p==cut+1 then do
    stale=.MFTestWire~open(peer,'memory.block.read')
    .MFTestWire~write(stale,'READ DATA 1' p)
    if .MFTestWire~read(stale,256)\=='DENIED' then raise syntax 88.900 array('stale generation served')
    ignore=stale~close(5000)
    ctl~notice('STALE_DENIED','1')
  end
  s=.MFTestWire~open(peer,'memory.block.read')
  .MFTestWire~write(s,'READ' block epoch p)
  head=.MFTestWire~read(s,256)
  if head\==('PAGE DATA' epoch p peer) then raise syntax 88.900 array('bad page generation or owner' head)
  bytes=.MFTestWire~read(s,65536)
  ignore=s~close(5000)
  if epoch==1 then first+=1; else second+=1
  return bytes
::method tryDead private
  expose ctl
  signal on syntax name refused
  /* Explicit negative control against the previously live route; no data returned. */
  s=.MFTestWire~open('MI-MF-LIVE','memory.block.read')
  ignore=s~abort
  return .true
refused:
  return .false
