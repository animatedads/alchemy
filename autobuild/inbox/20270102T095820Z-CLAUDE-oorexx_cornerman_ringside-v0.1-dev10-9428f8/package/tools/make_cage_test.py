"""make_cage_test.py CAGEBUILDER MAIN OUT - tests/unit_cage.rex from the cage builder's tests/cornerman.rex and Ringside's own part.
Kept in the package so that the test can be made again when the builder's test changes.  Claude (Fable 5.2), 31 Dec 2026."""
import re, sys
cg, mainf, outf = sys.argv[1:4]; L = open(cg + '/tests/cornerman.rex').read().split('\n')
i0 = [k for k, l in enumerate(L) if l.startswith('parse arg work holdDir')][0]; i1 = [k for k, l in enumerate(L) if l.startswith('hpid=startHost("h1","")')][0]; i2 = [k for k, l in enumerate(L) if l.startswith('say "5 the end"')][0]
head = '\n'.join(L[i0:i1 + 1]); tail = '\n'.join(L[i2:])
def rep(s, a, b, n=1):
    assert s.count(a) == n, (a[:60], s.count(a)); return s.replace(a, b)
head = rep(head, 'parse arg work holdDir bridge cm cage run .', 'parse arg work holdDir bridge cm cage run rs .')
head = rep(head, 'folder=cage"/plugin"; sha=.SHA256~new(text(folder"/cage/cornerman.plugin.json"))~digest~lower', '''folder=work"plugins"; address system 'mkdir -p "'folder'"; cp -r "'cage'/plugin/cage" "'rs'" "'cage'/../oorexx_cornerman_brand_v0.1-dev2/plugin/brand" "'folder'/"'      /* Ringside: both plugins in one folder */
sha=.SHA256~new(text(folder"/cage/cornerman.plugin.json"))~digest~lower; rsha=.SHA256~new(text(folder"/ringside/cornerman.plugin.json"))~digest~lower
bsha=.SHA256~new(text(folder"/brand/cornerman.plugin.json"))~digest~lower
cver=.json~fromJson(text(folder"/cage/cornerman.plugin.json"))["version"]; rver=.json~fromJson(text(folder"/ringside/cornerman.plugin.json"))["version"]''')
head = rep(head, '''address system 'rexx "'cage'/tools/make_manifest.rex" "'folder'/cage" > "'work'm.json"'\ncall same "the manifest is what the tool makes",text(work"m.json")==text(folder"/cage/cornerman.plugin.json"),1\n''', '')
head = rep(head, 'call same "state in the core",(s~plugins~stateOf("cage") s~plugins~reasonOf("cage"))~strip,"AVAILABLE"', 'call same "RC01 the cage builder and Ringside are loaded; no browser is here",(s~plugins~stateOf("cage") s~plugins~stateOf("ringside") s~plugins~reasonOf("ringside"))~strip,"AVAILABLE AVAILABLE"')
head = rep(head, 'seen=allPackages(.context~package,.set~new); inCore=0; do p over seen; if p~pos("CageService.cls")>0 | p~pos("SteelCage.cls")>0 then inCore=1; end; call same "no code of the cage in the core",inCore,0\n', '')
tail = rep(tail, 'expose work holdDir bridge cm folder cp hp key nl sha\n', 'expose work holdDir bridge cm folder cp hp key nl sha rsha cver rver bsha\n')
tail = rep(tail, '"PLUGIN id=cage version='+re.search(r'PLUGIN id=cage version=([0-9a-z.-]+) ', tail).group(1)+' manifest="sha "dir=cage default=ON"),zk)', '"PLUGIN id=cage version="cver "manifest="sha "dir=cage default=ON","PLUGIN id=ringside version="rver "manifest="rsha "dir=ringside default=ON","PLUGIN id=brand version=0.1-dev2 manifest="bsha "dir=brand default=ON"),zk)')
tail = rep(tail, '"RATE CAGE.STARTS 1","RATE CAGE.STEPS 0.01"),zk)', '"RATE CAGE.STARTS 1","RATE CAGE.STEPS 0.01","RATE RINGSIDE.CHECKS 0.01","RATE BRAND.CHECKS 0.01","RATE BRAND.BRIEFS 0.01"),zk)')
tail = rep(tail, '''  t=web("tools/call",'{"name":"cage.'tool'","arguments":{'a'}}',at)''', '''  if tool~pos(".")=0 then tool="cage."tool      /* Ringside: its tools are called by their whole name */
  t=web("tools/call",'{"name":"'tool'","arguments":{'a'}}',at)''')
