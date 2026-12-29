/* fuzz.rex -- damaged declarations, facts and models: every one must be
 *  answered, none may stop the program. rexx tests/fuzz.rex CASES MODEL N
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
parse arg cases model n
s = .stream~new(cases); L = .array~new; do while s~lines > 0 & L~items < 40; L~append(.RulesSay~json(back(.json~new~fromJson(s~lineIn)["endpoint"]))); end
m = .stream~new(model); m~open("read"); xml = m~charIn(1, m~chars); m~close
svc = .RulesService~new(.RulesMemoryStore~new, "2026-12-23"); x = random(1, 9, 20261223); stopped = 0; seen = .directory~new
pieces = .array~of('"', "{", "}", "[", "]", ",", "null", "true", "-1", "1e999", '""', "|", "||", "\", "not(", ")", "..", "if", "0", "<", "&", "NUMBER", "RELATION", "f0", "d", "é", "r0")
do i = 1 to n
  t = L[random(1, L~items)]
  do random(1, 3); t = harm(t); end
  call try "check", t; call try "decide", t
  d = .json~new~fromJson(L[random(1, L~items)]); do random(1, 2); call inside d; end; t = .RulesSay~json(back(d))
  call try "deep", t; call try "deepdecide", t
  call try "facts", harm('{"f0":1,"f1":"A","f2":true}')
  if i // 4 = 0 then do; t = xml; do random(1, 3); t = harm(t); end; call try "dmn", t; end
end
do k over seen~allIndexes~sort; say k seen[k]; end
say "FUZZ" n "rounds, program stopped" stopped "times"
exit stopped > 0
harm: procedure expose pieces
  use arg t
  p = random(1, max(1, t~length)); k = random(1, 4)
  if k = 1 then return t~delStr(p, random(1, 12))
  if k = 2 then return t~insert(pieces[random(1, pieces~items)], p)
  if k = 3 then return t~overlay(pieces[random(1, pieces~items)], p)
  return t~left(p) || t~substr(random(1, max(1, t~length)))
/* damage one value in the tree, or drop or move one */
inside: procedure expose pieces
  use arg v
  do forever
    keys = v~allIndexes; if keys~items = 0 then return
    k = keys[random(1, keys~items)]; w = v[k]
    if w \== .nil then if (w~isA(.Directory) | w~isA(.Array)) & random(1, 12) > 1 then do; v = w; iterate; end
    z = random(1, 8)
    select
      when z = 1 then v~remove(k)
      when z = 2 then v[k] = .nil
      when z = 3 then v[k] = .array~of(w)
      when z = 4 then v[k] = .JsonString~new(pieces[random(1, pieces~items)])
      when w == .nil then v[k] = random(1, 9)
      when w~isA(.String) then v[k] = .JsonString~new(harm(w~string))
      otherwise v[k] = .directory~new
    end
    return
  end
try:
  parse arg what
  use arg what, t
  signal on syntax name broke
  select
    when what == "check" | what == "deep" then r = svc~check(t)
    when what == "decide" | what == "deepdecide" then r = svc~decide("", "", '{"f0":1,"f1":"A","f2":true,"f3":"2026-05-01"}', "", t)
    when what == "facts" then r = svc~decide("", "", t, "", L[1])
    otherwise do; r = svc~convert(t, "m", "1"); if r~hasIndex("text") then r = svc~check(r["text"]); end
  end
  z = .RulesSay~json(r); k = what "answered"; if r~hasIndex("error") then k = what r["error"]; else if r~hasIndex("status") then k = what r["status"]
  if seen~hasIndex(k) then seen[k] = seen[k] + 1; else seen[k] = 1
  return
broke:
  stopped = stopped + 1; c = condition("O")
  if stopped < 6 then do; say "STOPPED" what c~message "at" c~position c~package~name; say "   " t~left(700); do w over c~traceBack; say "     " w; if w~pos("tests") > 0 then leave; end; end
  return
back: procedure
  use arg v
  if v == .nil then return .nil
  if v~isA(.Directory) then do; d = .directory~new; do k over v~allIndexes; d[k] = back(v[k]); end; return d; end
  if v~isA(.Array) then do; a = .array~new; do x over v; a~append(back(x)); end; return a; end
  if v~isA(.JSONBoolean) then return v
  if v~class == .String then if v~datatype("N") then return .RulesSay~num(v)
  return v
::requires "RulesCrypto.cls"
::requires "RulesService.cls"
