/* test_cornerman.rex - Cornerman and the bench as two programs, and calls as an LLM makes them: MCP over HTTPS.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.  The helpers for a test core (node, signIn, bearer,
 * start) follow Cornerman's own tests/unit_ownmi.rex (Claude (Opus 5.6), Cornerman chat).
 *   rexx tests/with_crypto.rex THIS WORKDIR HOLDPKG BRIDGE CORNERMAN BENCH [PLACES...]        see run_cornerman.sh */
parse arg work holdDir bridge cm bench placeWords
numeric digits 20
if work~right(1)\=="/" then work=work"/"
nl="0a"x; site="https://cornerman.rasenfalcon.com"; .local~pass=0; .local~fail=0; webN=0; li=.nil; hpid=""
if placeWords=="" then placeWords="BenchOwnPlaces.cls BenchOwnPlaces 2"
signal on syntax name died
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
clock=.ShClock~new; mailer=.ShRecordedMailer~new
key=.ShKeyVault~randomHex(32); base=30000+SysQueryProcess("PID")//9000*2; cp="127.0.0.1:"base; hp="127.0.0.1:"base+1
/* BENCH_MI=FOLDER HOST CORE: the bench is in a booted MI of its own (tests/boot.sh of oorexx_cornerman_bench_mi) */
parse value value("BENCH_MI",,"ENVIRONMENT") with mi there here .
if mi\=="" then do; key=text(mi"/secrets/link.key")~strip("T",nl); hp=there; cp=here; end
folder=bench"/plugin"; sha=.SHA256~new(text(folder"/bench/cornerman.plugin.json"))~digest~lower

say "1 the manifest"
address system 'rexx "'bench'/tools/make_manifest.rex" "'folder'/bench" > "'work'm.json"'
call same "the manifest is what the tool makes from BenchTools",text(work"m.json")==text(folder"/bench/cornerman.plugin.json"),1

say "2 the core: a node with the bench in its signed book"
c=node("core"); s=.ShCornerman~new(c,mailer,.ShRecordedTransport~new,clock)
call same "state in the core",(s~plugins~stateOf("bench") s~plugins~reasonOf("bench"))~strip,"AVAILABLE"
seen=allPackages(.context~package,.set~new); inCore=0
do p over seen; if p~pos("BenchService.cls")>0 | p~pos("BenchSurface.cls")>0 then inCore=1; end
call same "no code of the bench in the core",inCore,0
tom=signIn("tom@example.test"); at=bearer(tom); ann=signIn("ann@example.test"); atA=bearer(ann)
rita=signIn("rita@example.test"); r=s~signin~resolve(rita); atR=bearer(rita)
x=s~authority~revokeUser(r~ACCOUNT); x=s~authority~bindUser(r~ACCOUNT,r~TENANT,.CmRoles~READONLY)
lc=c~copy; lc~LISTENPORT=0; lc~TLSCERT=work"tls.crt"; lc~TLSKEY=work"tls.key"; lc~LISTENWORKERS=16; lc~LISTENHOSTS="cornerman.rasenfalcon.com"
li=.CmListener~new(lc); if \li~start(s) then do; say "FAIL listener" li~problem; exit 1; end
r=mcp("engines",at); call same "without the bench's MI: a refusal that says ask again",r["code"] r["retryable"],"PLUGIN_UNAVAILABLE 1"

say "3 the bench's own program, and the tools an LLM sees"
hpid=startHost("h1",""); call same "the host is ready",text(work"h1.out")~pos("host READY plugin bench")>0,1
l=.json~fromJson(web("tools/list","{}",at))["result"]["tools"]; n=0; strange=""
do t over l
  if t["name"]~left(6)\=="bench." then iterate
  n=n+1; if t["annotations"]\==.nil then if t["annotations"]["openWorldHint"]\==.nil then strange=strange t["name"]~substr(7)
end
call same "sixteen tools",n,16; call same "marked as text of strangers",strange~makearray(" ")~sort~makestring("L"," ")~strip,"changes compare explore fault memory open rollback run sessions source state step why"
r=mcp("engines",at); ids=""; do e over r["engines"]; ids=ids e["engine"]; end
call same "C++ is not offered unless the operator says so",ids~word(1) ids~word(2) wordpos("cpp",ids),"c objc 0"; call same "PL/I, thirteen machines and three IBM languages",(wordpos("pl1",ids)>0) (ids~words-3),"1 16"
r=mcp("open",at,"engine","cpp","source","int main(){return 0;}"); call same "nor opened by name",r["code"],"INVALID_ARGUMENT"

