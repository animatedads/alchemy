/* unit_cage.rex - Ringside in the REAL Cornerman core with the REAL cage builder (its host and its keeper as programs of their own):
 * a manual and a recovery plan of a pair of AS/400 in a Steel Cage, written through the tools as an LLM calls them (MCP over HTTPS).
 * The set-up and the helpers are tests/cornerman.rex of oorexx_cornerman_cage (Claude (Opus 5.6), 29 Dec 2026), taken as they are by
 * tools/make_cage_test.py; Ringside's part is tests/cage_main.rex.  Architecture: Tom Dyer.  Claude (Fable 5.2), 31 Dec 2026.
 *   rexx tests/with_crypto.rex THIS WORKDIR HOLDPKG BRIDGE CORNERMAN CAGEBUILDER RUN RINGSIDEPLUGIN        see tests/run_cage.sh */
parse arg work holdDir bridge cm cage run rs .
numeric digits 20
if work~right(1)\=="/" then work=work"/"
nl="0a"x; site="https://cornerman.rasenfalcon.com"; .local~pass=0; .local~fail=0; webN=0; li=.nil; hpid=""
signal on syntax name died
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
clock=.ShClock~new; mailer=.ShRecordedMailer~new
key=.ShKeyVault~randomHex(32); base=30000+SysQueryProcess("PID")//9000*2; cp=base; hp=base+1
folder=work"plugins"; address system 'mkdir -p "'folder'"; cp -r "'cage'/plugin/cage" "'rs'" "'cage'/../oorexx_cornerman_brand_v0.1-dev2/plugin/brand" "'folder'/"'      /* Ringside: both plugins in one folder */
sha=.SHA256~new(text(folder"/cage/cornerman.plugin.json"))~digest~lower; rsha=.SHA256~new(text(folder"/ringside/cornerman.plugin.json"))~digest~lower
bsha=.SHA256~new(text(folder"/brand/cornerman.plugin.json"))~digest~lower
cver=.json~fromJson(text(folder"/cage/cornerman.plugin.json"))["version"]; rver=.json~fromJson(text(folder"/ringside/cornerman.plugin.json"))["version"]
say "1 the core"
c=node("core"); s=.ShCornerman~new(c,mailer,.ShRecordedTransport~new,clock)
call same "RC01 the cage builder and Ringside are loaded; no browser is here",(s~plugins~stateOf("cage") s~plugins~stateOf("ringside") s~plugins~reasonOf("ringside"))~strip,"AVAILABLE AVAILABLE"
tom=signIn("tom@example.test"); at=bearer(tom); ann=signIn("ann@example.test"); atA=bearer(ann)
rita=signIn("rita@example.test"); r=s~signin~resolve(rita); atR=bearer(rita); x=s~authority~revokeUser(r~ACCOUNT); x=s~authority~bindUser(r~ACCOUNT,r~TENANT,.CmRoles~READONLY)
lc=c~copy; lc~LISTENPORT=0; lc~TLSCERT=work"tls.crt"; lc~TLSKEY=work"tls.key"; lc~LISTENWORKERS=16; lc~LISTENHOSTS="cornerman.rasenfalcon.com"
li=.CmListener~new(lc); if \li~start(s) then do; say "FAIL listener" li~problem; exit 1; end
hpid=startHost("h1",""); x=startBrand("b1"); call same "the brand host is ready",text(work"b1.out")~pos("host READY plugin brand")>0,1
call same "the host is ready",text(work"h1.out")~pos("host READY plugin cage")>0,1
/* ---- Ringside's own checks begin here ---- */
.local~more=0; .local~person=0
say "2 the person switches a cage on; Ringside finds what is here"
l=.json~fromJson(web("tools/list","{}",at))["result"]["tools"]; n=0; m=0; do t over l; if t["name"]~left(5)=="cage." then n=n+1; if t["name"]~left(9)=="ringside." then m=m+1; end; call same "RC01 the tools of both, 23 or more of the cage",(n>=23) m,"1 15"
g=mcp("ringside.guide",at); call same "RC01 guide says what can be documented here",(g["text"]~pos("here now: a Steel Cage (cage).")>0) (g["text"]~pos("a web site (url)")>0),"1 0"
r=mcp("open",at,"from","pair"); d=r["design"]; r=mcp("start",at,"design",d); do 200; r=mcp("state",at,"design",d); if r["state"]\=="STARTING" then leave; call SysSleep .2; end; call same "the cage stands",r["state"],"UP"
r=mcp("ringside.open",at,"book","shop","url","https://example.org/","product","The shop system"); call same "RC02 a web site without the browser plugin",r["code"] (r["detail"]~pos("browser")>0),"PLUGIN_UNAVAILABLE 1"
r=mcp("ringside.open",at,"book","shop","url","https://example.org/","cage",d,"product","The shop system"); call same "RC02 not both",r["code"],"INVALID_ARGUMENT"
r=mcp("ringside.open",at,"book","shop","cage",d,"product","The shop system","reader","For the clerks and the operators of NODEA and NODEB."); call same "RC02 a book for the cage",r["state"],"OK"
say "3 a task at a terminal: the clerk signs on"
r=rs("begin",at,"book","shop","title","Sign on as a clerk","goal","You reach the shop system from a terminal."); call same "RC03 begin",r["state"],"OK"
r=rs("step",at,"book","shop","verb","open","at","CLERK","value","10.0.10.100"); call same "RC03 the terminal connects",r["text"]~left(10),"WRITTEN 1."; r=rs("expect",at,"book","shop","words","Sign On")
r=rs("step",at,"book","shop","verb","type","label","User","value","CLERK1"); u=r["text"]; r=rs("step",at,"book","shop","verb","type","label","Password","value",""); p=r["text"]
call same "RC03 the user is typed, the password by the desk",(u~pos("CLERK1")>0) (p~left(10)=="WRITTEN 3.") (p~pos("SESAME")=0),"1 1 1"
r=rs("step",at,"book","shop","verb","press","value","ENTER"); r2=rs("expect",at,"book","shop","words","Main Menu"); r3=rs("end",at,"book","shop")
call same "RC03 signed on, and kept",(r["text"]~left(10)=="WRITTEN 4.") r2["state"] r3["state"],"1 OK OK"
say "4 a task at a console, and what is refused"
r=rs("begin",at,"book","shop","title","Put a part into stock","goal","The part is in the table STOCK.")
r=rs("step",at,"book","shop","verb","dance","at","NODEA","value","x"); call same "RC09 a verb that a cage does not know",r["state"] (r["text"]~pos("open type press line happen")>0),"REFUSED 1"
r=rs("step",at,"book","shop","verb","line","at","CLERK","value","DSPMSG"); call same "RC19 line at a terminal names open",r["state"] (r["text"]~pos("is a terminal. Use open")>0),"REFUSED 1"
r=rs("step",at,"book","shop","verb","open","at","NODEA","value","10.0.10.100"); call same "RC19 open at a system names line",r["state"] (r["text"]~pos("verb line, at NODEA")>0),"REFUSED 1"
r=rs("step",at,"book","shop","verb","line","at","NOBODY","value","DSPLIBL"); call same "RC09 a machine that is not there",r["state"],"REFUSED"
r=rs("step",at,"book","shop","verb","line","at","NODEA","value","RUNSQL SQL('INSERT INTO SHOPHA/STOCK VALUES(''BOLT'', 10)')"); call same "RC04 a command at the console",r["text"]~left(10),"WRITTEN 1."
r=rs("step",at,"book","shop","verb","line","at","NODEA","value","RUNSQL SQL('SELECT * FROM SHOPHA/STOCK')"); r2=rs("expect",at,"book","shop","words","No such words here"); r3=rs("expect",at,"book","shop","words","BOLT"); r4=rs("end",at,"book","shop")
call same "RC04 what is seen, and only that",r2["state"] r3["state"] r4["state"],"REFUSED OK OK"
say "5 a recovery plan: the disaster first"
r=rs("begin",at,"book","shop","title","NODEA has lost its power","goal","The clerks work on at NODEB.","kind","runbook")
r=rs("step",at,"book","shop","verb","happen","value","power off NODEA"); call same "RC16 the disaster happens",r["text"]~left(10),"WRITTEN 1."
r=rs("step",at,"book","shop","verb","line","at","NODEB","value","DSPCLUINF"); r2=rs("expect",at,"book","shop","words","PARTITION")
r=rs("step",at,"book","shop","verb","line","at","NODEB","value","CHGCLUNODE SHOPCLU NODEA *CHGSTS"); r=rs("step",at,"book","shop","verb","line","at","NODEB","value","VRYCFG IASP1 *DEV *ON"); r=rs("step",at,"book","shop","verb","line","at","NODEB","value","STRTCPIFC '10.0.10.100'")
r=rs("step",at,"book","shop","verb","open","at","CLERK","value","10.0.10.100"); r3=rs("expect",at,"book","shop","words","NODEB"); r4=rs("end",at,"book","shop")
call same "RC16 the partner is seen as lost, the shop is brought to NODEB, a clerk reaches it",r2["state"] (r["text"]~left(10)=="WRITTEN 6.") r3["state"] r4["state"],"OK 1 OK OK"
r=rs("begin",at,"book","shop","title","Scratch","goal","G"); r=rs("step",at,"book","shop","verb","line","at","NODEA","value","DSPCLUINF"); r2=rs("drop",at,"book","shop")
call same "RC13 begin makes the cage as it was when it was switched on: NODEA has its power again",(r["text"]~pos("WRITTEN 1.")>0) (r["text"]~space~pos("NODEA ACTIVE")>0) r2["state"],"1 1 OK"
say "6 the whole again, in parts"
.local~more=0; .local~person=0; r=rs("check",at,"book","shop"); call same "RC15 check does all three again on a fresh system, in parts, and nothing waits for a person",(r["text"]~pos("3 of 3 proven.")>0) (.more>0) .person,"1 1 0"
r=rs("inorder",at,"book","shop"); r2=rs("inorder",at,"book","shop"); call same "RC18 inorder says how many of the three can be done on one system, and leaves nothing open",(r["state"]) (r["text"]~pos("of 3 can be done one after the other")>0) r2["state"],"OK 1 OK"; say "  inorder:" r["text"]~changestr("0a"x," / ")~left(300)
md=mcp("ringside.print",at,"book","shop","form","MD")["text"]; ll=mcp("ringside.print",at,"book","shop","form","LLM")["text"]; bk=mcp("ringside.read",at,"book","shop")["text"]
call same "RC15 the manual has the three parts",(md~pos("Sign on as a clerk")>0) (md~pos("CLERK1")>0) (md~pos("NODEA has lost its power")>0) (md~pos("CHGCLUNODE SHOPCLU NODEA *CHGSTS")>0) (ll~pos("STRTCPIFC")>0),"1 1 1 1 1"
call same "RC14 the password is in no page and not in the book",md~countStr("SESAME")+ll~countStr("SESAME")+bk~countStr("SESAME"),0
say "6b a machine without power in the middle of the work"
r=mcp("ringside.open",at,"book","order","cage",d,"product","The shop system")
r=rs("begin",at,"book","order","title","Switch NODEA off","goal","NODEA has no power."); r=rs("step",at,"book","order","verb","happen","value","power off NODEA"); r=rs("step",at,"book","order","verb","line","at","NODEB","value","DSPCLUINF"); r=rs("expect",at,"book","order","words","SHOPCLU"); r1=rs("end",at,"book","order")
r=rs("begin",at,"book","order","title","See the cluster at NODEA","goal","You see it."); r=rs("step",at,"book","order","verb","line","at","NODEA","value","DSPCLUINF"); r=rs("expect",at,"book","order","words","SHOPCLU"); r2=rs("end",at,"book","order")
r=rs("begin",at,"book","order","title","See the cluster at NODEB","goal","You see it."); do 6; r=rs("step",at,"book","order","verb","line","at","NODEB","value","DSPCLUINF"); r=rs("expect",at,"book","order","words","SHOPCLU"); end; r3=rs("end",at,"book","order")
call same "RC22 three tasks are written",r1["state"] r2["state"] r3["state"],"OK OK OK"
.local~more=0; r=rs("inorder",at,"book","order"); say "  inorder:" r["text"]~changestr("0a"x," / ")~left(400)
call same "RC22 the refused one stays refused, over several requests",(r["text"]~pos("2 of 3 can be done")=1) (r["text"]~pos("of ""See the cluster at NODEA""")>0) (.more>0),"1 1 1"
r=rs("inorder",at,"book","order","leave","No such task"); call same "RC23 a leaving task that is not there",r["state"] (r["text"]~pos("there is no task ""No such task""")>0),"REFUSED 1"
r=rs("inorder",at,"book","order","leave","See the cluster at NODEB"); call same "RC23 a leaving that does not help changes nothing",(r["text"]~pos("2 of 3 can be done")=1),1
say "7 another customer"
r=mcp("ringside.read",atA,"book","shop"); call same "RC08 another customer has no such book",r["code"],"NOT_FOUND"
r=mcp("ringside.open",atA,"book","mine","cage",d,"product","x"); r=rs("begin",atA,"book","mine","title","T","goal","G"); call same "RC08 and cannot use the first one's cage",r["state"] (r["text"]~pos("NOT_FOUND")>0),"REFUSED 1"
call same "RC10 the cage's steps are charged to the one who asked",used(tom)>1,1
b=mcp("brand.open",at,"from","bikes"); bid="b1";        /* the first brand of this customer */ r=mcp("ringside.open",at,"book","tone","cage",d,"product","The shop system","title","The cheap shop manual"); before=used(tom)
r=rs("voice",at,"book","tone","brand",bid,"channel","web"); call same "RC20 Brand names the word it never uses",r["state"] (r["text"]~pos("What Brand says")>0) (r["text"]~pos("cheap")>0),"OK 1 1"; if r["state"]\=="OK" then say "      " r["code"] r["text"]~left(300)
call same "RC20 the check is charged to Brand's meter",used(tom)>before,1
r=rs("voice",at,"book","tone","brand","b999","channel","web"); call same "RC21 no such brand",(r["state"]\=="OK") (r["text"]~pos("What Brand says")=0),"1 1"
say "8 a long manual and the real Brand"
r=mcp("ringside.open",at,"book","long","cage",d,"product","The shop system"); wrong=0; pad=copies("the state of the cluster is read here ",10)
do i=1 to 18; w="plain"; if i=18 then w="cheap"
  r=rs("begin",at,"book","long","title","Read the cluster" i,"goal","A" w "way:" pad); r=rs("step",at,"book","long","verb","line","at","NODEB","value","DSPCLUINF","note",pad,"warn",pad); if r["text"]~left(8)\=="WRITTEN " then wrong=wrong+1; r=rs("expect",at,"book","long","words","SHOPCLU"); r=rs("end",at,"book","long"); if r["state"]\=="OK" then wrong=wrong+1
