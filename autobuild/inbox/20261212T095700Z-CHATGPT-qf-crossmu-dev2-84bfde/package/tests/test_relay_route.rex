/* Architecture Tom Dyer; qualification ChatGPT.
 * Calls the accepted emulator's actual Grid methods, not an alternate router.
 * Direct link control, then a topology with a relay and no direct link.
 */
provider = gridInstallCrypto()
if provider \== 'foreign.openssl.crypto' then do
  say 'FAIL native crypto provider' provider
  exit 2
end
g = .Grid~new('',provider,1)
g~addMu('MU-A','uk-london')
g~addMu('MU-R','uk-cardiff')
g~addMu('MU-B','uk-manchester')
g~addMu('MU-US','us-newyork')
g~addClient('CLI','MU-A')
g~addClient('LIVE','MU-B')
g~addClient('RELAY','MU-R')
g~addClient('FOREIGN','MU-US')
g~link('MU-A','MU-R')
g~link('MU-R','MU-B')
g~link('MU-US','MU-R')
call check g~publish('SVC.QFTEST','RELAY',1)=1,'initial service address'
m = .directory~new
m['type']='REQ'; m['part']='QFTEST.P1'; m['id']='direct'; m['label']='UK-RESIDENT'; m['payload']='direct-control'
call check g~send('CLI','SVC.QFTEST',m)=1,'direct send admitted'
g~tick
received = g~recv('RELAY')
call check received \== .nil,'direct delivery'
call check received['payload']=='direct-control','direct payload'
call check g~publish('SVC.QFTEST','LIVE',2)=1,'same name moved to another MU'
call check g~publish('SVC.QFTEST','RELAY',1)=0,'stale epoch refused'
call check g~resolve('SVC.QFTEST')=='LIVE','live route unchanged by stale epoch'
m = .directory~new
m['type']='REQ'; m['part']='QFTEST.P1'; m['id']='foreign'; m['label']='UK-RESIDENT'; m['payload']='must-not-arrive'
call check g~send('FOREIGN','SVC.QFTEST',m)=0,'foreign client denied'
m = .directory~new
m['type']='REQ'; m['part']='QFTEST.P1'; m['id']='relay'; m['label']='UK-RESIDENT'; m['payload']='via-relay'
if g~send('CLI','SVC.QFTEST',m) \= 1 then do
  do line over g~log~lines; say line; end
  say 'FAIL relay-only topology rejected a service-addressed request'
  g~stop
  exit 1
end
received = .nil
do i=1 to 100 while received == .nil
  g~tick
  received = g~recv('LIVE')
  if received == .nil then call SysSleep 0.01
end
call check received \== .nil,'relay delivery'
call check received['payload']=='via-relay','relay payload'
call check g~recv('RELAY')==.nil,'relay is not an application destination'
g~stop
say 'PASS actual emulator direct and relay service routing'
exit 0
check:
  use strict arg yes,label
  if \yes then do
    say 'FAIL' label
    g~stop
    exit 1
  end
  say 'PASS' label
  return
::requires 'GridEmulator.cls'
