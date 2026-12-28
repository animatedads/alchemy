/* RepairJcl.cls -- check and fix z/OS JCL an LLM (or a hand edit) got wrong.
 *
 *  Architecture: Tom Dyer (a mainframe validator and fixer: JCL is what no
 *    LLM writes right first time).  Code: Claude (Fable 5.2); corrected against
 *    a real JES2 by Claude (Opus 5.6), 2026-12-21.
 *  The rules are those of IBM's z/OS MVS JCL Reference (SA23-1385), written
 *  from knowledge of it, and checked against JES2 of MVS 3.7 and 3.8j under
 *  Hercules where that system has the feature: see the README.
 *
 *  JclRepair~repair(text) -> Directory text, edits (code, line, what),
 *    hang_on ("" | AMBIGUOUS | INCOMPLETE | REFUSED), valid, warnings, and
 *    partial (when REFUSED: the text with every fix SLAM could make).
 *  JclRepair~check(text) -> "" or the first error.
 *  JclRepair~shape(text) -> the statements without layout or comments.
 *
 *  A deck is read as card images: // in columns 1-2, name from column 3,
 *  operation, operands to column 71, continuation after a comma with the next
 *  card's text in columns 4-16; columns 73-80 are sequence numbers. In-stream
 *  data (DD * and DD DATA) is never changed.
 *
 *  Errors are what JES rejects, or accepts and reads as something else (a
 *  stray card becomes in-stream data, a late continuation a comment, the text
 *  after a blank a comment). Warnings are accepted by JES and probably not
 *  meant; they are listed and never fixed.
 *
 *  Edit codes: FENCE_REMOVED PROSE_REMOVED TAB SMART_CHARS DQUOTE INDENTED
 *  BLANK_LINE C_COMMENT KEYWORD_IN_NAME BLANK_IN_OPERAND TRAILING_COMMA
 *  MISSING_COMMA MISSING_SLASHES CONT_IN_COL3 CONT_PAST_16 CODE_PAST_71
 *  COMMENT_TOO_LONG COMMENT_PAST_71 LOWERCASE LOWER_VALUE_QUOTED(A) PATH_QUOTED KEYWORD_FIXED
 *  VALUE_FIXED DISP_PARENS PARM_PARENS PARM_QUOTED SPACE_PARENS VOL_SER(A) COND_OP
 *  IF_THEN IF_OPERATOR NAME_FIXED(A) SYMBOL_DOT ENDIF_ADDED(I) NO_FIX
 *  (A) sets AMBIGUOUS, (I) sets INCOMPLETE.
 */
::requires "RepairJson.cls"

::class JclRepair public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"

::method repair class
  use strict arg text
  out = .directory~new
  edits = .array~new
  out["edits"] = edits; out["warnings"] = .array~new
  body = self~extract(text, edits)
  L = self~split(body)
  deck = .JclDeck~new(L)
  deck~scan
  if \deck~isJcl then do
    edits~append(.RepairEdit~make("NO_FIX", 1, "no JCL statement found (a JCL statement starts with // in column 1)"))
    out["text"] = text; out["hang_on"] = "REFUSED"; out["valid"] = 0
    return out
  end
  if edits~items = 0 & deck~errors~items = 0 then do
    out["text"] = text; out["hang_on"] = ""; out["valid"] = 1
    out["warnings"] = self~notes(deck~warnings)
    return out
  end
  out["valid"] = 0
  hang = ""
  stuck = .false
  do pass = 1 to 600
    p = deck~firstFix
    if p == .nil then leave
    newL = self~splice(L, p["fix"])
    if newL~makeString("L", "0a"x) == L~makeString("L", "0a"x) then do
      stuck = .true
      leave
    end
    edits~append(.RepairEdit~make(p["code"], p["line"], p["what"]))
    if p["flag"] == "A" then hang = "AMBIGUOUS"
    if p["flag"] == "I" & hang == "" then hang = "INCOMPLETE"
    L = newL
    deck = .JclDeck~new(L)
    deck~scan
  end
  errs = deck~errors
  if errs~items > 0 | stuck | pass > 600 then do
    do e over errs
      edits~append(.RepairEdit~make("NO_FIX", e["line"], e["code"] || ":" e["what"]))
    end
    if errs~items = 0 then edits~append(.RepairEdit~make("NO_FIX", 1, "the repair did not settle"))
    out["text"] = text; out["partial"] = self~join(L, body); out["hang_on"] = "REFUSED"
    out["warnings"] = self~notes(deck~warnings)
    return out
  end
  out["text"] = self~join(L, body); out["hang_on"] = hang
  out["warnings"] = self~notes(deck~warnings)
  return out

::method check class
  use strict arg text
  deck = .JclDeck~new(self~split(text))
  deck~scan
  if \deck~isJcl then return "not JCL"
  errs = deck~errors
  if errs~items = 0 then return ""
  return "line" errs[1]["line"] || ":" errs[1]["code"] errs[1]["what"]

/* every problem in the text as it stands: Directory code, line, what, sev */
::method problems class
  use strict arg text
  deck = .JclDeck~new(self~split(text))
  deck~scan
  return deck~probs

/* the statements without layout: name, operation and operands of each, and
   in-stream data as written */
::method shape class
  use strict arg text
  deck = .JclDeck~new(self~split(text))
  deck~scan
  return deck~shape~makeString("L", "0a"x)

::method notes class
  use strict arg ws
  a = .array~new
  do w over ws
    a~append(.RepairEdit~make(w["code"], w["line"], w["what"]))
  end
  return a

::method split class
  use strict arg body
  t = body~changeStr("0d0a"x, "0a"x)~changeStr("0d"x, "0a"x)
  if t~right(1) == "0a"x then t = t~left(t~length - 1)
  return t~makeArray("0a"x)

::method join class
  use strict arg L, body
  t = L~makeString("L", "0a"x)
  if body~right(1) == "0a"x then t = t || "0a"x
  return t

::method splice class
  use strict arg L, fix
  out = .array~new
  from = fix[1]; count = fix[2]; put = fix[3]
  do k = 1 to from - 1
    out~append(L[k])
  end
  do x over put
    out~append(x)
  end
  do k = from + count to L~items
    out~append(L[k])
  end
  return out

/* the JCL inside a reply: a fenced block that holds a // line, and no prose
   before the first JCL line */
::method extract class
  use strict arg text, edits
  t = text
  f = t~pos("```")
  do while f > 0
    nl = t~pos("0a"x, f)
    if nl = 0 then leave
    close = t~pos("```", nl)
    if close = 0 then leave
    inner = t~substr(nl + 1, close - nl - 1)
    if inner~left(2) == "//" | inner~pos("0a"x || "//") > 0 then do
      edits~append(.RepairEdit~make("FENCE_REMOVED", 1, "code fence" t~substr(f + 3, nl - f - 3)~strip))
      t = inner
      leave
    end
    f = t~pos("```", close + 3)
  end
  L = self~split(t)
  first = 0
  do k = 1 to L~items
    s = L[k]~strip("L", " " || "09"x)
    if s~left(2) == "//" | s~left(2) == "/*" then do
      first = k
      leave
    end
  end
  if first > 1 then do
    prose = .false
    do k = 1 to first - 1
      if L[k]~strip \== "" then prose = .true
    end
    keep = .array~new
    do k = first to L~items
      keep~append(L[k])
    end
    if prose then edits~append(.RepairEdit~make("PROSE_REMOVED", 1, "text before the JCL:" L[1]~strip~left(40)~strip))
    else edits~append(.RepairEdit~make("BLANK_LINE", 1, "blank lines before the first statement removed"))
    tail = ""
    if t~right(1) == "0a"x then tail = "0a"x
    t = keep~makeString("L", "0a"x) || tail
  end
  return t


/* one statement: its fields and where its operand pieces lie */
::class JclStmt
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"
::attribute name
::attribute op
::attribute operand
::attribute first
::attribute last
::attribute pieces
::attribute comments
::attribute items
::method init
  expose name op operand first last pieces comments items
  use strict arg name, op, operand, first, last, pieces, comments
  items = jclSplitTop(operand)
  if operand == "" then items = .array~new

/* the value of a keyword (upper-case key), or .nil */
::method value
  expose items
  use strict arg key
  do it over items
    kv = jclKeyVal(it)
    if kv[1]~upper == key then return kv[2]
  end
  return .nil

::method has
  use strict arg key
  return self~value(key) \== .nil


/* the deck: scanned once, problems listed in card order */
::class JclDeck public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"
::attribute probs get
::attribute isJcl get
::attribute shape get
::attribute roles get

::method ops class
  return "JOB EXEC DD PROC PEND IF ELSE ENDIF SET INCLUDE JCLLIB OUTPUT CNTL ENDCNTL XMIT COMMAND EXPORT SCHEDULE"

::method jobKeys class
  return "ADDRSPC BYTES CARDS CCSID CLASS COND DSENQSHR EMAIL GDGBIAS GROUP JESLOG JOBRC LINES MEMLIMIT MSGCLASS MSGLEVEL NOTIFY PAGES PASSWORD PERFORM PRTY RD REGION REGIONX RESTART SECLABEL SCHENV SYSAFF SYSTEM TIME TYPRUN UJOBCORR USER"

::method execKeys class
  return "PGM PROC ACCT ADDRSPC CCSID COND DPRTY DYNAMNBR MEMLIMIT PARM PARMDD PERFORM RD REGION REGIONX RLSTMOUT TIME TVSMSG TVSAMCOM"

::method ddKeys class
  return "ACCODE AMP AVGREC BLKSIZE BLKSZLIM BUFNO BURST CCSID CHARS CHKPT CNTL COPIES DATACLAS DCB DDNAME DEST DISP DLM DSID DSKEYLBL DSN DSNAME DSNTYPE DSORG EATTR EXPDT FCB FILEDATA FLASH FREE FREEVOL GDGORDER HOLD KEYLABL1 KEYLABL2 KEYENCD1 KEYENCD2 KEYLEN KEYOFF LABEL LGSTREAM LIKE LRECL MAXGENS MGMTCLAS MODIFY OUTLIM OUTPUT PATH PATHDISP PATHMODE PATHOPTS PROTECT RECFM RECORG REFDD RETPD RLS ROACCESS SECMODEL SEGMENT SPACE SPIN STORCLAS SUBSYS SYMBOLS SYMLIST SYSOUT TERM UCS UNIT VOL VOLUME"

::method dcbKeys class
  return "BFALN BFTEK BLKSIZE BUFIN BUFL BUFMAX BUFNO BUFOFF BUFOUT BUFSIZE CPRI CYLOFL DEN DIAGNS DSORG EROPT FUNC GDGORDER GNCP INTVL IPLTXID KEYLEN LIMCT LRECL MODE NCP NTM OPTCD PCI PRTSP RECFM RESERVE RKP STACK THRESH TRTCH"

/* a wrong keyword and the one that was meant */
::method alias class
  use strict arg op, key
  select
    when op == "DD" then t = "DATASET DSN DATASETNAME DSN DSNAMES DSN DISPOSITION DISP RECFMT RECFM BLOCKSIZE BLKSIZE BLKSZ BLKSIZE RECLEN LRECL LRECLEN LRECL STORCLASS STORCLAS MGMTCLASS MGMTCLAS DATACLASS DATACLAS"
    when op == "EXEC" then t = "PROGRAM PGM PROCEDURE PROC PARAM PARM PARMS PARM"
    when op == "JOB" then t = "MSGCLS MSGCLASS MESSAGECLASS MSGCLASS MSGLVL MSGLEVEL JOBCLASS CLASS PRIORITY PRTY"
    otherwise t = ""
  end
  do k = 1 to t~words by 2
    if t~word(k) == key then return t~word(k + 1)
  end
  return ""

