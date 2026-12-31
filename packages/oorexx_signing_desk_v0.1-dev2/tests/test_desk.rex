/* test_desk.rex WORK -- the desk and the node's side, with a scratch key, a scratch estate and a folder that stands in for the node.
 * With REPO_ROOT also every plugin that is really published, signed for and taken by Cornerman's own tool.
 * oorexx_signing_desk v0.1-dev2.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 31 Dec 2026. */
parse arg w .; parse source . . me; h=me~left(me~lastPos("/tests/")-1)
.local~w=w; .local~h=h; .local~pass=0; .local~fail=0; .local~nl="0a"x
call sh "mkdir -p" w"/est" w"/k && cd" w"/k && ssh-keygen -q -t ed25519 -N '' -C test -f tom && ssh-keygen -q -t ed25519 -N '' -C test -f other"
call sh "cd" w"/est && git init -q -b main && git config user.email t@example.org && git config user.name test"
/* ---- an estate */
call plugin "oorexx_a_v0.1-dev9", "alpha", "0.1-dev9", "CORE_MI", ">=0.1-dev30", "READ:alpha.old"
call plugin "oorexx_a_v0.1-dev10", "alpha", "0.1-dev10", "CORE_MI", ">=0.1-dev30", "READ:alpha.read"
call plugin "oorexx_b_v0.1-dev1", "beta", "0.1-dev1", "OWN_MI", ">=0.1-dev40", "READ:beta.read"
call plugin "oorexx_c_v0.1-dev1", "gamma", "0.1-dev1", "CORE_MI", ">=0.1-dev30", "READ:gamma.read", "alpha.read zeta.go"
call plugin "oorexx_d_v0.1-dev1/one", "delta", "0.1-dev1", "CORE_MI", ">=0.1-dev30", "READ:delta.read"; call plugin "oorexx_d_v0.1-dev1/two", "delta", "0.1-dev1", "OWN_MI", ">=0.1-dev30", "READ:delta.read"
call plugin "oorexx_e_v0.1-dev1", "evil", "0.1-dev1", "CORE_MI", ">=0.1-dev30", "READ:evil.read", , "../../etc/passwd"
call put w"/est/packages/oorexx_f_v0.1/signing.request", "kind=file"nl()"node=n1"nl()"file=run.sh"nl()"what=Runs a check"nl()"why=The check is due"nl()"otherwise=Nothing happens"nl()
call put w"/est/packages/oorexx_f_v0.1/run.sh", "#!/bin/sh"nl()"echo "||"1b"x"[2J hello"nl()
call put w"/est/packages/oorexx_g_v0.1/signing.request", "kind=file"nl()"node=n1"nl()"file=../x"nl()"what=w"nl()"why=y"nl()"otherwise=o"nl()
call commit; call sh "mkdir -p" w"/h/nodes"; call put w"/h/nodes/n1.node", "core=0.1-dev36"nl()
/* ---- what is shown */
o=desk("q")
call check o~pos("Cornerman on n1: 0.1-dev36, from n1.node, NOT measured")>0, "without an answer of the node the file's version is used, and that is said"
call put w"/health", '{"role":"MAIN","status":"ok","version":"0.1-dev41"}'nl(); call put w"/h/nodes/n1.node", "core=0.1-dev36"nl()"health=file://"w"/health"nl(); o=desk("q")
call check o~pos("Cornerman on n1: 0.1-dev41, as the node itself says")>0 & line(o, "beta", "NEW"), "the node's own answer is stronger than the file: what needs dev40 is offered"
call put w"/health", '{"version":"0.1-dev41;x"}'nl(); o=desk("q"); call check o~pos("NOT measured")>0, "an answer that is no version is not used"
call put w"/h/nodes/n1.node", "core=0.1-dev36"nl(); o=desk("q")
call check line(o, "alpha", "0.1-dev10   NEW"), "the newest version is offered: dev10, not dev9"
call check line(o, "beta", "BLOCKED  it needs Cornerman 0.1-dev40, the node has 0.1-dev36"), "a plugin that this node cannot load is not offered"
call check line(o, "delta", "machine of its own"), "two forms of one version: the one apart from Cornerman comes first"
call check line(o, "evil", "UNSOUND"), "a manifest that names a file outside its folder is not offered"
call check o~pos("oorexx_g_v0.1")>0 & o~pos("no plain file")>0, "a request for a file outside its package is not offered"
o=desk(num(o, "oorexx_f_v0.1"), "q"); call check o~pos("Runs a check")>0 & o~pos("?[2J hello")>0 & o~pos("1b"x)=0, "a file to approve is shown, and cannot command the terminal"
o=desk("q"); a=num(o, "alpha"); o=desk("y" a, "no", "q"); call check o~pos("runs INSIDE Cornerman")>0 & o~pos("read by 1 tools: alpha.read")>0 & \line(o, "alpha", "YES"), "yes to something unread: it is shown first, and a no then is a no"
o=desk("y alpha", "yes", "y" num(o, "delta"), "yes", "undo alpha", "undo delta", "q"); call check o~countStr("Yes to delta?")=1, "a number stays with its item after a decision, and a name does as well"
o=desk("n" a, "q"); call check o~pos("Say why")>0 & \line(o, "alpha", "NO "), "a no needs its reason"
o=desk("n" a "does not say what it reads", "q"); call check line(o, "alpha", "NO       does not say what it reads"), "no, with the reason"
o=desk("q"); call check line(o, "alpha", "NO       does not say"), "and it is kept"
o=desk("undo" num(o, "alpha"), "q"); call check line(o, "alpha", "NEW"), "taken back"
o=desk("go", "q"); call check o~pos("Nothing is decided yet")>0, "nothing decided, nothing signed"
/* ---- the first sheet */
o=desk("q"); o=desk("y" num(o, "gamma"), "yes", "q"); call check o~pos("ATTENTION gamma uses the plugin alpha")>0 & o~pos("ATTENTION gamma uses the plugin zeta")>0, "what it uses is not in the book: said"
o=desk("undo" num(o, "gamma"), "q"); o=desk("y" num(o, "alpha") "hidden", "yes", "y" num(o, "delta"), "yes", "q"); o=desk("y" num(o, "oorexx_f_v0.1"), "yes", "q")
o=desk("go", "no", "q"); call check o~pos("Not signed.  Your decisions are kept")>0 & \SysFileExists(w"/h/out/n1-0001.tar"), "go, and then no: nothing is signed"
o=desk("go", "yes", "q"); call check o~pos("SIGNED.  Everything is in one file")>0 & SysFileExists(w"/h/out/n1-0001.tar") & o~pos("The desk stops")=0, "one sheet for three things"
o=desk("q"); call check line(o, "alpha", "SIGNED   default OFF") & line(o, "delta", "SIGNED   default ON"), "signed is signed"
t=.DeskSheet~read(bytes(w"/h/sheets/n1-0001.txt")); call check t~isA(.DeskSheet) & t~plugins~items=2 & t~files~items=1 & t~serial=1, "the sheet reads back"
call check bytes(w"/h/sheets/n1-0001.txt")==t~text, "and is written one way only"
/* ---- the sheet's reader, against damage */
x=t~text; bad=0; do i=0 to x~length-1; if \.DeskSheet~read(x~left(i))~isA(.string) then bad+=1; end; call check bad=0, "a sheet cut short at each of" x~length "places is refused"
do c over .array~of(x~changeStr("default=ON", "default=MAYBE"), x~changeStr("plugins 2", "plugins 3"), x~changeStr("dir=alpha-", "dir=../alpha-"), x~changeStr("END", "SHELL rm"nl()"END"), x~changeStr("FILE ", "FILE  "), x~changeStr("serial 1", "serial 01"), x||"x", x~changeStr("id=delta", "id=alpha"), x~changeStr("serial 1", "serial  1"))
  y=.DeskSheet~read(c); call check y~isA(.string), "refused:" y
