/* Independent contextual next-phone projection: no forced words. */
parse arg model graph sha phones trace ms weight cap order
numeric digits 18
if model=='' | graph=='' | sha=='' | phones=='' | trace=='' then exit 2
if \datatype(ms,'W') | \datatype(weight,'N') | \datatype(cap,'N') | \datatype(order,'W') then exit 2
if phones==trace | phones==graph | trace==graph then exit 2
started=time('R')
out=.SpearPhonom~decodePhone(model,graph,sha,weight,cap,order)
rows=out[1]
if rows[rows~items][2]\=ms then exit 3
p=.stream~new(phones); t=.stream~new(trace)
if p~open('WRITE REPLACE')\=='READY:' | t~open('WRITE REPLACE')\=='READY:' then exit 3
p~lineout(.SpearPhoneFile~header)
t~lineout(space('start_ms end_ms canonical variant completed_word original_selected local_delta fusion_eligible',1,'09'x))
last=0; changed=0; nphones=0; acoust=0
do q over rows
  if q[1]\=last | q[2]<=q[1] | q[5]\=='' then exit 3
  if q[8]=0 & q[6]=0 then exit 3
  p~lineout(.array~of(0,ms,q[1],q[2],q[3])~toString('L','09'x))
  t~lineout(q~toString('L','09'x))
  if q[3]\=='SIL' then nphones+=1
  changed+=(q[6]=0); if q[8] then acoust+=q[7]
  last=q[2]
end
p~close; t~close
say 'EVENTS' rows~items 'PHONES' nphones 'CHANGED' changed
say 'OBJECTIVE' out[2] 'ACOUSTIC_DELTA_SUM' acoust 'ELAPSED' time('E')
say 'WEIGHT' weight 'CAP' cap 'ORDER' order
::requires 'lib/phonom.cls'
::requires 'lib/phonetic.cls'
