/* mi_index.rex - random work on independent indexes and on edit masks, written out for mi_index.py, which does the same with Python's own lists and its own reading of IBM's text.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *   rexx tests/witness/mi_index.rex ROUNDS SEED FILE;  python3 tests/witness/mi_index.py FILE */
parse arg rounds seed file .
if rounds="" then rounds=300; if seed="" then seed=1; if file="" then file="mi_index.txt"
call random 1,2,seed
out=.stream~new(file); out~open("write replace")
/* one program does one piece of work: a rule on an index of fixed or varying entries, with or without keys */
do kind over .array~of("00 0","20 2","80 0","A0 2")
  parse var kind att key; varies=(att=="80" | att=="A0")
  t="DCL DD T CHAR(128) BDRY(16) INIT(X'"copies("00",128)"'); DCL DD TA CHAR(1) DEF(T) POS(97) INIT(X'"att"'); DCL DD TL BIN(2) DEF(T) POS(98) INIT(5); DCL DD TK BIN(2) DEF(T) POS(100) INIT("key"); DCL SPCPTR .T INIT(T); DCL SYSPTR X;",
    "DCL DD O CHAR(4096); DCL DD OR BIN(2) DEF(O) POS(1); DCL DD OL BIN(2) DEF(O) POS(3); DCL DD OO BIN(2) DEF(O) POS(5) INIT(8); DCL DD OC BIN(2) DEF(O) POS(7); DCL DD OQ BIN(2) DEF(O) POS(9); DCL DD EL BIN(2) DEF(O) POS(11); DCL DD EO BIN(2) DEF(O) POS(13); DCL SPCPTR .O INIT(O);",
    "DCL DD A CHAR(16); DCL SPCPTR .A INIT(A); DCL DD R CHAR(4000); DCL SPCPTR .R INIT(R); DCL DD WORK CHAR(1); DCL DD TIMES BIN(4) INIT(0); DCL EXCM D EXCID(H'1801') BP(NEXT) IMD; ENTRY * EXT; CRTINX X, .T;",
    "NEXT: ADDN(S) TIMES, 1; CMPBLA(B) WORK, 'F' / EQ(FIND); CMPBLA(B) WORK, 'R' / EQ(TAKE); INSINXEN X, .A, .O; B NEXT; FIND: FNDINXEN .R, X, .O, .A; B NEXT; TAKE: RMVINXEN .R, X, .O, .A; B NEXT; PEND;"
  m=.AsmMachines~build("ibm-mi",t); c=m~cpu; m~tapeLimit=50
  out~lineout("INDEX" att key)
  do rounds
    call reach m,c
    w=word("I I I F F R",random(1,6)); n=5; if varies & w="I" then n=random(max(1,key),8); if w\="I" then n=random(1,5)
    a=""; do 16; a=a||d2c(random(193,197)); end                  /* few letters, so that entries meet */
    rule=random(1,8); if w="I" then do; rule=1; if key>0 then rule=random(2,3); end; count=random(0,6); if w="I" then count=1
    c~setRegister("WORK",w); c~setRegister("OR",rule); c~setRegister("OL",n); c~setRegister("OC",count); c~setRegister("OQ",-1); c~setRegister("EL",n); c~setRegister("EO",0); c~setRegister("A","X'"c2x(a)"'")
    do until m~cpu~at("PC")=m~program~symbols["NEXT"] | m~fault\==.nil; m~step; end
    if m~fault\==.nil then do; out~lineout("FAULT" m~fault~code m~fault~message); leave; end
    if m~cpu~at("EXCID")\=0 then do; said="1801"; c~set("EXCID",0); end; else said="-"
    got=bin(c,"OQ"); d=""; g=c~placeOf("O"); r=c~placeOf("R")
    if w\="I" then do; at=r[2]; do j=1 to got; e=g[1]~peek(g[2]+10+4*(j-1),4)~left(4); at=at+c2d(e~right(2)); d=d c2x(r[1]~peek(at,c2d(e~left(2)))~left(c2d(e~left(2)))); end; end
    out~lineout(w rule n count c2x(a) said got||d)
  end
end
/* edit masks: from a few pieces that fit together, and some that do not */
do rounds
  digits=random(1,9); v=random(0,10**min(digits,9)-1); if random(1,3)=1 then v=v//100; if random(1,2)=1 then v="-"v
  m=""; float=random(0,1); n=digits; if float then do; m="B1"word("40 5C",random(1,2)); p=random(0,2); q=random(0,2); m=m||copies("4E",p)"AE"copies("60",q)"AE"copies("B2",max(p,q)); end
  hard=random(0,n); do n-hard; m=m"B2"; if random(1,4)=1 then m=m"B06BAE"; end
  do j=1 to hard; if j=1 & random(1,2)=1 then m=m"B34BAE"; m=m||word("AA AA AA AB AC AD",random(1,6)); end
  if random(1,2)=1 then m=m"AF40AE60AE"; if random(1,8)=1 then m=m"B2"; if random(1,12)=1 then m=m~left(m~length-2)
  if m=="" then iterate
  type=word("PKD ZND",random(1,2)); size=random(digits,digits+12); g=edited(type,digits,v,size,m); out~lineout("EDIT" type digits v m size g)
  if g~word(1)=="LENGTH_CONFORMANCE" then do size=1 to 24 while g=="LENGTH_CONFORMANCE"; g=edited(type,digits,v,size,m); if g\=="LENGTH_CONFORMANCE" then out~lineout("EDIT" type digits v m size g); end
end
out~close; say "written:" file
exit
edited: procedure; use arg type,digits,v,size,m
  x=.AsmMachines~build("ibm-mi","DCL DD N" type"("digits",0) INIT(P'"v"'); DCL DD R CHAR("size"); ENTRY * EXT; EDIT R, N, X'"m"'; RTX *; PEND;"); x~run(5)
  if x~fault\==.nil then return x~fault~code
  p=x~cpu~placeOf("R"); return c2x(p[1]~peek(p[2],size)~left(size))
reach: procedure; use arg m,c; do while c~at("PC")\=m~program~symbols["NEXT"] & m~fault==.nil; m~step; end; return
bin: procedure; use arg c,n; p=c~placeOf(n); return c2d(p[1]~peek(p[2],2)~left(2),2)
::requires "AsmMachines.cls"
::options digits 45
