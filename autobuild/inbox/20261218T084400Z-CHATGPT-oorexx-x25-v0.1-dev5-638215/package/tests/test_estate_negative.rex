/* Estate input admission must be bounded; malformed records cannot be placed. */
call test
say 'PASS estate input LCN, flags, length and unsafe data rejection'
exit 0
test:
 call check bad("0|FF|0|0"), 'zero LCN denied'
 call check bad("4096|FF|0|0"), 'LCN over max denied'
 call check bad("2|F|0|0"), 'odd hex length denied'
 call check bad("2|GG|0|0"), 'invalid hex denied'
 call check bad("2|AB|2|0"), 'invalid Q flag denied'
 call check bad("2|AB|0|2"), 'invalid M flag denied'
 call check bad("2|"||copies('AB',129)||"|0|0"), 'payload >128 refused'
 call check bad("2|AA|0|0",0), 'zero row size denied'
 call check bad("2|AA|0|0",10001), 'too many rows denied'
 call check bad('lcn|garbage'), 'malformed header denied'
 call check bad('lcn|payloadHex|qbit|mbit'||'0a'x||'lcn|payloadHex|qbit|mbit'||'0a'x||'2|AA|0|0'), 'duplicate header denied'
 call check bad('2|AA|0|0|'), 'extra delimiter denied'
 call check bad('2e1|AA|0|0'), 'exponential LCN denied'
 call check bad('+2|AA|0|0'), 'signed LCN denied'
 call check bad(copies('2|AA|0|0'||'0a'x,10001)), 'record limit denied'
 call check bad(copies(' ',3000001)), 'input size limit denied'
 return
bad:
 use arg input, rows=2
 signal on syntax name caught
 ignore=.X25EstateJob~new(input,rows)
 signal off syntax
 return .false
caught:
 signal off syntax
 return .true
check:
 use strict arg condition,label
 if \condition then do; say 'FAIL:' label; exit 1; end
 return
::requires 'X25EstateJob.cls'