say "4 an LLM finds a bug"
w0=used(tom)
r=mcp("open",at,"engine","c","source",text(bench"/examples/orders.c"),"title","two orders"); sid=r["session"]; call same "opened at step 0",sid r["step"] r["ended"],"s1 0 0"
r=mcp("run",at,"session",sid); call same "runs to its end",r["stopped"] r["value"],"RETURNED 8"; last=r["step"]
raw=.lastBody; call same "numbers and yes-or-no are typed, a value is text",(raw~pos('"step":'last)>0) (raw~pos('"ended":true')>0) (raw~pos('"value":"8"')>0),"1 1 1"
r=mcp("explore",at,"session",sid); trial=""
do t over r["trials"]; if t["refusal"]\==.nil then trial=t; end
call same "explore finds the call that is not checked",trial["name"] trial["number"] trial["refusal"]["code"],"malloc 2 UB_NULL"
r=mcp("fault",at,"session",sid,"step",trial["forkStep"],"kind","api_fail","name",trial["name"],"value","2"); call same "a timeline with that fault",r["timeline"] r["parent"] r["fault"]["name"],"t1 main malloc"
r=mcp("run",at,"session",sid,"timeline","t1"); call same "stops where the program goes wrong",r["stopped"] r["refusal"]["code"] r["refusal"]["line"],"REFUSED UB_NULL 7"; bad=r["step"]
r=mcp("why",at,"session",sid,"timeline","t1","step",bad,"target","p"); call same "and why says who wrote the pointer",r["write"]["line"] r["write"]["new"],"6 NULL"
r=mcp("state",at,"session",sid,"timeline","t1","step",bad); call same "the state there",r["function"] r["line"],"add 7"
call same "a program's text comes with the core's warning",r["cornerman/untrusted"]\==.nil,1
r=mcp("step",at,"session",sid,"timeline","t1","from",bad,"count",-1,"unit","line"); call same "one line back",r["line"],6
r=mcp("open",at,"engine","c","source",text(bench"/examples/digest.c"),"platform","aix32","libraries","openssl"); lsid=r["session"]
r=mcp("run",at,"session",lsid); call same "a library call from a program run as on AIX",r["stopped"] r["value"],"RETURNED 44"
r=mcp("state",at,"session",lsid,"step",r["step"]); x=r["libraryCalls"]; call same "what crossed",x~items x[2]["out"]~left(8) x[2]["platformAbi"],"2 2cf24dba aix-power32-integer"
r=mcp("fault",at,"session",lsid,"step",0,"kind","bad_answer","name","SHA256","value","2"); r=mcp("run",at,"session",lsid,"timeline","t1"); call same "a wrong answer from the library",r["value"],172
r=mcp("close",at,"session",lsid)
r=mcp("open",at,"engine","c","source",'#include <openssl/md5.h>'nl'int main(void){unsigned char m[16]; MD5((unsigned char *)"hello",5,m); return m[0]*256+m[15];}',"libraries","openssl"); lsid=r["session"]
r=mcp("run",at,"session",lsid); call same "MD5 there, as md5sum has it",r["value"],23954; r=mcp("close",at,"session",lsid)
r=mcp("open",at,"engine","c","source",text(bench"/examples/copy.c"),"files","@file notes.txt"||"0a"x||"hello files"||"0a"x); fsid=r["session"]
r=mcp("run",at,"session",fsid); r=mcp("explore",at,"session",fsid); silent=""; do t over r["trials"]; if t["unnoticed"]==1 then silent=silent t["name"]||t["number"]; end
call same "explore names the writes that are lost without a word",silent~strip,"fwrite1 fwrite2"
r=mcp("fault",at,"session",fsid,"step",0,"kind","short_io","name","fwrite","value","1"); r=mcp("run",at,"session",fsid,"timeline","t1"); r=mcp("state",at,"session",fsid,"timeline","t1","step",r["step"])
call same "and the file that is left",r["files"][2]["name"] r["files"][2]["size"],"copy.txt 5"; r=mcp("close",at,"session",fsid)
r=mcp("rollback",at,"session",sid,"timeline","t1","step",0); call same "a rollback to before the fault has none",r["parent"] (r["fault"]==.nil),"t1 1"
r=mcp("compare",at,"session",sid,"two","t1"); call same "where the two part",r["same"] r["firstDifference"],"0" trial["callStep"]
r=mcp("memory",at,"session",sid,"step",last-4,"address","heap2","count",4); call same "memory",r["cells"]~items,4
r=mcp("changes",at,"session",sid,"first",1,"last",3); call same "changes",r["steps"]~items r["steps"][1]["step"],"3 1"
r=mcp("breakpoint",at,"session",sid,"line",19); r=mcp("run",at,"session",sid); call same "a breakpoint",r["stopped"] r["line"],"BREAKPOINT 19"
w1=used(tom); call same "steps are charged",(w1>w0),1
r=mcp("state",at,"session",sid,"step",3); call same "reading is not",used(tom),w1

