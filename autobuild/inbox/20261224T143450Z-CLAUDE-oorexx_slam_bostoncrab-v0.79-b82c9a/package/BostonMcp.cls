/* BostonMcp.cls -- Boston Crab v0.59: MCP broker, so a chat LLM can use
 * Boston Crab through the estate's standard MCP door.
 *
 *  Architecture: Tom Dyer (SLAM members reached through a standard; the
 *                front door's slam.api)
 *  Code:         Claude (Opus 5.5), Boston Crab's chat
 *                v0.74 (boston.claims; read and unread on an order):
 *                Claude (Fable 5.2)
 *  Written:      2026-12-11
 *
 *  BostonMcpBroker follows the broker contract of the estate's ooRexx MCP
 *  Project Service (oorexx_mcp_service_v0.2-dev9), the one Sleeper Hold's
 *  ShMcpBroker follows: dispatch(operation, args, actorId) answers a
 *  WireUIResult (wire_ui_server_v0.17 WireUIProtocol.cls). The MCP service
 *  owns transport, HTTPS identity and the tool list; this class owns what
 *  the tools mean. No broker configured, no Boston Crab tools.
 *
 *  Tools (canonical names; operation in capitals):
 *    boston.read    BOSTONCRAB.READ    text; cast optional
 *        Read English into concepts. Answers the reading (reading.json as an
 *        object: lines, what each said back, propositions, entities,
 *        findings, concepts by name and OEWN synset), the findings in
 *        English, and the counts.
 *    boston.orders  BOSTONCRAB.ORDERS  text; cast optional
 *        Check orders: the text is a situation (narration: what is where,
 *        who cannot see what) with "# Order - A to B" or "# Message - A to
 *        B" sections. Answers each order's verdict, each reference's verdict
 *        (CLEAR, AMBIGUOUS, NOT VISIBLE, WRITER AMBIGUOUS, NO REFERENT,
 *        MEANS DIFFERENT THINGS) with what writer and recipient can each
 *        identify, the unread parts as NOT CHECKED, and the report.
 *    boston.lint    BOSTONCRAB.LINT    source; name optional
 *  cast: the people (and call signs) in the text, one name a line or
 *  split by commas, or an array: the cast.words a story folder keeps.
 *        Check ooRexx source for the pitfalls P1 to P6 (RexxPitfallChecker),
 *        each with line, column, text and the fixed line where a fix is
 *        certain.
 *
 *  Authority and limits:
 *    - The caller is actorId, the authenticated principal the MCP service
 *      passes in; MCP clientInfo is never used. An empty or unusable
 *      principal gets UNAUTHENTICATED.
 *    - Nothing is kept between calls. Each call reads in a scratch folder
 *      under <storeDir>/<principal>/ that is deleted before it answers, so
 *      no principal can see another's text.
 *    - A text over 65,536 characters or 2,000 lines is refused
 *      (TOO_LARGE). Boston reads a page, not a book.
 *    - Boston executes nothing it reads: order checking says whether a
 *      recipient can resolve each reference, never whether an order may be
 *      carried out, and lint never runs the source.
 *    - SHA-256 (the vocabulary's fingerprint, reading ids) runs on OpenSSL
 *      through Foreign Runtime; ~crypto says which provider was installed.
 *    - The vocabulary is compiled once, into <storeDir>/vocab, from the
 *      package's .src files; it is compiled again when their SHA-256 changes.
 */

::requires "WireUIProtocol.cls"
::requires "tests/PitfallChecker.cls"
::requires "boston_crypto.cls"

::class BostonMcpBroker public
::method module_version class
  return "0.74"
::method module_lastChanged class
  return "2026-12-23"
::method module_version
  return "0.74"
::method module_lastChanged
  return "2026-12-23"
::attribute storeDir get
::attribute pkg get
::attribute crypto        -- the provider bostonFastCrypto installed, or why not

