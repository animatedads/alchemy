/* ExecLanguage.cls -- REXX for TSO in the designer's editor: an exec, a member
   of SYSEXEC.  It is classic REXX, as BREXX/370 on AlchemyOS3xx has it, not
   ooRexx; a .rex or .rexx file stays the designer's own ooRexx.
   What is marked is what was seen to go wrong there on 1 January 2027: ooRexx
   habits that stop the exec or, worse, go to TSO as a command.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).                         */

::requires "OodEditLang.cls"
::requires "OodEditAssist.cls"
::requires "OodEditGuard.cls"
::requires "RpgColumns.cls"

::class ExecKit public
::attribute dialect get
::attribute columns get
::attribute language get
::attribute provider get
::attribute guard get
::method init
  expose dialect columns language provider guard
  use strict arg columns, dialect = "exec"
  language = .ExecLanguage~new(columns, dialect)
  provider = .ExecCompletion~new(self)
  guard = .ExecGuard~new(self)
::method slips
  use strict arg text
  return execSlips(text)

::class ExecLanguage public subclass OodLanguage
::attribute dialect get
::method init
  expose columns dialect known
  use strict arg columns, dialect
  known = .set~new; do w over columns~words(dialect, "WORD"); known~put(w); end
::method name
  expose dialect
  return dialect
::method keywords
  expose columns dialect
  return columns~words(dialect, "WORD")~copy
::method isWord
  expose known
  use strict arg w
  return known~hasItem(w)
::method wordChars
  return "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$.!?"
::method stateFor                          -- "" or how many comments are open, and what the line is
  expose dialect
  use strict arg text, stateIn
  p = execScan(text, stateIn)
  return .array~of(p[2], "LINE", dialect)
::method tokens
  use strict arg text, stateIn = ""
  p = execScan(text, stateIn); runs = .array~new
  do t over p[1]
    select case t[1]
      when "C" then runs~append(.array~of(t[2], t[3], "comment"))
      when "S" then runs~append(.array~of(t[2], t[3], "string"))
      when "N" then runs~append(.array~of(t[2], t[3], "number"))
      when "O" then runs~append(.array~of(t[2], t[3], "operator"))
      when "W" then if self~isWord(text~substr(t[2], t[3])~upper) then runs~append(.array~of(t[2], t[3], "keyword"))
      otherwise nop
    end
  end
  return .array~of(runs, p[2])

/* A line -> .Array(tokens, state behind it, place of a string without its end or 0).  A token is .Array(kind, column, length):
   C comment, S string, N number, W word, O sign.  Comments nest and run over lines; the state is how many are open, or "". */
::routine execScan public
  use strict arg text, state = ""
  out = .array~new; e = text~length; i = 1; depth = 0; if state~datatype("W") then depth = state
  letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$.!?"; open = 0
  do while i <= e
    two = text~substr(i, 2)
    if depth > 0 | two == "/*" then do
      from = i; if depth = 0 then do; depth = 1; i += 2; end
      do while depth > 0 & i <= e
        two = text~substr(i, 2)
        select
          when two == "/*" then do; depth += 1; i += 2; end
          when two == "*/" then do; depth -= 1; i += 2; end
          otherwise i += 1
        end
      end
      i = min(i, e + 1); out~append(.array~of("C", from, i - from)); iterate
    end
    c = text~substr(i, 1)~upper
    select
      when two == "--" then do; out~append(.array~of("C", i, e - i + 1)); i = e + 1; end
      when c == "'" | c == '"' then do
        z = i + 1
        do forever
          z = text~pos(c, z)
          if z = 0 then do; open = i; z = e; leave; end
          if text~substr(z + 1, 1) == c then do; z += 2; iterate; end
          leave
        end
        out~append(.array~of("S", i, z - i + 1)); i = z + 1
      end
      when letters~pos(c) > 0 then do
        z = text~upper~verify(letters, "N", i); if z = 0 then z = e + 1
        kind = "W"; if text~substr(i, z - i)~datatype("N") then kind = "N"
        out~append(.array~of(kind, i, z - i)); i = z
      end
      when c \== " " then do; out~append(.array~of("O", i, 1)); i += 1; end
      otherwise i += 1
    end
  end
  state = ""; if depth > 0 then state = depth
  return .array~of(out, state, open)