end
/* ---- the node */
call node
o=apply(1); call check o~pos("RESULT n1 STOP Cornerman's package is not at")>0, "no Cornerman there: it stops"
kit=w"/kit/oorexx_cornerman_v0.1-dev36"; call sh "mkdir -p" kit; call put kit"/integration.json", "{}"nl(); call value "CORNERMAN_KIT", kit, "ENVIRONMENT"
/* a stand-in for Cornerman's tool: it writes the draft as the book, or refuses when told to */
call put kit"/cornerman.rex", 'parse arg . . kind draft . conf; if SysFileExists("'w'/refuse."kind) then do; say "book" kind "REFUSED told to"; exit 1; end'nl()'do while lines(conf)>0; l=linein(conf); if l~left(8)=="secrets=" then s=l~substr(9); end'nl()'address system "cp" draft s"/"kind".book"; say "book" kind "SIGNED"; exit 0'nl()
o=apply(1); call check o~pos("RESULT n1 CHECKED sheet 1; nothing was changed")>0 & \SysFileExists(w"/n/etc/cm/plugins.book"), "it checks, and changes nothing without --apply"
/* hostile bundles */
call hostile "the text of the sheet is changed", "sed -i s/default=OFF/default=ON/ sheet.txt", "the signature does not hold"
call hostile "signed by another key", "rm sheet.txt.sig; ssh-keygen -q -Y sign -f" w"/k/other -n rasenfalcon-signing sheet.txt", "the signature does not hold"
call hostile "signed for another purpose", "rm sheet.txt.sig; ssh-keygen -q -Y sign -f" w"/k/tom -n file sheet.txt", "the signature does not hold"
call hostile "for another node", "sed -i s/^node.*/node\ n2/ sheet.txt", "the sheet is for n2, this is n1", 1
call hostile "too old", "sed -i s/^expires.*/expires\ 2026-01-01T00:00:00Z/ sheet.txt", "the sheet ended at 2026-01-01", 1
call hostile "for a newer Cornerman", "sed -i s/^core.*/core\ 0.1-dev100/ sheet.txt", "this node has 0.1-dev36", 1
call hostile "a file of a plugin is changed", "echo x >> plugins/alpha-0.1-dev10/A.cls", "a file is not the one its manifest names: A.cls"
call hostile "a file more", "echo x > plugins/alpha-0.1-dev10/B.cls", "its folder holds files that its manifest does not name"
call hostile "a manifest is changed", "echo ' ' >> plugins/alpha-0.1-dev10/cornerman.plugin.json", "the manifest is another one"
call hostile "a file is gone", "rm plugins/alpha-0.1-dev10/A.cls", "a file is missing"
call hostile "a link", "ln -s /etc/passwd plugins/x", "no file and no folder"
call hostile "an approved file is changed", "for f in files/*; do echo x >> $f; done", "a file is not the one that was signed"
call sh "cd" w"/h/out && cp n1-0001.tar" w"/up.tar && cd" w"/k && tar -rPf" w"/up.tar ../k/other.pub"; o=run(w"/up.tar n1 --apply"); call check o~pos("a name in the bundle is not plain")>0, "a name that leaves the folder:" last(o)
/* refused by Cornerman: nothing stays */
call put w"/refuse.plugins", "x"; o=apply(1, "--apply"); call check o~pos("STOP Cornerman's own tool refused plugins.book; what had been done was taken back")>0 & \SysFileExists(w"/n/var/cm/plugins/alpha-0.1-dev10") & \SysFileExists(w"/n/var/lib/rasenfalcon-signing/serial.n1"), "Cornerman's tool refuses: files away again, the sheet not used up"
call SysFileDelete w"/refuse.plugins"
o=apply(1, "--apply"); call check o~pos("RESULT n1 PASS sheet 1 is done")>0, "it is done:" last(o)
k=bytes(w"/n/etc/cm/plugins.book"); call check k~pos("PLUGIN id=alpha version=0.1-dev10")>0 & k~pos("dir=alpha-0.1-dev10 default=OFF")>0 & SysFileExists(w"/n/var/cm/plugins/alpha-0.1-dev10/A.cls"), "the book and the files are there"
o=apply(1, "--apply"); call check o~pos("this node has taken sheet 1; this one is 1; nothing was changed")>0, "not a second time"
/* ---- later versions */
call plugin "oorexx_a_v0.1-dev11", "alpha", "0.1-dev11", "CORE_MI", ">=0.1-dev30", "READ:alpha.read", , , "second"
call plugin "oorexx_d_v0.1-dev2", "delta", "0.1-dev2", "OWN_MI", ">=0.1-dev30", "READ:delta.read DESTRUCTIVE:delta.wipe"
call commit
o=desk("q"); call check line(o, "alpha", "ROUTINE  no new right since 0.1-dev10"), "a new version with the same rights is ROUTINE"
call check line(o, "delta", "CHANGED  1 new rights since 0.1-dev1"), "one with a new right is not"
o=desk(num(o, "delta"), "q"); call check o~pos("NEW: IT WOULD ALSO BE ALLOWED TO")>0 & o~pos("DESTRUCTIVE: delta.wipe")>0 & o~pos("reads: ")=0, "only what is new is shown"
o=desk("y routine", "q"); call check line(o, "alpha", "YES") & line(o, "delta", "CHANGED"), "y routine takes the routine ones and no other"
o=desk("off" num(o, "delta"), "q"); call check line(o, "delta", "TAKE OFF"), "off"
o=desk("go", "yes", "q"); t=.DeskSheet~read(bytes(w"/h/sheets/n1-0002.txt")); call check t~plugins~items=1 & t~plugins[1]["default"]=="OFF" & t~serial=2 & t~files~items=0, "the second sheet: one plugin newer and still hidden, one off, the file not again"
o=apply(2, "--apply"); k=bytes(w"/n/etc/cm/plugins.book"); call check o~pos("PASS sheet 2 is done")>0 & k~pos("delta")=0 & k~pos("version=0.1-dev11")>0 & SysFileExists(w"/n/var/cm/plugins/alpha-0.1-dev10"), "taken; the older files stay, for a way back"
o=desk("q"); call check line(o, "delta", "NEW"), "what was taken off is offered again, as new"
/* ---- another book */
call put w"/est/packages/oorexx_w_v0.1/signing.request", "kind=wlu"nl()"node=n1"nl()"file=wlu.draft"nl()"what=The rate card"nl()"why=It is missing"nl()"otherwise=Nothing is counted"nl(); call put w"/est/packages/oorexx_w_v0.1/wlu.draft", "CORNERMAN-WLU-BOOK 1"nl()"CARD x"nl(); call commit
o=desk("q"); o=desk("y" num(o, "oorexx_w_v0.1"), "yes", "go", "yes", "q"); before=bytes(w"/n/etc/cm/plugins.book"); o=apply(3, "--apply")
call check o~pos("PASS sheet 3 is done")>0 & bytes(w"/n/etc/cm/wlu.book")~pos("CARD x")>0 & bytes(w"/n/etc/cm/plugins.book")==before, "a draft of wlu.book: that book alone is written"
o=apply(2, "--apply"); call check o~pos("this node has taken sheet 3; this one is 2")>0, "an older sheet does not come back"
m=bytes(w"/h/decisions.log"); call check m~countStr("0a"x)>12 & m~pos("does not say what it reads")>0, "every decision is in the log"
/* ---- the real thing */
r=value("REPO_ROOT",,"ENVIRONMENT"); if r\=="" & SysFileExists(r"/packages/oorexx_cornerman_v0.1-dev45/cornerman.rex") then call real r
else say "SKIP the published plugins: no REPO_ROOT with Cornerman dev45"
say "RESULT pass=".pass "fail=".fail; exit .fail>0