::method init
  expose storeDir pkg seq
  use strict arg storeDir, pkg
  sep = .File~separator
  if storeDir~right(1) <> sep then storeDir = storeDir || sep
  if pkg~right(1) <> sep then pkg = pkg || sep
  /* the scripts take their arguments as one blank-separated string */
  if storeDir~pos(" ") > 0 | pkg~pos(" ") > 0 then raise syntax 93.900 array("BostonMcpBroker: storeDir and pkg must hold no blanks")
  call makePath storeDir
  if \SysIsFileDirectory(storeDir) then raise syntax 93.900 array("BostonMcpBroker: cannot make the store" storeDir)
  seq = 0
  /* crypto on OpenSSL through Foreign Runtime (Tom Dyer's rule, 9 Dec
     2026); crypto's own ooRexx is the fallover only. The vocabulary's
     fingerprint and every reading id are SHA-256. */
  self~crypto = bostonFastCrypto()

/* The tool list, for the MCP service's buildTools: name, title,
   description, required and optional argument names (Sleeper Hold's form). */
::method tools class
  out = .array~new
  out~append(.array~of("boston.read", "Read English into concepts", "Boston Crab reads a short English text into language-neutral concepts and checks it: who and what each sentence is about, what was said back, contradictions, counts and preconditions that fail, and every sentence it could not read (never skipped). Answers the reading as an object with concepts by name and OEWN synset, the findings in English and the counts. Give cast (the names of the people, one a line or split by commas) when the text has names.", .array~of("text"), .array~of("text", "cast")))
  out~append(.array~of("boston.orders", "Check orders against the situation", "Boston Crab checks orders from where the recipient stands. The text is the situation (what is where, who cannot see what), with each order in a section headed '# Order - Writer to Recipient' (or '# Message - ...'). Each reference gets CLEAR, AMBIGUOUS, NOT VISIBLE, WRITER AMBIGUOUS, NO REFERENT or MEANS DIFFERENT THINGS, with what the writer and the recipient can each identify; parts it cannot read are NOT CHECKED, never passed. Give cast (the names of the people and call signs) when the text has names.", .array~of("text"), .array~of("text", "cast")))
  out~append(.array~of("boston.claims", "Compare two claims", "Boston Crab compares two claims by what they say, not by their words: old is the source's sentence, new is the sentence that restates it (a summary, a report). The verdict is SAME, WIDENED (new names more: 'passed on macOS' became 'passed on macOS and Linux'), NARROWED, GENERALISED (a limit is gone), QUALIFIED (a limit is added), CHANGED or OTHER_EVENT, with the role that differs and what was added or dropped. Each claim is one sentence. Give situation for sentences that say what the names are ('MacOS was an operating system.'), and cast for people's names. read is false when a claim was not read whole: then there is no verdict, and the reason is given. That is not a finding that the claims agree.", .array~of("old", "new"), .array~of("old", "new", "situation", "cast")))
  out~append(.array~of("boston.lint", "Check ooRexx for known pitfalls", "Check ooRexx source for six traps that have already cost runs: P1 string then '(' (a routine call), P2 string then x or b (a hex or binary literal), P3 names that differ only in case, P4 a loop variable that overwrites a 'use arg' name, P5 RESULT read after a CALL replaced it, P6 CALL with a message term (Error 35.1). Each finding has its line and column, and the fixed line where the fix is certain.", .array~of("source"), .array~of("source", "name")))
  return out

::method operation class
  use strict arg toolName
  n = toolName~changeStr("_", ".")~lower
  select
    when n = "boston.read" then return "BOSTONCRAB.READ"
    when n = "boston.orders" then return "BOSTONCRAB.ORDERS"
    when n = "boston.claims" then return "BOSTONCRAB.CLAIMS"
    when n = "boston.lint" then return "BOSTONCRAB.LINT"
    otherwise return ""
  end

