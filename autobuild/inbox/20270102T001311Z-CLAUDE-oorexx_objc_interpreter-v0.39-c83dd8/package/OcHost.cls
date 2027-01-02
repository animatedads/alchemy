/* OcHost.cls -- other programs, for a host that wants a program to have them:  e~programs = .OcHostPrograms~new~standard
 *  Nothing here starts anything on the machine. standard gives small ones written in ooRexx, which see only the files of
 *  the run; add(path, what) gives one more. what is a text (its output), an array (status, output, errors) or an object
 *  with run(job). job holds path, arguments (array), environment (string table), directory, input and files (path -> text,
 *  a copy). run answers .nil or a directory: status, signal, seconds, output, error, files (what it wrote: text, or .nil
 *  for a file it removed). Whoever lets a customer's program start real ones writes such an object himself, and decides there.
 *  Architecture: Tom Dyer (the host decides before the run).  Code: Claude (Opus 5.6), 2026-12-30. */
::options digits 30
::class OcHostPrograms public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-30"
::constant names "echo true false cat sort uniq wc head tail grep tr env pwd sleep basename dirname sh"
::constant nl "0a"x
::method init unguarded
  expose table
  table = .directory~new
::method add unguarded
  expose table
  use strict arg path, what
  table[path] = what
::method standard unguarded
  do n over self~names~makeArray(" "); self~add("/bin/" || n, self); self~add("/usr/bin/" || n, self); end; self~add("/bin/bash", self); self~add("/bin/zsh", self)
::method has unguarded
  expose table
  use strict arg path
  return table~hasIndex(path)
::method run unguarded
  expose table
  use strict arg job
  what = table[job["path"]]; if what == .nil then return .nil; if what == self then what = self~small(job); else if \what~isA(.string) & \what~isA(.array) then return what~run(job)      /* every object has a method run, a private one */
  if what~isA(.string) then what = .array~of(0, what, ""); d = .directory~new; d["status"] = what[1]; d["output"] = what[2]; d["error"] = what[3]; if what~hasIndex(4) then d["seconds"] = what[4]; if what~hasIndex(5) then d["files"] = what[5]
  if d["error"] == .nil then d["error"] = ""; if d["output"] == .nil then d["output"] = ""; return d

/* ---- the small ones ---- */
::method small private unguarded
  use strict arg job
  n = job["path"]~substr(job["path"]~lastPos("/") + 1); if n == "bash" | n == "zsh" then n = "sh"
  return self~sendWith("p_" || n, .array~of(job, job["arguments"], job["input"]))
::method flags private unguarded                           /* the letters after -, and the rest */
  use strict arg args, more = ""
  f = ""; rest = .array~new; i = 0; v = .directory~new
  do while i < args~items
    i = i + 1; a = args[i]; if a == "--" then do; do i = i + 1 to args~items; rest~append(args[i]); end; leave; end
    if a~left(1) \== "-" | a == "-" | rest~items > 0 then do; rest~append(a); iterate; end
    do k = 2 to a~length; c = a~subchar(k); if more~pos(c) > 0 then do; if k < a~length then v[c] = a~substr(k + 1); else do; i = i + 1; v[c] = args[i]; end; leave; end; f = f || c; end
  end
  return .array~of(f, rest, v)
::method texts private unguarded                           /* the files named, or the input; or [.nil, what is wrong] */
  use strict arg job, who, names
  if names~items = 0 then return .array~of(job["input"]); r = .array~new
  do n over names; if n == "-" then do; r~append(job["input"]); iterate; end; p = n; if p~left(1) \== "/" then if \job["files"]~hasIndex(p) then p = job["directory"] || "/" || n; t = job["files"][p]; if \t~isA(.string) then return .array~of(.nil, who || ":" n || ": No such file or directory" || self~nl); r~append(t); end; return r
::method lines private unguarded
  use strict arg t
  if t == "" then return .array~new; if t~right(1) == self~nl then t = t~left(t~length - 1); return t~makeArray(self~nl)
::method joined private unguarded
  use strict arg l
  if l~items = 0 then return ""; return l~toString("L", self~nl) || self~nl
