/* cornerman.rex - Cornerman and Brand as two programs: calls as an LLM makes them (MCP over HTTPS), a person's yes on Cornerman's own page, and the page in Cornerman's frame.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 29 December 2026.  The helpers are those of the cage builder's test (Claude (Opus 5.6)).
 *   rexx tests/with_crypto.rex THIS WORKDIR HOLDPKG BRIDGE CORNERMAN BRAND        see run_cornerman.sh */
parse arg work holdDir bridge cm brand .
numeric digits 20
if work~right(1)\=="/" then work=work"/"
nl="0a"x; site="https://cornerman.rasenfalcon.com"; .local~pass=0; .local~fail=0; webN=0; li=.nil; hpid=""
signal on syntax name died
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
clock=.ShClock~new; mailer=.ShRecordedMailer~new
key=.ShKeyVault~randomHex(32); base=30000+SysQueryProcess("PID")//9000*2; cp=base; hp=base+1
folder=brand"/plugin"; sha=.SHA256~new(text(folder"/brand/cornerman.plugin.json"))~digest~lower
say "1 the core"
address system 'rexx "'brand'/tools/make_manifest.rex" "'folder'/brand" > "'work'm.json"'
call same "B17 the manifest is what the tool makes",text(work"m.json")==text(folder"/brand/cornerman.plugin.json"),1
c=node("core"); s=.ShCornerman~new(c,mailer,.ShRecordedTransport~new,clock)
call same "state in the core",(s~plugins~stateOf("brand") s~plugins~reasonOf("brand"))~strip,"AVAILABLE"
seen=allPackages(.context~package,.set~new); inCore=0; do p over seen; if p~pos("BrandService.cls")>0 | p~pos("BrandEffectEvidence.cls")>0 then inCore=1; end; call same "no code of Brand in the core",inCore,0
tom=signIn("tom@example.test"); at=bearer(tom); ann=signIn("ann@example.test"); atA=bearer(ann)
rita=signIn("rita@example.test"); r=s~signin~resolve(rita); atR=bearer(rita); x=s~authority~revokeUser(r~ACCOUNT); x=s~authority~bindUser(r~ACCOUNT,r~TENANT,.CmRoles~READONLY)
lc=c~copy; lc~LISTENPORT=0; lc~TLSCERT=work"tls.crt"; lc~TLSKEY=work"tls.key"; lc~LISTENWORKERS=16; lc~LISTENHOSTS="cornerman.rasenfalcon.com"
li=.CmListener~new(lc); if \li~start(s) then do; say "FAIL listener" li~problem; exit 1; end
hpid=startHost("h1",""); call same "the host is ready",text(work"h1.out")~pos("host READY plugin brand")>0,1
say "2 an LLM builds a brand and writes for it"
l=.json~fromJson(web("tools/list","{}",at))["result"]["tools"]; n=0; names=""; do t over l; if t["name"]~left(6)=="brand." then do; n=n+1; names=names t["name"]; end; end; call same "tools",n,14; call same "B2 no tool approves",names~pos("approv"),0
r=mcp("guide",at); call same "the guide",r["write"]~pos("brief")>0,1
r=mcp("open",at,"from","bikes"); b=r["id"]; call same "a brand from the example",b r["name"],"b1 Harbour Bikes"
r=mcp("claim",at,"brand",b,"text","Mended while you wait.","evidence","The model thinks so","marks","while you wait"); c4=r["claim"]; call same "B2 the LLM proposes, and it is a draft",r["state"],"DRAFT"
r=mcp("brief",at,"brand",b,"occasion","welcome","country","GB"); call same "B5 a brief without claims, for none is approved",r["claims"]~items r["doNotSay"]~items r["story"]["id"],"0 1 s3"
r=mcp("check",at,"brand",b,"country","GB","text","Your bike comes in 48 hours."); call same "B9 and the draft is found in a text",r["findings"][1]["kind"],"DRAFT"; call same "with the core's warning",r["cornerman/untrusted"]\==.nil,1
say "3 the person says yes on Cornerman's own page; a model cannot"
w=s~approvalsOf("brand",tom); do while w~isA(.CmAskWait); do 600 while \w~ready; n=li~pump(.05); end; w=s~approvalsOf("brand",tom,w); end
call same "the person sees what waits",w~ok,1; items=w~value["waiting"]; call same "four claims wait",items~items,4; one=.nil; do i over items; if i["id"]=="b1-c1" then one=i; end
call same "in plain words",one["what"] one["kind"] (one["problem"]==""),"Harbour Bikes may say: Delivered in 48 hours. DECIDE 1"
a=s~answerApproval("brand",one["id"],one["digest"],"yes",tom); do while a~isA(.CmAskWait); k=a; do 600 while \k~ready; n=li~pump(.05); end; a=s~answerApproval("brand",one["id"],one["digest"],"yes",tom,k); end
call same "the yes",a~ok a~value["state"],"1 DONE"
t=web("tools/call",'{"name":"brand.approval_answer","arguments":{"id":"b1-c2","answer":"yes"}}',at); call same "B2 a model that calls the person's own call gets nothing",(t~pos('"DONE"')>0) (mcp("read",at,"brand",b)["claims"][2]["state"]),"0 DRAFT"
r=mcp("brief",at,"brand",b,"occasion","welcome","country","GB"); call same "B5 now the brief has the claim",r["claims"][1]["text"],"Delivered in 48 hours."
r=mcp("check",at,"brand",b,"country","GB","text","Your bike comes in 48 hours."); raw=.lastBody; call same "B12 and the text is ours; yes-or-no and numbers are typed",(raw~pos('"in":true')>0) (raw~pos('"revision":3')>0),"1 1"
r=mcp("told",at,"brand",b,"story","s3","worked",1,"count",3); r=mcp("effect",at,"brand",b,"story","s3"); call same "B14 the evidence engine answers in the plugin's own MI",r["told"] r["judgement"],"3 NOTHING_TO_COMPARE"; r=mcp("told",at,"brand",b,"story","s1","worked",0,"count",2); r=mcp("told",at,"brand",b,"story","s2","worked",1,"count",4); r=mcp("effect",at,"brand",b,"story","s2"); call same "B14 with another story to compare, ChatGPT's engine judges",r["judgement"] r["causal"],"INSUFFICIENT ASSOCIATION_ONLY"
say "4 who may do what"
r=mcp("read",atA,"brand",b); call same "B15 another customer does not find it",r["code"],"NOT_FOUND"
r=mcp("open",atR,"name","X"); call same "B15 a read-only user begins nothing",r["code"],"REFUSED_SCOPE"
r=mcp("read",at,"brand",b,"zone","US"); call same "an argument that is not there",r["code"],"INVALID_ARGUMENT"
call same "briefs and checks are charged",used(tom)>0,1
say "5 the page in Cornerman's frame"
call put work"b.in",li~port tom; address system '(timeout 100 python3 "'brand'/tests/framed.py" "'work'b.in" "'work'b.out" "'work'" > "'work'b.log" 2>&1; echo done > "'work'b.done") &'
do 4000 until .File~new(work"b.done")~exists; n=li~pump(.05); end
do l over text(work"b.out")~makeArray(nl); parse var l how what; if how=="NONE" then say "NOT TESTED:" what; else call same what,how,"PASS"; end; if text(work"b.out")=="" then do; call same "the browser said something",0,1; say text(work"b.log")~right(900); end
say "6 the end"
x=stopHost("h1"); call same "the host has ended",text(work"h1.out")~pos("host STOPPED")>0,1
all=text(work"h1/logs/host.log"); call same "nothing was refused by the guard",all~caselessCountStr("not open to a Cornerman plugin")+all~countStr("runs no shell")+all~countStr("ended with an error")+all~countStr("INTERNAL"),0; if all~countStr("INTERNAL")>0 then say all~right(600)
call same "no text of the brand in a log",all~countStr("48 hours")+all~countStr("while you wait")+all~countStr("Harbour"),0
say .pass "passed," .fail "failed"; x=li~stop; exit (.fail>0)