::method init
  expose L probs isJcl shape n steps curStep sawJob sawExec ifStack procOpen procNames symbols inData ended kind stepNames procCalls jcllibSeen roles
  use strict arg L
  probs = .array~new; shape = .array~new
  n = L~items
  /* what each card is: S statement, C continuation, D data, K comment */
  roles = .array~new(n)
  do k = 1 to n
    roles[k] = "X"
  end
  isJcl = .false
  self~newJob
  sawJob = .false; kind = ""

::method newJob
  expose steps curStep sawJob sawExec ifStack procOpen procNames symbols ended stepNames procCalls jcllibSeen procText procSyms procSteps
  steps = .directory~new; curStep = .nil; sawJob = .true; sawExec = .false
  ifStack = .array~new; procOpen = ""; procNames = .directory~new
  symbols = .directory~new; ended = .false; stepNames = .array~new; procCalls = .false
  jcllibSeen = .false
  procText = .directory~new; procSyms = .directory~new; procSteps = .directory~new

::method errors
  expose probs
  a = .array~new
  do p over probs
    if p["sev"] == "E" then a~append(p)
  end
  return a

::method warnings
  expose probs
  a = .array~new
  do p over probs
    if p["sev"] == "W" then a~append(p)
  end
  return a

::method firstFix
  expose probs
  do p over probs
    if p["sev"] == "E" & p["fix"] \== .nil then return p
  end
  return .nil

::method err
  expose probs
  use strict arg code, line, what, fix = .nil, flag = ""
  d = .directory~new
  d["sev"] = "E"; d["code"] = code; d["line"] = line; d["what"] = what; d["fix"] = fix; d["flag"] = flag
  probs~append(d)

::method warn
  expose probs
  use strict arg code, line, what
  d = .directory~new
  d["sev"] = "W"; d["code"] = code; d["line"] = line; d["what"] = what; d["fix"] = .nil; d["flag"] = ""
  probs~append(d)

::method one
  use strict arg i, text
  return .array~of(i, 1, .array~of(text))

/* ---- the cards ---- */

::method scan
  expose L n isJcl shape ended ifStack procOpen sawJob sawExec kind roles
  i = 1
  do while i <= n
    if self~pre(i) then do
      i = i + 1
      iterate
    end
    t = L[i]~strip("T")
    select
      when t~left(3) == "//*" then do
        isJcl = .true
        roles[i] = "K"
        if t~length > 80 then self~err("COMMENT_TOO_LONG", i, "a comment statement of" t~length "columns (a card has 80)", .array~of(i, 1, self~wrapComment(t~substr(4))))
        i = i + 1
      end
      when t~left(2) == "/*" then do
        self~slashStar(i, t)
        i = i + 1
      end
      when t~left(2) \== "//" then do
        self~err("NOT_JCL", i, "not a JCL statement and not in-stream data:" t~strip~left(40)~strip)
        i = i + 1
      end
      when t == "//" then do
        isJcl = .true
        ended = .true
        shape~append("//")
        i = i + 1
      end
      otherwise do
        isJcl = .true
        if ended then do
          self~warn("AFTER_NULL", i, "a statement after the null statement (//) is not part of the job")
          ended = .false
        end
        i = self~statement(i, t)
      end
    end
  end
  /* the end of the deck */
  if ifStack~items > 0 then do
    put = .array~new
    do k = 1 to ifStack~items
      put~append("// ENDIF")
    end
    at = n + 1
    if n > 0 then if L[n]~strip("T") == "//" then at = n
    self~err("ENDIF_ADDED", ifStack[ifStack~items], "IF without ENDIF", .array~of(at, 0, put), "I")
  end
  if procOpen \== "" & kind \== "PROC" then self~err("PEND_MISSING", n, "PROC" procOpen "has no PEND")
  if sawJob & \sawExec & isJcl & kind == "JOB" then self~err("NO_STEPS", n, "the job has no EXEC statement")

/* faults of the card itself. True when one was found */
::method pre
  expose L
  use strict arg i
  line = L[i]
  if line~strip("T") == "" then do
    self~err("BLANK_LINE", i, "a blank card", self~one(i, "//*"))
    return .true
  end
  if line~pos("09"x) > 0 then do
    self~err("TAB", i, "a tab character", self~one(i, jclUntab(line)))
    return .true
  end
  s = line~strip("L")
  if s \== line then if s~left(2) == "//" | s~left(2) == "/*" then do
    self~err("INDENTED", i, "the statement does not start in column 1", self~one(i, s))
    return .true
  end
  if line~verify(xrange("00"x, "7F"x)) > 0 then do
    t = line~changeStr("E28098"x, "'")~changeStr("E28099"x, "'")~changeStr("E2809C"x, '"')~changeStr("E2809D"x, '"')
    t = t~changeStr("E28093"x, "-")~changeStr("E28094"x, "-")~changeStr("C2A0"x, " ")
    /* the not sign is a JCL character */
    if line~changeStr("C2AC"x, "")~verify(xrange("00"x, "7F"x)) = 0 then return .false
    if t \== line then do
      self~err("SMART_CHARS", i, "typographic quotes, dashes or spaces", self~one(i, t))
      return .true
    end
    if line~left(3) \== "//*" then do
      self~err("NON_ASCII", i, "a character outside the JCL character set")
      return .true
    end
  end
  if line~left(3) \== "//*" & line~left(2) == "//" & line~pos('"') > 0 then do
    t = jclDquote(line)
    if t \== line then do
      self~err("DQUOTE", i, 'double quotes: JCL strings take apostrophes', self~one(i, t))
      return .true
    end
  end
  return .false

::method wrapComment
  use strict arg text
  out = .array~new
  rest = text~strip
  do while rest~length > 67
    cut = rest~lastPos(" ", 67)
    if cut = 0 then cut = 67
    out~append("//*" rest~left(cut)~strip)
    rest = rest~substr(cut + 1)~strip
  end
  if rest \== "" then out~append("//*" rest)
  return out

::method slashStar
  expose isJcl
  use strict arg i, t
  if t == "/*" | t~subChar(3) == " " then do
    if t~length > 4 & t~right(2) == "*/" then do
      self~err("C_COMMENT", i, "a C comment: a JCL comment starts with //*", self~one(i, "//*" t~substr(3, t~length - 4)~strip))
      return
    end
    isJcl = .true
    return
  end
  w = t~substr(3)~word(1)~upper
  if wordpos(w, "JOBPARM ROUTE XEQ XMIT PRIORITY OUTPUT MESSAGE NOTIFY SETUP SIGNON SIGNOFF NETACCT DEL EOF PURGE RERUN SCAN SUBMIT") > 0 then return
  if w~left(1) == "$" then return
  if t~right(2) == "*/" then do
    self~err("C_COMMENT", i, "a C comment: a JCL comment starts with //*", self~one(i, "//*" t~substr(3, t~length - 4)~strip))
    return
  end
  self~warn("UNKNOWN_JES2", i, "not a JES2 control statement, JES2 passes over it:" t~left(20)~strip)

