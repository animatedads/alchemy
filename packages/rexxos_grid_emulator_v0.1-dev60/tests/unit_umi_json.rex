/* unit_umi_json.rex WORK -- dev47: the grid task contract's JSON mode (GRID-PROTOCOL.md draft 1, ChatGPT), one
   contract in two encodings (Tom Dyer, 17 Dec 2026).
     1. UmiJson's canonical encoding against Python's json.dumps(ensure_ascii=True, separators=(',',':')) byte for
        byte, on strings chosen to be awkward; and the strict parser's refusals.
     2. The parent against the reference ooRexx worker (examples/json_worker.rex): the umitask and crxstrings values
        of ChatGPT's cREXX qualification, int64 limits included; CustomerFile, every 25-row block of
        mock_customers.csv equal to CustomerFile.cls in this process, then the whole file on a pool of four under
        UmiJobs, its sums and report equal to the file's own.
     3. The parent against ChatGPT's own Python adapter (grid_stdio.py, rexxos_crexx_umi v0.1-dev6) with a stand-in
        bank exchange (tests/fixtures/crexx_json_backend.py): two independent JSON codecs agreeing on every digest.
     3b. dev54: end to end with no stand-in: the parent, ChatGPT's draft 2 adapter (grid_stdio_v2.py, rexxos_crexx_umi
        v0.1-dev7) and a real cREXX guest through this package's own bank transport (bin/umi-frame-exchange.rex).
     4. Hostile workers: a reply for another inv, a wrong digest, an extra field, a key twice, two lines, silence, a
        worker that never answers (DEADLINE), the job's own error, and an unknown outcome that UmiJobs runs again under
        a new attempt and a new inv.
   Architecture: Tom Dyer.  Draft 1 and the Python adapter: ChatGPT.  This test, the parent and the worker: Claude
   (Opus 5.5), grid chat, 17 Dec 2026.  Settings: REXX_PATH (this package's src and examples), REPO_ROOT. */
parse arg work .
numeric digits 24
pass=0; fail=0
call gridInstallCrypto
if work=="" then work=value("TMPDIR",,"ENVIRONMENT")"/grid-emu.umijson."SysQueryProcess("PID")
call SysMkDir work
pkg=filespec("location", .context~package~name)~strip("T", "/"); pkg=filespec("location", pkg)~strip("T", "/")
p=value("REPO_ROOT",,"ENVIRONMENT")"/packages"
rexx=value("GRID_REXX",,"ENVIRONMENT"); if rexx=="" then rexx="rexx"
py=""; address system "command -v python3 >/dev/null 2>&1"; if rc=0 then py="python3"

/* 1. the canonical encoding */
nasty=.array~of("", "plain", 'quote " backslash \ slash /', "nl"||"0a"x||"cr"||"0d"x||"tab"||"09"x||"bs"||"08"x||"ff"||"0c"x, ,
  "nul"||"00"x||"us"||"1f"x||"del"||"7f"x, "caf"||"c3a9"x||" euro "||"e282ac"x||" emoji "||"f09f9880"x||" end", copies("x", 300))
if py\=="" then do
  ok=1; bad=""
  do k=1 to nasty~items
    f=work"/s"k; call SysFileDelete f; call charout f, nasty[k]; call stream f, "c", "close"
    address system py "-I -c ""import json,sys; sys.stdout.write(json.dumps(open(sys.argv[1],'rb').read().decode('utf-8'),ensure_ascii=True,separators=(',',':')))"" '"f"' > '"f".py'"
    want=charin(f".py", 1, stream(f".py", "c", "query size")); call stream f".py", "c", "close"
    if want==.nil then want=""
    if jsonQuote(nasty[k])\==want then do; ok=0; bad=bad k; end
    if jsonParse(want)["v"]\==nasty[k] then do; ok=0; bad=bad k"p"; end
  end
  call check ok, "seven awkward strings: jsonQuote byte for byte as Python's json.dumps(ensure_ascii=True), and back through jsonParse" bad
