/* unit_umi_rexxes.rex WORK -- dev55: the grid side of Adrian Sutherland's three-Rexx CustomerFile exercise (his email
   of 17 Dec 2026): JSON workers of several kinds in one MI's pool, a step choosing the kind that runs it, and his test
   "delay one reply, retry that step on a different Rexx and let the original reply arrive: do we still count it just
   once?"
     1. Kinds: oorexx (examples/json_worker.rex) and crexx (the same JSON shell, the six sums computed by the cREXX MI
        chat's CustomerFile.crexx, built here with the cREXX dev snapshot from CREXX_HOME as examples/crexx/
        cf_block.crexx).  Without CREXX_HOME the second kind is a second ooRexx worker, oorexxb, and the test says so.
        A NetRexx worker joins as kind netrexx when GRID_UMI_JSON_WORKER_NETREXX names one (Marc Remes's).
     2. CustomerFile over mock_customers.csv, 40 blocks of 25, on a pool of four (two of each kind): blocks 11-15
        named for the second kind, 16-20 for oorexx, the rest any.  Block 3's first attempt is made late (its reply
        held past the 4 s deadline by a detached copy of the worker that answers after 7 s); the parent kills the
        attempt, and UmiJobs runs block 3 again on the other kind under a new attempt and inv.
     3. Every block equal to CustomerFile.cls here; the sums and report equal the file's own; block 3 is Adrian's
        golden result.  The late reply arrives (a correct answer for the first inv) and is not counted: the parent
        took nothing from it, and replayed into the parent it is refused as a reply for another inv.
   Architecture: Tom Dyer.  The exercise: Adrian Sutherland.  CustomerFile.crexx: Claude (Opus 5.5), cREXX MI chat.
   This test: Claude (Opus 5.5), grid chat, 18 Dec 2026; section 4 Claude (Fable 5.2), 22 Dec 2026.
   Settings: REXX_PATH, CREXX_HOME (optional); for section 4 GRID_CREXX_UMI_PKG and the cREXX bank guest's settings. */
parse arg work .
numeric digits 24
pass=0; fail=0
call gridInstallCrypto
if work=="" then work=value("TMPDIR",,"ENVIRONMENT")"/grid-emu.umirexxes."SysQueryProcess("PID")
call SysMkDir work
pkg=filespec("location", .context~package~name)~strip("T", "/"); pkg=filespec("location", pkg)~strip("T", "/")
rexx=value("GRID_REXX",,"ENVIRONMENT"); if rexx=="" then rexx="rexx"
worker="'"rexx"' '"pkg"/examples/json_worker.rex'"
call value "GRID_JSON_WORKER_REXX", rexx, "ENVIRONMENT"
call value "GRID_UMI_JSON_WORKER_OOREXX", worker, "ENVIRONMENT"

/* 1. the kinds */
second=""
ch=value("CREXX_HOME",,"ENVIRONMENT")
if ch\=="" & SysFileExists(ch"/bin/crexx") then do
  bd=work"/crexx"; call SysMkDir bd
  /* the driver refuses a project whose directory changes while it compiles: its log goes outside it */
  address system "cp -p '"pkg"/examples/crexx/CustomerFile.crexx' '"pkg"/examples/crexx/cf_block.crexx' '"bd"/' && cd '"bd"' &&" ,
    "{ '"ch"/bin/crexx' CustomerFile.crexx cf_block.crexx -program cf_block -noexec > ../crexx-build.log 2>&1 ||" ,
    "'"ch"/bin/crexx' CustomerFile.crexx cf_block.crexx -program cf_block -noexec >> ../crexx-build.log 2>&1; }"
  if rc=0 & SysFileExists(bd"/cf_block.rxbin") then do
    ver=fileText(ch"/VERSION")~strip("T", "0a"x)
    call value "GRID_UMI_JSON_WORKER_CREXX", "GRID_JSON_CF_COMMAND='"ch"/bin/rxvme "bd"/cf_block.rxbin -a'" worker, "ENVIRONMENT"
    second="crexx"
    call check 1, "cREXX: CustomerFile.crexx and cf_block.crexx built with" ver "("ch")"
  end
  else call check 0, "cREXX: CREXX_HOME is" ch "and the build failed: see" work"/crexx-build.log"
end
if second=="" then do
  say "NOTE no cREXX here (CREXX_HOME): the second kind is a second ooRexx worker, oorexxb; the logic tested is the same"
  call value "GRID_UMI_JSON_WORKER_OOREXXB", worker, "ENVIRONMENT"
  second="oorexxb"
end
kinds="oorexx,"second
if value("GRID_UMI_JSON_WORKER_NETREXX",,"ENVIRONMENT")\=="" then kinds=kinds",netrexx"
size=4; if kinds~countStr(",")=2 then size=6

