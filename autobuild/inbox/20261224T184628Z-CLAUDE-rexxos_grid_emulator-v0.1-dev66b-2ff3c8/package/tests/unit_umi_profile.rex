/* unit_umi_profile.rex WORK LIBRARY.so [LIBRARY.cls] -- heap size and injected libraries on the real QEMU guest (dev66), and
   what is refused before a guest starts.  Architecture: Tom Dyer.  Guest: ChatGPT.  Coding: Claude (Opus 5.6), 24 Dec 2026.
   GRID_UMI_BANK_BUNDLE is the published bundle; TRIAL_BUNDLE and TRIAL_SHA the test copy that reads UMICFG01. */
parse arg work so .
pass=0; fail=0
call gridInstallCrypto
call SysMkDir work
so_b=charin(so, 1, chars(so)); call stream so, "c", "close"; sosha=umiSha(so_b)
nl="0a"x
/* 1. the published guest: asked for what it cannot do, it says so; asked for nothing, it is as before */
h=.UmiNativeHost~new("P1.u1", work"/p1", 16); ignore=h~start
fill=nl"::routine fill public"nl"  use arg a, job, step"nl"  k=.array~new; do i=1 to a; do 128; k~append(copies(d2c(65+i//26), 8192)); end; end; n=0; do x over k; n+=x~length; end; return n"nl
sha=h~load(fill)
r=h~run(sha, "fill", "J", 1, 1, 4, 60000); call check r~ok & r~output=4*1048576, "the published guest keeps 4 MiB ("r~string")"
r=h~run(sha, "fill", "J", 2, 1, 24, 60000); call check \r~ok, "24 MiB is more than its heap:" r~status r~code
h~provide(.UmiProvision~new~heap(64))
r=h~run(sha, "fill", "J", 3, 1, 1, 60000); call check r~status=="REFUSED" & r~msg~pos("UMICFG01")>0, "asked for 64 MiB, the published guest is not started:" r~msg
h~stop
/* 2. the guest that reads the record */
call value "GRID_UMI_BANK_BUNDLE", value("TRIAL_BUNDLE",,"ENVIRONMENT"), "ENVIRONMENT"
call value "GRID_UMI_BANK_TRIAL", value("TRIAL_SHA",,"ENVIRONMENT"), "ENVIRONMENT"; .UmiNativeHost~forget
h=.UmiNativeHost~new("P2.u1", work"/p2", 16); ignore=h~start
call check h~backend~pos("TRIAL-")>0, "a trial guest says so:" h~backend~left(60)
sha=h~load(fill)
r=h~run(sha, "fill", "J", 1, 1, 4, 60000); call check r~ok, "no record: as built, 4 MiB"
r=h~run(sha, "fill", "J", 2, 1, 24, 60000); call check \r~ok, "no record: as built, 24 MiB is too much:" r~status r~code
h~provide(.UmiProvision~new~heap(64))
t=time("E"); r=h~run(sha, "fill", "J", 3, 1, 40, 60000); call check r~ok & r~output=40*1048576, "heap 64: 40 MiB kept ("h~profileText"),"  format(time("E")-t,,1)"s;" r~msg
r=h~run(sha, "fill", "J", 4, 1, 80, 90000); call check \r~ok, "heap 64: 80 MiB is too much:" r~status r~code
h~provide(.UmiProvision~new~heap(192))
r=h~run(sha, "fill", "J", 5, 1, 130, 90000); call check r~ok & r~output=130*1048576, "heap 192: 130 MiB kept ("h~profileText")" r~msg
.UmiProfile~forget; r=h~run(sha, "fill", "J", 5, 1, 1, 60000); call check r~ok, "the same size again, as another parent finds it:" r~msg
/* 3. a library */
job=nl"::routine UmiSha256 external 'LIBRARY umicrypto UmiSha256'"nl"::routine UmiHmacSha256 external 'LIBRARY umicrypto UmiHmacSha256'"nl|| ,
 "::routine UmiEd25519Verify external 'LIBRARY umicrypto UmiEd25519Verify'"nl"::routine UmiEd25519Sign external 'LIBRARY umicrypto UmiEd25519Sign'"nl"::routine UmiEd25519Public external 'LIBRARY umicrypto UmiEd25519Public'"nl|| ,
 "::routine sum public"nl"  use arg a"nl"  return UmiSha256(copies(a, 1000000))"nl|| ,
 "::routine signed public"nl"  use arg a"nl"  k=copies('07'x, 32); s=UmiEd25519Sign(k, a); p=UmiEd25519Public(k)"nl"  return s~c2x UmiEd25519Verify(p, a, s) UmiEd25519Verify(p, a'x', s) UmiHmacSha256('Jefe', 'what do ya want for nothing?')"nl|| ,
 "::routine both public"nl"  use arg a"nl"  r=.RegularExpression~new(a); k=.array~new; do 5120; k~append(copies('x', 8192)); end; return UmiSha256(r~match('abc')) k~items"nl"::requires 'rxregexp.cls'"nl