::method dispatch
  use strict arg operation, args = .nil, actorId = ""
  if args == .nil then args = .directory~new
  who = actorId~strip
  if \.BostonMcpBroker~safeId(who) then return .WireUIResult~failure("UNAUTHENTICATED", "no authenticated principal, or an unusable one")
  signal on syntax name failed
  select
    when operation~upper = "BOSTONCRAB.READ" then return self~read(args, who)
    when operation~upper = "BOSTONCRAB.ORDERS" then return self~orders(args, who)
    when operation~upper = "BOSTONCRAB.CLAIMS" then return self~claims(args, who)
    when operation~upper = "BOSTONCRAB.LINT" then return self~lint(args)
    otherwise return .WireUIResult~failure("UNKNOWN_OPERATION", "Unknown Boston Crab operation:" operation)
  end
failed:
  c = condition("O")
  return .WireUIResult~failure("INTERNAL", c~message)

::method safeId class
  use strict arg id
  if id = "" | id~length > 64 then return .false
  return id~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-") = 0

::method arg class
  use strict arg args, name, default = ""
  if \args~hasIndex(name) then return default
  v = args[name]
  if v == .nil then return default
  return v~string

/* the cast list: an array, or names one a line or split by commas */
::method cast class
  use strict arg args
  if \args~hasIndex("cast") then return .array~new
  c = args["cast"]
  if c == .nil then return .array~new
  if \c~isA(.Array) then c = c~string~changeStr("0d"x, "")~changeStr(",", "0a"x)~makeArray("0a"x)
  out = .array~new
  do n over c
    n = n~string~strip
    if n == "" then iterate
    if n~length > 64 | n~pos("|") > 0 then return .WireUIResult~failure("INVALID_ARGUMENT", "cast: a name is 1 to 64 characters, with no |")
    out~append(n)
  end
  if out~items > 200 then return .WireUIResult~failure("TOO_LARGE", "cast is over 200 names")
  return out

/* text into lines, or a WireUIResult when it is empty or too large */
::method lines class
  use strict arg text, name
  if text~strip = "" then return .WireUIResult~failure("INVALID_ARGUMENT", name "is required")
  if text~length > 65536 then return .WireUIResult~failure("TOO_LARGE", name "is over 65,536 characters")
  text = text~changeStr("0d0a"x, "0a"x)~changeStr("0d"x, "0a"x)
  if text~right(1) == "0a"x then text = text~left(text~length - 1)
  lines = text~makeArray("0a"x)
  if lines~items > 2000 then return .WireUIResult~failure("TOO_LARGE", name "is over 2,000 lines")
  return lines

/* ---- boston.read ---------------------------------------------------- */
::method read private
  use strict arg args, who
  lines = .BostonMcpBroker~lines(.BostonMcpBroker~arg(args, "text"), "text")
  if lines~isA(.WireUIResult) then return lines
  vocab = self~vocab
  work = self~scratch(who)
  signal on syntax name failed
  call writeLines work"story.txt", lines
  cast = .BostonMcpBroker~cast(args)
  if cast~isA(.WireUIResult) then do
    call removeTree work
    return cast
  end
  if cast~items > 0 then call writeLines work"cast.words", cast
  /* one argument: read_story.rex parses its arg(1) (paths hold no blanks:
     storeDir is the operator's, and the rest is made here) */
  call (self~pkg"read_story.rex") work~strip("T", .File~separator) work"out" "vocab="vocab "quiet"
  rc = result
  json = readAll(work"out" || .File~separator || "reading.json")
  call removeTree work
  if json == "" then return .WireUIResult~failure("READ_FAILED", "Boston Crab wrote no reading (exit" rc")")
  reading = .json~fromJson(json)
  value = .directory~new
  value["reading"] = reading
  value["counts"] = .BostonMcpBroker~counts(reading)
  return .WireUIResult~success(value, "READ")
failed:
  c = condition("O")
  call removeTree work
  return .WireUIResult~failure("READ_FAILED", c~message)

