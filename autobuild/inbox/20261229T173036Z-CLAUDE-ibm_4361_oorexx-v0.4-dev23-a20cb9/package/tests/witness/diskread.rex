/* Commands that a disk answers with what it is: SENSE ID (E4) and READ DEVICE CHARACTERISTICS (64). One stand-alone program on this machine and on the witness.
   rexx diskread.rex FOLDER [here]      FOLDER has the volumes of TK5, the witness opens them read only. HERCULES names its program folder; "here" leaves it out.
   The witness calls the control unit of a 3390 a 2107 with a cache; ours is a 3990 without one. So of the answer to 64 only device, class, size, track,
   formula, logs and record 0 are compared (bytes 3-5, 10-31, 40-41, 44-45, 60-63), and SENSE ID only for the others.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg folder here .
disks=.array~of("380 int001","190 tso001","299 tk5002","248 page00"); steps=.array~new
do d over disks; parse var d u v; do c over .array~of("E4","64"); steps~append(.array~of(u,v,c)); steps~append(.array~of(u,v,"04")); end; end
code=""; mem=copies("00"x,4096)
do k=1 to steps~items
  u=steps[k][1]; base=4096+(k-1)*256; at=512+(k-1)*28; caw=2560+(k-1)*4; csw=2816+(k-1)*8
  code=code||x2c("D2030048"d2x(caw,4)||"9C000"u||"9D000"u||"4770"d2x(at+10,4)||"D207"d2x(csw,4)"0040"||"47000000")
  n=64; if steps[k][3]="04" then n=24; mem=mem~overlay(d2c(base,4),caw+1); mem=mem||(x2c(steps[k][3])||d2c(base+16,3)||"2000"x||d2c(n,2))~left(256,"00"x)
end
mem=mem~overlay(code||"82000800"x,513); if 512+code~length>2047 then do; say "too many steps"; exit 1; end
mem=mem~overlay("0002000000000FFF"x,2049)~overlay("0000000000000200"x,1); f="/tmp/dr."random(1,99999); s=.stream~new(f); s~open("write replace"); s~charout(mem); s~close
c=.S370Configuration~new("DISKS"); lines=""
do d over disks; parse var d u v; c~add("disk","0"u,"volume="folder"/"v"."u); lines=lines"0"u .S370Volume~new(folder"/"v"."u)~type folder"/"v"."u "ro"||"0a"x; end
m=c~build; m~cpu~load(0,mem); m~cpu~loadPsw(m~cpu~peek(0,8)); why=m~run(200000); if why\="WAIT" then do; say "FAIL: stopped by" why m~cpu~reason; exit 1; end
ours=m~cpu~peek(0,mem~length); his=""
if here="" then do; address command "sh" .context~package~name~left(.context~package~name~lastpos("/"))"hercules.sh" f f".w '"lines"' >/dev/null"; s=.stream~new(f".w"); s~open("read binary"); his=s~charin(1,s~chars); s~close; end
address command "rm -f" f f".w"; bad=0
do k=1 to steps~items; s=steps[k]; a=self(ours); b=self(his); same="same"; if part(a)\==part(b) then do; same="DIFFERS"; bad=bad+1; end; if here\="" then same=""
  say s[1] left(s[2],7) s[3] same; say "   ours   " a; if here="" then say "   witness" b; end
exit bad>0
self: x=arg(1); base=4096+(k-1)*256; return x~substr(2817+(k-1)*8,8)~c2x~substr(9) x~substr(base+17,64)~c2x
/* the status without the count, then the bytes that must agree */
part: procedure expose s; parse arg csw data; r=csw~left(2); if s[3]="04" then return r; if s[3]="E4" then do; if s[1]=190 | s[1]=299 then return r; return r data; end
  if r\=="0C" then return r; return r data~substr(7,6) data~substr(21,44) data~substr(81,4) data~substr(89,4) data~substr(121,8)
::requires "S370Configuration.cls"
::requires "S370Dasd.cls"