/* what is really published, in Cornerman dev45 */
real: procedure
  use arg r
  p=r"/packages"; g=.w"/real"; call sh "mkdir -p" g"/packages && cd" g "&& git init -q -b main && git config user.email t@example.org && git config user.name test"
  names=.array~of("vat_v0.1-dev11", "branches_v0.1-dev5", "rules_v0.1-dev27", "cases_v0.1-dev5", "bench_v0.1-dev9")
  n=0; do name over names; if SysFileExists(p"/oorexx_cornerman_"name"/integration.json") then do; n+=1; call sh "cp -R" p"/oorexx_cornerman_"name g"/packages/"; end; end
  call sh "cd" g "&& git add -A && git commit -q -m x"; call sh "mkdir -p" .w"/h2/nodes"; call put .w"/h2/nodes/n1.node", "core=0.1-dev45"nl()
  .local~est=g; .local~home=.w"/h2"; o=desk("q"); say "    " n "published plugins"
  a=.array~new; a~append("y" xr(n)); do n; a~append("yes"); end; a~append("go"); a~append("yes"); a~append("q")
  o=deskOf(a); call check o~pos("SIGNED.  Everything")>0, "the published plugins are signed for"
  call SysFileDelete .w"/n/var/lib/rasenfalcon-signing/serial.n1"; call sh "rm -f" .w"/n/etc/cm/*.book; head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n' >" .w"/n/etc/cm/zone.key; chmod 600" .w"/n/etc/cm/zone.key"
  call put .w"/n/etc/rasenfalcon-signing/node.conf", "core=0.1-dev45"nl()"secrets=/etc/cm"nl()"plugins=/var/cm/plugins"nl()
  call value "CORNERMAN_KIT", p"/oorexx_cornerman_v0.1-dev45", "ENVIRONMENT"
  o=run(.w"/h2/out/n1-0001.tar n1 --apply"); call check o~pos("PASS sheet 1 is done")>0 & o~pos("SIGNED digest")>0, "and Cornerman dev45's own tool takes them all:" last(o)
  if o~pos("PASS sheet 1 is done")=0 then say o
  return
