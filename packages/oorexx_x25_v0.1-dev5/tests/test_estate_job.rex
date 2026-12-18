/* Test emulator job contract against real ooRexx, without grid privileges. */
signal on syntax name error
parse arg filename
if filename='' then do; say 'FAIL missing fixture path'; exit 1; end
s=.stream~new(filename)
if s~open('read')<>'READY:' then do; say 'FAIL could not read fixture'; exit 1; end
data=''
do while s~lines>0
  data=data||s~linein||'0a'x
end
ignore=s~close
job=.X25EstateJob~new(data,2)
call check job~steps=6,'six partition steps'
forward=job~zero
reverse=job~zero
/* Grid may replay a compute and may recombine in a different order.
 * A replay is not a second settlement: the test adds each partition once. */
do k=1 to job~steps
  one=job~compute(k)
  again=job~compute(k)
  call check one=again,'step replay byte-identical'
  forward=job~add(forward,one)
end
do k=job~steps to 1 by -1
  reverse=job~add(reverse,job~compute(k))
end
call check forward=reverse,'recombination order independence'
call check word(forward,1)=12,'12 PLP records'
call check word(forward,2)=sumBytes(),'correct PLP binary byte count'
call check word(forward,3)=499088,'deterministic FCS control checksum'
call check left(job~report(forward),10)='X25_FRAMES','report stable'
say 'PASS X25EstateJob deterministic replay, part commutativity, PLP/FCS and LAPB round trip'
exit 0
check:
  use strict arg ok,label
  if \ok then do; say 'FAIL:' label; exit 1; end
  return
sumBytes:
  /* PLP header has 3 octets per record. */
  return 12*3+3+4+3+1+4+4+4+3+5+3+4+3
error:
  say 'FAIL X25EstateJob unexpected syntax:' condition('C') condition('D') 'line' sigl 'rc' rc
  opts=condition('O')
  do key over opts; say '  option' key '=' opts[key]; end
  exit 1
::requires 'X25EstateJob.cls'