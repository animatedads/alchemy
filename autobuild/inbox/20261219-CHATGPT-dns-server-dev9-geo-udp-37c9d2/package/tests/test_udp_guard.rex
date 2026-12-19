/* Architecture: Tom Dyer. Verification: ChatGPT. Deterministic test clock. */
snap=.DnsLabLoader~load("fixtures/lab.zone")
audit=snap~amplification
checks=0
call check audit~items=3,"three transport bounds"
call check audit[1][1]=="UDP512" & audit[2][1]=="UDP1232" & audit[3][1]=="TCP","bound modes"
call check audit[1][5]<=512 & audit[2][5]<=1232,"UDP bound caps"
call check audit[2][5]>audit[2][4]*8,"fixture includes high amplification"
call check audit[3][5]>=audit[3][4],"TCP bound"
prior=audit[2][5]
audit[2][5]=1
call check snap~amplification[2][5]=prior,"report detached"
audit=snap~amplification
f=.stream~new("fixtures/wire_vectors.tsv")
f~open("READ")
vectors=0
do while f~lines>0
  parse value f~linein with label mode request expected
  q=x2c(request)
  if expected=="DROP" then iterate
  a=x2c(expected)
  if mode=="TCP" then row=audit[3]
  else do
    parsed=.DnsWire~parse(q)
    if parsed<>.nil then do
      if parsed["edns"] then row=audit[2]
      else row=audit[1]
    end
    else row=audit[1]
  end
  if length(a)*row[4]>length(q)*row[5] then do
    say "FAIL compile-time bound:" label
    exit 1
  end
  vectors+=1
  if label=="A_mixed_case" then do; aQuery=q; aReply=a; end
  if label=="EDNS_large" then do; largeQuery=q; largeReply=a; end
end
f~close
call check vectors>100,"independent wire vectors covered by bounds"
call check .DnsUdpGuard~prefixKey("4","192.0.2.1")==.DnsUdpGuard~prefixKey("4","192.0.2.254"),"IPv4 /24"
call check .DnsUdpGuard~prefixKey("4","192.0.2.1")\==.DnsUdpGuard~prefixKey("4","192.0.3.1"),"distinct IPv4 prefixes"
call check .DnsUdpGuard~prefixKey("6","2001:db8:0:1::1")==.DnsUdpGuard~prefixKey("6","2001:0DB8:0000:0001:0:0:0:FFFF"),"IPv6 canonical /64"
call check .DnsUdpGuard~prefixKey("6","2001:db8:0:1::1")\==.DnsUdpGuard~prefixKey("6","2001:db8:0:2::1"),"distinct IPv6 prefixes"
call check .DnsUdpGuard~prefixKey("6","::ffff:192.0.2.42")==.DnsUdpGuard~prefixKey("4","192.0.2.3"),"mapped address same bucket"
call check .DnsUdpGuard~prefixKey("6","invalid")==.nil,"no name resolution"
guard=.DnsUdpGuard~new(1,2,100,100,65536,8)
call check guard~filter("4","192.0.2.1",aQuery,aReply,0)==aReply,"below limit"
call check guard~filter("4","192.0.2.2",aQuery,aReply,0)==aReply,"same prefix shared"
call check guard~filter("4","192.0.2.3",aQuery,aReply,0)==.nil,"prefix burst exhausted"
call check guard~filter("4","192.0.3.1",aQuery,aReply,0)==aReply,"distinct prefix independent"
call check guard~filter("4","192.0.2.1",aQuery,aReply,0.5)==.nil,"fractional refill below credit"
call check guard~filter("4","192.0.2.1",aQuery,aReply,1)==aReply,"refill one credit"
call check guard~filter("4","192.0.2.1",aQuery,aReply,0)==.nil,"rollback fails closed"
call check guard~filter("4","192.0.2.1",aQuery,aReply,-1)==.nil,"negative clock rejected"
call check guard~filter("4","192.0.2.1",aQuery,aReply,"bad")==.nil,"invalid clock rejected"
call check guard~filter("4","192.0.2.1",aQuery,.nil,2)==.nil,"engine drop preserved"
call check guard~filter("4","not-an-address",aQuery,aReply,2)==.nil,"bad address fails closed"
call check guard~filter("4","192.0.2.1",aQuery,copies("x",1233),2)==.nil,"oversize impossible reply refused"
g=.DnsUdpGuard~new(10,10,1,2,65536,8)
call check g~filter("6","2001:db8:1::1",aQuery,aReply,0)==aReply,"IPv6 valid"
call check g~filter("6","2001:db8:2::1",aQuery,aReply,0)==aReply,"global second credit"
call check g~filter("4","192.0.2.1",aQuery,aReply,0)==.nil,"aggregate across families"
call check g~filter("4","192.0.2.1",aQuery,aReply,1)==aReply,"global refill"
g=.DnsUdpGuard~new(1,1,1,2,65536,8)
call check g~filter("4","192.0.2.1",aQuery,aReply,0)==aReply,"first credit"
call check g~filter("4","192.0.2.2",aQuery,aReply,0)==.nil,"same prefix blocked"
call check g~filter("4","192.0.3.1",aQuery,aReply,0)==aReply,"blocked prefix did not spend global credit"
g=.DnsUdpGuard~new(1,1,100,100,1,8)
call check g~filter("4","192.0.2.1",aQuery,aReply,0)==aReply,"collision slot initial"
call check g~filter("6","2001:db8::1",aQuery,aReply,0)==.nil,"collision does not reset bucket"
call check g~stats[5]=1 & g~stats[6]=1,"fixed capacity"
do i=1 to 1000
  address="2001:db8:"||d2x(i)||"::1"
  call check g~filter("6",address,aQuery,aReply,0)==.nil,"source rotation does not evade bounded bucket"