end
else say "SKIP the comparison with Python's json.dumps: no python3"
call check \parses('{"a":1,"a":2}') & \parses('[1,]') & \parses('"\ud800"') & \parses('01') & \parses('[1] x') & \parses('"'||"ff"x||'"') & \parses('"a'||"0a"x||'b"'), ,
  "the parser refuses a key twice, a trailing comma, a lone surrogate, a leading zero, trailing text, invalid UTF-8, a raw control character"
call check jsonEncode(jsonParse('[-0,"\u00e9\/"]'))=='[0,"\u00e9/"]', "-0 reads as 0 and \/ as /, so the canonical form is Python's"

/* 2. the reference ooRexx worker */
call value "GRID_UMI_JSON_WORKER", "'"rexx"' '"pkg"/examples/json_worker.rex'", "ENVIRONMENT"
j=.UmiJsonHost~new("J1.u1", work"/j1", 16, .nil, "json")
call check j~backend~pos("JSON worker")>0, "backend:" j~backend
ignore=j~start
pk=j~load("umitask")
ok=1; got=""; step=1
do t over .array~of(.array~of("umitask.multiply", "7 9", 63), .array~of("umitask.multiply", "-8 6", -48), ,
  .array~of("umitask.twice", 4294967317, 8589934634), .array~of("umitask.add", 2**40 5, 2**40+5), ,
  .array~of("umitask.identity", -(2**63), -(2**63)), .array~of("umitask.identity", 2**63-1, 2**63-1), ,
  .array~of("umitask.twice", -(2**40), -(2**41)), .array~of("umitask.identity", 0, 0), .array~of("umitask.sumrows", "1 1000", 335335000))
  a=.UmiJsonArgs~new; do v over t[2]~makeArray(" "); ignore=a~int(v); end
  r=j~run(pk, t[1], "J1.T", step, 1, a~text, 30000); step+=1
  if \r~ok | r~output\==t[3] then ok=0
  got=got r~output
end
call check ok, "nine umitask calls through the reference worker, the values of ChatGPT's cREXX qualification, both int64 limits:" got~strip
r=j~run(pk, "umitask.twice", "J1.T", step, 1, .UmiJsonArgs~new~int(2**62)~text, 30000)
call check r~status=="REXX_ERROR" & r~output=="", "a result outside signed 64 bits is the job's own error, no result:" r~msg
ok=1
do s over nasty
  r=j~run(pk, "crxstrings.identity", "J1.S", step, 1, .UmiJsonArgs~new~string(s)~text, 30000); step+=1
  if \r~ok | r~output\==s then ok=0
end
call check ok, "crxstrings.identity gives back each awkward string exactly (NUL, controls, quotes, two- three- and four-byte UTF-8)"
r=j~run(pk, "crxstrings.join", "J1.S", step, 1, .UmiJsonArgs~new~string("hello ")~string("world")~text, 30000)
call check r~ok & r~output=="hello world", "crxstrings.join:" r~output
call check \built("string", "a"||"ff"x||"b") & \built("int", 2**63) & \built("int", "1.5"), ,
  ".UmiJsonArgs refuses a string that is not UTF-8, an int beyond 64 bits, a number that is not whole"
r1=j~run(pk, "umitask.multiply", "J1.X", 1, 1, "[1,", 30000)
r2=j~run(pk, "umitask.multiply", "J1.X", 1, 1, '{"a":1}', 30000)
r3=j~run(pk, "umitask.multiply", "J1.X", 1, 1, "[1.5,2]", 30000)
r4=j~run(pk, "umitask..multiply", "J1.X", 1, 1, "[1,2]", 30000)
r5=j~run(pk, "crxstrings.identity", "J1.X", 1, 1, .UmiJsonArgs~new~string(copies("y", 9000))~text, 30000)
call check r1~status=="REFUSED" & r2~status=="REFUSED" & r3~status=="REFUSED" & r4~status=="REFUSED" & r5~status=="REFUSED" & r5~msg~pos("8192")>0 ,
  & r1~inv=0 & r5~inv=0, "refused before any worker runs: args not JSON, not an array, a float, a bad op name, a line over 8192 bytes"
