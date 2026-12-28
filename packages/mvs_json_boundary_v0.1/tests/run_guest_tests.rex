/* Guest BREXX source exercised under ooRexx (classic subset).
   Architecture: Tom Dyer. Code: Muse. */
checks=0; failures=0
call check JSONPARSE('{"id":42,"customer":"ACME","paid":true}')="OK", "guest parse"
call check JSONGET('customer')="ACME", "guest get string"
call check JSONGET('id')=42, "guest get number"
call JSONSET 'status','SHIPPED'
call check JSONEMIT()='{"id":42,"customer":"ACME","paid":true,"status":"SHIPPED"}', "guest emit" JSONEMIT()
call check JSONPARSE('{"a":{"b":1}}')~left(7)="JSONG-0", "guest nested refused named"
call check JSONPARSE('not json')~left(7)="JSONG-0", "guest garbage refused named"
say checks "checks," failures "failures"
if failures>0 then exit 1
say "ALL PASS"; exit 0
check: procedure expose checks failures
  parse arg ok, label; checks+=1
  if \ok then do; failures+=1; say "FAIL:" label; end
  return
