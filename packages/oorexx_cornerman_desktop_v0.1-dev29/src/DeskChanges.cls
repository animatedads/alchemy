/* DeskChanges.cls -- Cornerman desktop: changes to files that an agent suggests and the person applies (CH01-CH12).
 * The agent has no tool that writes. It writes the change in its answer:
 *     @@CHANGE path/in/the/folder        @@NEW path/in/the/folder
 *     @@FIND                             the whole new file
 *     whole lines, as they are now       @@END
 *     @@WITH
 *     the lines to put there
 *     @@END                              (@@FIND and @@WITH may come again before @@END)
 * read    an answer into its words and its changes
 * check   a change against the file as it is now: what it would become, or why not. Nothing is guessed.
 * apply, undo  the only two places in the app that write to the person's folder
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::class DeskChange public
::constant module_version "0.1-dev29"
::constant module_lastChanged "2026-12-29"
::attribute kind                         -- CHANGE NEW
::attribute path                         -- as the agent wrote it, inside the folder
::attribute edits                        -- .array of .array(lines to find, lines to put)
::attribute content                      -- NEW: its lines
::attribute problem                      -- "" or why it cannot be applied
::attribute note                         -- something to know before applying
::attribute before                       -- the file when it was checked (.nil: there was none)
::attribute after                        -- what it would become
::method init
  expose kind path edits content problem note before after
  use strict arg kind, path
  edits = .array~new; content = .array~new; problem = "Not checked yet."; note = ""; before = .nil; after = ""

::class DeskChanges public
::constant module_version "0.1-dev29"
::constant module_lastChanged "2026-12-29"
::constant LIMIT 2000000                  -- bytes: a larger file is not one to change by a talk
::attribute home get                      -- where the files as they were are kept
::method init
  expose home real
  use strict arg home
  real = .stringTable~new
  if \SysIsFileDirectory(home) then do; call SysMkDir home; call ownerOnly home; end
/* ---- reading an answer ---- an array of .array(TEXT, words) .array(CHANGE, its own text) .array(BROKEN, its text, why) */
::method read class
  use strict arg answer
  out = .array~new
  lines = answer~changeStr("0d"x, "")~makeArray("0a"x)
  words = .array~new; i = 1
  do while i <= lines~items
    w = lines[i]~strip~word(1)
    if wordPos(w, "@@CHANGE @@NEW @@RULE @@DECISION @@POLICY @@MATTER") = 0 then do; words~append(lines[i]); i = i + 1; iterate; end
    last = 0
    do j = i + 1 to lines~items
      k = lines[j]~strip
      if k == "@@END" then do; last = j; leave; end
      if wordPos(k~word(1), "@@CHANGE @@NEW @@RULE @@DECISION @@POLICY @@MATTER") > 0 then leave
    end
    stop = last; if last = 0 then stop = j - 1       -- (never closed: up to the next one, or the end)
    fenced = .false
    if words~items > 0 then if words~lastItem~strip~left(3) == "```" then fenced = .true
    if fenced & last > 0 & last < lines~items then if lines[last + 1]~strip == "```" then do; words~delete(words~last); stop = last + 1; end
    call flush
    part = lines~section(i, max(last, stop) - i + 1)
    if last > 0 then part = lines~section(i, last - i + 1)
    text = part~makeString("L", "0a"x)
    if last = 0 then out~append(.array~of("BROKEN", text, "it has no end"))
    else if wordPos(w, "@@RULE @@DECISION @@POLICY @@MATTER") > 0 then out~append(.array~of("RULE", text))      -- for Cornerman, not for a file (DeskPut.cls)
    else do
      c = self~parse(text)
      if c~isA(.string) then out~append(.array~of("BROKEN", text, c)); else out~append(.array~of("CHANGE", text))
    end
    i = stop + 1
  end
  call flush
  return out
flush:
  t = words~makeString("L", "0a"x)
  if t~strip~strip("B", "0a"x)~strip \== "" then out~append(.array~of("TEXT", t))
  words = .array~new
  return