r=j~run(pk, "umitask.nosuch", "J1.X", 1, 1, "[1]", 30000)
call check r~status=="REFUSED" & r~msg~pos("rejected the request")>0, "an op the worker has not got: the worker rejects it (code 2):" r~msg
/* CustomerFile: each block against CustomerFile.cls here */
f=pkg"/examples/mock_customers.csv"
data=charin(f, 1, stream(f, "c", "query size")); call stream f, "c", "close"
body=data~substr(data~pos("0a"x)+1)                       /* the header row is not a customer */
cf=.CustomerFile~new(body, 25)
lines=.array~new; do l over body~makeArray("0a"x); l=l~strip("T", "0d"x); if l\=="" then lines~append(l); end
ok=1; tot=cf~zero; blocks=.array~new
do k=1 to cf~steps
  b=.mutableBuffer~new; do i=(k-1)*25+1 to min(k*25, lines~items); if i>(k-1)*25+1 then b~append("0a"x); b~append(lines[i]); end
  blocks~append(b~string)              /* dev49: rows LF-joined, no LF after the last (Adrian Sutherland's golden pair) */
  if k<=4 then do
    r=j~run(j~load("customerfile"), "customerfile.compute", "CF.B"k, k, 1, .UmiJsonArgs~new~string(b~string)~text, 30000)
    if \r~ok | r~output\==cf~compute(k) then ok=0
  end
  tot=cf~add(tot, cf~compute(k))
end
call check ok, "customerfile.compute through the worker: blocks 1-4 of mock_customers.csv equal CustomerFile.cls here ("cf~compute(1)")"
/* dev49: Adrian Sutherland's golden pair (cREXX; REQ-00012351), both directions, byte for byte: the MI's encoder makes
   his request from (cf-1, step 3, attempt 1, inv 1042, rows 51-75, 60000 ms), and the reference worker answers it with
   his response.  cREXX and NetRexx (Adrian, Marc Remes) give the same six sums for this block. */
gq=fileText(pkg"/tests/fixtures/customerfile_golden_request.jsonl"); gr=fileText(pkg"/tests/fixtures/customerfile_golden_response.jsonl")
mine=jsonRequest("customerfile.compute", "cf-1", 3, 1, 1042, .UmiJsonArgs~new~string(blocks[3])~node, 60000) || "0a"x
call check gq\=="" & mine==gq, "dev49: the MI's request for block 3 is Adrian's golden request byte for byte (" || gq~length "bytes, args_sha256" umiJsonSha(jsonEncode(.UmiJsonArgs~new~string(blocks[3])~node))~left(16)")"
f=work"/golden.req"; call SysFileDelete f; call charout f, gq; call stream f, "c", "close"
address system "'"rexx"' '"pkg"/examples/json_worker.rex' < '"f"' > '"work"/golden.out' 2>/dev/null"
got=fileText(work"/golden.out")
call check gr\=="" & got==gr, "dev49: the reference worker answers Adrian's golden request with his golden response byte for byte ("got~strip("T", "0a"x)~right(min(60, got~length))")"
j~stop
pl=.UmiPool~new("MIJ4", 4, work"/j4", .nil, "json")
jobs=.UmiJobs~new(.nil, "CFJ"); jobs~uMI(pl)
do b over blocks; ignore=jobs~addEntry("customerfile", "customerfile.compute", .UmiJsonArgs~new~string(b)~text); end
t0=time("E"); jobs~start
do until jobs~completed = .true; jobs~wait; end
el=format(time("E")-t0,,1)
res=jobs~results; sum=cf~zero; ok=1
do k=1 to blocks~items; if res[k]==.nil then ok=0; else do; if res[k]\==cf~compute(k) then ok=0; sum=cf~add(sum, res[k]); end; end
call check ok & sum==tot & cf~report(sum)==cf~report(tot), "the whole file," blocks~items "blocks on a pool of four JSON workers under UmiJobs, each block equal to CustomerFile.cls here, added by the MI: sums and report equal the file's own ("cf~report(sum)"), in" el"s"
pl~stop

