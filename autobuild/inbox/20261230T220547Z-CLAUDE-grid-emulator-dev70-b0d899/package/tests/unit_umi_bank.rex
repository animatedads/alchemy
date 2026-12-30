/* unit_umi_bank.rex WORK -- the parent MI's UmiNativeHost over the DOWN/UP banks: each invocation a real QEMU guest
   running ChatGPT's genuine native ooRexx (the pinned Standard 16/40 bundle), booted from a preloaded template (dev35).
   Architecture: Tom Dyer.  Guest and commissioning layout: ChatGPT (dev38 candidate).  QEMU cut and µMI BIOS 3: Muse.
   Coding: Claude (Opus 5.5), 15 Dec 2026.
   The settings come from the caller: GRID_UMI_GUEST=bank, GRID_UMI_BANK_BUNDLE, GRID_UMI_QEMU, GRID_UMI_ACCEL,
   GRID_UMI_BOOT (and GRID_UMI_BIOS or GRID_UMI_FIRMWARE).  The hostile checks use a fake QEMU (a shell script)
   that writes into UP what a hijacked guest could. */
parse arg work .
pass=0; fail=0
call gridInstallCrypto
if work=="" then work=value("TMPDIR",,"ENVIRONMENT")"/grid-emu.umib."SysQueryProcess("PID")
call SysMkDir work
say "bank:" value("GRID_UMI_ACCEL",,"ENVIRONMENT") value("GRID_UMI_BOOT",,"ENVIRONMENT") value("GRID_UMI_QEMU",,"ENVIRONMENT")

h=.UmiNativeHost~new("B1.u1", work"/b1", 16)
g=h~start
call check h~backend~pos("4124556d45224782")>0, "backend:" h~backend
src="0a"x"::routine work public"||"0a"x||"  use arg a, job, step"||"0a"x||"  say 'hello from' job"||"0a"x||"  return job':'step':'reverse(a)"||"0a"x|| ,
  "::routine fail public"||"0a"x||"  return 1/0"||"0a"x|| ,
  "::routine spin public"||"0a"x||"  do forever; end"||"0a"x|| ,
  "::routine json public"||"0a"x||"  use arg a"||"0a"x||"  j=.json~new; return j~fromJSON(a)~items"||"0a"x||"::requires 'json.cls'"||"0a"x
/* dev68: the message slot (ABI 2, service pages): a running job asks its MI and gets an answer, on the real guest */
nl="0a"x; svc=.TalkService~new
ms=nl"::routine echo public"nl"  use arg n; x=.umiservice~call('ECHO', copies('ab', n)); y=.umiservice~call('ECHO', ''); return x~length (x==copies('ab', n)) (y=='')"nl|| ,
  "::routine bytes public"nl"  return .umiservice~call('ECHO', xrange())==xrange()"nl|| ,
  "::routine many public"nl"  do i=1 to 300; if .umiservice~call('ECHO', i)\==i~string then return 'wrong' i; end; return 'all'"nl|| ,
  "::routine bad public"nl"  signal on syntax; .umiservice~call('FAIL', 'x'); return 'none'; syntax: return condition('O')~message~string .umiservice~call('ECHO', 'and on')"nl|| ,
  "::routine other public"nl"  return .umiservice~call('OTHER', 1)"nl"::routine big public"nl"  return .umiservice~call('BIG', 1)~length"nl"::routine slow public"nl"  return .umiservice~call('SLOW', 1)"nl"::routine none public"nl"  return .umiservice"nl
hm=.UmiNativeHost~new("T.1", work"/t1", 16); ignore=hm~start; sm=hm~load(ms)
do v over .array~of(1, 2040, 2044, 2045, 2046, 4092, 50000)       /* around the edges of 4096 bytes */
  r=hm~run(sm, "echo", "J", 1, 1, v, 60000, "", svc); call check r~output==2*v "1 1", "a message of" 2*v "bytes there and back:" r~status r~output r~msg
