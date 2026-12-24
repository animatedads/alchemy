/* RwWitness.cls -- what gcc and clang say of a program, what an interpreter
 *  says of it, and how the two compare.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  Answers are Directories: kind RETURN (status 0..255, output),
 *  REFUSE (what, category) or NONE (what: did not compile, or no answer).
 *  main is run as it is, so a return value counts modulo 256.
 *
 *  Verdicts
 *    AGREE        both returned the same
 *    NAMED        a sanitizer reports undefined behaviour and it was refused
 *    WRONG        both returned, and not the same
 *    MISSED       undefined behaviour, and the interpreter answered
 *    NOT_THERE    right code refused: a part of the language is missing
 *    READ         refused as undefined, and no sanitizer objects. A person
 *                 must read it: a sanitizer does not see everything
 *    BROKE        the interpreter gave no answer in time or fell over
 *    UNDEFINED    machine code only: the C is undefined, so it was not run
 *    NO_WITNESS   the compilers do not compile it, or do not agree
 */
::class RwRun public
::constant module_version "0.4"
::constant module_lastChanged "2026-12-24"
::attribute seconds
::method init
  expose dir seconds
  use strict arg dir
  seconds = 20
  call SysMkDir dir

::method shell private                       /* a command, its status and streams */
  expose dir
  use strict arg command
  address system command ">" dir"/out 2>" dir"/err </dev/null"
  r = .directory~new; r["status"] = rc
  r["out"] = self~read(dir"/out"); r["err"] = self~read(dir"/err")
  return r
::method read class
  use strict arg f
  s = .stream~new(f)
  if s~open("READ") \== "READY:" then return ""
  n = s~chars; d = ""; if n > 0 then d = s~charIn(1, n)
  s~close
  return d
::method read private
  forward to (.RwRun)
::method write class
  use strict arg f, data
  s = .stream~new(f); s~open("WRITE REPLACE"); s~charOut(data); s~close

::method answer class
  use strict arg kind, status = 0, output = "", what = "", category = ""
  r = .directory~new
  r["kind"] = kind; r["status"] = status; r["output"] = output; r["what"] = what; r["category"] = category
  return r

/* ---- the compilers ---- */
::method native
  expose dir seconds
  use strict arg file
  cpp = file~lower~endsWith(".cpp"); std = "c17"; tools = .array~of("gcc", "clang")
  if cpp then do; std = "c++20"; tools = .array~of("g++", "clang++"); end
  first = .nil; ub = ""; differ = .nil
  do cc over tools
    checks = .array~of("address,undefined")
    if cc == "clang" then checks~append("memory")       /* reads of what was never set; C only */
    do check over checks
      b = self~shell(cc "-std="std "-w -O0 -g -fsanitize="check "-fno-sanitize-recover=all" self~quoted(file) "-o" dir"/prog -lm")
      if b["status"] \= 0 then return .RwRun~answer("NONE", , , "NOCOMPILE" cc || ":" self~line(b["err"], "error"))
      r = self~shell("ASAN_OPTIONS=detect_leaks=0:detect_stack_use_after_return=1 timeout" seconds dir"/prog")
      say2 = self~line(r["err"], "runtime error:"); if say2 == "" then say2 = self~line(r["err"], "Sanitizer:")
      if say2 \== "" then do; if ub == "" then ub = say2 "("cc")"; iterate; end
      if r["status"] = 124 then return .RwRun~answer("NONE", , , "no end within" seconds "seconds")
      a = .RwRun~answer("RETURN", r["status"], r["out"])
      if first == .nil then first = a
      else if first["status"] \= a["status"] | first["output"] \== a["output"] then differ = .RwRun~answer("NONE", , , "gcc and clang differ:" first["output"]~left(60)~makeArray~toString("L", "/") "|" a["output"]~left(60)~makeArray~toString("L", "/"))
    end
  end
  if ub \== "" then return .RwRun~answer("REFUSE", , , ub, "UB")
  if differ \== .nil then return differ
  return first
::method line private
  use strict arg text, word
  do l over text~makeArray
    p = l~pos(word); if p > 0 then return l~substr(p)~left(110)~strip
  end
  return ""
::method quoted class
  use strict arg s
  return "'" || s~changeStr("'", "'\''") || "'"
::method quoted private
  forward to (.RwRun)

/* ---- an interpreter, through its adapter: one line of
   RETURN tab value tab output-hex  or
   REFUSE tab category tab line tab output-hex tab message-hex ---- */
/* where the interpreter lives: src, when there is one. ooRexx looks in the
   folder it stands in before REXX_PATH, so a class forgotten beside src would
   be taken in its place: that is what v0.1 to v0.3 did. */
::method place private
  use strict arg home
  call SysFileTree home"/src/*.cls", "f.", "FO"
  if f.0 > 0 then return home"/src"
  return home
/* the file the adapter really loads, and its SHA-256 */
::method loaded
  use strict arg adapter, home
  r = self~shell("cd" self~quoted(self~place(home)) "&& REXX_PATH=" || self~quoted(home"/src:" || home || ":" || value("REXX_PATH", , "ENVIRONMENT")) "rexx" self~quoted(adapter) "--which")
  f = r["out"]~makeArray~firstItem; if r["status"] \= 0 | f == .nil then return .array~of("", r["err"]~makeArray~toString("L", " "))
  s = self~shell("sha256sum" self~quoted(f)); return .array~of(f, s["out"]~word(1))