::class ExecCompletion public subclass OodAssistProvider
::method init
  expose kit
  use strict arg kit
::method id
  return "exec"
::method minPrefix
  return 2
::method propose
  expose kit
  use strict arg request
  out = .array~new
  p = request~prefix~upper; if p == "" then return out
  text = request~text; state = ""; n = 0; open = 0
  do l over text~left(request~prefixStart - 1)~makeArray("0a"x); scan = execScan(l, state); state = scan[2]; open = scan[3]; end
  if state \== "" | open > 0 then return out                               -- (in a comment or a string)
  seen = .set~new; lower = request~prefix == request~prefix~lower
  do li over .array~of(.array~of("VARIABLE", execNames(text), "name"), .array~of("KEYWORD", kit~columns~words(kit~dialect, "WORD"), "word"))
    do w over li[2]
      if w~length <= p~length | w~left(p~length) \== p | seen~hasItem(w) then iterate
      seen~put(w)
      t = w; if lower then t = w~lower
      out~append(.OodProposal~new(t, request~prefixStart, request~caret, t, "exec", li[1], li[3]))
    end
  end
  return out

::class ExecGuard public subclass OodGuard
::method init
  expose kit
  use strict arg kit
::method id
  return "exec"
::method stages
  return "TYPE"
::method check
  use strict arg text, stage, ctx, buffer = .nil
  out = .array~new
  do s over execSlips(text); out~append(.OodFinding~new(s[1], s[2], "WARN", s[3], s[4], "", "exec")); end
  return out

/* what can be seen without running it: .Array of .Array(place in the text, length, code, words, line).
   The codes that begin with OO_ are ooRexx that stops the exec or changes its meaning. */
