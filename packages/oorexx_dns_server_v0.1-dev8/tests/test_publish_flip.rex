/* Architecture: Tom Dyer. Implementation and tests: ChatGPT.
   Three independent local views, deterministic LDAP/nudge/durable adapters.
   This measures local control/compile/answer convergence, NOT real estate
   LDAP, network nudge latency, signatures, lease or MI replication. */
zone="example.test."
source=.LocalSource~new
workers=.array~new
controllers=.array~new
stores=.array~new
checks=0
do i=1 to 3
  store=.LocalDurable~new
  worker=.DnsActiveView~new(zone,.LocalVerifier~new,store)
  controllers~append(.DnsNudgeController~new(source,store,worker))
  workers~append(worker)
  stores~append(store)
end
base=.array~new
base~append(.DnsRdata~record(zone,"SOA",300,.array~of("ns.example.test.","hostmaster.example.test.",1,300,60,86400,60)))
base~append(.DnsRdata~record(zone,"NS",300,.array~of("ns.example.test.")))
base~append(.DnsRdata~record("ns.example.test.","A",300,.array~of("192.0.2.53")))
base~append(.DnsRdata~record("newyork1.example.test.","A",300,.array~of("192.0.2.10")))
base~append(.DnsRdata~record("london1.example.test.","A",300,.array~of("192.0.2.20")))
name="cornerman.example.test."
ny="newyork1.example.test."
lon="london1.example.test."
acme="_acme-challenge.cornerman.example.test."
q=query(name,5)
acq=query(acme,16)
source~offer=offer(1,1,base,name,ny,acme,.nil)
do i=1 to 3
  call check controllers[i]~boot=="INSTALLED","bootstrap worker"
  call check workers[i]~answer(q)==positive(q,name,5,30,.DnsWire~encodeName(ny)),"initial New York wire answer"
  call check (c2d(substr(workers[i]~answer(acq),3,2))//16)=3,"ACME absent"
end
source~offer=offer(2,1,base,name,lon,acme,"test-acme-1")
stores[2]~enabled=.false
call check controllers[1]~onNudge=="INSTALLED","worker 1 flipped"
call check controllers[2]~onNudge=="PERSIST_FAILED","worker 2 durability failure"
call check controllers[3]~onNudge=="INSTALLED","worker 3 flipped"
call check workers[2]~answer(q)==positive(q,name,5,30,.DnsWire~encodeName(ny)),"failed worker retains old reply"
stores[2]~enabled=.true
call check controllers[2]~onNudge=="INSTALLED","retry convergence"
do i=1 to 3
  call check workers[i]~answer(q)==positive(q,name,5,30,.DnsWire~encodeName(lon)),"CNAME flip verified from bytes"
  call check workers[i]~answer(acq)==positive(acq,acme,16,60,.DnsRdata~encode("TXT",.array~of("test-acme-1"))),"ACME TXT added"
end
source~offer=offer(3,1,base,name,lon,acme,.nil)
do i=1 to 3
  call check controllers[i]~onNudge=="INSTALLED","remove challenge"
  call check (c2d(substr(workers[i]~answer(acq),3,2))//16)=3,"ACME TXT removal verified"
end
/* Time from making one new local committed candidate visible to observing the
   final worker's exact wire response. Sequential nudges; same interpreter. */
sum=0; slowest=0; fastest=1E9
do revision=4 to 103
  target=ny
  if revision//2=1 then target=lon
  call time "R"
  source~offer=offer(revision,1,base,name,target,acme,.nil)
  want=positive(q,name,5,30,.DnsWire~encodeName(target))
  do i=1 to 3
    call check controllers[i]~onNudge=="INSTALLED","repeated generation"
    call check workers[i]~answer(q)==want,"fresh wire reply"
    call check workers[i]~status[3]=revision,"revision floor"
  end
  elapsed=time("E")
  sum+=elapsed
  fastest=min(fastest,elapsed)
  slowest=max(slowest,elapsed)
end
say "PASS" checks "local publish/flip/ACME assertions"
say "LOCAL 100 sequential three-view publish-to-last-wire-answer trials (s): mean" format(sum/100,,6) "min" format(fastest,,6) "max" format(slowest,,6)
exit 0
query: procedure
  use strict arg name,typ
  return .DnsWire~header("1234"x,256,1,0,0,0)||.DnsWire~encodeName(name)||d2c(typ,2)||"0001"x
positive: procedure
  use strict arg packet,name,typ,ttl,value
  return .DnsWire~header(left(packet,2),34048,1,1,0,0)||substr(packet,13)||.DnsWire~rr(.DnsWire~encodeName(name),typ,ttl,value)
offer: procedure
  use strict arg rev,epoch,base,name,target,acme,token
  records=base~copy
  records~append(.DnsRdata~record(name,"CNAME",30,.array~of(target)))
  if token<>.nil then records~append(.DnsRdata~record(acme,"TXT",60,.array~of(token)))
  e=.directory~new
  e["zone"]="example.test."; e["epoch"]=epoch; e["revision"]=rev; e["holder"]="lab-main"
  e["digest"]=right(d2x(rev),64,"0"); e["records"]=records
  return e
check: procedure expose checks
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  checks+=1
  return
::class LocalSource
::attribute offer
::method fetch
  expose offer
  return .array~of("OK",offer)
::class LocalVerifier
::method verifyCommitted
  use strict arg envelope
  return envelope
::class LocalDurable
::attribute enabled
::method init
  expose enabled
  enabled=.true
::method persistVerified
  expose enabled
  use strict arg verified
  return enabled
::requires "DnsActiveView.cls"
::requires "DnsControl.cls"
::requires "DnsRdata.cls"
