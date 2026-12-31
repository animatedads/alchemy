/* The export for Hercules without MVS: a small volume of straw (200 cylinders of 2 tracks, so two tables of tracks, the second not stored),
   tracks changed and kept as a layer, the layer laid in by AosExport.cls, and the new volume read again: every track must be what the machine had.
   Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 31 December 2026. */
bad=0; where=value("TMPDIR",,"ENVIRONMENT"); if where=="" then where="/tmp"; base=where"/aos_export_test."||random(100000,999999); from=base".img"; layer=base".layer"; to=base".new"
heads=2; cylinders=200; end8=copies("FF"x,8); none="00000000"x||"0000"x||"0000"x
/* track 0 has the label of the volume (its serial is read from it), tracks 1 and 3 have one record each, the others are not stored */
vol1="E5D6D3F1"x||"C1D6E2F0F0F1"x||copies("40"x,70)
t0=.array~of(count(0,0,0,0,8)||copies("00"x,8), count(0,0,3,4,80)||"E5D6D3F1"x||vol1); t1=.array~of(count(0,1,0,0,8)||copies("00"x,8), count(0,1,1,0,100)||copies("C1"x,100))
t3=.array~of(count(1,1,0,0,8)||copies("00"x,8), count(1,1,1,0,200)||copies("C3"x,200))
stored=.directory~new; stored[0]=image(0,0,t0); stored[1]=image(0,1,t1); stored[3]=image(1,1,t3)
table=.mutablebuffer~new; body=.mutablebuffer~new; at=1024+2*4+2048
do i=0 to 255; if stored[i]==.nil then table~append(none); else do; s=stored[i]; table~append(el(at,4)||el(s~length,2)||el(s~length,2)); body~append(s); at=at+s~length; end; end
h=copies("00"x,1024); h=h~overlay("CKD_C370",1); h=h~overlay(el(heads,4),9); h=h~overlay(el(56832,4),13); h=h~overlay("90"x,17); h=h~overlay(el(2,4),517); h=h~overlay(el(cylinders,4),553)
l1=el(1024+2*4,4)||el(0,4)
f=.stream~new(from); f~open("write replace"); f~charout(h||l1||table~string||body~string); f~close

v=.S370Volume~new(from); call check v~serial=="AOS001","the straw volume is read: serial" v~serial
t=v~update(0,1); r=t[2]~copy; r[3]=copies("D7"x,100); t[2]=r                                        /* a stored track */
t=v~update(1,0); t~append(.array~of("0001000001000050"x,"",copies("D5"x,80)))                       /* a track that was not stored */
t=v~update(150,1); t~append(.array~of("0096000101000030"x,"",copies("D3"x,48)))                     /* one in the group that had no table */
n=v~keepTracks(layer); call check n=3,"three tracks are in the layer, not" n
laid=.AosExport~new(.nil,.nil)~volume(from,layer,to); call check laid=3,"three tracks are laid in, not" laid
w=.S370Volume~new(to); call check w~serial=="AOS001" & w~heads=heads & w~cylinders=cylinders,"the new volume has serial, heads and cylinders of the old one"
differ=0; do c=0 to cylinders-1; do k=0 to heads-1; if .S370Volume~packTrack(v~track(c,k))\==.S370Volume~packTrack(w~track(c,k)) then differ=differ+1; end; end
call check differ=0,"every track of the new volume is what the machine had;" differ "differ"
do p over .array~of(from,layer,to); call SysFileDelete p; end
if bad=0 then say "PASS export for Hercules"; exit bad
check: if \arg(1) then do; bad=bad+1; say "FAIL:" arg(2); end; return
el: return d2c(arg(1),arg(2))~reverse
count: parse arg cc,hh,rec,kl,dl; return d2c(cc,2)||d2c(hh,2)||d2c(rec,1)||d2c(kl,1)||d2c(dl,2)
image: procedure expose end8; use arg c,h,records; s="00"x||d2c(c,2)||d2c(h,2); do r over records; s=s||r; end; return s||end8
::requires "AosExport.cls"