end
ck=rs("check",at,"book","long"); md=mcp("ringside.print",at,"book","long","form","MD")["text"]; call same "RC25 a long manual is written and proven",wrong (ck["text"]~pos("18 of 18 proven.")=1) (md~length>20000) (md~length<40000),"0 1 1 1"
before=used(tom); r=rs("voice",at,"book","long","brand",bid,"channel","email"); one=used(tom)-before; parse value r["text"] with "Part 1 of 2:" p1 "Part 2 of 2:" p2
call same "RC25 two parts, and the word is found in the second only",r["state"] (p1~pos("cheap")>0) (p2~pos("cheap")>0) (r["text"]~pos("NOT CHECKED")>0),"OK 0 1 0"
before=used(tom); r=rs("voice",at,"book","tone","brand",bid,"channel","email"); call same "RC25 two parts cost twice what one costs",(used(tom)-before>0) (one=2*(used(tom)-before)),"1 1"
r=rs("voice",at,"book","tone","brand",bid,"channel","emial"); call same "RC26 a misspelt channel is Brand's finding",(r["text"]~pos("NO_CHANNEL")>0) (r["text"]~pos("emial")>0),"1 1"
r=mcp("stop",at,"design",d)
say "5 the end"
x=stopHost("b1"); x=stopHost("h1"); call same "the host has ended",text(work"h1.out")~pos("host STOPPED")>0,1
all=text(work"h1/logs/host.log")text(work"h1/logs/cage.log"); call same "nothing was refused by the guard",all~caselessCountStr("not open to a Cornerman plugin")+all~countStr("runs no shell")+all~countStr("ended with an error")+all~countStr("INTERNAL"),0; if all~countStr("INTERNAL")>0 then say all~right(600)
call same "RC14 nothing that was typed is in a log, and no password",all~countStr("BOLT")+all~countStr("SESAME")+all~countStr("CLERK1"),0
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
node: procedure expose work holdDir bridge cm folder cp hp key nl sha rsha cver rver bsha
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
  call put c~SECRETS"/plugins.book",.CmPluginBook~signText(.array~of("CORNERMAN-PLUGIN-BOOK 1","PLUGIN id=cage version="cver "manifest="sha "dir=cage default=ON","PLUGIN id=ringside version="rver "manifest="rsha "dir=ringside default=ON","PLUGIN id=brand version=0.1-dev2 manifest="bsha "dir=brand default=ON"),zk)
  call put c~SECRETS"/wlu.book",.CmWluBook~signText(.array~of("CORNERMAN-WLU-BOOK 1","CARD test CARD-O","PLAN MONTHLY 1000000","RATE CAGE.STARTS 1","RATE CAGE.STEPS 0.01","RATE RINGSIDE.CHECKS 0.01","RATE BRAND.CHECKS 0.01","RATE BRAND.BRIEFS 0.01"),zk)
  c~PLUGINLINKS=c~ROOT".links"
  call put c~PLUGINLINKS,"LINK id=cage to=127.0.0.1:"hp "listen=127.0.0.1:"cp "seconds=60"nl"LIMIT id=cage running=1 designs=5"nl
  call put c~SECRETS"/link-cage.key",key||nl
  call lineout c~PLUGINLINKS,"LINK id=brand to=127.0.0.1:"||(hp+2) "listen=127.0.0.1:"||(cp+2) "seconds=60"; call lineout c~PLUGINLINKS
  call put c~SECRETS"/link-brand.key",key||nl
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
startBrand: procedure expose work cm key bsha cp hp nl bridge folder
  use arg name
  address system 'mkdir -p "'work||name'/logs" "'work||name'/state"; rm -f "'work||name'.out"'
  call put work"brand.key",key||nl
  x="id=brand"nl"manifest="bsha||nl"plugins="folder||nl"dir=brand"nl"root="work||name"/state"nl"key="work"brand.key"nl"zone=US"nl"listen=127.0.0.1:"||(hp+2)||nl"to=127.0.0.1:"||(cp+2)||nl"atonce=4"nl"logs="work||name"/logs"nl"cryptobridge="bridge||nl
  call put work||name".conf",x
  address system 'cd "'cm'"; setsid rexx tools/cornerman_plugin_host.rex --config "'work||name'.conf" > "'work||name'.out" 2>&1 & echo $! > "'work||name'.pid"'
  do 600 until text(work||name".out")~pos("host R")>0 | text(work||name".out")~pos("Error")>0; call SysSleep .05; end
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
  if tool~pos(".")=0 then tool="cage."tool      /* Ringside: its tools are called by their whole name */
  t=web("tools/call",'{"name":"'tool'","arguments":{'a'}}',at)
  .local~lastBody=t
  r=.json~fromJson(t)
  if r["result"]==.nil then return r["error"]
  return r["result"]["structuredContent"]
