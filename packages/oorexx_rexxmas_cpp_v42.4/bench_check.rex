source = "struct Box{int n;}; int main(){ std::vector<int> v{1,2,3}; Box b; b.n=0; for(int x: v) b.n+=x; try{ if(b.n>5) throw 7; } catch(int e){ b.n+=e; } int* p = new int(1); int* q = (int*)malloc(4); std::cout<<b.n; return b.n; }"
engine = .CppEngine~new
full = engine~recordSession(source)
say "status" full["status"] "output" full["output"] "steps" full["steps"]
totalSteps = full["steps"]
mismatches = 0
do stopStep = totalSteps to 1 by -1
  e1 = .CppEngine~new
  s1 = e1~runTo(source, stopStep)
  e2 = .CppEngine~new
  s2 = e2~runTo(source, stopStep)
  if s1["status"] \= s2["status"] then mismatches += 1
  if serialize(s1) \= serialize(s2) then mismatches += 1
end
say "determinism mismatches" mismatches
e3 = .CppEngine~new
e3~injectAllocationFailure(2)
s3 = e3~recordSession(source)
say "alloc fail status" s3["status"] "output" s3["output"]
e4 = .CppEngine~new
overrides = .directory~new
overrides["2:main:b"] = 99
s4 = e4~recordSession("int main(){int b=1; std::cout<<b; return b;}", "", overrides)
say "override status" s4["status"] "output" s4["output"]
do entry over s4["writes"]
  say "write" entry["category"] entry["writer"] entry["where"] entry["old"] "->" entry["new"] "line" entry["line"]
end
e5 = .CppEngine~new
s5 = e5~recordSession("int main(){int x=1; return x/0;}")
say "refusal" s5["status"] s5["code"] "line" s5["line"] s5["sentence"]

::routine serialize
  use strict arg session
  text = session["status"]
  do snap over session["snapshots"]
    text ||= "|" snap["step"] ":" snap["line"]
    vars = snap["variables"]
    do varName over vars
      text ||= " " varName "=" vars[varName]["value"] "/" vars[varName]["fields"]
    end
  end
  do entry over session["writes"]
    text ||= "|W" entry["step"] ":" entry["line"] ":" entry["where"] ":" entry["old"] ">" entry["new"]
  end
  return text

::requires "src/CppInterpreter.cls"
