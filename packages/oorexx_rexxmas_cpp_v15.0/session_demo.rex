engine = .CppEngine~new
source = "int main(){" || "0a"x || " int x = 1;" || "0a"x || " x = x + 1;" || "0a"x || " std::cout << x;" || "0a"x || " return x;" || "0a"x || "}"
session = engine~recordSession(source)
resultValue = session["returnValue"]
outputText = session["output"]
stepCount = session["steps"]
say "result" resultValue~value "output" outputText "steps" stepCount
do snap over session["snapshots"]
  vars = snap["variables"]
  xText = "-"
  if vars~hasIndex("x") then xText = vars["x"]["value"]
  say "step" snap["step"] "line" snap["line"] snap["node"] "x=" || xText
end
do entry over session["writes"]
  say "write step" entry["step"] "line" entry["line"] entry["where"] entry["old"] "->" entry["new"] "by" entry["writer"]
end
do entry over session["reads"]
  say "read step" entry["step"] "line" entry["line"] entry["where"] "=" entry["value"]
end
/* change x by hand at the cout step (step 3) and rerun from source */
engine2 = .CppEngine~new
overrides = .directory~new
overrides["3:x"] = 41
session2 = engine2~recordSession(source, "", overrides)
result2 = session2["returnValue"]
output2 = session2["output"]
say "override result" result2~value "output" output2
::requires "src/CppInterpreter.cls"
