/* corpus_run.rex -- real C#: left alone when right, repaired when broken.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24.
 *  Usage: rexx devtools/corpus_run.rex DIR PART PARTS [show [cap]]   (cap: skip files over 16,000 bytes)
 *  1. Each file as it is: any edit or NO_FIX is a false alarm; but a file that
 *     truly lacks a using line (its project has it as a global using) and gets
 *     only that is counted apart, as "using added only".
 *  2. Each file broken in one place by each kind of fault (two places a
 *     kind, picked from the file's own length). The answer is the file.
 *  Outcomes: right (same tokens, same usings); flagged (another answer,
 *  hang_on set); wrong (another answer, hang_on empty); refused; unseen (the
 *  file leans on names this check cannot see and the fault was not reported,
 *  hang_on UNCHECKED); legal (the broken file is still valid C#); warned (legal, and a warning given).
 */
parse arg dir part parts show cap .
if parts = "" then do; part = 1; parts = 1; end
kinds = "semi keyword typecase methodcase length quotes words using equals3 cast brace foreach hash bool break suffix new template loop heads"
r = .CSharpRepair~new
tally. = 0; files = 0; clean = 0; false1 = 0; usingOnly = 0
call SysFileTree dir || "/*.cs", "F.", "FO"
do n = 1 to f.0
  if (n - 1) // parts \= part - 1 then iterate
  name = filespec("name", f.n)
  text = charin(f.n, 1, chars(f.n)); call stream f.n, "C", "CLOSE"
  text = text~changeStr("0d"x, "")
  if text~length > 16000 & cap \== "" then iterate
  files = files + 1
  a = r~repair(text)
  if a["edits"]~items > 0 | a["text"] \== text then do
    only = .true
    do e over a["edits"]; if e["code"] \== "USING_ADDED" then only = .false; end
    if only then do; usingOnly = usingOnly + 1; say "USING ONLY" name a["hang_on"] a["edits"][1]["what"]; iterate; end
    false1 = false1 + 1
    say "FALSE ALARM" name a["hang_on"]
    do e over a["edits"]; say "     " e["code"] "line" e["line"] || ":" e["what"]; end
    iterate
  end
  clean = clean + 1
  want = shape(text)
  do kind over kinds~makeArray(" ")
    spots = places(text, kind)
    if spots~items = 0 then iterate
    picks = .set~of(1 + text~length // spots~items, 1 + (text~length * 7 + 3) // spots~items)
    do p over picks
      x = spots[p]
      broken = text~left(x[1] - 1) || x[3] || text~substr(x[1] + x[2])
      b = r~repair(broken)
      h = b["hang_on"]
      if h == "REFUSED" then o = "refused"
      else if shape(b["text"]) == want then o = "right"
      else if b["text"] == broken & h == "UNCHECKED" then o = "unseen"
      else if b["text"] == broken & h == "" & b["warnings"]~items = 0 then o = "legal"
      else if b["text"] == broken & h == "" then o = "warned"
      else if h == "" | h == "UNCHECKED" then o = "wrong"
      else o = "flagged"
      tally.kind.o = tally.kind.o + 1; tally.all.o = tally.all.o + 1
      if show \== "" & o \== "right" & o \== "legal" & o \== "unseen" & o \== "warned" then do
        say o~upper kind name "line" .CsLex~new(text)~lineOf(x[1]) h || ": [" || text~substr(x[1], x[2])~left(min(60, x[2])) || "] -> [" || x[3]~left(min(60, x[3]~length)) || "]"
        do e over b["edits"]; say "     " e["code"] "line" e["line"] || ":" e["what"]~left(min(230, e["what"]~length)); end
      end
    end
  end
end
outs = "right flagged refused unseen legal warned wrong"
say "files" files "left alone" clean "using added only" usingOnly "false alarms" false1
say "kind"~left(12) outs
do kind over (kinds "ALL")~makeArray(" ")
  l = kind~left(12)
  do o over outs~makeArray(" ")
    l = l tally.kind.o~right(o~length)
  end
  say l
end
exit

/* tokens without comments and using lines, then the set of usings */
shape: procedure
  use arg t
  lex = .CsLex~new(t); s = .mutableBuffer~new; im = .array~new
  k = lex~tokens; i = 1
  do while i <= k~items
    u = .false
    if k[i]~v == "using" & i < k~items then u = k[i + 1]~v \== "(" & k[i + 1]~v \== "var"
    if u then do
      p = ""
      i = i + 1
      do while i <= k~items
        if k[i]~v == ";" then leave
        p = p || k[i]~v || " "; i = i + 1
      end
      im~append(p)
    end
    else s~append(k[i]~v, "0a"x)
    i = i + 1
  end
  return s~string || "usings" im~sort~makeString("L", ",")

/* where a kind of fault can be made: arrays of start, length, new text */
places: procedure
  use arg t, kind
  lex = .CsLex~new(t); k = lex~tokens; out = .array~new
  bcl = "Console Math List Dictionary String Enumerable StringBuilder Array DateTime Exception Convert HashSet Random Task IEnumerable"
  if kind == "hash" then do
    do c over lex~comments
      if c~v~left(2) == "//" then out~append(.array~of(c~s, 2, "#"))
    end
    return out
  end
  if kind == "brace" then do
    if k~lastItem~v == "}" then out~append(.array~of(k~lastItem~s, 1, ""))
    return out
  end
  do i = 2 to k~items - 1
    x = k[i]; v = x~v; pv = k[i - 1]~v; nv = k[i + 1]~v
    select case kind
      when "semi" then if v == ";" & t~substr(x~e, 1) == "0a"x & pv \== ";" then out~append(.array~of(x~s, 1, ""))
      when "keyword" then if x~k == "id" & wordpos(v, "public private static return if for while class readonly new void else foreach") > 0 then out~append(.array~of(x~s, x~e - x~s, v~left(1)~upper || v~substr(2) || " "~copies(t~substr(x~e, 1)~verify(xrange("a", "z") || " (;{") > 0)))
      when "typecase" then if x~k == "id" & wordpos(v, bcl) > 0 & pv \== "." then out~append(.array~of(x~s, x~e - x~s, v~left(1) || v~substr(2)~lower))
      when "methodcase" then if pv == "." & nv == "(" & v~left(1)~datatype("U") then out~append(.array~of(x~s, x~e - x~s, v~left(1)~lower || v~substr(2)))
      when "length" then if pv == "." & nv \== "(" then do
        if v == "Length" then do; out~append(.array~of(x~s, 6, "length")); out~append(.array~of(x~s, 6, "length()")); end
        if v == "Count" then do; out~append(.array~of(x~s, 5, "size()")); out~append(.array~of(x~s, 5, "Length")); end
      end
      when "quotes" then if x~k == "str" & v~left(1) == '"' & v~right(1) == '"' & v~length > 4 & v~pos("'") = 0 & v~pos("\") = 0 then out~append(.array~of(x~s, x~e - x~s, "'" || v~substr(2, v~length - 2) || "'"))
      when "words" then do
        if v == "&&" then out~append(.array~of(x~s, 2, " and "))
        if v == "||" then out~append(.array~of(x~s, 2, " or "))
        if v == "!" & wordpos(pv, "( && || = return") > 0 then out~append(.array~of(x~s, 1, "not "))
      end
      when "using" then if v == "using" & pv \== "global" & nv \== "(" & nv \== "static" & nv \== "var" then do
        p = t~pos(";", x~s)
        if t~substr(x~s, p - x~s)~pos("=") = 0 then out~append(.array~of(x~s, p - x~s + 2, ""))
      end
      when "equals3" then do
        if v == "==" then out~append(.array~of(x~s, 2, "==="))
        if v == "!=" then out~append(.array~of(x~s, 2, "!=="))
      end
      when "cast" then if v == "(" & i + 2 < k~items then if k[i + 2]~v == ")" & wordpos(nv, "int long byte char float short double string decimal uint ulong") > 0 & pv \== ")" & k[i - 1]~k \== "id" then out~append(.array~of(x~s, k[i + 3]~s - x~s, ""))
      when "foreach" then if v == "foreach" & nv == "(" then do
        do j = i + 2 to min(k~items, i + 12)
          if k[j]~v == "in" then do; out~append(.array~of(x~s, k[j]~e - x~s, "for" t~substr(k[i + 1]~s, k[j]~s - k[i + 1]~s) || ":")); leave; end
        end
      end
      when "bool" then do
        if v == "true" | v == "false" then out~append(.array~of(x~s, x~e - x~s, v~left(1)~upper || v~substr(2)))
        if v == "null" then out~append(.array~of(x~s, 4, "None"))
      end
      when "break" then if v == "break" & nv == ";" & i + 2 < k~items then if k[i + 2]~v == "case" then out~append(.array~of(x~s, k[i + 1]~e - x~s, ""))
      when "suffix" then if x~k == "num" & "fFmM"~pos(v~right(1)) > 0 & v~pos(".") > 0 then out~append(.array~of(x~e - 1, 1, ""))
      when "new" then if v == "new" & x~k == "id" & k[i + 1]~k == "id" & i + 2 < k~items then if k[i + 2]~v == "(" & t~pos("class" nv) > 0 then out~append(.array~of(x~s, k[i + 1]~s - x~s, ""))
      when "template" then if x~k == "str" & v~left(2) == '$"' then out~append(.array~of(x~s, 1, "f"))
      when "loop" then if v == "<" & k[i + 1]~k == "id" & i + 4 < k~items then if k[i + 2]~v == "." & wordpos(k[i + 3]~v, "Length Count") > 0 & k[i + 4]~v == ";" then out~append(.array~of(x~s, 1, "<="))
      when "heads" then if v == "if" & nv == "(" then do
        m = lex~match(i + 1)
        if m > 0 & m < k~items then if k[m + 1]~v == "{" then out~append(.array~of(k[i + 1]~s, k[m]~e - k[i + 1]~s, " "~copies(k[i + 1]~s = x~e) || t~substr(k[i + 1]~e, k[m]~s - k[i + 1]~e)))
      end
      otherwise nop
    end
  end
  return out

::requires "RepairCSharp.cls"