::method interpreter
  expose seconds
  use strict arg adapter, home, file, how = ""
  r = self~shell("cd" self~quoted(self~place(home)) "&& RW_COMPILER=" || self~quoted(how) "REXX_PATH=" || self~quoted(home"/src:" || home || ":" || value("REXX_PATH", , "ENVIRONMENT")) "timeout -k 2" seconds "rexx" self~quoted(adapter) self~quoted(file))
  t = "09"x; got = ""
  do l over r["out"]~makeArray; if l~startsWith("RETURN" || t) | l~startsWith("REFUSE" || t) then got = l; end
  if r["status"] = 124 | r["status"] = 137 then got = ""       /* stopped by us, whatever it said */
  if got == "" then do
    w = "no answer"; if r["status"] = 124 then w = "no end within" seconds "seconds"
    e = (r["err"] || r["out"])~makeArray; if e~items > 0 then w = w || ":" e~lastItem~left(100)
    return .RwRun~answer("NONE", , , w)
  end
  p = got~makeArray(t)
  if p[1] == "RETURN" then do
    o = ""; if p~hasIndex(3) then o = p[3]~x2c
    v = p[2]; if \v~datatype("W") then v = 0
    return .RwRun~answer("RETURN", ((v // 256) + 256) // 256, o)
  end
  m = ""; if p~hasIndex(5) then m = p[5]~x2c
  o = ""; if p~hasIndex(4) then o = p[4]~x2c
  return .RwRun~answer("REFUSE", , o, m, p[2])

/* ---- side by side ---- */
::method compare class
  use strict arg n, i
  if n["kind"] == "NONE" then return "NO_WITNESS"
  if i["kind"] == "NONE" then return "BROKE"
  if n["kind"] == "REFUSE" then do
    if i["kind"] == "RETURN" then return "MISSED"
    if self~undefined(i) then return "NAMED"
    return "NOT_THERE"
  end
  if i["kind"] == "RETURN" then do
    if n["status"] = i["status"] & n["output"] == i["output"] then return "AGREE"
    return "WRONG"
  end
  if self~undefined(i) then return "READ"
  return "NOT_THERE"
::method undefined class
  use strict arg i
  if i["category"]~startsWith("UB") | i["category"]~startsWith("LIMIT") then return .true
  m = i["what"]~lower
  do w over .array~of("undefined behaviour", "ub refused", "ub_", "dangling", "uninitialized", "null dereference", "use after free", "use-after-free", "double free", "double delete", "out of bounds", "out-of-bounds", "division by zero")
    if m~pos(w) > 0 then return .true
  end
  return .false

/* ---- the smallest program with the same verdict: whole lines are left out */
::method shrink
  expose dir
  use strict arg adapter, home, source, verdict, ending, how = ""
  lines = source~makeArray; f = dir"/small"ending
  changed = .true
  do while changed
    changed = .false
    do i = lines~items to 1 by -1
      if wordpos(lines[i]~word(1), "#include int return }") > 0 & lines[i]~pos("main") + lines[i]~pos("#") + (lines[i]~strip == "}") > 0 then iterate
      try = lines~copy; try~delete(i)
      .RwRun~write(f, try~toString("L", "0a"x) || "0a"x)
      if .RwRun~compare(self~native(f), self~interpreter(adapter, home, f, how)) == verdict then do; lines = try; changed = .true; end
    end
  end
  return lines~toString("L", "0a"x) || "0a"x

/* ---- the kept answers of the compilers ---- */
::method keep class
  use strict arg file, a
  self~write(file, a["kind"] || "09"x || a["status"] || "09"x || a["output"]~c2x || "09"x || a["what"] || "0a"x)
::method kept class
  use strict arg file
  parse value self~read(file) with k "09"x s "09"x o "09"x w "0a"x
  if wordpos(k, "RETURN REFUSE NONE") = 0 then return .nil
  c = ""; if k == "REFUSE" then c = "UB"
  return self~answer(k, s, o~x2c, w, c)

/* one program: its verdict, told to the log */
::method judge
  use strict arg log, name, nativeAnswer, adapter, home, file, how = ""
  if how \== "" then name = name "["how"]"
  /* compiled code has no undefined behaviour left to name: nothing to compare */
  if how \== "" & nativeAnswer["kind"] == "REFUSE" then i = .RwRun~answer("NONE", , , "not run")
  else i = self~interpreter(adapter, home, file, how)
  v = .RwRun~compare(nativeAnswer, i)
  if how \== "" & nativeAnswer["kind"] == "REFUSE" then v = "UNDEFINED"
  level = .Log~INFO; if wordpos(v, "WRONG MISSED BROKE") > 0 then level = .Log~WARN
  log~log(level, v~left(10) name self~brief(v, nativeAnswer, i))
  r = .directory~new; r["name"] = name; r["verdict"] = v; r["native"] = nativeAnswer; r["interpreter"] = i; r["file"] = file; r["how"] = how
  return r
::method brief class
  use strict arg v, n, i
  if v == "AGREE" then return ""
  return "real:" self~short(n) "| interpreter:" self~short(i)
::method brief private
  forward to (.RwRun)
::method short class
  use strict arg a
  if a["kind"] == "RETURN" then do
    o = a["output"]~changeStr("0a"x, "\n"); if o~length > 60 then o = o~left(57) || "..."
    return "returns" a["status"] '"' || o || '"'
  end
  return a["kind"] (a["category"] a["what"])~strip~left(110)~strip
::requires "RwLog.cls"
