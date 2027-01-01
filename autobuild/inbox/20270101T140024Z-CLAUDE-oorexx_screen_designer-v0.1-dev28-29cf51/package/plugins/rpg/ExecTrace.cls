/* ExecTrace.cls -- a REXX exec walked clause by clause, either way, along the
   record that TRACE I of BREXX/370 printed on MVS.
   The record gives the line and the text of each clause and the values it
   worked out.  A clause counts only when its text stands on that line of a
   member; so what an exec prints itself is never taken for one.  Variables are
   worked out from it: one that the record does not prove is not shown.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).                         */

::requires "ExecLanguage.cls"

/* What RpgPlugin.cls steps in.  The exec is run a second time, traced, when the first step is asked for. */
::class ExecSession public
::attribute why get
::method init
  expose engine unit trace at why
  use strict arg engine, unit, trace = .nil
  at = 0; why = ""; if trace \== .nil then at = trace~steps~items
::method ready                             -- "", or why there is nothing to step in
  expose engine unit trace at why
  if trace == .nil & why == "" then do
    walk = engine~walk(unit)
    if walk~isA(.string) then why = walk
    else do; trace = walk; at = trace~steps~items; if at = 0 then why = "none"; end
  end
  if why == "none" then return "No statement of it was run: a fault was found before it began."
  return why
::method settle
  return
::method atEnd
  return .true
::method ended
  expose trace at
  return at >= trace~steps~items
::method start
  expose at
  at = 0
  return .true
::method forward
  expose at
  if self~ended then return .false
  at += 1
  return .true
::method back
  expose at
  if at = 0 then return .false
  at -= 1
  return .true
::method statement                         -- .Array(member, line) of the clause it stands before; at the end, of the last one
  expose trace at
  s = trace~steps[min(at + 1, trace~steps~items)]
  return .array~of(s[1], s[2])
::method output
  expose trace at
  n = trace~output~items; if at < trace~steps~items then n = trace~steps[at + 1][3]
  return trace~output~section(1, n)
::method values                            -- .Array of .Array(name, type, value)
  expose trace at
  out = .array~new; if trace == .nil then return out
  vars = trace~last; if at < trace~steps~items then vars = trace~steps[at + 1][4]
  do n over vars~allIndexes~sort; t = ""; if trace~types~hasIndex(n) then t = trace~types[n]; out~append(.array~of(n, t, vars[n])); end
  return out

