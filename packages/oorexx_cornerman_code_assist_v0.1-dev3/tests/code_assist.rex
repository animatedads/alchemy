/* Local test; no real accepted store is modified. */
an=.OoRexxSourceAnalyzer~new
old=an~analyzeTree("tests/fixtures/core1","Core","Core-line",1)
new=an~analyzeTree("tests/fixtures/core2","Core","Core-line",2)
app=an~analyzeTree("tests/fixtures/app","App","App-line",1)
alt=an~analyzeTree("tests/fixtures/alternate","Alternate","Alt-line",1)
a=.CaShard~fromSnapshot(old,"git:fixture-core1")
b=.CaShard~fromSnapshot(app,"git:fixture-app1")
c=.CaShard~fromSnapshot(alt,"git:fixture-alt1")
g=.CaGraph~new
call check "C01a", old~methodsByName("act")~items=3 & old~methodByQualifiedName("Core.Base.act#CLASS")~scope=="CLASS"
call check "C01b", g~attach(a)=="OK" & g~attach(b)=="OK" & g~lookup("Core.Base.act#CLASS")~ROWS[1]~START_LINE=4
call check "C02", g~lookup("Base.act")~STATUS=="AMBIGUOUS" & g~lookup("Core.Base.act")~STATUS=="FOUND"
tmp=SysTempFileName("/tmp/ca-test-??????.psv")
a~save(tmp)
loaded=.CaShard~load(tmp)
call check "C03", loaded~header[4]=="Core" & loaded~header[6]=="1" & loaded~rows~items=a~rows~items
g2=.CaGraph~new; st=g2~attach(loaded); r=g2~lookup("Core.Base.act#CLASS")~ROWS[1]
call check "C03b", r~FILE_HASH~length>=64 & r~CONTRACT_HASH~length>=64 & r~BODY_HASH~length>=64 & r~BODY==.nil
call SysFileDelete tmp
call check "C04", g~lookup("unknown")~STATUS=="NOT_FOUND" & g~lookup("act",1)~TRUNCATED & g~lookup("Core.Base.act#CLASS")~STATUS=="FOUND"
out=g~impact("Core.Base.act#CLASS",30,3)
call check "C05", has(out,"STATIC_CANDIDATE","App.Driver.launch",1)
out2=g~impact("Core.Base.act",30,2)
call check "C06", has(out2,"STATIC_CANDIDATE","Core.Base.local",1)
call check "C07", has(out,"DYNAMIC_CANDIDATE","App.Driver.launch",1) & out~SAFE_TO_CHANGE==.false
call check "C08", has(out,"INHERITED_CANDIDATE","App.Driver.launch",1)
dep=g~dependencies("App",10)
call check "C09", dep~TOTAL=2 & has(out,"DECLARED_AT_LEAST:1","App.Driver.launch",1)
call check "C10", has(out,"STATIC_CANDIDATE","App.Driver.forward",2) & has(out,"STATIC_CANDIDATE","App.Driver.loop",3) & g~impact("App.Driver.cycle",10,5)~TOTAL=1
small=g~impact("Core.Base.act#CLASS",1,3)
call check "C11", small~TOTAL>small~ROWS~items & small~TRUNCATED & small~ROWS~items=1
rev=.CaCandidateReview~compare(old,new,g,30)
call check "C12", change(rev,"METHOD_REMOVED") & change(rev,"METHOD_CONTRACT_CHANGED") & rev~ACCEPTED==.false
call check "C13", change(rev,"CONSTANT_VALUE_CHANGED") | change(rev,"CONSTANT_CONTRACT_CHANGED") | change(rev,"CONSTANT_CHANGED")
call check "C14", .CaSlamRegistry~supports("oorexx") & \ .CaSlamRegistry~supports("rust") & .CaSlamRegistry~scan("not-read","X","X",1,"source","rust")==.nil
call check "C15", g~attach(.CaShard~fromSnapshot(new,"git:fixture-core2"))=="ACTIVE_COMPONENT_CONFLICT"
call check "C16", loaded~reusable("Core","Core-line","1","git:fixture-core1") & \ loaded~reusable("Core","Core-line","1","git:other")
call check "C17", invalidShard(a)
call check "C18", r~SOURCE_ID=="git:fixture-core1" & r~PATH=="Core.cls" & r~ENTITY_ID~left(2)=="M-" & r~BODY==.nil
call check "C19", out~UNRESOLVED>0 & out~SAFE_TO_CHANGE==.false & out~STATUS=="REVIEW_REQUIRED"
call check "C20", old~methodsByName("act")~items=3 & g~lookup("Core.Base.act#CLASS")~STATUS=="FOUND" & new~methodsByName("act")~items=2
st=g~attach(c)
out=g~impact("Core.Base.act#CLASS",20,1)
call check "C21", st=="OK" & has(out,"AMBIGUOUS_STATIC","App.Driver.launch",1)
g3=.CaGraph~new; st=g3~attach(.CaShard~fromSnapshot(new,"git:fixture-core2"))
call check "C22", .CaCandidateReview~compare(old,new,g3,20)==.nil
entries=g~entrypoints("App",10)
call check "C23", entries~TOTAL=1 & entries~ROWS[1]~PATH=="start.rex" & entries~ROWS[1]~EVIDENCE=="EXECUTABLE_PACKAGE_CANDIDATE"
outs=g~outbound("App.Driver.launch",20)
call check "C24", has(outs,"DYNAMIC_MESSAGE","App.Driver.launch",0) & outs~TOTAL>=4 & g~outbound("App.Driver.launch",1)~TRUNCATED
oldChanged=an~analyzeTree("tests/fixtures/core2","Core","Core-line",1)
call check "C25", \g~baselineMatches(oldChanged) & g~baselineMatches(old)
call check "C26", small~ROWS[1]~EVIDENCE=="DECLARED_AT_LEAST:1"
say "PASS 28 Code-Assist assertions"
exit 0
check:
  use arg name,predicate
  if \predicate then do
    say "FAIL" name
    exit 1
  end
  say "PASS" name
  return
has: procedure
  use arg out,evidence,consumer,depth
  do r over out~ROWS
    if r~EVIDENCE==evidence & r~CONSUMER==consumer & r~DEPTH=depth then return .true
  end
  return .false
change: procedure
  use arg out,kind
  do r over out~ROWS
    if r~KIND==kind then return .true
  end
  return .false
invalidShard: procedure
  use arg a
  signal on syntax name rejected
  bad=.CaShard~new(a~header,.array~of(.array~of("Z","x")))
  return .false
  rejected: return .true
::requires "CodeAssist.cls"
::requires "SemanticSourceControl.cls"