/* 3. ChatGPT's Python adapter */
ad=p"/rexxos_crexx_umi_v0.1-dev6"
if py\=="" & SysFileExists(ad"/grid_stdio.py") then do
  call value "GRID_UMI_JSON_WORKER", "PYTHONPATH='"ad"':'"pkg"/tests/fixtures' "py "'"ad"/grid_stdio.py' crexx_json_backend:backend", "ENVIRONMENT"
  c=.UmiJsonHost~new("C1.u1", work"/c1", 16, .nil, "json"); ignore=c~start; pk=c~load("umitask")
  ok=1; got=""
  do t over .array~of(.array~of("umitask.multiply", "7 9", 63), .array~of("umitask.multiply", "-8 6", -48), ,
    .array~of("umitask.twice", 4294967317, 8589934634), .array~of("umitask.add", 2**40 5, 2**40+5), ,
    .array~of("umitask.identity", -(2**63), -(2**63)), .array~of("umitask.identity", 2**63-1, 2**63-1), ,
    .array~of("umitask.sumrows", "1 1000", 335335000))
    a=.UmiJsonArgs~new; do v over t[2]~makeArray(" "); ignore=a~int(v); end
    r=c~run(pk, t[1], "C1.T", step, 1, a~text, 30000); step+=1
    if \r~ok | r~output\==t[3] then ok=0
    got=got r~output
  end
  call check ok, "seven calls through ChatGPT's grid_stdio.py: its parser accepted every request digest, the parent every result digest:" got~strip
  r=c~run(pk, "umitask.sumrows", "C1.T", step, 1, .UmiJsonArgs~new~int(1)~int(2000)~text, 30000)
  call check r~status=="REFUSED" & r~msg~pos("rejected")>0, "its bound on sumrows (count at most 1000) comes back as a rejection (code 2):" r~msg
  r=c~run(pk, "umitask.nosuch", "C1.T", step, 1, "[1]", 30000)
  call check r~status=="REFUSED" & r~msg~pos("rejected")>0, "an op it has not got, likewise:" r~msg
  c~stop
end
else say "SKIP ChatGPT's grid_stdio.py: no python3, or no packages/rexxos_crexx_umi_v0.1-dev6"

/* 3b. dev54: end to end with the real cREXX guest.  The parent -> JSON -> ChatGPT's draft 2 adapter (grid_stdio_v2.py,
   rexxos_crexx_umi v0.1-dev7: its parser, frame builder, response decoder and reply) -> the frame -> this package's
   own bank transport (bin/umi-frame-exchange.rex, UmiNativeHost~exchangeFrame) -> a fresh QEMU cREXX guest per call.
   Three implementations written apart, none of them a stand-in.  Values: ChatGPT's own draft 2 qualification
   cases, then strings with NUL and a 4-byte character, then a rejection that never reaches a guest. */
