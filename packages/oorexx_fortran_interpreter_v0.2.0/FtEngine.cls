/* FtEngine.cls - Fortran interpreter core. Architecture: Tom Dyer.
   v0.1 code: Grok. v0.2 fixes and additions: Muse (Muse Spark 1.3),
   26 December 2026. Rule of the house: refuse by name, never
   silently wrong, never crash the host. */
::class FtEngine public

::requires "FtDialect.cls"
::method init
  expose vars labels code lines stepBudget steps output input keepJournal stopAt journal writes dialect units unitConvert implicitNone formats common aliases failWrite failRead failDiv failBounds failEOF dataSeen
  vars = .directory~new
  dialect = .FtDialect~new
  units = .directory~new
  unitConvert = .directory~new
  implicitNone = .false
  formats = .directory~new
  common = .directory~new
  aliases = .directory~new
  failWrite = .false
  failRead = .false
  failDiv = .false
  failBounds = .false
  failEOF = .false
  labels = .directory~new
  code = .array~new
  lines = .array~new
  stepBudget = 100000
  steps = 0
  output = ""
  input = ""
  keepJournal = .false
  stopAt = 0
  journal = .array~new
  writes = .array~new
  dataSeen = .directory~new

::attribute dialect
::attribute pendingOutcome
::attribute failWrite
::attribute failRead
::attribute failDiv
::attribute failBounds
::attribute failEOF
::attribute input
::attribute keepJournal
::attribute stopAt
::attribute journal
::attribute writes
::method run
  expose code lines vars labels steps output input stepBudget keepJournal stopAt journal dialect
  use arg source
  self~parse(source)
  steps = 0
  output = ""
  journal = .array~new
  start = 1
  do i = 1 to code~items
    if code[i]["kind"] = "PROGRAM" then do
      start = i + 1
      leave
    end
  end
  signal on syntax name engineFault
  res = self~execute(start, code~items)
  signal off syntax
  r = .directory~new
  r["outcome"] = res["outcome"]
  r["what"] = res["what"]
  r["output"] = output
  r["steps"] = steps
  r["vars"] = vars
  return r
  engineFault:
  r = .directory~new
  r["outcome"] = "REFUSE"
  r["what"] = "ENGINE_FAULT" condition("D")
  r["output"] = output
  r["steps"] = steps
  r["vars"] = vars
  return r
  r = .directory~new
  r["outcome"] = res["outcome"]
  r["what"] = res["what"]
  r["output"] = output
  r["steps"] = steps
  r["vars"] = vars
  return r

::method parse private
  expose code lines labels formats
  use arg source
  code = .array~new
  lines = .array~new
  labels = .directory~new
  raw = source~makeArray
  do line over raw
    lines~append(line)
    stmt = self~normalize(line)
    if stmt = "" then iterate
    parts = stmt~makeArray(";")
    do p over parts
      p = p~strip
      if p = "" then iterate
      parsed = self~parseStmt(p)
      code~append(parsed)
      if parsed["label"] \= "" then labels[parsed["label"]] = code~items
      if parsed["kind"] = "FORMAT" & parsed["label"] \= "" then do
        t = parsed["text"]
        parse var t "FORMAT" body
        formats[parsed["label"]] = body~strip
      end
    end
  end

::method normalize private
  use arg line
  /* fixed-form comment: C or star in column 1, but not if it looks like code */
  if line~length >= 1 then do
    c1 = line~substr(1,1)
    if c1 = "!" then return ""
    if (c1 = "C" | c1 = "c" | c1 = "*") & (line~length = 1 | line~substr(2,1) = " ") then do
      /* code if it has = or ( */
      if line~pos("=") = 0 & line~pos("(") = 0 then return ""
    end
  end
  /* strip free-form comment */
  if line~pos("!") > 0 then line = line~substr(1, line~pos("!") - 1)
  /* fixed-form only if the line starts with a blank or a digit label */
  if line~length >= 7 then do
    c1 = line~substr(1,1)
    col6 = line~substr(6,1)
    if (c1 = " " | c1~datatype("W")) & (col6 = " " | col6~datatype("W")) then do
      label = line~substr(1,5)~strip
      stmt = line~substr(7)
      if stmt~length > 66 then stmt = stmt~substr(1,66)
      if label \= "" then return label ":" stmt~strip
      return stmt~strip
    end
  end
  return line~strip

