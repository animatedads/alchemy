/* RulesGateway.cls -- a client's call and what the decision does with it: pass
 *  it on, redirect it, answer it, refuse it, or ask for what is missing. This
 *  class carries nothing. It says exactly what may be carried and where.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesSay.cls"
::requires "RulesReport.cls"
::requires "RulesQuestions.cls"

::class RulesGateway public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-23"
::constant maxBody 1048576
::constant verbs "GET HEAD POST PUT PATCH DELETE"
/* never to a target and never from one, whatever a list says */
::constant never "connection keep-alive proxy-authenticate proxy-authorization proxy-connection te trailer transfer-encoding upgrade host content-length expect"
::constant sendAlways "accept accept-language content-type idempotency-key if-match if-none-match"
::constant backAlways "content-type content-language content-disposition etag last-modified location retry-after cache-control"

/* ---- the definition: "" or what is wrong with it ---- */
::method problem class
  use strict arg d
  g = d["gateway"]; if \g~isA(.Directory) then return "gateway is an object"
  do k over g~allIndexes; if wordpos(k, "read by do targets showReasons") = 0 then return "gateway has a property that is not known:" k; end
  names = .directory~new; need = .array~new
  if d["parameters"] \== .nil then do p over d["parameters"]; if p~isA(.Directory) then if p["name"] \== .nil then do; names[p["name"]~string] = p; if p["required"] \== .nil then if p["required"]~string == 1 then need~append(p["name"]~string); end; end
  read = g["read"]; if read == .nil then read = .directory~new; if \read~isA(.Directory) then return "gateway read is an object: parameter to where it is in a call"
  do n over read~allIndexes~sort
    if \names~hasIndex(n) then return "gateway reads a parameter that is not there:" n
    if read[n]~isA(.Directory) then do
      do k over read[n]~allIndexes; if wordpos(k, "from ifAbsent") = 0 then return "gateway read" n "has a property that is not known:" k; end
      if read[n]["from"] == .nil then return "gateway read" n "does not say from where"
      if read[n]["ifAbsent"] \== .nil then do; f = names[n]~copy; f~remove("required"); f = .RulesField~new(.RulesQuestion~rawOf(f)); if f~problem == "" then do; r = f~given(.RulesSay~rawList(read[n]["ifAbsent"])); if r[1] \== "OK" then return "gateway read" n "ifAbsent:" r[2]; end; end
    end
    from = self~place(read[n])
    parse value from with kind "." at
    ok = .false
    select
      when from == "method" then ok = .true
      when kind == "path" then ok = at~datatype("W") & at~verify("0123456789") = 0
      when kind == "query" | kind == "body" then ok = at \== ""
      when kind == "header" then ok = self~token(at) & at~lower == at & wordpos(at, "authorization cookie" self~never) = 0
      otherwise nop
    end
    if ok & kind == "path" then ok = at > 0 & at < 100
    if \ok then return "gateway cannot read" n "from" from || ": write path.1, query.name, header.name in small letters, body.name or method"
  end
  do n over need; if \read~hasIndex(n) then return "gateway does not say where the parameter" n "is, and it is required"; end
  outs = .directory~new; first = "permitted"
  if d["returns"] == .nil then outs["permitted"] = .array~of("no", "refer", "yes")
  else do i = 1 to d["returns"]~items; o = d["returns"][i]; if \o~isA(.Directory) then return "returns holds something that is not an object"; if o["name"] == .nil then return "a result has no name"; v = .nil; if o["values"]~isA(.Array) then do; v = .array~new; do y over o["values"]; v~append(self~plain(y)); end; end; else if o["type"] \== .nil then if o["type"]~string~upper == "BOOLEAN" then v = .array~of("true", "false"); outs[o["name"]~string] = .array~of(v); if i = 1 then first = o["name"]~string; end
  if d["returns"] == .nil then outs["permitted"] = .array~of(outs["permitted"])
  by = first; if g["by"] \== .nil then by = g["by"]~string
  if \outs~hasIndex(by) then return "gateway goes by a result that does not come back:" by
  if \g["do"]~isA(.Directory) then return "gateway needs do: a value of" by "to an action"
  targets = g["targets"]; if targets == .nil then targets = .directory~new; if \targets~isA(.Directory) then return "gateway targets is an object"
  do t over targets~allIndexes~sort; why = self~target(t, targets[t], names); if why \== "" then return why; end
  do v over g["do"]~allIndexes~sort
    x = g["do"][v]; if \x~isA(.Directory) then return "gateway do" v "is not an object"
    do k over x~allIndexes; if wordpos(k, "action target status message") = 0 then return "gateway do" v "has a property that is not known:" k; end
    if outs[by][1] \== .nil & v \== "*" then if \outs[by][1]~hasItem(v) then return "gateway do names a value that" by "does not have:" v
    if x["action"] == .nil then return "gateway do" v "has no action"
    a = x["action"]~string; if wordpos(a, "PASS REDIRECT ANSWER REFUSE") = 0 then return "gateway do" v "has an action that is not known:" a "(PASS, REDIRECT, ANSWER or REFUSE)"
    if a == "PASS" | a == "REDIRECT" then do; if x["target"] == .nil then return "gateway do" v "needs a target"; if \targets~hasIndex(x["target"]~string) then return "gateway do" v "names a target that is not there:" x["target"]~string; end
    if x["status"] \== .nil then do; s = x["status"]~string; if a == "REDIRECT" & wordpos(s, "302 303 307") = 0 then return "gateway do" v || ": a redirect is 302, 303 or 307. A permanent one would outlive the rule"; if a == "REFUSE" & wordpos(s, "400 401 403 404 409 410 422 429 451 503") = 0 then return "gateway do" v || ": a refusal cannot have the status" s; if a == "PASS" | a == "ANSWER" then return "gateway do" v || ":" a "has no status of its own"; end
  end
  if \g["do"]~hasIndex("*") then do; if outs[by][1] == .nil then return "gateway do needs * because" by "has no list of values"; do v over outs[by][1]; if \g["do"]~hasIndex(v) then return "gateway has no action for" by "=" v; end; end
  return ""
