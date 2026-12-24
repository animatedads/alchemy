/* books.rex -- the Rexx half of M3 and M4. Architecture: Tom Dyer. Code:
 *  Claude (Opus 5.6), 2026-12-23. rexx tests/books.rex M3|M4 in out */
parse arg kind in out .
s = .stream~new(in); call SysFileDelete out; o = .stream~new(out)
do while s~lines > 0
  c = .json~new~fromJson(s~lineIn); a = .array~new
  if kind == "M3" then do
    m = .RulesMemoryStore~new; k = .RulesDesk~new(m, "2026-01-01T00:00:00Z", "t")
    do q over c["steps"]
      select
        when q[1] == "put" then r = k~putRule("g", q[2]~string, q[3]~string, "")
        when q[1] == "take" then r = k~takeRule("g", q[2]~string, q[3]~string, "")
        when q[1] == "branch" then r = k~branch("g", q[2]~string, q[3]~string, "")
        otherwise r = k~merge("g", q[2]~string, q[3]~string, q[4]~string, "")
      end
      w = "ok"; if r~hasIndex("error") then w = r["error"]; else if r~hasIndex("status") then w = r["status"]; a~append(w)
    end
    a~append(k~history("g", "")["chain"]["state"])
    r = k~putEndpoint(c["endpoint"]~string, "")
    do q over c["calls"]
      r = k~call("e", '{"n":' || q[1] || ',"place":"' || q[2] || '"}', "", "", "", q[3]~string, q[4]~string)
      if r~hasIndex("error") then do; a~append(.array~of(r["error"], r["detail"], .RulesSay~json(r["findings"]))); iterate; end
      v = r["status"]; if r["result"]~hasIndex("v") then v = r["result"]["v"]; l = .array~new; do x over r["because"]; l~append(x["rule"] || "." || x["revision"]~string); end
      a~append(.array~of(v, l~sort~makeString("L", " ")))
    end
    o~lineOut(.RulesSay~json(a))
  end
  else do
    one = .RulesEndpoint~new(c["one"]); two = .RulesEndpoint~new(c["two"])
    if one~problems~items + two~problems~items > 0 then do; d = .directory~new; d["refused"] = "1"; o~lineOut(.RulesSay~json(d)); iterate; end
    o~lineOut(.RulesSay~json(.RulesImpact~run(one, two, "20260101", 20000, 100000)))
  end
end
o~close
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"
