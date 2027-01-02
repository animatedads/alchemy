/* ShellParse.cls -- the bash language for SLAM's virtual shell.
 * Architecture: Tom Dyer (a virtual ooRexx bash doing virtual operations on
 *   a virtual computer with in-memory files: it behaves like bash, shows
 *   bash's oddities, and nothing a request pipes in can touch a real machine).
 * Coding: Claude (Opus 5.5), 2026-12-21.
 *
 * ShellLexer turns a command line into tokens; ShellParser builds a tree.
 *
 * A word is an Array of parts, each an Array whose first item is the kind:
 *   ("lit", text)    unquoted text: globbing applies
 *   ("sq", text)     'single quoted'
 *   ("esc", char)    a backslash-escaped character (quoted)
 *   ("dq", parts)    "double quoted": parts are lit/esc/param/arith/cmd, quoted
 *   ("param", spec)  $name or ${spec}; unquoted, so split and globbed
 *   ("arith", expr)  $(( expr ))
 *   ("cmd", source)  $( source ) or `source`
 * Tree nodes are Directories with "kind": list, andor, pipe, simple, for,
 * while, if, group, subshell.
 */

::class ShellLexer public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"

::method tokens
  expose s i n
  use strict arg text
  s = text; i = 1; n = s~length
  out = .array~new
  do forever
    self~skipBlanks
    if i > n then leave
    c = s~substr(i, 1)
    /* (( ... )) and [[ ... ]] are read whole, where a command may begin (v0.1-dev59) */
    if (c == "(" | c == "["), self~commandPlace(out) then do
      if s~substr(i, 2) == "((" then do
        e = self~closeOfArith
        if e > 0 then do
          t = .directory~new; t["type"] = "ARITH"; t["text"] = s~substr(i + 2, e - i - 2); out~append(t); i = e + 2; iterate
        end
      end
      if s~substr(i, 2) == "[[", pos(s~substr(i + 2, 1), " " || "090a"x) > 0 then do; out~append(self~condition); iterate; end
    end
    if c == "#" then do        /* comment to end of line */
      do while i <= n
        if s~substr(i, 1) == "0a"x then leave
        i = i + 1
      end
      iterate
    end
    if c == "0a"x then do; out~append(self~op("NL")); i = i + 1; iterate; end
    if s~substr(i, 3) == "<<<" then do; out~append(self~redir("", "<<<")); i = i + 3; iterate; end
    if s~substr(i, 2) == "<<" then do; self~hereDocument(out); iterate; end
    two = s~substr(i, 2)
    if wordpos(two, "&& || ;; >> &> >& <& >|") > 0 then do
      if two == ">>" | two == "&>" | two == ">&" | two == "<&" | two == ">|" then do
        out~append(self~redir("", two)); i = i + 2; iterate
      end
      out~append(self~op(two)); i = i + 2; iterate
    end
    if pos(c, "|&;()") > 0 then do; out~append(self~op(c)); i = i + 1; iterate; end
    if c == ">", s~subChar(i + 1) == "(" then raise syntax 93.900 array("virtual shell: >( ) is not modelled")
    if c == "<" & s~subChar(i + 1) == "(" then nop                     /* <( ): a word, see there */
    else if c == "<" | c == ">" then do; out~append(self~redir("", c)); i = i + 1; iterate; end
    /* a word; digits right before < or > make a file-descriptor number */
    start = i
    parts = self~word
    if i <= n then do
      c = s~substr(i, 1)
      if (c == "<" | c == ">"), parts~items = 1 then do
        if parts[1][1] == "lit", datatype(parts[1][2], "W") then do
          op = c
          if s~substr(i, 2) == ">>" | s~substr(i, 2) == ">&" | s~substr(i, 2) == "<&" then op = s~substr(i, 2)
          i = i + op~length
          out~append(self~redir(parts[1][2], op))
          iterate
        end
      end
    end
    t = .directory~new
    t["type"] = "WORD"; t["parts"] = parts; t["text"] = s~substr(start, i - start)
    out~append(t)
  end
  return out

