/* Qualification: game model with actual Physics and Materials packages. */
g=.Bridgeworks~new
call check "starts in build",g~status="BUILD"
call check "reject invalid node",\g~addMember(0,2,"ROAD")
call check "reject skipped road joint",\g~addMember(1,3,"ROAD")
call check "reject unknown material",\g~addMember(1,2,"UNKNOWN")
call check "missing deck fails",\g~start & g~status="FAILED"
g~reset
call check "road accepted",g~addMember(1,2,"ROAD")
call check "reverse duplicate rejected",\g~addMember(2,1,"ROAD")
call check "refund",g~removeMember(2,1) & g~cost=0
low=.Bridgeworks~new(120,100)
call check "budget enforced",\low~addMember(1,2,"ROAD") & low~cost=0
call check "example created",g~example & g~count=5 & g~cost<=g~budget
call check "render commands",g~commands(320,200)~items>10
call check "start loaded example",g~start
call check "cannot edit running",\g~removeMember(1,2)
do i=1 to 120 while g~status="RUNNING"
  g~advance
end
say "Example status:" g~status g~failure "ticks:" g~ticks "peak:" g~peakUtilisation
call check "supported example crosses",g~status="PASSED" & g~ticks=120 & g~peakUtilisation>0
g~reset
call check "reset preserves design",g~status="BUILD" & g~count=5 & g~ticks=0
g~clear
call check "clear removes design",g~cost=0 & g~count=0
call check "deck 1",g~addMember(1,2,"ROAD")
call check "deck 2",g~addMember(2,3,"ROAD")
call check "unsupported test starts",g~start
do i=1 to 120 while g~status="RUNNING"
  g~advance
end
say "Unsupported status:" g~status g~failure
call check "unbraced deck fails",g~status="FAILED"
heavy=.Bridgeworks~new(10000)
call check "heavy example",heavy~example
call check "heavy test starts",heavy~start
do i=1 to 120 while heavy~status="RUNNING"
  heavy~advance
end
call check "overload fails",heavy~status="FAILED"
say "PASS Bridgeworks"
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