end
call check g~stats[5]=1,"no churn allocation"
g=.DnsUdpGuard~new(10,10,10,10,1024,8)
call check length(largeReply)>8*length(largeQuery),"large response exceeds policy"
small=g~filter("6","::1",largeQuery,largeReply,0)
call check small<>.nil,"ratio limit causes TC, not lost positive reply"
call check length(small)<=length(largeQuery),"TC cannot amplify wire payload"
call check c2d(substr(small,3,2))=c2d(substr(largeReply,3,2))+512,"TC added without corrupting flags"
call check substr(small,5,8)=="0001000000000001"x,"one question, no answer/authority, one OPT"
call check substr(small,13)==.DnsWire~parse(largeQuery)["question"]||.DnsWire~opt(),"question and fresh OPT exact"
call check g~stats[1]=1 & g~stats[3]=1,"truncation counter"
g=.DnsUdpGuard~new(1,2,1,2,1024,100)
call check g~filter("4","192.0.2.1",largeQuery,largeReply,0)==.nil,"byte-heavy reply exceeds credit burst"
g=.DnsUdpGuard~new(1,10,1,10,1024,100)
call check g~filter("4","192.0.2.1",largeQuery,largeReply,0)==largeReply,"large reply under explicitly raised policy"
call check g~filter("4","192.0.2.1",largeQuery,largeReply,0)==.nil,"weighted byte budget consumed"
st=g~stats
st[1]=999
call check g~stats[1]=1,"stats detached"
/* The listener-facing UDP path cannot accidentally omit the guard. */
guard=.DnsUdpGuard~new(10,10,10,10,1024,8)
view=.DnsGuardResponderTestView~new(snap)
responder=.DnsGuardedUdpResponder~new(view,guard)
answer=responder~reply("4","192.0.2.20",aQuery,0)
call check answer==aReply,"composed responder returns active-view answer through guard"
src=view~source
call check src[1]=="4" & src[2]=="192.0.2.20","IPv4 transport source passed to geo view"
answer=responder~reply("6","2001:db8::20",largeQuery,0)
call check answer\=.nil,"composed responder preserves large answer with safe TC fallback"
src=view~source
call check src[1]=="6" & src[2]=="2001:db8::20","IPv6 transport source passed to geo view"
call check c2d(substr(answer,3,2))=c2d(substr(largeReply,3,2))+512,"composed responder applies TC fallback"
call check responder~stats[3]=1,"composed responder exposes detached guard telemetry"
say "PASS" checks "UDP guard/amplification assertions including 1000 rotating prefixes and" vectors "independent response bounds"
exit 0
check: procedure expose checks
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  checks+=1
  return
::class DnsGuardResponderTestView
::method init
  expose snapshot family address
  use strict arg snapshotArg
  snapshot=snapshotArg; family=""; address=""
::method answerFrom
  expose snapshot family address
  use strict arg packet,tcp,family,address
  return snapshot~answer(packet,tcp)
::method source
  expose family address
  return .array~of(family,address)

::requires "DnsLabLoader.cls"
::requires "DnsUdpGuard.cls"
::requires "DnsGuardedUdpResponder.cls"