quoted: procedure
  use arg v
  return '"'v~changestr("\","\\")~changestr('"','\"')~changestr("0a"x,"\n")~changestr("09"x,"\t")~changestr("0d"x,"")'"'
rs: procedure expose work li webN      /* a tool of Ringside, called again while it says MORE; .more and .person count */
  a=""; do i=3 to arg() by 2; if a\=="" then a=a","; a=a'"'arg(i)'":'quoted(arg(i+1)); end
  do 25
    t=web("tools/call",'{"name":"ringside.'arg(1)'","arguments":{'a'}}',arg(2)); .local~lastBody=t; r=.json~fromJson(t)
    if r["result"]==.nil then do; r=r["error"]; r["state"]="ERROR"; r["text"]=t~left(300); return r; end
    r=r["result"]["structuredContent"]
    if r["state"]==.nil then do; r["state"]="ERROR" r["code"]; r["text"]=r["detail"]; return r; end
    if r["state"]=="MORE" then do; .local~more=.more+1; iterate; end
    if r["state"]=="WAITS_FOR_PERSON" then .local~person=.person+1
    return r
  end
  return r
::requires "CornermanAllowance.cls"
::requires "CornermanService.cls"
::requires "CornermanHost.cls"
::requires "CornermanListener.cls"
::requires "TestZones.cls"
::requires "json.cls"
