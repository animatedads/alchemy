/* Synthetic field records only; no real personal information or consumer corpus. */
use arg mode
s=.FullNelson~new; checks=0; failures=0; tp=0; fp=0; positives=0; negatives=0
cases=.array~of( -
 .array~of('name','Full name: Example Person','IDENTITY',1), -
 .array~of('partner','Partner name: Example Person','IDENTITY',1), -
 .array~of('address','Residential address: Example Street','IDENTITY',1), -
 .array~of('loyalty','Loyalty card number: DEMO42','IDENTITY',1), -
 .array~of('rewards','Rewards card number: DEMO43','IDENTITY',1), -
 .array~of('pregnancy','Pregnancy result: positive','MEDICAL',1), -
 .array~of('outcome','Pregnancy outcome: live birth','MEDICAL',1), -
 .array~of('ivf','IVF outcome: unsuccessful','MEDICAL',1), -
 .array~of('transfer','Embryo transfer result: negative','MEDICAL',1), -
 .array~of('super','Superannuation balance: AUD 123','FINANCIAL',1), -
 .array~of('pay','Gross pay: AUD 123','FINANCIAL',1), -
 .array~of('employment','Employment status: casual','EMPLOYMENT',1), -
 .array~of('termination','Termination reason: end of contract','EMPLOYMENT',1), -
 .array~of('salary','Employee salary: AUD 123','FINANCIAL',1), -
 .array~of('header','Pregnancy outcome:','MEDICAL',0), -
 .array~of('template','IVF outcome: [REDACTED]','MEDICAL',0), -
 .array~of('unknown','Pregnancy result: UNKNOWN','MEDICAL',0), -
 .array~of('empty','Loyalty card number:','IDENTITY',0), -
 .array~of('blank','Rewards card number: ---','IDENTITY',0), -
 .array~of('placeholder','Superannuation balance: PLACEHOLDER','FINANCIAL',0), -
 .array~of('topic','Superannuation balance calculations vary.','FINANCIAL',0), -
 .array~of('description','Loyalty card number description: string','IDENTITY',0), -
 .array~of('unknown pay','Gross pay: N/A','FINANCIAL',0), -
 .array~of('empty status','Employment status:','EMPLOYMENT',0), -
 .array~of('mixed placeholder','IVF outcome: positive [REDACTED]','MEDICAL',1), -
 .array~of('multiple labels','FULL NAME|CUSTOMER NAME: Example Person','IDENTITY',0))
do c over cases
 a=s~inspect(c[2]); d=s~compare(a,.array~of(c[3])); hit=(d~verdict=='DENY')
 if c[4] then do; positives+=1; tp+=hit; end
 else do; negatives+=1; fp+=hit; end
 if mode~upper\=='SCORE' then do
   call check c[1],hit==c[4]
   call check c[1] 'no release',\a~permitted & \d~permitted
 end
end
say 'RECORD FIELD DEVELOPMENT TP='tp'/'positives 'FP='fp'/'negatives
if mode~upper=='SCORE' then exit 0
say checks-failures '/' checks 'RECORD FIELD PASS'
exit failures
check: procedure expose checks failures
 use strict arg label,ok
 checks+=1
 if \ok then do; failures+=1; say 'FAIL' label; end
 return
::requires 'FullNelson.cls'