died:
  o=condition("O"); say "DIED line" sigl o~code o~message
  if li\==.nil then x=li~stop(3)
  if hpid\=="" then address system "kill" hpid
  exit 1

/* ---------- helpers ---------- */
same:
  use arg what,got,want
  if got==want then do; .local~pass=.pass+1; return; end
  .local~fail=.fail+1; say "FAIL" what": expected ["want"] got ["got"]"
  return
text: procedure
  use arg name
  t=.stream~new(name); if t~open("read shared")\=="READY:" then return ""
  x=t~charin(1,t~chars); t~close
  return x
put: procedure
  use arg name,x
  t=.stream~new(name); t~open("write replace"); t~charout(x); t~close
  return
allPackages: procedure
  use arg p,seen
  if seen~hasIndex(p~name) then return seen
  seen~put(p~name); do q over p~importedPackages; x=allPackages(q,seen); end
  return seen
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
  call put c~SECRETS"/plugins.book",.CmPluginBook~signText(.array~of("CORNERMAN-PLUGIN-BOOK 1","PLUGIN id=brand version=0.1-dev1 manifest="sha "dir=brand default=ON"),zk)
  call put c~SECRETS"/wlu.book",.CmWluBook~signText(.array~of("CORNERMAN-WLU-BOOK 1","CARD test CARD-O","PLAN MONTHLY 1000000","RATE BRAND.BRIEFS 0.01","RATE BRAND.CHECKS 0.01"),zk)
  c~PLUGINLINKS=c~ROOT".links"
  call put c~PLUGINLINKS,"LINK id=brand to=127.0.0.1:"hp "listen=127.0.0.1:"cp "seconds=60"nl
  call put c~SECRETS"/link-brand.key",key||nl
  return c