end
r=hm~run(sm, "bytes", "J", 1, 1, "", 60000, "", svc); call check r~output==1, "every byte value"
te=time("E"); r=hm~run(sm, "many", "J", 1, 1, "", 60000, "", svc); call check r~output=="all", "300 messages in one run," format((time("E")-te)*1000/300,,1) "ms each, with the start of the guest"
r=hm~run(sm, "bad", "J", 1, 1, "", 60000, "", svc); call check r~output~pos("service FAIL: 42.3")>0 & r~output~pos("and on")>0, "an error of the MI's side is a Rexx error in the job, which goes on:" r~output
r=hm~run(sm, "slow", "J", 1, 1, "", 1500, "", svc); call check r~output=="late", "the time the MI takes for its answer is not the job's:" r~status r~output "after 3 s, with 1.5 s allowed"
r=hm~run(sm, "other", "J", 1, 1, "", 60000, "", svc); call check r~status=="REFUSED" & r~msg~pos("not offered")>0, "what the MI does not offer ends the run:" r~msg
r=hm~run(hm~load(ms), "none", "J", 1, 1, "", 60000); call check r~output==".UMISERVICE", "a run that was given no service has none:" r~output
hm~provide(.UmiProvision~new~heap(64)); sm=hm~load(ms); r=hm~run(sm, "echo", "J", 1, 1, 524288, 60000, "", svc); call check r~output=="1048576 1 1", "1 MiB there and back, with 64 MiB of heap:" r~status r~output r~msg
r=hm~run(sm, "echo", "J", 1, 1, 524289, 60000, "", svc); call check r~output=="1048578 1 1", "and more than 1 MiB (dev70; unit_umi_big.rex has the larger ones):" r~status r~output r~msg
r=hm~run(hm~load(ms), "big", "J", 1, 1, "", 60000, "", svc); call check r~output==8388609, "an answer over 8 MiB (dev70):" r~status r~output r~msg
hm~stop
/* dev68: stopped in its first moments, before this parent has read the child's number: nothing may live on */
ended=0; do n=1 to 16
  z=.UmiNativeHost~new("Z."n, work"/z"n, 16); ignore=z~start; m=.Message~new(z, "run", "I", z~load(src), "spin", "J1.P1", 1, 1, "", 60000); m~start
  call SysSleep n*4/1000; z~stop; r=m~result; if r~status=="STOPPED" then ended+=1
end
call SysSleep 0.3; address system "pgrep -fc -- '"work"/[z]'" with output stem left. error stem e.
call check ended=16 & left.1=0, "stopped at sixteen early moments: each STOPPED ("ended"), none lives on ("left.1")"
mark=.stream~new(work"/mark"); mark~open("write replace"); mark~charout("x")
z=.UmiNativeHost~new("Z.f", work"/zf", 16); ignore=z~start; m=.Message~new(z, "run", "I", z~load(src), "spin", "J1.P1", 1, 1, "", 60000); m~start; call SysSleep 0.5
address system "for p in $(pgrep -f -- '"work"/[z]f'); do ls -l /proc/$p/fd; done; true" with output stem fds. error stem e.; z~stop; ignore=m~result; held=0; seen=0
do i=1 to fds.0; if fds.i~pos(work"/mark")>0 then held+=1; if fds.i~pos("->")>0 then seen+=1; end; mark~close
call check seen>0 & held=0, "a child holds none of this parent's open files ("seen "of its own)"
sha=h~load(src)
t0=time("E")
r=h~run(sha, "work", "J1.P1", 7, 1, "abc", 60000)
call check r~ok & r~output=="J1.P1:7:cba" & r~digest==umiSha("J1.P1:7:cba"), "genuine ooRexx in a QEMU guest answers through UP; the parent's own digest ("r~string", "format(time("E")-t0,,2)"s)"
call check h~logs~at("JobOutput")["text"]=="hello from J1.P1"||"0a"x, "what the job says comes back in the frame as its JobOutput"
r=h~run(sha, "fail", "J1.P1", 8, 1, "", 60000)
call check r~status=="REXX_ERROR" & r~code=="42.3", "a Rexx error in the guest: REXX_ERROR" r~code
r=h~run(sha, "json", "J1.P1", 9, 1, "[1,2,3,4]", 60000)
call check r~ok & r~output==4, "json.cls in the guest (4 items)"
r=h~run(sha, "spin", "J1.P1", 10, 1, "", 4000)
call check r~status=="DEADLINE" & h~gen==g+1, "a job that never ends: DEADLINE, the QEMU process group killed by the parent ("r~msg")"
p=.UmiProvision~new; p~input("input/data", "abc"); p~work("work/temp", 64); p~output("output/result", 64); p~output("output/absent", 64)
h~provide(p)
s2="0a"x"::routine slots public"||"0a"x||"  use arg a"||"0a"x||"  x=.umifiles~read('input/data')"||"0a"x|| ,
  "  .umifiles~write('work/temp', x||a)"||"0a"x||"  .umifiles~append('work/temp', '!')"||"0a"x|| ,
  "  .umifiles~write('output/result', .umifiles~read('work/temp'))"||"0a"x||"  return .umifiles~size('work/temp')"||"0a"x
