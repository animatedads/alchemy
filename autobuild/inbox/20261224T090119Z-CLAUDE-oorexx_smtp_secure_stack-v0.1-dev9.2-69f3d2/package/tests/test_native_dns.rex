parse arg mode port
if mode="foreign" then dns=.SmtpForeignMxDns~new("bridge",port)
else dns=.SmtpMxDns~new
say "DNS profile:" dns~profile
resolver=.DnsSmtpNextHopResolver~new("mail.rasenfalcon.com",dns)
r=resolver~resolve("a@mx.test")
call check r~ok & r~value~candidates[1]~host="mx1.example.test","native MX priority"
r=resolver~resolve("a@empty.test")
call check r~ok & r~value~candidates[1]~host="empty.test","native empty MX"
call check resolver~resolve("a@null.test")~code="DNS_NULL_MX","native null MX"
r=resolver~resolve("a@nxdomain.test")
if r~code<>"DNS_NXDOMAIN" then say r~code r~detail
call check r~code="DNS_NXDOMAIN","native NXDOMAIN"
call check resolver~resolve("a@servfail.test")~code="DNS_TEMPORARY","native SERVFAIL"
call check resolver~resolve("a@mixed-null.test")~code="DNS_TEMPORARY","invalid mixed null MX defers"
if mode="foreign" then do
  r=resolver~resolve("a@alias.test")
  call check r~ok & r~value~candidates[1]~host="mx1.example.test","canonical MX answer"
  call check resolver~resolve("a@alias-only.test")~code="DNS_TEMPORARY","CNAME-only is not implicit MX"
  call check resolver~resolve("a@unrelated.test")~code="DNS_TEMPORARY","unrelated MX never used"
  call check resolver~resolve("a@malformed.test")~code="DNS_TEMPORARY","malformed MX defers"
end
say "test_native_dns: PASS"
exit 0
check:
  use arg ok,desc
  if \ok then do; say "FAIL" desc; exit 1; end
  say "PASS" desc
  return
::requires "SmtpMxRouting.cls"