/* one statement starting at card i. Returns the index of the next card */
::method statement
  expose L n shape roles procOpen procText
  use strict arg i, t
  rest = t~substr(3)
  name = ""
  opIdx = 1
  if t~subChar(3) \== " " then do
    name = rest~word(1)
    opIdx = 2
  end
  op = rest~word(opIdx)
  uop = op~upper
  ops = self~class~ops
  if name \== "" & wordpos(name~upper, ops) > 0 & (op == "" | wordpos(uop, ops) = 0) then do
    self~err("KEYWORD_IN_NAME", i, name~upper "is in the name field: an operation needs a blank after //", self~one(i, "// " || rest))
    return i + 1
  end
  if op == "" then do
    self~err("NO_OPERATION", i, "a name and no operation:" name)
    return i + 1
  end
  if wordpos(uop, ops) = 0 then do
    self~err("UNKNOWN_OPERATION", i, "not a JCL operation:" op~left(20)~strip)
    return i + 1
  end
  opcol = rest~wordIndex(opIdx) + 2
  after = opcol + op~length
  if uop == "IF" then return self~ifStatement(i, t, name, after)
  /* the operand field, card by card */
  pieces = .array~new; comments = .array~new
  oper = ""
  li = i
  col = 0
  if after <= t~length & wordpos(uop, "ELSE ENDIF PEND ENDCNTL") = 0 then do
    v = t~verify(" ", , after)
    if v > 0 & v <= 71 then col = v
  end
  bad = .false
  over = .false
  do while col > 0
    line = L[li]~strip("T")
    r = jclField(line, col)
    e = r[1]
    seg = line~substr(col, e - col + 1)
    pieces~append(.array~of(li, col, seg~length))
    oper = oper || seg
    tail = line~substr(e + 1)
    if e > 71 then over = .true
    if line~length > 80 then over = .true
    cmt = tail
    if e < 71 & line~length >= 72 & line~length <= 80 then if line~subChar(72) \== " " then do
      /* JES reads a character in column 72 as "this statement continues" */
      put = self~wrapComment(line~substr(e + 1))
      put~append(line~left(e))
      self~err("COMMENT_PAST_71", li, "the comment reaches column 72: JES then expects a continuation", .array~of(li, 1, put))
      return self~skip(li)
    end
    else cmt = line~substr(e + 1, 71 - e)
    cmt = cmt~strip
    if r[2] then do
      /* an apostrophe still open: only a string run to column 71 continues */
      nx = ""
      if li < n then nx = L[li + 1]~strip("T")
      if e = 71 & nx~left(15) == "//" || copies(" ", 13) & nx~subChar(16) \== " " & nx~length >= 16 then do
        li = li + 1
        col = 16
        iterate
      end
      self~err("QUOTE_OPEN", li, "an apostrophe is not closed on this card")
      bad = .true
      leave
    end
    depth = jclDepth(oper)
    w1 = cmt~word(1)
    if seg~right(1) == "," then do
      if cmt \== "" then if self~looksOperand(w1, uop) | (depth > 0 & depth + jclDepth(cmt) <= 0) then do
        self~err("BLANK_IN_OPERAND", li, "a blank inside the operands ends them: '" || w1~left(20)~strip || "' is read as a comment", self~joinFix(li, e))
        return self~skip(li)
      end
      if cmt \== "" then comments~append(cmt)
      j = li + 1
      do while j <= n
        if L[j]~left(3) \== "//*" then leave
        j = j + 1
      end
      if j > n then do
        self~err("TRAILING_COMMA", li, "a comma and no continuation", self~one(li, line~left(e - 1) || line~substr(e + 1)))
        return n + 1
      end
      if self~pre(j) then return j + 1
      nx = L[j]~strip("T")
      if nx~left(2) \== "//" then do
        if nx~left(2) == "/*" then do
          self~err("TRAILING_COMMA", li, "a comma and no continuation", self~one(li, line~left(e - 1) || line~substr(e + 1)))
          return j
        end
        self~err("MISSING_SLASHES", j, "a continuation card without // in columns 1-2", self~one(j, "//" || copies(" ", 13) || nx~strip))
        return j + 1
      end
      w = nx~substr(3)~word(1)
      if nx == "//" | nx~subChar(3) \== " " then do
        if nx \== "//" & (w~pos("=") > 0 | w~left(1) == "(") then do
          self~err("CONT_IN_COL3", j, "a continuation that starts in column 3 is read as a name", self~one(j, "//" || copies(" ", 13) || nx~substr(3)))
          return j + 1
        end
        self~err("TRAILING_COMMA", li, "a comma and no continuation", self~one(li, line~left(e - 1) || line~substr(e + 1)))
        return j
      end
      if wordpos(w~upper, ops) > 0 then do
        self~err("TRAILING_COMMA", li, "a comma and no continuation", self~one(li, line~left(e - 1) || line~substr(e + 1)))
        return j
      end
      c = nx~verify(" ", , 3)
      if c > 16 then do
        self~err("CONT_PAST_16", j, "the continuation starts in column" c || ": it must start in columns 4-16", self~one(j, "//" || copies(" ", 13) || nx~substr(c)))
        return j + 1
      end
      li = j
      col = c
      iterate
    end
    /* the field ended without a comma */
    if cmt \== "" then do
      if (depth > 0 & depth + jclDepth(cmt) <= 0) | w1~left(1) == "," | seg~right(1) == "=" | w1~left(1) == "=" then do
        self~err("BLANK_IN_OPERAND", li, "a blank inside the operands ends them: '" || w1~left(20)~strip || "' is read as a comment", self~joinFix(li, e))
        return self~skip(li)
      end
      comments~append(cmt)
    end
    first = jclSplitTop(oper)[1]~upper
    if \(uop == "DD" & (first == "*" | first == "DATA")) then do
      j = li + 1
      do while j <= n
        if L[j]~left(3) \== "//*" then leave
        j = j + 1
      end
      if j <= n then do
        nx = L[j]~strip("T")
        if nx~left(2) == "//" & nx \== "//" & nx~subChar(3) == " " then do
          w = nx~substr(3)~word(1)
          if wordpos(w~upper, ops) = 0 then do
            self~err("MISSING_COMMA", li, "the next card continues the operands and this card has no comma", self~one(li, line~left(e) || "," || line~substr(e + 1)))
            return self~skip(j)
          end
        end
      end
    end
    if jclLowest(oper) < 0 then do
      self~err("PAREN_EXTRA", li, "a closing parenthesis with no opening one")
      bad = .true
    end
    else if depth > 0 then do
      self~err("PAREN_OPEN", li, "a parenthesis is not closed")
      bad = .true
    end
    leave
  end
  st = .JclStmt~new(name, uop, oper, i, li, pieces, comments)
  roles[i] = "S"
  do pc over pieces
    if pc[1] > i then roles[pc[1]] = "C"
  end
  next = li + 1
  if bad then return next
  if over then do
    put = self~reflow(st, oper)
    self~err("CODE_PAST_71", i, "the statement runs past column 71", self~whole(st, put))
    return self~skip(li)
  end
  /* in-stream data follows DD * and DD DATA */
  data = .array~new
  if uop == "DD" then do
    f1 = jclSplitTop(oper)[1]~upper
    if f1 == "*" | f1 == "DATA" then do
      dlm = "/*"
      slashEnds = (f1 == "*")
      slashStar = slashEnds
      v = st~value("DLM")
      if v \== .nil then do
        dlm = jclUnquote(v)
        slashEnds = .false
      end
      do while next <= n
        d = L[next]
        if d~left(dlm~length) == dlm & dlm \== "/*" then do
          next = next + 1
          leave
        end
        if dlm == "/*" & d~left(2) == "/*" then leave
        if slashEnds & d~left(2) == "//" then leave
        if d~length > 80 then self~err("INSTREAM_TOO_LONG", next, "an in-stream record of" d~length "columns (a card has 80)")
        if slashStar & \slashEnds & d~left(2) == "//" then do
          self~warn("DLM_ON_STAR", next, "// in the data of DD * with DLM: MVS 3.8j ends the data here; DD DATA,DLM= is read alike everywhere")
          slashStar = .false
        end
        data~append(d)
        roles[next] = "D"
        next = next + 1
      end
    end
  end
  self~examine(st)
  if procOpen \== "" & uop \== "PROC" then procText[procOpen] = procText[procOpen] oper~upper~translate(copies(" ", 9), ".,=()'/+-")~changeStr("&", " &")
  shape~append(name~upper || "|" || uop || "|" || jclUpper(oper))
  do d over data
    shape~append(">" || d~strip("T"))
  end
  return next

/* the next card that starts a statement, after card li */
::method skip
  expose L n
  use strict arg li
  j = li + 1
  do while j <= n
    x = L[j]
    if x~left(2) == "//" & x~subChar(3) \== " " then leave
    if x~left(2) == "/*" then leave
    j = j + 1
  end
  return j

::method looksOperand
  use strict arg w, uop
  p = w~pos("=")
  if p < 2 then return .false
  key = w~left(p - 1)~upper
  if key~pos(".") > 0 then key = key~left(key~pos(".") - 1)
  select
    when uop == "DD" then return wordpos(key, self~class~ddKeys) > 0
    when uop == "EXEC" then return wordpos(key, self~class~execKeys) > 0
    when uop == "JOB" then return wordpos(key, self~class~jobKeys) > 0
    otherwise return .false
  end

/* remove the blanks after column e of card li */
::method joinFix
  expose L
  use strict arg li, e
  line = L[li]~strip("T")
  v = line~verify(" ", , e + 1)
  return self~one(li, line~left(e) || line~substr(v))

/* ---- laying a statement out again ---- */

::method reflow
  expose L
  use strict arg st, oper
  if st~name == "" then head = "//" st~op
  else head = "//" || st~name st~op
  indent = 16
  ps = st~pieces
  if ps~items > 0 then do
    /* the layout the writer chose is kept where it is legal */
    head = L[ps[1][1]]~left(ps[1][2] - 1)~strip("T")
    if ps[1][2] <= 16 then indent = ps[1][2]
    if ps~items > 1 then if ps[2][2] <= 16 then indent = ps[2][2]
  end
  lead = "//" || copies(" ", indent - 3)
  out = .array~new
  if oper == "" then do
    out~append(head)
    return out
  end
  do mode = 1 to 2
    out = .array~new
    if mode = 1 then chunks = jclChunks(oper, .false)
    else chunks = jclChunks(oper, .true)
    cur = head || " "
    fresh = .true
    ok = .true
    do c over chunks
      if (cur || c)~length <= 71 then do
        cur = cur || c
        fresh = .false
        iterate
      end
      if fresh then do
        ok = .false
        leave
      end
      out~append(cur)
      cur = lead || c
      if cur~length > 71 then do
        ok = .false
        leave
      end
    end
    if ok then do
      out~append(cur)
      return out
    end
  end
  return .nil

/* replace the whole statement by new cards, its comments kept as comment cards */
::method whole
  expose L
  use strict arg st, put
  if put == .nil then return .nil
  out = .array~new
  do k = st~first to st~last
    if L[k]~left(3) == "//*" then out~append(L[k])
  end
  cs = st~comments
  if cs~items = 1 & put~items = 1 & (put[1] cs[1])~length <= 71 then put[1] = put[1] cs[1]
  else do c over cs
    do x over self~wrapComment(c)
      out~append(x)
    end
  end
  do x over put
    out~append(x)
  end
  return .array~of(st~first, st~last - st~first + 1, out)

/* the fix that makes the operand newOper: in place when the change lies in
   one card and still fits, otherwise the statement is laid out again */
::method operFix
  expose L
  use strict arg st, newOper
  old = st~operand
  a = old~compare(newOper)
  if a = 0 then return .nil
  a = a - 1
  b = 0
  do while b < old~length - a & b < newOper~length - a
    if old~subChar(old~length - b) \== newOper~subChar(newOper~length - b) then leave
    b = b + 1
  end
  gone = old~length - a - b
  mid = newOper~substr(a + 1, newOper~length - a - b)
  o = 0
  do p over st~pieces
    if a >= o & a + gone <= o + p[3] then do
      line = L[p[1]]~strip("T")
      cpos = p[2] + (a - o)
      new = line~left(cpos - 1) || mid || line~substr(cpos + gone)
      endcol = p[2] + p[3] - 1 + mid~length - gone
      if endcol <= 71 & new~length <= 80 & (line~length <= 71 | new~length = line~length) then return self~one(p[1], new)
      if endcol <= 71 & line~length <= 71 & new~length <= 71 then return self~one(p[1], new)
      leave
    end
    o = o + p[3]
  end
  return self~whole(st, self~reflow(st, newOper))

/* the operand with item k replaced */
::method withItem
  use strict arg st, k, text
  out = ""
  items = st~items
  do x = 1 to items~items
    if x > 1 then out = out || ","
    if x = k then out = out || text
    else out = out || items[x]
  end
  return out

/* ---- the IF statement ---- */

::method ifStatement
  expose L n ifStack shape stepNames sawJob procOpen procCalls kind
  use strict arg i, t, name, after
  lines = .array~new
  expr = ""
  li = i
  found = .false
  cur = t~substr(after)
  do forever
    u = " " || cur~upper || " "
    p = u~pos(" THEN ")
    if p = 0 then do
      q = u~pos(")THEN ")
      if q > 0 then p = q + 1
    end
    if p > 0 then do
      expr = expr u~left(p - 1)
      found = .true
      leave
    end
    expr = expr cur
    if li >= n then leave
    nx = L[li + 1]~strip("T")
    if nx~left(3) \== "// " | nx == "//" then leave
    if wordpos(nx~substr(3)~word(1)~upper, self~class~ops) > 0 then leave
    li = li + 1
    cur = nx~substr(3)
  end
  ifStack~append(i)
  if \found then do
    if li = i then self~err("IF_THEN", i, "IF without THEN", self~one(i, t "THEN"))
    else self~err("IF_THEN", i, "IF without THEN")
    return li + 1
  end
  expr = expr~space
  /* operators from other languages, card by card */
  do k = i to li
    line = L[k]~strip("T")
    new = line~changeStr("==", "=")~changeStr("!=", " NE ")~changeStr("<>", " NE ")~changeStr("&&", "&")~changeStr("||", "|")
    if new \== line then do
      self~err("IF_OPERATOR", k, "an operator JCL does not have (==, !=, <>, && or ||)", self~one(k, new~left(3) || new~substr(4)~space))
      return li + 1
    end
    code = line
    cu = " " || line~upper || " "
    p = cu~pos(" THEN ")
    if p = 0 then p = cu~pos(")THEN ")
    if p > 0 then code = line~left(p + 4)
    if code \== code~upper then do
      self~err("LOWERCASE", k, "lower case in the statement", self~one(k, code~upper || line~substr(code~length + 1)))
      return li + 1
    end
  end
  if name \== "" then if \jclName(name) then self~err("NAME_INVALID", i, "not a valid name:" name)
  if jclDepth(expr) \= 0 then self~err("IF_PARENS", i, "the parentheses of the IF do not balance")
  /* the words of the expression */
  x = expr~translate(" ", "()")~changeStr("¬", " ¬ ")
  do sym over .array~of(">=", "<=", "¬=", "¬>", "¬<")
    x = x~changeStr(sym, " ")
  end
  x = x~translate("   ", "=<>")~translate("  ", "&|")
  do w over x~makeArray(" ")
    if w == "" | w == "¬" then iterate
    if w~dataType("W") then iterate
    if wordpos(w, "GT LT NG NL EQ NE GE LE AND OR NOT RC ABEND RUN ABENDCC TRUE FALSE") > 0 then iterate
    if w~length = 4 & w~left(1) == "S" & w~substr(2)~dataType("X") then iterate
    if w~length = 5 & w~left(1) == "U" & w~substr(2)~dataType("W") then iterate
    parts = w~makeArray(".")
    kw = parts[parts~items]
    if parts~items >= 2 & parts~items <= 3 & wordpos(kw, "RC ABEND RUN ABENDCC") > 0 then do
      if \jclName(parts[1]) then self~err("IF_TERM", i, "not a step name:" parts[1])
      else if kind == "JOB" & procOpen == "" & stepNames~index(parts[1]) == .nil then self~err("STEP_NOT_FOUND", i, "IF names step" parts[1] || ", which no earlier EXEC has")
      iterate
    end
    self~err("IF_TERM", i, "not a term of an IF expression:" w~left(20)~strip)
  end
  shape~append(name~upper || "|IF|" || expr~space(0))
  return li + 1