/* where a parameter is in a call: "query.tag", or from in an object */
::method place class
  use strict arg v
  if v~isA(.Directory) then return v["from"]~string
  return v~string
::method plain class private
  use strict arg v
  if v~isA(.JSONBoolean) then do; if v~value then return "true"; return "false"; end
  return v~string
::method token class
  use strict arg s
  if s == "" | s~length > 100 then return .false
  return s~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+-.^_`|~") = 0

::method target class
  use strict arg t, x, names
  if t == "" | t~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-") > 0 then return "a target has a name of letters, digits, . _ or -"
  if \x~isA(.Directory) then return "target" t "is not an object"
  do k over x~allIndexes; if wordpos(k, "url rest query methods send back credential timeoutSeconds") = 0 then return "target" t "has a property that is not known:" k; end
  if x["url"] == .nil then return "target" t "has no url"
  if x["url"]~isA(.Directory) then do; do s over x["url"]~allIndexes; if wordpos(s, "dev live prod") = 0 then return "target" t "has an address for a stage that is not known:" s; end; list = x["url"]~allItems; end; else list = .array~of(x["url"])
  do u over list; why = self~address(u~string, names); if why \== "" then return "target" t || ":" why; end
  do k over .array~of("send", "back", "methods"); if x[k] == .nil then iterate; if \x[k]~isA(.Array) then return "target" t k "is a list"
    do h over x[k]; if k == "methods" then do; if wordpos(h~string, self~verbs) = 0 then return "target" t "has a method that is not known:" h~string; end; else if \self~token(h~string) | h~string~lower \== h~string | wordpos(h~string, self~never) > 0 then return "target" t k "cannot have the header" h~string; end; end
  if x["timeoutSeconds"] \== .nil then do; n = x["timeoutSeconds"]~string; if \n~datatype("W") then return "target" t "timeoutSeconds is a whole number"; if n < 1 | n > 120 then return "target" t "timeoutSeconds is 1 to 120"; end
  if x["credential"] \== .nil then if \self~token(x["credential"]~string) then return "target" t "credential is the name of one, not the credential itself"
  return ""
/* https://a.name/path?query with {parameter} in the path and the query only */
::method address class
  use strict arg u, names
  if u~left(8) \== "https://" then return "an address begins with https://"
  if u~length > 2000 | u~verify(xrange("21"x, "7E"x)) > 0 then return "an address has a space, a control character or a letter that is not ASCII, or is too long"
  if u~pos("#") > 0 | u~pos("\") > 0 then return "an address cannot have # or \"
  e = u~substr(9)~verify("/?", "M"); if e = 0 then host = u~substr(9); else host = u~substr(9, e - 1)
  if host~pos("{") > 0 then return "a parameter cannot choose the host"
  if host~pos("@") > 0 | host~pos("[") > 0 then return "an address has a host name and no user and no number"
  parse var host h ":" port
  if host~pos(":") > 0 then do; if port == "" | port~verify("0123456789") > 0 then return "the port is not a number"; if port < 1 | port > 65535 then return "the port is 1 to 65535"; end
  if h \== h~lower then return "write the host in small letters"
  if h == "" | h~length > 253 | h~verify("abcdefghijklmnopqrstuvwxyz0123456789.-") > 0 | h~pos("..") > 0 | h~left(1) == "." | h~right(1) == "." then return "not a host name:" h
  if h~pos(".") = 0 then return "a full host name is needed, not" h
  last = h~substr(h~lastPos(".") + 1); if last~left(1)~datatype("W") then return "an address is a name, not a number:" h
  if wordpos(last, "localhost local internal lan home arpa") > 0 then return "not a public host name:" h
  tail = ""; if e > 0 then tail = u~substr(8 + e)
  parse var tail path "?" query
  do s over path~makeArray("/"); if s == ".." | s == "." then return "an address cannot have . or .. in its path"; end
  do forever while tail~pos("{") > 0
    parse var tail . "{" n "}" tail
    if \names~hasIndex(n) then return "an address uses a parameter that is not there:" n
  end
  if tail~pos("}") > 0 then return "an address has a } without {"
  return ""

/* ---- text on its way into an address ---- */
::method encode class
  use strict arg s
  safe = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
  if s~verify(safe) = 0 then return s
  o = .MutableBuffer~new; do i = 1 to s~length; c = s~subchar(i); if safe~pos(c) > 0 then o~append(c); else o~append("%", c~c2x); end
  return o~string
/* percent signs to bytes, or .nil when one is not followed by two digits */
::method decode class
  use strict arg s
  if s~pos("%") = 0 then return s
  o = ""
  do while s \== ""
    p = s~pos("%"); if p = 0 then return o || s
    h = s~substr(p + 1, 2); if h~verify("0123456789ABCDEFabcdef") > 0 then return .nil
    o = o || s~left(p - 1) || h~x2c; s = s~substr(p + 3)
  end
  return o
/* one part of a path: no control characters, no way up, UTF-8, and nothing
   that a second decoding would turn into a way up */
::method part class
  use strict arg s
  if s == "" | s~length > 1000 then return .false
  if s~verify(xrange("00"x, "1F"x) || "7F"x, "M") > 0 | \self~utf8(s) then return .false
  if s~verify("%", "M") > 0 then do; l = s~lower; do h over .array~of("%2e", "%2f", "%5c", "%25", "%00"); if l~pos(h) > 0 then return .false; end; end
  do t over s~translate("/", "\")~makeArray("/"); if t == ".." | t == "." then return .false; end
  return .true
::method utf8 class
  use strict arg s
  i = 1; n = s~length
  do while i <= n
    c = s~subchar(i)~c2d; if c < 128 then do; i = i + 1; iterate; end
    select; when c >= 194 & c <= 223 then k = 1; when c >= 224 & c <= 239 then k = 2; when c >= 240 & c <= 244 then k = 3; otherwise return .false; end
    if i + k > n then return .false
    do j = 1 to k; t = s~subchar(i + j)~c2d; if t < 128 | t > 191 then return .false; if j = 1 then if (c = 224 & t < 160) | (c = 237 & t > 159) | (c = 240 & t < 144) | (c = 244 & t > 143) then return .false; end
    i = i + k + 1
  end
  return .true

/* every value of a header, whatever the case of its name */
::method header class
  use strict arg headers, name
  a = .array~new; if headers \== .nil then do h over headers; if h[1]~string~lower == name then a~append(h[2]~string~strip); end
  return a

/* an answer of our own that says why, for a program (RFC 9457) */
::method trouble class
  use strict arg status, type, why, g, more = .nil
  b_ = .directory~new; if more \== .nil then b_ = more
  b_["type"] = "urn:cornerman:rules:" || type; b_["title"] = type~changeStr("-", " "); b_["status"] = .RulesSay~num(status); b_["detail"] = why
  d = .directory~new; d["action"] = "NONE"; d["target"] = ""; d["packet"] = .nil; d["status"] = status; d["body"] = .RulesSay~json(b_)
  h = .array~of(.array~of("content-type", "application/problem+json"), .array~of("cache-control", "no-store")); if g \== .nil then h~appendAll(g~marks)
  d["headers"] = h; return d

/* ---- one endpoint in one stage ---- */
::attribute there get
::method init
  expose w stage gate there needs
  use strict arg w, stage
  gate = w["record"]["definition"]["gateway"]; there = gate \== .nil
::method marks
  expose w
  e = w["record"]; return .array~of(.array~of("decision-endpoint", w["endpoint"]~name), .array~of("decision-stage", w["stage"]~string), .array~of("decision-release", w["release"]~string), .array~of("decision-digest", e["digest"]))

/* the headers that the definition reads, in small letters */
::method headersRead
  expose gate
  a = .array~new; if gate["read"] == .nil then return a
  do f over gate["read"]~allItems; if f~isA(.Directory) then f = f["from"]; f = f~string; if f~left(7) == "header." then a~append(f~substr(8)~lower); end
  return a

/* the parameters of a call as JSON text, and the client's answers; or an array
   of status, type and why */
::method read
  expose w gate
  use strict arg c, rest
  if wordpos(c["verb"], self~verbs) = 0 then return .array~of(405, "method", "not a method that is carried")
  if c["body"]~length > self~maxBody then return .array~of(413, "too-large", "the body is longer than" self~maxBody "bytes")
  segments = .array~new
  if rest \== .nil then do s over rest~makeArray("/"); t = .RulesGateway~decode(s); if t == .nil then return .array~of(400, "bad-path", "a % in the path is not followed by two digits"); if t \== "" then if \.RulesGateway~part(t) then return .array~of(400, "bad-path", "the path has a part that is not carried"); segments~append(t); end
  if rest \== .nil then if rest == "" | rest~right(1) == "/" then segments~append("")      /* the slash at the end stays */
  do i = 1 to segments~items - 1; if segments[i] == "" then return .array~of(400, "bad-path", "the path has an empty part"); end
  pairs = self~pairs(c["query"]); if pairs == .nil then return .array~of(400, "bad-query", "the query cannot be read")
  read = gate["read"]; if read == .nil then read = .directory~new; body = .nil; p = .directory~new; raw = .directory~new
  do n over read~allIndexes~sort
    from = .RulesGateway~place(read[n]); parse value from with kind "." at; f = w["endpoint"]~fields[n]; v = .nil; many = .array~new; listed = .false; if f \== .nil then listed = f~list & f~type \== "RELATION"
    select
      when from == "method" then v = c["verb"]
      when kind == "path" then if at <= segments~items then if segments[at + 0] \== "" then v = segments[at + 0]
      when kind == "query" then do; k = 0; do q over pairs; if q[1] == at then do; k = k + 1; v = q[2]; many~append(v); end; end; if k > 1 & \listed then return .array~of(400, "ambiguous", "the query has" at "more than once"); end
      when kind == "header" then do; h = .RulesGateway~header(c["headers"], at); if h~items > 1 then return .array~of(400, "ambiguous", "the header" at "comes more than once"); if h~items = 1 then v = h[1]; end
      otherwise do
        if body == .nil then do
          if c["body"]~strip == "" then body = .directory~new
          else do; why = self~twice(c["body"]); if why \== "" then return .array~of(400, "ambiguous", why); body = .RulesSay~read(c["body"]); if body == .nil then return .array~of(400, "bad-body", "the body is not JSON that can be read"); if \body~isA(.Directory) then return .array~of(400, "bad-body", "the body is not a JSON object"); end
        end
        x = body; do k over at~makeArray("."); if x~isA(.Directory) then x = x[k]; else x = .nil; if x == .nil then leave; end
        if x \== .nil then do; p[n] = x; if \x~isA(.Directory) & \x~isA(.Array) then raw[n] = self~asText(x); end; else self~absent(n, read[n], p, raw); iterate
      end
    end
    if v == .nil then do; self~absent(n, read[n], p, raw); iterate; end
    if \.RulesGateway~utf8(v) | v~verify(xrange("00"x, "1F"x), "M") > 0 then return .array~of(400, "bad-parameter", n "holds a character that is not carried")
    if listed then do                                       /* tag=a&tag=b */
      if many~items = 0 then many~append(v); l = .array~new
      do x over many
        if \.RulesGateway~utf8(x) | x~verify(xrange("00"x, "1F"x), "M") > 0 then return .array~of(400, "bad-parameter", n "holds a character that is not carried")
        if f~type == "NUMBER" & self~plainNumber(x) then x = .RulesSay~num(x); else if f~type == "NUMBER" & x~datatype("N") then return .array~of(400, "ambiguous", n "is not a number written plainly"); else if f~type == "BOOLEAN" & (x == "true" | x == "false") then x = .RulesSay~bool(x == "true"); l~append(x)
      end
      p[n] = l; iterate
    end
    raw[n] = v
    select
      when f~type == "NUMBER" then if self~plainNumber(v) then p[n] = .RulesSay~num(v); else if v~datatype("N") then return .array~of(400, "ambiguous", n "is not a number written plainly"); else p[n] = v
      when f~type == "BOOLEAN" then if v == "true" | v == "false" then p[n] = .RulesSay~bool(v == "true"); else p[n] = v
      otherwise p[n] = v
    end
  end
  d = .directory~new; d["parameters"] = .RulesSay~json(p); d["raw"] = raw; d["segments"] = segments; d["pairs"] = pairs; d["answers"] = ""
  h = .RulesGateway~header(c["headers"], "decision-answers"); if h~items > 1 then return .array~of(400, "ambiguous", "Decision-Answers comes more than once"); if h~items = 1 then do; if self~twice(h[1]) \== "" then return .array~of(400, "ambiguous", "Decision-Answers has a name twice"); d["answers"] = h[1]; end
  return d
/* what the endpoint says that absence means; when it says nothing, the
   parameter is not known, and the client is asked when it matters */
::method absent private
  use strict arg n, how, p, raw
  if \how~isA(.Directory) then return
  if how["ifAbsent"] == .nil then return
  p[n] = how["ifAbsent"]; raw[n] = self~asText(how["ifAbsent"])
::method asText private
  use strict arg v
  if v~isA(.JSONBoolean) then do; if v~value then return "true"; return "false"; end
  return v~string
/* 12, -3, 0.5: not 1e3, 007, +5 or a number with blanks, which others may read otherwise */
::method plainNumber private
  use strict arg s
  t = s; if t~left(1) == "-" then t = t~substr(2); parse var t a "." b_
  if a == "" | a~verify("0123456789") > 0 | (a~length > 1 & a~left(1) == "0") | s~length > 34 then return .false
  if t~pos(".") > 0 then if b_ == "" | b_~verify("0123456789") > 0 then return .false
  return .true
::method pairs private
  use strict arg q
  a = .array~new; if q == "" then return a
  if q~length > 16384 then return .nil
  do x over q~makeArray("&"); if x == "" then iterate; parse var x n "=" v; n = .RulesGateway~decode(n~translate(" ", "+")); v = .RulesGateway~decode(v~translate(" ", "+")); if n == .nil | v == .nil then return .nil
    if \.RulesGateway~utf8(n) | \.RulesGateway~utf8(v) | (n || v)~verify(xrange("00"x, "1F"x) || "7F"x, "M") > 0 then return .nil; a~append(.array~of(n, v)); end
  return a
/* "" or the name that one object of the JSON text has twice */
::method twice private
  use strict arg s
  stack = .array~new; i = 1; n = s~length; name = ""
  do while i <= n
    c = s~subchar(i)
    select
      when c == '"' then do
        t = .MutableBuffer~new; i = i + 1
        do while i <= n; e = s~verify('"\', "M", i); if e = 0 then return ""; t~append(s~substr(i, e - i)); if s~subchar(e) == '"' then do; i = e; leave; end
          k = s~substr(e + 1, 1); if k == "u" then do; h = s~substr(e + 2, 4); if h~datatype("X") & h~verify("0123456789ABCDEFabcdef") = 0 then do; if h~x2d < 128 then t~append(h~x2d~d2c); else t~append("\u", h~lower); end; i = e + 6; end; else do; p = "bfnrt"~pos(k); if p > 0 then t~append("080C0A0D09"x~subchar(p)); else t~append(k); i = e + 2; end
        end
        name = t~string
      end
      when c == "{" then stack~append(.set~new)
      when c == "[" then stack~append(.nil)
      when c == "}" | c == "]" then if stack~items > 0 then x = stack~remove(stack~last)
      when c == ":" then if stack~items > 0 then if stack~lastItem \== .nil then do; if stack~lastItem~hasIndex(name) then return "the JSON has the name" .RulesSay~quoted(name~left(min(60, name~length))) "twice in one object"; stack~lastItem~put(name); end
      otherwise nop
    end
    i = i + 1
  end
  return ""

/* what the decision a does with the call c */
::method plan
  expose w stage gate
  use strict arg a, c, rest, read
  more = .directory~new; more["endpoint"] = a["endpoint"]; more["stage"] = a["stage"]; more["release"] = a["release"]
  if wordpos(a["status"], "INVALID CLARIFY QUESTIONS") > 0 then do
    more["needs"] = .array~new; asks = .false
    do x over a["invalid"]; more["needs"]~append(self~need(x["field"], x["why"])); end
    do x over a["missing"]; more["needs"]~append(self~need(x["parameter"], "is needed to decide")); end
    do x over a["open"]; if x["callerMayAnswer"]~value then more["needs"]~append(self~need(x["question"], "is a question that you may answer")); else asks = .true; end
    if more["needs"]~items = 0 then return .RulesGateway~trouble(503, "no-answer", "a question that the rules need could not be answered", self, more)
    d = .RulesGateway~trouble(422, "clarify", "send the call again with what is needed", self, more); d["action"] = "CLARIFY"; return d
  end
  by = gate["by"]; if by == .nil then by = w["endpoint"]~outputs[1]; by = by~string
  if a["status"] \== "DECIDED" | \a["result"]~hasIndex(by) then return .RulesGateway~trouble(503, "no-decision", "the rules gave no decision (" || a["status"]~changeStr("_", " ")~lower || ")", self, more)
  v = a["result"][by]; if v~isA(.JSONBoolean) then do; if v~value then v = "true"; else v = "false"; end; v = v~string; x = gate["do"][v]; if x == .nil then x = gate["do"]["*"]
  if x == .nil then return .RulesGateway~trouble(503, "no-action", "the endpoint has no action for this decision", self, more)
  show = .false; if gate["showReasons"] \== .nil then show = gate["showReasons"]~string == 1
  if show then more["because"] = self~reasons(a)
  act = x["action"]~string; d = .directory~new; d["action"] = act; d["target"] = ""; d["packet"] = .nil; d["headers"] = self~marks~~append(.array~of("cache-control", "no-store"))
  select
    when act == "ANSWER" then do
      more["status"] = a["status"]; more["result"] = a["result"]; d["status"] = 200; d["headers"]~append(.array~of("content-type", "application/json")); d["body"] = .RulesSay~json(more); return d
    end
    when act == "REFUSE" then do
      s = 403; if x["status"] \== .nil then s = x["status"]~string; m = "the rules do not allow this call"; if x["message"] \== .nil then m = x["message"]~string
      d = .RulesGateway~trouble(s, "refused", m, self, more); d["action"] = "REFUSE"; return d
    end
    otherwise nop
  end
  t = x["target"]~string; y = gate["targets"][t]; url = self~build(y, read)
  if url~isA(.Array) then return .RulesGateway~trouble(url[1], url[2], url[3], self, more)
  if act == "REDIRECT" then do
    s = 307; if x["status"] \== .nil then s = x["status"]~string
    d["status"] = s; d["target"] = t; d["headers"]~append(.array~of("location", url)); d["body"] = ""; d["url"] = url; return d
  end
  ok = self~verbs; if y["methods"] \== .nil then ok = y["methods"]~makeString("L", " ")
  if wordpos(c["verb"], ok) = 0 then do; d = .RulesGateway~trouble(405, "method", "this call takes" ok, self, more); d["headers"]~append(.array~of("allow", ok~changeStr(" ", ", "))); return d; end
  k = .directory~new; k["method"] = c["verb"]; k["url"] = url; k["target"] = t; k["body"] = c["body"]; k["credential"] = ""; if y["credential"] \== .nil then k["credential"] = y["credential"]~string
  k["timeoutSeconds"] = 30; if y["timeoutSeconds"] \== .nil then k["timeoutSeconds"] = y["timeoutSeconds"]~string
  k["publicOnly"] = .true; k["followRedirects"] = .false; k["maxBody"] = self~maxBody
  k["headers"] = self~sift(c["headers"], .RulesGateway~sendAlways, y["send"])
  d["status"] = 200; d["target"] = t; d["body"] = ""; d["packet"] = k; d["url"] = url
  return d
::method reasons private
  use strict arg a
  l = .array~new; do b_ over a["because"]; r = .directory~new; do k over .array~of("title", "source", "rule"); if b_[k] \== .nil then r[k] = b_[k]; end; l~append(r); end; return l

/* what is needed, so that a program can put it right */
::method need private
  expose w gate
  use strict arg n, why
  d = .directory~new; d["name"] = n; d["why"] = why; f = w["endpoint"]~fields[n]
  if f \== .nil then d["schema"] = .RulesReport~schema(f)
  if w["questions"]~hasIndex(n) then do; d["kind"] = "question"; d["ask"] = w["questions"][n]~ask; d["in"] = "header.decision-answers"; end
  else do; d["kind"] = "parameter"; d["in"] = ""; if gate["read"] \== .nil then if gate["read"][n] \== .nil then d["in"] = .RulesGateway~place(gate["read"][n]); end
  return d

/* the address of a target for this call, or an array of status, type and why */
::method build private
  expose stage
  use strict arg y, read
  u = y["url"]; if u~isA(.Directory) then do; if \u~hasIndex(stage) then return .array~of(503, "no-target", "the target has no address in" stage); u = u[stage]; end
  u = u~string; e = u~substr(9)~verify("/?", "M"); if e = 0 then do; base = u; tail = ""; end; else do; base = u~left(7 + e); tail = u~substr(8 + e); end
  parse var tail path "?" query; path = self~fill(path, read["raw"], .true); if path~isA(.Array) then return path
  names = .set~new; do q over query~makeArray("&"); parse var q n "="; if n \== "" then names~put(.RulesGateway~decode(n)); end
  query = self~fill(query, read["raw"], .false); if query~isA(.Array) then return query
  if self~yes(y, "rest") then do s over read["segments"]; if path~right(1) \== "/" then path = path || "/"; path = path || .RulesGateway~encode(s); end
  if self~yes(y, "query") then do q over read["pairs"]
    if names~hasIndex(q[1]) then return .array~of(400, "ambiguous", "the query has a name that the target's own address sets")
    if query \== "" then query = query || "&"; query = query || .RulesGateway~encode(q[1]) || "=" || .RulesGateway~encode(q[2])
  end
  if path == "" then path = "/"
  if query \== "" then query = "?" || query
  return base || path || query
/* the address of a target for a process: the values of its places, no rest and no query */
::method addressOf class
  use strict arg target, stage, values
  w = .directory~new; w["record"] = .directory~new; w["record"]["definition"] = .directory~new; w["record"]["definition"]["gateway"] = .directory~new
  return .RulesGateway~new(w, stage)~build_(target, values)
::method build_
  use strict arg target, values
  r = .directory~new; r["raw"] = .directory~new; do n over values~allIndexes; r["raw"][n] = self~asText(values[n]); end; r["segments"] = .array~new; r["pairs"] = .array~new
  return self~build(target, r)
::method yes private
  use strict arg d, k
  if d[k] == .nil then return .false
  return d[k]~string == 1
::method fill private
  use strict arg s, raw, path
  o = ""
  do while s~pos("{") > 0
    parse var s a "{" n "}" s; if \raw~hasIndex(n) then return .array~of(422, "clarify", "the target needs" n || ", and the call does not have it")
    if path then if \.RulesGateway~part(raw[n]) then return .array~of(400, "bad-path", n "cannot be part of a path")
    o = o || a || .RulesGateway~encode(raw[n])
  end
  return o || s
/* the headers that go on: those always allowed and those on the list */
::method sift private
  use strict arg headers, always, list
  ok = always; if list \== .nil then ok = ok list~makeString("L", " "); drop = .RulesGateway~never
  /* a header that Connection names is for one hop only */
  do v over .RulesGateway~header(headers, "connection"); drop = drop v~lower~translate(" ", ","); end
  o = .array~new; if headers \== .nil then do h over headers; n = h[1]~string~lower; if wordpos(n, ok) = 0 | wordpos(n, drop) > 0 then iterate; v = h[2]~string; if v~verify("000A0D"x, "M") > 0 then iterate; o~append(.array~of(n, v~strip)); end
  return o

/* what came back from the target. r: status, headers and body; or failed
   (TIMEOUT, CONNECT, ...) and sent: may the target have acted? .nil: not known */
::method back
  expose gate
  use strict arg r, p, c
  more = .directory~new; more["target"] = p["target"]
  bad = r == .nil; if \bad then bad = r["failed"] \== .nil | r["status"] == .nil; if \bad then bad = \r["status"]~string~datatype("W"); if \bad then bad = r["status"]~string < 200 | r["status"]~string > 599
  if bad then do
    sent = .true; what = "UNKNOWN"; if r \== .nil then do; if r["sent"] \== .nil then sent = r["sent"]~string == 1; if r["failed"] \== .nil then what = r["failed"]~string; end
    more["mayHaveActed"] = .RulesSay~bool(sent); why = "the target gave no answer that can be used"; if sent then why = why || ". It may have acted: look before you send the call again"; else why = why || ". The call did not reach it"
    s = 502; if what == "TIMEOUT" then s = 504; return .RulesGateway~trouble(s, "target-failed", why, self, more)
  end
  if r["body"] \== .nil then if r["body"]~string~length > self~maxBody then do; more["mayHaveActed"] = .RulesSay~bool(.true); return .RulesGateway~trouble(502, "target-too-large", "the answer of the target is longer than" self~maxBody "bytes. It may have acted", self, more); end
  y = gate["targets"][p["target"]]; d = .directory~new; d["status"] = r["status"]~string; d["packet"] = .nil
  d["headers"] = self~sift(r["headers"], .RulesGateway~backAlways, y["back"])~~appendAll(self~marks); d["body"] = ""; if r["body"] \== .nil & c["verb"] \== "HEAD" then d["body"] = r["body"]~string
  return d

/* a try: what would be done, without the host of a target */
::method shown
  use strict arg p
  d = .directory~new; d["action"] = p["action"]; d["status"] = .RulesSay~num(p["status"]); d["target"] = p["target"]; d["body"] = ""; if p["body"] \== "" then d["body"] = .RulesSay~read(p["body"])
  if p["url"] \== .nil then do; u = p["url"]~substr(9); e = u~verify("/?", "M"); if e = 0 then d["path"] = "/"; else d["path"] = u~substr(e); end
  d["headers"] = .array~new; do h over p["headers"]; if h[1] \== "location" then d["headers"]~append(h[1] || ":" h[2]); end
  if p["packet"] \== .nil then do; d["wouldCarry"] = .directory~new; d["wouldCarry"]["method"] = p["packet"]["method"]; d["wouldCarry"]["headers"] = .array~new; do h over p["packet"]["headers"]; d["wouldCarry"]["headers"]~append(h[1]); end; d["wouldCarry"]["bodyBytes"] = .RulesSay~num(p["packet"]["body"]~length); d~remove("status"); end
  return d