say "5 a chip"
r=mcp("open",at,"engine","asm-z80","source",text(value("BENCH_ASM",,"ENVIRONMENT")"/examples/hello.z80")); z=r["session"]; call same "registers",r["registers"]~items>5,1
r=mcp("run",at,"session",z); call same "runs",r["ended"],1
r=mcp("fault",at,"session",z,"step",1,"kind","register","name",mcp("state",at,"session",z,"step",1)["registers"][1]["name"],"value","7"); call same "a register changed by hand",r["timeline"],"t1"

say "6 who may do what"
r=mcp("state",atA,"session",sid,"step",0); call same "another customer does not find the session",r["code"],"NOT_FOUND"
r=mcp("sessions",atA); call same "and has none",r["sessions"]~items,0
r=mcp("open",atR,"engine","c","source","int main(){return 1;}"); call same "a read-only user opens nothing",r["code"],"REFUSED_SCOPE"
r=mcp("open",at,"engine","c","source","x","zone","US"); call same "an argument the tool does not have",r["code"],"INVALID_ARGUMENT"
r=mcp("open",at,"engine","c","source","int main(){ return }"); call same "a program that is not C",(r["code"]~words+(r["refusal"]\==.nil)>0),1
r=mcp("state",at,"session","s1/../x","step",0); call same "a session name that is a path",r["code"],"NOT_FOUND"
do forever                                 /* LIMIT sessions=5 */
  r=mcp("open",at,"engine","c","source","int main(){return 1;}"); if r["code"]\==.nil then leave
end
call same "the operator's limit of sessions",r["code"] (r["detail"]~pos("5 sessions")>0),"RATE_LIMITED 1"
n=mcp("sessions",at)["sessions"]~items; call same "five are open",n,5
r=mcp("sessions",at); r=mcp("close",at,"session",r["sessions"][5]["session"]); r=mcp("sessions",at); call same "one closed",r["sessions"]~items,4

say "7 output that is not text"
r=mcp("open",at,"engine","c","source",'#include <stdio.h>'nl'int main(void){ putchar(255); putchar(65); return 0; }'); o=r["session"]
if o==.nil then call same "opened",r["code"] r["detail"],"a session"
else do
  r=mcp("run",at,"session",o); r=mcp("state",at,"session",o,"step",r["step"]); call same "a byte that is not UTF-8 is shown, and it is said",r["output"] (r["shownDifferently"]\==.nil),"\xFFA 1"
end

say "8 the bench's MI goes away and comes back"
x=stopHost("h1"); call same "the host has ended",text(work"h1.out")~pos("host STOPPED")>0,1
r=mcp("state",at,"session",sid,"step",0); call same "meanwhile",r["code"],"PLUGIN_UNAVAILABLE"
hpid=startHost("h1",""); r=mcp("sessions",at); call same "the sessions are still there",r["sessions"]~items r["sessions"][1]["title"] r["sessions"][1]["timelines"]~items,"5 two orders 3"
r=mcp("state",at,"session",sid,"timeline","t1","step",bad); call same "and the same state at the same step",r["function"] r["line"],"add 7"

if mi=="" then do
say "9 a bench that is not set up"
x=stopHost("h1"); hpid=startHost("h2","bench.test=0"nl"bench.places=BenchOwnPlaces.cls BenchOwnPlaces 1"nl)
r=mcp("engines",at); call same "a place in the bench's own process is refused on a node",r["code"] r["detail"],"PLUGIN_UNAVAILABLE the bench is not set up on this node"
call same "the log says why",text(work"h2/logs/bench.log")~pos("for tests only")>0,1
x=stopHost("h2")
end
else x=stopHost("h1")