/* ---- what the statement says ---- */

::method examine
  expose L ifStack procOpen sawJob kind ended
  use strict arg st
  op = st~op
  i = st~first
  if kind == "" then do
    if op == "JOB" then kind = "JOB"
    else if op == "PROC" then kind = "PROC"
    else kind = "FRAGMENT"
    if kind == "FRAGMENT" then self~warn("FRAGMENT", i, "no JOB statement: checked as a fragment of a job")
  end
  /* values whose case is data are quoted before anything is upper-cased */
  items = st~items
  do k = 1 to items~items
    kv = jclKeyVal(items[k])
    key = kv[1]~upper; v = kv[2]
    if key == "" then iterate
    if key == "PATH" & op == "DD" & v~left(1) \== "'" & v~left(1) \== "&" then do
      self~err("PATH_QUOTED", i, "a path must be in apostrophes", self~operFix(st, self~withItem(st, k, kv[1] || "='" || v~changeStr("'", "''") || "'")))
      return
    end
    if (key == "PARM" & op == "EXEC") | op == "SET" then if v~left(1) \== "'" & v~left(1) \== "(" & v \== v~upper then do
      self~err("LOWER_VALUE_QUOTED", i, "a lower-case value must be in apostrophes (SLAM keeps its case):" v~left(20)~strip, self~operFix(st, self~withItem(st, k, kv[1] || "='" || v~changeStr("'", "''") || "'")), "A")
      return
    end
  end
  /* lower case outside apostrophes */
  low = (st~name \== st~name~upper) | (jclUpper(st~operand) \== st~operand)
  do k = st~first to st~last
    if L[k]~left(3) == "//*" then iterate
    w = L[k]~substr(3)
    if k = st~first then do
      head = w~word(1)
      if st~name \== "" then head = head w~word(2)
      if head \== head~upper then low = .true
    end
  end
  if low then do
    put = .array~new
    do k = st~first to st~last
      line = L[k]
      if line~left(3) == "//*" then do
        put~append(line)
        iterate
      end
      /* the code part of the card: through the last operand piece on it */
      e = 0
      do p over st~pieces
        if p[1] = k then e = p[2] + p[3] - 1
      end
      if e = 0 & k = st~first then do
        e = line~wordIndex(line~words)
        if st~comments~items > 0 then e = 0
        if e > 0 then e = line~strip("T")~length
        if e = 0 then do
          hw = 1
          if st~name \== "" then hw = 2
          e = line~substr(3)~wordIndex(hw) + 2 + line~substr(3)~word(hw)~length - 1
        end
      end
      put~append(jclUpper(line~left(e)) || line~substr(e + 1))
    end
    self~err("LOWERCASE", i, "lower case outside apostrophes", .array~of(st~first, st~last - st~first + 1, put))
    return
  end
  /* the name */
  nm = st~name
  if nm \== "" then do
    good = jclName(nm)
    if \good & op == "DD" & nm~countStr(".") = 1 then do
      parse var nm a "." b
      good = jclName(a) & jclName(b)
    end
    if \good then do
      clean = nm~changeStr("_", "")~changeStr("-", "")
      if clean \== nm & jclName(clean) & self~unused(clean) then do
        self~err("NAME_FIXED", i, "'" || nm || "' is not a valid name (1-8 of A-Z 0-9 @ # $, not starting with a digit): made" clean, self~rename(nm, clean), "A")
        return
      end
      self~err("NAME_INVALID", i, "'" || nm || "' is not a valid name (1-8 of A-Z 0-9 @ # $, not starting with a digit)")
    end
  end
  if ended then nop
  select
    when op == "JOB" then self~chkJob(st)
    when op == "EXEC" then self~chkExec(st)
    when op == "DD" then self~chkDd(st)
    when op == "SET" then self~chkSet(st)
    when op == "PROC" then self~chkProc(st)
    when op == "PEND" then do
      if procOpen == "" then self~err("PEND_ALONE", i, "PEND without PROC")
      procOpen = ""
    end
    when op == "ELSE" then do
      if ifStack~items = 0 then self~err("ELSE_ALONE", i, "ELSE without IF")
    end
    when op == "ENDIF" then do
      if ifStack~items = 0 then self~err("ENDIF_ALONE", i, "ENDIF without IF")
      else ifStack~remove(ifStack~items)
    end
    when op == "JCLLIB" then self~chkJcllib(st)
    when op == "INCLUDE" then do
      /* what the member brings is not seen: steps and DDs may come from it */
      kind = "INCLUDED"
      v = st~value("MEMBER")
      if v == .nil then self~err("INCLUDE_MEMBER", i, "INCLUDE needs MEMBER=name")
      else if \jclName(v) & v~pos("&") = 0 then self~err("INCLUDE_MEMBER", i, "not a member name:" v)
    end
    otherwise nop
  end
  if op \== "PROC" & op \== "SET" then self~symbolsUsed(st)

::method unused
  expose L
  use strict arg name
  do x over L
    if x~left(2) == "//" & x~subChar(3) \== "*" then if wordpos(name, x~substr(3)~upper~translate(" ", ".,=()")) > 0 then return .false
  end
  return .true

/* one name made another on every JCL card */
::method rename
  expose L
  use strict arg old, new
  put = .array~new
  do x over L
    if x~left(2) == "//" & x~left(3) \== "//*" then do
      p = x~pos(old)
      do while p > 0
        before = x~subChar(p - 1); afterc = x~subChar(p + old~length)
        if p = 1 then before = " "
        if before~verify("/ .,=()") = 0 & (afterc == "" | afterc~verify(" .,=()") = 0) then do
          x = x~left(p - 1) || new || x~substr(p + old~length)
          p = x~pos(old, p + new~length)
        end
        else p = x~pos(old, p + 1)
      end
    end
    put~append(x)
  end
  return .array~of(1, L~items, put)

/* a keyword that is not one: the fix when it is a known slip */
::method badKey
  use strict arg st, k, kv, keys
  key = kv[1]
  i = st~first
  if key == "VOLSER" & st~op == "DD" then do
    self~err("VOL_SER", i, "VOLSER is not a keyword: VOL=SER=", self~operFix(st, self~withItem(st, k, "VOL=SER=" || kv[2])))
    return
  end
  right = self~class~alias(st~op, key)
  if right \== "" then do
    self~err("KEYWORD_FIXED", i, key "is not a keyword of" st~op || ":" right, self~operFix(st, self~withItem(st, k, right || "=" || kv[2])))
    return
  end
  self~err("UNKNOWN_KEYWORD", i, key "is not a keyword of" st~op)

::method chkJob
  expose sawJob kind
  use strict arg st
  i = st~first
  if sawJob & kind == "PROC" then self~err("JOB_IN_PROC", i, "a JOB statement inside a procedure")
  self~newJob
  if st~name == "" then self~err("JOB_NO_NAME", i, "the JOB statement has no name")
  items = st~items
  seen = ""
  pos = 0
  keyed = .false
  do k = 1 to items~items
    kv = jclKeyVal(items[k])
    key = kv[1]; v = kv[2]
    if key == "" then do
      if items[k] == "" & k = items~items & items~items > 0 & st~operand \== "" then nop
      pos = pos + 1
      if pos = 1 & \keyed & v \== "" & v~left(1) \== "'" & v~left(1) \== "(" & v~pos("&") = 0 then if v~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@#$-") > 0 then self~err("ACCOUNTING", i, "the accounting information needs apostrophes or parentheses:" v~left(30)~strip)
      if keyed then self~err("POSITIONAL_LATE", i, "'" || v~left(20)~strip || "' after a keyword: accounting and programmer name come first")
      else if pos > 2 then self~err("POSITIONAL_EXTRA", i, "a third positional value '" || v~left(20)~strip || "': a programmer name with a comma or blank needs apostrophes")
      else if pos = 2 & v \== "" then do
        nm = jclUnquote(v)
        if nm~length > 20 then self~err("PROGRAMMER_NAME", i, "the programmer name is" nm~length "characters (20 at most)")
        else if v~left(1) \== "'" & v~left(1) \== "(" & v~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@#$.-&") > 0 then self~err("PROGRAMMER_NAME", i, "the programmer name needs apostrophes:" v)
      end
      iterate
    end
    keyed = .true
    if wordpos(key, self~class~jobKeys) = 0 then do
      self~badKey(st, k, kv, self~class~jobKeys)
      if self~firstFix \== .nil then return
      iterate
    end
    if wordpos(key, seen) > 0 then self~err("DUP_KEYWORD", i, key "is given twice")
    seen = seen key
    if v~pos("&") > 0 then iterate
    why = ""
    select
      when key == "CLASS" then if v~length > 8 | v~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") > 0 | v == "" then why = "CLASS is 1-8 letters and digits"
      when key == "MSGCLASS" then if v~length \= 1 | v~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") > 0 then why = "MSGCLASS is one letter or digit"
      when key == "MSGLEVEL" then do
        parts = jclSplitTop(jclUnparen(v))
        if parts~items > 2 then why = "MSGLEVEL=(statements,messages)"
        else do
          if parts[1] \== "" & wordpos(parts[1], "0 1 2") = 0 then why = "MSGLEVEL statements is 0, 1 or 2"
          if parts~items = 2 then if wordpos(parts[2], "0 1") = 0 then why = "MSGLEVEL messages is 0 or 1"
        end
      end
      when key == "TYPRUN" then if wordpos(v, "COPY HOLD JCLHOLD SCAN") = 0 then why = "TYPRUN is COPY, HOLD, JCLHOLD or SCAN"
      when key == "PRTY" then if \v~dataType("W") then why = "PRTY is 0-15"; else if v < 0 | v > 15 then why = "PRTY is 0-15"
      when key == "REGION" then why = jclRegion(v)
      when key == "TIME" then why = jclTime(v)
      when key == "ADDRSPC" then if wordpos(v, "VIRT REAL") = 0 then why = "ADDRSPC is VIRT or REAL"
      when key == "RD" then if wordpos(v, "R RNC NR NC") = 0 then why = "RD is R, RNC, NR or NC"
      when key == "NOTIFY" then do
        u = v
        if u~pos(".") > 0 then u = u~substr(u~pos(".") + 1)
        if \jclName(u) then why = "NOTIFY is a user ID"
      end
      when key == "COND" then do
        self~chkCond(st, k, kv, .false)
        if self~firstFix \== .nil then return
      end
      otherwise nop
    end
    if why \== "" then self~err("BAD_VALUE", i, key || "=" || v~left(30)~strip || ":" why)
  end

