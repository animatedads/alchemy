/* cornerman.rex - Cornerman and the cage builder as two programs, with the keeper as a third: calls as an LLM makes them (MCP over HTTPS), and the page in Cornerman's own frame.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.  The helpers follow test_cornerman.rex of Cornerman Bench (Claude (Opus 5.6)).
 *   rexx tests/with_crypto.rex THIS WORKDIR HOLDPKG BRIDGE CORNERMAN CAGE RUN        see run_cornerman.sh */
parse arg work holdDir bridge cm cage run .
numeric digits 20
if work~right(1)\=="/" then work=work"/"
nl="0a"x; site="https://cornerman.rasenfalcon.com"; .local~pass=0; .local~fail=0; webN=0; li=.nil; hpid=""
signal on syntax name died
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
clock=.ShClock~new; mailer=.ShRecordedMailer~new
key=.ShKeyVault~randomHex(32); base=30000+SysQueryProcess("PID")//9000*2; cp=base; hp=base+1
folder=cage"/plugin"; sha=.SHA256~new(text(folder"/cage/cornerman.plugin.json"))~digest~lower
say "1 the core"
address system 'rexx "'cage'/tools/make_manifest.rex" "'folder'/cage" > "'work'm.json"'
call same "the manifest is what the tool makes",text(work"m.json")==text(folder"/cage/cornerman.plugin.json"),1
c=node("core"); s=.ShCornerman~new(c,mailer,.ShRecordedTransport~new,clock)
call same "state in the core",(s~plugins~stateOf("cage") s~plugins~reasonOf("cage"))~strip,"AVAILABLE"
seen=allPackages(.context~package,.set~new); inCore=0; do p over seen; if p~pos("CageService.cls")>0 | p~pos("SteelCage.cls")>0 then inCore=1; end; call same "no code of the cage in the core",inCore,0
tom=signIn("tom@example.test"); at=bearer(tom); ann=signIn("ann@example.test"); atA=bearer(ann)
rita=signIn("rita@example.test"); r=s~signin~resolve(rita); atR=bearer(rita); x=s~authority~revokeUser(r~ACCOUNT); x=s~authority~bindUser(r~ACCOUNT,r~TENANT,.CmRoles~READONLY)
lc=c~copy; lc~LISTENPORT=0; lc~TLSCERT=work"tls.crt"; lc~TLSKEY=work"tls.key"; lc~LISTENWORKERS=16; lc~LISTENHOSTS="cornerman.rasenfalcon.com"
li=.CmListener~new(lc); if \li~start(s) then do; say "FAIL listener" li~problem; exit 1; end
hpid=startHost("h1",""); call same "the host is ready",text(work"h1.out")~pos("host READY plugin cage")>0,1
say "2 an LLM builds a pair and breaks it"
l=.json~fromJson(web("tools/list","{}",at))["result"]["tools"]; n=0; do t over l; if t["name"]~left(5)=="cage." then n=n+1; end; call same "tools",n,29
r=mcp("kinds",at); call same "the palette",r["kinds"]~items>=12,1
r=mcp("open",at); d=r["design"]; call same "a network",d,"d1"
r=mcp("place",at,"design",d,"kind","switch","pair",.true); r=mcp("place",at,"design",d,"kind","as400","pair",.true); r=mcp("place",at,"design",d,"kind","terminal"); call same "ready",(.lastBody~pos('"ready":true')>0) r["things"]~items,"1 5"
r=mcp("start",at,"design",d); call same "started",r["state"],"STARTING"; do 200; r=mcp("state",at,"design",d); if r["state"]\=="STARTING" then leave; call SysSleep .2; end; call same "it stands",r["state"],"UP"
r=mcp("type",at,"design",d,"machine","OS41","lines","RUNSQL SQL('INSERT INTO SHOPHA/STOCK VALUES(''BOLT'', 7)')"nl"CHGCRGPRI SHOPCLU SHOPCRG"); call same "a row, then a switchover",r["text"]~pos("is OS42")>0,1
r=mcp("type",at,"design",d,"machine","OS42","lines","RUNSQL SQL('SELECT * FROM SHOPHA/STOCK')"); call same "the row is at the other one",r["text"]~pos("BOLT")>0,1; call same "with the core's warning",r["cornerman/untrusted"]\==.nil,1
r=mcp("screen",at,"design",d,"machine","PC1","connect","10.0.10.100"); call same "the shared address leads there",r["screen"]["rows"]~toString~pos("OS42")>0,1; raw=.lastBody; call same "numbers and yes-or-no are typed",(raw~pos('"hidden":true')>0) (raw~pos('"row":8')>0),"1 1"
r=mcp("break",at,"design",d,"action","cut","what","SW1-SW2"); r=mcp("type",at,"design",d,"machine","OS42","lines","DSPCLUINF"); call same "a partition",r["text"]~pos("PARTITION")>0,1
r=mcp("rewind",at,"design",d); r=mcp("type",at,"design",d,"machine","OS41","lines","DSPCLUINF"); call same "wound back",r["text"]~countStr("ACTIVE")>=2,1
r=mcp("user",at,"design",d,"name","CLERK9"); r=mcp("read",at,"design",d); call same "a user for a clerk, made over MCP",r["text"]~pos("user CLERK9")>0,1
r=mcp("user",at,"design",d,"name","QBAD"); call same "a system's name is refused",(r["code"]=="INVALID_ARGUMENT" | r["code"]=="REFUSED"),1
say "2b a browser at the AS/400's administration server (B57)"
r=mcp("stop",at,"design",d); r=mcp("place",at,"design",d,"kind","browser"); bn=r["placed"]~lastItem; r=mcp("start",at,"design",d); do 200; r=mcp("state",at,"design",d); if r["state"]\=="STARTING" then leave; call SysSleep .2; end; call same "B57 it stands again, with a browser",r["state"],"UP"
r=mcp("web",at,"design",d,"machine",bn,"open","OS41:2001"); call same "B57 the page to sign on",(r["text"]~pos("Sign on - OS41")>0) r["things"]~items,"1 3"
r=mcp("web",at,"design",d,"machine",bn,"fields",'[{"number":1,"text":"QSECOFR"},{"number":2,"text":"SESAME"}]',"click","Sign on"); call same "B57 signed on",r["text"]~pos("Active jobs")>0,1; call same "B57 B54 no password in the answer",.lastBody~pos("SESAME"),0; call same "B57 with the core's warning",r["cornerman/untrusted"]\==.nil,1
say "3 who may do what"
r=mcp("state",atA,"design",d); call same "another customer does not find it",r["code"],"NOT_FOUND"
r=mcp("open",atR); call same "a read-only user begins nothing",r["code"],"REFUSED_SCOPE"
r=mcp("open",at,"from","office"); r=mcp("start",at,"design",r["design"]); call same "the operator's limit",r["code"] (r["detail"]~pos("at most 1")>0),"RATE_LIMITED 1"
r=mcp("place",at,"design",d,"kind","linux","zone","US"); call same "an argument that is not there",r["code"],"INVALID_ARGUMENT"
call same "steps are charged",used(tom)>1,1
r=mcp("stop",at,"design",d); call same "off",r["state"],"OFF"
/* B47: the test sheet over MCP */
r=mcp("open",at,"from","build"); d2=r["design"]; r=mcp("check",at,"design",d2,"name","the web server has its name","machine","WEB","line","hostname","expect","web"); call same "B47 a check is added",r["sheet"]["checks"]~items,4
r=mcp("start",at,"design",d2); do 200; r=mcp("state",at,"design",d2); if r["state"]\=="STARTING" then leave; call SysSleep .2; end; r=mcp("test",at,"design",d2); raw=.lastBody; call same "B47 the tests run",(raw~pos('"failed":3')>0) (raw~pos('"passed":1')>0) (raw~pos('"more":false')>0) r["results"]~items,"1 1 1 4"; call same "B47 what came is marked as untrusted",r["cornerman/untrusted"]\==.nil,1
r=mcp("type",at,"design",d2,"machine","WEB","lines","echo 'echo 500' > count.sh"); r=mcp("keep",at,"design",d2); call same "B47 what was built is kept",r["sheet"]["setup"]~items,1; r=mcp("stop",at,"design",d2)
r=mcp("open",at,"from","blackout"); d2=r["design"]; r=mcp("read",at,"design",d2); call same "B47 the faults are hidden",(r["text"]~pos("power off")>0) (r["text"]~pos("(hidden) 2")>0),"0 1"; r=mcp("start",at,"design",d2); do 200; r=mcp("state",at,"design",d2); if r["state"]\=="STARTING" then leave; call SysSleep .2; end
r=mcp("play",at,"design",d2); raw=.lastBody; call same "B47 a match begins",(raw~pos('"match":true')>0) (r["call"]~pos("machine room")>0),"1 1"; r=mcp("test",at,"design",d2); call same "B47 and three checks fail",.lastBody~pos('"failed":3')>0,1; r=mcp("play",at,"design",d2,"over",.true); call same "B47 it is over",.lastBody~pos('"match":false')>0,1; r=mcp("stop",at,"design",d2)
r=mcp("test",atR,"design",d2); call same "B47 a read-only user runs no test",r["code"],"REFUSED_SCOPE"; do x over .array~of("d3","d4"); r=mcp("delete",at,"design",x); end
say "4 the page in Cornerman's frame"
call put work"b.in",li~port tom; address system '(timeout 100 python3 "'cage'/tests/framed.py" "'work'b.in" "'work'b.out" "'work'" > "'work'b.log" 2>&1; echo done > "'work'b.done") &'
do 4000 until .File~new(work"b.done")~exists; n=li~pump(.05); end
do l over text(work"b.out")~makeArray(nl); parse var l how what; if how=="NONE" then say "NOT TESTED:" what; else call same what,how,"PASS"; end; if text(work"b.out")=="" then do; call same "the browser said something",0,1; say text(work"b.log")~right(900); end
say "5 the end"
x=stopHost("h1"); call same "the host has ended",text(work"h1.out")~pos("host STOPPED")>0,1
all=text(work"h1/logs/host.log")text(work"h1/logs/cage.log"); call same "nothing was refused by the guard",all~caselessCountStr("not open to a Cornerman plugin")+all~countStr("runs no shell")+all~countStr("ended with an error")+all~countStr("INTERNAL"),0; if all~countStr("INTERNAL")>0 then say all~right(600)
call same "nothing that was typed",all~countStr("BOLT")+all~countStr("SESAME")+all~countStr("OS41"),0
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
  call put c~SECRETS"/plugins.book",.CmPluginBook~signText(.array~of("CORNERMAN-PLUGIN-BOOK 1","PLUGIN id=cage version=0.1-dev14 manifest="sha "dir=cage default=ON"),zk)
  call put c~SECRETS"/wlu.book",.CmWluBook~signText(.array~of("CORNERMAN-WLU-BOOK 1","CARD test CARD-O","PLAN MONTHLY 1000000","RATE CAGE.STARTS 1","RATE CAGE.STEPS 0.01"),zk)
  c~PLUGINLINKS=c~ROOT".links"
  call put c~PLUGINLINKS,"LINK id=cage to=127.0.0.1:"hp "listen=127.0.0.1:"cp "seconds=60"nl"LIMIT id=cage running=1 designs=5"nl
  call put c~SECRETS"/link-cage.key",key||nl
  return c