/* the blocks, and CustomerFile.cls here as the reference */
f=pkg"/examples/mock_customers.csv"
data=charin(f, 1, stream(f, "c", "query size")); call stream f, "c", "close"
body=data~substr(data~pos("0a"x)+1)
cf=.CustomerFile~new(body, 25)
lines=.array~new; do l over body~makeArray("0a"x); l=l~strip("T", "0d"x); if l\=="" then lines~append(l); end
tot=cf~zero; blocks=.array~new
do k=1 to cf~steps
  b=.mutableBuffer~new; do i=(k-1)*25+1 to min(k*25, lines~items); if i>(k-1)*25+1 then b~append("0a"x); b~append(lines[i]); end
  blocks~append(b~string); tot=cf~add(tot, cf~compute(k))
end

/* each kind alone, block 3: Adrian's golden result */
golden="25 347 3038353 40677767 4911 525767003735"
do k over kinds~makeArray(",")
  h=.UmiJsonHost~new("K."k, work"/k-"k, 16, .nil, "json:"k); ignore=h~start
  r=h~run(h~load("customerfile"), "customerfile.compute", "cf-1", 3, 1, .UmiJsonArgs~new~string(blocks[3])~text, 30000)
  call check r~ok & r~output==golden, "worker" k "alone: block 3 is Adrian's golden result ("r~output")"
  h~stop
end

/* 2. the pool, the named blocks and the late reply */
late=work"/late"; call SysMkDir late
call value "GRID_JSON_WORKER_DELAY", "3 1 7" late, "ENVIRONMENT"
pl=.UmiPool~new("MIX", size, work"/pool", .nil, "json:"kinds)
jobs=.UmiJobs~new(.nil, "CFX", .nil, 4000)
jobs~uMI(pl)
do k=1 to blocks~items
  pin=""
  if k>=11 & k<=15 then pin=second
  if k>=16 & k<=20 then pin="oorexx"
  ignore=jobs~addEntry("customerfile", "customerfile.compute", .UmiJsonArgs~new~string(blocks[k])~text, pin)
end
t0=time("E"); jobs~start
do until jobs~completed = .true; jobs~wait; end
el=format(time("E")-t0,,1)
call value "GRID_JSON_WORKER_DELAY", "", "ENVIRONMENT"

/* 3. what came back */
res=jobs~results; sum=cf~zero; ok=1; n=0
do k=1 to blocks~items; if res[k]==.nil then ok=0; else do; n+=1; if res[k]\==cf~compute(k) then ok=0; sum=cf~add(sum, res[k]); end; end
call check ok & n=40 & sum==tot & cf~report(sum)==cf~report(tot), "40 blocks on a pool of" size "(kinds" kinds"), each equal to CustomerFile.cls here, each counted once; the sums and report equal the file's own ("cf~report(sum)"), in" el"s"
ok=1
do k=11 to 20
  want=second; if k>15 then want="oorexx"
  if jobs~history(k)~pos(" "want" OK")=0 then do; ok=0; say "  block" k":" jobs~history(k); end
end
call check ok, "blocks 11-15 ran on" second", 16-20 on oorexx, as each step named"
h3=jobs~history(3); say "  block 3:" h3
parse var h3 "attempt 1 uMI" . k1 s1 "inv" inv1 "|attempt 2 uMI" . k2 s2 "inv" inv2 .
inv1=inv1~strip; inv2=inv2~strip; s1=s1~strip; s2=s2~strip
call check s1=="DEADLINE" & s2=="OK" & k1\=="" & k2\=="" & k1\==k2, "block 3: attempt 1 on" k1 "held past the deadline (" || s1"), attempt 2 on the other Rexx," k2", OK"
call check res[3]==golden, "block 3's counted result is Adrian's golden result"
f=late"/late."inv1
do 100 until SysFileExists(f); call SysSleep 0.1; end
lr=fileText(f)
lok=0
if lr\=="" then do
  signal on syntax name lateBad
  j=jsonParse(lr~strip("T", "0a"x))
  lok=(j["v"]["inv"]["v"]=inv1 & j["v"]["status"]["v"]=="ok" & j["v"]["result"]["t"]=="arr")
  if lok then do; o=""; do e over j["v"]["result"]["v"]; o=o e["v"]; end; lok=(o~strip==golden); end
lateBad:
  signal off syntax
end
call check lok, "the original reply arrived late (inv" inv1", a correct ok reply for block 3) and was not counted: block 3 counted once, from inv" inv2
/* replayed into the parent, the late reply is a reply for another inv */
call value "GRID_UMI_JSON_WORKER_REPLAY", "cat > /dev/null; cat '"f"'", "ENVIRONMENT"
h=.UmiJsonHost~new("R.u1", work"/replay", 16, .nil, "json:replay"); ignore=h~start
r=h~run(h~load("customerfile"), "customerfile.compute", "cf-1", 3, 2, .UmiJsonArgs~new~string(blocks[3])~text, 30000)
call check r~status=="REFUSED" & r~msg~pos("a reply for inv" inv1)>0, "replayed into the parent, the late reply is refused:" r~msg
h~stop
pl~stop

/* 4. dev65: a real cREXX µMI as a kind.  Kind crexxumi is ChatGPT's own grid adapter (rexxos_crexx_umi v0.1-dev10,
      grid_stdio_v2.py) with its compiled CustomerFile procedure (fixtures/customerfile.rxbin); each block it takes
      runs in a fresh cREXX guest under QEMU and µMI BIOS 4, through this package's bank transport
      (bin/umi-frame-exchange.rex, tests/fixtures/crexx_cf_backend.py).  The same CustomerFile job, on a pool of two
      ooRexx workers and two of these: blocks 11-20 named for the guest, the rest to whichever is free. */
