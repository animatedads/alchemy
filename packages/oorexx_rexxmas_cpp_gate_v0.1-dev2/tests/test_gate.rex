/* test_gate.rex - the gate itself.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.
 * With g++ and clang++ here, every pattern line is compiled; without them that part is left out and said.      */
.local~pass=0; .local~fail=0
p=.GtPatterns~new("features.txt")
call same "patterns",p~names~items>=48,1
call same "the same seed, the same program",p~make(77)~text("main"),.GtPatterns~new("features.txt")~make(77)~text("main")
call same "another seed, another program",p~make(77)~text("main")==p~make(78)~text("main"),0
left=0; seen=.directory~new; words=.GtProgram~includes~length>0
do s=1 to 3000; q=p~make(s); seen[q~pattern]=.true; if q~text("main")~pos("$")>0 then left=left+1; end
call same "nothing is left unfilled",left,0; call same "every pattern comes",seen~items,p~names~items
q=p~make(77); m=0; do l over q~lines; if \l[2] then m=m+1; end
call same "one line by itself",q~alone(0)~lines~items,m
/* verdicts */
ok=n("OK","5"); ub=n("UB",""); none=n("NONE","")
call same "agree",v(ok,"RETURN","5","RETURN","5"),"AGREE"
call same "wrong",v(ok,"RETURN","6","RETURN","6"),"WRONG"
call same "a missing newline is wrong",v(n("OK","5"||"0a"x),"RETURN","5","RETURN","5"),"WRONG"
call same "recording differs",v(ok,"RETURN","5","REFUSE","","Length"),"RECORD"
call same "missed",v(ub,"RETURN","5","RETURN","5"),"MISSED"
call same "named",v(ub,"REFUSE","","REFUSE","","division by zero"),"NAMED"
call same "falsely undefined",v(ok,"REFUSE","","REFUSE","","unsequenced read of i - UB refused."),"FALSE_UB"
call same "not there",v(ok,"REFUSE","","REFUSE","","C++ parse error line 3: expected ;"),"NOT_THERE"
call same "an ooRexx error",v(ok,"REFUSE","",'REFUSE',"",'Object "x" does not understand message "Y".'),"BROKE"
call same "no judge",v(none,"RETURN","5","RETURN","5"),"NO_JUDGE"
/* the compilers and a stand-in interpreter that answers as they do, or not */
address system "command -v g++ >/dev/null 2>&1 && command -v clang++ >/dev/null 2>&1 && echo 'int main(){return 0;}' > /tmp/gt.cpp && g++ -fsanitize=address,undefined /tmp/gt.cpp -o /tmp/gt.bin 2>/dev/null"
if rc\=0 then say "  g++ with sanitizers and clang++ are not here: the patterns were not compiled"
else do
  dir="/tmp/gatetest"||random(100000,999999); log=.GtLog~new("/dev/null")
  j=.GtJudge~new(dir,qualify("tests/fake"),qualify("src/run_many.rex"),log)
  list=.array~new; have=.directory~new; s=0      /* each optional line of each pattern once */
  do while s<4000 & list~items<400
    s=s+1; q=p~make(s)
    do i=1 to q~lines~items
      if \q~lines[i][2] then iterate
      key=q~lines[i][3]; if have[key]\==.nil then iterate
      have[key]=.true; a=q~alone(i); a~name=q~pattern":"key; list~append(a)
    end
  end
  bad=0
  do at=1 to list~items by j~PACK
    r=j~native(list~section(at,j~PACK))
    do k=1 to r~items; if r[k]["kind"]\=="OK" then do; bad=bad+1; say "   " list[at+k-1]~name r[k]["kind"] r[k]["why"]; end; end
  end
  call same list~items "lines compiled alone: no undefined behaviour, and both compilers agree",bad,0
  whole=.array~new; do s=5001 to 5080; whole~append(p~make(s)); end
  bad=0; do at=1 to 80 by j~PACK; do r over j~native(whole~section(at,j~PACK)); if r["kind"]\=="OK" then bad=bad+1; end; end
  call same "80 whole programs the same",bad,0
  three=.array~new
  do t over .array~of("std::cout<<7;","std::cout<<8;","int a=2147483647; a++; std::cout<<a;","std::cout<<9;","no such thing;","for(;;);")
    a=.GtProgram~new("x"three~items,"x"); a~lines~append(.array~of(t,.false,0)); three~append(a)
  end
  r=j~judge(three~section(1,5)); t=""; do x over r; t=t x["verdict"]; end
  call same "a stand-in that prints 7 or refuses",t~strip,"AGREE WRONG MISSED NOT_THERE NO_JUDGE"
  two=.array~new
  do t over .array~of("int a=5; if(a>9) a=2147483647+3; std::cout<<7;","char c=300; std::cout<<7;")
    a=.GtProgram~new("y"two~items,"y"); a~lines~append(.array~of(t,.false,0)); two~append(a)
  end
  r=j~native(two); call same "an overflow between constants has no judge; a narrowing has one",r[1]["kind"] r[2]["kind"] r[2]["output"],"NONE OK 7"
  address system "rm -rf" dir "/tmp/gt.cpp /tmp/gt.bin"
end
say .pass "passed," .fail "failed"
exit .fail>0
n: procedure
  use arg kind,out
  r=.directory~new; r["kind"]=kind; r["output"]=out; r["why"]=""
  return r
v: procedure
  use arg n,k1,o1,k2,o2,m=""
  r=.directory~new; r["run"]=.array~of(k1,o1,m); r["record"]=.array~of(k2,o2,m)
  return .GtJudge~verdict(n,r)
same: procedure
  use arg what,have,want
  if have==want then .local~pass=.pass+1
  else do; .local~fail=.fail+1; say "FAIL" what": expected ["want"] got ["have"]"; end
  return
::requires "GtJudge.cls"
::requires "GtLog.cls"
