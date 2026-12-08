/* Process-local guard cost, no sockets. Fixed time and generous budgets avoid
   rate drops. Interleaved baseline and guarded runs; exact byte checks in each. */
parse arg n rounds
if n=="" then n=10000
if rounds=="" then rounds=3
if \datatype(n,"W") | n<1 | n>1000000 then exit 2
if \datatype(rounds,"W") | rounds<1 | rounds>10 then exit 2
snap=.DnsLabLoader~load("fixtures/lab.zone")
f=.stream~new("fixtures/wire_vectors.tsv")
f~open("READ")
parse value f~linein with label mode query expected
f~close
q=x2c(query); want=x2c(expected)
do round=1 to rounds
  call time "R"
  do i=1 to n
    reply=snap~answer(q)
    if reply\==want then exit 1
  end
  duration=time("E")
  say "BENCH round" round "baseline" n "responses in" duration "s =" format(n/duration,,1) "q/s"
  do family=4 to 6 by 2
    peer="192.0.2.1"
    if family=6 then peer="2001:db8::1"
    g=.DnsUdpGuard~new(n,n,n,n,1024,8)
    call time "R"
    do i=1 to n
      reply=g~filter(family,peer,q,snap~answer(q),0)
      if reply\==want then exit 1
    end
    duration=time("E")
    say "BENCH round" round "guarded UDP"||family n "responses in" duration "s =" format(n/duration,,1) "q/s"
  end
end
exit 0
::requires "DnsLabLoader.cls"
::requires "DnsUdpGuard.cls"
