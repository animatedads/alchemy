/* Policy-only test. Evidence directories are explicit synthetic fixtures,
 * not native authentication evidence. Crypto is installed as estate standard. */
numeric digits 30
broker=.RuntimeImplementationBroker~new
installed=.CryptoForeignRuntimeInstaller~install(,broker)
ignore=.CryptoHash~hashString('storage XTP peer policy probe','SHA512')
call check broker~lastEvidence\==.nil,'crypto broker evidence'
call check broker~lastEvidence~providerId=='foreign.openssl.crypto','native crypto required'
now=1800000000000
p=.StorageXtpPeerPolicy~new('storage.range.read')
p~bind('service:storage.range.read/client:MIJOB','0000000000000001','MIJOB')
p~bind('service:storage.range.read/client:USPROBE','0000000000000002','USPROBE')
e=.directory~new
do pair over .array~of('SCHEMA xtp.protection.evidence/1','BOUND session','ROLE acceptor','SERVICE storage.range.read','OPEN 1','PROTECTION encrypt','PROFILE encrypt','KEYSTATE active','KEYSOURCE ldap','SUITE aes256gcm','KEYSUITE aes256gcm','KEYID 0000000000000001','KEYPRINCIPAL service:storage.range.read/client:MIJOB')
  parse var pair k v; e[k]=v
end
e['KEYNOTBEFOREMS']=now-10000; e['KEYNOTAFTERMS']=now+10000; e['ATMS']=now
call check p~peerFor(e,'acceptor',now)==.nil,'unsealed configuration denied'
p~seal
call check p~peerFor(e,'acceptor',now)=='MIJOB','commissioned principal and key resolve exact peer'
call check p~peerFor(e,'opener',now)==.nil,'wrong session role denied'
call check p~peerFor(e,'acceptor',now+10000)==.nil,'expires at exact deadline'
call check p~peerFor(e,'acceptor',now-10001)==.nil,'future key denied'
do change over .array~of('SCHEMA wrong','BOUND route','OPEN 0','SERVICE memory.block.read','PROTECTION none','PROTECTION authenticate','PROFILE none','KEYSTATE retiring','KEYSTATE absent','KEYSTATE replaced','KEYSTATE expired','KEYSTATE notyet','KEYSOURCE file','KEYSOURCE api','KEYID 0000000000000009','KEYPRINCIPAL -','KEYPRINCIPAL service:storage.range.read/client:USPROBE','SUITE none','KEYSUITE chacha20poly1305','KEYNOTAFTERMS 0','KEYNOTBEFOREMS 0','KEYNOTAFTERMS -','ATMS 1800000000001','ATMS 1799999998999')
  parse var change k v; b=e~copy; b[k]=v
  call check p~peerFor(b,'acceptor',now)==.nil,'deny' change
end
b=e~copy; b['KEYID']='0000000000000002'; b['KEYPRINCIPAL']='service:storage.range.read/client:USPROBE'
call check p~peerFor(b,'acceptor',now)=='USPROBE','distinct authenticated peer is NOT MIJOB'
/* This is identity resolution only; Storage's zone/ACL gate MUST deny the US peer. */
f=.StorageXtpPeerPolicy~new('storage.range.read','file'); f~bind(e['KEYPRINCIPAL'],e['KEYID'],'MIJOB'); f~seal
b=e~copy; b['KEYSOURCE']='file'
call check f~peerFor(b,'acceptor',now)=='MIJOB','explicit fixture-only file key policy'
call check f~peerFor(e,'acceptor',now)==.nil,'fixture source cannot substitute LDAP'
call check p~peerFor(.nil,'acceptor',now)==.nil,'missing evidence denied'
call check cannotBind(p),'sealed policy immutable'
call check duplicateKey(),'same key cannot bind two peers'
say 'PASS Storage XTP session policy negative controls (synthetic evidence only)'
exit 0
check: procedure
  use strict arg truth,label
  if \truth then do; say 'FAIL' label; exit 1; end
  say 'PASS' label
  return
cannotBind: procedure
  use strict arg p
  signal on syntax name denied
  p~bind('new','0000000000000003','NEW')
  return .false
denied:
  return .true
duplicateKey: procedure
  p=.StorageXtpPeerPolicy~new('storage.range.read')
  p~bind('a','0000000000000001','A')
  signal on syntax name denied
  p~bind('b','0000000000000001','B')
  return .false
denied:
  return .true
::requires 'StorageXtpPeerPolicy.cls'
::requires 'crypto.cls'
::requires 'CryptoForeignRuntimeProvider.cls'
::requires 'RuntimeImplementationReference.cls'
