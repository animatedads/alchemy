/* Actual native XTP dev38 admission witness, no Storage bytes from a real host.
 * Architecture Tom Dyer; ChatGPT. Commissioned synthetic key pairs; no LDAP
 * authority claim. Uses the exact shared StorageZoneBook, not a second zone engine.
 */
numeric digits 30
parse arg mode root
broker=.RuntimeImplementationBroker~new
installed=.CryptoForeignRuntimeInstaller~install(,broker)
ignore=.CryptoHash~hashString('native XTP storage admission','SHA512')
call check broker~lastEvidence~providerId=='foreign.openssl.crypto','native Crypto'
service='storage.range.read'
uk='service:storage.range.read/client:MIJOB'; us='service:storage.range.read/client:USPROBE'
ukKey='0000000000000001'; usKey='0000000000000002'
if mode=='keys' then do
  now=.DateTime~new~ticks*1000
  s=.stream~new('/dev/urandom'); s~open('read binary'); a=s~charin(,32); b=s~charin(,32); s~close
  call check a~length==32 & b~length==32 & a\==b,'independent fixture keys'
  a=service ukKey 'encrypt aes256gcm' a~c2x~lower uk now-60000 now+600000 'active'
  b=service usKey 'encrypt aes256gcm' b~c2x~lower us now-60000 now+600000 'active'
  call put root'/uk.keys',a; call put root'/us.keys',b
  call lineout root'/server.keys',a; call lineout root'/server.keys',b; call lineout root'/server.keys'
  exit 0
end
canary='SYNTHETIC-GB-STORAGE-WITNESS'
if mode=='server' then do
  keys=loadKeys(root'/server.keys',2)
  policy=.StorageXtpPeerPolicy~new(service,'file'); policy~bind(uk,ukKey,'MIJOB'); policy~bind(us,usKey,'USPROBE'); policy~seal
  book=.StorageZoneBook~new
  digest=.CryptoHash~hashString(canary,'SHA256')~lower
  ref=.StorageRef~new('fixture:protected-read','sha256:'||digest)
  book~putPolicy(.StorageZonePolicy~new(ref~objectId,ref~digest,'GB','synthetic-fixture'))
  expiry=.DateTime~new~ticks+600
  do pair over .array~of('NODE:MIJOB GB','NODE:USPROBE US','NODE:ED209F GB','PROVIDER:ED209F GB','ROUTE:ED209F GB')
    parse var pair name country; book~putEndpoint(.StorageZoneEndpoint~new(name,country,'synthetic-fixture',expiry))
  end
  listener=.XtpSessionListener~new('ED209F',service,.true)
  call put root'/ready','READY'
  do i=1 to 3
    session=listener~accept(15000); call check session\==.nil,'native protected session accepted' i
    context=.StorageXtpBoundContext~new(session,policy)
    peer=context~authenticatedPeerId
    expected='MIJOB'; if i==1 then expected='USPROBE'
    call check peer==expected & context~serviceAdmitted,'native peer binding' expected
    request=readBounded(session,256,5000)
    call check request=='READ MIJOB','caller claims MIJOB independently of authenticated peer'
    route=.array~of('NODE:'||peer,'NODE:ED209F','PROVIDER:ED209F','ROUTE:ED209F')
    if i==1 then do
      call check book~check(ref,route)~code=='ZONE_FORBIDDEN','actual zone book denies encrypted US peer'
      call writeBounded session,'DENIED'; call finish session
    end
    else do
      call check book~check(ref,route)~allowed,'actual GB route admitted'
      if i==3 then do
        ignore=xtpNativeKeyClearSource('file')
        call check context~authenticatedPeerId=='' & \context~serviceAdmitted,'native revocation denies existing session before release'
        ignore=session~abort
      end
      else do
        call check context~authenticatedPeerId==peer & book~check(ref,route)~allowed,'live identity and zone rechecked before release'
        call writeBounded session,canary; call finish session
      end
    end
  end
  ignore=listener~close
  say 'PASS native XTP server: GB release, US refusal, revocation before release'
  exit 0