xr: procedure
  use arg n; t=""; do i=1 to n; t=t i; end; return t~strip

desk: procedure
  return deskOf(arg(1, "A"))
deskOf: procedure
  use arg a
  e=.w"/est"; if .local~hasIndex("EST") then e=.local["EST"]; h=.w"/h"; if .local~hasIndex("HOME") then h=.local["HOME"]
  call put .w"/in", a~makeString("L", nl())nl()
  o=.array~new; address system .h"/desk n1 --home" h "--key" .w"/k/tom --estate" e "<" .w"/in 2>&1" with output using (o)
  return o~makeString("L", nl())
num: procedure                             /* its number in the list */
  use arg o, id
  do l over o~makeArray("0a"x); if l~word(2)==id & l~word(1)~dataType("W") then n=l~word(1); end
  if var("N") then return n
  return 999
line: procedure                            /* the last list that was shown */
  use arg o, id, text
  f=.false; do l over o~makeArray("0a"x); if l~word(2)==id & l~word(1)~dataType("W") then f=l~pos(text)>0; end
  return f
apply: procedure
  use arg n, flag=""
  return run(.w"/h/out/n1-"n~right(4, "0")".tar n1" flag)
run: procedure
  use arg words
  call value "SIGNING_ROOT", .w"/n", "ENVIRONMENT"; o=.array~new
  address system .h"/apply" words "2>&1" with output using (o)
  return o~makeString("L", nl())