::method lack private unguarded
  use strict arg n, what
  return .array~of(2, "", n || ":" what "is not known to the small" n "of this host" || self~nl)
::method p_echo unguarded
  use strict arg job, args, input
  e = self~nl; if args~items > 0 then if args[1] == "-n" then do; e = ""; args = args~section(2); end; return .array~of(0, args~toString("L", " ") || e, "")
::method p_true unguarded
  use strict arg job, args, input
  return .array~of(0, "", "")
::method p_false unguarded
  use strict arg job, args, input
  return .array~of(1, "", "")
::method p_cat unguarded
  use strict arg job, args, input
  f = self~flags(args); if f[1] \== "" & f[1] \== "u" then return self~lack("cat", "-" || f[1]); out = ""; err = ""; do n over f[2]; t = self~texts(job, "cat", .array~of(n)); if t[1] == .nil then err = err || t[2]; else out = out || t[1]; end; if f[2]~items = 0 then out = input; return .array~of((err \== "") + 0, out, err)
::method p_sort unguarded
  use strict arg job, args, input
  f = self~flags(args); if f[1]~verify("rnu") > 0 then return self~lack("sort", "-" || f[1]); t = self~texts(job, "sort", f[2]); if t[1] == .nil then return .array~of(2, "", t[2]); l = .array~new; do x over t; l~appendAll(self~lines(x)); end
  if f[1]~pos("n") > 0 then l = l~stableSortWith(.OcByNumber~new); else l = l~stableSort
  if f[1]~pos("u") > 0 then do; r = .array~new; do x over l; if r~items > 0 then if r~lastItem == x then iterate; r~append(x); end; l = r; end
  if f[1]~pos("r") > 0 then do; r = .array~new; do i = l~items to 1 by -1; r~append(l[i]); end; l = r; end; return .array~of(0, self~joined(l), "")
::method p_uniq unguarded
  use strict arg job, args, input
  f = self~flags(args); if f[1]~verify("c") > 0 then return self~lack("uniq", "-" || f[1]); t = self~texts(job, "uniq", f[2]); if t[1] == .nil then return .array~of(1, "", t[2]); r = .array~new; n = .array~new
  do x over self~lines(t[1]); if r~items > 0 then if r~lastItem == x then do; n[n~items] = n~lastItem + 1; iterate; end; r~append(x); n~append(1); end; if f[1] \== "" then do i = 1 to r~items; r[i] = n[i]~right(4) r[i]; end; return .array~of(0, self~joined(r), "")
::method p_wc unguarded
  use strict arg job, args, input
  f = self~flags(args); k = f[1]; if k~verify("lwc") > 0 then return self~lack("wc", "-" || k); if k == "" then k = "lwc"; t = self~texts(job, "wc", f[2]); if t[1] == .nil then return .array~of(1, "", t[2]); r = .array~new
  do i = 1 to t~items; x = t[i]; s = ""; if k~pos("l") > 0 then s = s || x~countStr(self~nl)~right(8); if k~pos("w") > 0 then s = s || x~translate("   ", "0a0d09"x)~words~right(8); if k~pos("c") > 0 then s = s || x~length~right(8); if f[2]~items > 0 then s = s f[2][i]; r~append(s); end; return .array~of(0, self~joined(r), "")
::method p_head unguarded
  use strict arg job, args, input
  return self~part(job, "head", args)
::method p_tail unguarded
  use strict arg job, args, input
  return self~part(job, "tail", args)
::method part private unguarded
  use strict arg job, who, args
  if args~items > 0 then if args[1]~left(1) == "-" & args[1]~substr(2)~datatype("W") then do; args = args~copy; args[1] = "-n" || args[1]~substr(2); end
  f = self~flags(args, "nc"); if f[1] \== "" then return self~lack(who, "-" || f[1]); t = self~texts(job, who, f[2]); if t[1] == .nil then return .array~of(1, "", t[2]); v = f[3]
  if v["c"] \== .nil then do; if who == "head" then return .array~of(0, t[1]~left(min(v["c"], t[1]~length)), ""); return .array~of(0, t[1]~right(min(v["c"], t[1]~length)), ""); end
  n = 10; if v["n"] \== .nil then n = v["n"]; l = self~lines(t[1]); if who == "head" then l = l~section(1, min(n, l~items)); else l = l~section(max(1, l~items - n + 1)); return .array~of(0, self~joined(l), "")
