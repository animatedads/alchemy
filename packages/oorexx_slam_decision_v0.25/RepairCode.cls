/* RepairCode.cls -- fix the formatting of a code block, never its code.
 *
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  Written: 2026-12-21.
 *
 *  CodeRepair~repair(text [, language]) -> Directory text, edits, hang_on,
 *  valid, language. text is one code block (fenced or not), or a reply
 *  holding fenced blocks: each block is fixed and the prose around it kept.
 *
 *  What changes, and nothing else:
 *   - fences: an unclosed fence closed; a fence lengthened when the code
 *     holds a fence line; a language tag added when the code shows one.
 *   - characters a chat or word processor put into code, outside strings
 *     and comments only: curly quotes to straight, en and em dashes to '-',
 *     no-break spaces to spaces, zero-width characters removed.
 *   - whitespace: trailing spaces, mixed line ends (to the majority), a
 *     final newline, leading tabs mixed with spaces.
 *   - indentation: Python by its block structure; C-family by brace depth.
 *  Proof: the code's tokens before and after are the same, apart from the
 *  character fixes recorded; Python's indentation is checked by its rules
 *  (PyIndent~check). A block whose structure cannot be known (flat Python,
 *  unbalanced braces) is not re-indented: AMBIGUOUS or REFUSED with why.
 *
 *  Edit codes: FENCE_CLOSED FENCE_LENGTHENED LANGUAGE_TAG_ADDED
 *  SMART_QUOTES_STRAIGHTENED DASH_TO_MINUS NBSP_TO_SPACE ZERO_WIDTH_REMOVED
 *  TRAILING_SPACE_REMOVED LINE_ENDS_UNIFIED FINAL_NEWLINE_ADDED
 *  TABS_TO_SPACES INDENT_NORMALISED INDENT_SNAPPED DEDENT_SNAPPED*
 *  REINDENTED_BY_BRACES UNBALANCED_BRACES* NOT_REINDENTED*
 *  LANGUAGE_UNCLEAR* (several languages read; only whitespace touched; the
 *  result carries a question) CODE_NOT_VALID! (the layout is fixed but the
 *  code is not valid in its language; SLAM does not rewrite code)
 *  (* sets AMBIGUOUS, ! sets INVALID_CODE)
 */
::requires "ShellParse.cls"
::requires "RepairJson.cls"

::class CodeRepair public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"

::method family class
  use strict arg tag
  t = tag~lower
  select
    when wordpos(t, "py python python3 py3") > 0 then return "python"
    when wordpos(t, "sh bash zsh ksh shell console") > 0 then return "shell"
    when wordpos(t, "c h cpp c++ cc cxx hpp java js javascript jsx mjs ts typescript tsx cs csharp c# go golang rust rs swift kotlin kt php scala dart") > 0 then return "brace"
    when t == "" then return ""
    otherwise return "other"
  end

/* a guess from the code itself, only when it is clear */
::method detect class
  use strict arg code
  lines = code~makeArray("0a"x)
  py = 0; br = 0
  do l over lines
    s = l~strip
    if s~left(4) == "def " | s~left(6) == "class " & s~right(1) == ":" | s~left(7) == "import " | s~left(5) == "from " & s~pos(" import ") > 0 then py = py + 1
    if s~right(1) == ":" & wordpos(s~word(1), "if elif else: for while try: except finally: with def class") > 0 then py = py + 1
    if s~right(1) == "{" | s == "}" | s~right(1) == ";" then br = br + 1
  end
  if py >= 2 & br = 0 then return "python"
  if br >= 3 & py = 0 then return "brace"
  return ""

