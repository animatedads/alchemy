/* trial.rex -- the Cornerman of the trial: the real core, the real bench in its own process, on 127.0.0.1 with scratch keys.
 * It serves the agent, and answers run-task-trial.sh through two files (ask, answer) in its work folder.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 26 Dec 2026.  The helpers are those of oorexx_cornerman_task's tests. */
parse arg work holdDir bridge cm folder kit
if work~right(1)\=="/" then work=work"/"
nl="0a"x; site="https://cornerman.rasenfalcon.com"; webN=0; li=.nil; hpid=""; lastStatus=""; told=.directory~new
placeWords="BenchOwnPlaces.cls BenchOwnPlaces 2"
signal on syntax name died
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com,DNS:localhost" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
clock=.ShClock~new; mailer=.ShRecordedMailer~new
key=.ShKeyVault~randomHex(32); base=30000+SysQueryProcess("PID")//9000*2; cp=base; hp=base+1
sha=.SHA256~new(text(folder"/bench/cornerman.plugin.json"))~digest~lower
c=node("core"); s=.ShCornerman~new(c,mailer,.ShRecordedTransport~new,clock)
if s~plugins~stateOf("task")\=="AVAILABLE" then do; call put work"failed","the task plugin is" s~plugins~stateOf("task") s~plugins~reasonOf("task"); exit 1; end
tom=signIn("you@example.test"); acc=s~signin~resolve(tom); held=signIn("held-back@example.test"); atH=bearer(held)
lc=c~copy; lc~LISTENPORT=0; lc~TLSCERT=work"tls.crt"; lc~TLSKEY=work"tls.key"; lc~LISTENWORKERS=16; lc~LISTENHOSTS="cornerman.rasenfalcon.com localhost"
li=.CmListener~new(lc); if \li~start(s) then do; call put work"failed","the listener did not start:" li~problem; exit 1; end
hpid=startHost("h1","bench.test=1"nl"bench.engines=cpp asm"nl)     /* the operator of this trial offers C++ and the machines, for RPG IV and CL: see README, CAUTION */
if text(work"h1.out")~pos("host R")=0 then do; call put work"failed","the bench did not start:" text(work"h1.out")~right(400); x=li~stop; exit 1; end
call put work"ready",li~port
turns=.array~new; .local~job="cpp"; looked=time("E")
do forever
  n=li~pump(.05)
  if time("E")-looked>1.5 then do; call progress; looked=time("E"); end
  if \.File~new(work"ask")~exists then iterate
  parse value text(work"ask") with word rest (nl) .; call SysFileDelete work"ask"
  a=""
  select case word
    when "mcp" then do       /* a fresh way in for the next turn of the agent */
      call put work"mcp.json",'{"mcpServers":{"cornerman":{"type":"http","url":"https://localhost:'li~port'/mcp","headers":{"Authorization":"Bearer 'bearer(tom)'"}}}}'nl
      a="OK"
    end
    when "job" then do; .local~job=rest~strip; a="OK"; end
    when "page" then a=plain(page(tom))
    when "yes","no" then a=answered(page(tom,form(page(tom),word,rest)))
    when "waiting" then a=waitingTask()
    when "state" then a=stateNow()
    when "turn" then a=turnOf(rest)
    when "report" then a=report(rest)
    when "held" then a=heldBack(rest)
    when "stop" then leave
    otherwise a="?"
  end
  call progress
  call put work"answer.tmp",a; address system 'mv "'work'answer.tmp" "'work'answer"'
end
x=stopHost("h1"); x=li~stop
call put work"stopped","x"
exit 0
died:
  o=condition("O"); call put work"failed","line" sigl o~code o~message
  say "The trial's Cornerman stopped: line" sigl o~code o~message
  if li\==.nil then x=li~stop(3)
  if hpid\=="" then address system "kill" hpid "2>/dev/null"
  exit 1

/* ---- what the script asks ---- */
tasks: procedure expose s acc
  /* the engine's view of every task of the person */
  c=s~plugins~contextFor(s~plugins~manifestOf("task"),acc,"trial"); out=.array~new
  n=c~store("tasks")~get(acc~ACCOUNT"|count"); if n==.nil then return out
  do i=1 to n
    id="K"i; e=.TaskEvidence~new(c,id)
    d=.directory~new; d["ID"]=id; d["EV"]=e
    d["S"]=.TaskSlam~new(id,.TaskJournal~new(c,id),.TaskWho~new,e,.TaskClock~new(c),.TaskIds~new)~get(.TaskWho~caller("AGENT",acc~ACCOUNT))
    out~append(d)
  end
  return out
