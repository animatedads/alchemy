/* Same authoritative solver and fixtures; only the explicit maths context varies. */
numeric digits 20
g=.Bridgeworks~new
call check "reference remains default",g~mode=="REFERENCE" & g~mathContext~provider=="PURE"
call check "unknown mode rejected",\g~setMode("UNKNOWN") & g~mode=="REFERENCE"
call check "native mode opens",g~setMode("RXMATH") & g~mathContext~numberDomain=="BINARY64" & g~mathContext~provider=="RXMATH"
call check "reference selectable",g~toggleMode & g~mode=="REFERENCE"
ref=.Bridgeworks~new
fast=.Bridgeworks~new(120,1000,"RXMATH")
call check "both supported fixtures",ref~example & fast~example & ref~cost=fast~cost
call check "both start",ref~start & fast~start
call check "cannot switch mid-solve",\fast~toggleMode
rs=.array~new; fs=.array~new
call time "R"
do i=1 to 120
  ref~advance
  if i//30=0 then rs~append(ref~observation)
end
rt=time("E")
call time "R"
do i=1 to 120
  fast~advance
  if i//30=0 then fs~append(fast~observation)
end
ft=time("E")
call check "both supported crossings pass",ref~status=="PASSED" & fast~status=="PASSED" & ref~ticks=120 & fast~ticks=120
maxp=0; maxu=0; maxs=0
do i=1 to rs~items
  a=rs[i]; b=fs[i]
  call check "sample status/tick" i,a["STATUS"]==b["STATUS"] & a["TICKS"]=b["TICKS"]
  maxu=max(maxu,abs(a["PEAK"]-b["PEAK"]))
  do k over a["NODES"]~allIndexes
    call check "matching node" k,b["NODES"]~hasIndex(k)
    do j=1 to 3
      maxp=max(maxp,abs(a["NODES"][k][j]-b["NODES"][k][j]))
    end
  end
  do j=1 to 2
    maxp=max(maxp,abs(a["CAR"][j]-b["CAR"][j]))
  end
  call check "matching stress count",a["STRESS"]~items=b["STRESS"]~items
  do j=1 to a["STRESS"]~items
    call check "matching fracture flag",a["STRESS"][j][2]==b["STRESS"][j][2]
    maxs=max(maxs,abs(a["STRESS"][j][1]-b["STRESS"][j][1]))
  end
end
say "PARITY max position metres" maxp "max utilisation" maxu "max stress pascals" maxs
call check "position tolerance 10 micrometres",maxp<1e-5
call check "utilisation tolerance 0.1 percentage point",maxu<0.001
call check "stress tolerance 100 kPa",maxs<100000
say "TIMING reference seconds" rt "RXMATH seconds" ft
if ft>0 then say "SPEEDUP" rt/ft
fast~reset
call check "reset retains mode",fast~mode=="RXMATH"
fast~clear
call check "fast unbraced deck",fast~addMember(1,2,"ROAD") & fast~addMember(2,3,"ROAD") & fast~start
do i=1 to 120 while fast~status=="RUNNING"
  fast~advance
end
call check "fast unbraced failure",fast~status=="FAILED" & fast~failure=="Road deflection exceeds the level limit"
heavy=.Bridgeworks~new(10000,1000,"RXMATH")
call check "fast overloaded example",heavy~example & heavy~start
do i=1 to 120 while heavy~status=="RUNNING"
  heavy~advance
end
call check "fast overload fails",heavy~status=="FAILED"
say "PASS explicit maths modes and sampled numerical parity"
exit 0
check: procedure
  use strict arg label,ok
  if \ok then do
    say "FAIL" label
    exit 1
  end
  say "PASS" label
  return
::requires "Bridgeworks.cls"
