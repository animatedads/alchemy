/* Test the exact GridJob API without substituting a fake MI or Grid owner. */
data='1.00,0.6760'||'0a'x||'1.00,0.8000'||'0a'x||'0.50,0.3700'||'0a'x
job=.CloudEconomicGridJob~new(data,1)
if job~steps<>3 then do; say 'FAIL steps'; exit 1; end
first=job~compute(1); second=job~compute(2); third=job~compute(3)
forward=job~add(job~add(first,second),third)
reverse=job~add(third,job~add(second,first))
if forward\=reverse then do; say 'FAIL noncommutative aggregation'; exit 1; end
if word(forward,1)+0<>2.5 | word(forward,2)+0<>1.846 | word(forward,3)+0<>3 then do
  say 'FAIL exact totals:' forward; exit 1
end
report=job~report(forward)
if pos('PAPER_ONLY',report)=0 | pos('model_saving_usd=0.654',report)=0 then do
 say 'FAIL report:' report; exit 1
end
say 'PASS real Grid job class API and commutative exact paper totals'
exit 0
::requires 'CloudEconomicGridJob.cls'
