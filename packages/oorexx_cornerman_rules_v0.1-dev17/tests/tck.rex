/* tck.rex -- run DMN Technology Compatibility Kit models through the import and
 *  the decision. rexx tests/tck.rex LISTFILE KITROOT [show]
 *  LISTFILE: one model path to a line, under KITROOT/TestCases.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
parse arg list root show
s = .stream~new(list); total = 0; right = 0; models = 0; whole = 0
do while s~lines > 0
  m = s~lineIn~strip; if m == "" then iterate
  models = models + 1; path = root"/TestCases/"m; dir = path~left(path~lastpos("/")); t = 0; ok = 0; why = .array~new
  svc = .RulesService~new(.RulesMemoryStore~new, "20260101")
  c = svc~convert(text(path), "m", "1"); d = ""; if c~hasIndex("text") then d = c["text"]; else why~append(c["detail"])
  if d \== "" then do n over c["notSupported"]; why~append(n["what"] n["name"] || ":" n["why"]); end
  if show \== "" & d \== "" then say d
  call SysFileTree dir"*.xml", "f.", "FO"
  do i = 1 to f.0
    x = .RulesXml~parse(text(f.i)); if \x~isA(.RulesXml) then do; say "cannot read" f.i x; iterate; end
    do tc over x~all("testCase")
      facts = .directory~new; do n over tc~all("inputNode"); facts[n~at("name")] = val(n); end
      do r over tc~all("resultNode")
        t = t + 1; want = val(r~one("expected")); if r~at("errorResult") == "true" then want = .nil
        if d == "" then iterate
        a = svc~decide("", "", .RulesSay~json(facts), "", d)
        got = "?" a["status"] a["detail"]
        if a~hasIndex("findings") then do; do p over a["findings"]; w = p["rule"] p["code"] p["message"]; if \why~hasItem(w) then why~append(w); end; iterate; end
        n = r~at("name")
        if a["status"] == "INVALID" then do; got = "INVALID"; do q over a["wrong"]; got = got q["field"] q["why"]; end; end
        else if a["outputs"]~hasIndex(n) then got = show1(a["outputs"][n])
        else do
          g = .directory~new; any = .false; do o over a["outputs"]~allIndexes; if o~pos(n".") = 1 then do; any = .true; if a["outputs"][o]["status"] == "DECIDED" then g[o~substr(n~length + 2)] = a["outputs"][o]["value"]; end; end
          if any then do; if g~items = 0 then got = "null"; else got = .RulesSay~json(columns(g)); end
          else got = "no output" n
        end
        if got == .RulesSay~json(want) then ok = ok + 1
        else do; w = tc~at("id") n "want" .RulesSay~json(want) "got" got; if why~items < 12 then why~append(w); end
      end
    end
  end
  total = total + t; right = right + ok; if ok = t & t > 0 then whole = whole + 1
  say m~substr(m~lastpos("/") + 1) ok "of" t; do w over why; say "     " w; end
end
say "TOTAL" right "of" total "results;" whole "of" models "models complete"
exit
show1: procedure
  use arg o
  if o["status"] == "DECIDED" then return .RulesSay~json(o["value"])
  if o["status"] == "GAP" then return "null"
  return o["status"] o["why"]
/* lists by column to a list of rows, as the kit writes them */
columns: procedure
  use arg g
  l = .false; do k over g~allIndexes; if g[k]~isA(.Array) then l = .true; end
  if \l then return g
  a = .array~new; do k over g~allIndexes; do i = 1 to g[k]~items; if \a~hasIndex(i) then a[i] = .directory~new; a[i][k] = g[k][i]; end; end
  return a
val: procedure
  use arg n
  if n == .nil then return .nil
  v = n~one("value"); if v \== .nil then do
    if v~at("xsi:nil") == "true" then return .nil
    t = v~at("xsi:type"); t = t~substr(t~pos(":") + 1); x = v~text
    if wordpos(t, "decimal double integer float") > 0 then do; if \x~strip~datatype("N") then return x; return .RulesSay~num(x~strip); end
    if t == "boolean" then return .RulesSay~bool(x~strip == "true")
    return x
  end
  l = n~one("list"); if l \== .nil then do; a = .array~new; do i over l~all("item"); a~append(val(i)); end; return a; end
  c = n~all("component"); if c~items > 0 then do; d = .directory~new; do k over c; d[k~at("name")] = val(k); end; return d; end
  return .nil
text: procedure
  parse arg f
  s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close
  return t
::requires "RulesCrypto.cls"
::requires "RulesService.cls"