a2=p"/rexxos_crexx_umi_v0.1-dev7"
if py\=="" & SysFileExists(a2"/grid_stdio_v2.py") & value("GRID_UMI_GUEST",,"ENVIRONMENT")=="bank" & value("GRID_UMI_CREXX_BUNDLE",,"ENVIRONMENT")\=="" then do
  call value "GRID_UMI_FRAME_EXCHANGE", pkg"/bin/umi-frame-exchange.rex", "ENVIRONMENT"
  call value "REXX_BIN", rexx, "ENVIRONMENT"
  call value "GRID_UMI_JSON_WORKER", "PYTHONPATH='"a2"':'"pkg"/tests/fixtures' "py "'"a2"/grid_stdio_v2.py' crexx_bank_backend:backend", "ENVIRONMENT"
  e=.UmiJsonHost~new("E1.u1", work"/e1", 16, .nil, "json"); ignore=e~start
  t0=time("E"); ok=1; got=""
  cafe="caf"||"c3a9"x; nulkan="00"x||"e7b582"x; emoji="f09f9880"x
  cases=.array~of(.array~of("umitask.multiply", .UmiJsonArgs~new~int(7)~int(9), "63"), ,
    .array~of("umitask.identity", .UmiJsonArgs~new~int(-(2**63)), "-9223372036854775808"), ,
    .array~of("crxstrings.identity", .UmiJsonArgs~new~string(cafe||nulkan), cafe||nulkan), ,
    .array~of("crxstrings.join", .UmiJsonArgs~new~string(cafe)~string(nulkan), cafe||nulkan), ,
    .array~of("crxstrings.join", .UmiJsonArgs~new~string("emoji ")~string(emoji), "emoji "||emoji), ,
    .array~of("umitask.sumrows", .UmiJsonArgs~new~int(1)~int(1000), "335335000"))
  do t over cases
    r=e~run(e~load("crexx"), t[1], "E1.T", step, 1, t[2]~text, 120000); step+=1      /* loaded each time: a failure restarts the generation */
    if \r~ok | r~output\==t[3] then do; ok=0; say "  E2E" t[1]":" r~status r~msg~left(200) "output" r~output~c2x~left(80); end
    got=got t[1]
  end
  call check ok, "dev54: six calls end to end, the parent -> ChatGPT's grid_stdio_v2.py -> this package's bank transport -> a real cREXX guest each, every digest agreed both ways ("format(time("E")-t0,,1)"s):" got~strip
  r=e~run(e~load("crexx"), "crxstrings.identity", "E1.T", step, 1, .UmiJsonArgs~new~int(1)~text, 120000); step+=1
  call check r~status=="REFUSED" & r~msg~pos("rejected")>0, "dev54: a .int where its op takes a .string: rejected by the adapter, no guest booted:" r~msg~left(120)
  e~stop
end
else say "SKIP dev54 end to end with the cREXX guest: needs python3, packages/rexxos_crexx_umi_v0.1-dev7, GRID_UMI_GUEST=bank and GRID_UMI_CREXX_BUNDLE"

/* 4. hostile workers */
okd="da4ea2a5506f2693eae190d9360a1f31793c98a1adade51d93533a6f520ace1c"      /* SHA-256 of 63 */
call fake work, "otherinv", '{"inv":7,"status":"ok","code":0,"msg":"","result":63,"result_sha256":"'okd'"}'
call fake work, "baddigest", '{"inv":INV,"status":"ok","code":0,"msg":"","result":63,"result_sha256":"00'okd~substr(3)'"}'
call fake work, "extra", '{"inv":INV,"status":"ok","code":0,"msg":"","result":63,"result_sha256":"'okd'","x":1}'
call fake work, "twice", '{"inv":INV,"inv":INV,"status":"ok","code":0,"msg":"","result":63}'
call fake work, "twolines", '{"inv":INV,"status":"ok","code":0,"msg":"","result":63,"result_sha256":"'okd'"}\n{}'
call fake work, "joberr", '{"inv":INV,"status":"error","code":1,"msg":"divide by zero","result":null,"result_sha256":null}'
call fake work, "okwithnull", '{"inv":INV,"status":"ok","code":0,"msg":"","result":63,"result_sha256":null}'
call fake work, "silent", ""
call fake work, "sleeper", "SLEEP"
want=.directory~new
want["otherinv"]="REFUSED a reply for inv 7"; want["baddigest"]="REFUSED result_sha256 is not"; want["extra"]="REFUSED the reply has 7 fields"
want["twice"]="REFUSED appears twice"; want["twolines"]="REFUSED not exactly one line"; want["joberr"]="REXX_ERROR divide by zero"
want["okwithnull"]="REFUSED without result_sha256"; want["silent"]="CRASHED gave no reply"; want["sleeper"]="DEADLINE no reply within"
ok=1; got=""
do n over .array~of("otherinv", "baddigest", "extra", "twice", "twolines", "joberr", "okwithnull", "silent", "sleeper")
  call value "GRID_UMI_JSON_WORKER", "sh '"work"/fake-"n".sh'", "ENVIRONMENT"
  h=.UmiJsonHost~new("F."n, work"/f-"n, 16, .nil, "json"); ignore=h~start
  r=h~run(h~load("umitask"), "umitask.multiply", "F.T", 1, 1, "[7,9]", 1500)
  parse value want[n] with ws wm
  if r~status\==ws | r~msg~pos(wm)=0 then do; ok=0; got=got n"="r~status":"r~msg~left(60)";"; end
  h~stop