r=h~run(h~load(s2), "slots", "J1.P1", 11, 1, "XYZ", 60000)
call check r~ok & r~output==7 & h~collect("output/result")=="abcXYZ!" & h~collect("output/absent")=="", "slots through the banks: input read, work written, output collected:" h~collect("output/result")
h~stop

/* a pool of six bank µMIs, Tom Dyer's UmiJobs, 12 items: each a QEMU guest of its own */
jobs=.UmiJobs~new(.nil, "T1")
pl=.UmiPool~new("MI7", 6, work"/pool")
jobs~uMI(pl)
item="0a"x"::routine chunk public"||"0a"x||"  use arg a"||"0a"x||"  return a*a"||"0a"x
do n=1 to 12; ignore=jobs~addEntry(item, "chunk", n); end
t0=time("E"); jobs~start
do until jobs~completed = .true; jobs~wait; end
res=jobs~results; ok=(res~items==12)
do n=1 to 12; if res[n]\=n*n then ok=.false; end
call check ok & pl~host(1)~isA(.UmiNativeHost), "12 items on a pool of six bank µMIs, every result right, in" format(time("E")-t0,,1)"s"
pl~stop

/* hostile guests: a fake QEMU writes what a hijacked guest could; each refused or CRASHED, never trusted */
real=value("GRID_UMI_QEMU",,"ENVIRONMENT")
call fakeQemu work, "exit35", "exit 35"
r=fakeRun(work, "exit35")
call check r~status=="CRASHED" & r~msg~pos("QEMU exit 35")>0, "a guest that exits other than 33 is CRASHED ("r~msg")"
call fakeQemu work, "noready", "exit 33"
r=fakeRun(work, "noready")
call check r~status=="REFUSED" & r~msg~pos("without saying it was ready")>0, "a guest that exits 33 without readiness is refused ("r~msg")"
call fakeQemu work, "badhdr", 'ready; sleep 1; printf "\001\000\000\000\000\000\000\000" | dd of="$UP" bs=1 seek=4096 conv=notrunc status=none; exit 33'
r=fakeRun(work, "badhdr")
call check r~status=="REFUSED" & r~msg~pos("run header")>0, "an answer whose UP header is not this invocation's is refused ("r~msg")"
/* dev68: what a hijacked guest could write into the message slot: each ends the run by name */
do v over .array~of("gen \001 \002 0", "future \005 G 0", "long \001 G \377\377", "kind \001 G \000", "tail \001 G tail", "wide \001 G wide")
  parse var v n sq g l
  call fakeQemu work, "m"n, 'ready; while [ "$(dd if="$DOWN" bs=1 skip=4096 count=1 status=none | od -An -tu1 | tr -d " ")" = 0 ]; do sleep 0.02; done;' ,
    'dd if="$DOWN" of="$UP" bs=1 skip=4104 seek=12296 count=16 conv=notrunc status=none;' ,
    hostile(g, l) 'printf "'sq'" | dd of="$UP" bs=1 seek=12288 conv=notrunc status=none; sleep 20; exit 33'
  r=fakeRun(work, "m"n, .TalkService~new); call check r~status=="REFUSED" & r~msg~pos("message")>0, "the message slot, hostile" n":" r~msg
end
call value "GRID_UMI_QEMU", real, "ENVIRONMENT"; .UmiNativeHost~forget

/* dev40: the host-wide guest limit.  A pool of four µMIs whose fake QEMU counts the guests running at once: with
   GRID_UMI_MAX_GUESTS=2 never more than two, and two are used */