/* what each language family shows in the code: family -> the markers seen */
::method evidence class
  use strict arg code
  ev = .directory~new
  ev["brace"] = .array~new; ev["shell"] = .array~new; ev["python"] = .array~new
  lines = code~makeArray("0a"x)
  semi = 0; braces = 0; ifp = 0
  sh = .set~new
  py = 0
  java = ""
  do l over lines
    s = l~strip
    if s~right(1) == ";" then semi = semi + 1
    if s~right(1) == "{" | s~left(1) == "}" then braces = braces + 1
    if s~left(3) == "if(" | s~left(4) == "if (" then ifp = ifp + 1
    do w over s~translate("  ", ";{")~space~makeArray(" ")
      if wordpos(w, "echo fi then done esac elif") > 0 then sh~put(w)
    end
    if s~left(9) == "#!/bin/sh" | s~left(11) == "#!/bin/bash" | s~left(14) == "#!/usr/bin/env" then sh~put("#!")
    if s~pos("$(") > 0 | s~pos("${") > 0 | s~pos("[[ ") > 0 then sh~put("$( ${ [[")
    if (s~left(4) == "def " | s~left(6) == "class " | s~left(7) == "import ") & s~right(1) \== ";" & s~right(1) \== "{" then py = py + 1
    if s~pos("System.out.print") > 0 then java = java "System.out.println (Java)"
    else if s~caselessPos("system.out.print") > 0 then java = java "system.out.println (Java, which spells the class System)"
  end
  if code~pos("/*") > 0 & code~pos("*/") > 0 then ev["brace"]~append("/* */ comments")
  if braces > 0 then ev["brace"]~append("braces")
  if semi > 0 then ev["brace"]~append("';' line ends")
  if ifp > 0 then ev["brace"]~append("if (...)")
  if java \== "" then ev["brace"]~append(java~strip)
  if sh~items > 0 then ev["shell"]~append(sh~allItems~sort~makeString("L", ", "))
  if py > 0 then ev["python"]~append("def/class/import")
  return ev

::method repair class
  use strict arg text, language = ""
  out = .directory~new
  out["edits"] = .array~new
  edits = out["edits"]
  hang = ""
  blocks = .CodeBlocks~new(text)
  if blocks~fenced = 0 then do
    r = .CodeFixer~new(text, language, edits)~run
    res = r["code"]
    out["language"] = r["family"]
    hang = r["hang"]
  end
  else do
    res = ""
    do b over blocks~parts
      if \b["code"] then do
        res = res || b["text"]
        iterate
      end
      tag = b["tag"]
      if language \== "" & tag == "" then tag = language
      r = .CodeFixer~new(b["text"], tag, edits)~run
      if hang == "" | r["hang"] == "REFUSED" then if r["hang"] \== "" then hang = r["hang"]
      out["language"] = r["family"]
      code = r["code"]
      if tag == "" & r["tag"] \== "" then do
        tag = r["tag"]
        edits~append(.RepairEdit~make("LANGUAGE_TAG_ADDED", b["line"], "the code reads as" r["family"] || ": fence tagged" tag))
      end
      fence = b["fence"]
      need = 3
      do l over code~makeArray("0a"x)
        s = l~strip
        if s~left(3) == "```" then do
          bt = s~verify("`") - 1
          if bt < 0 then bt = s~length
          need = max(need, bt + 1)
        end
      end
      if need > fence~length & fence~left(1) == "`" then do
        edits~append(.RepairEdit~make("FENCE_LENGTHENED", b["line"], "the code holds a fence line: fence made" need "backticks"))
        fence = "`"~copies(need)
      end
      if \b["closed"] then edits~append(.RepairEdit~make("FENCE_CLOSED", b["line"], "the code block was not closed"))
      if code~right(1) \== "0a"x then code = code || "0a"x
      res = res || b["indent"] || fence || tag || "0a"x || code || b["indent"] || fence
      if b["after"] \== "" then res = res || b["after"]
    end
  end
  do e over edits
    if e["code"]~right(1) == "*" then do
      if hang == "" | hang == "INVALID_CODE" then hang = "AMBIGUOUS"
      e["code"] = e["code"]~left(e["code"]~length - 1)
    end
    else if e["code"]~right(1) == "!" then do
      if hang == "" then hang = "INVALID_CODE"
      e["code"] = e["code"]~left(e["code"]~length - 1)
    end
    if e~hasIndex("question") then out["question"] = e["question"]
  end
  out["valid"] = (edits~items = 0)
  if hang == "REFUSED" then out["text"] = text
  else out["text"] = res
  out["hang_on"] = hang
  return out


/* a reply cut into prose and fenced code blocks */
::class CodeBlocks
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::attribute parts get
::attribute fenced get

