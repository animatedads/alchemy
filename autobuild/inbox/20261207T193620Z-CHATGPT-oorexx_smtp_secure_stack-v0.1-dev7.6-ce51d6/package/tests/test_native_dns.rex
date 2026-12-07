resolver=.DnsSmtpNextHopResolver~new("mail.rasenfalcon.com")
r=resolver~resolve("a@mx.test")
call check r~ok & r~value~candidates[1]~host="mx1.example.test","native MX priority"
r=resolver~resolve("a@empty.test")
call check r~ok & r~value~candidates[1]~host="empty.test","native empty MX"
call check resolver~resolve("a@null.test")~code="DNS_NULL_MX","native null MX"
r=resolver~resolve("a@nxdomain.test")
if r~code<>"DNS_NXDOMAIN" then say r~code r~detail
call check r~code="DNS_NXDOMAIN","native NXDOMAIN"
call check resolver~resolve("a@servfail.test")~code="DNS_TEMPORARY","native SERVFAIL"
say "test_native_dns: PASS"
exit 0
check:
  use arg ok,desc
  if \ok then do; say "FAIL" desc; exit 1; end
  say "PASS" desc
  return
::requires "SmtpMxRouting.cls"
