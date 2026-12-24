/* unit_umi.rex -- the parent MI's UmiHost against the emulator's stand-in µMI guest (bin/umi-guest.rex).
   rexxos_grid_emulator v0.1-dev24; dev30: service requests.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 13 Dec 2026. */
pass=0; fail=0
call gridInstallCrypto
base=value("TMPDIR",,"ENVIRONMENT"); if base=="" then base="/tmp"
dir=base"/grid-emu.umi."SysQueryProcess("PID")
h=.UmiHost~new("MI1.u1", dir, 16)
g=h~start
call check g==1 & h~alive, "generation 1 started, guest alive (OS process" h~pid")"
call check \hasNetwork(h~pid), "the guest has no network: only a loopback, and it is down"
src="::routine work public"||"0a"x||"  use arg a, job, step"||"0a"x||"  return job':'step':'reverse(a)"||"0a"x|| ,
    "::routine fail public"||"0a"x||"  return 1/0"||"0a"x|| ,
    "::routine big public"||"0a"x||"  use arg a"||"0a"x||"  return copies(a, 100000)"||"0a"x|| ,
    "::routine hang public"||"0a"x||"  call SysSleep 30"||"0a"x||"  return 'late'"||"0a"x
sha=h~load(src)
r=h~run(sha, "work", "J1.P1", 7, 1, "abc", 5000)
call check r~ok & r~output=="J1.P1:7:cba" & r~gen==1 & r~digest==umiSha("J1.P1:7:cba"), "RUN returns the routine's result through the bulk OUT half, with the parent's own digest ("r~string")"
r=h~run(sha, "big", "J1.P1", 8, 1, "0123456789", 5000)
call check r~ok & r~output~length=1000000, "a 1 MB result comes back whole, hash checked"
r=h~run(sha, "fail", "J1.P1", 9, 1, "", 5000)
call check r~status=="REXX_ERROR" & r~code~left(2)=="42" & h~gen==1, "a Rexx error in the work is reported, the generation lives on ("r~code r~msg")"
r=h~run(sha, "hang", "J1.P1", 10, 1, "", 800)
call check r~status=="DEADLINE" & h~gen==2 & h~alive, "past its deadline the RUN is cancelled by the parent: stopped, generation 2"
call check h~diagnostics(1)~pos("deadline 800 ms")>0, "the parent kept generation 1's diagnostics"
r=h~run(sha, "work", "J1.P1", 10, 2, "x", 5000)
call check r~status=="REFUSED" & r~msg~pos("not loaded")>0, "a new generation holds nothing: the package must be loaded again"
sha=h~load(src)
/* the guest dies in the middle of a RUN (an overflow, a crash): the parent sees it without the guest's help */
t=.Killer~new; t~kill(h~pid, 0.3)
r=h~run(sha, "hang", "J1.P1", 11, 1, "", 10000)
call check r~status=="CRASHED" & h~gen==3 & h~alive, "the guest killed mid-RUN: CRASHED, generation 3 started"
/* a hijacked guest: a forged reply for an old generation, and a reply with a lying hash */
sha=h~load(src)
call umiPublish dir"/out.2.9", "v=1"||"0a"x||"gen=2"||"0a"x||"inv=9"||"0a"x||"status=OK"||"0a"x||"code="||"0a"x||"msg="||"0a"x||"out_off=0"||"0a"x||"out_len=0"||"0a"x||"out_sha256="||"0a"x||"steps=0"||"0a"x
r=h~run(sha, "work", "J1.P1", 12, 1, "ok", 5000)
call check r~ok & r~gen==3, "a stale completion from generation 2 is ignored; the current RUN answers"
call forgeNext dir, h~gen, 3, "status=OK"||"0a"x||"code="||"0a"x||"msg="||"0a"x||"out_off=0"||"0a"x||"out_len=0"||"0a"x||"out_sha256="copies("0", 64)||"0a"x||"steps=0"
r=h~run(sha, "hang", "J1.P1", 13, 1, "", 5000)
call check r~status=="REFUSED" & r~msg~pos("does not match")>0 & h~gen==4, "a reply whose output does not match its hash is refused, and the guest restarted ("r~msg")"
sha=h~load(src)
call forgeNext dir, h~gen, 2, "status=OK"||"0a"x||"rm=-rf /"
r=h~run(sha, "hang", "J1.P1", 14, 1, "", 5000)
call check r~status=="REFUSED" & r~msg~pos("unknown or repeated")>0 & h~gen==5, "a reply with a field the protocol has not got is refused ("r~msg")"
sha=h~load(src)
call forgeNext dir, h~gen, 2, "status=OK"||"0a"x||"code="||"0a"x||"msg="||"0a"x||"out_off=00"||"0a"x||"out_len=0"||"0a"x||"out_sha256="||"0a"x||"steps=0"
r=h~run(sha, "hang", "J1.P1", 14, 2, "", 5000)
call check r~status=="REFUSED" & r~msg~pos("canonical")>0, "a reply with a leading-zero number is refused ("r~msg")"
sha=h~load(src)
call forgeNext dir, h~gen, 2, "status=DEADLINE"||"0a"x||"code="||"0a"x||"msg="||"0a"x||"out_off=0"||"0a"x||"out_len=0"||"0a"x||"out_sha256="||"0a"x||"steps=0"
r=h~run(sha, "hang", "J1.P1", 14, 3, "", 5000)
call check r~status=="REFUSED" & r~msg~pos("may give")>0, "a guest may not claim DEADLINE or CRASHED: only the parent gives those ("r~msg")"
sha=h~load(src)
call forgeNext dir, h~gen, 2, "status=OK"||"0a"x||"code="||"0a"x||"msg="||"0a"x||"out_off=8388600"||"0a"x||"out_len=100"||"0a"x||"out_sha256="||"0a"x||"steps=0"
r=h~run(sha, "hang", "J1.P1", 14, 4, "", 5000)
call check r~status=="REFUSED" & r~msg~pos("outside the bulk OUT half")>0, "a reply pointing past its half is refused before any read ("r~msg")"
r=h~run(sha, "work", "J1.P1", 14, 0, "", 5000)
call check r~status=="REFUSED" & r~msg~pos("mailbox.abi")>0, "attempt 0 is refused before anything is sent"
sha=h~load(src)
call forgeNext dir, h~gen, 2, copies("x", 5000)
r=h~run(sha, "hang", "J1.P1", 15, 1, "", 5000)
call check r~status=="REFUSED" & r~msg~pos("more than 4096")>0, "an oversized reply is refused unread ("r~msg")"
call check h~restarts>=8, "every broken reply restarted the guest: a guest that breaks the protocol may be hijacked"
/* dev30: the one door out of the µMI: a service request (ABI 2: up), the parent's answer (down) */
svc=.EchoService~new
src2="::routine ask public"||"0a"x||"  use arg a, job, step"||"0a"x||"  return .umiservice~call('ECHO', a)'+'.umiservice~call('ECHO', 'again')"||"0a"x|| ,
     "::routine askfail public"||"0a"x||"  return .umiservice~call('FAIL', 'x')"||"0a"x|| ,
     "::routine askslow public"||"0a"x||"  return .umiservice~call('SLOW', 'x')"||"0a"x|| ,
     "::routine askbad public"||"0a"x||"  return .umiservice~call('RM', '/')"||"0a"x