progress: procedure expose s acc told
  /* new events, in plain words, as they come */
  do x over tasks()
    id=x["ID"]; h=x["S"]["HISTORY"]; from=told[id]; if from==.nil then from=0
    do i=from+1 to h~items
      q=h[i]["REQUEST"]; op=q["OP"]; at="  "time()" "id": "
      select case op
        when "PLAN.PROPOSE" then say at"a plan is proposed:" q["PLAN"]["TITLE"]"," q["PLAN"]["STEPS"]~items "step(s)"
        when "PLAN.SEAL" then say at"the plan is sealed"
        when "STEP.CLAIM" then say at"an attempt at" q["STEP"] "begins"
        when "STEP.SUBMIT" then say at"a program for" q["STEP"] "is handed in"
        when "STEP.VERIFY" then do
          r=x["EV"]~result(q["EVIDENCE_REF"]); if r==.nil then iterate
          if r["VERDICT"]=="PASS" then say at||q["STEP"] "PASSED all" r["TESTS"]~items "tests"
          else do t over r["TESTS"]; if t["WHY"]\=="" then do; say at||q["STEP"] "FAILED test" t["N"]":" t["WHY"]; leave; end; end
        end
        otherwise nop
      end
    end
    told[id]=h~items
  end
  return
waitingTask: procedure expose work li webN lastStatus tom
  /* the last task whose plan can be answered on the page, or NONE */
  p=page(tom); id="NONE"
  do forever; parse var p 'name="id" value="' i '"' p; if i=="" then leave; id=i~changeStr("_"," ")~word(1); end
  return id
stateNow: procedure expose s acc
  /* how the newest task stands: NONE, WAITS, OPEN, DONE or STUCK */
  l=tasks(); if l~items=0 then return "NONE"
  v=l[l~items]["S"]; if v["DRAFT"]\==.nil then return "WAITS"
  if v["PLAN"]==.nil then return "WAITS"
  left=0; shut=0
  do x over v["PLAN"]["STEPS"]
    if v["STEPS"][x["ID"]]["STATUS"]=="PASSED" then iterate
    left=left+1; n=v["COUNTS"][x["ID"]]; if n==.nil then n=0
    if n>=x["MAX_ATTEMPTS"] & v["STEPS"][x["ID"]]["STATUS"]\=="RUNNING" then shut=1
  end
  if left=0 then return "DONE"
  if shut then return "STUCK"
  return "OPEN"
turnOf: procedure expose turns nl
  /* what Claude Code wrote at the end of a turn: SESSION COST, and its last words are kept */
  use arg file
  t=text(file); signal on syntax name bad
  j=.json~fromJson(t); d=.directory~new
  do k over .array~of("session_id","num_turns","result","subtype"); d[k]=""; if j[k]\==.nil then d[k]=j[k]~string; end
  d["cost"]=0; if j["total_cost_usd"]\==.nil then d["cost"]=j["total_cost_usd"]+0
  d["in"]=0; d["out"]=0; u=j["usage"]
  if u\==.nil then do
    do k over .array~of("input_tokens","cache_creation_input_tokens","cache_read_input_tokens"); if u[k]\==.nil then d["in"]=d["in"]+u[k]; end
    if u["output_tokens"]\==.nil then d["out"]=u["output_tokens"]+0
  end
  turns~append(d); sum=0; do x over turns; sum=sum+x["cost"]; end
  if d["session_id"]=="" then return "- 0" sum
  return d["session_id"] d["cost"] sum
bad: return "- 0 0"
answered: procedure
  use arg p
  p=plain(p); return p~makeArray~firstItem