say "10 what the logs hold"
lg=work"h1/logs"; if mi\=="" then lg=mi"/state/logs"
all=text(lg"/host.log")text(lg"/bench.log"); call same "both logs are there",(all~length>2000),1
call same "nothing was refused by the guard",all~caselessCountStr("not open to a Cornerman plugin")+all~countStr("runs no shell")+all~countStr("ended with an error")+all~countStr("INTERNAL"),0
call same "nothing of a program",all~countStr("putchar")+all~countStr("two orders")+all~countStr("malloc"),0
say .pass "passed," .fail "failed"
x=li~stop
exit (.fail>0)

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
  call put c~SECRETS"/plugins.book",.CmPluginBook~signText(.array~of("CORNERMAN-PLUGIN-BOOK 1","PLUGIN id=bench version=0.1-dev14 manifest="sha "dir=bench default=ON"),zk)
  call put c~SECRETS"/wlu.book",.CmWluBook~signText(.array~of("CORNERMAN-WLU-BOOK 1","CARD test CARD-O","PLAN MONTHLY 1000000","RATE BENCH.STEPS 0.01"),zk)
  c~PLUGINLINKS=c~ROOT".links"
  call put c~PLUGINLINKS,"LINK id=bench to="hp "listen="cp "seconds=60"nl"LIMIT id=bench sessions=5"nl
  call put c~SECRETS"/link-bench.key",key||nl
  return c
startHost: procedure expose work cm key sha cp hp nl bridge folder placeWords mi
  use arg name,more
  if mi\=="" then do                          /* boot.sh starts the MI; its console is the host's output */
    call SysFileDelete mi"/console"; call put mi"/boot","1"
    do 3600 until text(mi"/console")~pos("host R")>0; call SysSleep .25; end
    call put work||name".out",text(mi"/console"); return ""
  end
  address system 'mkdir -p "'work||name'/logs" "'work||name'/state"; rm -f "'work||name'.out"'
  call put work"link.key",key||nl
  x="id=bench"nl"manifest="sha||nl"plugins="folder||nl"dir=bench"nl"root="work||name"/state"nl"key="work"link.key"nl"zone=US"nl"bench.libraries=openssl"nl"listen="hp||nl"to="cp||nl"atonce=4"nl"logs="work||name"/logs"nl"cryptobridge="bridge||nl"bench.places="placeWords||nl
  if more=="" then x=x"bench.test=1"nl
  call put work||name".conf",x||more
  address system 'cd "'cm'"; BENCH_CONFIG="'work||name'.conf" setsid rexx tools/cornerman_plugin_host.rex --config "'work||name'.conf" > "'work||name'.out" 2>&1 & echo $! > "'work||name'.pid"'
  do 600 until text(work||name".out")~pos("host R")>0 | text(work||name".out")~pos("Error")>0; call SysSleep .05; end
  return text(work||name".pid")~strip(,nl)
stopHost: procedure expose work mi
  use arg name
  numeric digits 20
  if mi\=="" then do
    call put mi"/state/state/host.stop","1"; do 480 until text(mi"/console")~pos("host STOPPED")>0; call SysSleep .25; end
    call put work||name".out",text(mi"/console"); call put mi"/halt","1"; do 80 until \SysFileExists(mi"/halt"); call SysSleep .25; end; return 0
  end
  call put work||name"/state/host.stop","x"
  do 200 until text(work||name".out")~pos("host STOPPED")>0; call SysSleep .05; end
  p=text(work||name".pid")~strip(,"0a"x); ended=0
  do 200 until ended; call SysSleep .1; ended=\.File~new("/proc/"p)~exists; end
  call same "the bench's process has ended by itself",ended,1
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
mcp: procedure expose work li webN          /* a tool of the bench -> the structured answer; an error has code and detail */
  use arg tool,at
  a=""
  do i=3 to arg() by 2
    v=arg(i+1); if a\=="" then a=a","
    if v~datatype("W") & arg(i)\=="value" then a=a'"'arg(i)'":'v
    else a=a'"'arg(i)'":'quoted(v)
  end
  t=web("tools/call",'{"name":"bench.'tool'","arguments":{'a'}}',at)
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
