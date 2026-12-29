/* asm_m3.rex N SEED FOLDER - random instructions of the Cortex-M3 written as text; the module's assembler turns the text back into bytes, and
 * GNU as gets the same text (FOLDER/a.s; its bytes are compared by asm_m3.sh).  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg n seed folder .
if n="" then n=3; if seed="" then seed=1
call random 0,1,seed
c=.CortexM~new(.AsmMachines~publishedSet("stm32f103cb"),.AsmMachines~chipFile("stm32f103cb")); mem=.PagedMemory~new; c~memory=mem; c~set("IT",0)
mem~map(x2d("08000000"),131072,"rx","flash"); texts=.array~new; codes=.array~new; lost=0
do p over c~instructionSet~instructions
  if p~mnemonic="IT" then iterate
  do f over p~forms; do n
    bits=f~chip[1]; v=.directory~new
    do k over bits~fields
      z=bits~fields[k]~items; v[k]=random(0,min(65535,2**z-1))
      if z=4 & pos(k,"dnmtaslhx")>0 then v[k]=random(0,12)
    end
    if v["q"]\==.nil then v["q"]=v["m"]
    if v["c"]\==.nil then v["c"]=random(0,13)
    if v["L"]\==.nil then do; v["L"]=max(1,v["L"]); if bits~fields["L"]~items>8 then v["L"]=v["L"]//4096+4096*random(1); if x2b(d2x(v["L"],4))~countstr("1")<2 then v["L"]=6; if v["n"]\==.nil then if v["L"]%2**v["n"]//2=1 then if v["L"]-2**v["n"]>0 & bits~fields["L"]~items>8 then v["W"]=0; else if bits~fields["L"]~items>8 then v["n"]=12; if v["n"]=12 then v["L"]=v["L"]//4096+3; end
    if wordpos(p~mnemonic,"MRS MSR")>0 then v["i"]=word("0 5 8 9 16 17 18 19 20",random(1,9))
    if wordpos(p~mnemonic,"DMB DSB ISB")>0 then v["i"]=15
    if v["w"]\==.nil & v["i"]\==.nil then do; if p~mnemonic~left(2)="BF" then v["w"]=random(v["i"],31); if p~mnemonic~right(2)="FX" then v["w"]=random(0,31-v["i"]); end
    if p~mnemonic~left(3)="CPS" & v["i"]\==.nil then if v["i"]=0 & v["f"]=0 then v["i"]=1
    w=bits~put(v); b=w~substr(2,1)w~left(1); if w~length=4 then b=b||w~substr(4,1)w~substr(3,1)
    at=x2d("08000028")+8*texts~items; mem~poke(at,b)
    t=textAt(c,at); if t=="" then iterate
    if t~pos("0x")>0 then do; parse var t t1 "0x" h t2; t=t1||"far+"x2d(h)-x2d("08000000")||t2; end      /* a place: relative to the start */
    texts~append(t); codes~append(b)
  end; end
end
s=.array~of(" .syntax unified"," .cpu cortex-m3"," .thumb"," .org 0"); o=.array~of(" .org 0x08000000","far: "); k=0
do t over texts; k=k+1; s~append(" .org" 8*k+32); o~append(" .org" x2d("08000020")+8*k); s~append(" "t); o~append(" "t); end
out=.stream~new(folder"/a.s"); out~open("write replace"); out~lineout("far:"); do l over s; out~lineout(l); end; out~close
bad=0; lines=.array~new; asm=.CortexMAssembler~new(c); k=0
bytes=copies("00BF"x,20+4*texts~items); 
do t over texts
  k=k+1; at=x2d("08000020")+8*k
  got=one(asm,t,at)
  if got~length>4 then do; bad=bad+1; if bad<30 then say codes[k]~c2x t "->" got; end
  else bytes=bytes~overlay(got,33+8*k)
end
m=.stream~new(folder"/mine"); m~open("write replace"); m~charout(bytes); m~close; r=.stream~new(folder"/texts"); r~open("write replace"); do t over texts; r~lineout(t); end; r~close
say texts~items "texts;" bad "not taken by the module"
exit bad>0
textAt: procedure; use arg c,at; signal on syntax name textNo; return c~instructionAt(at)~text
textNo: return ""
one: procedure; use arg asm,t,at
  signal on syntax name oneNo
  p=asm~assemble(" .org 0x08000000"||"0A"x||"far: nop"||"0A"x||" .org" at||"0A"x||" "t||"0A"x)
  do s over p~segments; if s~base=at then return s~data; end
  return "no segment"
oneNo: f=faultFrom(condition("O")); return "FAULT" f~code f~message f~hint
::requires "AsmMachines.cls"
::options digits 45