hostile: procedure                         /* the first bundle, changed; sign=1: signed again with the right key */
  use arg what, change, want, sign=0
  d=.w"/hostile"; call sh "rm -rf" d "&& mkdir" d "&& cd" d "&& tar -xf" .w"/h/out/n1-0001.tar"; call sh "cd" d "&& {" change"; }"
  if sign then call sh "cd" d "&& rm sheet.txt.sig && ssh-keygen -q -Y sign -f" .w"/k/tom -n rasenfalcon-signing sheet.txt"
  call sh "cd" d "&& tar -cf ../hostile.tar *"
  o=run(.w"/hostile.tar n1 --apply"); call check o~pos(want)>0 & o~pos("nothing was changed")>0 & \SysFileExists(.w"/n/etc/cm/plugins.book") & \SysIsFileDirectory(.w"/n/var/cm/plugins/alpha-0.1-dev10"), what":" last(o)
  return
last: procedure
  use arg o; l=o~strip("T", "0a"x)~makeArray("0a"x); return l[l~items]~left(170)~strip
node: procedure
  n=.w"/n"; call sh "mkdir -p" n"/etc/rasenfalcon-signing" n"/etc/cm" n"/var/cm"; call sh "cp" .w"/h/allowed_signers" n"/etc/rasenfalcon-signing/"
  call put n"/etc/rasenfalcon-signing/node.conf", "core=0.1-dev36"nl()"secrets=/etc/cm"nl()"plugins=/var/cm/plugins"nl()
  return
plugin: procedure
  use arg package, id, version, place, core, tools, uses="", file="A.cls", body="first"
  d=.w"/est/packages/"package; call sh "mkdir -p" d; call put d"/A.cls", "/*" body "*/"nl(); s=deskSha(d"/A.cls")
  t=""; do x over tools~makeArray(" "); parse var x e ":" n; t=t',{"name":"'n'","effect":"'e'"}'; end
  u=""; do one over uses~space~makeArray(" "); u=u',"'one'"'; end; if u\=="" then u=',"tools":['u~substr(2)']'
  call put d"/cornerman.plugin.json", '{"schema":"cornerman.plugin/1","id":"'id'","version":"'version'","summary":"A test","credits":{"coder":"nobody"},"placement":"'place'","package":{"main":"A.cls","files":[{"path":"'file'","sha256":"'s'"}]},"requires":{"core":"'core'"'u'},"tools":['t~substr(2)']}'nl()
  return
commit: procedure
  call sh "cd" .w"/est && git add -A && git commit -q -m x"; return
nl: procedure
  return "0a"x
sh: procedure
  parse arg c; address system c; if rc\==0 then do; say "the test itself failed:" c; exit 9; end; return
put: procedure
  use arg f, b; call SysFileDelete f; if f~pos("/est/")>0 then call sh "mkdir -p" f~left(f~lastPos("/")-1); s=.stream~new(f); s~open("write replace"); s~charout(b); s~close; return
bytes: procedure
  use arg f; if \SysFileExists(f) then return ""; return deskRead(f)
check: procedure
  use arg ok, what; if ok then do; .local~pass=.pass+1; say "PASS" what; end; else do; .local~fail=.fail+1; say "FAIL" what; end; return
::requires "SigningDesk.cls"