tail = rep(tail, 'call same "nothing that was typed",all~countStr("BOLT")+all~countStr("SESAME")+all~countStr("OS41"),0', 'call same "RC14 nothing that was typed is in a log, and no password",all~countStr("BOLT")+all~countStr("SESAME")+all~countStr("CLERK1"),0')
tail = rep(tail, '::requires "CornermanAllowance.cls"', r'''rs: procedure expose work li webN      /* a tool of Ringside, called again while it says MORE; .more and .person count */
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
::requires "CornermanAllowance.cls"''')
top = '''/* unit_cage.rex - Ringside in the REAL Cornerman core with the REAL cage builder (its host and its keeper as programs of their own):
 * a manual and a recovery plan of a pair of AS/400 in a Steel Cage, written through the tools as an LLM calls them (MCP over HTTPS).
 * The set-up and the helpers are tests/cornerman.rex of oorexx_cornerman_cage (Claude (Opus 5.6), 29 Dec 2026), taken as they are by
 * tools/make_cage_test.py; Ringside's part is tests/cage_main.rex.  Architecture: Tom Dyer.  Claude (Fable 5.2), 31 Dec 2026.
 *   rexx tests/with_crypto.rex THIS WORKDIR HOLDPKG BRIDGE CORNERMAN CAGEBUILDER RUN RINGSIDEPLUGIN        see tests/run_cage.sh */
'''
# dev5: brand runs in its own MI as cage does: one more link, key and host
full = top + head + '\n' + open(mainf).read() + tail
full = rep(full, 'call put c~SECRETS"/link-cage.key",key||nl\n', 'call put c~SECRETS"/link-cage.key",key||nl\n  call lineout c~PLUGINLINKS,"LINK id=brand to=127.0.0.1:"||(hp+2) "listen=127.0.0.1:"||(cp+2) "seconds=60"; call lineout c~PLUGINLINKS\n  call put c~SECRETS"/link-brand.key",key||nl\n')
full = rep(full, 'hpid=startHost("h1",""); ', 'hpid=startHost("h1",""); x=startBrand("b1"); call same "the brand host is ready",text(work"b1.out")~pos("host READY plugin brand")>0,1\n')
full = rep(full, 'x=stopHost("h1"); ', 'x=stopHost("b1"); x=stopHost("h1"); ')
full = rep(full, 'signIn: procedure expose s mailer\n', '''startBrand: procedure expose work cm key bsha cp hp nl bridge folder
  use arg name
  address system 'mkdir -p "'work||name'/logs" "'work||name'/state"; rm -f "'work||name'.out"'
  call put work"brand.key",key||nl
  x="id=brand"nl"manifest="bsha||nl"plugins="folder||nl"dir=brand"nl"root="work||name"/state"nl"key="work"brand.key"nl"zone=US"nl"listen=127.0.0.1:"||(hp+2)||nl"to=127.0.0.1:"||(cp+2)||nl"atonce=4"nl"logs="work||name"/logs"nl"cryptobridge="bridge||nl
  call put work||name".conf",x
  address system 'cd "'cm'"; setsid rexx tools/cornerman_plugin_host.rex --config "'work||name'.conf" > "'work||name'.out" 2>&1 & echo $! > "'work||name'.pid"'
  do 600 until text(work||name".out")~pos("host R")>0 | text(work||name".out")~pos("Error")>0; call SysSleep .05; end
  return 0
signIn: procedure expose s mailer
''')
open(outf, 'w').write(full)
