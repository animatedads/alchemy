/* Architecture: Tom Dyer. Test-only adapters for native XTP sessions and the existing grid control plane. */
::requires 'XtpSession.cls'
::class MFTestWire public
::method read class
  use strict arg s,limit
  out=''
  do forever
    if out~length>=limit then raise syntax 88.900 array('MF message exceeds limit')
    chunk=s~read(limit-out~length,5000)
    f=s~lastFlag
    if f=='END' | f=='TIMEOUT' then raise syntax 88.900 array('MF incomplete message')
    out=out||chunk
    if f=='EOM' then return out
  end
::method write class
  use strict arg s,data
  if s~write(data,.true,10000)\==data~length then raise syntax 88.900 array('MF short XTP write')
::method protected class
  use strict arg s,service
  e=s~evidence
  kid='0000000000aa0001'; if service=='memory.block.replica' then kid='0000000000aa0002'
  return e['BOUND']=='session' & e['OPEN']=='1' & e['PROTECTION']=='encrypt' & e['SERVICE']==service & e['KEYID']==kid
::method open class
  use strict arg peer,service
  s=.XtpSession~open(peer,service,2000,'encrypt')
  if \self~protected(s,service) then do; ignore=s~abort; raise syntax 88.900 array('MF protection not bound'); end
  return s
::class MFTestControl public
::method init
  expose proxy name
  use strict arg proxy,name
::method notice
  expose proxy name
  use strict arg kind,details=''
  m=.directory~new; m['type']=kind; m['details']=details; m['label']='UK-RESIDENT'
  if \proxy~send(name,'SUP',m) then raise syntax 88.900 array('MF control delivery failed' kind)
::method poll
  expose proxy name
  return proxy~recv(name)
::method wait
  expose proxy name
  use strict arg kind,seconds=90
  numeric digits 30
  deadline=.DateTime~new~ticks+seconds
  do while .DateTime~new~ticks<deadline
    m=proxy~recv(name)
    if m\==.nil then do
      if m['type']==kind & m['from']=='SUP' then return m['details']
      raise syntax 88.900 array('unexpected control' m['type'])
    end
    call SysSleep 0.05
  end
  raise syntax 88.900 array('MF control timeout' kind)
::method resolve
  expose proxy
  return proxy~resolve('SVC.MEMORY.BLOCK.READ')
::method epoch
  expose proxy
  return proxy~liveEpoch('SVC.MEMORY.BLOCK.READ')
::method log
  expose proxy name
  use strict arg msg
  proxy~say(name,'UK',msg)