::method chkCond
  expose stepNames sawJob procOpen kind steps procSteps
  use strict arg st, k, kv, isExec
  i = st~first
  v = kv[2]
  if v~pos("&") > 0 then return
  if isExec & wordpos(v, "EVEN ONLY") > 0 then return
  inner = jclUnparen(v)
  if inner == v then do
    self~err("BAD_VALUE", i, "COND=" || v~left(30)~strip || ": COND=(code,operator)")
    return
  end
  tests = jclSplitTop(inner)
  if tests[1]~left(1) \== "(" & wordpos(tests[1], "EVEN ONLY") = 0 then tests = .array~of("(" || inner || ")")
  if tests~items > 8 then self~err("BAD_VALUE", i, "COND has" tests~items "tests (8 at most)")
  do t over tests
    if isExec & wordpos(t, "EVEN ONLY") > 0 then iterate
    p = jclSplitTop(jclUnparen(t))
    if p~items < 2 | p~items > 3 | t~left(1) \== "(" then do
      self~err("BAD_VALUE", i, "COND test" t~left(30)~strip || ": (code,operator) or (code,operator,stepname)")
      iterate
    end
    if \p[1]~dataType("W") then self~err("BAD_VALUE", i, "COND code" p[1]~left(20)~strip "is not a number 0-4095")
    else if p[1] < 0 | p[1] > 4095 then self~err("BAD_VALUE", i, "COND code" p[1] "is not 0-4095")
    if wordpos(p[2], "GT GE EQ LT LE NE") = 0 then do
      sym = "= EQ == EQ < LT > GT <= LE >= GE != NE <> NE ¬= NE"
      w = wordpos(p[2], sym)
      if w > 0 & w // 2 = 1 then do
        nt = "(" || p[1] || "," || sym~word(w + 1)
        if p~items = 3 then nt = nt || "," || p[3]
        nt = nt || ")"
        at = v~pos(t)
        nv = v~left(at - 1) || nt || v~substr(at + t~length)
        self~err("COND_OP", i, "COND operator" p[2] "is written" sym~word(w + 1), self~operFix(st, self~withItem(st, k, kv[1] || "=" || nv)))
        return
      end
      self~err("BAD_VALUE", i, "COND operator" p[2]~left(20)~strip "is not GT, GE, EQ, LT, LE or NE")
    end
    if p~items = 3 then do
      if \isExec then self~err("BAD_VALUE", i, "COND on the JOB statement takes no step name")
      else do
        parse value p[3] with s "." inner
        if procOpen \== "" & inner == "" & wordpos(s, procSteps[procOpen]) = 0 & \self~execNamed(s) then self~err("STEP_NOT_FOUND", i, "COND names step" s || ", which no EXEC has")
        if kind == "JOB" & procOpen == "" & stepNames~index(s) == .nil then self~err("STEP_NOT_FOUND", i, "COND names step" s || ", which no earlier EXEC has")
        else if inner \== "" & kind == "JOB" & procOpen == "" & steps~hasIndex(s) then if steps[s]["steps"] \== "" & wordpos(inner, steps[s]["steps"]) = 0 then self~err("STEP_NOT_FOUND", i, "COND names" p[3] || ": the procedure of step" s "has no step" inner)
      end
    end
  end

::method chkExec
  expose steps curStep sawExec stepNames procNames procOpen procCalls symbols sawJob kind L n procText procSyms procSteps
  use strict arg st
  i = st~first
  items = st~items
  if st~operand == "" then do
    self~err("EXEC_EMPTY", i, "EXEC needs PGM= or a procedure name")
    return
  end
  isProc = \st~has("PGM")
  procName = ""
  seen = ""
  do k = 1 to items~items
    kv = jclKeyVal(items[k])
    key = kv[1]; v = kv[2]
    if key == "" then do
      if k = 1 then do
        procName = v
        iterate
      end
      /* values after an unquoted PARM belong to it */
      pk = jclKeyVal(items[k - 1])
      if pk[1] == "PARM" & pk[2]~left(1) \== "(" & pk[2]~left(1) \== "'" then do
        last = k
        do while last < items~items
          if jclKeyVal(items[last + 1])[1] \== "" then leave
          last = last + 1
        end
        new = ""
        do x = 1 to items~items
          select
            when x = k - 1 then new = new || ",PARM=(" || pk[2]
            when x >= k & x < last then new = new || "," || items[x]
            when x = last then new = new || "," || items[x] || ")"
            otherwise new = new || "," || items[x]
          end
        end
        self~err("PARM_PARENS", i, "a PARM with a comma needs parentheses or apostrophes", self~operFix(st, new~substr(2)))
        return
      end
      self~err("POSITIONAL_EXTRA", i, "'" || v~left(20)~strip || "' is not a keyword=value")
      iterate
    end
    base = key
    if base~pos(".") > 0 then do
      parse var key base "." ofStep
      if procOpen == "" & procSteps~hasIndex(procName) then if wordpos(ofStep, procSteps[procName]) = 0 then self~err("STEP_NOT_FOUND", i, key "names step" ofStep || ", which procedure" procName "does not have")
    end
    if wordpos(base, seen) > 0 & base == key then self~err("DUP_KEYWORD", i, key "is given twice")
    seen = seen key
    if wordpos(base, self~class~execKeys) = 0 then do
      if isProc & k > 1 & jclName(key) then do
        if procOpen == "" & procText~hasIndex(procName) then if wordpos("&" || key, procText[procName]) = 0 & wordpos(key, procSyms[procName]) = 0 then self~err("SYMBOL_NOT_IN_PROC", i, key "is not a symbol of procedure" procName "nor a keyword of EXEC")
        symbols[key] = v
        iterate
      end
      if isProc & k = 1 & self~class~alias("EXEC", key) == "" & jclName(key) then do
        self~err("EXEC_EMPTY", i, "EXEC needs PGM= or a procedure name first")
        iterate
      end
      self~badKey(st, k, kv, self~class~execKeys)
      if self~firstFix \== .nil then return
      iterate
    end
    if k = 1 & wordpos(base, "PGM PROC") = 0 then self~err("EXEC_EMPTY", i, "EXEC needs PGM= or a procedure name first, not" key)
    if v~pos("&") > 0 then iterate
    why = ""
    select
      when base == "PGM" then do
        if k \= 1 then why = "PGM= comes first"
        else if v~left(2) == "*." then self~pgmRef(st, v)
        else if \jclName(v) then why = "a program name is 1-8 of A-Z 0-9 @ # $"
      end
      when base == "PROC" then do
        if k \= 1 then why = "PROC= comes first"
        else if \jclName(v) then why = "a procedure name is 1-8 of A-Z 0-9 @ # $"
        procName = v
      end
      when base == "PARM" then do
        pv = v
        if pv~left(1) == "(" then pv = jclUnparen(pv)
        if jclUnquote(pv)~length > 100 then why = "the PARM is" jclUnquote(pv)~length "characters (100 at most)"
        else do
          q = jclParm(v)
          if q \== v then do
            self~err("PARM_QUOTED", i, "a PARM with a special character must be in apostrophes", self~operFix(st, self~withItem(st, k, kv[1] || "=" || q)))
            return
          end
        end
      end
      when base == "REGION" then why = jclRegion(v)
      when base == "TIME" then why = jclTime(v)
      when base == "COND" then do
        self~chkCond(st, k, kv, .true)
        if self~firstFix \== .nil then return
      end
      when base == "ADDRSPC" then if wordpos(v, "VIRT REAL") = 0 then why = "ADDRSPC is VIRT or REAL"
      when base == "RD" then if wordpos(v, "R RNC NR NC") = 0 then why = "RD is R, RNC, NR or NC"
      when base == "DPRTY" then self~warn("OBSOLETE", i, "DPRTY is a keyword of older systems")
      otherwise nop
    end
    if why \== "" then self~err("BAD_VALUE", i, key || "=" || v~left(30)~strip || ":" why)
  end
  if isProc & procName \== "" then do
    if \jclName(procName) & procName~pos("&") = 0 then self~err("BAD_VALUE", i, "'" || procName~left(20)~strip || "' is not a procedure name")
    procCalls = .true
    if procOpen == "" & \procNames~hasIndex(procName) then do
      /* an in-stream procedure must come before the step that calls it */
      do k = st~last + 1 to n
        x = L[k]~upper
        if x~left(2) == "//" & x~substr(3)~word(1) == procName & x~substr(3)~word(2) == "PROC" then self~err("PROC_AFTER_USE", i, "procedure" procName "is defined after the step that calls it")
      end
    end
  end
  if isProc & procOpen == "" & procText~hasIndex(procName) then do s over procSyms[procName]~space~makeArray(" ")
    if s \== "" & wordpos("&" || s, procText[procName]) = 0 then self~err("SYMBOL_NOT_USED", i, "procedure" procName "names the symbol" s "and never uses it")
  end
  if st~has("PGM") & st~has("PROC") then self~err("BAD_VALUE", i, "PGM and PROC on one EXEC")
  sawExec = .true
  if procOpen \== "" then do
    procSteps[procOpen] = procSteps[procOpen] st~name
    curStep = .directory~new
    curStep["dds"] = .array~new; curStep["proc"] = isProc; curStep["last"] = ""
    return
  end
  if st~name \== "" then do
    if stepNames~index(st~name) \== .nil then self~warn("DUP_STEP", i, "step name" st~name "is used twice: references to it reach the first")
    stepNames~append(st~name)
  end
  if stepNames~items > 255 then self~err("TOO_MANY_STEPS", i, "more than 255 steps")
  curStep = .directory~new
  curStep["dds"] = .array~new; curStep["proc"] = isProc; curStep["last"] = ""
  curStep["steps"] = ""
  if isProc then if procSteps~hasIndex(procName) then curStep["steps"] = procSteps[procName]
  if st~name \== "" then if \steps~hasIndex(st~name) then steps[st~name] = curStep

::method chkSet
  expose symbols
  use strict arg st
  i = st~first
  if st~operand == "" then self~err("SET_EMPTY", i, "SET needs name=value")
  do it over st~items
    kv = jclKeyVal(it)
    if kv[1] == "" | \jclName(kv[1]) then self~err("SET_NAME", i, "SET needs name=value, the name 1-8 characters:" it~left(20)~strip)
    else symbols[kv[1]] = jclUnquote(kv[2])
  end

::method chkProc
  expose procOpen procNames symbols sawJob kind sawExec procText procSyms procSteps
  use strict arg st
  i = st~first
  if procOpen \== "" then self~err("PROC_NESTED", i, "a PROC inside PROC" procOpen)
  if st~name == "" & kind == "JOB" then self~err("PROC_NO_NAME", i, "an in-stream PROC needs a name")
  procOpen = st~name
  if procOpen == "" then procOpen = "(unnamed)"
  procNames[st~name] = 1
  procText[procOpen] = ""; procSyms[procOpen] = ""; procSteps[procOpen] = ""
  do it over st~items
    kv = jclKeyVal(it)
    if kv[1] == "" then self~err("PROC_DEFAULT", i, "PROC takes name=value defaults:" it~left(20)~strip)
    else do
      symbols[kv[1]] = "&"
      procSyms[procOpen] = procSyms[procOpen] kv[1]
    end
  end

::method chkJcllib
  expose sawExec jcllibSeen kind
  use strict arg st
  i = st~first
  if sawExec then self~err("JCLLIB_LATE", i, "JCLLIB must come before the first EXEC")
  if jcllibSeen then self~err("JCLLIB_TWICE", i, "a job takes one JCLLIB")
  jcllibSeen = .true
  if \st~has("ORDER") then self~err("JCLLIB_ORDER", i, "JCLLIB needs ORDER=(library,...)")

