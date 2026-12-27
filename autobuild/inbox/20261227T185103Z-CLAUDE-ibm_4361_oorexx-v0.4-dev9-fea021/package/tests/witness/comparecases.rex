/* Compare two results of the same cases.  rexx comparecases.rex IN OURS WITNESS [SHOW].  Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg in ours wit show .; if show="" then show=2
a=charin(in,1,chars(in)); b=charin(ours,1,chars(ours)); c=charin(wit,1,chars(wit)); if c~length<b~length then do; say "the witness's image is short"; exit 1; end
n=a~substr(773,4)~c2d; if b~substr(773,4)\==a~substr(773,4) then say "driver damaged"
odd=0; total.=0; bad.=0; ops=.set~new; allBad=0
do i=0 to n-1
  p=65537+i*512; x=b~substr(p,512); y=c~substr(p,512); q=a~substr(p,512); op=q~substr(77,1)~c2x; ops~put(op); total.op=total.op+1
  if x\==y then if known(op,q,x,y) then odd=odd+1; else do
    bad.op=bad.op+1; allBad=allBad+1
    if bad.op<=show then do
      say "case" i "INS" q~substr(77,6)~c2x "mask" q~substr(73,1)~c2x
      say "   in  R" dump(q~left(40),4); if op<<"80" & op>>"1F" then say "   in  F" dump(q~substr(41,32),8); oa=q~substr(33,4)~c2d-65536-i*512; ob=q~substr(37,4)~c2d-65536-i*512; say "   A" q~substr(oa+1,24)~c2x " B" q~substr(ob+1,24)~c2x
      if x~substr(353,40)\==y~substr(353,40) then do; say "   ours R" dump(x~substr(353,40),4); say "   wit  R" dump(y~substr(353,40),4); end
      if x~substr(393,32)\==y~substr(393,32) then do; say "   ours F" dump(x~substr(393,32),8); say "   wit  F" dump(y~substr(393,32),8); end
      if x~substr(425,12)\==y~substr(425,12) then say "   cc/psw ours" dump(x~substr(425,12),4) "wit" dump(y~substr(425,12),4)
      if x~substr(97,256)\==y~substr(97,256) then do; k=x~substr(97,256)~compare(y~substr(97,256)); s=max(1,k-8); say "   storage from" s-1": ours" x~substr(96+s,32)~c2x; say "                   wit " y~substr(96+s,32)~c2x; end
    end
  end
end
s=""; do o over ops~makearray~sort; if bad.o>0 then s=s o":"bad.o"/"total.o; end
say n "cases," n-allBad-odd "the same," odd "where the witness departs from the architecture,"  allBad-0 "differ;" ops~items "instructions"; if s\="" then say "differ:" s; exit allBad>0
/* where a difference is no fault of this machine. The Principles of Operation is the reference.
   Both ended with the same data exception: the instruction was terminated, and the result fields are unpredictable.
   The witness (SDL Hercules 4.9.1 in S/370 mode) departs from the architecture in three instructions:
   25 LRDR   rounds by another register than R2+2    27 MXDR   leaves the low half of the product out, although its MXD stores it
   8B SLA    takes the count modulo 32; the architecture has six bits */
known: procedure
  parse arg op,q,x,y
  if x~substr(429,8)==y~substr(429,8) then if x~substr(431,2)=="0007"x then return x~left(76)==y~left(76)
  if op="8B" then do; w=q~substr(79,2)~c2d; b=w%4096; n=w//4096; if b>0 then n=n+q~substr(b*4+1,4)~c2d; return n//64>31; end
  if op="25" | op="27" then return x~left(392)==y~left(392) & x~substr(425)==y~substr(425)
  return 0
dump: procedure; use arg s,k; o=""; do i=1 to s~length by k; o=o s~substr(i,k)~c2x; end; return o