/* the counts a caller looks at first; the names reading.json uses */
::method counts class
  use strict arg reading
  out = .directory~new
  do k over .array~of("lines", "propositions", "entities", "findings")
    if reading~isA(.MapCollection) then if reading~hasIndex(k) then do
      v = reading[k]
      if v~isA(.Collection) then out[k] = v~items
    end
  end
  return out

/* ---- boston.orders -------------------------------------------------- */
::method orders private
  use strict arg args, who
  lines = .BostonMcpBroker~lines(.BostonMcpBroker~arg(args, "text"), "text")
  if lines~isA(.WireUIResult) then return lines
  vocab = self~vocab
  work = self~scratch(who)
  signal on syntax name failed
  call writeLines work"story.txt", lines
  cast = .BostonMcpBroker~cast(args)
  if cast~isA(.WireUIResult) then do
    call removeTree work
    return cast
  end
  if cast~items > 0 then call writeLines work"cast.words", cast
  call (self~pkg"order_check.rex") work~strip("T", .File~separator) "vocab="vocab "quiet"
  rc = result
  sep = .File~separator
  report = readAll(work"out" || sep || "orders.txt")
  words = readAll(work"out" || sep || "orders.words")
  call removeTree work
  if words == "" then return .WireUIResult~failure("CHECK_FAILED", "Boston Crab wrote no order report (exit" rc")")
  value = .BostonMcpBroker~ordersValue(words)
  value["report"] = report~makeArray("0a"x)
  return .WireUIResult~success(value, "CHECKED")
failed:
  c = condition("O")
  call removeTree work
  return .WireUIResult~failure("CHECK_FAILED", c~message)

/* ---- boston.claims (v0.74) ------------------------------------------- */
::method claims private
  use strict arg args, who
  old = .BostonMcpBroker~lines(.BostonMcpBroker~arg(args, "old"), "old")
  if old~isA(.WireUIResult) then return old
  new = .BostonMcpBroker~lines(.BostonMcpBroker~arg(args, "new"), "new")
  if new~isA(.WireUIResult) then return new
  if old~items \= 1 | new~items \= 1 then return .WireUIResult~failure("INVALID_ARGUMENT", "old and new are one sentence each, on one line")
  sit = .array~new
  if .BostonMcpBroker~arg(args, "situation")~strip \== "" then do
    sit = .BostonMcpBroker~lines(.BostonMcpBroker~arg(args, "situation"), "situation")
    if sit~isA(.WireUIResult) then return sit
  end
  vocab = self~vocab
  work = self~scratch(who)
  signal on syntax name failed
  all = sit~copy
  all~append(old[1])
  all~append(new[1])
  call writeLines work"story.txt", all
  cast = .BostonMcpBroker~cast(args)
  if cast~isA(.WireUIResult) then do
    call removeTree work
    return cast
  end
  if cast~items > 0 then call writeLines work"cast.words", cast
  call (self~pkg"claim_diff.rex") work"story.txt" (sit~items + 1) (sit~items + 2) "vocab="vocab "quiet"
  rc = result
  words = readAll(work"out" || .File~separator || "claim.words")
  call removeTree work
  if words == "" then return .WireUIResult~failure("CHECK_FAILED", "Boston Crab wrote no comparison (exit" rc")")
  return .WireUIResult~success(.BostonMcpBroker~claimsValue(words), "COMPARED")
failed:
  c = condition("O")
  call removeTree work
  return .WireUIResult~failure("CHECK_FAILED", c~message)

/* claim.words into an object: read (true only when both claims were read
   whole), old and new (read, said or why), verdict, role and text when
   read, and the situation sentences that were not read */
