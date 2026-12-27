/* Make a storage image that tests instructions by itself.  rexx makecases.rex OUT CASES-PER-INSTRUCTION SEED [OPCODES]
   The same image runs on this machine and on a witness; afterwards both storages are compared (comparecases.rex).
   A case is 512 bytes from X'10000' on:
     0 R0-R9   40 FPR 0 2 4 6   72 program mask for SPM   76 the instruction and a branch back   96 area A   224 area B
     352 R0-R9 after   392 FPR after   424 condition code and mask (BALR)   428 program old PSW, when it was interrupted
   R8 points into area A, R9 into area B, R7 is a small index; R10-R15 belong to the driver.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg out per seed only
call random 1,9,seed
mem=.mutablebuffer~new; cases=.array~new
path=.context~package~findProgram("s370.isa")
do line over .stream~new(path)~arrayin
  if line="" | line~left(1)="#" | line~left(1)="!" then iterate
  parse var line op "|" mn "|" fmt "|" .; op=op~strip; mn=mn~strip; fmt=fmt~strip
  if only\="" then if wordpos(op,only)=0 then iterate
  /* branches, control and input-output are not for a test like this */
  if wordpos(op,"05 06 07 0A 0D 45 46 47 4D 86 87 08 09 44 80 82 9C 9D 9E 9F AC AD AE AF B1 B2 B6 B7 E5")>0 then iterate
  do i=1 to per; cases~append(case(op,fmt,mn,65536+cases~items*512)); end
end
/* low storage: restart PSW, program new PSW, the driver at 200 */
low=copies("00"x,65536)
low=low~overlay("0000000000000200"x,1)~overlay("0000000000000280"x,105)                     /* 0 restart, 68 program new */
code="58E00300"||"58F00304"                                                                   /* L 14 first case, L 15 how many */
loop="6800E028"||"6820E030"||"6840E038"||"6860E040"||"58D0E048"||"04D0"||"9809E000"||"47F0E04C"   /* 208 */
back="05D0"||"50D0E1A8"||"9009E160"||"6000E188"||"6020E190"||"6040E198"||"6060E1A0"||"41E0E200"||"46F00208"||"82000308"
low=low~overlay(x2c(code||loop),513)~overlay(x2c(back),577)                                   /* 200 and 240 */
low=low~overlay(x2c("D207E1AC0028"||"47F00242"),641)                                          /* 280 MVC 428(8,14),40 ; on at 242 */
low=low~overlay(d2c(65536,4)||d2c(cases~items,4)||"0002000000000FFF"x,769)
mem~append(low); do c over cases; mem~append(c); end
call SysFileDelete out; s=.stream~new(out); s~open("write replace"); s~charout(mem~string); s~close
say cases~items "cases," mem~length "bytes"
exit

r: return random(0,arg(1)-1)
bytes: procedure; arg n; s=""; do n; s=s||d2c(random(0,255),1); end; return s
word: procedure                                            /* values that like to break things */
  select case random(0,9)
    when 0 then return "00000000"x; when 1 then return "80000000"x; when 2 then return "7FFFFFFF"x; when 3 then return "FFFFFFFF"x
    when 4 then return "00000001"x; when 5 then return d2c(random(0,255),4); when 6 then return d2c(-random(1,300),4)
    otherwise return bytes(4)
  end
packed: procedure                                          /* n bytes of packed decimal, sometimes bad */
  arg n
  d=""; m=random(0,3); do 2*n-1; if m=0 then d=d"0"; else if m=1 then d=d"9"; else d=d||random(0,9); end
  if random(0,3)=0 then d=right(random(0,999),2*n-1,0)
  s=substr("CDCDABEF",random(1,8),1); if random(0,29)=0 then s="7"; if random(0,39)=0 then d=overlay("A",d,random(1,2*n-1))
  return x2c(d||s)
float: procedure                                           /* 8 bytes: mostly normalized, near 1 */
  select case random(0,9)
    when 0 then return copies("00"x,8); when 1 then return bytes(8); when 2 then return d2c(random(0,1)*128+random(60,70),1)||"00"x||bytes(6)
    when 3 then return d2c(random(0,1)*128+random(0,2)*63,1)||bytes(7); when 4 then return "4110000000000000"x
    otherwise return d2c(random(0,1)*128+random(58,72),1)||d2c(random(16,255),1)||bytes(6)
  end