::method init
  expose parts fenced
  use strict arg text
  parts = .array~new; fenced = 0
  lines = text~makeArray("0a"x)
  prose = ""
  k = 1
  do while k <= lines~items
    l = lines[k]
    s = l~strip("B", "0d"x)~strip("L")
    if s~left(3) == "```" | s~left(3) == "~~~" then do
      fch = s~left(1)
      flen = s~verify(fch) - 1
      if flen < 0 then flen = s~length
      tag = s~substr(flen + 1)~strip
      indent = l~left(l~length - s~length)
      if prose \== "" then parts~append(self~piece(.false, prose))
      prose = ""
      code = ""
      closed = .false
      start = k
      k = k + 1
      do while k <= lines~items
        c = lines[k]
        cs = c~strip(, " " || "090d"x)
        if cs~left(flen) == fch~copies(flen) & cs~verify(fch) = 0 & cs~length >= flen then do
          closed = .true
          leave
        end
        code = code || c || "0a"x
        k = k + 1
      end
      d = self~piece(.true, code)
      d["tag"] = tag; d["fence"] = fch~copies(flen); d["closed"] = closed
      d["line"] = start; d["indent"] = indent; d["after"] = ""
      if k < lines~items then d["after"] = "0a"x
      parts~append(d)
      fenced = fenced + 1
      k = k + 1
      iterate
    end
    prose = prose || l
    if k < lines~items then prose = prose || "0a"x
    k = k + 1
  end
  if prose \== "" then parts~append(self~piece(.false, prose))

::method piece
  use strict arg isCode, text
  d = .directory~new
  d["code"] = isCode; d["text"] = text
  return d


/* one block of code: characters, whitespace, indentation */
::class CodeFixer
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"

::method init
  expose code lang edits
  use strict arg code, lang, edits

::method note
  expose edits
  use strict arg code, line, what
  edits~append(.RepairEdit~make(code, line, what))

::method run
  expose code lang edits
  r = .directory~new
  fam = .CodeRepair~family(lang)
  tag = ""
  if fam == "" then do
    ev = .CodeRepair~evidence(code)
    seen = .array~new
    do f over .array~of("brace", "shell", "python")
      if ev[f]~items > 0 then seen~append(f)
    end
    if seen~items >= 2 then do
      names = .directory~new
      names["brace"] = "C-family"; names["shell"] = "shell"; names["python"] = "Python"
      list = ""
      ask = ""
      do f over seen
        if list \== "" then list = list || "; "
        list = list || names[f] "(" || ev[f]~makeString("L", ", ") || ")"
        if ask \== "" then ask = ask "or"
        ask = ask names[f]
      end
      verdicts = self~verdicts(code, seen)
      self~note("LANGUAGE_UNCLEAR*", 1, "the code reads as" list || "." verdicts "Only whitespace was touched.")
      edits[edits~items]["question"] = "Which language is this code block:" ask~strip || "?"
      fam = "other"
    end
    else do
      fam = .CodeRepair~detect(code)
      if fam == "python" then tag = "python"
      if fam == "" & seen~items = 1 then if seen[1] == "shell" then do
        fam = "shell"
        tag = "bash"
      end
    end
  end
  r["family"] = fam; r["tag"] = tag; r["hang"] = ""
  c = code
  /* line ends */
  crlf = c~countStr("0d0a"x)
  lf = c~countStr("0a"x) - crlf
  if crlf > 0 & lf > 0 then do
    self~note("LINE_ENDS_UNIFIED", 1, crlf "CRLF and" lf "LF line ends: all made LF")
    c = c~changeStr("0d0a"x, "0a"x)
  end
  else if crlf > 0 then c = c~changeStr("0d0a"x, "0a"x)
  /* characters outside strings and comments */
  c = self~characters(c, fam)
  before = .CodeTokens~list(c, fam)
  /* trailing spaces */
  /* makeArray drops the empty piece after a final newline */
  lines = c~makeArray("0a"x)
  trail = 0
  inside = self~stringLines(lines, fam)
  do k = 1 to lines~items
    l = lines[k]
    if inside~hasIndex(k) then iterate
    s = l~strip("T", " ")~strip("T", "09"x)~strip("T", " ")
    if s \== l then do
      trail = trail + 1
      lines[k] = s
    end
  end
  if trail > 0 then self~note("TRAILING_SPACE_REMOVED", 1, trail "line(s)")
  /* indentation */
  select
    when fam == "python" then do
      ind = .PyIndent~new(lines)
      res = ind~reindent
      if res == .nil then do
        self~note("NOT_REINDENTED*", ind~line, "indentation left as written:" ind~why)
        r["hang"] = ""
      end
      else do
        do e over ind~notes
          self~note(e[1], e[2], e[3])
        end
        lines = res
      end
    end
    when fam == "brace" then do
      bi = .BraceIndent~new(lines)
      res = bi~reindent
      if res == .nil then self~note("UNBALANCED_BRACES*", bi~line, bi~why || ": indentation left as written")
      else if bi~changed > 0 then do
        self~note("REINDENTED_BY_BRACES", 1, bi~changed "line(s) re-indented to brace depth (" || bi~unit "spaces a level)")
        lines = res
      end
    end
    otherwise do
      /* leading tabs mixed with spaces: tabs to the file's unit */
      mixed = 0
      do l over lines
        lead = l~left(l~length - l~strip("L")~length)
        if lead~pos("09"x) > 0 & lead~pos(" ") > 0 then mixed = mixed + 1
      end
      if mixed > 0 then do
        do k = 1 to lines~items
          l = lines[k]
          lead = l~left(l~length - l~strip("L")~length)
          lines[k] = lead~changeStr("09"x, "    ") || l~strip("L")
        end
        self~note("TABS_TO_SPACES", 1, "leading tabs written as 4 spaces (" || mixed "line(s) mixed them)")
      end
    end
  end
  if fam == "shell" then do
    why = self~shellCheck(lines~makeString("L", "0a"x))
    if why \== "" then self~note("CODE_NOT_VALID!", 1, "not valid shell:" why || ". SLAM fixes layout, not code.")
  end
  out = lines~makeString("L", "0a"x)
  if lines~items > 0 then do
    if code~right(1) \== "0a"x then self~note("FINAL_NEWLINE_ADDED", lines~items, "a newline added at the end")
    out = out || "0a"x
  end
  /* the proof: same tokens */
  after = .CodeTokens~list(out, fam)
  if after \== before then do
    k = 1
    do while k <= min(after~length, before~length)
      if after~substr(k, 1) \== before~substr(k, 1) then leave
      k = k + 1
    end
    self~note("NO_FIX", 1, "the tokens changed near '" || before~substr(max(1, k - 30), 60)~changeStr("0a"x, " ") || "'; the block is returned as written")
    r["hang"] = "REFUSED"
    r["code"] = code
    return r
  end
  r["code"] = out
  return r