h~provide(.UmiProvision~new)
sj=h~load(job)
r=h~run(sj, "sum", "J", 6, 1, "a", 60000); call check \r~ok, "without the library the job's package does not load:" r~status r~code r~msg
h~provide(.UmiProvision~new~library("umicrypto", so, sosha))
t=time("E"); r=h~run(sj, "sum", "J", 7, 1, "a", 60000)
call check r~output=="cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0", "SHA-256 of a million bytes in the guest, by the library ("h~profileText"),"  format(time("E")-t,,1)"s with boot;" r~msg
r=h~run(sj, "signed", "J", 8, 1, "a message", 60000); parse value r~output with sig v1 v2 mac
call check sig~length=128 & v1=1 & v2=0 & mac=="5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843", "Ed25519 signed and verified in the guest, a changed message refused, HMAC right;" r~msg
want=value("ED_WANT",,"ENVIRONMENT"); if want\=="" then call check sig~lower==want, "the signature is the one OpenSSL's own program makes"
h~provide(.UmiProvision~new~heap(64)~library("umicrypto", so, sosha)~library("umicrypto2", so, sosha)~input("in", "x"))
r=h~run(sj, "both", "J", 9, 1, "a?c", 60000); call check r~ok & r~output=="6b86b273ff34fce19d6b804eff5a3f5747ada4eaa22f1d49c01e52ddb7875b4b 5120", "a larger heap, two libraries, a slot and the guest's own rxregexp at once ("h~profileText")" r~msg r~output
/* a library too big for the free area goes above 40 MiB, the heap after it */
big=bigger(so_b, 5*1048576); bf=work"/big.so"; call put bf, big
h~provide(.UmiProvision~new~library("umicrypto", bf, umiSha(big)))
r=h~run(sj, "sum", "J", 10, 1, "a", 60000); call check r~ok & r~output~left(8)=="cdc76e5c", "a library of 5 MiB lies above the image ("h~profileText")" r~msg
/* 4. refused by form, before a guest starts */
call form "a library that imports", value("BAD_IMPORT",,"ENVIRONMENT"), "imports"
call form "a stock Linux library", value("BAD_STOCK",,"ENVIRONMENT"), ""
call form "a library with a constructor", value("BAD_CTOR",,"ENVIRONMENT"), "initialisers"
call form "one with no RexxGetPackage", value("BAD_NOPKG",,"ENVIRONMENT"), "RexxGetPackage"
call raw "a file cut short", so_b~left(4000)
call raw "not an ELF file", copies("x", 5000)
bad=0; do n=1 to 150; if \flipped(so_b, n, work) then bad+=1; end      /* one changed byte in its headers and tables */
call check bad=0, "150 damaged copies: each refused by name or still well formed; the parent never fails for another reason"
do v over .array~of(15, 897, "x", -1, "064", 1.5); call check badHeap(v), "heap" v "refused"; end
call check .UmiProvision~fromText("heap 64"nl"work w 10")~heap=64, "a scenario's provision file may say: heap 64"
/* 5. shared: six guests at once start from one file */
pl=.UmiPool~new("MI9", 6, work"/pool"); pl~provide(.UmiProvision~new~heap(64)~library("umicrypto", so, sosha))
jobs=.UmiJobs~new(.nil, "T1"); jobs~uMI(pl); do n=1 to 6; ignore=jobs~addEntry(job, "sum", d2c(96+n)); end
jobs~start; do until jobs~completed=.true; jobs~wait; end
ok=.true; do n=1 to 6; if jobs~results[n]\==umiSha(copies(d2c(96+n), 1000000)) then ok=.false; end
call SysFileTree work"/pool/umi-profiles/*", "f.", "FO"
call check ok & f.0=1, "six items on a pool, each hashed by the library in its own guest; one memory file for them all ("f.0")"
pl~stop; h~stop
/* 6. memory: a guest that cannot fit waits, then says so */
call value "GRID_UMI_SLOT_WAIT", 1, "ENVIRONMENT"; .UmiNativeHost~forget
address system "awk '/^MemAvailable:/{print int($2/1024)}' /proc/meminfo" with output stem o.; free=.UmiProfile~available
call check free>0 & free<=o.1+200 & (free>=o.1-200 | SysFileExists("/sys/fs/cgroup/memory.max")), "the parent reads the host's free memory:" free "MiB (the kernel says" o.1", before the cgroup's limit)"
call value "GRID_UMI_FREE_MB", 100, "ENVIRONMENT"
h=.UmiNativeHost~new("P3.u1", work"/p3", 16); ignore=h~start; sha=h~load(fill); r=h~run(sha, "fill", "J", 1, 1, 1, 60000); call check r~ok, "100 MiB free: a standard guest starts"
h~provide(.UmiProvision~new~heap(64)); r=h~run(sha, "fill", "J", 2, 1, 1, 60000)
call check r~status=="DEADLINE" & r~msg~pos("no memory")>0, "100 MiB free: a guest with a 64 MiB heap waits, then says so:" r~msg; h~stop
call value "GRID_UMI_FREE_MB", "", "ENVIRONMENT"
say "unit_umi_profile: pass="pass "fail="fail; exit fail>0
check: procedure expose pass fail; use arg ok, what; if ok=1 then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end; return
put: procedure; use arg f, b; s=.stream~new(f); s~open("write replace"); s~charout(b); s~close; return
lib: procedure; use arg b; d=.directory~new; d["name"]="umicrypto"; d["bytes"]=b; d["sha"]=umiSha(b); return d
form: procedure expose pass fail h sj; use arg what, f, word; if f=="" then return
  b=charin(f, 1, chars(f)); call stream f, "c", "close"; h~provide(.UmiProvision~new~library("umicrypto", f, umiSha(b)))
  t=time("E"); r=h~run(sj, "sum", "J", 11, 1, "a", 60000); /* which of its faults is named first depends on the compiler that built it, so that is said and not required */
  call check r~status=="REFUSED" & r~msg~pos("not injected")>0, what":" r~msg; if word\=="" & r~msg~pos(word)=0 then say "  NOTE another fault was named first than" word; return
raw: procedure expose pass fail h sj work; use arg what, b; f=work"/raw.so"; call put f, b; call form what, f, ""; return
/* the same library with its last segment's memory made larger: only the size changes */
bigger: procedure; use arg b, n; numeric digits 24; p=64+2*56+40; return b~overlay(n~d2x(16)~x2c~reverse, p+1)
flipped: procedure
  use arg b, n, work; signal on syntax
  d=.UmiProfile~compose(value("GRID_UMI_BANK_BUNDLE",,"ENVIRONMENT")"/guest-ram-preloaded.bin", "f"n, work"/flip", 0, .array~of(lib(b~overlay(d2c(random(0, 255, 7919*n)), random(1, 1200)))))
  call SysFileDelete d["file"]; return .true
syntax: m=condition("O")~message; if m~pos("not injected")>0 | m~pos("µMI profile")>0 then return .true; say "  " m; return .false
badHeap: procedure; use arg v; signal on syntax name refused; ignore=.UmiProvision~new~heap(v); return .false
refused: return .true
::requires "UmiNativeHost.cls"
::requires "UmiJobs.cls"
::requires "GridEmulator.cls"
