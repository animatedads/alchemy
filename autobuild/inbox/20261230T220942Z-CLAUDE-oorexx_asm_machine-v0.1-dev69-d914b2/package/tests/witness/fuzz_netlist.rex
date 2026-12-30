/* fuzz_netlist.rex N SEED - damaged netlists: each is read or refused by name, and what is read also runs.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg n seed .
if n="" then n=300
if seed="" then seed=1
call random 0,1,seed
here=.context~package~name; here=here~left(here~lastPos("/"))
texts=.array~new
do f over .array~of("../fpga/multiply_plain.blif","../../examples/multiply.blif","../fpga/probe8.blif")
  s=.stream~new(here||f); s~open("read"); texts~append(s~charin(1,s~chars)); s~close
end
cells=.AsmMachines~fpgaPrimitives; codes=.directory~new; bad=0; good=0
do i=1 to n
  t=texts[random(1,texts~items)]
  do random(1,4)
    p=random(1,min(99999,t~length)); q=random(1,min(99999,t~length)); k=random(1,40)
    select case random(6)
      when 0 then t=t~delstr(p,k)
      when 1 then t=t~insert(t~substr(q,k),p)
      when 2 then t=t~overlay(d2c(random(255)),p)
      when 3 then t=t~left(p)
      when 4 then do; a=line(t,p); b=line(t,q); t=t~changestr(a,b,1); end
      when 5 then do; a=line(t,p); t=t~changestr(a||"0A"x,"",1); end
      otherwise do; w=t~substr(q,200)~subword(2,1); v=t~substr(p,200)~subword(2,1); if v\=="" then t=t~changestr(v,w,1); end
    end
  end
  call try t,i
end
say n "damaged netlists:" good "still right, refused:" shown(codes)";" bad "defects"
exit bad>0
line: procedure; use arg t,p; e=t~pos("0A"x,p); if e=0 then e=t~length+1; b=t~lastPos("0A"x,max(1,e-1)); return t~substr(b+1,e-b-1)
shown: procedure; use arg d; t=""; do k over d~allIndexes~sort; t=t k d[k]; end; return t~strip
try: procedure expose cells codes bad good
  use arg t,i
  signal on syntax
  d=.FpgaDevice~new(t,cells); m=.AsmMachines~build("mos6502","main: LDA #7"||"0A"x||" STA $D000"||"0A"x||" STA $D001"||"0A"x||" LDA $D003"||"0A"x||" RTS"||"0A"x)
  m~attach(d,53248); m~run(20); good=good+1
  if m~fault\==.nil then if m~fault~code=="INTERNAL_ERROR" then do; bad=bad+1; good=good-1; say i m~fault~message; end
  return
syntax:
  f=faultFrom(condition("O"))
  if f~code=="INTERNAL_ERROR" then do; bad=bad+1; if bad<9 then say i f~message; end
  else do; if codes[f~code]==.nil then codes[f~code]=0; codes[f~code]=codes[f~code]+1; end
  return
::requires "AsmMachines.cls"
::options digits 45