/* what each candidate language's check says, where SLAM has one */
::method verdicts
  use strict arg code, fams
  out = ""
  do f over fams
    select
      when f == "shell" then do
        why = self~shellCheck(code)
        if why == "" then out = out "As shell it parses."
        else out = out "As shell it does not parse:" why || "."
      end
      when f == "python" then do
        why = .PyIndent~check(code~makeArray("0a"x))
        if why == "" then out = out "As Python its indentation is valid."
        else out = out "As Python:" why || "."
      end
      otherwise do
        lv = .BraceIndent~new(code~makeArray("0a"x))~levels
        if lv == .nil then out = out "As C-family the braces do not balance."
        else out = out "As C-family the braces balance (no C parser here to check the rest)."
      end
    end
  end
  return out~strip

/* "" when the shell sector's parser reads the text, else why */
::method shellCheck
  use strict arg text
  signal on syntax name bad
  .ShellParser~new~parse(text)
  return ""
bad:
  c = condition("O")
  m = c~additional
  if m \== .nil then if m~items > 0 then return m[1]
  return c~message

/* the lines whose end lies inside a multi-line string: their trailing
   space is data */
::method stringLines
  use strict arg lines, fam
  inside = .set~new
  q = ""
  do k = 1 to lines~items
    l = lines[k]
    j = 1
    n = l~length
    do while j <= n
      ch = l~substr(j, 1)
      if q \== "" then do
        if ch == "\" then do
          j = j + 2
          iterate
        end
        if l~substr(j, q~length) == q then do
          j = j + q~length
          q = ""
          iterate
        end
        j = j + 1
        iterate
      end
      if fam == "python" & ch == "#" then leave
      if fam == "brace" & l~substr(j, 2) == "//" then leave
      if fam == "python" & (l~substr(j, 3) == '"""' | l~substr(j, 3) == "''" || "'") then do
        q = l~substr(j, 3); j = j + 3
        iterate
      end
      if fam == "brace" & ch == "`" then do
        q = "`"; j = j + 1
        iterate
      end
      if ch == '"' | ch == "'" then do
        /* a one-line string: to its end on this line */
        e = j + 1
        do while e <= n
          if l~substr(e, 1) == "\" then do
            e = e + 2
            iterate
          end
          if l~substr(e, 1) == ch then leave
          e = e + 1
        end
        j = e + 1
        iterate
      end
      j = j + 1
    end
    if q \== "" then inside~put(k)
  end
  return inside