case: procedure
  arg op,fmt,mn,at
  g=.array~new; do i=0 to 9; g[i+1]=word(); end; f=float()||float()||float()||float()
  oa=random(0,3)*8; ob=random(0,3)*8; if random(0,3)=0 then do; oa=oa+random(0,7); ob=ob+random(0,7); end
  g[9]=d2c(at+96+oa,4); g[10]=d2c(at+224+ob,4); g[8]=d2c(random(0,3)*4,4)
  a=bytes(128); b=bytes(128); if random(0,2)=0 then b=copies(word(),32); if random(0,4)=0 then a=b
  r1=random(0,9); r2=random(0,9); spm=d2c(random(0,63),1)||"000000"x; hi=x2d(op~left(1)); x=0; if random(0,2)=0 then x=7; d=random(0,40)
  select
    when fmt="RR" & hi>1 then do                           /* floating point */
      r1=random(0,3)*2; r2=random(0,3)*2; if random(0,30)=0 then r1=random(0,9)
      if wordpos(op,"25 26 27 35 36 37")>0 then do; r1=random(0,1)*4; if op\="35" then if op\="27" then r2=random(0,1)*4; end
      ins=op||d2x(r1)||d2x(r2)
    end
    when op="0E" | op="0F" then do
      r1=2; r2=4; if random(0,20)=0 then r2=2; l1=random(0,100); l2=random(0,100); if random(0,2)=0 then l2=l1
      g[3]=d2c(at+96+random(0,20),4); g[4]=d2c(random(0,255)*16777216+l1,4); g[5]=d2c(at+224+random(0,20),4); g[6]=d2c(random(0,255)*16777216+l2,4)
      if random(0,4)=0 then g[5]=d2c(at+96+random(0,60),4); if op="0F" then if random(0,2)>0 then do; b=a; g[5]=d2c(g[3]~c2d+128,4); end
      ins=op||d2x(r1)||d2x(r2)
    end
    when fmt="RR" then do; if op="1C"|op="1D" then if random(0,20)>0 then r1=r1%2*2; ins=op||d2x(r1)||d2x(r2); end
    when fmt="RX" then do
      if hi=6 | hi=7 then do; r1=random(0,3)*2; if op="67" then r1=random(0,1)*4; b=float()||float()||float()||float()||b~substr(33); d=random(0,2)*8; x=0; g[10]=d2c(at+224,4); end
      if op="5C"|op="5D" then if random(0,20)>0 then r1=r1%2*2
      if op="4F" then do; b=copies(packed(8),16); if random(0,2)>0 then b=copies(right(random(0,99999),14,"0")~x2c||x2c(random(0,9)||"C"),16); d=random(0,3)*8; x=0; g[10]=d2c(at+224,4); end
      t="9"; if wordpos(op,"40 42 4E 50 60 70")>0 then t="8"; ins=op||d2x(r1)||d2x(x)||t||d2x(d,3)
    end
    when hi=8 then do; if op>="8C" then if random(0,20)>0 then r1=r1%2*2; ins=op||d2x(r1)||"0"||"0"||d2x(random(0,70),3); if random(0,2)=0 then ins=op||d2x(r1)||"0"||d2x(random(0,6))||d2x(random(0,63),3); end
    when fmt="RS" then do
      if op="98"|op="90" then do; r1=random(0,9); r2=random(r1,9); end
      if op="BD"|op="BE"|op="BF" then r2=random(0,15)
      if op="BB" then do; r1=random(0,3)*2; r2=random(0,3)*2; d=random(0,3)*8; g[9]=d2c(at+96,4); if random(0,1) then a=overlay(g[r1+1]||g[r1+2],a,d+1); end
      if op="BA" then do; d=random(0,9)*4; g[9]=d2c(at+96,4); if random(0,1) then a=overlay(g[r1+1],a,d+1); end
      if random(0,3)=0 then if op="BD" then a=overlay(g[r1+1],a,oa+d+1)
      ins=op||d2x(r1)||d2x(r2)||"8"||d2x(d,3)
    end
    when fmt="SI" | fmt="S" then do; i2=random(0,255); if random(0,3)=0 then i2=c2d(substr(a,oa+d+1,1)); ins=op||d2x(i2,2)||"8"||d2x(d,3); end
    when op="DE" | op="DF" then do
      n=random(2,30); p=x2c(substr("405C40F0",random(0,3)*2+1,2)); do n; p=p||x2c(substr("202020202020216B4B22C340",random(0,11)*2+1,2)); end
      a=overlay(p,a,oa+1); s=""; do while length(s)<32; s=s||packed(random(1,6)); end; b=overlay(s,b,ob+1); ins=op||d2x(n,2)||"8000"||"9000"
    end
    when fmt="SS" then do
      n=random(0,40); if op="E8" then do; g[10]=d2c(at+224+60,4); end
      e=random(0,20); t="9"; if random(0,3)=0 then t="8"; if op="D5" then if random(0,1) then do; b=a; g[10]=d2c(at+224+oa,4); t="9"; e=d; end
      if op="DD" then do; do 200; end; b=copies("00"x,120)||bytes(8); if random(0,1) then b=copies("00"x,40)||bytes(20)||copies("00"x,68); g[10]=d2c(at+224,4); t="9"; e=0; end
      if op="E8" then t="9"; ins=op||d2x(n,2)||"8"||d2x(d,3)||t||d2x(e,3)
    end
    otherwise do                                           /* decimal with two lengths */
      l1=random(1,16); l2=random(1,16); if op="FC"|op="FD" then do; l1=random(4,16); l2=random(1,min(8,l1-1)); if random(0,20)=0 then l2=random(1,16); end
      p=packed(l1); q=packed(l2); if op="FC" & random(0,9)>0 then p=copies("00"x,l2)||packed(max(1,l1-l2)); if op="FD" & random(0,3)>0 then p=copies("00"x,l2)||packed(max(1,l1-l2))
      if op="F1"|op="F2"|op="F3" then do; p=bytes(l1); if op="F3" then q=packed(l2); else q=bytes(l2); end
      a=overlay(p,a,oa+1); b=overlay(q,b,ob+1); ins=op||d2x(l1-1)||d2x(l2-1)||"8000"||"9000"
      if op="F0" then ins=op||d2x(l1-1)||d2x(random(0,9))||"8000"||"0"||d2x(random(0,63),3)
      if op="F9" & random(0,2)=0 then do; b=overlay(p,b,ob+1); ins=op||d2x(l1-1)||d2x(l1-1)||"80009000"; end
    end
  end
  s=""; do i=1 to 10; s=s||g[i]; end
  s=s||f||spm||x2c(ins)||x2c("47F00240"); return left(s,96,"00"x)||left(a,128)||left(b,128)||copies("00"x,160)