cu=value("GRID_CREXX_UMI_PKG",,"ENVIRONMENT")
address system "command -v python3 >" work"/py.txt 2>/dev/null"
py=fileText(work"/py.txt")~strip("B", "0a"x)
if py\=="" & cu\=="" & SysFileExists(cu"/grid_stdio_v2.py") & SysFileExists(cu"/fixtures/customerfile.rxbin") & value("GRID_UMI_GUEST",,"ENVIRONMENT")=="bank" & value("GRID_UMI_CREXX_BUNDLE",,"ENVIRONMENT")\=="" then do
  call value "GRID_UMI_JSON_WORKER_CREXXUMI", "GRID_UMI_FRAME_EXCHANGE='"pkg"/bin/umi-frame-exchange.rex' REXX_BIN='"rexx"' PYTHONDONTWRITEBYTECODE=1 PYTHONPATH='"cu"':'"pkg"/tests/fixtures' '"py"' '"cu"/grid_stdio_v2.py' crexx_cf_backend:backend", "ENVIRONMENT"
  h=.UmiJsonHost~new("K.crexxumi", work"/k-crexxumi", 16, .nil, "json:crexxumi"); ignore=h~start
  r=h~run(h~load("customerfile"), "customerfile.compute", "cf-1", 3, 1, .UmiJsonArgs~new~string(blocks[3])~text, 120000)
  call check r~ok & r~output==golden, "a real cREXX µMI guest alone (ChatGPT's adapter and CustomerFile procedure, QEMU, BIOS 4): block 3 is Adrian's golden result ("r~output")"
  /* the adapter's own admission: a block it will not send to a guest (an amount over its fixture's bound) */
  r=h~run(h~load("customerfile"), "customerfile.compute", "cf-1", 4, 1, .UmiJsonArgs~new~string('A B,"1 High St, Town",$1000001.00')~text, 120000)
  call check r~status=="REFUSED" & r~msg~pos("rejected")>0, "an amount beyond the cREXX fixture's bound: rejected by the adapter before any guest is started:" r~msg~left(100)
  h~stop
  p2=.UmiPool~new("MIXU", 4, work"/poolu", .nil, "json:oorexx,crexxumi")
  j2=.UmiJobs~new(.nil, "CFU", .nil, 60000)
  j2~uMI(p2)
  do k=1 to blocks~items
    pin=""; if k>=11 & k<=20 then pin="crexxumi"
    ignore=j2~addEntry("customerfile", "customerfile.compute", .UmiJsonArgs~new~string(blocks[k])~text, pin)
  end
  t0=time("E"); j2~start
  do until j2~completed = .true; j2~wait; end
  el2=format(time("E")-t0,,1)
  res=j2~results; sum=cf~zero; ok=1; n=0; ng=0; pinok=1
  do k=1 to blocks~items
    if res[k]==.nil then ok=0; else do; n+=1; if res[k]\==cf~compute(k) then do; ok=0; say "  block" k":" res[k] "want" cf~compute(k); end; sum=cf~add(sum, res[k]); end
    if j2~history(k)~pos(" crexxumi OK")>0 then ng+=1
    else if k>=11 & k<=20 then do; pinok=0; say "  block" k":" j2~history(k); end
  end
  call check ok & n=40 & sum==tot & cf~report(sum)==cf~report(tot), "CustomerFile on two ooRexx workers and two real cREXX µMIs: 40 blocks, each equal to CustomerFile.cls here, each counted once; the sums and report equal the file's own ("cf~report(sum)"), in" el2"s"
  call check pinok & ng>=10, "blocks 11-20 ran in cREXX guests as each step named;" ng "of the 40 blocks were computed in a guest"
  p2~stop
end
else say "SKIP a real cREXX µMI as a kind: needs python3, GRID_CREXX_UMI_PKG (rexxos_crexx_umi v0.1-dev10), GRID_UMI_GUEST=bank and GRID_UMI_CREXX_BUNDLE"

/* dev56: this test's workers only (their working directories are under WORK), so a run beside it is not counted */
left=0; address system "n=0; for p in $(pgrep -f '[j]son_worker.rex'); do case $(readlink /proc/$p/cwd 2>/dev/null) in '"work"'/*) n=$((n+1));; esac; done; echo $n > '"work"/ps.txt'"
left=fileText(work"/ps.txt")~strip("B", "0a"x)
call check left=0, "no worker outlived the test ("left")"
say "RESULT pass="pass "fail="fail
exit fail>0

check:
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end
  return
fileText: procedure
  use arg f
  if \SysFileExists(f) then return ""
  n=stream(f, "c", "query size"); if n=0 then return ""
  d=charin(f, 1, n); call stream f, "c", "close"
  return d
::requires "UmiJsonHost.cls"
::requires "UmiJobs.cls"
::requires "CustomerFile.cls"
::requires "GridEmulator.cls"
