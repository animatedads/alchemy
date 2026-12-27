/* Stored operations against stepping, on random programs: every instruction S370Paths translates, with random operands, branches and storage.
   rexx test_operations.rex [SEED [PROGRAMS]]      Architecture: Tom Dyer. Code: Claude (Opus 5.6).
   Each program is a loop of 60 turns in a block of its own; one in eight keeps its data in the block of its code. Registers 9 to 13 stay fixed. */
numeric digits 20
parse arg seed count .; if seed="" then seed=1; if count="" then count=40
call random 0,1,seed; image=make(count)
a=build(image); p=.S370Paths~new; p~hot=8; p~learn(a~cpu); call finish a,100000000; f="/tmp/operations."random(1,99999); p~save(f); q=.S370Paths~load(f); call SysFileDelete f; q~install
a=build(image); b=build(image); b~cpu~paths=q; steps=0; bad=0
do while \a~cpu~waiting; k=random(1,400); a~cpu~run(k); b~cpu~run(k); steps=steps+1
  if show(a)\==show(b) | a~cpu~memory~string\==b~cpu~memory~string then do; bad=1; leave; end; end
say "seed" seed":" count "programs," q~items "stored operations," a~cpu~now "instructions, compared" steps "times"
if bad then do; x=a~cpu~memory~string; y=b~cpu~memory~string; k=x~compare(y); say "FAIL: stepping" show(a); say "      stored  " show(b); if k>0 then say "      storage" d2x(k-1,6) x~substr(k,8)~c2x y~substr(k,8)~c2x; say "      program" d2x(a~cpu~ia%2048*2048,6); say b~cpu~reason; exit 1; end
/* which instructions were met in stored operations */
seen=.set~new; do pc over q~table~allItems; do x over pc; do c over x[3]; h=c[2]; do while h\==""; o=h~left(2); l=4; if o<<"40" then l=2; if o>>"BF" then l=6; seen~put(o); h=h~substr(l*2+1); end; end; end; end
say "PASS the same registers, condition codes and storage;" seen~items "operation codes:" seen~allItems~sort~makestring("L"," "); exit 0
finish: procedure; use arg m,n; do while \m~cpu~waiting & n>0; m~cpu~run(5000); n=n-5000; end; m~cpu~trace=.nil; return
show: procedure; use arg m; c=m~cpu; s=c~pswString~c2x "cc" c~cc; do i=0 to 15; s=s d2x(c~gpr(i),8); end; return s
build: procedure; use arg image; c=.S370Cpu~new(.context~package~findProgram("s370.isa")); c~channels=.S370Channels~new; c~load(0,image); c~loadPsw("0000000000010000"x); h=.directory~new; h~cpu=c; return h

make: procedure
  use arg count
  m=.mutablebuffer~new; do 65536%4+65536%4*7; m~append(d2c(random(0,65535)*random(0,65535),4)); end                     /* 512 KB of random data */
  m~replaceAt("0002000000000000"x||copies("00"x,248),1,256)                /* new PSWs: wait */
  do i=0 to 7; m~replaceAt("000A000000000000"x,x2d("58")+i*8+1); end
  do i=0 to count-1; at=65536+i*2048; next=at+2048; b=data(at,i); c=program(at,b,next,i=count-1); m~replaceAt(c,at+1); end
  return m~string
data: procedure; use arg at,i; if i//8=7 then return at+1024; return 262144+random(0,20)*2048+random(0,3000)
rr: procedure; return d2x(random(0,8))
any: procedure; return d2x(random(0,15))
/* a base register with a displacement; now and then with the index register */
bd: procedure; use arg far; b="C"; if random(0,1) then b="D"; if far then d=random(0,600); else d=random(0,3000); return b||d2x(d,3)
program: procedure
  use arg at,b,next,last
  far=at=b%2048*2048; e=b+300; if \far then e=262144+random(0,20)*2048+random(0,3000)
  /* literals at the end of the block: two bases, the count of turns */
  /* set up: BALR 11,0 then L 12, L 13, L 10 from there */
  h="05B0" "58C0B"||d2x(2040-2-12,3) "58D0B"||d2x(2040-2-8,3) "58A0B"||d2x(2040-2-4,3) "4190"||d2x(random(0,40),4)
  h=h~space(0); top=h~length%2; n=random(4,30); list=.array~new
  do n; list~append(one(far)); end
  /* branches forward over one to three instructions are put in when all lengths are known */
  a=.array~new; p=top; do x over list; a~append(p); if x~left(1)=="?" then p=p+4; else p=p+x~length%2; end; a~append(p)
  do i=1 to n; x=list[i]; if x~left(1)\=="?" then do; h=h||x; iterate; end; t=a[min(n+1,i+random(1,3))]; y=x~substr(2); if y~length=3 then y=y"0"; h=h||y||"B"d2x(t-2,3); end
  h=h"46A0B"d2x(top-2,3)
  if last then h=h"8200B"d2x(2040-2-24,3); else h=h"58F0B"d2x(2040-2-16,3)"07FF"
  h=h||copies("00",2016-h~length%2); return x2c(h||"000A0000"||"00000000"||d2x(next,8)||d2x(b,8)||d2x(e,8)||d2x(60,8)||"0000000000000000")
/* one random instruction */
one: procedure
  use arg far
  k=random(1,100); rx="41 58 48 43 5A 5B 4A 4B 5E 5F 59 49 55 54 56 57 4C 50 40 42"; si="91 95 94 96 97 92"; rr="18 12 10 11 13 1A 1B 1E 1F 19 15 14 16 17"; ss="D2 D4 D5 D6 D7"
  select
    when k<=30 then do; o=rx~word(random(1,rx~words)); x="0"; if random(0,3)=0 then x="9"; return o||rr()x||bd(far); end
    when k<=50 then do; o=rr~word(random(1,rr~words)); return o||rr()rr2(o); end
    when k<=60 then do; o=si~word(random(1,si~words)); return o||d2x(random(0,255),2)bd(far); end
    when k<=72 then do; o=ss~word(random(1,ss~words)); l=random(0,20); if random(0,2)=0 then l=0; x=bd(far); y=bd(far); if random(0,5)=0 then y=x~left(1)d2x(max(0,x2d(x~substr(2))-random(-3,3)),3); return o||d2x(l,2)x||y; end
    when k<=77 then return "8"word("8 9 A",random(1,3))rr()"0"||word("0 9",random(1,2))d2x(random(0,40),3)
    when k<=81 then do; x=random(0,8); return "98"d2x(x)d2x(random(x,8))bd(far); end
    when k<=85 then return "90"any()any()bd(far)
    when k<=89 then return word("BF BE",random(1,2))rr()any()bd(far)
    when k<=97 then return "?47"any()                          /* BC */
    when k<=98 then return "?45"rr()
    when k<=99 then return "?"word("86 87",random(1,2))rr()rr()
    otherwise return "05"rr()"0"
  end
rr2: procedure; use arg o; if random(0,6)=0 then return any(); return rr()
::requires "S370Machine.cls"
::requires "S370Paths.cls"