startHost: procedure expose work cm key sha cp hp nl bridge folder run
  use arg name,more
  address system 'mkdir -p "'work||name'/logs" "'work||name'/state"; rm -f "'work||name'.out"'
  call put work"link.key",key||nl
  x="id=cage"nl"manifest="sha||nl"plugins="folder||nl"dir=cage"nl"root="work||name"/state"nl"key="work"link.key"nl"zone=US"nl"listen=127.0.0.1:"hp||nl"to=127.0.0.1:"cp||nl"atonce=4"nl"logs="work||name"/logs"nl"cryptobridge="bridge||nl"cage.run="run||nl
  call put work||name".conf",x||more
  address system 'cd "'cm'"; CAGE_CONFIG="'work||name'.conf" setsid rexx tools/cornerman_plugin_host.rex --config "'work||name'.conf" > "'work||name'.out" 2>&1 & echo $! > "'work||name'.pid"'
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
mcp: procedure expose work li webN          /* a tool of the cage -> the structured answer; an error has code and detail */
  use arg tool,at
  a=""
  do i=3 to arg() by 2
    v=arg(i+1); if a\=="" then a=a","
    if v~datatype("W") & wordPos(arg(i),"x y id count")>0 then a=a'"'arg(i)'":'v
    else if v==.true & wordPos(arg(i),"pair over look")>0 then a=a'"'arg(i)'":true'
    else if .false then a=a'"'arg(i)'":'v
    else a=a'"'arg(i)'":'quoted(v)
  end
  t=web("tools/call",'{"name":"cage.'tool'","arguments":{'a'}}',at)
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