/* a file that Cornerman gives goes in as Cornerman wrote it: the agent says only where, with one line "@@CORNERMAN name" in a
 * new file. files: name to text. Answers the change whole, or a string that begins "?" and says why not. */
::method fillIn class
  use strict arg text, files
  lines = text~makeArray("0a"x); at = 0; other = 0
  do i = 2 to lines~items
    l = lines[i]~strip
    if l~word(1) == "@@CORNERMAN" then at = i; else if l \== "" & l \== "@@END" then other = other + 1
  end
  if at = 0 then return text
  name = lines[at]~strip~subWord(2)
  if lines[1]~strip~word(1) \== "@@NEW" | other > 0 then return "?a file from Cornerman can only be a new file of its own"
  if files[name] == .nil then return "?the text of" name "from your Cornerman is not here any more. Get the code again under Decisions"
  return lines[1] || "0a"x || files[name] || "0a"x || "@@END"
/* one change from its own text, or a string saying what is wrong with the form */
::method parse class
  use strict arg text
  lines = text~makeArray("0a"x)
  parse value lines[1]~strip with "@@" kind path
  path = path~strip~strip("B", "`")
  if path == "" then return "it names no file"
  c = .DeskChange~new(kind, path)
  if kind == "NEW" then do
    do i = 2 to lines~items - 1
      if wordPos(lines[i]~strip, "@@FIND @@WITH") > 0 then return "a new file has nothing to find"
      c~content~append(lines[i])
    end
    return c
  end
  mode = ""; find = .array~new; with = .array~new
  do i = 2 to lines~items
    l = lines[i]; s = l~strip
    select
      when s == "@@FIND" | s == "@@END" then do
        if mode == "FIND" then return "it says what to find and not what to put there"
        if mode == "WITH" then c~edits~append(.array~of(find, with))
        find = .array~new; with = .array~new; mode = "FIND"
        if s == "@@END" then leave
      end
      when s == "@@WITH" then do
        if mode \== "FIND" then return "it says what to put and not where"
        mode = "WITH"
      end
      when mode == "FIND" then find~append(l)
      when mode == "WITH" then with~append(l)
      when s == "" then nop
      otherwise return "there is text before the first @@FIND"
    end
  end
  if c~edits~items = 0 then return "it changes nothing"
  return c
/* ---- checking ---- sets problem, note, before, after; answers .true when it may be applied */
::method check unguarded
  use strict arg c, folder, keepOut, rulesKnown = .true
  c~problem = ""; c~note = ""; c~before = .nil; c~after = ""
  why = self~placeProblem(c, folder, keepOut)
  if why \== "" then return self~no(c, why)
  file = folder"/"c~path
  nl = "0a"x
  if c~kind == "NEW" then do
    if SysFileExists(file) then return self~no(c, "There is a file of that name already.")
    after = c~content~makeString("L", nl)
    if c~content~items > 0 then after = after || nl
    if after~pos("00"x) > 0 then return self~no(c, "It is not text.")
  end
  else do
    if \SysFileExists(file) then return self~no(c, "There is no such file.")
    if \SysIsFile(file) then return self~no(c, "That is not an ordinary file.")
    if stream(file, "C", "QUERY SIZE") > self~LIMIT then return self~no(c, "The file is too large to change here.")
    old = bytesOf(file)
    if old == .nil then return self~no(c, "The file cannot be read.")
    if old~pos("00"x) > 0 then return self~no(c, "That is not a text file.")
    ends = old~countStr(nl); crlf = old~countStr("0d0a"x)
    if crlf > 0 & crlf \= ends then return self~no(c, "The file mixes two kinds of line end, so the place cannot be found safely.")
    if crlf > 0 | old~pos("0d"x) = 0 then t = old~changeStr("0d0a"x, nl)
    else return self~no(c, "The file has line ends of an old kind.")
    new = self~edited(t, c)
    if new == .nil then return .false                  -- (it has set the reason)
    if crlf > 0 then new = new~changeStr(nl, "0d0a"x)
    if new == old then return self~no(c, "The file is already like that.")
    c~before = old; after = new
  end
  c~after = after
  if \rulesKnown then c~note = "Your ""never go here"" rules could not be read, so this was not checked against them."
  if wordPos(c~path~substr(c~path~lastPos(".") + 1)~lower, "rex cls rexx") > 0 then do
    e = rexxError(after~changeStr("0d0a"x, nl)~makeArray(nl))
    if e \== "" then c~note = strip(c~note "It would not compile." e)
  end
  return .true
