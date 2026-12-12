w=.DummyGridWorld~new
s=.RemoteComputeGridProbe~new
call need s~effects('DISPATCH J1')=='NONE','no side effects'
call need s~handle('PROBE',w)=='PROBE compute.remote/0.1 NO_PROVIDER_BOUND','probe'
call need s~handle('DISPATCH j1',w)=='DENY NO_PLACEMENT_AUTHORITY','dispatch denial'
call need s~handle('STATUS j1',w)=='STATUS UNAVAILABLE_NO_AUTHORITY','status unbound'
call need s~handle('CANCEL j1',w)=='DENY NO_PROVIDER_SESSION','cancel denial'
call need s~handle('RECOVER j1',w)=='DENY NO_PROVIDER_EVIDENCE','recover denial'
call need s~state==5,'state deterministic'
f=.RemoteComputeGridProbe~new; f~state=s~state
call need f~state==5,'state restore after MI failover'
call need w~calls==0,'no external send'
say 'PASS native Grid MI probe (9 checks)'
exit 0
::routine need
 use strict arg yes, msg
 if \yes then do; say 'FAIL' msg; raise user msg; end
::class DummyGridWorld
::attribute calls
::method init
 expose calls
 calls=0
::method send
 expose calls
 calls+=1
::requires 'RemoteComputeGridProbe.cls'