::method claimsValue class
  use strict arg words
  value = .directory~new
  value["read"] = .json~false
  value["situation_unread"] = .array~new
  do ln over words~makeArray("0a"x)
    if ln~strip = "" | ln~left(2) == "--" then iterate
    f = ln~makeArray("|")
    select
      when f[1] == "read" then if f[2] == "yes" then value["read"] = .json~true
      when f[1] == "line" then do
        c = .directory~new
        c["line"] = f[3]
        if f[4] == "read" then do
          c["read"] = .json~true
          c["proposition"] = f[5]
          c["said"] = rest(f, 6)
        end
        else do
          c["read"] = .json~false
          c["why"] = rest(f, 5)
        end
        value[f[2]] = c
      end
      when f[1] == "situation" then value["situation_unread"]~append(rest(f, 4))
      when f[1] == "verdict" then do
        value["verdict"] = f[2]
        value["role"] = ""
        if f~items >= 3 then if f[3] \== .nil then value["role"] = f[3]
        value["text"] = rest(f, 4)
      end
      otherwise nop
    end
  end
  return value

/* orders.words (fields split by |, its header lines start "--") into one
   object per order: from, to, words, kind, parts, refs, says, tone, fail,
   verdict. A field order_check adds later is kept under "other". */
::method ordersValue class
  use strict arg words
  orders = .array~new
  byN = .directory~new
  do ln over words~makeArray("0a"x)
    if ln~strip = "" | ln~left(2) == "--" then iterate
    f = ln~makeArray("|")
    kind = f[1]
    n = f[2]
    if \byN~hasIndex(n) then do
      o = .directory~new
      o["n"] = n
      o["parts"] = .array~new
      o["refs"] = .array~new
      o["says"] = .array~new
      o["other"] = .array~new
      /* v0.74: read is false when any part of the order was not read
         whole; unread says which and how */
      o["read"] = .json~true
      o["unread"] = .array~new
      byN[n] = o
      orders~append(o)
    end
    o = byN[n]
    select
      when kind == "order" then do
        o["from"] = f[3]; o["to"] = f[4]; o["words"] = rest(f, 5)
      end
      when kind == "kind" then o["kind"] = f[3]
      when kind == "part" then do
        p = .directory~new
        p["i"] = f[3]; p["verb"] = f[4]; p["action"] = f[5]; p["how"] = f[6]; p["words"] = rest(f, 7)
        p["read"] = .json~true
        o["parts"]~append(p)
      end
      when kind == "ref" then do
        r = .directory~new
        r["i"] = f[3]; r["verdict"] = f[4]; r["words"] = f[5]
        r["writer"] = splitList(f[6]); r["reader"] = splitList(f[7])
        o["refs"]~append(r)
      end
      when kind == "say" then do
        s = .directory~new
        s["i"] = f[3]; s["uk"] = f[4]; s["writer"] = f[5]; s["reader"] = f[6]
        o["says"]~append(s)
      end
      when kind == "tone" then do
        o["tone"] = f[3]; o["swears"] = f[4]
      end
      when kind == "fail" then do
        o["fail"] = rest(f, 3)
        o["read"] = .json~false
      end
      when kind == "unread" then do
        u = .directory~new
        u["i"] = f[3]; u["how"] = f[4]; u["words"] = rest(f, 5)
        o["unread"]~append(u)
        o["read"] = .json~false
        do p over o["parts"]
          if p["i"] = f[3] then p["read"] = .json~false
        end
      end
      when kind == "end" then o["verdict"] = f[3]
      otherwise o["other"]~append(ln)
    end
  end
  value = .directory~new
  value["orders"] = orders
  verdicts = .directory~new
  do o over orders
    v = "NONE"
    if o~hasIndex("verdict") then v = o["verdict"]
    if verdicts~hasIndex(v) then verdicts[v] = verdicts[v] + 1
    else verdicts[v] = 1
  end
  value["verdicts"] = verdicts
  return value

