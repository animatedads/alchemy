/* definition.rex PACKAGE PACKAGES WORK - does the service definition fit the packages, and does the start check pass and refuse?
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 28 December 2026. */
parse arg here p work .
.local~pass=0; .local~fail=0; nl="0a"x
d=.array~new; conf=""; one=.directory~new
do l over text(here"/services/bench.service")~makearray(nl)
  if l~strip=="" | l~left(1)=="#" then iterate
  parse var l k "=" v
  if k=="conf.line" then do; conf=conf||v||nl; parse var v ck "=" cv; one[ck]=cv; end
  else one["def."k]=v
end
call same "no line of the core's end: a node adds it",one["to"]==.nil,1
f=place(one["plugins"])"/bench/cornerman.plugin.json"
call same "the manifest named is that of the plugin",one["manifest"],.SHA256~new(text(f))~digest~lower
call same "the host program is there",SysFileExists(place(one["def.run"]~word(2))),1
call same "the folder is there",SysIsFileDirectory(place(one["def.dir"])),1
call same "crypto's bridge is there",SysFileExists(place(one["cryptobridge"])),1
call same "it is not a test bench",one["bench.test"]==.nil,1
call same "C++ is not offered",one["bench.engines"]==.nil,1
parse value text(here"/integration.json") with '"name":' '"' pn '"' '"version":' '"' pv '"'   /* not the folder's name: Autobuild tests in a folder of its own */
call same "the MI's own package",one["def.package"],pn"_v"pv
bad=""
do e over text(here"/integration.json")~makearray(nl)
  e=e~translate("",'",')~space
  if e~left(20)\=="${REPO_ROOT}/package" then iterate
  if \SysIsFileDirectory(p"/"e~substr(e~pos("/packages/")+10)) then bad=bad e
end
call same "every folder of the kit is there",bad,""
conf=place(conf)~changestr("/var/lib/bench",work)~changestr("/etc/bench/secrets",work"/secrets")~changestr("@ZONE@","US")~changestr("@NODE@","newyork1")~changestr("@IP@","10.209.4.2")
call SysMkDir work"/secrets"; call put work"/c0",conf
call same "without the core's end: no",run(work"/c0"),"1 BENCH CHECK FAIL 1 of these"
conf=conf"to=10.209.3.2:7462"nl; call put work"/c1",conf
call same "without keys: no",run(work"/c1"),"1 BENCH CHECK FAIL 2 of these"
secret=copies("5a",32); call put work"/secrets/link.key",secret||nl; call put work"/secrets/umi.keys","umi.run.other"||"09"x||"b1"nl
call same "a key for another service is no key: no",run(work"/c1"),"1 BENCH CHECK FAIL 1 of these"
call put work"/secrets/umi.keys","umi.run.bench"||"09"x||"b1"||"09"x||"encrypt"||"09"x||"chacha20poly1305"||"09"x||secret||nl
call same "with all: yes",run(work"/c1"),"0 BENCH CHECK PASS"
t=text(work"/out"); call same "no key is written out",t~pos(secret),0
call same "the wire is that of the MI's own NIC",t~pos("mac=02:52:53:01:00:04 nic=eth1")>0,1
call put work"/c2",conf~changestr("isolated","")~changestr("bench.libraries=openssl","bench.libraries=openssl libc")
call same "a library that nobody knows: no",run(work"/c2")~word(1),1
say .pass "passed," .fail "failed"; exit .fail>0
run:
  use arg c
  address system 'rexx "'here'/check.rex" "'c'" > "'work'/out" 2>&1'; r=rc
  a=text(work"/out")~strip("T",nl)~makearray(nl); return r a[a~items]
place: use arg x; return x~changestr("@P@",p)~changestr("@PKG@",here)
text: procedure; use arg n; s=.stream~new(n); if s~open("read")\=="READY:" then return ""; x=s~charin(1,s~chars); s~close; return x
put: procedure; use arg n,x; s=.stream~new(n); s~open("write replace"); s~charout(x); s~close; return
same: use arg w,got,want; if got==want then do; .local~pass=.pass+1; return; end; .local~fail=.fail+1; say "FAIL" w": expected ["want"] got ["got"]"; return
::requires "crypto.cls"