/* may a command begin after the tokens read so far? */
::method commandPlace private
  use strict arg out
  if out~items = 0 then return .true
  t = out[out~items]
  if t["type"] == "OP" then return .true
  if t["type"] \== "WORD" then return .false
  return wordpos(t["text"], "then do else elif if while until ! { for time") > 0

/* the place of the )) that closes the (( at i, or 0: then it is ( ( */
::method closeOfArith private
  expose s i n
  deep = 0; k = i + 2
  do while k <= n
    c = s~substr(k, 1)
    if c == "(" then deep = deep + 1
    if c == ")" then do
      if deep = 0 then do; if s~substr(k + 1, 1) == ")" then return k; return 0; end
      deep = deep - 1
    end
    k = k + 1
  end
  return 0

/* [[ ... ]]: a token with its pieces, each ("op", text) or ("word", parts) */
::method condition private
  expose s i n
  pieces = .array~new; i = i + 2; regex = .false
  do forever
    do while i <= n, pos(s~substr(i, 1), " " || "090a"x) > 0; i = i + 1; end
    if i > n then raise syntax 93.900 array("unexpected end of [[ ]]")
    if s~substr(i, 2) == "]]", pos(s~substr(i + 2, 1), " " || "090a"x || ";&|)") > 0 | i + 2 > n then do; i = i + 2; leave; end
    two = s~substr(i, 2); c = s~substr(i, 1)
    if \regex then do
      if two == "&&" | two == "||" then do; pieces~append(.array~of("op", two)); i = i + 2; iterate; end
      if pos(c, "()<>") > 0 then do; pieces~append(.array~of("op", c)); i = i + 1; iterate; end
    end
    start = i; parts = .array~new
    do while i <= n, pos(s~substr(i, 1), " " || "090a"x) = 0
      c = s~substr(i, 1)
      if pos(c, "|&;()<>") > 0 then do
        if \regex then do
          if c == "(", parts~items > 0 then raise syntax 93.900 array("virtual bash: a pattern with" parts[parts~items][2]~string || "( is not modelled")
          leave
        end
        parts~append(.array~of("lit", c)); i = i + 1; iterate
      end
      parts~appendAll(self~word)
    end
    if parts~items = 0 then raise syntax 93.900 array("unexpected" c "in [[ ]]")
    pieces~append(.array~of("word", parts))
    regex = (s~substr(start, i - start) == "=~")
  end
  t = .directory~new; t["type"] = "COND"; t["pieces"] = pieces; t["text"] = "[["
  return t

::method op private
  use strict arg text
  t = .directory~new; t["type"] = "OP"; t["text"] = text
  return t

/* a here-document: <<WORD, <<'WORD', <<"WORD", <<-WORD. Its text is the lines after this line up to a
   line that is WORD. They are taken out of the script, so that the rest of this line is read as usual.
   With a quoted WORD the text is taken as it is; otherwise $name and $(command) in it are replaced. */