/* ---- boston.lint ---------------------------------------------------- */
::method lint private
  use strict arg args
  lines = .BostonMcpBroker~lines(.BostonMcpBroker~arg(args, "source"), "source")
  if lines~isA(.WireUIResult) then return lines
  name = .BostonMcpBroker~arg(args, "name", "source.rex")
  ck = .RexxPitfallChecker~new
  found = .array~new
  do p over ck~check(lines)
    d = .directory~new
    d["rule"] = p~rule
    d["line"] = p~line
    d["column"] = p~column
    d["text"] = p~text
    if p~fixAt > 0 then d["fixed"] = ck~fix(lines, p)[p~line]
    found~append(d)
  end
  value = .directory~new
  value["pitfalls"] = found
  value["report"] = ck~report(name, lines)
  value["checker"] = "RexxPitfallChecker" .RexxPitfallChecker~module_version
  return .WireUIResult~success(value, "CHECKED")

/* ---- the compiled vocabulary and the scratch folders ----------------- */
::method vocab
  /* compiled once into <storeDir>/vocab; again when the sources change */
  expose storeDir pkg
  sep = .File~separator
  dir = storeDir"vocab"
  srcs = .array~of("concepts.src", "lexicon.src", "lexicon_uk.src", "rules.src", "wordnet"sep"concepts_wn.src", "wordnet"sep"lexicon_wn.src", "wordnet"sep"wn_map.words", "wordnet"sep"wn_ili.words")
  fp = ""
  do s over srcs
    if SysFileExists(pkg || s) then fp = fp s .SHA256~new(readAll(pkg || s))~digest~lower~left(16)
  end
  fp = fp~strip
  if SysFileExists(dir || sep"concepts.words") then if readAll(dir || sep"sources.fp")~strip == fp then return dir
  call SysMkDir dir
  call SysMkDir dir || sep"wordnet"
  do s over srcs
    if SysFileExists(pkg || s) then call writeText dir || sep || s, readAll(pkg || s)
  end
  call (pkg"compile.rex") dir "quiet"
  if \SysFileExists(dir || sep"concepts.words") then raise syntax 40.1 array("Boston Crab's vocabulary did not compile in" dir)
  call writeText dir || sep"sources.fp", fp
  return dir

::method scratch private
  expose storeDir seq
  use strict arg who
  sep = .File~separator
  seq = seq + 1
  d = storeDir || who || sep
  call SysMkDir d
  d = d || "call-" || date("S") || time("L")~changeStr(":", "")~changeStr(".", "") || "-" || seq || sep
  call SysMkDir d
  return d

/* a folder and any of its parents that are missing (SysMkDir makes one) */
::routine makePath
  use strict arg path
  sep = .File~separator
  p = path~strip("T", sep)
  if p == "" | SysIsFileDirectory(p) then return
  call makePath p~left(max(p~lastPos(sep) - 1, 0))
  call SysMkDir p

::routine writeLines
  use strict arg path, lines
  s = .Stream~new(path)~~open("write replace")
  do l over lines
    s~lineout(l)
  end
  s~close

::routine writeText
  use strict arg path, text
  call SysFileDelete path
  s = .Stream~new(path)~~open("write replace")
  s~charout(text)
  s~close

::routine readAll
  use strict arg path
  if \SysFileExists(path) then return ""
  s = .Stream~new(path)~~open("read")
  t = s~charin(1, s~chars)
  s~close
  return t

::routine removeTree
  /* the scratch folder only: everything under it, then the folder */
  use strict arg dir
  if dir == "" then return
  sep = .File~separator
  d = dir~strip("T", sep)
  call SysFileTree d || sep"*", "f.", "FOS"
  do i = 1 to f.0
    call SysFileDelete f.i
  end
  call SysFileTree d || sep"*", "g.", "DOS"
  do i = g.0 to 1 by -1
    call SysRmDir g.i
  end
  call SysRmDir d

::routine rest
  use strict arg f, from
  out = ""
  do i = from to f~items
    if i > from then out = out || "|"
    out = out || f[i]
  end
  return out

::routine splitList
  use strict arg s
  if s == .nil | s == "" | s == "-" then return .array~new
  return s~makeArray(";")

::requires "json.cls"