::method no private unguarded
  use strict arg c, why
  c~problem = why
  return .false
/* the edits, each found once in the text as it is, put in from the last to the first */
::method edited private unguarded
  use strict arg t, c
  nl = "0a"x
  final = t~right(1) == nl & t \== ""
  if final then t = t~left(t~length - 1)
  t = nl || t || nl
  spots = .array~new
  do e over c~edits
    if e[1]~items = 0 then do; self~no(c, "It does not say which lines to change."); return .nil; end
    f = nl || e[1]~makeString("L", nl) || nl
    p = t~pos(f)
    first = e[1][1]~strip; if first == "" then first = "a blank line"
    if p = 0 then do; self~no(c, "The lines to change are not in the file. They begin:" first~left(80)~strip); return .nil; end
    if t~pos(f, p + 1) > 0 then do; self~no(c, "The lines to change are in the file more than once. They begin:" first~left(80)~strip); return .nil; end
    s = .array~of(p + 1, f~length - 2, e[2])           -- where they start, how long they are, what goes there
    do o over spots
      if s[1] <= o[1] + o[2] & o[1] <= s[1] + s[2] then do; self~no(c, "Two of its parts change the same lines."); return .nil; end
    end
    spots~append(s)
  end
  do s over spots~sortWith(.DeskLastFirst~new)
    if s[3]~items = 0 then t = t~delStr(s[1], s[2] + 1)
    else t = t~left(s[1] - 1) || s[3]~makeString("L", nl) || t~substr(s[1] + s[2])
  end
  t = t~substr(2)                                       -- the blank put in front; the one behind is the last line's end
  if \final & t \== "" then t = t~left(t~length - 1)
  return t
