/* The block engine against stepping where it is most likely to be wrong: operands and instructions across a 2 KB boundary, a page that is not there,
   EXECUTE of everything, packed decimal with bad digits and signs, overlapping operands, and instructions that change the next instruction.
   rexx test_block_edges.rex [CASES [SEED]]      Asked for by Tom Dyer; Muse named the gap. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg many seed .; if many="" then many=6000; if seed="" then seed=1
a=machine(); b=machine(); if \b~useBlocks then do; say "SKIPPED: native/libs370block.so was not built"; exit 0; end
call random 1,9,seed; seen=.directory~new; kinds=.directory~new; bad=0
ss="D1 D2 D3 D4 D5 D6 D7 DC DD DE DF E8 F0 F1 F2 F3 F8 F9 FA FB FC FD"; rx="40 41 42 43 44 48 49 4A 4B 4C 4E 4F 50 54 55 56 57 58 59 5A 5B 5C 5D 5E 5F 60 68 70 78"; rs="86 87 88 89 8A 8B 8C 8D 8E 8F 90 98 BA BB BD BE BF"; si="91 92 93 94 95 96 97"; rr="04 05 06 07 0D 0E 0F 10 11 12 13 14 15 16 17 18 19 1A 1B 1C 1D 1E 1F 28 38"
do n=1 to many
  /* two areas, each around a block boundary; the program too, sometimes. Real storage 0 to X'FFFF' is mapped except X'E000' */
  x=8192+random(0,3)*2048-random(0,20); y=random(1,3); if y=1 then y=x+random(-12,12); else y=20480+random(0,7)*2048-random(0,270); if random(0,14)=0 then y=57344-random(0,20)
  code=30720+random(0,1)*2048-random(4,40)*2
  mem=junk(4096); s=.mutablebuffer~new(copies("00"x,65536)); do i=0 to 11; s~overlay(junk(256),8193+i*2048-128); end; s~overlay(decimal(),x+1); s~overlay(decimal(),y+1)
  if random(0,3)=0 then s~overlay(x2c("402020214B2020602240"),x+1); r=""
  do i=0 to 15; r=r||four(); end; r=r~overlay(d2c(x,4),8*4+1)~overlay(d2c(y,4),9*4+1)~overlay(d2c(random(0,40),4),28+1)
  if random(0,2)=0 then r=r~overlay(d2c(x,4)||d2c(random(0,600),4)||d2c(y,4)||bytes(1)||d2c(random(0,600),3),2*4+1)
  s~overlay(r,1025); s~overlay("00080000"x||d2c(3072,4),105); s~overlay(junk(1),3073)                                /* program new PSW: at C00, where a wait is loaded */
  s~overlay(x2c("82000C08")||copies("00"x,4)||"000A000000000FFF"x,3073); mask=d2c(random(0,15),1)
  p="9800"~x2c; one=op(); t=x2c("980F0400"); ex=random(0,3)=0; change=random(0,3)=0; p=x2c("980F0400"); q=code+4
  if change then do; p=p||x2c("9680"||"7000"); end                                                                     /* OI 0(7),X'80': wherever R7 points; made to point at the next instruction */
  target=code+p~length; if ex then p=p||x2c("44"d2x(random(0,1)*random(0,9))"0"~space(0)||"0800"); else p=p||one
  s~overlay(one,2049); p=p||x2c("05A0")||x2c("90000500"); p=p||x2c("82000C08"); if change then s~overlay(d2c(target+random(0,1),4),1025+28)
  s~overlay(p,code+1); s~overlay(d2c(random(0,1)*8,1)||"00"x||"00"x||"00"x||mask||d2c(code,3),1)
  lock=.nil; if random(0,2)=0 then do; s~overlay("80"x,2); lock=.array~of((x%2048+random(0,1))*2048,random(1,2)*8); if random(0,1) then lock[1]=(y%2048+random(0,1))*2048; kinds["protected"]=1; end      /* key 8, and one block that has another: 10 may be read, 18 not */
  if n//10=0 then do                                       /* an instruction that ooRexx does, changed by the block behind it, and done again */
    one=x2c(word("3A 3B 3C 3D 2A 2B",random(1,6)))||x2c(random(0,3)*2||random(0,3)*2); p=x2c("980F0400"); target=code+p~length; p=p||one||x2c("97"||d2x(random(1,3)*2)||random(0,3)*2||"07000"~left(0)||"7001")||x2c("4660B000")||x2c("90000500")||x2c("82000C08")
    s~overlay(d2c(target,4),1025+28)~overlay(d2c(target,4),1025+44)~overlay(d2c(2,4),1025+24); s~overlay(p,code+1); lock=.nil; s~overlay("00"x,2); kinds["changed after it was decoded"]=1; ex=0; change=1
  end
  img=s~string; ra=go(a); rb=go(b); k=one~left(1)~c2x; if ex then kinds["EXECUTE"]=1; if change then kinds["changes itself"]=1; if code+p~length>30720 then kinds["across"]=1; seen[k]=1
  if ra\==rb then do; bad=bad+1; if bad<=5 then do; say "NOT THE SAME: case" n "seed" seed "instruction" one~c2x "at" d2x(code) "X" d2x(x) "Y" d2x(y) "execute" ex "changes" change; call where ra,rb; end; end