plain: procedure expose nl
  /* the page as text: its headings, paragraphs and values, whole */
  use arg p
  nl="0a"x; a=p~pos("<h1"); if a>0 then p=p~substr(a)
  a=p~pos("For you to decide:"); if a>0 then p=p~substr(p~lastPos("<",a))
  out=""
  do while p\==""
    parse var p before "<" tag ">" p
    out=out||before
    if wordPos(tag~lower,"/p /h1 /h2 /h3 /pre /li br /form /button")>0 then out=out||nl
  end
  do q over .array~of("&lt; <","&gt; >","&quot; "'"',"&#39; '","&#34; "'"',"&amp; &"); out=out~changeStr(q~word(1),q~word(2)); end
  /* the buttons and what stands behind them are not for a terminal */
  t=""; do l over out~makeArray(nl); if l~strip=="Yes" | l~strip=="No" then iterate; t=t||l||nl; end
  return t
report: procedure expose s acc turns nl work
  /* the plan, each attempt, the program that passed; the text goes into the file, and the words that count come back */
  use arg file; o=""
  do x over tasks()
    v=x["S"]; p=v["PLAN"]; kind="sealed"; if p==.nil then do; p=v["DRAFT"]; kind="not sealed"; end
    o=o||nl"TASK" x["ID"]": "p["TITLE"] "("kind", revision" p["REVISION"]")"nl
    do f over .TaskPlan~shown(p); o=o||nl"["f["name"]"]"nl||f["value"]nl; end
    o=o||nl"ATTEMPTS"nl; n=0; programs=""
    do h over v["HISTORY"]
      q=h["REQUEST"]; if q["OP"]\=="STEP.VERIFY" then iterate
      r=x["EV"]~result(q["EVIDENCE_REF"]); n=n+1; o=o||n"." q["STEP"] r["VERDICT"] "program" r["BUILD_SHA256"]~left(12)nl
      b=x["EV"]~program(r["BUILD_SHA256"]); if b\==.nil then programs=programs||nl"PROGRAM" n","  q["STEP"] r["VERDICT"]nl||b||nl
      do t over r["TESTS"]; if t["WHY"]\=="" then o=o"   test" t["N"]":" t["WHY"]nl; end
    end
    if n=0 then o=o"none"nl
    o=o||programs
  end
  o=o||nl"TURNS OF CLAUDE CODE"nl; sum=0
  do i=1 to turns~items; d=turns[i]; sum=sum+d["cost"]
    o=o||i"." d["num_turns"] "steps, tokens in" d["in"] "out" d["out"]", cost $"format(d["cost"],,4)", ended:" d["subtype"]nl"   its last words:" d["result"]~translate(" ","0a0d"x)~left(700)~strip||nl
  end
  o=o"In all $"format(sum,,4)nl
  call lineout file,o; call lineout file
  return "OK"
passed: procedure
  use arg x, stepId
  v=x["S"]; l=v["STEPS"][stepId]["ATTEMPTS"]; if l~items=0 then return ""
  a=l[l~items]; if a["STATUS"]\=="PASSED" then return ""
  b=x["EV"]~program(a["BUILD"]); if b==.nil then return ""
  return b
heldBack: procedure expose s acc work li webN atH held lastStatus kit nl
  /* the tests that nobody was shown, on the last program that passed.  They go the same way as every other test */
  use arg file
  if file\=="" then b=text(file)          /* a program of the kit's own test */
  else do
    b=""; l=tasks(); do x over l; if x["S"]["PLAN"]\==.nil then do z over x["S"]["PLAN"]["STEPS"]; p=passed(x,z["ID"]); if p\=="" then b=p; end; end
    if b=="" then return "No program passed, so there is nothing to test."
  end
  r=mcp("task.propose",atH,"plan",text(kit"/parts/held-back-".job".json")); if r["code"]\==.nil then return "the held-back tests could not be used:" r["code"] r["detail"]
  id=r["task"]~string; x=page(held,form(page(held),"yes",id))
  k=mcp("task.claim",atH,"task",id,"step","H1"); if k["code"]\==.nil then return "the held-back tests could not be used:" k["code"] k["detail"]
  v=mcp("task.submit",atH,"task",id,"step","H1","attempt",k["attempt"],"fence",k["fence"],"program",b)
  if v["tests"]==.nil then return "not judged:" v["why"] v["code"] v["detail"]
  good=0; o=""; names=.json~fromJson(text(kit"/parts/held-back-".job".json"))["scope"]~string~makeArray("|")
  do i=1 to v["tests"]~items; t=v["tests"][i]
    w="passed"; if t["result"]=="PASS" then good=good+1; else w="FAILED:" t["why"]
    o=o"  "names[i+1]~strip": "w||nl
  end
  return good "of" v["tests"]~items "held-back tests passed"nl||o

