file = .stream~new("fixtures/lab.zone")
file~open("READ")
zone = strip(file~linein)
original = .array~new
do while file~lines > 0
  original~append(strip(file~linein))
end
file~close
bad = original~copy
bad~append("www.example.test. 1 120 C000020A")
call check rejected(zone,bad),"duplicate RR"
bad = original~copy
bad~append("www.example.test. 1 121 C000020B")
call check rejected(zone,bad),"inconsistent RRset TTL"
bad = original~copy
bad~append("www.example.test. 5 120 00")
call check rejected(zone,bad),"CNAME with A/AAAA"
bad = original~copy
bad~append("outside.test. 1 120 C000020A")
call check rejected(zone,bad),"cross-zone entry"
bad = original~copy
bad~append("*.example.test. 1 120 C000020A")
call check rejected(zone,bad),"wildcard not supported"
bad = original~copy
bad~append("bad..example.test. 1 120 C000020A")
call check rejected(zone,bad),"empty interior label"
bad = original~copy
bad~append("child.example.test. 2 120 00")
call check rejected(zone,bad),"delegation not supported"
bad = original~copy
bad~append("bad.example.test. 1 120 C000")
call check rejected(zone,bad),"malformed A"
bad = original~copy
bad~delete(1)
call check rejected(zone,bad),"missing SOA"
bad = original~copy
bad~delete(2)
call check rejected(zone,bad),"missing NS"
more = original~copy
more~append("www.example.test. 1 120 C000020B")
snap = .DnsSnapshot~new(zone,more)
query = .DnsWire~header("1234"x,256,1,0,0,0) || .DnsWire~encodeName("www.example.test.") || "00010001"x
response = snap~answer(query)
call check c2d(substr(response,7,2)) = 2,"complete multi-record RRset"
say "PASS 11 snapshot compile assertions"
exit 0
rejected: procedure
  use strict arg zone,lines
  signal on syntax name reject
  x = .DnsSnapshot~new(zone,lines)
  return .false
reject:
  return .true
check: procedure
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  return
::requires "DnsSnapshot.cls"