/* symbols used and not set: a warning, since a caller may set them */
::method symbolsUsed
  expose symbols kind procOpen
  use strict arg st
  if kind \== "JOB" | procOpen \== "" then return
  s = jclNoQuotes(st~operand)
  p = s~pos("&")
  do while p > 0
    if s~subChar(p + 1) == "&" then do
      p = s~pos("&", p + 2)
      iterate
    end
    e = s~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@#$", , p + 1)
    if e = 0 then e = s~length + 1
    nm = s~substr(p + 1, e - p - 1)
    if nm \== "" & \symbols~hasIndex(nm) & nm~left(3) \== "SYS" then self~warn("SYMBOL_NOT_SET", st~first, "&" || nm "is not set by SET, PROC or EXEC in this deck")
    p = s~pos("&", e)
  end

::method chkDd
  expose curStep sawExec sawJob kind procOpen steps symbols stepNames
  use strict arg st
  i = st~first
  items = st~items
  nm = st~name
  if st~operand == "" then do
    self~warn("DD_EMPTY", i, "a DD with no operands: JES accepts it, and it describes nothing")
    if curStep \== .nil & nm \== "" then do; curStep["dds"]~append(nm); curStep["last"] = nm; end
    return
  end
  if nm~pos(".") > 0 & curStep \== .nil & procOpen == "" & kind == "JOB" then do
    parse var nm ofStep "."
    if curStep["steps"] \== "" then if wordpos(ofStep, curStep["steps"]) = 0 then self~err("STEP_NOT_FOUND", i, "DD" nm "names step" ofStep || ", which the procedure does not have")
  end
  /* where the DD stands */
  if curStep == .nil then do
    if kind == "JOB" & procOpen == "" & wordpos(nm, "JOBLIB JOBCAT SYSCHK") = 0 then self~err("DD_BEFORE_EXEC", i, "DD" nm "comes before any EXEC")
    if nm == "" & kind == "JOB" then self~err("DD_NO_NAME", i, "a DD without a name must follow the DD it is joined to")
  end
  else do
    if nm == "JOBLIB" & procOpen == "" then self~err("JOBLIB_LATE", i, "JOBLIB must come before the first EXEC")
    if nm == "" then do
      if curStep["last"] == "" then self~err("DD_NO_NAME", i, "a DD without a name must follow the DD it is joined to")
    end
    else do
      if curStep["dds"]~index(nm) \== .nil then self~warn("DUP_DD", i, "DD name" nm "is used twice in the step: the second is not opened under that name")
      curStep["dds"]~append(nm)
      curStep["last"] = nm
    end
  end
  seen = ""
  do k = 1 to items~items
    kv = jclKeyVal(items[k])
    key = kv[1]; v = kv[2]
    if key == "" then do
      if k = 1 & wordpos(v, "* DATA DUMMY DYNAM") > 0 then do
        seen = seen v
        iterate
      end
      /* values after an unparenthesised DISP belong to it */
      if k > 1 then do
        pk = jclKeyVal(items[k - 1])
        if pk[1] == "DISP" & pk[2]~left(1) \== "(" & wordpos(v, "DELETE KEEP PASS CATLG UNCATLG CATALOG") > 0 then do
          last = k
          if last < items~items then if wordpos(items[last + 1], "DELETE KEEP CATLG UNCATLG CATALOG") > 0 then last = last + 1
          new = ""
          do x = 1 to items~items
            select
              when x = k - 1 then new = new || ",DISP=(" || pk[2]
              when x >= k & x < last then new = new || "," || items[x]
              when x = last then new = new || "," || items[x] || ")"
              otherwise new = new || "," || items[x]
            end
          end
          self~err("DISP_PARENS", i, "DISP with more than one value needs parentheses", self~operFix(st, new~substr(2)))
          return
        end
      end
      if v == "" then self~err("EMPTY_OPERAND", i, "two commas with nothing between them")
      else self~err("POSITIONAL_EXTRA", i, "'" || v~left(20)~strip || "' is not a keyword=value")
      iterate
    end
    if wordpos(key, self~class~ddKeys) = 0 then do
      self~badKey(st, k, kv, self~class~ddKeys)
      if self~firstFix \== .nil then return
      iterate
    end
    canon = key
    if key == "DSNAME" then canon = "DSN"
    if key == "VOLUME" then canon = "VOL"
    if wordpos(canon, seen) > 0 then self~err("DUP_KEYWORD", i, key "is given twice")
    seen = seen canon
    if v == "" & wordpos(canon, "DISP SYSOUT") > 0 then do
      self~warn("EMPTY_VALUE", i, key || "= with no value: JES accepts it and takes the default")
      iterate
    end
    if (key == "FREE" & wordpos(v, "END CLOSE") = 0) | (key == "HOLD" & wordpos(v, "YES NO Y N") = 0) then if v~pos("&") = 0 & v~pos("=") = 0 then do
      self~warn("VALUE_DEFAULTED", i, key || "=" || v "is not a value of" key || ": JES puts the default in its place")
      iterate
    end
    if v~left(1) \== "'" & v~left(1) \== "(" & v~pos("=") > 0 & wordpos(canon, "VOL DCB UNIT LABEL AMP PATH SUBSYS") = 0 then do
      self~err("BAD_VALUE", i, key || "=" || v~left(40)~strip || ": a second = sign: a comma is missing, or apostrophes")
      iterate
    end
    if key == "DDNAME" & curStep \== .nil then do
      if curStep~hasIndex("to") then do
        if wordpos(v, curStep["to"]) > 0 then self~err("DDNAME_TWICE", i, "two DDNAME= name" v || ": only one may")
        curStep["to"] = curStep["to"] v
      end
      else curStep["to"] = v
    end
    r = self~ddValue(st, k, key, v)
    if r \== "" then do
      if r~left(1) == "=" then do
        parse var r "=" new "|" code "|" flag "|" what
        self~err(code, i, what, self~operFix(st, self~withItem(st, k, kv[1] || "=" || new)), flag)
        return
      end
      self~err("BAD_VALUE", i, key || "=" || v~left(40)~strip || ":" r)
    end
  end
  /* operands that cannot stand together */
  instream = wordpos("*", seen) > 0 | wordpos("DATA", seen) > 0
  if instream then do x over .array~of("DSN", "DISP", "UNIT", "SPACE", "VOL", "SYSOUT", "PATH", "DDNAME")
    if wordpos(x, seen) > 0 then self~err("EXCLUSIVE", i, x "cannot be given with in-stream data (* or DATA)")
  end
  if wordpos("SYSOUT", seen) > 0 then do x over .array~of("DISP", "VOL", "LABEL", "DDNAME", "PATH")
    if wordpos(x, seen) > 0 then self~err("EXCLUSIVE", i, x "cannot be given with SYSOUT")
  end
  if wordpos("PATH", seen) > 0 then do x over .array~of("DSN", "DISP", "SPACE", "UNIT", "VOL")
    if wordpos(x, seen) > 0 then self~err("EXCLUSIVE", i, x "cannot be given with PATH")
  end
  if wordpos("DDNAME", seen) > 0 then do x over .array~of("DSN", "DISP", "SYSOUT", "UNIT", "SPACE")
    if wordpos(x, seen) > 0 then self~err("EXCLUSIVE", i, x "cannot be given with DDNAME")
  end
  if wordpos("DLM", seen) > 0 & \instream then self~err("EXCLUSIVE", i, "DLM is for in-stream data (* or DATA)")
  if wordpos("PATH", seen) = 0 then do x over .array~of("PATHOPTS", "PATHMODE", "PATHDISP")
    if wordpos(x, seen) > 0 then self~err("EXCLUSIVE", i, x "needs PATH")
  end
  /* record format against block size: accepted by JES, fails at open */
  recfm = self~dcbValue(st, "RECFM"); lrecl = self~dcbValue(st, "LRECL"); blk = self~dcbValue(st, "BLKSIZE")
  if recfm \== "" & lrecl~dataType("W") & blk~dataType("W") then if blk > 0 then do
    if recfm~left(1) == "F" & recfm~pos("B") > 0 & blk // lrecl \= 0 then self~warn("BLKSIZE_NOT_MULTIPLE", i, "RECFM=" || recfm || ": BLKSIZE" blk "is not a multiple of LRECL" lrecl "(abend S013-20 at open); BLKSIZE=0 lets the system choose")
    if recfm~left(1) == "F" & recfm~pos("B") = 0 & blk \= lrecl then self~warn("BLKSIZE_NOT_LRECL", i, "RECFM=" || recfm || ": BLKSIZE" blk "is not LRECL" lrecl)
    if recfm~left(1) == "V" & blk < lrecl + 4 then self~warn("BLKSIZE_TOO_SMALL", i, "RECFM=" || recfm || ": BLKSIZE" blk "is less than LRECL" lrecl "+ 4 (abend S013-34 at open)")
  end
  if blk~dataType("W") then if blk > 32760 then self~warn("BLKSIZE_LARGE", i, "BLKSIZE" blk "is over 32760: only for tape with the large block interface")
  d = st~value("DISP")
  if d \== .nil then do
    status = jclSplitTop(jclUnparen(d))[1]
    if (status == "NEW" | status == "") & wordpos("SPACE", seen) = 0 & wordpos("DSN", seen) > 0 then do
      has = .false
      do x over .array~of("DATACLAS", "LIKE", "REFDD", "STORCLAS", "LABEL", "AVGREC", "DSNTYPE")
        if wordpos(x, seen) > 0 then has = .true
      end
      u = st~value("UNIT")
      if u \== .nil then if u~pos("TAPE") > 0 | u~pos("CART") > 0 | u~left(2) == "34" | u~left(2) == "35" then has = .true
      if \has then self~warn("NEW_NO_SPACE", i, "a new data set with no SPACE: it is allocated only if a data class gives the space")
    end
  end
  /* &HLQ.NAME: the period ends the symbol and is used up */
  dsn = st~value("DSN")
  if dsn == .nil then dsn = st~value("DSNAME")
  if dsn \== .nil then if dsn~left(1) == "&" & dsn~subChar(2) \== "&" then do
    p = dsn~pos(".")
    if p > 0 & dsn~subChar(p + 1) \== "." & dsn~subChar(p + 1) \== "" then do
      sym = dsn~substr(2, p - 2)
      doubled = dsn~left(p) || "." || dsn~substr(p + 1)
      val = "&"
      if symbols~hasIndex(sym) then val = symbols[sym]
      if val~pos("&") = 0 then do
        one = val || dsn~substr(p + 1)
        two = val || dsn~substr(p)
        if jclDsn(one) \== "" & jclDsn(two) == "" then do
          do k = 1 to items~items
            kv = jclKeyVal(items[k])
            if kv[1] == "DSN" | kv[1] == "DSNAME" then self~err("SYMBOL_DOT", i, "&" || sym || "." "uses up the period: the name becomes" one~left(30)~strip || "; two periods are needed", self~operFix(st, self~withItem(st, k, kv[1] || "=" || doubled)))
          end
          return
        end
      end
      else self~warn("SYMBOL_DOT", i, "&" || sym || "." "uses up the period: write &" || sym || ".. if a qualifier follows")
    end
  end
  self~refs(st)

/* does any EXEC card carry this name? */
::method execNamed
  expose L
  use strict arg name
  do x over L
    if x~left(2) == "//" then if x~substr(3)~word(1) == name & x~substr(3)~word(2) == "EXEC" then return .true
  end
  return .false