end
if mode\=='client' then exit 2
keys=loadKeys(root'/us.keys',1)
call check refusedOpen(uk),'client without UK key cannot impersonate UK'
s=openBound(us,usKey)
call writeBounded s,'READ MIJOB'
call check readBounded(s,256,5000)=='DENIED','encrypted US client receives denial only'; call finish s
keys=loadKeys(root'/uk.keys',1)
s=openBound(uk,ukKey)
call writeBounded s,'READ MIJOB'
call check readBounded(s,256,5000)==canary,'encrypted UK client receives fixture bytes'; call finish s
s=openBound(uk,ukKey)
call writeBounded s,'READ MIJOB'
call check noPayload(s),'revoked existing session releases no payload'
ignore=s~abort
ignore=xtpNativeKeyClearSource('file')
e=.XtpSession~serviceEvidence('ED209F',service,uk,'encrypt','session')
call check e['OPENABLE']=='0' & e['PROTECTION']=='encrypt','no clear fallback after key removal'
call check refusedOpen(uk),'native open refused without active key'
say 'PASS native XTP client: scoped keys and no downgrade'
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do; say 'FAIL' label; exit 1; end
  say 'PASS' label
  return
put: procedure
  use strict arg path,line
  call lineout path,line; call lineout path
  return
loadKeys: procedure expose service
  use strict arg path,count
  k=.XtpServiceKeys~new(.array~of(.XtpFileKeySource~new(path)))
  ignore=k~require(service,'encrypt'); e=k~refresh
  call check e['SOURCE']=='file' & e['COUNT']==count & k~protectionOf(service)=='encrypt','fixture key source and encrypt profile'
  return k
openBound: procedure expose service
  numeric digits 30
  use strict arg principal,kid
  r=.XtpSession~serviceEvidence('ED209F',service,principal,'encrypt','session')
  call check r['OPENABLE']=='1' & r['KEYID']==kid & r['KEYPRINCIPAL']==principal,'native route evidence'
  s=.XtpSession~open('ED209F',service,3000,'encrypt',principal)
  p=.StorageXtpPeerPolicy~new(service,'file'); p~bind(principal,kid,'ED209F'); p~seal
  e=s~evidence; n=.DateTime~new; now=n~ticks*1000+n~microseconds%1000
  call check p~peerFor(e,'opener',now)=='ED209F' & e['PEER']==r['DESTINATION'],'native session matches admitted route and commissioned peer'
  return s
refusedOpen: procedure expose service
  use strict arg principal
  signal on syntax name denied
  s=.XtpSession~open('ED209F',service,1200,'encrypt',principal)
  ignore=s~abort
  return .false
denied:
  return .true
readBounded: procedure
  numeric digits 30
  use strict arg s,limit,timeout
  out=''; n=.DateTime~new; deadline=n~ticks*1000+n~microseconds%1000+timeout
  do forever
    n=.DateTime~new; remaining=deadline-(n~ticks*1000+n~microseconds%1000)
    if remaining<1 | out~length>=limit then raise syntax 88.900 array('XTP_STORAGE_MESSAGE_LIMIT')
    chunk=s~read(limit-out~length,remaining); flag=s~lastFlag
    if flag=='END' | flag=='TIMEOUT' then raise syntax 88.900 array('XTP_STORAGE_INCOMPLETE_MESSAGE')
    out=out||chunk
    if flag=='EOM' then return out
  end
writeBounded: procedure
  use strict arg s,data
  call check data~length>0 & data~length<=256,'bounded frame size'
  call check s~write(data,.true,5000)==data~length,'bounded native write'
  return
finish: procedure
  use strict arg s
  ignore=s~shutdown
  call check s~close(5000),'native close'
  return
noPayload: procedure
  use strict arg s
  signal on syntax name denied
  chunk=s~read(256,3000)
  return chunk=='' & (s~lastFlag=='END' | s~lastFlag=='TIMEOUT')
denied:
  return .true
::requires 'StorageXtpBoundContext.cls'
::requires 'StorageZoning.cls'
::requires 'StorageFabric.cls'
::requires 'XtpServiceKeys.cls'
::requires 'CryptoForeignRuntimeProvider.cls'
::requires 'RuntimeImplementationReference.cls'