sha=h~load(src2); g0=h~gen
r=h~run(sha, "ask", "J1.P1", 20, 1, "abc", 5000, "", svc)
call check r~ok & r~output=="cba+niaga", "two service requests in one RUN, each answered by the parent ("r~output")"
r=h~run(sha, "askfail", "J1.P1", 21, 1, "", 5000, "", svc)
call check r~status=="REXX_ERROR" & r~msg~pos("refused by the test service")>0 & h~gen==g0, "the parent's own refusal comes back as the job's Rexx error; not a breach, the generation lives ("r~msg")"
r=h~run(sha, "askslow", "J1.P1", 22, 1, "", 1000, "", svc)
call check r~ok, "1.5 s the parent spends serving does not count against a 1 s deadline: the guest's own time does"
r=h~run(sha, "askbad", "J1.P1", 23, 1, "", 5000, "", svc)
call check r~status=="REFUSED" & r~msg~pos("is not offered")>0 & h~gen==g0+1, "an operation the parent does not offer is a breach: REFUSED, guest restarted ("r~msg")"
sha=h~load(src2)
r=h~run(sha, "ask", "J1.P1", 24, 1, "abc", 5000)
call check r~status=="REFUSED" & r~msg~pos("no service granted")>0, "a service request in a RUN given no service is a breach ("r~msg")"
sha=h~load(src2)
nx=h~inv+1
call umiPublish dir"/svcdata."h~gen"."nx".1", "abc"
call umiPublish dir"/svc."h~gen"."nx".1", "v=1"||"0a"x||"gen="h~gen||"0a"x||"inv="nx||"0a"x||"seq=1"||"0a"x||"op=ECHO"||"0a"x||"data_len=3"||"0a"x||"data_sha256="copies("0", 64)||"0a"x
r=h~run(sha, "ask", "J1.P1", 25, 1, "abc", 5000, "", svc)
call check r~status=="REFUSED" & r~msg~pos("does not match its SHA-256")>0, "a request whose data does not match its digest is refused, data read once ("r~msg")"
sha=h~load(src2)
nx=h~inv+1
call umiPublish dir"/svc."h~gen"."nx".1", "v=1"||"0a"x||"gen="h~gen||"0a"x||"inv="nx||"0a"x||"seq=2"||"0a"x||"op=ECHO"||"0a"x||"data_len=0"||"0a"x||"data_sha256="umiSha("")||"0a"x
r=h~run(sha, "ask", "J1.P1", 26, 1, "abc", 5000, "", svc)
call check r~status=="REFUSED" & r~msg~pos("awaited")>0, "a request out of sequence is refused ("r~msg")"
h~stop
call check \h~alive, "stopped"
address system "rm -rf '"dir"'"
say "RESULT pass="pass "fail="fail "restarts="h~restarts
exit (fail>0)
check:
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end
  return