/* PGM=*.step.dd or *.step.procstep.dd: the step must come earlier */
::method pgmRef
  expose steps kind procOpen
  use strict arg st, v
  if kind \== "JOB" | procOpen \== "" then return
  parts = v~substr(3)~makeArray(".")
  if parts~items < 2 then self~err("REF_NOT_FOUND", st~first, "PGM=" || v || ": *.step.dd")
  else if \steps~hasIndex(parts[1]) then self~err("REF_NOT_FOUND", st~first, "PGM=" || v "names step" parts[1] || ", which no earlier EXEC has")

/* a DCB subparameter, on the DD or inside DCB=( ) */
::method dcbValue
  use strict arg st, key
  v = st~value(key)
  if v \== .nil then return v
  d = st~value("DCB")
  if d == .nil then return ""
  do it over jclSplitTop(jclUnparen(d))
    kv = jclKeyVal(it)
    if kv[1] == key then return kv[2]
  end
  return ""

/* backward references must name an earlier step and DD */
::method refs
  expose steps curStep kind procOpen procCalls
  use strict arg st
  if kind \== "JOB" | procOpen \== "" then return
  do it over st~items
    kv = jclKeyVal(it)
    v = kv[2]
    if kv[1] == "UNIT" & v~left(4) == "AFF=" & curStep \== .nil then do
      if curStep["dds"]~index(v~substr(5)) == .nil | v~substr(5) == st~name then self~err("REF_NOT_FOUND", st~first, "UNIT=" || v "names no earlier DD in this step")
      iterate
    end
    if wordpos(kv[1], "DSN DSNAME DCB VOL VOLUME") = 0 then iterate
    if kv[1] == "VOL" | kv[1] == "VOLUME" then do
      p = v~pos("REF=")
      if p = 0 then iterate
      v = v~substr(p + 4)~strip("T", ")")
    end
    if v~left(2) \== "*." then iterate
    parts = v~substr(3)~makeArray(".")
    select
      when parts~items = 1 then do
        if curStep \== .nil then if curStep["dds"]~index(parts[1]) == .nil | parts[1] == st~name then self~err("REF_NOT_FOUND", st~first, v "names no earlier DD in this step")
      end
      when parts~items = 2 then do
        if \steps~hasIndex(parts[1]) then self~err("REF_NOT_FOUND", st~first, v "names step" parts[1] || ", which no earlier EXEC has")
        else if \steps[parts[1]]["proc"] & steps[parts[1]]["dds"]~index(parts[2]) == .nil then self~err("REF_NOT_FOUND", st~first, v || ": step" parts[1] "has no DD" parts[2])
      end
      otherwise nop
    end
  end

/* one DD value: "" when right, a reason, or "=new|CODE|flag|what" for a fix */
::method ddValue
  use strict arg st, k, key, v
  if v == "" then return "no value"
  if v~pos("&") > 0 & \(v~left(2) == "&&" & v~pos("&", 3) = 0) then return ""
  select
    when key == "DSN" | key == "DSNAME" then return jclDsn(v)
    when key == "DISP" then do
      p = jclSplitTop(jclUnparen(v))
      if v~left(1) \== "(" & p~items > 1 then return "more than one value needs parentheses"
      if p~items > 3 then return "DISP=(status,normal,abnormal)"
      sets = .array~of("NEW OLD SHR MOD", "DELETE KEEP PASS CATLG UNCATLG", "DELETE KEEP CATLG UNCATLG")
      slips = "CATALOG CATLG CATALOGUE CATLG CAT CATLG UNCATALOG UNCATLG DEL DELETE SHARE SHR SHARED SHR"
      do x = 1 to p~items
        if p[x] == "" then iterate
        if wordpos(p[x], sets[x]) > 0 then iterate
        w = wordpos(p[x], slips)
        if w > 0 & w // 2 = 1 then if wordpos(slips~word(w + 1), sets[x]) > 0 then do
          p[x] = slips~word(w + 1)
          nv = p~makeString("L", ",")
          if v~left(1) == "(" then nv = "(" || nv || ")"
          return "=" || nv || "|VALUE_FIXED||DISP value" slips~word(w) "is written" slips~word(w + 1)
        end
        return "'" || p[x] || "' is not one of" sets[x]~changeStr(" ", ", ") "in place" x
      end
      return ""
    end
    when key == "SPACE" then return self~spaceValue(v)
    when key == "DCB" then do
      if v~left(1) \== "(" then do
        kv = jclKeyVal(v)
        if kv[1] == "" then return ""
        if wordpos(kv[1], self~class~dcbKeys) = 0 then return kv[1] "is not a DCB subparameter"
        return self~dcbCheck(kv[1], kv[2])
      end
      had = ""
      do it over jclSplitTop(jclUnparen(v))
        kv = jclKeyVal(it)
        if kv[1] == "" then iterate
        if wordpos(kv[1], had) > 0 then return kv[1] "is given twice"
        had = had kv[1]
        if wordpos(kv[1], self~class~dcbKeys) = 0 then return kv[1] "is not a DCB subparameter"
        r = self~dcbCheck(kv[1], kv[2])
        if r \== "" then return r
      end
      return ""
    end
    when wordpos(key, "RECFM LRECL BLKSIZE DSORG") > 0 then return self~dcbCheck(key, v)
    when key == "SYSOUT" then do
      c = jclSplitTop(jclUnparen(v))[1]
      if c == "" | c == "*" | c == "$" then return ""
      if c~length \= 1 | c~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") > 0 then return "a SYSOUT class is one letter or digit, or *"
      return ""
    end
    when key == "UNIT" then do
      if v~left(4) == "AFF=" then return ""
      p = jclSplitTop(jclUnparen(v))
      if p~items > 4 then return "UNIT=(device,count,DEFER)"
      if p~items >= 2 then if p[2] \== "" & p[2] \== "P" & \p[2]~dataType("W") then return "the second place of UNIT is a unit count or P: '" || p[2] || "'"
      if p~items >= 3 then if p[3] \== "" & p[3] \== "DEFER" then return "the third place of UNIT is DEFER: '" || p[3] || "'"
      if p~items = 4 then if p[4] \== "SMSHONOR" then return "the fourth place of UNIT is SMSHONOR: '" || p[4] || "'"
      return ""
    end
    when key == "VOL" | key == "VOLUME" then do
      if v~left(1) == "(" then do
        p = jclSplitTop(jclUnparen(v))
        do x = 1 to p~items
          y = p[x]
          if y == "" then iterate
          if x = p~items & (y~left(4) == "SER=" | y~left(4) == "REF=") then iterate
          select
            when x = 1 then if y \== "PRIVATE" then return "the first place of VOL is PRIVATE: '" || y || "'"
            when x = 2 then if y \== "RETAIN" then return "the second place of VOL is RETAIN: '" || y || "'"
            when x <= 4 then if \y~dataType("W") then return "a volume sequence or count is a number: '" || y || "'"
            otherwise return "VOL=(PRIVATE,RETAIN,sequence,count,SER=...)"
          end
        end
        if p[p~items]~left(4) \== "SER=" & p[p~items]~left(4) \== "REF=" then return ""
      end
      if v~pos("SER=") = 0 & v~pos("REF=") = 0 then do
        if v~left(1) \== "(" & v~length <= 6 & v~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@#$-") = 0 then return "=SER=" || v || "|VOL_SER|A|VOL=" || v "has no SER=: read as a volume serial"
        return "VOL needs SER= or REF="
      end
      p = v~pos("SER=")
      if p > 0 then do
        s = v~substr(p + 4)
        if s~left(1) == "(" then s = s~substr(2, s~pos(")") - 2)
        else do
          e = s~verify(",)", "M")
          if e > 0 then s = s~left(e - 1)
        end
        do one over jclSplitTop(s)
          if jclUnquote(one)~length > 6 | one == "" then return "a volume serial is 1-6 characters:" one
        end
      end
      return ""
    end
    when key == "DSNTYPE" then do
      if wordpos(jclSplitTop(jclUnparen(v))[1], "LIBRARY PDS HFS PIPE EXTREQ EXTPREF LARGE BASIC") = 0 then return "DSNTYPE is LIBRARY, PDS, HFS, PIPE, EXTREQ, EXTPREF, LARGE or BASIC"
      return ""
    end
    when key == "AVGREC" then if wordpos(v, "U K M") = 0 then return "AVGREC is U, K or M"; else return ""
    when key == "RECORG" then if wordpos(v, "KS ES RR LS") = 0 then return "RECORG is KS, ES, RR or LS"; else return ""
    when key == "PATH" then do
      p = jclUnquote(v)
      if p~left(1) \== "/" then return "a path starts with /"
      if p~length > 255 then return "a path is 255 characters at most"
      return ""
    end
    when key == "PATHOPTS" then return jclOneOf(v, "ORDONLY OWRONLY ORDWR OAPPEND OCREAT OEXCL ONOCTTY ONONBLOCK OSYNC OTRUNC", "PATHOPTS")
    when key == "PATHMODE" then return jclOneOf(v, "SIRUSR SIWUSR SIXUSR SIRWXU SIRGRP SIWGRP SIXGRP SIRWXG SIROTH SIWOTH SIXOTH SIRWXO SISUID SISGID", "PATHMODE")
    when key == "PATHDISP" then return jclOneOf(v, "KEEP DELETE", "PATHDISP")
    when key == "FILEDATA" then if wordpos(v, "BINARY TEXT RECORD") = 0 then return "FILEDATA is BINARY, TEXT or RECORD"; else return ""
    when wordpos(key, "STORCLAS MGMTCLAS DATACLAS DDNAME") > 0 then if \jclName(v) then return "a name of 1-8 characters"; else return ""
    when key == "FREE" then if wordpos(v, "END CLOSE") = 0 then return "FREE is END or CLOSE"; else return ""
    when key == "HOLD" then if wordpos(v, "YES NO Y N") = 0 then return "HOLD is YES or NO"; else return ""
    when wordpos(key, "RETPD KEYLEN KEYOFF BUFNO") > 0 then if \v~dataType("W") then return "a number"; else return ""
    when key == "DLM" then if jclUnquote(v)~length \= 2 then return "a delimiter is two characters"; else return ""
    when key == "LIKE" then return jclDsn(v)
    otherwise return ""
  end

::method dcbCheck
  use strict arg key, v
  if v~pos("&") > 0 then return ""
  select
    when key == "RECFM" then do
      r = v
      if pos(r~left(1), "FVUD") = 0 | r == "" then return "RECFM starts with F, V, U or D"
      r = r~substr(2)
      if r~left(1) == "B" then r = r~substr(2)
      if r~left(1) == "S" then r = r~substr(2)
      if r~left(1) == "T" then r = r~substr(2)
      if r~length = 1 & pos(r, "AM") > 0 then r = ""
      if r \== "" then return "'" || v || "' is not a record format (F, FB, FBA, V, VB, VBA, U ...)"
      if v~left(2) == "UB" then return "RECFM=U takes no B"
      return ""
    end
    when key == "LRECL" then do
      if v == "X" then return ""
      if v~right(1) == "K" & v~left(v~length - 1)~dataType("W") then return ""
      if \v~dataType("W") then return "LRECL is a number, X or nK"
      if v < 0 | v > 32760 then return "LRECL is 32760 at most"
      return ""
    end
    when key == "BLKSIZE" then do
      b = v
      if pos(b~right(1), "KMG") > 0 then b = b~left(b~length - 1)
      if \b~dataType("W") then return "BLKSIZE is a number"
      if v~dataType("W") then if v > 2147483648 then return "BLKSIZE is too large"
      return ""
    end
    when key == "DSORG" then do
      if wordpos(v, "PS PO DA IS PSU POU DAU ISU VS GS CX CQ MQ TQ TX TR") = 0 then return "DSORG is PS, PO, DA ..."
      return ""
    end
    otherwise return ""
  end

