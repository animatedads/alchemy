/* Local class-only smoke: fixture world models buffering, not the estate. */
s=.SmtpGridSpoolWitness~new
w=.LocalFixtureWorld~new
h=copies('a',64); j=copies('b',64)
call check s~effects('admit M1 '||h)=='NONE','admission has no external effect'
call check s~effects('peer M1')=='EXTERNAL','peer declares external effect'
call check s~handle('admit M1 '||h,w)=='ACCEPTED M1','stable admission'
call check s~handle('admit M1 '||h,w)=='EXISTS M1','duplicate admission'
call check s~handle('admit M1 '||j,w)=='CONFLICT M1','conflicting digest refused'
call check s~state=1,'one admission'
call check s~handle('status M1',w)=='STATE M1 PENDING','pending'
call check s~handle('arm M1',w)=='ARMED M1','durable arm'
call check s~handle('status M1',w)=='STATE M1 UNCERTAIN','conservative unresolved status'
call check s~handle('arm M1',w)=='NO_NEW_ARM M1','no new arm'
call check w~calls=0,'no peer before effect'
call check s~handle('peer M1',w)=='PEER_ACCEPTED M1','simulated peer accepts'
call check s~handle('status M1',w)=='STATE M1 DELIVERED','known delivery'
call check s~handle('peer M1',w)=='NO_EFFECT M1' & w~calls=1,'known delivery not repeated'
call check s~handle('admit X '||h||' extra',w)=='REFUSED ARGUMENT','extra data denied'
call check s~handle('admit ../X '||h,w)=='REFUSED ID','invalid id refused'
s2=.SmtpGridSpoolWitness~new; s2~state=s~state
call check s2~state=1 & s2~handle('status M1',w)=='STATE M1 DELIVERED','state restoration contract'
say 'SMTP_RESIDENT_CLASS_SMOKE PASS 17 checks'
exit 0
check: procedure
 use strict arg ok,label
 if \ok then do; say 'FAIL' label; exit 1; end
 say 'PASS' label
 return
::class LocalFixtureWorld
::attribute calls get
::method init
 expose data calls
 data=.directory~new; calls=0
::method read
 expose data
 use strict arg key
 if \data~hasIndex(key) then return ''
 return data[key]
::method write
 expose data
 use strict arg key,bytes
 data[key]=bytes
 return .true
::method send
 expose calls
 use strict arg name,bytes
 calls+=1
 return .true
::requires 'SmtpGridSpoolWitness.cls'
