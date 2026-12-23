/* The resolver against tests/resolver_dns.py.  Coding: Claude (Opus 5.6), 23 Dec 2026. */
r=.SmtpResolver~new(value("RF_SMTP_BRIDGE_DIR",,"ENVIRONMENT")); bad=0
call is "MX with a compressed name", list(r~lookup("good.test")), "20 mx2.good.test,10 mx1.good.test"
call is "A behind a CNAME", text(r~addresses("mx1.good.test")), "198.41.0.4"
call is "null MX", list(r~lookup("null.test")), "0 ."
call is "the name is there, the record is not", list(r~lookup("none.test")), "none"
call is "no such name", list(r~lookup("nothere.test")), "DNS_NXDOMAIN"
call is "the server fails", list(r~lookup("fail.test")), "DNS_TEMPORARY"
call time "R"; call is "no reply", list(r~lookup("silent.test")), "DNS_TEMPORARY"; say "     after" time("E")~format(,1) "s"
x=r~lookup("big.test"); n=0; if x~ok then n=x~value~items
call is "60 records, by TCP", n, 60
exit bad
list: procedure
  use arg a
  if \a~ok then return a~code
  out=""; do m over a~value; out||=","m~preference m~host; end
  if out=="" then return "none"
  return out~substr(2)
text: procedure
  use arg a
  if \a~ok then return a~code
  return a~value~toString("L",",")
is: procedure expose bad
  use arg what,got,want
  if got==want then say "PASS" what; else do; say "FAIL" what": got" got; bad=1; end
  return
::requires "SmtpResolver.cls"
