/* Deterministic offline per-craft warning/command classifier stress,
 * no time-step or sensor-oracle state exists in this classifier.
 */
qa=.Slam450WarningResponseAudit~new
n=0;bad=0
 do i=1 to 1500
   if i//4==0 then do
     risk='CRITICAL';pul=.false;up=-0.5;exp='DESCENT_REQUEST'
   end
   else if i//4==1 then do
     risk='UNKNOWN';pul=.true;up=0.5;exp='CLIMB_REQUEST'
   end
   else if i//4==2 then do
     risk='CRITICAL';pul=.true;up=0;exp='LEVEL_REQUEST'
   end
   else do
     risk='UNKNOWN';pul=.false;up=-2;exp='NO_CRITICAL_ADVICE'
   end
   c=qa~classify(risk,pul,up)
   n+=1
   if c\==exp then do;bad+=1;say 'FAIL at' i 'got' c 'expected' exp;end
 end
if bad>0 then do;say 'TEST_WARNING_RESPONSE_STRESS FAIL' bad '/' n;exit 1;end
say 'TEST_WARNING_RESPONSE_STRESS PASS' n
exit 0
::requires 'Slam450WarningResponseAudit.cls'