/* curly quotes, dashes, no-break and zero-width spaces, outside strings
   and comments */
::method characters
  use strict arg c, fam
  out = ""
  n = c~length
  i = 1
  quotes = 0; dashes = 0; nbsp = 0; zw = 0
  line = 1
  do while i <= n
    ch = c~substr(i, 1)
    two = c~substr(i, 2)
    if ch == "0a"x then do
      out = out || ch; i = i + 1; line = line + 1
      iterate
    end
    /* comments: copied as written */
    if (fam == "python" | fam == "other" | fam == "") & ch == "#" | fam == "brace" & two == "//" then do
      e = c~pos("0a"x, i)
      if e = 0 then e = n + 1
      out = out || c~substr(i, e - i); i = e
      iterate
    end
    if fam == "brace" & two == "/*" then do
      e = c~pos("*/", i + 2)
      if e = 0 then e = n - 1
      out = out || c~substr(i, e + 2 - i)
      line = line + c~substr(i, e + 2 - i)~countStr("0a"x)
      i = e + 2
      iterate
    end
    /* strings: copied as written */
    if ch == '"' | ch == "'" | ch == "`" & fam == "brace" then do
      q = ch
      if c~substr(i, 3) == q~copies(3) & fam == "python" then q = q~copies(3)
      j = i + q~length
      do while j <= n
        if c~substr(j, 1) == "\" then do
          j = j + 2
          iterate
        end
        if c~substr(j, q~length) == q then leave
        if q~length = 1 & c~substr(j, 1) == "0a"x & q \== "`" then leave
        j = j + 1
      end
      seg = c~substr(i, j + q~length - i)
      out = out || seg
      line = line + seg~countStr("0a"x)
      i = j + q~length
      iterate
    end
    u3 = c~substr(i, 3)
    select
      when u3 == "e2809c"x | u3 == "e2809d"x then do; out = out || '"'; i = i + 3; quotes = quotes + 1; end
      when u3 == "e28098"x | u3 == "e28099"x then do; out = out || "'"; i = i + 3; quotes = quotes + 1; end
      when u3 == "e28093"x | u3 == "e28094"x | u3 == "e28892"x then do; out = out || "-"; i = i + 3; dashes = dashes + 1; end
      when two == "c2a0"x then do; out = out || " "; i = i + 2; nbsp = nbsp + 1; end
      when u3 == "e2808b"x | u3 == "e2808c"x | u3 == "e2808d"x | u3 == "efbbbf"x then do; i = i + 3; zw = zw + 1; end
      otherwise do; out = out || ch; i = i + 1; end
    end
  end
  if quotes > 0 then self~note("SMART_QUOTES_STRAIGHTENED", 1, quotes "curly quote(s) in code (not in strings or comments) written straight")
  if dashes > 0 then self~note("DASH_TO_MINUS", 1, dashes "en/em dash(es) in code written as '-'")
  if nbsp > 0 then self~note("NBSP_TO_SPACE", 1, nbsp "no-break space(s) in code written as spaces")
  if zw > 0 then self~note("ZERO_WIDTH_REMOVED", 1, zw "zero-width character(s) removed")
  if quotes + dashes + nbsp + zw > 0 then return self~characters(out, fam)
  return out


/* the code without its whitespace between tokens: two layouts of the same
   code give the same list. Strings and comments are kept whole, with their
   inner whitespace, since that is data. */
::class CodeTokens public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"

