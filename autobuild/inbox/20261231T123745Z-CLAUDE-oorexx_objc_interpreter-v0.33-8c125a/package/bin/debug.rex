/* debug.rex FILE|FOLDER [arc|mrc] -- step through an Objective-C program, both ways.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24.
 */
parse arg file mode .
if file = "" | \(SysFileExists(file) | SysIsFileDirectory(file)) then do; say "usage: rexx bin/debug.rex FILE|FOLDER [arc|mrc]"; exit 2; end
src = gather(.array~of(file)); lines = src~makeArray
d = .OcSession~new(src, mode); u = .Kit~new; d~setUp = u
say "s step   b back   g N go to step N   l N or l FILE:N run to that line   e run to the end"
say "v variables   w NAME who wrote it   o objects alive   h N history of object N"
say "set F X V   variable X of function F becomes V, now   undo takes all of them back"
say "input TEXT   what the program can read, from the start   (\n is a new line)"
say "p output so far   n notes   dummy NAME VALUE ..   failalloc N   throw N   q quit"
call show d~goTo(1)
do forever
  call charout , "objc> "
  if lines() = 0 then leave
  parse pull c x; c = c~lower; x = x~strip
  select
    when c == "q" then leave
    when c == "input" then do; d~input = x~changeStr("\n", "0a"x); call show d~goTo(1); end
    when c == "" then nop
    when c == "s" then call show d~step
    when c == "b" then call show d~back
    when c == "e" then call show d~finish
    when c == "g" & x~datatype("W") then call show d~goTo(max(1, x))
    when c == "l" & x~pos(":") > 0 then do
      parse var x f ":" n; n = .OcProject~line(src, f, n); r = .nil; if n > 0 then r = d~toLine(n)
      if r == .nil then say x "is not reached again"; else call show r
    end
    when c == "l" & x~datatype("W") then do
      r = d~toLine(x)
      if r == .nil then say "line" x "is not reached again"; else call show r
    end
    when c == "v" then do f over d~result["state"]
      say f[1]; do y over f[2]; say "   " y[1] "=" y[2]; end
    end
    when c == "w" then do
      l = d~writes(x); if l~items = 0 then say "nobody has written" x "so far"
      do i = 1 to min(10, l~items); say "step" l[i][2] at(l[i][3]) || ":" .OcProject~words(src, l[i][4]) "from" l[i][5] "to" l[i][6]; end
    end
    when c == "o" then do y over d~result["objects"]; say y[1]~right(4) .OcProject~words(src, y[7]); end
    when c == "h" & x~datatype("W") then do
      l = d~history(x); if l~items = 0 then say "no such object so far"
      do y over l; t = ""; if y[4] \== "" then t = ", count" y[4]; say "step" y[1] at(y[2]) || ":" .OcProject~words(src, y[3]) || t; end
    end
    when c == "set" then do; parse var x a b v; if v == "" then say "set FUNCTION VARIABLE VALUE"; else call show d~change(a, b, v~strip); end
    when c == "undo" then do; d~unchange; call show d~goTo(max(1, d~position)); end
    when c == "p" then call charout , d~result["output"]
    when c == "n" then do y over d~result["notes"]; say y[1] at(y[2]) || ":" .OcProject~words(src, y[3]); end
    when c == "dummy" then do; u~dummies~append(x); d~forget; say "from the next run on"; end
    when c == "failalloc" & x~datatype("W") then do; u~alloc = x; d~forget; say "from the next run on"; end
    when c == "throw" & x~datatype("W") then do; u~throw = x; d~forget; say "from the next run on"; end
    otherwise say "not understood:" c x
  end
end
exit 0
show:
  use arg r
  if r["outcome"] == "REFUSE" then if r["code"]~left(6) == "CHANGE" then do; say r["what"]; d~unchange; say "the changes by hand are taken back"; return; end
  select case r["outcome"]
    when "STOPPED" then do
      i = r["line"]; t = ""; if lines~hasIndex(i) then t = lines[i]~strip
      say "step" r["steps"] at(i) || ":" t
    end
    when "RETURN" then say "ended: returned" r["value"] "after" r["steps"] "steps"
    when "REFUSE" then say "refused at step" r["steps"] at(r["line"]) || ":" r["code"] .OcProject~words(src, r["what"])
    otherwise say "uncaught exception at step" r["steps"] at(r["line"]) || ":" r["what"]
  end
  return
at: procedure expose src
  a = .OcProject~place(src, arg(1)); if a[1] == "" then return "line" arg(1); return a[1] "line" a[2]
::requires "OcDebug.cls"
::class Kit
::constant module_version "0.4"
::constant module_lastChanged "2026-12-24"
::attribute dummies
::attribute alloc
::attribute throw
::method init
  expose dummies alloc throw
  dummies = .array~new; alloc = 0; throw = 0
/* dummy fetch 3 4 "two words" ; a method: dummy -[Net get:] 5 */
::method prepare
  expose dummies alloc throw
  use strict arg e
  e~failAlloc = alloc; e~throwAt = throw
  do t over dummies
    if "+-"~pos(t~left(1)) > 0 & t~substr(2, 1) == "[" then do; p = t~pos("]"); name = t~left(p); rest = t~substr(p + 1); end
    else parse var t name rest
    a = .array~of(name)
    do while rest~strip \== ""
      rest = rest~strip("L")
      if rest~left(1) == '"' then parse var rest '"' v '"' rest; else parse var rest v rest
      a~append(v)
    end
    e~sendWith("dummy", a)
  end
::requires "files.cls"
