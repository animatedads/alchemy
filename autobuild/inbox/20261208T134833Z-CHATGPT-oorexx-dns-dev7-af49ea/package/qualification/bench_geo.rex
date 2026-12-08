numeric digits 20
rows=.array~new
do i=0 to 16383
  policy='UK'
  if i//2=1 then policy='US'
  rows~append('4 10.'||(i%256)||'.'||(i//256)||'.0/24 '||policy)
end
call time 'R'
t=.DnsGeoTable~new(rows)
compiled=time('E')
keys=.array~new
do i=0 to 16383
  keys~append('0a'x||d2c(i,2)||'01'x)
end
call time 'R'
do i=0 to 99999
  ix=i//16384
  ans=t~lookupRaw('4',keys[ix+1])
  want='UK'; if ix//2=1 then want='US'
  if ans\==want then do; say 'FAIL' ix ans; exit 1; end
end
elapsed=time('E')
say 'Synthetic 16384 IPv4 prefixes,' t~count 'boundaries; compile seconds' compiled
say '100000 verified raw-source lookups;' elapsed 'seconds;' format(100000/elapsed,10,0) 'lookups/sec (local debug runtime; not DNS QPS)'
exit 0
::requires 'DnsGeoTable.cls'