::method p_grep unguarded                                  /* plain words only */
  use strict arg job, args, input
  f = self~flags(args); k = f[1]; if k~verify("vicFnq") > 0 then return self~lack("grep", "-" || k); if f[2]~items = 0 then return self~lack("grep", "no pattern"); w = f[2][1]; if k~pos("F") = 0 & w~verify(".[]*^$\", "M") > 0 then return self~lack("grep", "a pattern with" w)
  t = self~texts(job, "grep", f[2]~section(2)); if t[1] == .nil then return .array~of(2, "", t[2]); r = .array~new; i = 0
  do x over self~lines(t[1]); i = i + 1; if k~pos("i") > 0 then hit = x~caselessPos(w) > 0; else hit = x~pos(w) > 0; if hit = (k~pos("v") > 0) then iterate; if k~pos("n") > 0 then x = i || ":" || x; r~append(x); end
  s = (r~items = 0) + 0; if k~pos("q") > 0 then return .array~of(s, "", ""); if k~pos("c") > 0 then return .array~of(s, r~items || self~nl, ""); return .array~of(s, self~joined(r), "")
::method spread private unguarded                          /* a-z written out */
  use strict arg s
  s = s~changeStr("\n", self~nl)~changeStr("\t", "09"x); r = ""; i = 1; do while i <= s~length; c = s~subchar(i); if i + 2 <= s~length & s~subchar(i + 1) == "-" then do; r = r || xrange(c, s~subchar(i + 2)); i = i + 3; iterate; end; r = r || c; i = i + 1; end; return r
::method p_tr unguarded
  use strict arg job, args, input
  f = self~flags(args); a = f[2]; if f[1] == "d" & a~items = 1 then do; do c over self~spread(a[1])~makeArray(""); input = input~changeStr(c, ""); end; return .array~of(0, input, ""); end
  if f[1] \== "" | a~items \= 2 | a~toString~pos("[:") > 0 then return self~lack("tr", args~toString("L", " ")); x = self~spread(a[1]); y = self~spread(a[2]); return .array~of(0, input~translate(y~left(x~length, y~right(1)), x), "")
::method p_env unguarded
  use strict arg job, args, input
  if args~items > 0 then return self~lack("env", args[1]); r = .array~new; do k over job["environment"]~allIndexes~sort; r~append(k || "=" || job["environment"][k]); end; return .array~of(0, self~joined(r), "")
::method p_pwd unguarded
  use strict arg job, args, input
  return .array~of(0, job["directory"] || self~nl, "")
::method p_sleep unguarded
  use strict arg job, args, input
  if args~items = 0 then return self~lack("sleep", "no time"); if \args[1]~datatype("N") then return self~lack("sleep", args[1]); return .array~of(0, "", "", args[1])
::method p_basename unguarded
  use strict arg job, args, input
  if args~items = 0 then return self~lack("basename", "no path"); s = args[1]~strip("T", "/"); s = s~substr(s~lastPos("/") + 1); if args~items > 1 then if s~right(args[2]~length) == args[2] & s \== args[2] then s = s~left(s~length - args[2]~length); return .array~of(0, s || self~nl, "")
::method p_dirname unguarded
  use strict arg job, args, input
  if args~items = 0 then return self~lack("dirname", "no path"); s = args[1]~strip("T", "/"); p = s~lastPos("/"); if p = 0 then s = "."; else if p = 1 then s = "/"; else s = s~left(p - 1); return .array~of(0, s || self~nl, "")

/* ---- a little shell: words, quotes, $NAME, $?, ; && || | < > >> 2>&1 exit cd ---- */
::method p_sh unguarded
  use strict arg job, args, input
  f = self~flags(args, "c"); line = f[3]["c"]
  if line == .nil then do; if f[2]~items > 0 then do; t = self~texts(job, "sh", f[2]~section(1, 1)); if t[1] == .nil then return .array~of(127, "", t[2]); line = t[1]; end; else do; line = input; input = ""; end; end
  s = .directory~new; s["env"] = .stringTable~new; do k over job["environment"]~allIndexes; s["env"][k] = job["environment"][k]; end; s["dir"] = job["directory"]; s["files"] = job["files"]; s["wrote"] = .directory~new; s["?"] = 0; s["out"] = ""; s["err"] = ""; s["seconds"] = 0; s["end"] = .false
  w = self~shWords(line); if \w~isA(.array) then return .array~of(2, "", "sh:" w || self~nl)
  skip = .false; one = .array~new; w~append(.array~of("op", ";"))
  do x over w
    if x[1] \== "op" | wordpos(x[2], "; && ||") = 0 then do; one~append(x); iterate; end
    if \skip & one~items > 0 then do; self~shPipe(s, one, input); input = ""; if s["end"] then leave; end; one = .array~new
    skip = x[2] == "&&" & s["?"] \= 0 | x[2] == "||" & s["?"] = 0
  end
  return .array~of(s["?"], s["out"], s["err"], max(0.01, s["seconds"]), s["wrote"])
::method shWords private unguarded                         /* [word, its pieces: quoted or not], [op, sign] */
  use strict arg line
  r = .array~new; i = 1; n = line~length; word = .nil
  do while i <= n
    c = line~subchar(i); c2 = line~substr(i, 2)
    select
      when c == " " | c == "09"x then do; if word \== .nil then r~append(.array~of("w", word)); word = .nil; i = i + 1; end
      when c == self~nl then do; if word \== .nil then r~append(.array~of("w", word)); word = .nil; r~append(.array~of("op", ";")); i = i + 1; end
      when c == "#" & word == .nil then do; i = line~pos(self~nl, i); if i = 0 then i = n + 1; end
      when line~substr(i, 4) == "2>&1" & word == .nil then do; r~append(.array~of("op", "2>&1")); i = i + 4; end
      when c2 == "&&" | c2 == "||" | c2 == ">>" then do; if word \== .nil then r~append(.array~of("w", word)); word = .nil; r~append(.array~of("op", c2)); i = i + 2; end
      when ";|<>"~pos(c) > 0 then do; if word \== .nil then r~append(.array~of("w", word)); word = .nil; r~append(.array~of("op", c)); i = i + 1; end
      when c2 == "$?" | (c2 == "${" & line~pos("}", i) > 0) then do; q = i + 1; if c2 == "${" then q = line~pos("}", i); if word == .nil then word = .array~new; word~append(.array~of("", line~substr(i, q - i + 1))); i = q + 1; end
      when "&`(){}*?["~pos(c) > 0 | c2 == "$(" then return "'" || c || "' is not known to the small shell of this host"
      when c == "'" then do; q = line~pos("'", i + 1); if q = 0 then return "a quote is not closed"; if word == .nil then word = .array~new; word~append(.array~of("'", line~substr(i + 1, q - i - 1))); i = q + 1; end
      when c == '"' then do; t = ""; i = i + 1; do while i <= n & line~substr(i, 1) \== '"'; if line~subchar(i) == "\" & '"\$`'~pos(line~substr(i + 1, 1)) > 0 then do; if t \== "" then do; if word == .nil then word = .array~new; word~append(.array~of('"', t)); t = ""; end; if word == .nil then word = .array~new; word~append(.array~of("'", line~subchar(i + 1))); i = i + 2; iterate; end; t = t || line~subchar(i); i = i + 1; end; if i > n then return "a quote is not closed"; if t~pos("$(") + t~pos("`") > 0 then return "a command inside another is not known to the small shell of this host"; if word == .nil then word = .array~new; word~append(.array~of('"', t)); i = i + 1; end
      when c == "\" then do; if word == .nil then word = .array~new; word~append(.array~of("'", line~substr(i + 1, 1))); i = i + 2; end
      otherwise do; q = line~verify(" ;|<>&`(){}*?['\$" || '"' || "09"x || self~nl, "M", i + 1); if q = 0 then q = n + 1; if word == .nil then word = .array~new; word~append(.array~of("", line~substr(i, q - i))); i = q; end
    end
  end
  if word \== .nil then r~append(.array~of("w", word)); return r
::method shText private unguarded                          /* a word with its variables in it; .nil: nothing is left of it */
  use strict arg s, word
  r = ""; some = .false
  do p over word
    if p[1] \== "" then some = .true; t = p[2]; if p[1] == "'" then do; r = r || t; iterate; end
    do forever
      k = t~pos("$"); if k = 0 | k = t~length then leave; r = r || t~left(k - 1); t = t~substr(k + 1); if t~left(1) == "?" then do; r = r || s["?"]; t = t~substr(2); iterate; end
      if t~left(1) == "{" then do; parse var t "{" v "}" t; end; else do; q = t~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789"); if q = 0 then q = t~length + 1; v = t~left(q - 1); t = t~substr(q); if v == "" then do; r = r || "$"; iterate; end; end
      x = s["env"][v]; if x \== .nil then r = r || x
    end
    r = r || t
  end
  if r == "" & \some then return .nil; return r
::method shPipe private unguarded
  use strict arg s, words, input
  one = .array~new; all = .array~new; do x over words; if x[1] == "op" & x[2] == "|" then do; all~append(one); one = .array~new; end; else one~append(x); end; all~append(one)
  do i = 1 to all~items; r = self~shOne(s, all[i], input); if r == .nil then return; input = r; end; s["out"] = s["out"] || input
::method place private unguarded
  use strict arg s, p
  if p~left(1) == "/" then return p; return s["dir"] || "/" || p
::method shOne private unguarded                           /* one command: its output, for the next */
  use strict arg s, words, input
  a = .array~new; to = .nil; both = .false; i = 0
  do while i < words~items
    i = i + 1; x = words[i]; if x[1] == "w" then do; t = self~shText(s, x[2]); if t \== .nil then a~append(t); iterate; end
    if x[2] == "2>&1" then do; both = .true; iterate; end; i = i + 1; if i > words~items then do; s["?"] = 2; s["err"] = s["err"] || "sh: a file name is missing" || self~nl; return ""; end; t = self~shText(s, words[i][2]); p = self~place(s, t)
    if x[2] == "<" then do; if \s["files"][p]~isA(.string) then do; s["?"] = 1; s["err"] = s["err"] || "sh:" t || ": No such file or directory" || self~nl; return ""; end; input = s["files"][p]; end; else to = .array~of(p, x[2] == ">>")
  end
  s["?"] = 0; if a~items = 0 then return ""; n = a[1]; q = n~pos("=")
  if q > 1 & n~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789", "N") = q & a~items = 1 then do; s["env"][n~left(q - 1)] = n~substr(q + 1); return ""; end
  if n == "export" then do; do x over a~section(2); parse var x k "=" v; s["env"][k] = v; end; return ""; end
  if n == "exit" then do; s["end"] = .true; if a~items > 1 then s["?"] = a[2] // 256; return ""; end
  if n == "cd" then do; if a~items > 1 then s["dir"] = self~place(s, a[2]); return ""; end; if n == ":" then return ""
  path = ""; if n~pos("/") > 0 then path = n; else do d over .array~of("/usr/bin/", "/bin/"); if self~has(d || n) then do; path = d || n; leave; end; end
  if path \== "" then if \self~has(path) then path = ""; if path == "" then do; s["?"] = 127; s["err"] = s["err"] || "sh:" n || ": command not found" || self~nl; return ""; end
  j = .directory~new; j["path"] = path; j["arguments"] = a~section(2); j["environment"] = s["env"]; j["directory"] = s["dir"]; j["input"] = input; j["files"] = s["files"]
  r = self~run(j); s["?"] = r["status"]; if r["seconds"] \== .nil then s["seconds"] = s["seconds"] + r["seconds"]; if r["files"] \== .nil then do k over r["files"]~allIndexes; s["wrote"][k] = r["files"][k]; s["files"][k] = r["files"][k]; end
  out = r["output"]; if both then out = out || r["error"]; else s["err"] = s["err"] || r["error"]; if to == .nil then return out
  t = ""; if to[2] then if s["files"][to[1]]~isA(.string) then t = s["files"][to[1]]; s["files"][to[1]] = t || out; s["wrote"][to[1]] = t || out; return ""
::class OcByNumber
::method compare
  use strict arg a, b
  x = a~word(1); y = b~word(1); if \x~datatype("N") then x = 0; if \y~datatype("N") then y = 0; if x \= y then return sign(x - y); return a~compareTo(b)

/* ---- a web of the host's:  e~web = .OcHostWeb~new~~add("http://shop.example/price", "2.35") ----
 *  add(address, what): what is a text, an array (status, headers, body, seconds), or an object with answer(request).
 *  An address that ends with * stands for all that begin so. A header is an array (name, value). fails(address, code) gives
 *  an error of NSURLErrorDomain. answer(request) is what the interpreter calls: request has method, url, scheme, host, port,
 *  path, query, headers (string table, names in small letters) and body; the answer is .nil (no such server) or a directory
 *  with status, headers, body (a text, or an array of its pieces), seconds, error. Nothing here reaches a network. */
::class OcHostWeb public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-30"
::method init unguarded
  expose table
  table = .directory~new
::method add unguarded
  expose table
  use strict arg address, what
  table[address] = what
::method fails unguarded
  expose table
  use strict arg address, code
  d = .directory~new; d["error"] = code; table[address] = d
::method answer unguarded
  expose table
  use strict arg request
  url = request["url"]; what = table[url]; if what == .nil & url~pos("?") > 0 then what = table[url~left(url~pos("?") - 1)]
  if what == .nil then do; best = -1; known = .false; do a over table~allIndexes; if a~right(1) == "*" then if url~startsWith(a~left(a~length - 1)) & a~length > best then do; best = a~length; what = table[a]; end; if a~caselessPos("//" || request["host"]) > 0 then known = .true; end
    if what == .nil then do; if \known then return .nil; what = .array~of(404, .array~of(.array~of("Content-Type", "text/plain")), "not found"); end; end
  if what~isA(.directory) then return what
  if what~isA(.string) then what = .array~of(200, .array~of(.array~of("Content-Type", "text/plain; charset=utf-8")), what); else if \what~isA(.array) then return what~answer(request)
  d = .directory~new; d["status"] = what[1]; h = .array~new; if what~hasIndex(2) then h~appendAll(what[2]); b = ""; if what~hasIndex(3) then b = what[3]; n = 0; if b~isA(.string) then n = b~length; else do x over b; n = n + x~length; end
  has = .false; do x over h; if x[1]~caselessEquals("Content-Length") then has = .true; end; if \has then h~append(.array~of("Content-Length", n)); if request["method"] == "HEAD" then b = ""; d["headers"] = h; d["body"] = b; if what~hasIndex(4) then d["seconds"] = what[4]; return d
/* a folder of the machine as a web: the first part of a path is the server, and a file in it is what the address answers */
::class OcHostFolder public
::method init unguarded
  expose folder
  use strict arg folder
::method answer unguarded
  expose folder
  use strict arg request
  p = folder || "/" || request["host"]; if request["port"] \== "" then p = p || "_" || request["port"]; if \SysFileExists(p) then return .nil; d = .directory~new; f = request["path"]
  if f == "" | f~right(1) == "/" then f = f || "/index.html"; if ("/" || f || "/")~pos("/../") > 0 | f~pos("%") > 0 | \SysIsFile(p || "/" || f) then do; d["status"] = 404; d["headers"] = .array~of(.array~of("Content-Type", "text/plain")); d["body"] = "not found"; return d; end
  s = .stream~new(p || "/" || f); s~open("read"); t = s~charIn(1, s~chars); s~close; x = f~substr(f~lastPos(".") + 1)~lower; k = wordpos(x, "txt html json xml css js png jpg gif pdf"); m = "application/octet-stream"; if k > 0 then m = word("text/plain text/html application/json text/xml text/css text/javascript image/png image/jpeg image/gif application/pdf", k)
  d["headers"] = .array~of(.array~of("Content-Type", m), .array~of("Content-Length", t~length)); d["body"] = t; return d