end
call check ok, "nine hostile workers, each refused or classified as the contract says (other inv, wrong digest, extra field, key twice, two lines, job error, ok without digest, silence, past the deadline)" got
/* an unknown outcome, then the truth: UmiJobs runs it again under a new attempt and a new inv */
f=work"/fake-unknown.sh"
call SysFileDelete f
call lineout f, 'inv=$(sed -n ''s/.*"inv":\([0-9]*\).*/\1/p'')'
call lineout f, 'if [ ! -f "'work'/unknown.seen" ]; then : > "'work'/unknown.seen"; printf ''{"inv":%s,"status":"unknown_outcome","code":3,"msg":"transport lost","result":null,"result_sha256":null}\n'' "$inv"; exit 0; fi'
call lineout f, 'printf ''{"inv":%s,"status":"ok","code":0,"msg":"","result":63,"result_sha256":"'okd'"}\n'' "$inv"'
call stream f, "c", "close"
call value "GRID_UMI_JSON_WORKER", "sh '"f"'", "ENVIRONMENT"
pl=.UmiPool~new("MIU", 1, work"/u1", .nil, "json")
jobs=.UmiJobs~new(.nil, "UNK"); jobs~uMI(pl)
ignore=jobs~addEntry("umitask", "umitask.multiply", "[7,9]")
jobs~start
do until jobs~completed = .true; jobs~wait; end
res=jobs~results
call check res[1]==63 & pl~restarts=1, "an unknown outcome (code 3) is run again by UmiJobs on a new inv, and the answer then is taken: 7*9 =" res[1]", restarts" pl~restarts
pl~stop
address system "chmod -R u+w '"work"'; rm -rf -- '"work"'"
say "RESULT pass="pass "fail="fail
exit (fail>0)

check:
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end
  return
parses: procedure
  use arg t
  signal on syntax name notParsed
  x=jsonParse(t)
  return 1
notParsed:
  return 0
built: procedure
  use arg how, v
  signal on syntax name notBuilt
  a=.UmiJsonArgs~new
  if how=="int" then ignore=a~int(v); else ignore=a~string(v)
  return 1
notBuilt:
  return 0
fileText: procedure
  use arg f
  if \SysFileExists(f) then return ""
  n=stream(f, "c", "query size"); if n=0 then return ""
  d=charin(f, 1, n); call stream f, "c", "close"
  return d
fake: procedure            /* a worker that echoes the request's inv into a fixed reply ("SLEEP": never answers) */
  use arg work, n, text
  f=work"/fake-"n".sh"
  call SysFileDelete f
  if text=="SLEEP" then call lineout f, "sleep 30"
  else if text\=="" then do
    call lineout f, 'inv=$(sed -n ''s/.*"inv":\([0-9]*\).*/\1/p'')'
    call lineout f, "printf '%s\n'" "'"text~changeStr("INV", "'$inv'")"'" "| sed 's/\\n/\n/g'"
  end
  else call lineout f, "cat > /dev/null; exit 1"
  call stream f, "c", "close"
  return
::requires "UmiJsonHost.cls"
::requires "UmiJobs.cls"
::requires "CustomerFile.cls"
::requires "GridEmulator.cls"