::method hereDocument private
  expose s i n
  use strict arg out
  nl = "0a"x; i = i + 2; tabs = .false
  if s~substr(i, 1) == "-" then do; tabs = .true; i = i + 1; end
  do while i <= n, pos(s~substr(i, 1), " " || "09"x) > 0; i = i + 1; end
  start = i
  do while i <= n, pos(s~substr(i, 1), " " || "09"x || nl || ";|&<>()") = 0; i = i + 1; end
  word = s~substr(start, i - start)
  if word == "" then raise syntax 93.900 array("redirection without a target")
  plain = (word~verify("'\" || '"', "M") > 0)
  word = word~changeStr("'", "")~changeStr('"', "")~changeStr("\", "")
  eol = s~pos(nl, i)
  if eol = 0 then do; s = s || nl; n = s~length; eol = n; end          /* no line follows: the text is empty, as bash takes it */
  body = ""; at = eol + 1; found = .false
  do while at <= n
    e = s~pos(nl, at); if e = 0 then e = n + 1
    line = s~substr(at, e - at); at = e + 1
    if tabs then line = line~strip("L", "09"x)
    if line == word then do; found = .true; leave; end
    body = body || line || nl
  end
  /* no line is WORD: bash warns and takes all that is left; so here, without the warning */
  s = s~left(eol) || s~substr(at); n = s~length
  out~append(self~redir("", "<<"))
  t = .directory~new; t["type"] = "WORD"; t["text"] = "<<" || word
  if plain then t["parts"] = .array~of(.array~of("lit", body))
  else do
    /* as inside double quotes, but a double quote is an ordinary letter */
    q = self~class~new~tokens('"' || body~changeStr('"', '\"') || '"')
    if q~items = 0 then t["parts"] = .array~of(.array~of("lit", ""))
    else t["parts"] = q[1]["parts"]
  end
  out~append(t)

::method redir private
  use strict arg fd, op
  t = .directory~new; t["type"] = "REDIR"; t["fd"] = fd; t["op"] = op; t["text"] = fd || op
  return t

::method skipBlanks private
  expose s i n
  do while i <= n
    c = s~substr(i, 1)
    if c == " " | c == "09"x then i = i + 1
    else if c == "\", s~substr(i + 1, 1) == "0a"x then i = i + 2
    else leave
  end

/* read one word at i, as parts */
::method word private
  expose s i n
  parts = .array~new
  lit = ""
  do while i <= n
    c = s~substr(i, 1)
    /* <(command): the path of a file with what the command writes */
    if c == "<", s~subChar(i + 1) == "(" then do
      call flushLit
      parts~append(.array~of("psub", self~dollar[2])); iterate
    end
    if pos(c, " " || "09"x || "0a"x || "|&;()<>") > 0 then leave
    select
      when c == "'" then do
        call flushLit
        j = s~pos("'", i + 1)
        if j = 0 then raise syntax 93.900 array("unclosed single quote")
        parts~append(.array~of("sq", s~substr(i + 1, j - i - 1)))
        i = j + 1
      end
      when c == '"' then do
        call flushLit
        i = i + 1
        parts~append(.array~of("dq", self~dquoted))
      end
      when c == "\" then do
        call flushLit
        if i + 1 <= n then parts~append(.array~of("esc", s~substr(i + 1, 1)))
        i = i + 2
      end
      when c == "$", s~substr(i + 1, 1) == "'" then do                        /* $'...': \n, \t, \x41 and the like */
        call flushLit
        j = i + 2; t = ""
        do forever
          if j > n then raise syntax 93.900 array("unclosed single quote")
          d = s~substr(j, 1)
          if d == "'" then leave
          if d \== "\" then do; t = t || d; j = j + 1; iterate; end
          e = s~substr(j + 1, 1); j = j + 2
          k = pos(e, "abeEfnrtv\'""?")
          select
            when k > 0 then t = t || "07081b1b0c0a0d090b5c27223f"x~substr(k, 1)
            when e == "x" then do
              h = ""; do while h~length < 2, j <= n, datatype(s~substr(j, 1), "X"), s~substr(j, 1) \== " "; h = h || s~substr(j, 1); j = j + 1; end
              if h == "" then t = t || "\x"; else t = t || x2c(h)
            end
            when pos(e, "01234567") > 0 then do
              o = e; do while o~length < 3, pos(s~substr(j, 1), "01234567") > 0, j <= n; o = o || s~substr(j, 1); j = j + 1; end
              v = 0; do x over o~makeArray(""); v = v * 8 + x; end
              t = t || d2c(v // 256)
            end
            when e == "u" | e == "U" | e == "c" then raise syntax 93.900 array("virtual bash: \" || e || " in $'...' is not modelled")
            otherwise t = t || "\" || e
          end
        end
        parts~append(.array~of("sq", t)); i = j + 1
      end
      when c == "$" then do
        p = self~dollar
        if p == .nil then do; lit = lit || "$"; i = i + 1; end
        else do; call flushLit; parts~append(p); end
      end
      when c == "`" then do
        call flushLit
        j = s~pos("`", i + 1)
        if j = 0 then raise syntax 93.900 array("unclosed backquote")
        parts~append(.array~of("cmd", s~substr(i + 1, j - i - 1)))
        i = j + 1
      end
      otherwise do; lit = lit || c; i = i + 1; end
    end
  end
  call flushLit
  return parts

flushLit:
  if lit \== "" then do; parts~append(.array~of("lit", lit)); lit = ""; end
  return

/* inside double quotes, from i to the closing quote */
::method dquoted private
  expose s i n
  parts = .array~new; lit = ""
  do forever
    if i > n then raise syntax 93.900 array("unclosed double quote")
    c = s~substr(i, 1)
    if c == '"' then do; i = i + 1; leave; end
    if c == "\" then do
      d = s~substr(i + 1, 1)
      if pos(d, '$`"\' || "0a"x) > 0 then do
        if lit \== "" then do; parts~append(.array~of("lit", lit)); lit = ""; end
        if d \== "0a"x then parts~append(.array~of("esc", d))
        i = i + 2; iterate
      end
      lit = lit || c; i = i + 1; iterate
    end
    if c == "$" then do
      p = self~dollar
      if p \== .nil then do
        if lit \== "" then do; parts~append(.array~of("lit", lit)); lit = ""; end
        parts~append(p); iterate
      end
    end
    if c == "`" then do
      j = s~pos("`", i + 1)
      if lit \== "" then do; parts~append(.array~of("lit", lit)); lit = ""; end
      parts~append(.array~of("cmd", s~substr(i + 1, j - i - 1)))
      i = j + 1; iterate
    end
    lit = lit || c; i = i + 1
  end
  if lit \== "" then parts~append(.array~of("lit", lit))
  /* inside quotes nothing is globbed or split: mark literal text as quoted */
  out = .array~new
  do p over parts
    if p[1] == "lit" then out~append(.array~of("esc", p[2]))
    else out~append(p)
  end
  return out

/* at a $: an expansion part, or .nil when the $ is literal */
::method dollar private
  expose s i n
  nx = s~substr(i + 1, 1)
  if s~substr(i + 1, 2) == "((" then do
    j = self~matchClose(i + 3, "(", ")", 2)
    expr = s~substr(i + 3, j - i - 3)
    i = j + 2
    return .array~of("arith", expr)
  end
  if nx == "(" then do
    j = self~matchClose(i + 2, "(", ")", 1)
    src = s~substr(i + 2, j - i - 2)
    /* the ) of a pattern of case is not the end: go on to the ) that makes it a whole command */
    do while src~wordPos("case") > 0, \self~isWhole(src)
      j = self~matchClose(j + 1, "(", ")", 1); src = s~substr(i + 2, j - i - 2)
    end
    i = j + 1
    return .array~of("cmd", src)
  end
  if nx == "{" then do
    j = self~matchClose(i + 2, "{", "}", 1)
    spec = s~substr(i + 2, j - i - 2)
    i = j + 1
    return .array~of("param", spec)
  end
  if pos(nx, "?#*@$!-0123456789") > 0, nx \== "" then do
    i = i + 2
    return .array~of("param", nx)
  end
  if datatype(nx, "M") | nx == "_" then do
    j = i + 1
    do while j <= n
      c = s~substr(j, 1)
      if \(datatype(c, "A") | c == "_") then leave
      j = j + 1
    end
    name = s~substr(i + 1, j - i - 1)
    i = j
    return .array~of("param", name)
  end
  return .nil

::method isWhole private
  use strict arg src
  signal on syntax name notWhole
  x = .ShellParser~new~parse(src)
  return .true
notWhole:
  return .false

/* position of the closing bracket (or of the first of `count` closers),
   skipping quotes and nested pairs */
::method matchClose private
  expose s i n
  use strict arg from, open, close, count
  depth = 0; k = from
  do while k <= n
    c = s~substr(k, 1)
    if c == "'" then do; k = s~pos("'", k + 1) + 1; if k = 1 then leave; iterate; end
    if c == '"' then do
      k = k + 1
      do while k <= n
        d = s~substr(k, 1)
        if d == "\" then do; k = k + 2; iterate; end
        if d == '"' then leave
        k = k + 1
      end
      k = k + 1; iterate
    end
    if c == "\" then do; k = k + 2; iterate; end
    if c == open then depth = depth + 1
    else if c == close then do
      if depth = 0 then do
        if count = 1 then return k
        if s~substr(k, count) == copies(close, count) then return k
      end
      else depth = depth - 1
    end
    k = k + 1
  end
  raise syntax 93.900 array("unclosed" open)

/* ------------------------------------------------------------------ parser */
::class ShellParser public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"

::method parse
  expose toks k
  use strict arg text
  toks = .ShellLexer~new~tokens(text)
  k = 1
  node = self~list("")
  if k <= toks~items then raise syntax 93.900 array("unexpected" toks[k]["text"])
  return node

::method peek private
  expose toks k
  if k > toks~items then return .nil
  return toks[k]

::method isOp private
  use strict arg t, ops
  if t == .nil then return .false
  if t["type"] \== "OP" then return .false
  return wordpos(t["text"], ops) > 0

/* a reserved word: a WORD token whose only part is that literal */
::method isWord private
  use strict arg t, words
  if t == .nil then return .false
  if t["type"] \== "WORD" then return .false
  p = t["parts"]
  if p~items \= 1 then return .false
  if p[1][1] \== "lit" then return .false
  return wordpos(p[1][2], words) > 0

/* list: and-or lists separated by ; & or newlines, until a stop word */
::method list private
  expose toks k
  use strict arg stops
  items = .array~new
  do forever
    do while self~isOp(self~peek, "; NL &")
      k = k + 1
    end
    t = self~peek
    if t == .nil then leave
    if self~isOp(t, ") ;;") then leave
    if stops \== "", self~isWord(t, stops) then leave
    from = k
    item = self~andor(stops)
    if self~isOp(self~peek, "&") then do                       /* COMMAND &: a job (v0.1-dev60); its text is for jobs and [1]+ */
      t = ""
      do j = from to k - 1
        if t~right(1) == "&", j > from, toks[j - 1]["type"] == "REDIR" then t = t || toks[j]["text"]; else t = t || " " || toks[j]["text"]
        if toks[j]["type"] == "ARITH" then t = t || "))"
      end
      item["job"] = t~substr(2)
    end
    items~append(item)
  end
  node = .directory~new; node["kind"] = "list"; node["items"] = items
  return node

::method andor private
  expose toks k
  use strict arg stops
  node = .directory~new; node["kind"] = "andor"
  node["items"] = .array~of(self~pipeline(stops)); node["ops"] = .array~new
  do while self~isOp(self~peek, "&& ||")
    node["ops"]~append(self~peek["text"]); k = k + 1
    do while self~isOp(self~peek, "NL"); k = k + 1; end
    node["items"]~append(self~pipeline(stops))
  end
  return node

::method pipeline private
  expose toks k
  use strict arg stops
  node = .directory~new; node["kind"] = "pipe"; node["bang"] = .false
  if self~isWord(self~peek, "!") then do; node["bang"] = .true; k = k + 1; end
  node["cmds"] = .array~of(self~command(stops))
  do while self~isOp(self~peek, "|")
    k = k + 1
    do while self~isOp(self~peek, "NL"); k = k + 1; end
    node["cmds"]~append(self~command(stops))
  end
  return node

::method command private
  expose toks k
  use strict arg stops
  t = self~peek
  if t == .nil then raise syntax 93.900 array("a command is missing")
  if self~isWord(t, "for") then return self~forClause
  if self~isWord(t, "while until") then return self~whileClause
  if self~isWord(t, "if") then return self~ifClause
  if self~isWord(t, "case") then return self~caseClause
  if t["type"] == "ARITH" | t["type"] == "COND" then do
    k = k + 1; node = .directory~new; node["kind"] = t["type"]~lower
    node["text"] = t["text"]; node["pieces"] = t["pieces"]; node["redirs"] = self~trailingRedirs
    return node
  end
  if self~isWord(t, "{") then do
    k = k + 1
    body = self~list("}")
    self~expectWord("}")
    node = .directory~new; node["kind"] = "group"; node["body"] = body
    node["redirs"] = self~trailingRedirs
    return node
  end
  if self~isOp(t, "(") then do
    k = k + 1
    /* bash: "syntax error near unexpected token `)'" */
    if self~isOp(self~peek, ")") then raise syntax 93.900 array("empty ( ): unexpected token )")
    body = self~list("")
    if \self~isOp(self~peek, ")") then raise syntax 93.900 array("unclosed (")
    k = k + 1
    node = .directory~new; node["kind"] = "subshell"; node["body"] = body
    node["redirs"] = self~trailingRedirs
    return node
  end
  /* a function: name() command, or function name [()] command */
  if t["type"] == "WORD" then do
    form = 0
    if self~isWord(t, "function"), k + 1 <= toks~items, toks[k + 1]["type"] == "WORD" then form = 2
    else if k + 2 <= toks~items, self~isOp(toks[k + 1], "("), self~isOp(toks[k + 2], ")") then form = 1
    if form > 0 then do
      if form = 2 then do; k = k + 1; t = self~peek; k = k + 1; if k + 1 <= toks~items, self~isOp(toks[k], "("), self~isOp(toks[k + 1], ")") then k = k + 2; end
      else k = k + 3
      do while self~isOp(self~peek, "NL"); k = k + 1; end
      node = .directory~new; node["kind"] = "function"; node["name"] = t["text"]
      node["body"] = self~command(stops)
      return node
    end
  end
  return self~simple

/* case WORD in [(]PATTERN[|PATTERN]...) list ;; ... esac */
::method caseClause private
  expose toks k
  k = k + 1; t = self~peek
  if t == .nil then raise syntax 93.900 array("case needs a word")
  node = .directory~new; node["kind"] = "case"; node["word"] = t["parts"]; node["arms"] = .array~new; k = k + 1
  do while self~isOp(self~peek, "NL"); k = k + 1; end
  self~expectWord("in")
  do forever
    do while self~isOp(self~peek, "NL"); k = k + 1; end
    if self~isWord(self~peek, "esac") then leave
    if self~isOp(self~peek, "(") then k = k + 1
    pats = .array~new
    do forever
      t = self~peek
      if t == .nil then raise syntax 93.900 array("unexpected end of case")
      if t["type"] \== "WORD" then raise syntax 93.900 array("unexpected" t["text"] "in case")
      pats~append(t["parts"]); k = k + 1
      if self~isOp(self~peek, "|") then do; k = k + 1; iterate; end
      if self~isOp(self~peek, ")") then do; k = k + 1; leave; end
      raise syntax 93.900 array("a pattern of case without )")
    end
    body = self~list("esac")
    node["arms"]~append(.array~of(pats, body))
    if self~isOp(self~peek, ";;") then do; k = k + 1; iterate; end
    do while self~isOp(self~peek, "NL ;"); k = k + 1; end
    if \self~isWord(self~peek, "esac") then raise syntax 93.900 array("case without esac")
  end
  k = k + 1
  node["redirs"] = self~trailingRedirs
  return node

::method simple private
  expose toks k
  node = .directory~new; node["kind"] = "simple"
  words = .array~new; redirs = .array~new; assigns = .array~new
  do forever
    t = self~peek
    if t == .nil then leave
    if t["type"] == "OP" then leave
    if t["type"] == "REDIR" then do
      redirs~append(self~redirection); iterate
    end
    /* NAME=value before the command name is an assignment */
    if words~items = 0, self~isAssign(t) then do
      k = k + 1
      /* name=(a b c) and name+=(d): an array; the words up to ")" */
      lastp = t["parts"][t["parts"]~items]
      if lastp[1] == "lit", lastp[2]~right(1) == "=", self~isOp(self~peek, "(") then do
        k = k + 1
        elems = .array~new
        do forever
          e = self~peek
          if e == .nil then raise syntax 93.900 array("unclosed ( in an array assignment")
          if self~isOp(e, ")") then do; k = k + 1; leave; end
          if self~isOp(e, "NL") then do; k = k + 1; iterate; end
          if e["type"] \== "WORD" then raise syntax 93.900 array("unexpected token in an array assignment")
          elems~append(e["parts"]); k = k + 1
        end
        t = t~copy; t["array"] = elems
      end
      assigns~append(t); iterate
    end
    words~append(t["parts"]); k = k + 1
  end
  if words~items = 0 & redirs~items = 0 & assigns~items = 0 then raise syntax 93.900 array("empty command")
  node["words"] = words; node["redirs"] = redirs; node["assigns"] = assigns
  return node

::method isAssign private
  use strict arg t
  p = t["parts"]
  if p~items = 0 then return .false
  if p[1][1] \== "lit" then return .false
  lit = p[1][2]
  if \(datatype(lit~left(1), "M") | lit~left(1) == "_") then return .false
  j = lit~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_")
  if j = 0 then return .false
  tail = lit~substr(j)
  /* name=value, name+=value */
  if tail~left(1) == "=" | tail~left(2) == "+=" then return .true
  /* name[index]=value: the index may hold expansions */
  if tail~left(1) \== "[" then return .false
  do q over p
    if q[1] == "lit" then if q[2]~pos("]=") > 0 | q[2]~pos("]+=") > 0 then return .true
  end
  return .false

::method redirection private
  expose toks k
  t = self~peek; k = k + 1
  r = .directory~new
  r["fd"] = t["fd"]; r["op"] = t["op"]
  w = self~peek
  if w == .nil then raise syntax 93.900 array("redirection without a target")
  if w["type"] \== "WORD" then raise syntax 93.900 array("redirection without a target")
  r["target"] = w["parts"]; k = k + 1
  return r

::method trailingRedirs private
  expose toks k
  out = .array~new
  do while self~peek \== .nil
    if self~peek["type"] \== "REDIR" then leave
    out~append(self~redirection)
  end
  return out

::method expectWord private
  expose toks k
  use strict arg w
  if \self~isWord(self~peek, w) then do
    got = "end of input"
    if self~peek \== .nil then got = self~peek["text"]
    raise syntax 93.900 array("expected" w "but found" got)
  end
  k = k + 1

::method forClause private
  expose toks k
  k = k + 1
  t = self~peek
  if t == .nil then raise syntax 93.900 array("for needs a name")
  if t["type"] == "ARITH" then do
    k = k + 1; node = .directory~new; node["kind"] = "cfor"; rest = t["text"]
    parse var rest a ";" b ";" c
    node["first"] = a; node["test"] = b; node["next"] = c
    do while self~isOp(self~peek, "; NL"); k = k + 1; end
    self~expectWord("do"); node["body"] = self~list("done"); self~expectWord("done")
    node["redirs"] = self~trailingRedirs
    return node
  end
  name = t["text"]; k = k + 1
  node = .directory~new; node["kind"] = "for"; node["name"] = name
  node["words"] = .nil       /* .nil: "$@" */
  do while self~isOp(self~peek, "NL"); k = k + 1; end
  if self~isWord(self~peek, "in") then do
    k = k + 1
    ws = .array~new
    do forever
      t = self~peek
      if t == .nil then leave
      if t["type"] \== "WORD" then leave
      ws~append(t["parts"]); k = k + 1
    end
    node["words"] = ws
  end
  do while self~isOp(self~peek, "; NL"); k = k + 1; end
  self~expectWord("do")
  node["body"] = self~list("done")
  self~expectWord("done")
  node["redirs"] = self~trailingRedirs
  return node

::method whileClause private
  expose toks k
  node = .directory~new; node["kind"] = "while"
  node["until"] = self~isWord(self~peek, "until")
  k = k + 1
  node["cond"] = self~list("do")
  self~expectWord("do")
  node["body"] = self~list("done")
  self~expectWord("done")
  node["redirs"] = self~trailingRedirs
  return node

::method ifClause private
  expose toks k
  node = .directory~new; node["kind"] = "if"
  node["conds"] = .array~new; node["bodies"] = .array~new; node["else"] = .nil
  k = k + 1
  node["conds"]~append(self~list("then"))
  self~expectWord("then")
  node["bodies"]~append(self~list("elif else fi"))
  do forever
    if self~isWord(self~peek, "elif") then do
      k = k + 1
      node["conds"]~append(self~list("then"))
      self~expectWord("then")
      node["bodies"]~append(self~list("elif else fi"))
      iterate
    end
    if self~isWord(self~peek, "else") then do
      k = k + 1
      node["else"] = self~list("fi")
    end
    leave
  end
  self~expectWord("fi")
  node["redirs"] = self~trailingRedirs
  return node
