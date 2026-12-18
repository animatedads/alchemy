/* Virtual monotonic clock and instrumented transport; no network needed. */
parse arg .
q = "12340100000100000000000003777777076578616D706C6504746573740000010001"x
packet = d2c(length(q),2)||q
snap = .DnsLabLoader~load("fixtures/lab.zone")
expected = snap~answer(q,.true)
expected = d2c(length(expected),2)||expected
test = .DnsBoundedTcpSession~new(100,250,2)
p = .MockPeer~new(packet||packet||packet,0,20,1)
r = test~serve(p,snap)
call check r[1]=="QUERY-LIMIT" & r[2]==2 & p~output==expected||expected, "quota / fragments"
p = .MockPeer~new(packet,60,1,0)
r = test~serve(p,snap)
call check r[1]=="READ-END" & r[2]==0 & p~output=="", "absolute prefix deadline"
p = .MockPeer~new(packet,20,2,0)
r = test~serve(p,snap)
call check r[1]=="READ-END" & r[2]==0 & p~output=="", "absolute body deadline"
p = .MockPeer~new(packet,1,1000,100)
r = test~serve(p,snap)
call check r[1]=="WRITE-END" & r[2]==0, "bounded writer"
p = .MockPeer~new("000B"x,0,1000,0)
r = test~serve(p,snap)
call check r[1]=="INVALID" & r[2]==0, "short DNS frame"
p = .MockPeer~new("",0,1000,0)
r = test~serve(p,snap)
call check r[1]=="READ-END" & r[2]==0, "EOF"
p = .MockPeer~new(packet||packet||packet||packet,30,1000,10)
r = .DnsBoundedTcpSession~new(100,150,9)~serve(p,snap)
call check r[1]=="READ-END" & r[2]==2 & p~output==expected||expected, "lifetime across frames"
p = .MockPeer~new(packet,0,1000,0)
r = test~serve(p,snap)
call check r[1]=="READ-END" & r[2]==1 & p~output==expected, "complete then EOF"
/* Actual ActiveView with explicitly lab-only verification/durability doubles.
   Nudge replacement and withdrawal occur between queries on the same stream. */
file = .stream~new("fixtures/lab.zone")
file~open("READ")
zone = strip(file~linein)
records = .array~new
do while file~lines > 0
  records~append(strip(file~linein))
end
file~close
view = .DnsActiveView~new(zone,.LabVerifier~new,.LabStore~new)
offer = .directory~new
offer["zone"] = zone; offer["epoch"] = 1; offer["revision"] = 1
offer["holder"] = "lab"; offer["digest"] = copies("A",64); offer["records"] = records
call check view~install(offer)=="INSTALLED", "initial active view"
old = view~answer(q,.true)
offer = offer~copy
offer["revision"] = 2; offer["digest"] = copies("B",64)
changed = records~copy
changed[5] = "www.example.test. 1 120 c0000214"
offer["records"] = changed
nextSnap = .DnsSnapshot~new(zone,changed)
newReply = nextSnap~answer(q,.true)
call check old<>newReply, "distinct generations"
p = .FlipPeer~new(packet||packet||packet,0,1000,0)
p~view = view
p~offer = offer
r = .DnsBoundedTcpSession~new(100,250,5)~serve(p,view)
call check r[1]=="NO-ANSWER" & r[2]==2, "withdrawal on persistent connection"
call check p~output==d2c(length(old),2)||old||d2c(length(newReply),2)||newReply, "generation picked for each frame"
say "PASS 12 bounded TCP contract and active-generation assertions"
exit 0
check: procedure
  use strict arg assertion,label
  if \assertion then do; say "FAIL" label; exit 1; end
return
::requires "DnsBoundedTcpSession.cls"
::requires "DnsLabLoader.cls"
::requires "DnsActiveView.cls"
::class MockPeer
::attribute output get
::method init
  expose input output clock wait chunkSize writeWait
  use strict arg input,wait,chunkSize,writeWait
  output = ""
  clock = 100000000000
::method nowMs
  expose clock
  return clock
::method readBefore
  expose input clock wait chunkSize
  use strict arg n,dl
  numeric digits 20
  clock += wait
  if clock >= dl | input=="" then return .nil
  size = min(n,chunkSize,length(input))
  r = left(input,size)
  input = substr(input,size+1)
  return r
::method writeBefore
  expose output clock writeWait
  use strict arg bytes,dl
  numeric digits 20
  clock += writeWait
  if clock >= dl then return .false
  output ||= bytes
  return .true

::class FlipPeer subclass MockPeer
::attribute view
::attribute offer
::method init
  expose reads
  forward class (super) continue
  reads = 0
::method readBefore
  expose reads view offer
  use strict arg n,dl
  reads += 1
  if reads=3 then do
    if view~install(offer)<>"INSTALLED" then raise syntax 88.900 array("Test install failed")
  end
  if reads=5 then view~withdraw
  return self~readBefore:super(n,dl)
::class LabVerifier
::method verifyCommitted
  use strict arg offer
  return offer
::class LabStore
::method persistVerified
  use strict arg offer
  return .true