::method squeezeSpaces private
  use arg text
  /* remove spaces outside quoted strings */
  out = ""
  inq = 0
  q = ""
  do i = 1 to length(text)
    c = substr(text, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do
      inq = 1
      q = c
      out = out || c
    end
    else if inq = 1 & c = q then do
      inq = 0
      out = out || c
    end
    else if inq = 0 & c = " " then nop
    else out = out || c
  end
  return out

::method parseStmt private
  use arg stmt
  label = ""
  /* handle "nnn : stmt" form from fixed-form normalize */
  if stmt~pos(":") > 0 & stmt~pos(":") < 10 then do
    parse var stmt label ":" stmt
    label = label~strip
    stmt = stmt~strip
  end
  else if stmt~left(1)~datatype("W") then do
    parse var stmt label rest
    label = label~strip
    stmt = rest~strip
  end
  upper = stmt~translate
  kind = "EXEC"
  if upper~abbrev("PROGRAM") then kind = "PROGRAM"
  else if upper~abbrev("SUBROUTINE") then kind = "SUBROUTINE"
  else if upper~abbrev("FUNCTION") then kind = "FUNCTION"
  else if upper~abbrev("END") & upper~words = 1 then kind = "END"
  else if upper~abbrev("RETURN") then kind = "RETURN"
  else if upper~abbrev("STOP") then kind = "STOP"
  else if upper~abbrev("GOTO") | upper~abbrev("GO TO") then kind = "GOTO"
  else if upper~abbrev("IF") then kind = "IF"
  else if upper~abbrev("DO") then kind = "DO"
  else if upper~abbrev("CONTINUE") then kind = "CONTINUE"
  else if upper~abbrev("ELSE") then kind = "ELSE"
  else if upper~abbrev("END IF") | upper = "ENDIF" then kind = "ENDIF"
  else if upper~abbrev("WRITE") | upper~abbrev("PRINT") then kind = "WRITE"
  else if upper~abbrev("READ") then kind = "READ"
  else if upper~abbrev("SELECT CASE") then kind = "SELECT"
  else if upper~abbrev("CASE") then kind = "CASE"
  else if upper~abbrev("END SELECT") | upper = "ENDSELECT" then kind = "ENDSELECT"
  else if upper = "CYCLE" then kind = "CYCLE"
  else if upper = "EXIT" then kind = "EXIT"
  else if upper~abbrev("SAVE") then kind = "SAVE"
  else if upper~abbrev("COMPLEX") then kind = "REFUSEDECL"
  else if upper~abbrev("INTEGER") | upper~abbrev("REAL") | upper~abbrev("CHARACTER") | upper~abbrev("DOUBLE") | upper~abbrev("LOGICAL") then kind = "DECL"
  else if upper~abbrev("PARAMETER") then kind = "PARAMETER"
  else if upper~abbrev("DATA") then kind = "DATA"
  else if upper~abbrev("EQUIVALENCE") then kind = "EQUIV"
  else if upper~abbrev("CALL") then kind = "CALL"
  else if upper~abbrev("OPEN") then kind = "OPEN"
  else if upper~abbrev("IMPLICIT") then kind = "IMPLICIT"
  else if upper~abbrev("FORMAT") then kind = "FORMAT"
  else if upper~abbrev("COMMON") then kind = "COMMON"
  else if upper~abbrev("CHARACTER") then kind = "DECL"
  else if upper~abbrev("PARAMETER") then kind = "PARAMETER"
  else if upper~abbrev("DATA") then kind = "DATA"
  else if upper~abbrev("EQUIVALENCE") then kind = "EQUIV"
  d = .directory~new
  d["label"] = label
  d["kind"] = kind
  d["text"] = stmt
  d["upper"] = upper
  return d

::method execute private
  expose code steps stepBudget output vars keepJournal stopAt journal writes implicitNone formats common aliases labels dataSeen
  use arg from, to
  pc = from
  do while pc <= to & pc <= code~items
    if steps > stepBudget then do
      r = .directory~new; r["outcome"] = "REFUSE"; r["what"] = "STEP_BUDGET"; return r
    end
    if stopAt > 0 & steps >= stopAt then do
      r = .directory~new; r["outcome"] = "STOPPED"; r["what"] = "stopAt"; return r
    end
    steps = steps + 1
    if keepJournal then do
      snap = .directory~new
      snap["outcome"] = "STOPPED"
      snap["what"] = ""
      snap["output"] = output
      snap["steps"] = steps
      snap["vars"] = vars
      journal[steps] = snap
    end
    stmt = code[pc]
    kind = stmt["kind"]
    text = stmt["text"]
    select
      when kind = "END" | kind = "STOP" then do
        r = .directory~new; r["outcome"] = "RETURN"; r["what"] = 0; return r
      end
      when kind = "RETURN" then do
        r = .directory~new; r["outcome"] = "RETURN"; r["what"] = 0; return r
      end
      when kind = "GOTO" then do
        /* computed: GOTO (10, 20, 30), I */
        if text~pos("(") > 0 & text~pos(",") > text~pos("(") then do
          parse var text "GOTO" "(" labs ")" "," idx
          if labs = "" then parse var text "GO TO" "(" labs ")" "," idx
          labs = labs~strip
          idx = idx~strip
          lablist = self~splitList(labs)
          i = self~eval(idx)
          if i >= 1 & i <= lablist~items then do
            target = lablist[i]~strip
            if labels~hasIndex(target) then pc = labels[target]
            else do
              r = .directory~new; r["outcome"] = "REFUSE"; r["what"] = "UNDEFINED_LABEL"; return r
            end
          end
          else pc = pc + 1
        end
        else do
          target = text~word(text~words)
          if labels~hasIndex(target) then pc = labels[target]
          else do
            r = .directory~new; r["outcome"] = "REFUSE"; r["what"] = "UNDEFINED_LABEL"; return r
          end
        end
      end
      when kind = "IF" then do
        pc = self~doIf(stmt, pc)
        if pc = -1 then return self~pendingOutcome
      end
      when kind = "DO" then pc = self~doDo(stmt, pc)
      when kind = "WRITE" then do
        wr = self~doWrite(text)
        if var("wr") & wr~isA(.directory) then do
          if wr["outcome"] = "REFUSE" then return wr
        end
        pc = pc + 1
      end
      when kind = "READ" then do
        rr = self~doRead(text)
        if var("rr") & rr~isA(.directory) then do
          if rr["outcome"] = "REFUSE" then return rr
        end
        pc = pc + 1
      end
      when kind = "DECL" then do
        self~doDecl(text)
        pc = pc + 1
      end
      when kind = "EQUIV" then do
        /* EQUIVALENCE (A, B) — B aliases A */
        body = text~substr(12)~strip
        if body~left(1) = "(" & body~right(1) = ")" then body = body~substr(2, body~length-2)
        parts = self~splitList(body)
        if parts~items >= 2 then do
          target = parts[1]~strip
          do i = 2 to parts~items
            alias = parts[i]~strip
            if alias \= "" then aliases[alias] = target
          end
        end
        pc = pc + 1
      end
      when kind = "DATA" then do
        if dataSeen~hasIndex(pc) then do
          pc = pc + 1
          iterate
        end
        dataSeen[pc] = 1
        /* DATA a, b / 1, 2 / or DATA a / 5 / */
        body = text~substr(5)~strip
        if body~pos("/") > 0 then do
          parse var body names "/" vals "/"
          ns = self~splitList(names)
          vs = self~splitList(vals)
          do i = 1 to ns~items
            n = ns[i]~strip
            if n \= "" & i <= vs~items then vars[n] = self~eval(vs[i]~strip)
          end
        end
        pc = pc + 1
      end
      when kind = "PARAMETER" then do
        self~doParameter(text)
        pc = pc + 1
      end
      when kind = "CALL" then do
        self~doCall(text)
        pc = pc + 1
      end
      when kind = "OPEN" then do
        self~doOpen(text)
        pc = pc + 1
      end
      when kind = "IMPLICIT" then do
        if text~translate~pos("NONE") > 0 then implicitNone = .true
        pc = pc + 1
      end
      when kind = "FORMAT" then do
        lab = stmt["label"]
        if lab \= "" then do
          parse var text "FORMAT" body
          formats[lab] = body~strip
        end
        pc = pc + 1
      end
      when kind = "EQUIV" then do
        /* EQUIVALENCE (A, B) — B aliases A */
        body = text~substr(12)~strip
        if body~left(1) = "(" & body~right(1) = ")" then body = body~substr(2, body~length-2)
        parts = self~splitList(body)
        if parts~items >= 2 then do
          target = parts[1]~strip
          do i = 2 to parts~items
            alias = parts[i]~strip
            if alias \= "" then aliases[alias] = target
          end
        end
        pc = pc + 1
      end
      when kind = "DATA" then do
        /* DATA a, b / 1, 2 / or DATA a / 5 / */
        body = text~substr(5)~strip
        if body~pos("/") > 0 then do
          parse var body names "/" vals "/"
          ns = self~splitList(names)
          vs = self~splitList(vals)
          do i = 1 to ns~items
            n = ns[i]~strip
            if n \= "" & i <= vs~items then vars[n] = self~eval(vs[i]~strip)
          end
        end
        pc = pc + 1
      end
      when kind = "PARAMETER" then do
        /* PARAMETER (N = 12) */
        body = text~substr(10)~strip
        if body~left(1) = "(" & body~right(1) = ")" then body = body~substr(2, body~length-2)
        parts = self~splitList(body)
        do part over parts
          parse var part name "=" val
          name = name~strip
          val = val~strip
          if name \= "" then vars[name] = self~eval(val)
        end
        pc = pc + 1
      end
      when kind = "COMMON" then do
        /* COMMON /name/ a, b, c  or COMMON a, b, c */
        body = text~substr(7)~strip
        if body~left(1) = "/" then do
          parse var body "/" cname "/" vars_list
          cname = cname~strip
        end
        else do
          cname = "BLANK"
          vars_list = body
        end
        if \common~hasIndex(cname) then common[cname] = .directory~new
        parts = self~splitList(vars_list)
        do part over parts
          v = part~strip
          if v \= "" then common[cname][v] = 0
        end
        pc = pc + 1
      end
      when kind = "CONTINUE" then pc = pc + 1
      when kind = "REFUSEDECL" then do
        r = .directory~new; r["outcome"] = "REFUSE"
        r["what"] = "COMPLEX_NOT_HERE"; return r
      end
      when kind = "SAVE" then pc = pc + 1
      when kind = "CYCLE" then do
        r = .directory~new; r["outcome"] = "CYCLE"; r["what"] = 0
        return r
      end
      when kind = "EXIT" then do
        r = .directory~new; r["outcome"] = "EXIT"; r["what"] = 0
        return r
      end
      when kind = "SELECT" then do
        parse var text "SELECT" "CASE" "(" selExpr ")"
        if selExpr = "" then parse var text "SELECT" "(" selExpr ")"
        selVal = self~eval(selExpr~strip)
        defaultPc = 0
        targetPc = 0
        depth = 1
        do i = pc + 1 to code~items
          u = code[i]["upper"]
          if u~abbrev("SELECT CASE") then depth = depth + 1
          if u~abbrev("END SELECT") | u = "ENDSELECT" then do
            depth = depth - 1
            if depth = 0 then do
              endPc = i
              leave
            end
          end
          if depth = 1 & code[i]["kind"] = "CASE" then do
            ct = code[i]["text"]
            if ct~translate~pos("DEFAULT") > 0 then defaultPc = i
            else do
              parse var ct "CASE" "(" caseExpr ")"
              if self~eval(caseExpr~strip) = selVal then targetPc = i
            end
          end
        end
        if targetPc = 0 then targetPc = defaultPc
        if targetPc > 0 then pc = targetPc + 1
        else pc = endPc + 1
      end
      when kind = "CASE" then do
        /* reached from the previous branch: skip to END SELECT */
        depth = 1
        do i = pc + 1 to code~items
          u = code[i]["upper"]
          if u~abbrev("SELECT CASE") then depth = depth + 1
          if u~abbrev("END SELECT") | u = "ENDSELECT" then do
            depth = depth - 1
            if depth = 0 then do
              pc = i + 1
              leave
            end
          end
        end
      end
      when kind = "ENDSELECT" then pc = pc + 1
      when kind = "ELSE" then do
        /* THEN branch was taken; skip to matching END IF */
        depth = 1
        do i = pc + 1 to code~items
          u = code[i]["upper"]
          if u~abbrev("IF") & u~pos("THEN") > 0 then depth = depth + 1
          if u~abbrev("END IF") | u = "ENDIF" then do
            depth = depth - 1
            if depth = 0 then do
              pc = i + 1
              leave
            end
          end
        end
      end
      otherwise do
        if text~pos("=") > 0 then do
          ar = self~doAssign(text)
          if var("ar") & ar~isA(.directory) then do
            if ar["outcome"] = "REFUSE" then return ar
          end
        end
        pc = pc + 1
      end
    end
  end
  r = .directory~new; r["outcome"] = "RETURN"; r["what"] = 0; return r

::method doAssign private
  expose vars writes steps implicitNone failBounds aliases
  numeric digits 18
  use arg text
  parse var text left "=" right
  left = left~strip
  if aliases~hasIndex(left) then left = aliases[left]
  val = self~eval(right~strip)
  if val~isA(.directory) then do
    if val["outcome"] = "REFUSE" then return val
  end
  old = 0
  if \vars~hasIndex(left) & \implicitNone & left~pos("(") = 0 then do
    /* implicit: I-N integer, else real */
    c = left~left(1)~translate
    if c >= "I" & c <= "N" then vars[left] = 0
    else vars[left] = 0.0
  end
  if vars~hasIndex(left) then old = vars[left]
  if left~pos("(") > 0 then do
    parse var left name "(" idx ")"
    name = name~strip
    if idx~pos(",") > 0 then do
      idxParts = self~splitList(idx)
      i = self~eval(idxParts[1]) * 10000 + self~eval(idxParts[2])
    end
    else i = self~eval(idx)
    if failBounds & (i < 1 | i > 1000) then do
      r = .directory~new
      r["outcome"] = "REFUSE"
      r["what"] = "BOUNDS"
      return r
    end
    if \vars~hasIndex(name) then vars[name] = .array~new
    vars[name][i] = val
    writes~append(.array~of(steps, name||"("||i||")", old, val))
  end
  else do
    if datatype(val, "W") & (val > 2147483647 | val < -2147483648) then do
      r = .directory~new
      r["outcome"] = "REFUSE"
      r["what"] = "INTEGER_OVERFLOW"
      return r
    end
    vars[left] = val
    writes~append(.array~of(steps, left, old, val))
  end
  return .nil

::method doDecl private
  expose vars
  use arg text
  if text~translate~abbrev("DOUBLE PRECISION") then -
    rest = text~substr(text~wordIndex(3))
  else rest = text~substr(text~wordIndex(2))
  names = self~splitList(rest)
  do n over names
    n = n~strip
    if n~pos("(") > 0 then do
      parse var n name "(" dims ")"
      if \vars~hasIndex(name~strip) then vars[name~strip] = .array~new
    end
    else if \vars~hasIndex(n) then vars[n] = 0
  end

::method doParameter private
  expose vars
  use arg text
  parse var text "PARAMETER" "(" body ")"
  parse var body name "=" expr
  vars[name~strip] = self~eval(expr)

::method doOpen private
  expose unitConvert
  use arg text
  /* OPEN(unit, CONVERT='BIG_ENDIAN'|'LITTLE_ENDIAN'|'NATIVE') */
  parse var text "OPEN" "(" body ")"
  unit = ""
  convert = ""
  parts = body~makeArray(",")
  do part over parts
    part = part~strip
    if part~pos("=") = 0 then unit = part
    else do
      parse var part key "=" val
      key = key~strip~translate
      val = val~strip
      if val~left(1) = "'" | val~left(1) = '"' then val = val~substr(2, val~length-2)
      if key = "CONVERT" then convert = val~translate
      if key = "UNIT" then unit = val
    end
  end
  if unit \= "" & convert \= "" then unitConvert[unit] = convert

::method effectiveOrder private
  expose dialect unitConvert
  use arg unit
  if unitConvert~hasIndex(unit) then do
    c = unitConvert[unit]
    if c = "LITTLE_ENDIAN" then return "little"
    if c = "BIG_ENDIAN" | c = "NATIVE" then return "big"
  end
  return dialect~byteOrder

::method doWriteUnformatted private
  expose units dialect
  use arg unit, list
  if \units~hasIndex(unit) then units[unit] = ""
  order = self~effectiveOrder(unit)
  /* temporary dialect clone for the unit's convert */
  d = dialect
  if order \= dialect~byteOrder then do
    opts = .directory~new
    opts["BYTEORDER"] = order
    d = .FtDialect~new(opts)
  end
  payload = ""
  items = self~splitList(list)
  do item over items
    item = item~strip
    val = self~eval(item)
    payload = payload || d~packInteger(val, d~integerBytes)
  end
  /* 4-byte record marker, same order as the unit */
  lenb = d~packInteger(length(payload), 4)
  units[unit] = units[unit] || lenb || payload || lenb

::method unitBytes
  expose units
  use arg unit
  if units~hasIndex(unit) then return units[unit]
  return ""


::method splitList private
  use arg text
  out = .array~new
  depth = 0
  inq = 0
  q = ""
  cur = ""
  do i = 1 to length(text)
    c = substr(text, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do
      inq = 1
      q = c
      cur = cur || c
    end
    else if inq = 1 & c = q then do
      inq = 0
      cur = cur || c
    end
    else if inq = 0 then do
      if c = "(" then depth = depth + 1
      if c = ")" then depth = depth - 1
      if c = "," & depth = 0 then do
        out~append(cur~strip)
        cur = ""
      end
      else cur = cur || c
    end
    else cur = cur || c
  end
  if cur~strip \= "" then out~append(cur~strip)
  return out


::method applyFormat private
  expose output
  use arg fmt, list
  /* strip outer parens */
  fmt = fmt~strip
  if fmt~left(1) = "(" & fmt~right(1) = ")" then fmt = fmt~substr(2, fmt~length-2)
  items = self~splitList(list)
  /* walk format: quoted strings, nX, Iw */
  i = 1
  pos = 1
  line = ""
  do while pos <= length(fmt)
    /* skip commas and spaces */
    do while pos <= length(fmt) & (substr(fmt, pos, 1) = "," | substr(fmt, pos, 1) = " ")
      pos = pos + 1
    end
    if pos > length(fmt) then leave
    c = substr(fmt, pos, 1)
    if c = "'" | c = '"' then do
      q = c
      p2 = pos + 1
      do while p2 <= length(fmt) & substr(fmt, p2, 1) \= q
        p2 = p2 + 1
      end
      line = line || fmt~substr(pos+1, p2-pos-1)
      pos = p2 + 1
    end
    else if c~datatype("W") then do
      /* number then descriptor */
      n = ""
      do while pos <= length(fmt) & substr(fmt, pos, 1)~datatype("W")
        n = n || substr(fmt, pos, 1)
        pos = pos + 1
      end
      d = substr(fmt, pos, 1)~translate
      pos = pos + 1
      if d = "X" then do
        do n
          line = line || " "
        end
      end
      else if d = "I" then do
        w = ""
        do while pos <= length(fmt) & substr(fmt, pos, 1)~datatype("W")
          w = w || substr(fmt, pos, 1)
          pos = pos + 1
        end
        if w = "" then w = 10
        if i <= items~items then do
          line = line || right(self~eval(items[i]), w)
          i = i + 1
        end
      end
      else if d = "F" then do
        w = ""
        do while pos <= length(fmt) & substr(fmt, pos, 1)~datatype("W")
          w = w || substr(fmt, pos, 1)
          pos = pos + 1
        end
        dgt = 2
        if pos <= length(fmt) & substr(fmt, pos, 1) = "." then do
          pos = pos + 1
          dgt = ""
          do while pos <= length(fmt) & substr(fmt, pos, 1)~datatype("W")
            dgt = dgt || substr(fmt, pos, 1)
            pos = pos + 1
          end
        end
        if w = "" then w = 10
        if i <= items~items then do
          v = self~eval(items[i])
          n = trunc(v * 10**dgt + 0.5) / 10**dgt
          line = line || right(n, w)
          i = i + 1
        end
      end
    end
    else do
      /* letter descriptor */
      d = c~translate
      pos = pos + 1
      if d = "I" then do
        w = ""
        do while pos <= length(fmt) & substr(fmt, pos, 1)~datatype("W")
          w = w || substr(fmt, pos, 1)
          pos = pos + 1
        end
        if w = "" then w = 10
        if i <= items~items then do
          line = line || right(self~eval(items[i]), w)
          i = i + 1
        end
      end
      else if d = "F" then do
        w = ""
        do while pos <= length(fmt) & substr(fmt, pos, 1)~datatype("W")
          w = w || substr(fmt, pos, 1)
          pos = pos + 1
        end
        dgt = 2
        if pos <= length(fmt) & substr(fmt, pos, 1) = "." then do
          pos = pos + 1
          dgt = ""
          do while pos <= length(fmt) & substr(fmt, pos, 1)~datatype("W")
            dgt = dgt || substr(fmt, pos, 1)
            pos = pos + 1
          end
        end
        if w = "" then w = 10
        if i <= items~items then do
          v = self~eval(items[i])
          n = trunc(v * 10**dgt + 0.5) / 10**dgt
          line = line || right(n, w)
          i = i + 1
        end
      end
      else if d = "E" then do
        w = ""
        do while pos <= length(fmt) & substr(fmt, pos, 1)~datatype("W")
          w = w || substr(fmt, pos, 1)
          pos = pos + 1
        end
        if w = "" then w = 14
        if i <= items~items then do
          v = self~eval(items[i])
          if v = 0 then sci = "0.000000E+00"
          else do
            av = abs(v)
            exp = 0
            if av >= 1 then do
              do while av >= 10
                av = av / 10
                exp = exp + 1
              end
            end
            else do
              do while av < 1
                av = av * 10
                exp = exp - 1
              end
            end
            man = v / 10**exp
            sign = "+"
            if exp < 0 then do
              sign = "-"
              exp = -exp
            end
            sci = man~format(1, 6) || "E" || sign || right(exp, 2, "0")
          end
          line = line || right(sci, w)
          i = i + 1
        end
      end
      else if d = "A" then do
        w = ""
        do while pos <= length(fmt) & substr(fmt, pos, 1)~datatype("W")
          w = w || substr(fmt, pos, 1)
          pos = pos + 1
        end
        if i <= items~items then do
          v = self~eval(items[i])
          if w = "" then line = line || v
          else line = line || left(v, w)
          i = i + 1
        end
      end
      else pos = pos + 1
    end
  end
  output = output || line || "0A"x


::method doFunction private
  expose code vars
  use arg fname, fargs
  /* find function */
  do i = 1 to code~items
    if code[i]["kind"] = "FUNCTION" then do
      u = code[i]["upper"]
      /* extract name: REAL FUNCTION FUN(X,Y,Z) */
      p = u~pos("FUNCTION")
      if p > 0 then do
        rest = u~substr(p+8)~strip
        if rest~pos("(") > 0 then rest = rest~substr(1, rest~pos("(")-1)
        rest = rest~strip
        if rest = fname~translate then do
          /* bind args */
          t = code[i]["text"]
          parse var t . . "(" dummies ")"
          if dummies \= "" & fargs \= "" then do
            ds = dummies~makeArray(",")
            as = self~splitList(fargs)
            do j = 1 to ds~items
              if j <= as~items then vars[ds[j]~strip] = self~eval(as[j]~strip)
            end
          end
          /* execute until END */
          self~execute(i+1, code~items)
          /* return value is the function name variable */
          if vars~hasIndex(fname) then return vars[fname]
          return 0
        end
      end
    end
  end
  return .nil

::method formatItem private
  use arg fmt, val
  /* very small subset: Iw, Fw.d, Aw, X, and nIw repeat */
  fmt = fmt~strip~translate
  if fmt~right(1) = ")" then fmt = fmt~substr(1, fmt~length-1)
  /* strip leading repeat count for now (single item) */
  if fmt~left(1)~datatype("W") then do
    i = 1
    do while i <= length(fmt) & substr(fmt, i, 1)~datatype("W")
      i = i + 1
    end
    fmt = fmt~substr(i)
  end
  if fmt~left(1) = "I" then do
    w = fmt~substr(2)
    if w = "" then w = 10
    s = val
    return right(s, w)
  end
  if fmt~left(1) = "F" then do
    parse var fmt "F" w "." d
    if w = "" then w = 10
    if d = "" then d = 2
    /* simple fixed */
    n = trunc(val * 10**d + 0.5) / 10**d
    return right(n, w)
  end
  if fmt~left(1) = "A" then do
    w = fmt~substr(2)
    if w = "" then return val
    return left(val, w)
  end
  if fmt = "X" then return " "
  return val

::method doWrite private
  expose output vars formats failWrite
  use arg text
  if failWrite then do
    r = .directory~new
    r["outcome"] = "REFUSE"
    r["what"] = "WRITE_FAILURE"
    return r
  end
  /* PRINT nnn, list — labeled format */
  if text~abbrev("PRINT") & text~pos(",") > 0 then do
    parse var text "PRINT" lab "," list
    lab = lab~strip
    if lab~datatype("W") & formats~hasIndex(lab) then do
      self~applyFormat(formats[lab], list)
      return .nil
    end
  end
  /* formatted: WRITE(*, 'fmt') list — format must be inside the control parens */
  pOpen = text~pos("(")
  pClose = 0
  if pOpen > 0 then do
  depth = 0
  inq = 0
  q = ""
  do i = pOpen to length(text)
    c = substr(text, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do
      inq = 1
      q = c
    end
    else if inq = 1 & c = q then inq = 0
    else if inq = 0 then do
      if c = "(" then depth = depth + 1
      if c = ")" then do
        depth = depth - 1
        if depth = 0 then do
          pClose = i
          leave
        end
      end
    end
  end
  end
  if pOpen > 0 & pClose > pOpen then do
    control = text~substr(pOpen+1, pClose-pOpen-1)
    if control~pos("'") > 0 | control~pos('"') > 0 then do
      q = "'"
      if control~pos('"') > 0 & (control~pos("'") = 0 | control~pos('"') < control~pos("'")) then q = '"'
      p1 = control~pos(q)
      p2 = control~pos(q, p1+1)
      if p2 > p1 then do
        fmt = control~substr(p1+1, p2-p1-1)
        list = text~substr(pClose+1)
        items = self~splitList(list)
        parts = fmt~makeArray(",")
        line = ""
        do i = 1 to items~items
          f = ""
          if parts~items >= i then do
            f = parts[i]~strip
            if f~right(1) = ")" then f = f~substr(1, f~length-1)
          end
          line = line || self~formatItem(f, self~eval(items[i]))
        end
        output = output || line || "0A"x
        return .nil
      end
    end
  end
  /* unformatted: WRITE(unit) list */
  if text~pos("WRITE") > 0 & text~pos("*,*") = 0 & text~pos("*") = 0 then do
    parse var text "WRITE" "(" unit ")" list
    self~doWriteUnformatted(unit~strip, list)
    return .nil
  end
  if text~pos("WRITE") > 0 then parse var text "WRITE" "(" . "," . ")" list
  else parse var text "PRINT" "*" "," list
  if list = "" then list = text~substr(text~wordIndex(2))
  items = self~splitList(list)
  line = ""
  do item over items
    item = item~strip
    if item~left(1) = "'" | item~left(1) = '"' then
      line = line || item~substr(2, item~length-2)
    else
      line = line || self~eval(item)
    line = line || " "
  end
  output = output || line~strip || "0A"x
  return .nil

::method doRead private
  expose input vars units dialect unitConvert failRead failEOF formats
  use arg text
  /* READ nnn, list — labeled format */
  if text~abbrev("READ") & text~pos(",") > 0 & text~pos("(") = 0 then do
    parse var text "READ" lab "," list
    lab = lab~strip
    if lab~datatype("W") & formats~hasIndex(lab) then do
      /* for now, just consume from input like unformatted */
      names = self~splitList(list)
      words = input~makeArray(" ")
      do i = 1 to names~items
        if words~items >= i then vars[names[i]~strip] = words[i]
      end
      return .nil
    end
  end
  if failRead then do
    r = .directory~new
    r["outcome"] = "REFUSE"
    r["what"] = "READ_FAILURE"
    return r
  end
  if failEOF then do
    r = .directory~new
    r["outcome"] = "REFUSE"
    r["what"] = "EOF"
    return r
  end
  /* internal file: READ(cvar, *) list  (tolerate spaces) */
  compact = text~changestr(" ", "")
  if compact~pos(",*)") > 0 & compact~pos("*,*") = 0 then do
    parse var text "READ" "(" unit "," . ")" list
    unit = unit~strip
    if vars~hasIndex(unit) then do
      buf = vars[unit]
      names = self~splitList(list)
      words = buf~makeArray(" ")
      do i = 1 to names~items
        if words~items >= i then vars[names[i]~strip] = words[i]
      end
      return .nil
    end
  end
  /* unformatted READ(unit) list */
  if text~pos("*,*") = 0 & text~pos("*") = 0 then do
    parse var text "READ" "(" unit ")" list
    unit = unit~strip
    if \units~hasIndex(unit) then return
    order = self~effectiveOrder(unit)
    d = dialect
    if order \= dialect~byteOrder then do
      opts = .directory~new
      opts["BYTEORDER"] = order
      d = .FtDialect~new(opts)
    end
    raw = units[unit]
    if length(raw) >= 4 then raw = substr(raw, 5)
    items = list~makeArray(",")
    do item over items
      item = item~strip
      if length(raw) < 4 then leave
      chunk = substr(raw, 1, 4)
      raw = substr(raw, 5)
      vars[item] = d~unpackInteger(chunk)
    end
    return .nil
  end
  /* formatted READ(*,*) list from input */
  parse var text "READ" "(" . "," . ")" list
  if list = "" then return .nil
  names = list~makeArray(",")
  words = input~makeArray(" ")
  do i = 1 to names~items
    if words~items >= i then vars[names[i]~strip] = words[i]
  end
  return .nil

::method doCall private
  expose code labels vars
  use arg text
  parse var text "CALL" name "(" args ")"
  if args = "" then parse var text "CALL" name
  name = name~strip
  argNames = .array~new
  argVals = .array~new
  if args \= "" then do
    parts = self~splitList(args)
    do part over parts
      p = part~strip
      argNames~append(p)
      argVals~append(self~eval(p))
    end
  end
  do i = 1 to code~items
    subName = code[i]["upper"]~word(2)
    if subName~pos("(") > 0 then subName = subName~substr(1, subName~pos("(")-1)
    if code[i]["kind"] = "SUBROUTINE" & subName = name~translate then do
      t = code[i]["text"]
      parse var t . . "(" dummies ")"
      if dummies \= "" then do
        ds = dummies~makeArray(",")
        do j = 1 to ds~items
          if j <= argVals~items then vars[ds[j]~strip] = argVals[j]
        end
      end
      self~execute(i+1, code~items)
      /* copy back */
      if dummies \= "" then do
        ds = dummies~makeArray(",")
        do j = 1 to ds~items
          if j <= argNames~items then do
            dummy = ds[j]~strip
            if vars~hasIndex(dummy) then vars[argNames[j]] = vars[dummy]
          end
        end
      end
      return .nil
    end
  end
  return .nil

::method doIf private
  expose code labels
  use arg stmt, pc
  text = stmt["text"]
  if text~pos("THEN") > 0 then do
    parse var text "IF" "(" cond ")" "THEN"
    if self~eval(cond) \= 0 then return pc + 1
    depth = 1
    do i = pc + 1 to code~items
      u = code[i]["upper"]
      if u~abbrev("IF") & u~pos("THEN") > 0 then depth = depth + 1
      if u~abbrev("END IF") | u = "ENDIF" then do
        depth = depth - 1
        if depth = 0 then return i + 1
      end
      if u~abbrev("ELSE") & depth = 1 then return i + 1
    end
  end
  parse var text "IF" "(" expr ")" labs
  labs = labs~strip
  if labs \= "" & \labs~left(1)~datatype("W") then do
    /* logical IF: IF (cond) statement */
    if self~eval(expr) = 0 then return pc + 1
    savedCode = code
    code = .array~of(self~parseStmt(labs))
    res = self~execute(1, 1)
    code = savedCode
    if res["outcome"] = "CYCLE" | res["outcome"] = "EXIT" | -
       res["outcome"] = "REFUSE" then do
      self~pendingOutcome = res
      return -1
    end
    return pc + 1
  end
  val = self~eval(expr)
  lablist = labs~makeArray(",")
  if val < 0 then target = lablist[1]
  else if val = 0 then target = lablist[2]
  else target = lablist[3]
  if labels~hasIndex(target~strip) then return labels[target~strip]
  return pc + 1

::method doDo private
  expose code vars labels
  use arg stmt, pc
  text = stmt["text"]
  /* DO var = start, end [, step]   or   DO label var = start, end */
  label = ""
  parse var text "DO" rest
  rest = rest~strip
  /* DO WHILE (cond) */
  if rest~abbrev("WHILE") then do
    parse var rest "WHILE" "(" cond ")"
    bodyStart = pc + 1
    bodyEnd = code~items
    do i = pc + 1 to code~items
      u = code[i]["upper"]
      if u~abbrev("END DO") | u = "ENDDO" then do
        bodyEnd = i
        leave
      end
    end
    do while self~eval(cond) \= 0
      res = self~execute(bodyStart, bodyEnd - 1)
      if res["outcome"] = "EXIT" then leave
    end
    return bodyEnd + 1
  end
  /* leading numeric label even when assignment follows: DO 10 I = 1, 5 */
  if rest~left(1)~datatype("W") then do
    parse var rest maybe rest2
    if maybe~datatype("W") & rest2~strip \= "" then do
      label = maybe
      rest = rest2~strip
    end
  end
  parse var rest var "=" start "," end
  var = var~strip
  s = self~eval(start)
  e = self~eval(end)
  step = 1
  if end~pos(",") > 0 then do
    parse var end end "," st
    step = self~eval(st)
  end
  /* find body end: labeled CONTINUE, or next END DO / ENDDO */
  bodyStart = pc + 1
  bodyEnd = code~items
  if label \= "" & labels~hasIndex(label) then bodyEnd = labels[label]
  else do i = pc + 1 to code~items
    u = code[i]["upper"]
    if u~abbrev("END DO") | u = "ENDDO" | u~abbrev("CONTINUE") then do
      bodyEnd = i
      leave
    end
  end
  i = s
  do while (step >= 0 & i <= e) | (step < 0 & i >= e)
    vars[var] = i
    res = self~execute(bodyStart, bodyEnd - 1)
    if res["outcome"] = "EXIT" then leave
    if res["outcome"] = "REFUSE" then return bodyEnd + 1
    i = i + step
  end
  return bodyEnd + 1


::method bitAnd private
  use arg a, b
  numeric digits 12
  r = 0
  m = 1
  do 32
    if (a // 2) = 1 & (b // 2) = 1 then r = r + m
    a = a % 2
    b = b % 2
    m = m * 2
  end
  return r


::method bitXor private
  use arg a, b
  numeric digits 12
  r = 0
  m = 1
  do 32
    ba = a // 2
    bb = b // 2
    if ba \= bb then r = r + m
    a = a % 2
    b = b % 2
    m = m * 2
  end
  return r

::method bitNot private
  use arg a
  numeric digits 12
  r = 0
  m = 1
  do 32
    if (a // 2) = 0 then r = r + m
    a = a % 2
    m = m * 2
  end
  return r

::method bitShift private
  use arg a, n
  numeric digits 12
  if n = 0 then return a
  if n > 0 then do
    do n
      a = a * 2
    end
    return a
  end
  do -n
    a = a % 2
  end
  return a

::method bitOr private
  use arg a, b
  numeric digits 12
  r = 0
  m = 1
  do 32
    if (a // 2) = 1 | (b // 2) = 1 then r = r + m
    a = a % 2
    b = b % 2
    m = m * 2
  end
  return r


::method findOp private
  use arg expr, op
  depth = 0
  inq = 0
  q = ""
  do i = 1 to length(expr) - length(op) + 1
    c = substr(expr, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do
      inq = 1
      q = c
    end
    else if inq = 1 & c = q then inq = 0
    else if inq = 0 then do
      if c = "(" then depth = depth + 1
      if c = ")" then depth = depth - 1
      if depth = 0 & substr(expr, i, length(op)) = op then return i
    end
  end
  return 0

::method eval private
  expose vars failDiv aliases
  numeric digits 18
  use arg expr
  expr = expr~strip
  if expr = "" then return 0
  if expr~translate = ".TRUE." then return 1
  if expr~translate = ".FALSE." then return 0
  if expr~verify("0123456789.+-DEde") = 0 & -
     (expr~translate~pos("D") > 0) then -
    return expr~translate~changeStr("D", "E") + 0
  /* real literal: digits with a dot */
  if expr~pos(".") > 0 & expr~verify("0123456789.") = 0 then return expr + 0
  if expr~datatype("N") then return expr
  if expr~left(1) = "'" | expr~left(1) = '"' then return expr~substr(2, expr~length-2)
  /* parenthesized subexpression */
  if expr~left(1) = "(" & expr~right(1) = ")" then do
    inner = expr~substr(2, expr~length-2)
    return self~eval(inner)
  end
  /* function call: NAME(args) */
  if expr~pos("(") > 0 & expr~pos(")") = expr~length then do
    parse var expr fname "(" fargs ")"
    fname = fname~strip
    fval = self~doFunction(fname, fargs)
    if fval \= .nil then return fval
  end
  if aliases~hasIndex(expr) then expr = aliases[expr]
  if vars~hasIndex(expr) then return vars[expr]
  if expr~pos("(") > 0 then do
    parse var expr name "(" arg ")"
    name = name~strip~translate
    if name = "ABS" then return abs(self~eval(arg))
    if name = "MOD" then do
      parse var arg a "," b
      return self~eval(a) // self~eval(b)
    end
    if name = "HUGE" then do
      return self~dialect~huge(4)
    end
    if name = "MIN" then do
      parts = self~splitList(arg)
      m = self~eval(parts[1])
      do i = 2 to parts~items
        v = self~eval(parts[i])
        if v < m then m = v
      end
      return m
    end
    if name = "MAX" then do
      parts = self~splitList(arg)
      m = self~eval(parts[1])
      do i = 2 to parts~items
        v = self~eval(parts[i])
        if v > m then m = v
      end
      return m
    end
    if name = "SIGN" then do
      parse var arg a "," b
      va = self~eval(a)
      vb = self~eval(b)
      if vb >= 0 then return abs(va)
      return -abs(va)
    end
    if name = "SQRT" then do
      v = self~eval(arg)
      if v <= 0 then return 0
      /* Newton */
      x = v
      do 20
        x = (x + v / x) / 2
      end
      return trunc(x * 1000 + 0.5) / 1000
    end
    if name = "IAND" then do
      parse var arg a "," b
      return self~bitAnd(self~eval(a), self~eval(b))
    end
    if name = "IOR" then do
      parse var arg a "," b
      return self~bitOr(self~eval(a), self~eval(b))
    end
    if name = "IEOR" then do
      parse var arg a "," b
      return self~bitXor(self~eval(a), self~eval(b))
    end
    if name = "NOT" then do
      return self~bitNot(self~eval(arg))
    end
    if name = "ISHFT" then do
      parse var arg a "," b
      return self~bitShift(self~eval(a), self~eval(b))
    end
    if vars~hasIndex(name~strip) then do
      if arg~pos(",") > 0 then do
        argParts = self~splitList(arg)
        flat = self~eval(argParts[1]) * 10000 + -
          self~eval(argParts[2])
        return vars[name~strip][flat]
      end
      return vars[name~strip][self~eval(arg)]
    end
  end
  p = self~findOp(expr, "+")
  if p > 0 then return self~eval(expr~substr(1, p-1)) + self~eval(expr~substr(p+1))
  p = self~findOp(expr, "-")
  if p > 1 then return self~eval(expr~substr(1, p-1)) - self~eval(expr~substr(p+1))
  p = self~findOp(expr, "*")
  if p > 0 then return self~eval(expr~substr(1, p-1)) * self~eval(expr~substr(p+1))
  p = self~findOp(expr, "/")
  if p > 0 then do
    den = self~eval(expr~substr(p+1))
    if den = 0 then do
      r = .directory~new
      r["outcome"] = "REFUSE"
      r["what"] = "DIV_ZERO"
      return r
    end
    return self~eval(expr~substr(1, p-1)) / den
  end
  if expr~pos("**") > 0 then do
    parse var expr a "**" b
    return self~eval(a) ** self~eval(b)
  end
  /* relational operators */
  if expr~pos(".LT.") > 0 then do
    parse var expr a ".LT." b
    if self~eval(a) < self~eval(b) then return 1
    return 0
  end
  if expr~pos(".GT.") > 0 then do
    parse var expr a ".GT." b
    if self~eval(a) > self~eval(b) then return 1
    return 0
  end
  if expr~pos(".EQ.") > 0 then do
    parse var expr a ".EQ." b
    if self~eval(a) = self~eval(b) then return 1
    return 0
  end
  if expr~pos(".LE.") > 0 then do
    parse var expr a ".LE." b
    if self~eval(a) <= self~eval(b) then return 1
    return 0
  end
  if expr~pos(".GE.") > 0 then do
    parse var expr a ".GE." b
    if self~eval(a) >= self~eval(b) then return 1
    return 0
  end
  if expr~pos(".NE.") > 0 then do
    parse var expr a ".NE." b
    if self~eval(a) \= self~eval(b) then return 1
    return 0
  end
  if expr~pos(".GT.") > 0 | expr~pos(">") > 0 then do
    parse var expr a ".GT." b
    if a = "" then parse var expr a ">" b
    return (self~eval(a) > self~eval(b))
  end
  if expr~pos(".EQ.") > 0 | expr~pos("==") > 0 then do
    parse var expr a ".EQ." b
    if a = "" then parse var expr a "==" b
    return (self~eval(a) = self~eval(b))
  end
  if expr~abbrev("ABS(") then return abs(self~eval(expr~substr(5, expr~length-5)))
  if expr~abbrev("INT(") then return trunc(self~eval(expr~substr(5, expr~length-5)))
  if expr~abbrev("SQRT(") then return sqrt(self~eval(expr~substr(6, expr~length-6)))
  if expr~abbrev("MOD(") then do
    parse var expr "MOD(" a "," b ")"
    return self~eval(a) // self~eval(b)
  end
  return 0

::method debugDump
  expose code steps
  say "code items:" code~items "steps:" steps
  do i = 1 to code~items
    say i code[i]["kind"] "[" code[i]["text"] "]"
  end