::method list class
  use strict arg c, fam
  out = ""
  n = c~length
  i = 1
  do while i <= n
    ch = c~substr(i, 1)
    two = c~substr(i, 2)
    if pos(ch, " " || "090a0d"x) > 0 then do
      out = out || " "
      do while i <= n & pos(c~substr(i, 1), " " || "090a0d"x) > 0; i = i + 1; end
      iterate
    end
    if (fam \== "brace") & ch == "#" | fam == "brace" & two == "//" then do
      e = c~pos("0a"x, i)
      if e = 0 then e = n + 1
      out = out || c~substr(i, e - i)~strip("T")
      i = e
      iterate
    end
    if fam == "brace" & two == "/*" then do
      e = c~pos("*/", i + 2)
      if e = 0 then e = n - 1
      out = out || "/*" || c~substr(i + 2, e - i - 2)~translate("    ", "090a0d0c"x)~space || "*/"
      i = e + 2
      iterate
    end
    if ch == '"' | ch == "'" | ch == "`" & fam == "brace" then do
      q = ch
      if c~substr(i, 3) == q~copies(3) & fam == "python" then q = q~copies(3)
      j = i + q~length
      do while j <= n
        if c~substr(j, 1) == "\" then do
          j = j + 2
          iterate
        end
        if c~substr(j, q~length) == q then leave
        if q~length = 1 & c~substr(j, 1) == "0a"x & q \== "`" then leave
        j = j + 1
      end
      seg = c~substr(i, j + q~length - i)
      /* a quote left open at the line end is not a string (a regex, say):
         its trailing space is layout */
      if q~length = 1 & c~substr(j, 1) == "0a"x then seg = seg~strip("T", "0a"x)~strip("T")~strip("T", "09"x)~strip("T")
      out = out || seg
      i = j + q~length
      iterate
    end
    out = out || ch
    i = i + 1
  end
  return out~space


/* Python: the indentation rebuilt from the block structure */
::class PyIndent public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::attribute notes get
::attribute why get
::attribute line get

::method init
  expose lines info notes why line
  use strict arg lines
  notes = .array~new; why = ""; line = 0
  info = self~scan(lines)

/* per line: kind (code, blank, comment, inside a string, continuation),
   whether it ends a block header (':' at depth 0) */