end
m=0; do k over (ss rx rs si rr)~makearray(" "); if seen[k]==.nil then m=m+1; end
say word("PASS FAIL",1+(bad>0)) many "cases at the edges," seen~items "operations," m "not met," bad "differ;" b~calls "calls;" kinds~allIndexes~sort~makestring("L",", ")
exit bad>0
machine: c=.S370Cpu~new(.context~package~findProgram("s370.isa")); c~useBlocks(0); c~channels=.S370Channels~new; return c
go: procedure expose img lock; use arg c; c~load(0,img); do g=0 to 30; if lock==.nil then c~setStorageKey(g*2048,0); else c~setStorageKey(g*2048,128); end; if lock\==.nil then if lock[1]>2047 then c~setStorageKey(lock[1],16+lock[2]//16); c~loadPsw(img~left(8)); i0=c~ic; w=c~run(200); z=c~state; o=w c~ic-i0 z["psw"]~string; do g=0 to 15; o=o c~gpr(g); end; return o c~cc z["f"]~makestring("L","")~c2x c~peek(0,65536)
where: use arg u,v; if u~left(400)\==v~left(400) then do; say " stepping" u~left(330); say " blocks  " v~left(330); end; i=u~compare(v); say " first difference at" i-(u~length-65536)-1 "of storage" u~substr(i,16)~c2x v~substr(i,16)~c2x; return
op: k=random(1,10)
  select
    when k<=5 then do; o=x2c(ss~word(random(1,ss~words))); return o||bytes(1)||operand(8)||operand(9); end
    when k=6 then do; o=x2c(rx~word(random(1,rx~words))); if o=="44"x then o="58"x; return o||x2c(d2x(random(0,6))||word2(0,7))||operand(8+random(0,1)); end
    when k=7 then return x2c(rs~word(random(1,rs~words)))||x2c(d2x(random(0,6))||d2x(random(0,6)))||operand(8+random(0,1))
    when k=8 then return x2c(si~word(random(1,si~words)))||bytes(1)||operand(8+random(0,1))
    otherwise return x2c(rr~word(random(1,rr~words)))||x2c(d2x(random(1,3)*2)||d2x(random(1,3)*2))||"0700"x
  end
operand: return x2c(d2x(arg(1))||"00"||d2x(random(0,15)))
word2: if random(0,1) then return arg(1); return arg(2)
junk: procedure; arg n; b=""; do 8; b=b||d2c(random(0,65535),2); end; return copies(b,n%16+1)~left(n)
bytes: procedure; arg n; b=""; do n; b=b||d2c(random(0,255),1); end; return b
four: procedure; select case random(0,6); when 0 then return "00000000"x; when 1 then return "80000000"x; when 2 then return "7FFFFFFF"x; when 3 then return "FFFFFFFF"x; when 4 then return d2c(random(1,300),4); otherwise return bytes(4); end
decimal: procedure; n=random(1,16); d=""; do 2*n-1; d=d||random(0,9)*random(0,1); end; if random(0,5)=0 then d=overlay("B",d,random(1,2*n-1)); return x2c(d||substr("CDFABE7",random(1,7),1))
::requires "S370Cpu.cls"
::requires "S370Channel.cls"