sd=work"/slots"
call value "GRID_UMI_SLOT_DIR", sd, "ENVIRONMENT"; call value "GRID_UMI_MAX_GUESTS", 2, "ENVIRONMENT"
call fakeQemu work, "conc", 'C="'work'/conc"; mkdir -p "$C"; touch "$C/$$"; ls "$C" | wc -l >> "'work'/conc.log"; sleep 0.3; rm -f "$C/$$"; exit 35'
call value "GRID_UMI_QEMU", work"/fakeq-conc.sh", "ENVIRONMENT"; .UmiNativeHost~forget
jobs=.UmiJobs~new(.nil, "T2")
pl=.UmiPool~new("MI8", 4, work"/pool2")
jobs~uMI(pl)
do n=1 to 4; ignore=jobs~addEntry(item, "chunk", n); end
jobs~start
do until jobs~completed = .true; jobs~wait; end
pl~stop
most=0; seen=0
do while lines(work"/conc.log")>0; c=linein(work"/conc.log")~strip; seen+=1; if c>most then most=c; end
call stream work"/conc.log", "c", "close"
call check most==2 & seen==12, "GRID_UMI_MAX_GUESTS=2: 12 guests on a pool of four, never more than" most "running at once"
/* every slot held from outside: a guest waits GRID_UMI_SLOT_WAIT and is refused; the slot let go, a real guest runs */
call value "GRID_UMI_MAX_GUESTS", 1, "ENVIRONMENT"; call value "GRID_UMI_SLOT_WAIT", 2, "ENVIRONMENT"
call value "GRID_UMI_QEMU", real, "ENVIRONMENT"; .UmiNativeHost~forget
hf=work"/holder.pid"; call SysMkDir sd
address system "setsid sh -c 'echo $$ >" hf"; exec 9>"sd"/slot.1; flock -n 9 && exec sleep 60' </dev/null >/dev/null 2>&1 &"
do 100 while \SysFileExists(hf); call SysSleep 0.05; end
call SysSleep 0.3
hp=linein(hf); call stream hf, "c", "close"
h=.UmiNativeHost~new("B2.u1", work"/b2", 16); ignore=h~start
t0=time("E")
r=h~run(h~load(src), "work", "J2.P1", 1, 1, "xy", 60000)
call check r~status=="DEADLINE" & r~msg~pos("no guest slot within 2 s")>0 & time("E")-t0<10, "every slot held elsewhere: refused after GRID_UMI_SLOT_WAIT ("r~msg")"
ignore=SysKill(-hp, 9); call SysSleep 0.3
r=h~run(h~load(src), "work", "J2.P1", 2, 1, "xy", 60000)
call check r~ok & r~output=="J2.P1:2:yx", "the slot let go (its holder killed, the kernel drops the lock): the guest runs ("r~string")"
h~stop
call value "GRID_UMI_MAX_GUESTS", "", "ENVIRONMENT"; call value "GRID_UMI_SLOT_WAIT", "", "ENVIRONMENT"; call value "GRID_UMI_SLOT_DIR", "", "ENVIRONMENT"
.UmiNativeHost~forget
address system "chmod -R u+w '"work"'; rm -rf -- '"work"'"
say "RESULT pass="pass "fail="fail
exit (fail>0)

check:
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end
  return
fakeQemu: procedure      /* a script standing in for QEMU: finds UP and DOWN in its arguments, then does body */
  use arg work, n, body
  f=work"/fakeq-"n".sh"
  t="#!/bin/sh"||"0a"x|| ,
    'for a in "$@"; do case "$a" in *id=up,mem-path=*) UP=${a#*mem-path=}; UP=${UP%%,*};; *id=down,mem-path=*) DOWN=${a#*mem-path=}; DOWN=${DOWN%%,*};; esac; done'||"0a"x|| ,
    'ready() { printf UMIBRD01 | dd of="$UP" bs=1 conv=notrunc status=none; dd if="$DOWN" of="$UP" bs=1 skip=8 seek=8 count=8 conv=notrunc status=none; printf "\\001\\000\\000\\000\\000\\000\\000\\000" | dd of="$UP" bs=1 seek=16 conv=notrunc status=none; }'||"0a"x|| ,
    body||"0a"x
  call SysFileDelete f; call charout f, t; call charout f
  address system "chmod 755 '"f"'"
  return
hostile: procedure                       /* the header's other fields, as this case has them */
  use arg g, l
  w='| dd of="$UP" bs=1 conv=notrunc status=none seek='
  select
    when g\=="G" then return 'printf "'g'"' w'12296;'
    when l=="tail" then return 'printf "\001"' w'12322;'
    when l=="0" then return ''
    when l=="wide" then return 'printf "\000\000\040\000\021"' w'12312;'         /* dev70: 2 MiB for the wide slot */
    when l=="\000" then return 'printf "\011"' w'12316;'
    otherwise return 'printf "'l'"' w'12312;'
  end
fakeRun: procedure
  use arg work, n, svc=.nil
  call value "GRID_UMI_QEMU", work"/fakeq-"n".sh", "ENVIRONMENT"; .UmiNativeHost~forget
  x=.UmiNativeHost~new("F."n, work"/f-"n, 16); ignore=x~start
  return x~run(x~load("0a"x"::routine work public"||"0a"x||"  return 1"||"0a"x), "work", "J9.P1", 1, 1, "", 20000, "", svc)
::class TalkService
::method umiOps
  return "ECHO FAIL BIG SLOW"
::method umiService
  use strict arg op, data
  if op=="FAIL" then x=1/0
  if op=="BIG" then return copies("x", 8388609)
  if op=="SLOW" then do; call SysSleep 3; return "late"; end
  return data
::requires "UmiNativeHost.cls"
::requires "UmiProvision.cls"
::requires "UmiJobs.cls"
::requires "GridEmulator.cls"