/* ---------- helpers ---------- */
text: procedure
  use arg name
  t=.stream~new(name); if t~open("read shared")\=="READY:" then return ""
  x=t~charin(1,t~chars); t~close
  return x
put: procedure
  use arg name,x
  t=.stream~new(name); t~open("write replace"); t~charout(x); t~close
  return
node: procedure expose work holdDir bridge cm folder cp hp key nl sha
  use arg name
  d=work||name; c=.directory~new
  c~ROOT=d"/state"; c~SECRETS=d"/secrets"; c~LOGS=d"/logs"; c~ROLEFILE=d"/role"; c~SNAPSHOTS=d"/snapshots"; c~POLICIES=d"/policies"
  c~NODE="newyork1"; c~ZONE="US"; c~HOLDPKG=holdDir; c~SERVICEPKG=cm; c~BRIDGE=bridge; c~CRYPTOBRIDGE=bridge; c~PLUGINS=folder
  address system 'mkdir -p "'c~POLICIES'" "'c~LOGS'"'
  call put c~ROLEFILE,"role=MAIN epoch=1 main=newyork1"nl
  .ShCornerman~provisionSecrets(c~SECRETS)
  do k over .array~of("statement","transfer","oauth"); x=.ShKeyVault~writeMasterFile(c~SECRETS"/"k".key"); end
  x=.CmTestZones~write(c~SECRETS,"newyork1","US",.array~new)
  address system 'chmod 600 "'c~SECRETS'/zone.key"'
  zk=linein(c~SECRETS"/zone.key"); call lineout c~SECRETS"/zone.key"
  call put c~SECRETS"/plugins.book",.CmPluginBook~signText(.array~of("CORNERMAN-PLUGIN-BOOK 1","PLUGIN id=bench version=0.1-dev7 manifest="sha "dir=bench default=ON","PLUGIN id=task version=0.1-dev2 manifest=".SHA256~new(text(folder"/task/cornerman.plugin.json"))~digest~lower "dir=task default=ON"),zk)
  call put c~SECRETS"/wlu.book",.CmWluBook~signText(.array~of("CORNERMAN-WLU-BOOK 1","CARD test CARD-O","PLAN MONTHLY 1000000","RATE BENCH.STEPS 0.01","RATE TASK.VERDICTS 0"),zk)
  c~PLUGINLINKS=c~ROOT".links"
  call put c~PLUGINLINKS,"LINK id=bench to=127.0.0.1:"hp "listen=127.0.0.1:"cp "seconds=60"nl"LIMIT id=bench sessions=20 steps=200000"nl
  call put c~SECRETS"/link-bench.key",key||nl
  return c
startHost: procedure expose work cm key sha cp hp nl bridge folder placeWords
  use arg name,more
  address system 'mkdir -p "'work||name'/logs" "'work||name'/state"; rm -f "'work||name'.out"'
  call put work"link.key",key||nl
  x="id=bench"nl"manifest="sha||nl"plugins="folder||nl"dir=bench"nl"root="work||name"/state"nl"key="work"link.key"nl"zone=US"nl"listen=127.0.0.1:"hp||nl"to=127.0.0.1:"cp||nl"atonce=4"nl"logs="work||name"/logs"nl"cryptobridge="bridge||nl"bench.places="placeWords||nl
  if more=="" then x=x"bench.test=1"nl
  call put work||name".conf",x||more
  address system 'cd "'cm'"; BENCH_CONFIG="'work||name'.conf" setsid rexx tools/cornerman_plugin_host.rex --config "'work||name'.conf" > "'work||name'.out" 2>&1 & echo $! > "'work||name'.pid"'
  do 600 until text(work||name".out")~pos("host R")>0 | text(work||name".out")~pos("Error")>0; call SysSleep .05; end
  return text(work||name".pid")~strip(,nl)