hasNetwork: procedure
  use arg pid
  address system "nsenter -t" pid "-n ip -o link 2>/dev/null | grep -v 'lo:' | grep -q . " with output stem o.
  if rc=0 then return .true
  address system "nsenter -t" pid "-n ip -o link 2>/dev/null | grep 'lo:' | grep -q 'state UP'"
  if rc=0 then return .true
  /* nsenter may be refused here (no privilege): then read the namespace link itself */
  address system "test ""$(readlink /proc/"pid"/ns/net)"" = ""$(readlink /proc/self/ns/net)"""
  return rc=0
forgeNext: procedure     /* write the reply the guest is about to be asked for, before it can: a hijacked guest */
  use arg dir, g, invNext, body
  call umiPublish dir"/out."g"."invNext, "v=1"||"0a"x||"gen="g||"0a"x||"inv="invNext||"0a"x||body||"0a"x
  return
::class EchoService          /* dev30: what a test run may ask of its parent */
::method umiOps
  return "ECHO FAIL SLOW"
::method umiService
  use strict arg op, data
  if op=="FAIL" then raise syntax 93.900 array("refused by the test service")
  if op=="SLOW" then do; call SysSleep 1.5; return "slow"; end
  return reverse(data)
::class Killer
::method kill
  use strict arg pid, after
  reply
  call SysSleep after
  ignore=SysKill(-pid, 9); ignore=SysKill(pid, 9)
::requires "UmiHost.cls"
::requires "GridEmulator.cls"
