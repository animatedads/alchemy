"""make_cage_test.py CAGEBUILDER MAIN OUT - tests/unit_cage.rex from the cage builder's tests/cornerman.rex and Ringside's own part.
Kept in the package so that the test can be made again when the builder's test changes.  Claude (Fable 5.2), 31 Dec 2026."""
import sys
cg, mainf, outf = sys.argv[1:4]; L = open(cg + '/tests/cornerman.rex').read().split('\n')
i0 = [k for k, l in enumerate(L) if l.startswith('parse arg work holdDir')][0]; i1 = [k for k, l in enumerate(L) if l.startswith('hpid=startHost("h1","")')][0]; i2 = [k for k, l in enumerate(L) if l.startswith('say "5 the end"')][0]
head = '\n'.join(L[i0:i1 + 1]); tail = '\n'.join(L[i2:])
def rep(s, a, b, n=1):
    assert s.count(a) == n, (a[:60], s.count(a)); return s.replace(a, b)
head = rep(head, 'parse arg work holdDir bridge cm cage run .', 'parse arg work holdDir bridge cm cage run rs .')
head = rep(head, 'folder=cage"/plugin"; sha=.SHA256~new(text(folder"/cage/cornerman.plugin.json"))~digest~lower', '''folder=work"plugins"; address system 'mkdir -p "'folder'"; cp -r "'cage'/plugin/cage" "'rs'" "'folder'/"'      /* Ringside: both plugins in one folder */
sha=.SHA256~new(text(folder"/cage/cornerman.plugin.json"))~digest~lower; rsha=.SHA256~new(text(folder"/ringside/cornerman.plugin.json"))~digest~lower
cver=.json~fromJson(text(folder"/cage/cornerman.plugin.json"))["version"]; rver=.json~fromJson(text(folder"/ringside/cornerman.plugin.json"))["version"]''')
head = rep(head, '''address system 'rexx "'cage'/tools/make_manifest.rex" "'folder'/cage" > "'work'm.json"'\ncall same "the manifest is what the tool makes",text(work"m.json")==text(folder"/cage/cornerman.plugin.json"),1\n''', '')
head = rep(head, 'call same "state in the core",(s~plugins~stateOf("cage") s~plugins~reasonOf("cage"))~strip,"AVAILABLE"', 'call same "RC01 the cage builder and Ringside are loaded; no browser is here",(s~plugins~stateOf("cage") s~plugins~stateOf("ringside") s~plugins~reasonOf("ringside"))~strip,"AVAILABLE AVAILABLE"')
head = rep(head, 'seen=allPackages(.context~package,.set~new); inCore=0; do p over seen; if p~pos("CageService.cls")>0 | p~pos("SteelCage.cls")>0 then inCore=1; end; call same "no code of the cage in the core",inCore,0\n', '')
tail = rep(tail, 'expose work holdDir bridge cm folder cp hp key nl sha\n', 'expose work holdDir bridge cm folder cp hp key nl sha rsha cver rver\n')
tail = rep(tail, '"PLUGIN id=cage version=0.1-dev6 manifest="sha "dir=cage default=ON"),zk)', '"PLUGIN id=cage version="cver "manifest="sha "dir=cage default=ON","PLUGIN id=ringside version="rver "manifest="rsha "dir=ringside default=ON"),zk)')
tail = rep(tail, '"RATE CAGE.STARTS 1","RATE CAGE.STEPS 0.01"),zk)', '"RATE CAGE.STARTS 1","RATE CAGE.STEPS 0.01","RATE RINGSIDE.CHECKS 0.01"),zk)')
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
open(outf, 'w').write(top + head + '\n' + open(mainf).read() + tail)
