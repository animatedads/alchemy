/* mi_numbers.rex N SEED FILE - random numbers of random types through the arithmetic of the Machine Interface, for mi_numbers.py: the bytes that
 * came out, the condition, or the refusal.  Each step is also taken back.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg n seed file; call random 0,1,seed; nl="0A"x; bad=0; asm=.AsmMachines~newAssembler(.AsmMachines~newCpu("ibm-mi"))
out=.stream~new(file); out~open("write replace")
do n
  op=word("CPYNV ADDN SUBN MULT DIV REM NEG EXTRMAG CMPNV SCALE",random(1,10)); ta=type(); tb=type(); tr=type()
  forms="B"; if op\="CMPNV" & op\="REM" & op\="NEG" & op\="EXTRMAG" & op\="SCALE" then if random(1) then forms="RB"
  a=value(ta); b=value(tb); ops="R, A"; if wordpos(op,"ADDN SUBN MULT DIV REM")>0 then ops="R, A, B"; c="POS(X), NEG(Y), ZER(Z)"; if op="CMPNV" then do; ops="A, B"; c="HI(X), LO(Y), EQ(Z)"; end
  if op="EXTRMAG" then c="POS(X), ZER(Z)"
  if op="SCALE" then do; tb="BIN(2)"; b=random(-5,5); if random(9)=0 then b=random(-40,40); ops="R, A," b; end
  s="DCL DD A" ta "INIT("lit(ta,a)"); DCL DD B" tb "INIT("lit(tb,b)"); DCL DD R" tr"; ENTRY * EXT;" op"("forms")" ops "/" c"; RTX *; X: RTX *; Y: RTX *; Z: RTX *; PEND;"
  m=made(asm,s); before=.AsmState~new~freeze(m)~digest
  r=""; if m~step then do; p=m~program~symbols["R"]; k=m~cpu~registerSize("R"); r=c2x(m~memory~peek(p,k)~left(k)); if op="CMPNV" then r="-"; r=r m~cpu~pc-m~program~entry; end; else r=m~fault~code "-"
  m~back; if m~recordedSteps>0 then if .AsmState~new~freeze(m)~digest\==before then do; bad=bad+1; say "did not come back:" s; end
  out~lineout(op forms ta~space(0) a tb~space(0) b tr~space(0) r)
end
out~close; say n "calculations," bad "did not come back exactly"; exit bad>0
made: procedure; use arg asm,s; signal on syntax name madeNo
  return .AsmMachine~new(.AsmMachines~newCpu("ibm-mi"),.AsmMachines~newMemories(.AsmMachines~newCpu("ibm-mi")),.MiJob~new)~load(asm~assemble(s))
madeNo: say s; say faultFrom(condition("O"))~message; exit 1
type: procedure
  if random(2)=0 then return word("BIN(2) BIN(4) BIN(2)UNSGND BIN(4)UNSGND",random(1,4))~changestr("U"," U")
  d=random(1,15); if random(5)=0 then d=31; f=random(0,d); return word("PKD ZND",random(1,2))"("d","f")"
value: procedure; use arg t
  parse var t k "(" d "," f ")"; if t~left(3)="BIN" then do; n=t~substr(5,1); v=random(0,65535); if n=4 then v=v*65536+random(0,65535); if random(3)=0 then v=v//10; if t~pos("UNS")=0 then do; if v>=256**n%2 then v=v-256**n; end; return v; end
  v=""; do d; v=v||random(0,9); end; if random(3)=0 then v=v~right(random(1,d))~right(d,"0"); v=v~insert(".",d-f); if random(1) then v="-"v; return v~format
lit: procedure; use arg t,v; if t~left(3)="BIN" then return v; return "P'"v"'"
::requires "AsmMachines.cls"
::requires "AsmState.cls"
::options digits 70