/* "" when the path is one that may be written, else why not */
::method placeProblem private unguarded
  use strict arg c, folder, keepOut
  p = c~path
  if folder == "" then return "No working folder is chosen."
  do while p~left(2) == "./"; p = p~substr(3); end
  if p~verify(xrange("00"x, "1f"x) || "7f"x, "M") > 0 then return "Its name has characters a file name should not have."
  if p~left(1) == "/" | p~left(1) == "~" | p~pos("\") > 0 | p~substr(2, 1) == ":" then return "It is outside the working folder."
  parts = p~makeArray("/")
  at = folder
  do n over parts
    if n == ".." then return "It is outside the working folder."
    if n == "" | n == "." then return "Its name is not a plain path."
    if n~lower == ".git" then return "Git's own folder is never changed from here."
    at = at"/"n
    if SysIsFileLink(at) then return "It goes through a link," n || ", which may lead out of the folder."
  end
  c~path = p
  full = self~realOf(folder)"/"p
  do k over keepOut
    q = k["path"]
    if q == .nil then iterate
    do way over .array~of(self~homed(q), self~realOf(self~homed(q)))
      way = way~strip("T", "/")
      do f over .array~of(full, folder"/"p)
        if f == way | f~left(way~length + 1) == way"/" then return "You said never to go into" q || "."
      end
    end
  end
  return ""
::method homed private unguarded
  use strict arg q
  if q == "~" | q~left(2) == "~/" then return value("HOME", , "ENVIRONMENT") || q~substr(2)
  return q
::method realOf private unguarded             -- where a folder is with its links followed; as given when it cannot be asked
  expose real
  use strict arg f
  if real~hasIndex(f) then return real[f]
  real[f] = f
  if .RexxInfo~platform~caselessPos("WINDOWS") > 0 | \SysIsFileDirectory(f) then return f
  out = .array~new; err = .array~new
  address system "cd '" || f~changeStr("'", "'\''") || "' && pwd -P" with output using (out) error using (err)
  if out~items = 1 then if out[1]~left(1) == "/" then real[f] = out[1]
  return real[f]
/* ---- the two that write ---- each answers "" or why it was not done */
::method apply unguarded
  expose home
  use strict arg c, folder, keepOut, rulesKnown, key
  shown = c~before; would = c~after
  if \self~check(c, folder, keepOut, rulesKnown) then return c~problem
  if \same(c~before, shown) | c~after \== would then return "The file has changed since this was shown. It is shown here as it is now: apply it if it is still right."
  file = folder"/"c~path
  box = self~boxOf(key)
  call SysMkDir box; call ownerOnly box
  made = .array~new
  if c~before == .nil then do
    d = folder; parts = c~path~makeArray("/")
    do i = 1 to parts~items - 1
      d = d"/"parts[i]
      if \SysIsFileDirectory(d) then made~append(d)
    end
  end
  info = "file" || "09"x || fold(file) || "0a"x || "kind" || "09"x || c~kind || "0a"x
  do d over made; info = info || "made" || "09"x || fold(d) || "0a"x; end
  if c~before \== .nil then if \written(box"/before", c~before) then return "The file as it is now could not be kept first, so nothing was changed. Is the disk full?"
  if \written(box"/after", c~after) | \written(box"/info", info) then return "The file as it is now could not be kept first, so nothing was changed. Is the disk full?"
  do d over made
    if SysMkDir(d) \= 0 then return "The folder for it could not be made."
  end
  if written(file, c~after) then return ""
  /* not written, or not whole: as it was */
  if c~before == .nil then do; call SysFileDelete file; do i = made~items to 1 by -1; call SysRmDir made[i]; end; back = \SysFileExists(file); end
  else back = same(bytesOf(file), c~before)
  if \back then back = written(file, c~before)
  if back then return "It could not be written, so the file was left as it was."
  return "It could not be written, and the file could not be put back. The file as it was is" box"/before"
::method undo unguarded
  use strict arg key
  box = self~boxOf(key)
  info = bytesOf(box"/info"); after = bytesOf(box"/after")
  if info == .nil | after == .nil then return "What was there before is no longer kept."
  file = ""; kind = ""; made = .array~new
  do l over info~makeArray("0a"x)
    parse var l k "09"x v
    if k == "file" then file = unfold(v); if k == "kind" then kind = v; if k == "made" then made~append(unfold(v))
  end
  if file == "" then return "What was there before is no longer kept."
  if SysIsFileLink(file) then return "The file is now a link, so it was left alone."
  if \same(bytesOf(file), after) then return "The file has changed since, so it was left as it is now."
  if kind == "NEW" then do
    if SysFileDelete(file) \= 0 then return "The file could not be removed."
    do i = made~items to 1 by -1; call SysRmDir made[i]; end     -- (one with something in it stays)
    return ""
  end
  before = bytesOf(box"/before")
  if before == .nil then return "What was there before is no longer kept."
  if written(file, before) then return ""
  if written(file, after) then return "It could not be put back, so the file was left as it is now."
  return "It could not be put back. The file as it was is" box"/before"
::method boxOf private unguarded
  expose home
  use strict arg key
  if verify(key, "0123456789-") > 0 | key == "" then raise syntax 93.900 array("not a change's key:" key)
  return home"/"key
/* what was applied, for showing it again: .array(before, after), or .nil */
::method kept unguarded
  use strict arg key
  b = self~boxOf(key)
  a = bytesOf(b"/after")
  if a == .nil then return .nil
  return .array~of(bytesOf(b"/before"), a)

::class DeskLastFirst subclass Comparator
::method compare
  use strict arg a, b
  return b[1] - a[1]

/* ---- the difference of two texts, as rows .array(sign, text): " " the same, - gone, + new, @ lines left out ----
 * Myers' shortest script (1986), over the part between the first and the last line that differ. */
::routine deskDiff public
  use strict arg before, after, around = 2
  a = .array~new; if before \== .nil then a = before~changeStr("0d"x, "")~makeArray("0a"x)
  b = after~changeStr("0d"x, "")~makeArray("0a"x)
  h = 0
  do while h < a~items & h < b~items; if a[h + 1] \== b[h + 1] then leave; h = h + 1; end
  t = 0
  do while t < a~items - h & t < b~items - h; if a[a~items - t] \== b[b~items - t] then leave; t = t + 1; end
  rows = .array~new
  do i = 1 to h; rows~append(.array~of(" ", a[i])); end
  rows~appendAll(shortest(a~section(h + 1, a~items - h - t), b~section(h + 1, b~items - h - t)))
  do i = a~items - t + 1 to a~items; rows~append(.array~of(" ", a[i])); end
  keep = .array~new
  do i = 1 to rows~items
    if rows[i][1] == " " then iterate
    do j = max(1, i - around) to min(rows~items, i + around); keep[j] = 1; end
  end
  out = .array~new; gap = .false
  do i = 1 to rows~items
    if keep~hasIndex(i) then do
      if gap then out~append(.array~of("@", ""))
      gap = .false; out~append(rows[i])
    end
    else gap = .true
  end
  if gap & out~items > 0 then out~append(.array~of("@", ""))
  return out
::routine shortest
  use strict arg a, b
  n = a~items; m = b~items; out = .array~new
  if n = 0 | m = 0 then d = -1
  else do
    trace = .array~new; v = .table~new; v[1] = 0; found = .false
    do d = 0 to min(n + m, 500)
      trace~append(v~copy)
      do k = -d to d by 2
        if k = -d then x = v[k + 1]
        else if k = d then x = v[k - 1] + 1
        else if v[k - 1] < v[k + 1] then x = v[k + 1]
        else x = v[k - 1] + 1
        y = x - k
        do while x < n & y < m; if a[x + 1] \== b[y + 1] then leave; x = x + 1; y = y + 1; end
        v[k] = x
        if x >= n & y >= m then do; found = .true; leave d; end
      end
    end
    if \found then d = -1
  end
  if d < 0 then do                            -- nothing in common, or too much to work out: all of one, then the other
    do l over a; out~append(.array~of("-", l)); end
    do l over b; out~append(.array~of("+", l)); end
    return out
  end
  x = n; y = m
  do e = d to 1 by -1
    v = trace[e + 1]; k = x - y
    if k = -e then pk = k + 1
    else if k = e then pk = k - 1
    else if v[k - 1] < v[k + 1] then pk = k + 1
    else pk = k - 1
    px = v[pk]; py = px - pk
    do while x > px & y > py; out~append(.array~of(" ", a[x])); x = x - 1; y = y - 1; end
    if x = px then do; out~append(.array~of("+", b[y])); y = y - 1; end
    else do; out~append(.array~of("-", a[x])); x = x - 1; end
  end
  do while x > 0 & y > 0; out~append(.array~of(" ", a[x])); x = x - 1; y = y - 1; end
  back = .array~new
  do i = out~items to 1 by -1; back~append(out[i]); end
  return back

::routine same public
  use strict arg a, b
  if a == .nil | b == .nil then return a == .nil & b == .nil
  return a == b
::routine bytesOf public                    -- a file's bytes, or .nil
  use strict arg file
  if \SysIsFile(file) then return .nil
  s = .stream~new(file)
  if s~open("read shared") \== "READY:" then return .nil
  n = s~chars; t = ""
  if n > 0 then t = s~charIn(1, n)
  s~close
  return t
/* in place, so the file keeps its permissions and its owner; read back, because a full disk does not say so */
::routine written public
  use strict arg file, text
  s = .stream~new(file)
  if s~open("write replace") \== "READY:" then return .false
  if text \== "" then s~charOut(text)
  s~close
  return same(bytesOf(file), text)
::requires "DeskStore.cls"
::requires "DeskTools.cls"