::method spaceValue
  use strict arg v
  if v~left(1) \== "(" then return "SPACE=(unit,(primary,secondary,directory),RLSE)"
  p = jclSplitTop(jclUnparen(v))
  unit = p[1]
  slip = "CYLS CYL CYLINDER CYL CYLINDERS CYL TRKS TRK TRACK TRK TRACKS TRK"
  w = wordpos(unit, slip)
  if w > 0 & w // 2 = 1 then do
    p[1] = slip~word(w + 1)
    return "=(" || p~makeString("L", ",") || ")|VALUE_FIXED||SPACE unit" unit "is written" slip~word(w + 1)
  end
  if unit == "ABSTR" then do
    if p~items \= 2 then return "SPACE=(ABSTR,(primary,address,directory))"
    qs = jclSplitTop(jclUnparen(p[2]))
    if qs~items < 2 | qs~items > 3 then return "SPACE=(ABSTR,(primary,address,directory))"
    do one over qs
      if \one~dataType("W") then return "a SPACE quantity is a number: '" || one || "'"
    end
    return ""
  end
  if wordpos(unit, "TRK CYL") = 0 & \unit~dataType("W") then return "the SPACE unit is TRK, CYL or a block length: '" || unit || "'"
  if p~items < 2 then return "SPACE needs a quantity"
  q = p[2]
  if q~left(1) \== "(" then do
    /* (CYL,5,1): the quantities need their own parentheses when more than one */
    last = 2
    do while last < p~items
      if \p[last + 1]~dataType("W") then leave
      last = last + 1
    end
    if last > 2 then do
      nv = "(" || unit || ",("
      do x = 2 to last
        if x > 2 then nv = nv || ","
        nv = nv || p[x]
      end
      nv = nv || ")"
      do x = last + 1 to p~items
        nv = nv || "," || p[x]
      end
      return "=" || nv || ")|SPACE_PARENS||SPACE quantities need their own parentheses"
    end
    if \q~dataType("W") then return "the SPACE quantity is a number: '" || q || "'"
  end
  else do
    qs = jclSplitTop(jclUnparen(q))
    if qs~items > 3 then return "SPACE quantity is (primary,secondary,directory)"
    do one over qs
      if one \== "" & \one~dataType("W") then return "a SPACE quantity is a number: '" || one || "'"
    end
    if qs[1] == "" then return "SPACE needs a primary quantity"
  end
  do x = 3 to p~items
    if p[x] == "" then iterate
    if p[x] == "RELEASE" & x = 3 then do
      p[x] = "RLSE"
      return "=(" || p~makeString("L", ",") || ")|VALUE_FIXED||RELEASE is written RLSE"
    end
    if x = 3 & p[x] \== "RLSE" then return "'" || p[x] || "' in the third place: RLSE or nothing"
    if x = 4 & wordpos(p[x], "CONTIG MXIG ALX") = 0 then return "'" || p[x] || "' in the fourth place: CONTIG, MXIG or ALX"
    if x = 5 & p[x] \== "ROUND" then return "'" || p[x] || "' in the fifth place: ROUND"
    if x > 5 then return "SPACE has five places at most"
  end
  return ""


/* ---- small readers ---- */

/* 1-8 of A-Z 0-9 @ # $, not starting with a digit */
::routine jclName
  use strict arg s
  if s == "" | s~length > 8 then return .false
  if s~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@#$") > 0 then return .false
  return pos(s~left(1), "0123456789") = 0

/* a data set name: "" or why not */
::routine jclDsn
  use strict arg v
  if v~left(1) == "'" then do
    if v~right(1) \== "'" | v~length < 3 then return "the apostrophes do not close"
    if jclUnquote(v)~length > 54 then return "a data set name is 44 characters at most"
    return ""
  end
  if v == "NULLFILE" then return ""
  if v~left(2) == "*." then return ""
  base = v
  member = ""
  p = v~pos("(")
  if p > 0 then do
    if v~right(1) \== ")" then return "the parenthesis does not close"
    base = v~left(p - 1)
    member = v~substr(p + 1, v~length - p - 1)
    if member == "" then return "an empty member name"
    if member~left(1) == "+" | member~left(1) == "-" | member == "0" then do
      if \member~dataType("W") then return "a generation is (0), (+n) or (-n)"
    end
    else if \jclName(member) then return "a member name is 1-8 of A-Z 0-9 @ # $: '" || member || "'"
  end
  if base~left(2) == "&&" then do
    if \jclName(base~substr(3)) then return "a temporary name is && and 1-8 characters"
    return ""
  end
  if base == "" then return "no name"
  if base~length > 44 then return "the name is" base~length "characters (44 at most)"
  if base~right(1) == "." | base~left(1) == "." | base~pos("..") > 0 then return "an empty qualifier"
  do q over base~makeArray(".")
    if q~length > 8 then return "qualifier '" || q || "' is" q~length "characters (8 at most)"
    if q~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@#$-") > 0 then return "qualifier '" || q || "' has a character that is not A-Z 0-9 @ # $ -"
    if pos(q~left(1), "0123456789-") > 0 then return "qualifier '" || q || "' starts with a digit or hyphen"
  end
  return ""

/* a PARM value with every part that holds a special character in apostrophes */
::routine jclParm
  use strict arg v
  plain = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@#$"
  list = (v~left(1) == "(" & v~right(1) == ")")
  parts = .array~of(v)
  if list then parts = jclSplitTop(jclUnparen(v))
  do k = 1 to parts~items
    x = parts[k]
    if x == "" | x~left(1) == "'" then iterate
    if x~verify(plain) > 0 then parts[k] = "'" || x~changeStr("'", "''") || "'"
  end
  out = parts~makeString("L", ",")
  if list then out = "(" || out || ")"
  return out

::routine jclRegion
  use strict arg v
  u = v~right(1)
  if pos(u, "KM") = 0 | \v~left(v~length - 1)~dataType("W") then return "REGION is a number and K or M (0M for the most)"
  return ""

::routine jclTime
  use strict arg v
  if wordpos(v, "NOLIMIT MAXIMUM") > 0 then return ""
  p = jclSplitTop(jclUnparen(v))
  if p~items > 2 then return "TIME=(minutes,seconds)"
  do x over p
    if x \== "" & \x~dataType("W") then return "TIME=(minutes,seconds), NOLIMIT or MAXIMUM"
  end
  if p~items = 2 then if p[2] \== "" then if p[2] > 59 then return "seconds are 0-59"
  return ""

::routine jclOneOf
  use strict arg v, set, what
  do x over jclSplitTop(jclUnparen(v))
    if wordpos(x, set) = 0 then return "'" || x || "' is not a" what "value"
  end
  return ""

/* the end of the operand field that starts at col: the last column before a
   blank outside apostrophes. Returns (end, apostropheOpen) */
::routine jclField
  use strict arg line, col
  q = .false
  e = line~length
  do k = col to line~length
    c = line~subChar(k)
    if c == "'" then q = \q
    else if c == " " & \q then do
      e = k - 1
      leave
    end
  end
  return .array~of(e, q)

/* open parentheses outside apostrophes */
::routine jclDepth
  use strict arg s
  q = .false
  d = 0
  do k = 1 to s~length
    c = s~subChar(k)
    select
      when c == "'" then q = \q
      when q then nop
      when c == "(" then d = d + 1
      when c == ")" then d = d - 1
      otherwise nop
    end
  end
  return d

/* the lowest depth of parentheses reached: below 0 when one closes nothing */
::routine jclLowest
  use strict arg s
  q = .false; d = 0; low = 0
  do k = 1 to s~length
    c = s~subChar(k)
    select
      when c == "'" then q = \q
      when q then nop
      when c == "(" then d = d + 1
      when c == ")" then do; d = d - 1; low = min(low, d); end
      otherwise nop
    end
  end
  return low

/* split at commas outside apostrophes and parentheses */
::routine jclSplitTop public
  use strict arg s
  out = .array~new
  q = .false
  d = 0
  cur = ""
  do k = 1 to s~length
    c = s~subChar(k)
    select
      when c == "'" then do
        q = \q
        cur = cur || c
      end
      when q then cur = cur || c
      when c == "(" then do
        d = d + 1
        cur = cur || c
      end
      when c == ")" then do
        d = d - 1
        cur = cur || c
      end
      when c == "," & d = 0 then do
        out~append(cur)
        cur = ""
      end
      otherwise cur = cur || c
    end
  end
  out~append(cur)
  return out

/* the pieces a statement may be broken into: after commas outside
   apostrophes; deep = also inside parentheses */
::routine jclChunks
  use strict arg s, deep
  out = .array~new
  q = .false
  d = 0
  cur = ""
  do k = 1 to s~length
    c = s~subChar(k)
    cur = cur || c
    select
      when c == "'" then q = \q
      when q then nop
      when c == "(" then d = d + 1
      when c == ")" then d = d - 1
      when c == "," & (d = 0 | deep) then do
        out~append(cur)
        cur = ""
      end
      otherwise nop
    end
  end
  if cur \== "" then out~append(cur)
  return out

/* (key, value) of KEY=value, key in upper case; ("", item) for a positional */
::routine jclKeyVal
  use strict arg item
  p = item~pos("=")
  if p > 1 then do
    key = item~left(p - 1)
    if key~upper~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.@#$") = 0 then return .array~of(key~upper, item~substr(p + 1))
  end
  return .array~of("", item)

::routine jclUnparen
  use strict arg v
  if v~left(1) == "(" & v~right(1) == ")" then return v~substr(2, v~length - 2)
  return v

::routine jclUnquote
  use strict arg v
  if v~left(1) == "'" & v~right(1) == "'" & v~length >= 2 then return v~substr(2, v~length - 2)~changeStr("''", "'")
  return v

/* upper case outside apostrophes */
::routine jclUpper
  use strict arg s
  out = ""
  q = .false
  do k = 1 to s~length
    c = s~subChar(k)
    if c == "'" then q = \q
    if q then out = out || c
    else out = out || c~upper
  end
  return out

::routine jclNoQuotes
  use strict arg s
  out = ""
  q = .false
  do k = 1 to s~length
    c = s~subChar(k)
    if c == "'" then q = \q
    else if \q then out = out || c
  end
  return out

/* double quotes outside apostrophes made apostrophes; unchanged when they
   do not pair */
::routine jclDquote
  use strict arg line
  out = ""
  q = .false
  dq = .false
  count = 0
  do k = 1 to line~length
    c = line~subChar(k)
    select
      when c == '"' & \q then do
        dq = \dq
        count = count + 1
        out = out || "'"
      end
      when c == "'" & dq then out = out || "''"
      when c == "'" then do
        q = \q
        out = out || c
      end
      otherwise out = out || c
    end
  end
  if count // 2 \= 0 then return line
  return out

::routine jclUntab
  use strict arg line
  out = ""
  do k = 1 to line~length
    c = line~subChar(k)
    if c == "09"x then out = out || copies(" ", 8 - out~length // 8)
    else out = out || c
  end
  return out