::routine execSlips public
  use strict arg text
  out = .array~new; at = 1; n = 0; state = ""; opened = .nil; going = .false
  do l over text~changeStr("0d"x, "")~makeArray("0a"x)
    n += 1; start = at; at += l~length + 1; was = state
    if n = 1 then if l~strip("L")~left(2) \== "/*" | l~upper~pos("REXX") = 0 then
      out~append(.array~of(1, max(1, l~length), "NO_REXX", "the first line has no comment with the word REXX: out of SYSPROC, z/OS takes it for a CLIST", 1))
    if l~pos("09"x) > 0 then out~append(.array~of(start + l~pos("09"x) - 1, 1, "TAB", "a TAB: REXX on MVS takes it for a letter, and the clause goes to TSO as a command", n))
    if l~length > 80 then out~append(.array~of(start + 80, l~length - 80, "CARD", "longer than a card of 80", n))
    scan = execScan(l, state); state = scan[2]; ts = scan[1]
    if state == "" then opened = .nil
    else if was == "" then do; t = ts~lastItem; opened = .array~of(start + t[2] - 1, t[3], n); end
    if scan[3] > 0 then out~append(.array~of(start + scan[3] - 1, l~length - scan[3] + 1, "STRING", "this string has no end, and a string does not go on in the next line", n))
    real = .array~new; do t over ts; if t[1] \== "C" then real~append(t); end
    head = \going                                                          -- (a comma at the end of the line before: this one goes on)
    do i = 1 to real~items
      t = real[i]; w = l~substr(t[2], t[3])~upper; next = ""; nextAt = 0
      if i < real~items then do; next = l~substr(real[i + 1][2], real[i + 1][3])~upper; nextAt = real[i + 1][2]; end
      why = ""; code = ""; long = t[3]
      select
        when t[1] == "O" & w == "~" & next \== "=" & i > 1 & nextAt = t[2] + 1 then do
          b = real[i - 1]; if b[2] + b[3] = t[2] then do; code = "OO_MESSAGE"; why = "~ means NOT here: REXX for TSO has no objects"; end
        end
        when t[1] == "O" & w == ":" & next == ":" & head then do; code = "OO_DIRECTIVE"; long = 2; why = ":: is ooRexx: REXX for TSO has no directives"; end
        when t[1] == "O" & w == "[" then do; code = "OO_BRACKET"; why = "[ ] is ooRexx: a stem is written  A.1"; end
        when t[1] == "O" & "+-*/%|&"~pos(w) > 0 & next == "=" & nextAt = t[2] + 1 & i = 2 then do; code = "OO_ASSIGN"; long = 2; why = w"= is ooRexx: write  X = X" w "..."; end
        when t[1] == "O" & w == "-" & i = real~items & i > 1 then do; code = "OO_CONTINUE"; why = "a line goes on with a comma here, not with -"; end
        when t[1] == "W" & head & next \== "=" & next \== ":" & wordpos(w, "LOOP RAISE GUARD REPLY FORWARD") > 0 then do; code = "OO_COMMAND"; why = w "is ooRexx: here it goes to TSO as a command"; end
        when t[1] == "W" & head & w == "USE" & wordpos(next, "ARG STRICT LOCAL") > 0 then do; code = "OO_COMMAND"; why = "USE ARG is ooRexx: here it goes to TSO as a command.  Write  PARSE ARG A, B"; end
        when t[1] == "W" & head & w == "SELECT" & next == "CASE" then do; code = "OO_SELECT"; why = "SELECT CASE is ooRexx: write  SELECT  and  WHEN X = 1 THEN"; end
        otherwise nop
      end
      if code \== "" then out~append(.array~of(start + t[2] - 1, long, code, why, n))
      if t[1] \== "S" then head = (w == ";" | w == ":" | (t[1] == "W" & wordpos(w, "THEN ELSE OTHERWISE") > 0)); else head = .false
      if code == "OO_DIRECTIVE" then leave
    end
    if real~items > 0 then do; t = real~lastItem; going = (l~substr(t[2], t[3]) == ","); end
  end
  if opened \== .nil then out~append(.array~of(opened[1], opened[2], "COMMENT", "this comment has no end", opened[3]))
  return out

/* the names a source gives a value or labels */
::routine execNames public
  use strict arg text
  seen = .set~new; state = ""; going = 0
  do l over text~upper~makeArray("0a"x)
    scan = execScan(l, state); state = scan[2]; head = .true; prev = ""
    do t over scan[1]
      if t[1] == "C" then iterate
      w = l~substr(t[2], t[3])
      if (w == "=" | w == ":") & prev \== "" then seen~put(prev)
      prev = ""; if t[1] == "W" & (head | going = 1) then prev = w
      going = 0; if w == "DO" then going = 1
      head = (w == ";" | w == ":" | wordpos(w, "THEN ELSE OTHERWISE DO") > 0)
    end
  end
  return seen~makeArray~sort

/* the execs of the project a source calls: CALL N, N(...), %N, RX N */
::routine execCalls public
  use strict arg text, n
  state = ""
  do l over text~upper~changeStr("0d"x, "")~makeArray("0a"x)
    scan = execScan(l, state); state = scan[2]; prev = ""
    do t over scan[1]
      w = l~substr(t[2], t[3])
      if t[1] == "S" then do
        s = w~substr(2)~strip("T", w~left(1))~strip
        if s~word(1) == "%"n | (wordpos(s~word(1), "RX REXX EX EXEC") > 0 & s~word(2) == n) then return .true
        if s == n & prev == "CALL" then return .true
      end
      if t[1] == "W" & w == n then if prev == "CALL" | l~substr(t[2] + t[3], 1) == "(" then return .true
      if t[1] \== "C" then prev = w
    end
  end
  return .false

/* for .OodLanguages: an editor made one for a file of that kind */
::routine oodUseExec public
  use strict arg editor
  k = .ExecKit~new(.RpgColumns~new(filespec("location", .context~package~name)~strip("T", "/")), "exec")
  editor~lang = k~language
  return k