stopHost: procedure expose work
  use arg name
  call put work||name"/state/host.stop","x"
  do 200 until text(work||name".out")~pos("host STOPPED")>0; call SysSleep .05; end
  p=text(work||name".pid")~strip(,"0a"x); ended=0
  do 200 until ended; call SysSleep .1; ended=\.File~new("/proc/"p)~exists; end
  if \ended then address system "kill -9" p
  return 0
signIn: procedure expose s mailer
  use arg who
  x=s~signin~request(who); t=mailer~sent[mailer~sent~items]~TEXT
  parse var t . "?t=" tok "0a"x .
  return s~signin~confirm(tok~strip)~SESSION
dirOf: procedure
  d=.directory~new; do i=1 to arg() by 2; d[arg(i)]=arg(i+1); end
  return d
bearer: procedure expose s site
  use arg who
  back="https://client.example.com/cb"; verifier=copies("v3rif1er",8)
  cl=s~oauth~register(dirOf("redirect_uris",.array~of(back),"client_name","A real client","token_endpoint_auth_method","none"))~BODY["client_id"]
  a=s~oauth~authorize(dirOf("client_id",cl,"redirect_uri",back,"response_type","code","code_challenge",.Pkce~challenge(verifier),"code_challenge_method","S256","resource",site"/mcp","scope","cornerman","state","st"),who)
  ap=s~oauth~approve(a~HEADERS["X-Cornerman-Tx"],who,.true)
  parse value ap~LOCATION with "code=" code "&"
  return s~oauth~token(dirOf("grant_type","authorization_code","code",code,"client_id",cl,"redirect_uri",back,"code_verifier",verifier,"resource",site"/mcp"))~BODY["access_token"]
web: procedure expose work li webN
  use arg method,params,at
  webN=webN+1; o=work"web"webN
  call put o".f",'{"jsonrpc":"2.0","id":1,"method":"'method'","params":'params'}'
  address system '(curl --noproxy "*" -s -m 90 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-o "'o'.b" --data-binary "@'o'.f" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -H "MCP-Protocol-Version: 2025-06-18" -H "Authorization: Bearer 'at'" https://cornerman.rasenfalcon.com/mcp; echo done > "'o'.tmp"; mv "'o'.tmp" "'o'.done") >/dev/null 2>&1 &'
  do 1800 until .File~new(o".done")~exists; n=li~pump(.05); end
  return text(o".b")
page: procedure expose work li webN lastStatus
  /* the person's browser */
  use arg cook, form = ""
  webN=webN+1; o=work"web"webN; more=""
  if form\=="" then do; call put o".f",form; more='-X POST --data-binary "@'o'.f" -H "Content-Type: application/x-www-form-urlencoded" -H "Origin: https://cornerman.rasenfalcon.com"'; end
  address system '(curl --noproxy "*" -s -m 90 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-w "%{http_code}" -o "'o'.b" -H "Cookie: cm_session='cook'"' more 'https://cornerman.rasenfalcon.com/approvals > "'o'.s"; echo done > "'o'.done") >/dev/null 2>&1 &'
  do 1800 until .File~new(o".done")~exists; n=li~pump(.05); end
  lastStatus=text(o".s")
  return text(o".b")
form: procedure
  /* the button under the plan of one task */
  use arg p, answer, task = "K1"
  id=""
  do while p\=="" & id~word(1)\==task; parse var p 'name="plugin" value="' pid '"' . 'name="id" value="' id '"' . 'name="digest" value="' dg '"' p; id=id~changeStr("_"," "); end
  id=id~changeStr(" ","_")
  return "plugin="pid"&id="id"&digest="dg"&answer="answer
mcp: procedure expose work li webN
  /* a tool as an agent calls it: the structured answer; an error has code and detail */
  use arg tool,at
  d=.directory~new
  do i=3 to arg() by 2; d[arg(i)]=.JsonString~new(arg(i+1)); end
  t=web("tools/call",'{"name":"'tool'","arguments":'.CmJson~canon(d)'}',at)
  .local~lastBody=t
  r=.json~fromJson(t)
  if r["result"]==.nil then return r["error"]
  return r["result"]["structuredContent"]

::requires "CornermanAllowance.cls"
::requires "CornermanService.cls"
::requires "CornermanHost.cls"
::requires "CornermanListener.cls"
::requires "TestZones.cls"
::requires "json.cls"
::requires "TaskHost.cls"
::requires "TaskPlan.cls"
