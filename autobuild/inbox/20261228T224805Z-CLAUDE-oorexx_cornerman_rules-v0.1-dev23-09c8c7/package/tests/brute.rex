/* brute.rex -- the Rexx half of M1: reads one case to a line (endpoint and
 *  requests), writes what the check and the decision said.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
parse arg in out first
/* first: 1 sends every case through the search for gaps and conflicts apart */
if first == "" then first = .RulesCheck~defaultLimit
s = .stream~new(in); call SysFileDelete out; o = .stream~new(out)
do while s~lines > 0
  c = .json~new~fromJson(s~lineIn); e = .RulesEndpoint~new(c["endpoint"]); r = .directory~new
  k = .RulesCheck~new(e)~run("20260101", .RulesCheck~defaultLimit, 100000, first); r["status"] = k["status"]; r["findings"] = k["findings"]; r["gaps"] = k["gaps"]; r["proof"] = k["proof"]
  a = .array~new
  if e~problems~items = 0 then do; d = .RulesDecide~new(e)
    do q over c["requests"]
      x = d~decide(q["facts"], .RulesField~date(q["asOf"])); z = .directory~new
      do n over x["outputs"]~allIndexes; y = x["outputs"][n]; if y["status"] == "DECIDED" then z[n] = .array~of("VALUE", y["value"]); else z[n] = .array~of(y["status"], y["why"]); end
      if x["wrong"]~items > 0 then z["wrong"] = x["wrong"]
      a~append(z)
    end
  end
  r["answers"] = a; o~lineOut(.RulesSay~json(r))
end
o~close
::requires "RulesDecide.cls"