startHost: procedure expose work cm key sha cp hp nl bridge folder run
  use arg name,more
  address system 'mkdir -p "'work||name'/logs" "'work||name'/state"; rm -f "'work||name'.out"'
  call put work"link.key",key||nl
  x="id=brand"nl"manifest="sha||nl"plugins="folder||nl"dir=brand"nl"root="work||name"/state"nl"key="work"link.key"nl"zone=US"nl"listen=127.0.0.1:"hp||nl"to=127.0.0.1:"cp||nl"atonce=4"nl"logs="work||name"/logs"nl"cryptobridge="bridge||nl
  call put work||name".conf",x||more
  address system 'cd "'cm'"; setsid rexx tools/cornerman_plugin_host.rex --config "'work||name'.conf" > "'work||name'.out" 2>&1 & echo $! > "'work||name'.pid"'
  do 600 until text(work||name".out")~pos("host R")>0 | text(work||name".out")~pos("Error")>0; call SysSleep .05; end
  return text(work||name".pid")~strip(,nl)
stopHost: procedure expose work
  numeric digits 20
  use arg name
  call put work||name"/state/host.stop","x"
  do 200 until text(work||name".out")~pos("host STOPPED")>0; call SysSleep .05; end
  p=text(work||name".pid")~strip(,"0a"x); ended=0
  do 200 until ended; call SysSleep .1; ended=\.File~new("/proc/"p)~exists; end
  call same "the host has ended by itself",ended,1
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
used: procedure expose s
  use arg who
  return s~usagePage(who)~value["usedWlu"]
web: procedure expose work li webN
  use arg method,params,at
  webN=webN+1; o=work"web"webN
  call put o".f",'{"jsonrpc":"2.0","id":1,"method":"'method'","params":'params'}'
  address system '(curl --noproxy "*" -s -m 90 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-o "'o'.b" --data-binary "@'o'.f" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -H "MCP-Protocol-Version: 2025-06-18" -H "Authorization: Bearer 'at'" https://cornerman.rasenfalcon.com/mcp; echo done > "'o'.tmp"; mv "'o'.tmp" "'o'.done") >/dev/null 2>&1 &'
  do 1800 until .File~new(o".done")~exists; n=li~pump(.05); end
  return text(o".b")
mcp: procedure expose work li webN          /* a tool of Brand -> the structured answer; an error has code and detail */
  use arg tool,at
  a=""
  do i=3 to arg() by 2
    v=arg(i+1); if a\=="" then a=a","
    if v~datatype("W") & wordPos(arg(i),"most count")>0 then a=a'"'arg(i)'":'v
    else if wordPos(arg(i),"worked withdraw")>0 then a=a'"'arg(i)'":'word("false true",1+v)
    else if .false then a=a'"'arg(i)'":'v
    else a=a'"'arg(i)'":'quoted(v)
  end
  t=web("tools/call",'{"name":"brand.'tool'","arguments":{'a'}}',at)
  .local~lastBody=t
  r=.json~fromJson(t)
  if r["result"]==.nil then return r["error"]
  return r["result"]["structuredContent"]
quoted: procedure
  use arg v
  return '"'v~changestr("\","\\")~changestr('"','\"')~changestr("0a"x,"\n")~changestr("09"x,"\t")~changestr("0d"x,"")'"'
::requires "CornermanAllowance.cls"
::requires "CornermanService.cls"
::requires "CornermanHost.cls"
::requires "CornermanListener.cls"
::requires "TestZones.cls"
::requires "json.cls"
