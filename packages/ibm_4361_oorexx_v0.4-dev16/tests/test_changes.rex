/* Tracks kept in a file and laid over an image again, on a small volume made here.  rexx test_changes.rex
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
bad=0; base="/tmp/changes."random(1,99999); call image base".a","PACK01"; call image base".b","PACK02"
a=.S370Volume~new(base".a"); call check a~serial=="PACK01","the label"; call record a,3,1,"the first job"; before=.directory~new; do t over a~changed~allIndexes; before[t]=.S370Volume~unpackTrack(.S370Volume~packTrack(a~changed[t])); end
call record a,4,0,"the second job"; same=a~update(5,0)                                                                     /* 5,0 was opened for writing and stayed as it was */
call check a~keepTracks(base".all")=2,"two tracks differ from the image"; call check a~keepTracks(base".new",before)=1,"one since the first job"
b=.S370Volume~new(base".a"); b~lay(base".all"); call check b~track(3,1)~lastItem[3]=="the first job" & b~track(4,0)~lastItem[3]=="the second job" & b~serial=="PACK01" & b~changed~items=2,"laid over the image"
b~forget; call check b~track(4,0)~items=2 & b~changed~items=0,"and forgotten"
c=.S370Volume~new(base".b"); call check refused(c,base".all")~pos("PACK01 are not for PACK02")>0,"another volume is refused"
d=.S370Volume~new(base".a"); call record d,4,0,"something else"; call check refused(d,base".all")~pos("is not the one")>0,"another content below is refused"
f=.stream~new(base".all"); s=f~charin(1,f~chars); f~close; f=.stream~new(base".bad"); f~open("write replace"); f~charout(s~left(s~length-1)"!"); f~close; call check refused(.S370Volume~new(base".a"),base".bad")~pos("damaged")>0,"a damaged file is refused"
call check refused(.S370Volume~new(base".a"),base".a")~pos("no changed tracks")>0,"another file is refused"
do x over .array~of("a","b","all","new","bad"); call SysFileDelete base"."||x; end
if bad then exit 1; say "PASS"; exit 0
check: use arg ok,what; if \ok then do; say "FAIL:" what; bad=1; end; return
record: use arg v,cyl,head,text; t=v~update(cyl,head); t~append(.array~of(d2c(cyl,2)||d2c(head,2)||"0100"x||d2c(text~length,2),"",text)); return
image: procedure                                            /* ten cylinders of two heads; only track 0 is stored, with record 0 and the label: header, table, table, track */
  use arg to,name; h="CKD_C370"||"02000000"x||"00F00000"x||"90"x; h=h~left(1024,"00"x)~overlay("01000000"x,517)~overlay("0A000000"x,553)~overlay("01"x,557)
  t="0000000000"x||"0000000000000008"x||copies("00"x,8)||"0000000003040050"x||"E5D6D3F1"x||.S370Text~toEbcdic("VOL1"name)~left(80,"40"x)||copies("FF"x,8)
  h=h||(1028)~d2c(4)~reverse||((3076)~d2c(4)~reverse||d2c(t~length,2)~reverse||"0000"x)~left(2048,"00"x)||t
  f=.stream~new(to); f~open("write replace"); f~charout(h); f~close; return
refused: procedure; use arg v,file; signal on syntax; v~lay(file); return "accepted"
syntax: return condition("O")~message
::options digits 20
::requires "S370Dasd.cls"
