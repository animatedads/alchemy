/* check.rex CONFIG - looks at everything that the Bench MI needs before its host starts.  Reads, and makes its two folders.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Bench chat, 28 December 2026.
 * One line for each thing; the last line is BENCH CHECK PASS or BENCH CHECK FAIL.  Exit 0 or 1.  No key is ever written out. */
parse arg file .
.local~bad=0
signal on syntax name broken
c=.BenchHome~read(file)
call tell "configuration",file,1
do k over .array~of("id","manifest","plugins","dir","root","logs","key","zone","listen","to","bench.places","bench.place")
  if c[k]==.nil then call tell "line" k"=","is missing",0
end
if .bad>0 then call ending
do k over .array~of("root","logs")
  call SysMkDir c[k]
  probe=c[k]"/.check"; s=.stream~new(probe); ok=(s~open("write replace")=="READY:")
  if ok then do; s~lineout("x"); s~close; ok=SysFileExists(probe); call SysFileDelete probe; end
  call tell k "can be written",c[k],ok
end
if SysFileExists(c["key"]) then do
  key=charin(c["key"],1,chars(c["key"]))~strip("B","0a"x)~strip
  call tell "key of the link","64 hexadecimal digits",(key~length=64 & key~datatype("X"))
end
else call tell "key of the link",c["key"] "is not there",0
place=c["bench.place"]; parse var place "xtp=" service .; parse var place "key=" keys .
have=.false
if SysFileExists(keys) then do l over charin(keys,1,chars(keys))~makearray("0a"x)
  if l~translate(" ","09"x)~word(1)==service then have=.true
end
call tell "key for" service,keys,have
f=c["plugins"]"/"c["dir"]"/cornerman.plugin.json"
call tell "plugin",f,SysFileExists(f)
places=.PlaceTry~of(c)
call tell "place line",places,1
total=0
list=.BenchHome~engineList(.BenchHome~ENGINES)
if c["bench.libraries"]\==.nil then .BenchHome~allow(list,c["bench.libraries"])
do e over list
  n=e~guestText~length
  if e~offers\=="" then n=e~kit(e~offers)~guestText~length
  total=total+n
  if n<1000 then call tell e~title,"has no text",0
end
call tell list~items "engines are complete",total "bytes of text",1
call tell "crypto",.CmCrypto~install(c["cryptobridge"]),(.CmCrypto~install(c["cryptobridge"])==.CmCrypto~PROVIDER)
call ending
broken:
  o=condition("O"); t=o~additional; say "BENCH CHECK FAIL error" o~code "line" sigl
  if t~isA(.array) then if t~items>0 then say "BENCH CHECK  " t[1]~string
  exit 1
tell:
  use arg what,which,ok
  if \ok then .local~bad=.bad+1
  say "BENCH CHECK" word("FAIL ok",ok+1) what":" which
  return
ending:
  if .bad=0 then say "BENCH CHECK PASS"
  else say "BENCH CHECK FAIL" .bad "of these"
  exit .bad>0
::class PlaceTry subclass BenchHome
::method of class
  use arg c
  return charin(self~placeFile(c),1,500)~strip("T","0a"x)
::requires "BenchHome.cls"
::requires "CornermanCrypto.cls"
::requires "CornermanHost.cls"