::method scan
  use strict arg lines
  info = .array~new
  inStr = ""
  depth = 0
  cont = .false
  do k = 1 to lines~items
    l = lines[k]
    d = .directory~new
    d["text"] = l
    s = l~strip
    if inStr \== "" then d["kind"] = "string"
    else if depth > 0 | cont then d["kind"] = "cont"
    else if s == "" then d["kind"] = "blank"
    else if s~left(1) == "#" then d["kind"] = "comment"
    else d["kind"] = "code"
    /* walk the line: strings, brackets, comment, last significant character */
    last = ""
    j = 1
    n = l~length
    do while j <= n
      ch = l~substr(j, 1)
      if inStr \== "" then do
        if ch == "\" then do
          j = j + 2
          iterate
        end
        if l~substr(j, inStr~length) == inStr then do
          j = j + inStr~length
          inStr = ""
          last = "q"
          iterate
        end
        j = j + 1
        iterate
      end
      if ch == "#" then leave
      if ch == '"' | ch == "'" then do
        if l~substr(j, 3) == ch~copies(3) then do
          inStr = ch~copies(3); j = j + 3
        end
        else do
          inStr = ch; j = j + 1
        end
        iterate
      end
      if pos(ch, "([{") > 0 then depth = depth + 1
      if pos(ch, ")]}") > 0 then depth = max(0, depth - 1)
      if ch \== " " & ch \== "09"x then last = ch
      j = j + 1
    end
    if inStr~length = 1 then inStr = ""
    cont = (l~strip("T")~right(1) == "\") & inStr == ""
    d["colon"] = (last == ":" & depth = 0 & inStr == "")
    info~append(d)
  end
  return info

::method width
  use strict arg lead, tab
  w = 0
  do j = 1 to lead~length
    if lead~substr(j, 1) == "09"x then w = (w % tab + 1) * tab
    else w = w + 1
  end
  return w

/* levels from widths; .nil with why when the structure cannot be known */
::method levels
  expose info why line
  use strict arg tab
  stack = .array~of(0)
  lv = .array~new
  needIndent = .false
  snaps = .array~new
  do k = 1 to info~items
    d = info[k]
    lv[k] = -1
    /* a header can end on a continuation line: def f(a,\n      b): */
    if d["kind"] == "cont" then do
      if d["colon"] then needIndent = .true
      iterate
    end
    if d["kind"] \== "code" then iterate
    l = d["text"]
    w = self~width(l~left(l~length - l~strip("L")~length), tab)
    top = stack[stack~items]
    select
      when needIndent then do
        if w <= top then do
          why = "a block header with nothing indented under it"
          line = k
          return .nil
        end
        stack~append(w)
      end
      when w > top then do
        unit = 4
        if stack~items > 1 then unit = stack[stack~items] - stack[stack~items - 1]
        if w - top < unit then snaps~append(.array~of("INDENT_SNAPPED*", k, "indented" (w - top) "more than its block: aligned with it (or was a block meant?)"))
        else do
          why = "line indented more than its block, with no ':' before it"
          line = k
          return .nil
        end
      end
      when w < top then do
        do while stack~items > 1 & stack[stack~items] > w
          stack~delete(stack~items)
        end
        t2 = stack[stack~items]
        if t2 \= w then do
          /* between two levels: the nearer one */
          up = 0
          if stack~items >= 1 then up = t2
          snaps~append(.array~of("DEDENT_SNAPPED*", k, "dedented to" w "spaces, between levels: aligned with the level of" t2))
        end
      end
      otherwise nop
    end
    lv[k] = stack~items - 1
    needIndent = d["colon"]
  end
  if needIndent then do
    why = "the last line is a block header with nothing under it"
    line = info~items
    return .nil
  end
  d = .directory~new
  d["levels"] = lv; d["snaps"] = snaps
  return d

/* the lines re-indented, or .nil */
::method reindent
  expose info notes lines why line
  a = self~levels(8)
  b = self~levels(4)
  hasTab = .false
  do d over info
    l = d["text"]
    if l~left(l~length - l~strip("L")~length)~pos("09"x) > 0 then hasTab = .true
  end
  pick = a
  if \hasTab then pick = a
  else do
    if a == .nil then pick = b
    else if b \== .nil then do
      if a["levels"]~makeString("L", ",") \== b["levels"]~makeString("L", ",") then do
        notes~append(.array~of("DEDENT_SNAPPED*", 1, "tabs read as 4 spaces; read as 8 the blocks would differ"))
      end
      pick = b
    end
  end
  if pick == .nil then return .nil
  do e over pick["snaps"]
    notes~append(e)
  end
  /* the file's unit: 2 when every step is 2, else 4 */
  unit = 4
  steps = .set~new
  prev = 0
  do k = 1 to info~items
    if pick["levels"][k] < 0 then iterate
    l = info[k]["text"]
    w = self~width(l~left(l~length - l~strip("L")~length), 4)
    lvl = pick["levels"][k]
    if lvl > 0 then steps~put(w % lvl)
  end
  if steps~items = 1 then do
    s1 = steps~allItems[1]
    if s1 = 2 then unit = 2
  end
  out = .array~new
  changed = 0
  delta = 0
  do k = 1 to info~items
    d = info[k]
    l = d["text"]
    lead = l~left(l~length - l~strip("L")~length)
    lvl = pick["levels"][k]
    select
      when lvl >= 0 then do
        nl = " "~copies(lvl * unit) || l~strip("L")
        delta = lvl * unit - self~width(lead, 4)
      end
      when d["kind"] == "cont" then do
        w = max(0, self~width(lead, 4) + delta)
        nl = " "~copies(w) || l~strip("L")
      end
      when d["kind"] == "comment" then do
        /* a comment line takes the indentation of the next code line */
        nx = 0
        do j = k + 1 to info~items
          if pick["levels"][j] >= 0 then do
            nx = pick["levels"][j]
            leave
          end
        end
        nl = " "~copies(nx * unit) || l~strip("L")
      end
      otherwise nl = l
    end
    if nl \== l then changed = changed + 1
    out~append(nl)
  end
  if changed > 0 then notes~append(.array~of("INDENT_NORMALISED", 1, changed "line(s) re-indented to" unit "spaces a level"))
  /* proof: the result is indented by Python's rules */
  chk = .PyIndent~check(out)
  if chk \== "" then do
    why = "re-indented text fails:" chk
    return .nil
  end
  return out

/* "" when the indentation is valid Python, else why */
::method check class
  use strict arg lines
  p = self~new(lines)
  stack = .array~of(0)
  need = .false
  info = p~scan(lines)
  do k = 1 to info~items
    d = info[k]
    if d["kind"] == "cont" then do
      if d["colon"] then need = .true
      iterate
    end
    if d["kind"] \== "code" then iterate
    l = d["text"]
    lead = l~left(l~length - l~strip("L")~length)
    if lead~pos("09"x) > 0 & lead~pos(" ") > 0 then return "line" k || ": tabs and spaces mixed"
    w = lead~length
    top = stack[stack~items]
    if need then do
      if w <= top then return "line" k || ": expected an indented block"
      stack~append(w)
    end
    else if w > top then return "line" k || ": unexpected indent"
    else if w < top then do
      do while stack~items > 1 & stack[stack~items] > w
        stack~delete(stack~items)
      end
      if stack[stack~items] \= w then return "line" k || ": unindent does not match any outer level"
    end
    need = d["colon"]
  end
  if need then return "line" info~items || ": expected an indented block at the end"
  return ""


/* C-family: leading whitespace from brace depth */
::class BraceIndent public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"
::attribute why get
::attribute line get
::attribute changed get
::attribute unit get

::method init
  expose lines why line changed unit
  use strict arg lines
  why = ""; line = 0; changed = 0; unit = 4

::method reindent
  expose lines why line changed unit
  lv = self~levels
  if lv == .nil then return .nil
  /* the unit: the width a level takes on the lines whose indentation
     already divides by their depth; a clear majority of 2 or 4, else 4 */
  votes = .directory~new
  do k = 1 to lines~items
    if lv[k] <= 0 then iterate
    l = lines[k]
    w = l~left(l~length - l~strip("L")~length)~changeStr("09"x, "    ")~length
    if w // lv[k] \= 0 then iterate
    u = w % lv[k]
    if u \= 2 & u \= 4 then iterate
    v = votes~at(u)
    if v == .nil then v = 0
    votes[u] = v + 1
  end
  two = votes~at(2)
  if two == .nil then two = 0
  four = votes~at(4)
  if four == .nil then four = 0
  unit = 4
  if two > 2 * four & two >= 2 then unit = 2
  out = .array~new
  do k = 1 to lines~items
    l = lines[k]
    if lv[k] < 0 then nl = l
    else nl = " "~copies(lv[k] * unit) || l~strip
    if l~strip == "" then nl = ""
    if nl \== l then changed = changed + 1
    out~append(nl)
  end
  return out

/* the level of each line from brace depth; -1 for a line kept as written
   (preprocessor, inside a block comment or a template literal); .nil when
   the braces do not balance */
::method levels
  expose lines why line
  lv = .array~new
  depth = 0; paren = 0
  inBlock = .false; inTpl = .false
  pending = 0
  do k = 1 to lines~items
    l = lines[k]
    s = l~strip
    lv[k] = -1
    if inBlock then do
      if l~pos("*/") > 0 then inBlock = .false
      iterate
    end
    if inTpl then do
      if l~countStr("`") // 2 = 1 then inTpl = .false
      iterate
    end
    if s == "" then iterate
    if s~left(1) == "#" then iterate
    lead = 0
    do j = 1 to s~length
      if s~substr(j, 1) == "}" then lead = lead + 1
      else leave
    end
    lvl = depth - lead + pending
    if paren > 0 then lvl = lvl + 1
    if lvl < 0 then do
      why = "a '}' with nothing open"
      line = k
      return .nil
    end
    lv[k] = lvl
    j = 1
    n = s~length
    last = ""
    do while j <= n
      ch = s~substr(j, 1)
      if s~substr(j, 2) == "//" then leave
      if s~substr(j, 2) == "/*" then do
        e = s~pos("*/", j + 2)
        if e = 0 then do
          inBlock = .true
          leave
        end
        j = e + 2
        iterate
      end
      if ch == '"' | ch == "'" | ch == "`" then do
        e = j + 1
        do while e <= n
          if s~substr(e, 1) == "\" then do
            e = e + 2
            iterate
          end
          if s~substr(e, 1) == ch then leave
          e = e + 1
        end
        if e > n & ch == "`" then inTpl = .true
        j = e + 1
        last = ch
        iterate
      end
      if ch == "{" then depth = depth + 1
      if ch == "}" then depth = depth - 1
      if ch == "(" | ch == "[" then paren = paren + 1
      if ch == ")" | ch == "]" then paren = max(0, paren - 1)
      if ch \== " " & ch \== "09"x then last = ch
      j = j + 1
    end
    if depth < 0 then do
      why = "a '}' with nothing open"
      line = k
      return .nil
    end
    pending = 0
    w1 = s~word(1)
    kw = w1
    if w1~pos("(") > 0 then kw = w1~left(w1~pos("(") - 1)
    if paren = 0 & last \== ";" & last \== "{" & last \== "}" then do
      if wordpos(w1, "else do") > 0 then pending = 1
      else if wordpos(kw, "if for while") > 0 & last == ")" then pending = 1
    end
  end
  if depth \= 0 then do
    why = depth "'{' not closed"
    line = lines~items
    return .nil
  end
  return lv
