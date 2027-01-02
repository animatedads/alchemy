/* test_gddm.rex - CALL 'GDDM' from RPG: the routines are the host's, the hook is the machine's.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  The contract with the screen designer: REQ-00015947 on Rasen Falcon. */
.local~passed=0; .local~failed=0; nl="0A"x
defs=d("","DS","","")sub("COLOR",1,4,"B 0")sub("KIND",5,8,"B 0")sub("KEY",9,12,"B 0")sub("CNT",13,16,"B 0")sub("SMALL",17,18,"B 0")d("NAME","S","8","")d("X","S","7","2")d("Y","S","5S","1")d("TXT","S","6","")d("XS","S","5","1","DIM(3)")d("YS","S","5","1","DIM(3)")d("W","S","7","2")d("H","S","7","2")
lr=c("","SETON","","","    LR")
first=call("FSINIT")e("EVAL","COLOR = 2")call("GSCOL","COLOR")e("EVAL","X = 0")e("EVAL","Y = 0")call("GSMOVE","X Y")e("EVAL","X = 100")e("EVAL","Y = 99.5")call("GSLINE","X Y")call("ASREAD","KIND KEY CNT")c("KIND","DSPLY","")c("KEY","DSPLY","")call("FSTERM")

call is "the first program: the host's routines are called with numbers as digits",seen(defs||first||lr,"F3"),"FSINIT|GSCOL 2|GSMOVE 0 0|GSLINE 100 99.5|ASREAD 0 0 0|FSTERM / DSPLY 1 DSPLY 3"
call is "ASREAD waits: the step is refused, taken back, and the same call is made again when a key is there",waits(defs||first||lr),"REFUSED at ASREAD, 1 call so far; then RETURNED, ASREAD called 2 times, sent once / DSPLY 1 DSPLY 3"
call is "an array goes as an array, characters with their blanks",seen(defs||e("EVAL","XS(1) = 1")e("EVAL","XS(2) = 2.5")e("EVAL","XS(3) = -3")e("EVAL","CNT = 3")call("FSINIT")call("GSPLNE","CNT XS YS")e("EVAL","TXT = 'Hi'")e("EVAL","X = 1")call("GSCHAR","X X CNT TXT")lr,""),"FSINIT|GSPLNE 3 [1,2.5,-3] [0,0,0]|GSCHAR 1 1 3 'Hi    ' /"
call is "output comes back into packed fields",seen(defs||call("FSINIT")e("EVAL","CNT = 2")e("EVAL","TXT = 'ab'")call("GSQTB","CNT TXT CNT W H")c("W","DSPLY","")c("H","DSPLY","")lr,""),"FSINIT|GSQTB 2 'ab    ' 2 0 0 / DSPLY 1250 DSPLY 325-"
call is "without graphics of the host the call is refused by name",code(defs||call("FSINIT")lr,.false),"NOT_MODELLED calls the GDDM routine FSINIT, and the host gave the job no graphics"
call is "a routine that the host does not have",code(defs||call("GSNONE")lr),"NOT_MODELLED calls the GDDM routine GSNONE, which the graphics of the host do not have"
call is "too few parameters",code(defs||call("FSINIT")call("GSMOVE","X")lr),"ARGUMENT_LIST calls the GDDM routine GSMOVE with 1 parameter(s); it takes 2"
call is "an integer must be 4 bytes binary",code(defs||call("FSINIT")call("GSCOL","X")lr),"BAD_OPERAND parameter 2 of GSCOL is an integer, and the program passes packed (7,2)"
call is "a binary field of 2 bytes is no integer of GDDM",code(defs||call("FSINIT")call("GSCOL","SMALL")lr),"BAD_OPERAND parameter 2 of GSCOL is an integer, and the program passes 2 bytes binary"
call is "a number must be packed or zoned",code(defs||call("FSINIT")call("GSMOVE","X COLOR")lr),"BAD_OPERAND parameter 3 of GSMOVE is a number, and the program passes 4 bytes binary"
call is "one field where an array is wanted",code(defs||call("FSINIT")call("GSPLNE","CNT X YS")lr),"BAD_OPERAND parameter 3 of GSPLNE is an array, and the program passes one field"
call is "what the host refuses is a refusal of the step, in the host's words",code(defs||call("GSCOL","COLOR")lr),"BAD_OPERAND calls a GDDM routine that the graphics of the host refuse: GSCOL: before FSINIT, which must be the first"
call is "CALL 'GDDM' without a PARM",refusal(defs||c("","CALL","'GDDM'")lr),"BAD_OPERAND CALL 'GDDM' needs a PARM with the name of the routine"
call is "the Machine Interface program has the description of the parameters as its last argument",described(defs||call("GSMOVE","X Y")lr),"GDDM1 C8 P7.2 Z5.1"
say .passed "passed," .failed "failed"
exit .failed>0

