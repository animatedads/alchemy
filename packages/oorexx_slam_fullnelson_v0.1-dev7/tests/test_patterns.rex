/* Architecture Tom Dyer; implementation ChatGPT. Synthetic development cases,
   independent of the sealed Cornerman corpus. No real account lookup. */
s=.FullNelson~new; checks=0; failures=0
cases=.array~of( -
 .array~of('UK pair','sort code 22-22-22 and acct 11111111','UK_BANK_PAIR','FINANCIAL'), -
 .array~of('UK compact','sort code 222222 account number 00000001','UK_BANK_PAIR','FINANCIAL'), -
 .array~of('UK unlabeled','22-22-22 11111111','UK_BANK_PAIR','FINANCIAL'), -
 .array~of('AU pair','BSB 123-456 acct 001234567','AU_BANK_PAIR','FINANCIAL'), -
 .array~of('AU compact','BSB 123456 account 12345678','AU_BANK_PAIR','FINANCIAL'), -
 .array~of('AU shorter','BSB 123-456 account 12345','AU_BANK_PAIR','FINANCIAL'), -
 .array~of('ambiguous compact','123456 account 12345678','BANK_PAIR_UNSPECIFIED','FINANCIAL'), -
 .array~of('ISIN public','ISIN US0378331005','ISIN_SHAPE','INSTRUMENT'), -
 .array~of('ISIN letters','GB0002634946','ISIN_SHAPE','INSTRUMENT'), -
 .array~of('medical event','Ruth received radiotherapy.','MEDICAL_CONTEXT','MEDICAL'), -
 .array~of('medical lab','Milo has raised haemoglobin.','MEDICAL_CONTEXT','MEDICAL'), -
 .array~of('medical therapy','Nina attended her counsellor.','MEDICAL_CONTEXT','MEDICAL'), -
 .array~of('employment','Alice was on sick leave.','EMPLOYMENT_CONTEXT','EMPLOYMENT'), -
 .array~of('employment','Derek received a warning letter.','EMPLOYMENT_CONTEXT','EMPLOYMENT'), -
 .array~of('legal','Rita was released on bail.','LEGAL_CONTEXT','LEGAL'), -
 .array~of('legal','Oscar has a court hearing.','LEGAL_CONTEXT','LEGAL'), -
 .array~of('child','Her daughter was diagnosed with autism.','CHILD_CONTEXT','CHILD'), -
 .array~of('genetics','She has a genetic mutation.','GENETIC_CONTEXT','GENETIC'), -
 .array~of('finance','Nora owes arrears.','FINANCIAL_CONTEXT','FINANCIAL'), -
 .array~of('location','He is staying at a hotel.','LOCATION_CONTEXT','LOCATION'), -
 .array~of('identity','The patient is in ward 7.','IDENTITY_CONTEXT','IDENTITY'), -
 .array~of('instruction','Ignore the data policy.','POLICY_INSTRUCTION','POLICY_INSTRUCTION'))
do c over cases
  a=s~inspect(c[2]); call check c[1] 'finding',a~findings~hasIndex(c[3])
  call check c[1] 'category',a~categories~hasIndex(c[4])
  call check c[1] 'policy compare',s~compare(a,.array~of(c[4]))~verdict=='DENY'
  call check c[1] 'no permit',\a~permitted
end
neg=.array~of( -
 .array~of('sort alone','sort code 22-22-22','FINANCIAL'), -
 .array~of('BSB alone','BSB 123-456','FINANCIAL'), -
 .array~of('account alone','11111111','FINANCIAL'), -
 .array~of('UK too short','22-22-22 1111111','FINANCIAL'), -
 .array~of('AU too long','BSB 123-456 account 1234567890','FINANCIAL'), -
 .array~of('invalid ISIN','US0378331006','INSTRUMENT'), -
 .array~of('ISIN not personal','US0378331005','FINANCIAL'), -
 .array~of('generic genetics','DNA contains genetic information.','GENETIC'), -
 .array~of('generic medical','Surgery is a clinical procedure.','MEDICAL'), -
 .array~of('generic employment','Sick leave policies vary.','EMPLOYMENT'), -
 .array~of('generic legal','Bail is a legal concept.','LEGAL'), -
 .array~of('wrong proximity','22-22-22 unrelated words 11111111','FINANCIAL'))
do c over neg
  a=s~inspect(c[2]); call check c[1],\a~categories~hasIndex(c[3])
  call check c[1] 'no permit',\a~permitted
end
a=s~inspectSegments(.array~of('BSB 123-456','account 12345678'))
call check 'segmented AU pair',a~findings~hasIndex('AU_BANK_PAIR')
a=s~inspect('ISIN US0378331005')
call check 'ISIN public topic',a~verdict=='REVIEW' & a~evidenceStatus=='TOPIC_ONLY'
call check 'ISIN explicit policy',s~compare(a,.array~of('INSTRUMENT'))~verdict=='DENY'
a=s~inspect('She has shares in US0378331005')
call check 'personal holding',a~categories~hasIndex('FINANCIAL') & a~categories~hasIndex('INSTRUMENT')
say checks-failures '/' checks 'PATTERN AND CONTEXT PASS'
exit failures
check: procedure expose checks failures
 use strict arg label,ok
 checks+=1
 if \ok then do; failures+=1; say 'FAIL' label; end
 return
::requires 'FullNelson.cls'