/* steps: .Array of .Array(member, line, lines printed before it, the variables before it); output: what the exec printed */
::class ExecTrace public
::constant most 20000
::attribute steps get
::attribute output get
::attribute last get
::attribute types get                      -- none: REXX has no types
::attribute cut get                        -- .true: longer than most, the rest was not read
::method init
  expose steps output last cut types sources vars value calls loops states
  use strict arg unit, lines, starter = .nil, whole = .true                 -- starter: the lines of the exec that started it, which is no step; whole: it ran to its end
  steps = .array~new; output = .array~new; cut = .false; types = .directory~new; vars = .directory~new; calls = .array~new; value = ""; states = .directory~new
  sources = .directory~new; loops = .directory~new
  do m over unit~members; sources[m[1]] = m[3]~changeStr("0d"x, "")~makeArray("0a"x); loops[m[1]] = execLoops(sources[m[1]]); end
  if starter \== .nil then sources["$$START"] = starter
  cur = .nil; member = ""; interpreting = .false; i = 0; main = unit~members[1][1]
  do while i < lines~items
    i += 1; l = lines[i]
    n = l~left(6)~strip
    if l~substr(7, 5) == " *-* " & n~datatype("W") then do
      if i < lines~items then if lines[i + 1]~left(6) == "Error " & lines[i + 1]~pos(" running ") > 0 then iterate   -- (the clause at fault, shown again with its message)
      text = l~substr(12); where = self~place(cur, member, main, n + 0, text)
      if where == "" & interpreting then do                               -- a clause that INTERPRET made: no step, but it may set a variable
        if cur \== .nil then self~settleClause(cur, .nil)
        cur = self~clause(member, 0, text); iterate
      end
      if where == "?" then do; i += self~tail(lines, i, text, ""); iterate; end      -- (our own starter's)
      if where \== "" then do
        line = sources[where][n + 0]
        next = self~clause(where, n + 0, text)
        do while cur \== .nil
          if self~enters(cur, next, line) then do; calls~append(.array~of(cur, vars, .nil, where \== cur~member)); if where \== cur~member then vars = .directory~new; leave; end
          self~settleClause(cur, next)
          back = (cur~verb == "RETURN" | cur~verb == "EXIT") | (cur~member \== where)
          if \back | calls~items = 0 then leave
          c = calls~lastItem; calls~delete(calls~items)
          self~comeBack(c); cur = c[1]
        end
        cur = next; member = where; interpreting = (cur~verb == "INTERPRET")
        if cur~verb == "PROCEDURE" then self~hide(cur)
        if steps~items >= self~most then do; cut = .true; leave; end
        steps~append(.array~of(where, n + 0, output~items, vars))
        i += self~tail(lines, i, text, line)
        iterate
      end
    end
    if l~left(7)~strip == "" & l~substr(8, 1) == ">" & l~substr(10, 1) == ">" & l~substr(11)~strip("L")~left(1) == '"' then do
      v = l~substr(11)~strip("L"); kind = l~substr(9, 1)
      do while (v~right(1) \== '"' | v~length = 1) & i < lines~items                                    -- (a page is 132 wide, its blanks at the end are gone)
        if lines[i + 1]~substr(7, 5) == " *-* " then leave
        v = v || copies(" ", max(0, 132 - l~length)); i += 1; l = lines[i]; v = v || l
      end
      if cur \== .nil then cur~values~append(.array~of(kind, v~substr(2, max(0, v~length - 2))))
      iterate
    end
    output~append(l)
  end
  if \cut & whole & cur \== .nil then self~settleClause(cur, .nil)
  last = vars
/* the member whose line n has this text: "" none, "?" the starter.  The one it is in first, then one that it calls or came from. */
::method place private
  expose sources calls
  use strict arg cur, member, main, n, text
  head = text; p = head~pos("        "); if p > 1 then head = head~left(p)
  head = head~strip
  if cur == .nil then do
    if self~has("$$START", n, head) then return "?"
    if self~has(main, n, head) then return main
    return ""
  end
  tries = .array~new
  do m over sources~allIndexes; if m \== member & cur~names~hasItem(m) then tries~append(m); end      -- (a call of an exec goes there, whatever stands on that line here)
  tries~append(member)
  do k = calls~items to 1 by -1; tries~append(calls[k][1]~member); end
  do m over tries; if self~has(m, n, head) then return m; end
  if self~has("$$START", n, head) then return "?"
  return ""
::method has private
  expose sources
  use strict arg m, n, head
  if \sources~hasIndex(m) then return .false
  s = sources[m]; if n < 1 | n > s~items then return .false
  if s[n] == .nil then return .false
  return head \== "" & execPlainLine(s[n])~pos(head) > 0
/* how many lines behind a clause still belong to it: BREXX prints a clause that runs into the next card with the cards' blanks, and the page breaks it */
::method tail private
  use strict arg lines, i, text, line
  if i >= lines~items then return 0
  if text~strip~pos("        ") = 0 | text~length > 121 then return 0
  return (lines[i + 1] == "")
::method clause private
  use strict arg member, n, text
  return .ExecClause~new(member, n, text)
::method enters private                    -- does the clause call what comes next: a label of this member, or another exec
  use strict arg cur, next, line
  if next~member \== cur~member then return cur~names~hasItem(next~member)
  if next~label == "" then return .false
  if cur~names~hasItem(next~label) then return .true
  do l over self~around(cur); if l["names"]~hasItem(next~label) then return .true; end      -- (the test of a loop is made behind the last clause of its body)
  return .false
::method around private                     -- the loops a clause is in, the innermost first
  expose loops
  use strict arg c
  out = .array~new
  if c~line > 0 then do l over loops[c~member]; if c~line >= l["line"] & c~line <= l["end"] then out~append(l); end
  return out
::method hide private                      -- PROCEDURE: none of the caller's variables but those it exposes
  expose vars calls
  use strict arg cur
  new = .directory~new; open = .array~new
  do w over cur~rest; if w \== "EXPOSE" then open~append(w); end
  do n over vars~allIndexes; if self~exposed(n, open) then new[n] = vars[n]; end
  if calls~items > 0 then calls~lastItem[3] = open
  vars = new
::method exposed private
  use strict arg n, open
  do w over open; if n == w | (w~right(1) == "." & n~left(w~length) == w) then return .true; end
  return .false
::method comeBack private                  -- to the caller, with what was exposed
  expose vars value
  use strict arg c
  c[1]~values~append(.array~of("R", value))                                 -- what was given back counts as worked out by the caller
  if c[3] == .nil then do; if c[4] then vars = c[2]; return; end
  old = c[2]~copy
  do n over old~allIndexes; if self~exposed(n, c[3]) & \vars~hasIndex(n) then old~remove(n); end
  do n over vars~allIndexes; if self~exposed(n, c[3]) then old[n] = vars[n]; end
  vars = old
::method put private
  expose vars
  use strict arg name, v
  vars = vars~copy
  if name~right(1) == "." then do n over vars~allIndexes; if n~left(name~length) == name then vars~remove(n); end
  if v == .nil then vars~remove(name); else vars[name] = v
::method resolved private                  -- A.I with the value of I; .nil when it is not known
  expose vars
  use strict arg name
  p = name~pos("."); if p = 0 | p = name~length then return name
  out = name~left(p - 1)
  do t over name~substr(p + 1)~makeArray(".")
    if t == "" | t~left(1)~datatype("W") then out = out"."t
    else if vars~hasIndex(t) then out = out"."vars[t]
    else return .nil
  end
  return out
::method settleClause private              -- the clause is done, and next comes: what did it set?
  expose vars value
  use strict arg c, next
  ended = self~ended(c, next); sure = .true
  do k = ended~items to 1 by -1                                             -- what the loops printed behind it is theirs, the outermost last
    l = ended[k]
    if l["tail"] == .nil then sure = .false
    else if sure then do l["tail"] while c~values~items > 0; l["now"] = c~values~lastItem[2]; c~values~delete(c~values~items); end
  end
  value = ""; if c~values~items > 0 then value = c~values~lastItem[2]
  if \sure then value = .nil
  self~sets(c)
  self~count(c, next, ended)
  if value == .nil then value = ""
/* the loops whose pass ends with this clause, the innermost first */
::method ended private
  expose states
  use strict arg c, next
  out = .array~new
  if next == .nil | wordpos(c~verb, "RETURN EXIT SIGNAL") > 0 then return out
  if next~member \== c~member then return out
  skip = 0; name = ""; verb = c~verb
  if verb == "LEAVE" | verb == "ITERATE" then if c~rest~items > 0 then name = c~rest[1]
  waiting = (verb == "LEAVE" | verb == "ITERATE")
  do l over self~around(c)
    again = (next~line = l["line"] & next~verb == "DO")
    gone = (next~line < l["line"] | next~line > l["end"])
    if c~verb == "DO" & c~line = l["line"] then do                          -- (the DO itself: printed twice when the loop begins)
      if self~state(l) = 0 then leave
    end
    if waiting then do                                                      -- LEAVE and ITERATE give up the loops inside the one they mean
      if name \== "" & l["counter"] \== name then iterate
      waiting = .false
      if verb == "LEAVE" then iterate
    end
    if again then do; out~append(l); leave; end
    if \gone then leave
    out~append(l)
  end
  return out
::method state private
  expose states calls
  use strict arg l, new = .nil
  k = calls~items"."l["line"]; if new \== .nil then states[k] = new
  if states~hasIndex(k) then return states[k]
  return 0
::method count private                     -- the counters of the loops
  expose vars
  use strict arg c, next, ended
  do l over ended
    if next~line = l["line"] & next~verb == "DO" then self~state(l, 1)     -- (the next DO is this loop going on)
    if l["counter"] == "" then iterate
    v = .nil
    if l["given"] & l["tail"] \== .nil then v = l["now"]                   -- (with BY the record has the new value itself)
    else if vars~hasIndex(l["counter"]) & l["by"] \== .nil then if vars[l["counter"]]~datatype("N") then v = vars[l["counter"]] + l["by"]
    self~put(l["counter"], v)
  end
  if c~verb == "DO" & ended~items = 0 then do l over self~around(c)
    if l["line"] \= c~line then iterate
    if self~state(l) = 0 & l["counter"] \== "" then do                     -- it begins
      v = l["start"]; if v \== .nil then if \v~datatype("N") then if vars~hasIndex(v) then v = vars[v]; else v = .nil
      self~put(l["counter"], v)
    end
    if next \== .nil then if next~line = c~line & next~verb == "DO" then self~state(l, 1)
    else self~state(l, 0)
  end
  if next \== .nil then do l over self~around(c); if next~member == c~member & (next~line < l["line"] | next~line > l["end"]) then self~state(l, 0); end
::method sets private
  expose vars value
  use strict arg c
  select case c~verb
    when "=" then do
      name = c~target
      if name~pos(".") > 0 & name~right(1) \== "." then do
        full = self~resolved(name); name = .nil
        do v over c~values; if v[1] == "C" then do; if v[2]~pos(".") > 0 then if v[2]~left(v[2]~pos("."))~upper == c~target~left(c~target~pos(".")) then name = v[2]; leave; end; end
        if name == .nil then name = full
        if name == .nil then return
      end
      if c~values~items > 0 then self~put(name, value)
      self~outside(c)
    end
    when "PARSE" then do
      seen = .array~new; do v over c~values; if v[1] == ">" | v[1] == "." then seen~append(v[2]); end
      k = 0
      do w over c~rest
        k += 1; if w == "." then iterate
        name = self~resolved(w); if name == .nil then iterate
        if k <= seen~items & value \== .nil then self~put(name, seen[k]); else self~put(name, .nil)
      end
    end
    when "DO" then nop                                                     -- (see count)
    when "DROP" then do w over c~rest; name = self~resolved(w); if name \== .nil then self~put(name, .nil); end
    when "CALL" then do; if c~values~items > 0 & c~returned then self~put("RESULT", value); else self~put("RESULT", .nil); self~outside(c); end
    otherwise self~outside(c)
  end
::method outside private                   -- EXECIO ... STEM A. and OUTTRAP('A.') fill a stem where the record does not see it
  use strict arg c
  do s over c~strings
    t = s~upper~translate(" ", "()"); p = t~wordPos("STEM"); w = ""
    if p > 0 then w = t~word(p + 1)
    else if t~words = 1 & t~right(1) == "." then w = t~strip
    if w \== "" then self~put(w, .nil)
  end

/* One clause as the record has it: label, verb, what it sets and what it calls. */
::class ExecClause public
::attribute member get
::attribute line get
::attribute label get
::attribute verb get                       -- = PARSE DO DROP CALL RETURN EXIT ..., or COMMAND
::attribute target get
::attribute rest get                       -- the words behind the verb that are names
::attribute names get                      -- what it may call: N( and CALL N
::attribute strings get
::attribute values get
::method returned                          -- did a routine give something back
  expose values
  do v over values; if v[1] == "R" then return v[2] \== ""; end
  return values~items > 0
::method init
  expose member line label verb target rest names strings values
  use strict arg member, line, text
  label = ""; verb = ""; target = ""; rest = .array~new; names = .set~new; strings = .array~new; values = .array~new
  t = .array~new; do x over execScan(text, "")[1]; if x[1] \== "C" then t~append(.array~of(x[1], text~substr(x[2], x[3]), x[2])); end
  do i = 1 to t~items
    w = t[i][2]~upper
    if t[i][1] == "S" then do; s = t[i][2]~substr(2); strings~append(s~left(max(0, s~length - 1))); end
    if t[i][1] == "W" & i < t~items then if t[i + 1][2] == "(" & t[i + 1][3] = t[i][3] + w~length then names~put(w)
    if (t[i][1] == "W" | t[i][1] == "S") & i > 1 then if t[i - 1][2]~upper == "CALL" then names~put(w~strip("B", "'")~strip("B", '"'))
    if t[i][1] == "S" then do; s = w~strip("B", "'")~strip("B", '"')~strip; if wordpos(s~word(1), "RX REXX EX EXEC") > 0 then names~put(s~word(2)); if s~left(1) == "%" then names~put(s~word(1)~substr(2)); end
  end
  i = 1
  do while i <= t~items
    w = t[i][2]~upper
    if t[i][1] == "W" & i < t~items then if t[i + 1][2] == ":" then do; label = w; i += 2; iterate; end
    if t[i][1] == "W" & wordpos(w, "THEN ELSE OTHERWISE") > 0 then do; i += 1; iterate; end
    if w == ";" then do; i += 1; iterate; end
    if w == "DO" & i < t~items then if t[i + 1][2] == ";" & i + 1 < t~items then do; i += 2; iterate; end       -- (THEN DO; X = 1  is traced as one)
    leave
  end
  if i > t~items then return
  verb = t[i][2]~upper; if t[i][1] \== "W" then verb = "COMMAND"
  if t[i][1] == "W" & i < t~items then if t[i + 1][2] == "=" then do
    target = verb; verb = "="; return
  end
  words = .array~new; depth = 0; comma = 0
  do k = i + 1 to t~items
    w = t[k][2]~upper; if w == ";" then leave
    if w == "(" then depth += 1; else if w == ")" then depth -= 1
    else if t[k][1] == "W" & depth = 0 then words~append(w)
  end
  select case verb
    when "ARG", "PULL" then do; verb = "PARSE"; rest = words; end
    when "PARSE" then do
      if words~items > 0 then if words[1] == "UPPER" then words~delete(1)
      if words~items = 0 then return
      kind = words[1]; words~delete(1)
      if kind == "VAR" & words~items > 0 then words~delete(1)
      if kind == "VALUE" then do while words~items > 0; w = words[1]; words~delete(1); if w == "WITH" then leave; end
      rest = words
    end
    when "DO" then if i + 2 <= t~items then if t[i + 1][1] == "W" & t[i + 2][2] == "=" then target = t[i + 1][2]~upper
    when "DROP", "PROCEDURE", "LEAVE", "ITERATE" then rest = words
    otherwise nop
  end

/* The loops of a source, the innermost first: .Array of .Directory with
     line, end   the lines of DO and its END
     counter     its name or ""; start, by: a number, a name, or .nil when it is more than that
     given       .true with BY: what the record then shows behind a pass is the new value of the counter
     tail        how many values BREXX prints for it behind the last clause of a pass, or .nil when that is not known
     names       what its test may call
   Two DO on one line cannot be told apart by their line: for those nothing is known. */
::routine execLoops public
  use strict arg lines
  found = .array~new; open = .array~new; state = ""; head = .true; going = .false; n = 0
  do l over lines
    n += 1; scan = execScan(l, state); state = scan[2]; t = .array~new
    do x over scan[1]; if x[1] \== "C" then t~append(.array~of(x[1], l~substr(x[2], x[3])~upper, x[2])); end
    head = \going
    do i = 1 to t~items
      w = t[i][2]; next = ""; if i < t~items then next = t[i + 1][2]
      if t[i][1] == "W" & head & next \== "=" & next \== ":" then select
        when w == "SELECT" then open~append(.nil)
        when w == "END" & open~items > 0 then do; d = open~lastItem; if d \== .nil then d["end"] = n; open~delete(open~last); end
        when w == "DO" then do
          d = execLoop(t, i + 1); d["line"] = n; d["end"] = lines~items; open~append(d)
          if d["loop"] then found~append(d)
        end
        otherwise nop
      end
      head = (t[i][1] == "O" & (w == ";" | w == ":")) | (t[i][1] == "W" & wordpos(w, "THEN ELSE OTHERWISE") > 0)
    end
    going = .false; if t~items > 0 then going = (t~lastItem[2] == ",")
  end
  do a over found; do b over found; if a \== b & a["line"] = b["line"] then do; a["tail"] = .nil; a["start"] = .nil; a["by"] = .nil; end; end; end
  out = .array~new                                                          -- (a loop inside another begins later)
  do k = found~items to 1 by -1; out~append(found[k]); end
  return out
::routine execLoop
  use strict arg t, i
  d = .directory~new; d["counter"] = ""; d["start"] = .nil; d["by"] = 1; d["tail"] = 0; d["names"] = .set~new; d["loop"] = .false; d["given"] = .false
  part = ""; parts = .directory~new; order = ""
  if i + 1 <= t~items then if t[i][1] == "W" & t[i + 1][2] == "=" then do; d["counter"] = t[i][2]; part = "START"; order = part; parts[part] = .array~new; i += 2; end
  do k = i to t~items
    w = t[k][2]; if w == ";" then leave
    if t[k][1] == "W" & wordpos(w, "TO BY FOR WHILE UNTIL FOREVER") > 0 then do; part = w; order = order w; parts[part] = .array~new; iterate; end
    if part == "" then do; part = "COUNT"; order = part; parts[part] = .array~new; end
    parts[part]~append(t[k])
  end
  if order == "" then return d
  d["loop"] = .true
  if parts["START"] \== .nil then if parts["START"]~items = 1 then d["start"] = parts["START"][1][2]
  d["given"] = (parts["BY"] \== .nil); if d["given"] then do; d["by"] = .nil; if parts["TO"] == .nil then d["tail"] = .nil; end
  if wordpos("FOR", order) > 0 | wordpos("COUNT", order) > 0 then d["tail"] = .nil
  if wordpos("TO", order) > 0 & d["tail"] \== .nil then d["tail"] = 1
  do p over .array~of("WHILE", "UNTIL")
    if parts[p] == .nil then iterate
    if p == "UNTIL" then d["by"] = .nil                                     -- (the counter is not raised when UNTIL ends it)
    c = execCount(parts[p]); do x = 1 to parts[p]~items - 1; if parts[p][x + 1][2] == "(" then d["names"]~put(parts[p][x][2]); end
    if c == .nil | d["tail"] == .nil then d["tail"] = .nil; else d["tail"] = d["tail"] + c
  end
  return d
/* how many values TRACE I prints for a simple test: one for each operand and each operator; .nil for anything more */
::routine execCount
  use strict arg t
  n = 0; before = "O"; at = 0
  do x over t
    if x[1] == "O" then do
      if x[2] == "(" | x[2] == ")" then return .nil
      if before == "O" then do; if x[3] \= at | at = 0 then return .nil; end
      else n += 1
      before = "O"
    end
    else do
      if before \== "O" then return .nil
      n += 1; if x[1] == "W" & x[2]~pos(".") > 0 then n += 1
      before = "T"
    end
    at = x[3] + x[2]~length
  end
  return n

::routine execPlainLine private
  use strict arg l
  return l~changeStr("c2ac"x, "\")~changeStr("ac"x, "\")
