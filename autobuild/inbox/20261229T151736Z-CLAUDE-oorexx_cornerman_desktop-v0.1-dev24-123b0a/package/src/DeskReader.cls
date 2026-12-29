/* DeskReader.cls -- Cornerman desktop: reading Cornerman's answers without trusting their shape, and making the arguments of
 * a call. DeskDecisions, DeskRules and DeskReady stand on it, so that each of these is written once.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026 (taken out of DeskDecisions.cls). */
::requires "json.cls"
::class DeskReader public
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-29"
::method args private unguarded        -- every argument goes as text, as the tools take it
  d = .directory~new
  do i = 1 to arg() by 2; d[arg(i)] = .JsonString~new(arg(i + 1)); end
  return d
::method list private unguarded
  use strict arg d, k
  if \d~isA(.directory) then return .array~new
  v = d[k]
  if v == .nil then return .array~new
  if v~isA(.array) then return v
  return .array~of(v)
::method rows private unguarded        -- those of a list that have fields: what is something else is passed over
  use strict arg d, k
  out = .array~new; do x over self~list(d, k); if x~isA(.directory) then out~append(x); end
  return out
::method first private unguarded
  use strict arg d, keys
  if \d~isA(.directory) then return d~string
  do k over keys~makeArray(" "); if d[k] \== .nil then if d[k]~string~strip \== "" then return d[k]~string~strip; end
  return ""
::method shown private unguarded
  use strict arg v
  if v~isA(.JSONBoolean) then if v~value then return "yes"; else return "no"
  if v~isA(.directory) | v~isA(.array) then return .JSON~new~toJSON(v)~changeStr("0a"x, "")
  return v~string
::method yes private unguarded
  use strict arg d, key
  if d[key] == .nil then return .false
  if d[key]~isA(.JSONBoolean) then return d[key]~value
  return d[key]~string == "1"
::method text private unguarded
  use strict arg d
  return .JSON~new~toJSON(d)~changeStr("0a"x, "")~changeStr("0d"x, "")
::method same private unguarded
  use strict arg a, b
  if a == .nil then a = .directory~new
  if a~items \= b~items then return .false
  do i over b~allIndexes; if a[i] == .nil then return .false; if self~shown(a[i]) \== self~shown(b[i]) then return .false; end
  return .true
::method copyOf private unguarded      -- a part of an answer that may be changed without changing the answer
  use strict arg d
  return .JSON~new~fromJSON(.JSON~new~toJSON(d))
::method counted private unguarded     -- 1 hole, 2 holes
  use strict arg n, one, more
  if n = 1 then return "1" one
  return n more
::method isYes private unguarded       -- what a person types for yes
  use strict arg v
  return wordPos(v~lower, "yes true y") > 0
::method isNo private unguarded
  use strict arg v
  return wordPos(v~lower, "no false n") > 0
/* "amount in (50..500]" as a person says it: "amount above 50, up to 500" */
::method ranges private unguarded
  use strict arg t
  out = ""
  do forever
    p = t~pos(" in ("); q = t~pos(" in ["); if p = 0 | (q > 0 & q < p) then p = q
    if p = 0 then return out || t
    e1 = t~pos(")", p + 5); e2 = t~pos("]", p + 5); e = e1; if e = 0 | (e2 > 0 & e2 < e) then e = e2
    if e = 0 then return out || t
    part = t~substr(p + 5, e - p - 5); open = t~substr(p + 4, 1); shut = t~substr(e, 1)
    if part~pos("..") = 0 | part~pos(",") > 0 then do; out = out || t~left(e); t = t~substr(e + 1); iterate; end
    parse var part a ".." b
    a = a~strip; b = b~strip; w = ""
    if a \== "" & a~pos("INF") = 0 then if open == "[" then w = "from" a; else w = "above" a
    if b \== "" & b~pos("INF") = 0 then do; if w \== "" then w = w || ","; if shut == "]" then w = strip(w "up to" b); else w = strip(w "below" b); end
    out = out || t~left(p - 1) w; t = t~substr(e + 1)
  end
/* the parts of a form in the message box: "name: value" on lines of their own; a line without a name goes on with the one before */
::method fields private unguarded
  use strict arg text, names
  d = .directory~new; now = ""
  do l over text~changeStr("0d"x, "")~makeArray("0a"x)
    parse var l n ":" v
    k = ""; if l~pos(":") > 0 then do w over names~makeArray(" "); if w~caselessEquals(n~strip) then k = w; end
    if k \== "" then do
      now = k; if d[k] == .nil then d[k] = .array~new
      d[k]~append(v~strip)
    end
    else if l~strip \== "" then do
      if now == "" then raise syntax 93.900 array("`" || l~strip~left(60)~strip || "` has no name before it. Write each line as `name: value`.")
      d[now][d[now]~items] = strip(d[now]~lastItem l~strip)
    end
  end
  return d
::method given private unguarded       -- the first value of a field, or ""
  use strict arg d, k
  if d[k] == .nil then return ""
  return d[k][1]
