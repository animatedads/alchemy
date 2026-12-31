/* unit_umi_big.rex WORK -- the bigger transfer, down and up (dev70): on the real ooRexx guest over the banks.
   Architecture: Tom Dyer (30 Dec 2026: "Need bigger grid transfer for up and down paths").  Guest: ChatGPT; its frame of
   14 MiB (rexxos_micro_mi dev39) and this test: Claude (Opus 5.6), grid chat.   Settings: as unit_umi_bank.rex. */
parse arg work .
pass=0; fail=0
call gridInstallCrypto
call SysMkDir work
nl="0a"x; mib=1048576
h=.UmiNativeHost~new("G.1", work"/g1", 16); ignore=h~start

/* down: programs.  30000 routines are 1.5 MB of real code, read and compiled by the guest */
b=.mutableBuffer~new
do i=1 to 30000; b~append(nl"::routine r"i "public"nl"  use arg a"nl"  return a +" i nl); end
p=b~string
h~provide(.UmiProvision~new~heap(256))
t=time("E"); r=h~run(h~load(p), "r29999", "J", 1, 1, 1, 120000); call check r~output==30000, "a program of" p~length "bytes, 30000 routines, its last but one called:" r~string~left(60) format(time("E")-t,,1)"s"
h~provide(.UmiProvision~new~heap(64))
p=nl"::routine len public"nl"  use arg a; return a~length a~right(3)"nl"/*"copies("0123456789abcdef", 12*65536)"*/"nl
t=time("E"); r=h~run(h~load(p), "len", "J", 1, 1, copies("a", mib-3)"end", 120000); call check r~output==mib "end", "a program of" p~length "bytes and an argument of 1 MiB:" r~string~left(60) format(time("E")-t,,1)"s"
r=h~run(h~load(p), "len", "J", 1, 1, copies("a", 3*mib), 60000); call check r~status=="REFUSED" & r~msg~pos("make a frame of")>0, "more than one frame holds is refused before a guest starts:" r~msg

/* up: results */
s=nl"::routine big public"nl"  use arg n; return copies('0123456789abcdef', n)"nl"::routine rev public"nl"  use arg a; return a~reverse"nl
r=h~run(h~load(s), "big", "J", 1, 1, 13*65536, 60000); call check r~ok & r~output==copies("0123456789abcdef", 13*65536), "a result of 13 MiB, every byte right:" r~status r~output~length r~msg
r=h~run(h~load(s), "big", "J", 1, 1, 14*65536, 60000); call check r~status=="CRASHED" & r~msg~pos("over the 14 MiB")>0, "a result that does not fit with its header:" r~msg
r=h~run(h~load(s), "big", "J", 1, 1, 15*65536, 60000); call check r~status=="CRASHED" & r~msg~pos("over 14 MiB")>0, "a result of 15 MiB:" r~msg
a=copies(xrange(), 6*4096); r=h~run(h~load(s), "rev", "J", 1, 1, a, 60000); call check r~ok & r~output==a~reverse, "6 MiB down and 6 MiB up in one run, every byte value:" r~status r~output~length r~msg

/* slots: an input used where it lies, and outputs beyond the 8 MiB of before */
q=.UmiProvision~new~heap(64); data=copies(xrange(), 24*1024); q~input("in/data", data); q~output("out/copy", 6*mib); q~output("out/tail", 6*mib); q~work("work/x", 3*mib)
h~provide(q)
s=nl"::routine copy public"nl"  x=.umifiles~read('in/data'); .umifiles~write('out/copy', x); .umifiles~write('work/x', x~left(100)); .umifiles~write('out/tail', x~reverse); return x~length"nl
r=h~run(h~load(s), "copy", "J", 1, 1, "", 60000); call check r~output==6*mib & h~collect("out/copy")==data & h~collect("out/tail")==data~reverse, "an input of 6 MiB, two outputs of 6 MiB:" r~status r~output r~msg
q=.UmiProvision~new; q~output("out/a", 6*mib); q~output("out/b", 3*mib); h~provide(q)
r=h~run(h~load(s), "copy", "J", 1, 1, "", 60000); call check r~status=="REFUSED" & r~msg~pos("this guest has 8388608")>0, "9 MiB of slots without a heap from the parent:" r~msg

/* while it runs: messages of up to 32 MiB each way, 1 MiB at a time */
svc=.BigService~new; h~provide(.UmiProvision~new~heap(192))
s=nl"::routine echo public"nl"  use arg n; x=copies('0123456789abcdef', n%16)||'z'~copies(n//16); drop y; y=.umiservice~call('ECHO', x); return y~length (y==x)"nl|| ,
  "::routine get public"nl"  use arg n; y=.umiservice~call('GET', n); return y~length y~left(4) y~right(4)"nl|| ,
  "::routine put public"nl"  use arg n; return .umiservice~call('PUT', copies('ab', n/2))"nl
do n over .array~of(1, mib-20, mib-14, mib-13, mib-12, mib-9, mib-8, mib-7, mib, 2*mib-13, 5*mib+1)       /* around the edges of 1 MiB */
  r=h~run(h~load(s), "echo", "J", 1, 1, n, 60000, "", svc); call check r~output==n 1, "a message of" n "bytes there and back:" r~status r~output r~msg
end
t=time("E"); r=h~run(h~load(s), "get", "J", 1, 1, 32*mib, 120000, "", svc); call check r~output=="33554432 aaaa end.", "32 MiB from the MI:" r~status r~output r~msg format(time("E")-t,,1)"s"
t=time("E"); r=h~run(h~load(s), "put", "J", 1, 1, 32*mib, 120000, "", svc); call check r~output=="got 33554432", "32 MiB to the MI:" r~status r~output r~msg format(time("E")-t,,1)"s"
r=h~run(h~load(s), "get", "J", 1, 1, 32*mib+1, 120000, "", svc); call check r~status=="REXX_ERROR" & r~msg~pos("more than 33554432")>0, "one byte more is an error for the job:" r~msg
r=h~run(h~load(s), "put", "J", 1, 1, 32*mib+2, 120000, "", svc); call check r~status=="REFUSED" & r~msg~pos("more than 33554432")>0, "a request over 32 MiB ends the run:" r~msg
h~stop
address system "chmod -R u+w '"work"'; rm -rf -- '"work"'"
say "RESULT pass="pass "fail="fail
exit (fail>0)
check:
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end
  return
::class BigService
::method umiOps
  return "ECHO GET PUT"
::method umiService
  use strict arg op, data
  select case op
    when "ECHO" then return data
    when "GET" then return copies("a", data-4)"end."
    when "PUT" then return "got" data~length
  end
::requires "UmiNativeHost.cls"
::requires "UmiProvision.cls"
::requires "GridEmulator.cls"
