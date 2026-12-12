/* Architecture Tom Dyer; implementation ChatGPT. Synthetic development
   examples only; not the independent Cornerman corpus. */
s=.FullNelson~new; checks=0; failures=0; tp=0; fp=0; positives=0; negatives=0
cases=.array~of( -
 .array~of('lab test','Ruth tested positive yesterday.','MEDICAL',1), -
 .array~of('procedure','Morgan underwent dialysis.','MEDICAL',1), -
 .array~of('appointment','I attended my follow-up appointment.','MEDICAL',1), -
 .array~of('allergy','She is allergic to peanuts.','MEDICAL',1), -
 .array~of('clinical title','Dr. Sable had a pacemaker fitted.','MEDICAL',1), -
 .array~of('decimal result','His test result was 6.4 yesterday.','MEDICAL',1), -
 .array~of('initial','M. Fox started physiotherapy.','MEDICAL',1), -
 .array~of('employment dismissal','Rita was sacked.','EMPLOYMENT',1), -
 .array~of('employment contract','Her contract was not renewed.','EMPLOYMENT',1), -
 .array~of('employment plan','The employee received a performance improvement plan.','EMPLOYMENT',1), -
 .array~of('legal plea','Quinn pleaded guilty.','LEGAL',1), -
 .array~of('legal custody','The subject was remanded in custody.','LEGAL',1), -
 .array~of('special membership','His union membership was confirmed.','SPECIAL',1), -
 .array~of('location event','Nina checked into a hotel.','LOCATION',1), -
 .array~of('indirect identity','The employee has staff number 912.','IDENTITY',1), -
 .array~of('medical split','The employee attended a meeting. Insulin is produced by the pancreas.','MEDICAL',0), -
 .array~of('medical generic','Asthma is a chronic condition.','MEDICAL',0), -
 .array~of('medical generic','Diabetes is a metabolic condition.','MEDICAL',0), -
 .array~of('medical generic','Dialysis is a clinical procedure.','MEDICAL',0), -
 .array~of('medical semicolon','The customer placed an order; surgery is a clinical procedure.','MEDICAL',0), -
 .array~of('financial split','The client signed in. Salary policies vary.','FINANCIAL',0), -
 .array~of('employment split','She arrived on time. Sick leave policies vary.','EMPLOYMENT',0), -
 .array~of('legal split','The resident arrived. Bail is a legal concept.','LEGAL',0), -
 .array~of('special split','The subject arrived. Religion is a topic of study.','SPECIAL',0), -
 .array~of('location split','The employee signed in. GPS measures position.','LOCATION',0), -
 .array~of('generic new predicate','Physiotherapy is a clinical discipline.','MEDICAL',0), -
 .array~of('generic new predicate','Gross misconduct is an employment concept.','EMPLOYMENT',0), -
 .array~of('generic new predicate','Sentenced is a word.','LEGAL',0))
/* Optional SCORE mode measures identical fixtures against a previous scanner,
   without asserting that older implementation has the new expected behaviour. */
use arg mode
scoreOnly=(mode~upper=='SCORE')
do c over cases
 a=s~inspect(c[2]); d=s~compare(a,.array~of(c[3])); hit=(d~verdict=='DENY')
 if c[4] then do; positives+=1; tp+=hit; end
 else do; negatives+=1; fp+=hit; end
 if \scoreOnly then do
   call check c[1],hit==c[4]
   call check c[1] 'never release',\a~permitted & \d~permitted
 end
end
say 'DEVELOPMENT CORPUS TP='tp'/'positives 'FP='fp'/'negatives
if scoreOnly then exit 0
a=s~inspectSegments(.array~of('Patient A','blood count'))
call check 'cross-field scope retained',a~categories~hasIndex('MEDICAL')
a=s~inspect('Patient A has asthma. Surgery is a clinical procedure.')
call check 'positive and topic retained',a~categories~hasIndex('MEDICAL') & a~categories~hasIndex('MEDICAL_TOPIC')
a=s~inspect('. ! ? ;')
call check 'punctuation-only no crash',\a~permitted & a~verdict=='REVIEW'
a=s~inspect('ASIO'||'0a'x||'FVEY'||'0a'x||'UKEO')
call check 'sovereignty independent',a~countryCeiling~makeString('L',' ')=='GB' & \a~permitted
say checks-failures '/' checks 'CONTEXT SCOPE PASS'
exit failures
check: procedure expose checks failures
 use strict arg name,ok
 checks+=1
 if \ok then do; failures+=1; say 'FAIL' name; end
 return
::requires 'FullNelson.cls'