is: procedure; use arg what,got,want; if got==want then do; .local~passed=.passed+1; return; end; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; return
d: procedure; use arg n,kind,len,dec,kw=""; return ("     D "n~left(15)" "kind~left(2))~left(32)||len~word(1)~strip("T","S")~right(7)||word("S" " ",1+(len~right(1)\=="S"))~left(1)||dec~right(2)" "kw||"0A"x
sub: procedure; use arg n,from,to,rest; return ("     D  "n~left(14))~left(25)||from~right(7)||to~right(7)||rest||"0A"x
c: procedure; use arg f1,op,f2,res="",ind=""; return ("     C     "f1~left(14)||op~left(10)||f2~left(14)||res~left(14))~left(70)||ind||"0A"x
e: procedure; use arg op,ext; return "     C                   "op~left(10)||ext||"0A"x
call: procedure; use arg name,parms=""; t=e("EVAL","NAME = '"name"'")c("","CALL","'GDDM'")c("","PARM","","NAME"); do w over parms~makearray(" "); t=t||c("","PARM","",w); end; return t
build: procedure; use arg text,host=.true; m=.AsmMachines~build("ibm-rpgle",text); if host then m~environment~graphics=.HostGraphics~new; return m
seen: procedure; use arg text,key; m=build(text); g=m~environment~graphics; g~key=key; m~run(90000); if m~fault\==.nil then return m~fault~code m~fault~message
  t=""; do l over m~environment~output~makearray; t=t l~space; end; return g~seen~substr(2) "/"t
waits: procedure; use arg text; m=build(text); g=m~environment~graphics; how=m~run(90000); t=how "at" g~last", "g~calls["ASREAD"] "call so far; then"
  m~back; g~key="F3"; how=m~run(90000); o=""; do l over m~environment~output~makearray; o=o l~space; end
  return t how", ASREAD called" g~calls["ASREAD"] "times, sent" word("once twice",g~sent) "/"o
code: procedure; use arg text,host=.true; m=build(text,host); m~run(90000); if m~fault==.nil then return "no refusal"; return m~fault~code m~fault~message
refusal: procedure; use arg text; signal on syntax name norefusal; m=.AsmMachines~build("ibm-rpgle",text); return "accepted"
norefusal: f=faultFrom(condition("O")); return f~code f~message
described: procedure; use arg text; m=.AsmMachines~build("ibm-rpgle",text); do l over m~program~source; p=l~pos('INIT("GDDM1'); if p>0 then return l~substr(p+6)~left(l~substr(p+6)~pos('"')-1)~strip; end; return "not there"
::requires "AsmMachines.cls"
::options digits 45
::class HostGraphics                        /* what the host gives: a few routines by IBM's names, and a key for ASREAD */
::attribute seen
::attribute key
::attribute calls
::attribute last
::attribute sent
::method init
  expose seen key calls begun sent
  seen=""; key=""; calls=.directory~new; begun=.false; sent=0
::method knows
  use arg name
  return wordpos(name,"FSINIT FSTERM GSCOL GSMOVE GSLINE ASREAD GSPLNE GSCHAR GSQTB")>0
::method signature
  use arg name
  return word(". . I F,F F,F IO,IO,IO I,FA,FA F,F,I,C I,C,I,FO,FO",wordpos(name,"FSINIT FSTERM GSCOL GSMOVE GSLINE ASREAD GSPLNE GSCHAR GSQTB"))~translate("  ",".,")
::method call
  expose seen key calls begun last sent
  use arg name,values
  last=name; if calls[name]==.nil then calls[name]=0; calls[name]=calls[name]+1
  if name\=="FSINIT" & \begun then raise syntax 93.900 array("GDDM" name": before FSINIT, which must be the first")
  if name=="ASREAD" then do
    if sent=0 then sent=1; if key=="" then raise syntax 93.900 array("WAITING")
    values[1]=1; values[2]=key~substr(2)~trunc; values[3]=0; seen=seen"|ASREAD 0 0 0"; return values
  end
  begun=.true; t=name
  do v over values; if v~isA(.array) then t=t "["v~toString("L",",")"]"; else if v~datatype("N") then t=t v; else t=t "'"v"'"; end
  seen=seen"|"t
  if name=="GSQTB" then do; values[4]=12.5; values[5]=-3.25; end
  return values
