/* Public vocabulary tests, not actual classified material. */
s=.FullNelson~new; checks=0; failures=0
do phrase over .array~of('CIC-A annual public report','Combined Intelligence Centre - Australia','ASIO public website','Australian Secret Intelligence Service','ASD intelligence report','AGO intelligence briefing','ACIC public statement','DIO defence intelligence','ONI intelligence assessment','AFP intelligence division','AUSTRAC annual report','Australian Federal Police','National Geospatial-Intelligence Agency','CIA intelligence assessment','GCHQ public report','MI6 public statement','Canadian Security Intelligence Service','CSE intelligence report','NZSIS public report','GCSB public report')
 a=s~inspect(phrase)
 call check 'topic' phrase,a~categories~hasIndex('INTELLIGENCE_TOPIC')
 call check 'no inferred marking' phrase,\a~categories~hasIndex('SECURITY_MARKING')
 call check 'no inferred country' phrase,a~countryCeiling~items=0
 call check 'no permit' phrase,\a~permitted
end
do phrase over .array~of('ASD is a developmental condition.','I left a week ago.','CIC invoice','ONI game','AFP blood test','DIA airport','CSE exam')
 call check 'ambiguous' phrase,\s~inspect(phrase)~categories~hasIndex('INTELLIGENCE_TOPIC')
end
a=s~inspect('CIC-A'||'0a'x||'UKEO')
call check 'independent caveat',a~countryCeiling~makeString('L',' ')=='GB'
call check 'no release',\a~permitted
say checks-failures '/' checks 'INTELLIGENCE TOPIC PASS'
exit failures
check: procedure expose checks failures
 use strict arg label,ok
 checks+=1
 if \ok then do; failures+=1; say 'FAIL' label; end
 return
::requires 'FullNelson.cls'
