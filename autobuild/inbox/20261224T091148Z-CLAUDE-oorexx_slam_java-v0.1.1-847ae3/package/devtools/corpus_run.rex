/* corpus_run.rex -- real Java: left alone when right, repaired when broken.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-21.
 *  Usage: rexx devtools/corpus_run.rex DIR PART PARTS [show [cap]]   (cap: skip files over 16,000 bytes)
 *  1. Each file as it is: any edit or NO_FIX is a false alarm.
 *  2. Each file broken in one place by each kind of fault (two places a
 *     kind, picked from the file's own length). The answer is the file.
 *  Outcomes: right (same tokens, same imports); flagged (another answer,
 *  hang_on set); wrong (another answer, hang_on empty); refused; unseen (the
 *  file leans on names this check cannot see and the fault was not reported,
 *  hang_on UNCHECKED); legal (the broken file is still valid Java).
 */
parse arg dir part parts show cap .
if parts = "" then do; part = 1; parts = 1; end
kinds = "semi keyword typecase methodcase length quotes words import equals3 cast brace foreach hash bool"
r = .JavaRepair~new
tally. = 0; files = 0; clean = 0; false1 = 0
call SysFileTree dir || "/*.java", "F.", "FO"
do n = 1 to f.0
  if (n - 1) // parts \= part - 1 then iterate
  name = filespec("name", f.n)
  text = charin(f.n, 1, chars(f.n)); call stream f.n, "C", "CLOSE"
  text = text~changeStr("0d"x, "")
  if text~length > 16000 & cap \== "" then iterate
  files = files + 1
  a = r~repair(text)
  if a["edits"]~items > 0 | a["text"] \== text then do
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
      else if b["text"] == broken & h == "" then o = "legal"
      else if h == "" | h == "UNCHECKED" then o = "wrong"
      else o = "flagged"
      tally.kind.o = tally.kind.o + 1; tally.all.o = tally.all.o + 1
      if show \== "" & o \== "right" & o \== "legal" & o \== "unseen" then do
        say o~upper kind name "line" .JavaLex~new(text)~lineOf(x[1]) h || ": [" || text~substr(x[1], x[2])~left(min(60, x[2])) || "] -> [" || x[3]~left(min(60, x[3]~length)) || "]"
        do e over b["edits"]; say "     " e["code"] "line" e["line"] || ":" e["what"]~left(min(230, e["what"]~length)); end
      end
    end
  end
end
outs = "right flagged refused unseen legal wrong"
say "files" files "left alone" clean "false alarms" false1
say "kind"~left(12) outs
do kind over (kinds "ALL")~makeArray(" ")
  l = kind~left(12)
  do o over outs~makeArray(" ")
    l = l tally.kind.o~right(o~length)
  end
  say l
end
r~close
exit

/* tokens without comments and imports, then the set of imports */
shape: procedure
  use arg t
  lex = .JavaLex~new(t); s = .mutableBuffer~new; im = .array~new
  k = lex~tokens; i = 1
  do while i <= k~items
    if k[i]~v == "import" then do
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
  return s~string || "imports" im~sort~makeString("L", ",")

/* where a kind of fault can be made: arrays of start, length, new text */
places: procedure
  use arg t, kind
  lex = .JavaLex~new(t); k = lex~tokens; out = .array~new
  jdk = "String ArrayList HashMap List Map Integer StringBuilder Math System Object Set Arrays Collections"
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
      when "keyword" then if x~k == "id" & wordpos(v, "public private static return if for while class final new void else") > 0 then out~append(.array~of(x~s, x~e - x~s, v~left(1)~upper || v~substr(2) || " "~copies(t~substr(x~e, 1)~verify(xrange("a", "z") || " (;{") > 0)))
      when "typecase" then if x~k == "id" & wordpos(v, jdk) > 0 & pv \== "." then out~append(.array~of(x~s, x~e - x~s, v~left(1) || v~substr(2)~lower))
      when "methodcase" then if pv == "." & nv == "(" & v~verify(xrange("A", "Z"), "M") > 0 then out~append(.array~of(x~s, x~e - x~s, v~lower))
      when "length" then do
        if pv == "." & v == "length" & nv == "(" then out~append(.array~of(x~s, 8, "length"))
        if pv == "." & v == "length" & nv \== "(" then out~append(.array~of(x~s, 6, "length()"))
        if pv == "." & v == "size" & nv == "(" & t~substr(x~s, 6) == "size()" then out~append(.array~of(x~s, 6, "length()"))
      end
      when "quotes" then if x~k == "str" & v~length > 4 & v~pos("'") = 0 & v~pos("\") = 0 then out~append(.array~of(x~s, x~e - x~s, "'" || v~substr(2, v~length - 2) || "'"))
      when "words" then do
        if v == "&&" then out~append(.array~of(x~s, 2, " and "))
        if v == "||" then out~append(.array~of(x~s, 2, " or "))
        if v == "!" then out~append(.array~of(x~s, 1, "not "))
      end
      when "import" then if v == "import" & nv == "java" then do
        p = t~pos(";", x~s)
        if t~substr(p - 1, 1) \== "*" then out~append(.array~of(x~s, p - x~s + 2, ""))
      end
      when "equals3" then do
        if v == "==" then out~append(.array~of(x~s, 2, "==="))
        if v == "!=" then out~append(.array~of(x~s, 2, "!=="))
      end
      when "cast" then if v == "(" & i + 2 < k~items then if k[i + 2]~v == ")" & wordpos(nv, "int long byte char float short double String") > 0 & pv \== ")" & k[i - 1]~k \== "id" then out~append(.array~of(x~s, k[i + 3]~s - x~s, ""))
      when "foreach" then if v == ":" & k[i - 1]~k == "id" then do
        m = lex~operandStart(i - 1)
        do j = i - 1 to max(1, i - 12) by -1
          if k[j]~v == "for" then do; out~append(.array~of(x~s, 1, " in ")); leave; end
          if wordpos(k[j]~v, "; { } ?") > 0 then leave
        end
      end
      when "bool" then do
        if v == "true" | v == "false" then out~append(.array~of(x~s, x~e - x~s, v~left(1)~upper || v~substr(2)))
        if v == "null" then out~append(.array~of(x~s, 4, "None"))
      end
      otherwise nop
    end
  end
  return out

::requires "RepairJava.cls"
