/* The real service program, with a small Internet of its own: DNS from here, mail servers on 127.0.0.x (submission_mx.py).
 * Only a program can set this; no setting of the service can.  Coding: Claude (Opus 5.6), 23 Dec 2026, dev9. */
parse arg port
t=.directory~new; t["DNS"]=.FixtureDns~new; t["MXPORT"]=port; t["PRIVATETOO"]=.true
.local["SMTP.SUBMISSION.TEST"]=t
call "bin/rasenfalcon_smtp_inbound_service.rex"
exit result
::class FixtureDns
::method init
  expose mx a
  mx=.table~new; a=.table~new
  a["mx1.good.test"]="127.0.0.2"; a["mx.badname.test"]="127.0.0.3"; a["mx.plain.test"]="127.0.0.4"; a["mx.dead.test"]="127.0.0.9"; a["mx.drop.test"]="127.0.0.5"
  mx["good.test"]="10 mx1.good.test"; mx["badname.test"]="10 mx.badname.test"; mx["plain.test"]="10 mx.plain.test"; mx["drop.test"]="10 mx.drop.test"
  mx["second.test"]="10 mx.dead.test 20 mx.gone.test 30 mx1.good.test"; mx["dead.test"]="10 mx.dead.test"; mx["nomail.test"]="0 ."
::method lookup unguarded
  expose mx
  use strict arg domain
  if \mx~hasIndex(domain) then return .SmtpResult~failure("DNS_NXDOMAIN",domain)
  out=.array~new; w=mx[domain]
  do i=1 to w~words by 2; out~append(.SmtpMxDnsRecord~new(w~word(i),w~word(i+1))); end
  return .SmtpResult~success(out,"DNS_MX")
::method addresses unguarded
  expose a
  use strict arg host
  if a~hasIndex(host) then return .SmtpResult~success(.array~of(a[host]),"DNS_ANSWER")
  return .SmtpResult~failure("DNS_NXDOMAIN",host)
::method close
::requires "src/SmtpResolver.cls"
