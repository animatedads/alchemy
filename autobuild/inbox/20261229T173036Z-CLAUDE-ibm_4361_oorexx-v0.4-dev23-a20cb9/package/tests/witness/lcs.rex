/* The 3172 at 0600 and 0601 against the witness's LCS: one stand-alone program of channel programs runs on both machines.
   rexx lcs.rex [here]   HERCULES names the program folder of the witness, which needs /dev/net/tun; "here" leaves it out.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg here .
steps=.array~new; mac="02000611AA01"
steps~append(.array~of("601","01",cmd("07",1,"00005000"),"STARTUP"))
steps~append(.array~of("600","02",256,"its answer"))
steps~append(.array~of("601","01",cmd("01",2,"0100"),"STARTLAN"))
steps~append(.array~of("600","02",256,"its answer"))
steps~append(.array~of("601","01",cmd("04",3,"0100"),"LANSTAT"))
steps~append(.array~of("600","02",256,"its answer"))
steps~append(.array~of("601","01",cmd("02",4,"0100"),"STOPLAN"))
steps~append(.array~of("600","02",256,"its answer"))
steps~append(.array~of("601","01",cmd("08",5,""),"SHUTDOWN"))
steps~append(.array~of("600","02",256,"its answer"))
/* 200 on: for every step MVC CAW, SIO, TIO until it is over, MVC CSW away. The CCW is at 1000+k*600, its data 16 on, the CSW at +8 */
code=""; mem=copies("00"x,4096)
do k=1 to steps~items
  s=steps[k]; base=4096+(k-1)*512; at=512+(k-1)*28; caw=2048+(k-1)*4; csw=2304+(k-1)*8
  code=code||x2c("D2030048"d2x(caw,4)||"9C000"s[1]||"9D000"s[1]||"4770"d2x(at+10,4)||"D207"d2x(csw,4)"0040"||"47000000")
  mem=mem~overlay(d2c(base,4),caw+1); if s[3]~datatype("W") then do; d=copies("00"x,s[3]); n=s[3]; end; else do; d=s[3]; n=d~length; end
  mem=mem||(x2c(s[2])||d2c(base+16,3)||"2000"x||d2c(n,2)||copies("00"x,8)||d)~left(512,"00"x)
end
mem=mem~overlay(code||"82000700"x,513); if 512+code~length>x2d(700) then do; say "too many steps"; exit 1; end
mem=mem~overlay("0002000000000FFF"x,x2d(700)+1)~overlay("0000000000000200"x,1)
f="/tmp/lcs."random(1,99999); s=.stream~new(f); s~open("write replace"); s~charout(mem); s~close
c=.S370Configuration~new("LCS"); c~add("lan","0600-0601","mac="mac "connect=vnet:test"); m=c~build; m~cpu~load(0,mem); m~cpu~loadPsw(m~cpu~peek(0,8)); why=m~run(200000)
if why\="WAIT" then do; say "FAIL: stopped by" why m~cpu~reason m~cpu~pswString~c2x; exit 1; end
ours=m~cpu~peek(0,mem~length); his=""
if here="" then do; address command "sh" .context~package~name~left(.context~package~name~lastpos("/"))"hercules.sh" f f".w '0600.2 LCS -n /dev/net/tun -m" mac~left(2)":"mac~substr(3,2)":"mac~substr(5,2)":"mac~substr(7,2)":"mac~substr(9,2)":"mac~right(2) "10.99.0.2' >/tmp/lcs.log"
  s=.stream~new(f".w"); if s~query("exists")\=="" then do; s~open("read binary"); his=s~charin(1,s~chars); s~close; end; end
address command "rm -f" f f".w"; bad=0
do k=1 to steps~items
  base=4096+(k-1)*512; say steps[k][4]; call line "ours   ",ours; if his\=="" then call line "witness",his
  if x2d(steps[k][2])=2 then do; a=ours~substr(base+17); if a~substr(5,1)\==steps[k-1][3]~substr(5,1) | a~substr(9,2)\=="0000"x then do; bad=bad+1; say "  WRONG answer"; end; end
end
say word("PASS FAIL",1+(bad>0)); exit bad>0
line: say "  "arg(1) "CSW" arg(2)~substr(2304+(k-1)*8+1,8)~c2x word("data",1) arg(2)~substr(base+17,62)~c2x; return
cmd: procedure; parse arg c,seq,rest; d="0000"x||x2c(c)||"00"x||d2c(seq,2)||"0000"x||x2c(rest); d=d~left(18,"00"x); return d2c(d~length+2,2)||d||"0000"x
::requires "S370Configuration.cls"
