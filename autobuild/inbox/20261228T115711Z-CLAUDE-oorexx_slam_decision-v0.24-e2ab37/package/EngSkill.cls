/* EngSkill.cls -- SLAM's engineering sector: physics, materials, electronics.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 2026-12-21.
 *
 * Tom's rule for this sector: do not judge whether an answer looks right.
 * Work out from the request which construction the library offers, build it,
 * run it, and choose the option the result agrees with.
 *
 *   EngReader      request text -> quantities (value, unit, words around them),
 *                  the ask clause, quantities the request says are missing,
 *                  and the significant figures asked for.
 *   EngLaws        the law catalogue (eng_laws.src).
 *   EngConstruct   a typed construction: one law plus a quantity bound to each
 *                  input. Built by the reader, or given from outside (a front end
 *                  may fill one in); either way it is validated before it runs.
 *   EngSkill       read -> construct -> validate -> run (Units and Maths) -> option.
 *
 * Outcomes: VALUE (computed), NOT_ENOUGH (the law needs a quantity the request
 * says is not supplied), and REFUSED (no law, more than one law, or an unbound
 * input). SLAM says hang on rather than guess.
 */
::requires "EngUnits.cls"
::requires "MathsBootstrap.cls"

/* ------------------------------------------------------------------ reader */
::class EngReader public
::constant module_lastChanged "2026-12-21"
::constant module_version "0.24"

::method read
  use strict arg text
  numeric digits 50
  t = text~space(1)
  /* join a unit like J/(mol K) into one token */
  do while t~pos("/(") > 0
    a = t~pos("/("); b = t~pos(")", a)
    if b = 0 then leave
    inner = t~substr(a + 2, b - a - 2)~space(1)~changestr(" ", "/")
    t = t~left(a - 1) || "/" || inner || t~substr(b + 1)
  end
  toks = .array~new
  do w over t~makeArray(" ")
    d = .directory~new
    d["open"] = (w~left(1) == "(")
    if d["open"] then w = w~substr(2)
    closeAfter = .false; endSentence = .false
    do while w~length > 0
      c = w~right(1)
      if pos(c, ",;)") > 0 then closeAfter = .true
      else if pos(c, ".?:") > 0 then endSentence = .true
      else leave
      w = w~left(w~length - 1)
    end
    d["w"] = w
    d["low"] = w~lower
    d["close"] = closeAfter | endSentence
    d["end"] = endSentence
    d["role"] = ""        /* NUM, UNIT, UNKNOWN */
    toks~append(d)
  end
  out = .directory~new
  out["tokens"] = toks
  out["mentions"] = .array~new
  out["sigfigs"] = 3
  out["words"] = .set~new
  do d over toks; out["words"]~put(d["low"]); end
  /* quantities */
  n = toks~items
  i = 0
  do while i < n
    i = i + 1
    w = toks[i]["w"]
    /* "from 20 C to 75 C": one temperature difference */
    if toks[i]["low"] == "from", i + 5 <= n then do
      d = self~tempDelta(toks, i)
      if d \== .nil then do
        out["mentions"]~append(d)
        do k = i + 1 to i + 5; toks[k]["role"] = "TEMP"; end
        i = i + 5
        iterate
      end
    end
    if w~caselessEquals("unknown") then do
      m = .directory~new
      m["value"] = "unknown"; m["unit"] = .nil; m["dim"] = ""; m["at"] = i; m["last"] = i
      m["text"] = "unknown"
      toks[i]["role"] = "UNKNOWN"
      out["mentions"]~append(m)
      iterate
    end
    if \datatype(w, "N") then iterate
    if i < n then if toks[i + 1]["low"] == "significant" then do
      out["sigfigs"] = w; toks[i]["role"] = "SIG"; iterate
    end
    m = .directory~new
    m["value"] = w + 0; m["at"] = i; m["last"] = i
    m["unit"] = .EngUnits~one; m["unitText"] = ""
    toks[i]["role"] = "NUM"
    if i < n, \toks[i]["close"] then do
      u = toks[i + 1]["w"]
      unitOk = \datatype(u, "N")
      if u == "1" then unitOk = toks[i + 1]["close"]
      if unitOk, .EngUnits~isUnit(u) then do
        m["unit"] = .EngUnits~parse(u); m["unitText"] = u; m["last"] = i + 1
        toks[i + 1]["role"] = "UNIT"
      end
    end
    m["dim"] = m["unit"]~dimension~canonical
    m["text"] = (w m["unitText"])~strip
    out["mentions"]~append(m)
  end
  /* the words around each quantity */
  do m over out["mentions"]
    lab = ""
    k = m["at"] - 1
    do while k >= 1
      d = toks[k]
      if d["role"] \== "" | d["low"] == "and" | d["close"] then leave
      lab = d["low"] lab
      if d["open"] then leave
      k = k - 1
    end
    k = m["last"]
    if \toks[k]["close"] then do k = m["last"] + 1 to n
      d = toks[k]
      if d["role"] \== "" | d["low"] == "and" | d["open"] then leave
      lab = lab d["low"]
      if d["close"] then leave
    end
    m["label"] = lab~space(1)
  end
  /* what is asked, and what the request says is missing */
  out["ask"] = ""
  out["missing"] = .array~new
  i = 1
  do while i <= n
    low = toks[i]["low"]
    isVerb = wordpos(low, "find calculate determine compute what") > 0
    if low == "work", i < n then if toks[i + 1]["low"] == "out" then do; isVerb = .true; i = i + 1; end
    if isVerb, out["ask"] == "" then do
      ask = ""
      do k = i + 1 to n
        d = toks[k]
        if d["role"] \== "" | wordpos(d["low"], "using assuming neglecting") > 0 then leave
        ask = ask d["low"]
        if d["close"] then leave
      end
      out["ask"] = ask~space(1)
    end
    if low == "the", i + 3 <= n then do
      /* "The X is not supplied." */
      do k = i + 1 to n - 2
        if toks[k]["low"] == "is", toks[k + 1]["low"] == "not", toks[k + 2]["low"] == "supplied" then do
          ph = ""
          do j = i + 1 to k - 1; ph = ph toks[j]["low"]; end
          out["missing"]~append(ph~space(1))
          leave
        end
        if toks[k]["end"] then leave
      end
    end
    i = i + 1
  end
  /* missing phrases go to the unknown quantities, in order; a phrase with
     no "unknown" in the text still stands for a quantity not supplied */
  j = 0
  do m over out["mentions"]~copy
    if m["value"] \== "unknown" then iterate
    j = j + 1
    m["missing"] = ""
    if j <= out["missing"]~items then m["missing"] = out["missing"][j]
  end
  do k = j + 1 to out["missing"]~items
    m = .directory~new
    m["value"] = "unknown"; m["unit"] = .nil; m["dim"] = ""; m["at"] = 0; m["last"] = 0
    m["label"] = ""; m["missing"] = out["missing"][k]
    m["text"] = "unknown (" || out["missing"][k] || ")"
    out["mentions"]~append(m)
  end
  return out

/* tokens at i: from N U to N U, U a temperature unit -> a difference mention */
::method tempDelta
  use strict arg toks, i
  numeric digits 50
  a = toks[i + 1]["w"]; ua = toks[i + 2]["w"]; b = toks[i + 4]["w"]; ub = toks[i + 5]["w"]
  if toks[i + 3]["low"] \== "to" | \datatype(a, "N") | \datatype(b, "N") then return .nil
  if ua \== ub then return .nil
  select
    when wordpos(ua, "C degC °C K") > 0 then u = .Units~deltaKelvin
    when wordpos(ua, "F degF °F") > 0 then u = .Units~deltaFahrenheit
    otherwise return .nil
  end
  m = .directory~new
  m["value"] = b - a; m["unit"] = u; m["unitText"] = u~symbol
  m["dim"] = u~dimension~canonical
  m["at"] = i + 1; m["last"] = i + 5
  m["text"] = "from" a ua "to" b ub
  return m

/* ------------------------------------------------------------------ laws */
::class EngLaw public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::attribute id get
::attribute askWords get
::attribute inputs get
::attribute formula get
::attribute resultUnit get
::attribute resultText get
::attribute outName get      /* variable solved for, when made from a relation */
::attribute sectors          /* sector names, space-separated */
::attribute relId get        /* relation it was made from, or "" */

::method init
  expose id askWords inputs formula resultUnit resultText outName relId
  use strict arg line, built = .nil
  numeric digits 50
  outName = ""; relId = ""
  if built \== .nil then do
    id = built["id"]; askWords = built["ask"]; inputs = built["inputs"]
    formula = built["formula"]; resultText = built["resultText"]
    resultUnit = .EngUnits~parse(resultText)
    outName = built["outName"]; relId = built["relId"]
    return
  end
  parts = .array~new
  rest = line
  do while rest~pos(" | ") > 0
    parse var rest p " | " rest
    parts~append(p~strip)
  end
  parts~append(rest~strip)
  if parts~items \= 5 then raise syntax 93.900 array("law line needs 5 fields:" line)
  id = parts[1]
  askWords = parts[2]
  inputs = .array~new
  do spec over parts[3]~makeArray(" ")
    parse var spec name "=" unitText ":" cues ":" flag
    inp = .directory~new
    inp["name"] = name
    inp["unitText"] = unitText
    inp["unit"] = .EngUnits~parse(unitText)
    inp["dim"] = inp["unit"]~dimension~canonical
    inp["cues"] = cues~changestr(",", " ")~lower
    inp["sym"] = (flag == "sym")
    inputs~append(inp)
  end
  formula = parts[4]
  resultText = parts[5]
  resultUnit = .EngUnits~parse(resultText)

/* does the ask clause (and the whole request) suit this law? */
::method suits
  expose askWords
  use strict arg ask, words
  do w over askWords~makeArray(" ")
    if w~left(1) == "-" then do
      if wordpos(w~substr(2), ask) > 0 then return .false
    end
    else if w~left(1) == "@" then do
      if \words~hasIndex(w~substr(2)) then return .false
    end
    else if wordpos(w, ask) = 0 then return .false
  end
  return .true

::method input
  expose inputs
  use strict arg name
  do inp over inputs
    if inp["name"] == name then return inp
  end
  return .nil

/* A relation y = k * x^p ... stored once; SLAM solves it for whichever
   variable has ask words, and makes one EngLaw per variable. */
::class EngRelation public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::attribute laws get

::method init
  expose laws
  use strict arg text
  numeric digits 50
  parse var text rid " | " varText " | " eq
  rid = rid~strip; eq = eq~strip
  vars = .array~new
  do spec over varText~space(1)~makeArray(" ")
    parse var spec name "=" unitText ":" cues ":" flag
    v = .directory~new
    v["name"] = name; v["unitText"] = unitText
    v["unit"] = .EngUnits~parse(unitText)
    v["dim"] = v["unit"]~dimension~canonical
    v["cues"] = cues~changestr(",", " ")~lower
    v["sym"] = .false
    v["ask"] = ""
    if flag~left(4) == "ask=" then v["ask"] = flag~substr(5)~changestr("+", " ")
    vars~append(v)
  end
  parse var eq lhs "=" rhs
  lhs = lhs~strip; rhs = rhs~space(0)
  /* right side: factors joined by * and / */
  k = 1; pow = .directory~new
  op = "*"; tok = ""
  do i = 1 to rhs~length + 1
    ch = rhs~substr(i, 1)
    if i > rhs~length | ch == "*" | ch == "/" then do
      if tok == "" then raise syntax 93.900 array("bad relation:" text)
      parse var tok base "^" e
      if e == "" then e = 1
      if op == "/" then e = -e
      if datatype(base, "N") then k = k * (base ** e)
      else do
        if pow~hasIndex(base) then pow[base] = pow[base] + e
        else pow[base] = e
      end
      tok = ""; op = ch
    end
    else tok = tok || ch
  end
  laws = .array~new
  do target over vars
    if target["ask"] == "" then iterate
    t = target["name"]
    if t == lhs then formula = rhs
    else do
      p = pow~at(t)
      if p == .nil then raise syntax 93.900 array("relation" rid "has no" t)
      num = k~string; den = ""
      do x over pow~allIndexes
        if x == t then iterate
        q = pow[x]
        if q > 0 then num = num || "*" || self~powStr(x, q)
        else den = den || "*" || self~powStr(x, -q)
      end
      other = "(" || num || ")"
      if den \== "" then other = "(" || num || "/(" || den~substr(2) || "))"
      if p > 0 then base = "(" || lhs || ")/" || other
      else base = other || "/(" || lhs || ")"
      select
        when abs(p) = 1 then formula = base
        when abs(p) = 2 then formula = "sqrt(" || base || ")"
        otherwise iterate
      end
    end
    inputs = .array~new
    do v over vars
      if v["name"] \== t then inputs~append(v)
    end
    b = .directory~new
    b["id"] = rid || "." || t; b["ask"] = target["ask"]; b["inputs"] = inputs
    b["formula"] = formula; b["resultText"] = target["unitText"]
    b["outName"] = t; b["relId"] = rid
    laws~append(.EngLaw~new("", b))
  end

::method powStr private
  use strict arg x, q
  if q = 1 then return x
  return x || "^" || q

::class EngLaws public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::attribute laws get
::method init
  expose laws
  use strict arg file
  laws = .array~new
  s = .stream~new(file)
  if s~open("read") \= "READY:" then raise syntax 93.900 array("cannot read law catalogue:" file)
  sec = ""
  do while s~lines > 0
    line = s~linein
    if line~strip~left(10) == "## sector " then do; sec = line~strip~substr(11)~space(1); iterate; end
    if line~strip == "" | line~strip~left(1) == "#" then iterate
    made = .array~new
    if line~strip~left(4) == "rel " then made = .EngRelation~new(line~strip~substr(5))~laws
    else made~append(.EngLaw~new(line))
    do law over made
      law~sectors = sec
      laws~append(law)
    end
  end
  s~close

::method named
  expose laws
  use strict arg id
  do l over laws
    if l~id == id then return l
  end
  return .nil

/* ------------------------------------------------------------------ construction */
::class EngConstruct public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::attribute law get
::attribute bind get        /* input name -> mention directory */
::attribute why get

::method init
  expose law bind why
  use strict arg law, bind, why = ""

::method missingInputs
  expose law bind
  out = .array~new
  do inp over law~inputs
    m = bind[inp["name"]]
    if m == .nil then out~append(inp["name"])
    else if m["value"] == "unknown" then out~append(inp["name"])
  end
  return out

/* readable form: law(name=value unit, ...) */
::method string
  expose law bind
  s = ""
  do inp over law~inputs
    m = bind[inp["name"]]
    v = "?"
    if m \== .nil then v = m["text"]
    s = s || "," inp["name"] || "=" || v
  end
  return law~id || "(" || s~substr(3) || ")"

/* ------------------------------------------------------------------ skill */
::class EngSkill public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::attribute laws get
::attribute reader get

::method init
  expose laws reader
  use strict arg lawFile
  laws = .EngLaws~new(lawFile)
  reader = .EngReader~new

/* request text -> Directory: status VALUE | NOT_ENOUGH | REFUSED, construct, quantity, why */
::method solve
  expose reader
  use strict arg text, sectors = ""
  numeric digits 50
  r = reader~read(text)
  cs = self~constructions(r, sectors)
  if cs~isA(.String) then return self~outcome("REFUSED", .nil, .nil, cs)
  outs = .array~new
  do c over cs; outs~append(self~run(c)); end
  return self~reconcile(outs)

/* A construction given from outside, e.g. filled in by a language-model front
   end: Directory {"law": law id, "inputs": Directory name -> "value unit"}.
   (JSON: {"law":"ohm.I","inputs":{"V":"230 V","R":"20 Ohm"}}.)
   SLAM checks the law exists, every input is given once with a unit of the
   right dimension, and nothing extra is given; then it runs it like its own.
   Value "unknown" stands for a quantity the request does not supply. */
::method fromSpec
  expose laws
  use strict arg spec
  numeric digits 50
  law = .nil
  if spec~hasIndex("law") then law = laws~named(spec["law"])
  if law == .nil then return self~outcome("REFUSED", .nil, .nil, "no law named" spec~at("law")~string)
  given = spec~at("inputs")
  if \given~isA(.MapCollection) then return self~outcome("REFUSED", .nil, .nil, "inputs must be an object")
  bind = .directory~new
  do name over given~allIndexes
    inp = law~input(name)
    if inp == .nil then return self~outcome("REFUSED", .nil, .nil, law~id "has no input" name)
    text = given[name]~string~space(1)
    m = .directory~new; m["label"] = ""; m["at"] = 0; m["last"] = 0; m["text"] = text
    if text~caselessEquals("unknown") then do
      m["value"] = "unknown"; m["unit"] = .nil; m["dim"] = ""
    end
    else do
      parse var text v u
      if \datatype(v, "N") then return self~outcome("REFUSED", .nil, .nil, name "is not a number:" text)
      if u == "" then u = "1"
      unit = self~unitOrNil(u~changestr(" ", "*"))
      if unit == .nil then return self~outcome("REFUSED", .nil, .nil, name "has an unknown unit:" u)
      m["value"] = v + 0; m["unit"] = unit; m["dim"] = unit~dimension~canonical
    end
    bind[name] = m
  end
  return self~run(.EngConstruct~new(law, bind))

/* is the law in one of the sectors? "" means every sector */
::method inSectors
  use strict arg law, sectors
  if sectors == "" then return .true
  do w over sectors~makeArray(" ")
    if wordpos(w, law~sectors) > 0 then return .true
  end
  return .false

/* one outcome from several constructions: values must agree */
::method reconcile
  use strict arg outs
  numeric digits 50
  vals = .array~new; ne = .nil
  do o over outs
    if o["status"] == "VALUE" then vals~append(o)
    else if o["status"] == "NOT_ENOUGH", ne == .nil then ne = o
  end
  if vals~items = 0 then do
    if ne \== .nil then return ne
    return outs[1]
  end
  first = vals[1]
  do o over vals
    q = o["quantity"]; q1 = first["quantity"]
    if q~dimension~canonical \== q1~dimension~canonical then
      return self~outcome("REFUSED", first["construct"], .nil, "constructions give different dimensions:" first["why"] "|" o["why"])
    a = q~canonicalValue; b = q1~canonicalValue
    if abs(a - b) > abs(b) * 1E-12 then
      return self~outcome("REFUSED", first["construct"], .nil, "constructions disagree:" first["why"] "|" o["why"])
  end
  if vals~items > 1 then first["why"] = first["why"] "| agreed by" vals~items "constructions"
  return first

/* read result -> Array of EngConstruct, or a String saying why none.
   Direct laws first; when none binds, two-step chains: an input of the
   asked law computed by another relation's law. */
::method constructions
  expose laws
  use strict arg r, sectors = ""
  found = .array~new
  tried = ""
  suiting = .array~new
  do law over laws~laws
    if \self~inSectors(law, sectors) then iterate
    if \law~suits(r["ask"], r["words"]) then iterate
    suiting~append(law)
    b = self~bindLaw(law, r)
    if b~isA(.String) then do
      tried = tried law~id || ":" b || ";"
      iterate
    end
    found~append(.EngConstruct~new(law, b))
  end
  if found~items > 0 then return found
  /* two steps */
  do law over suiting
    if law~outName == "" then iterate
    do inp over law~inputs
      do step over laws~laws
        if step~outName \== inp["name"] | step~relId == law~relId then iterate
        if \self~inSectors(step, sectors) then iterate
        if step~resultUnit~dimension~canonical \== inp["dim"] then iterate
        if step~input(law~outName) \== .nil then iterate     /* never feeds the asked quantity back in */
        bs = self~bindLaw(step, r)
        if bs~isA(.String) then iterate
        cs = .EngConstruct~new(step, bs)
        os = self~run(cs)
        if os["status"] \== "VALUE" then iterate
        m = .directory~new
        m["unit"] = step~resultUnit
        m["value"] = step~resultUnit~fromCanonical(os["quantity"]~canonicalValue)
        m["dim"] = inp["dim"]; m["label"] = ""; m["at"] = 0; m["last"] = 0
        m["text"] = "[" || cs~string || "]"
        given = .directory~new; given[inp["name"]] = m
        b = self~bindLaw(law, r, given)
        if b~isA(.String) then iterate
        found~append(.EngConstruct~new(law, b))
      end
    end
  end
  if found~items > 0 then return found
  if suiting~items = 0 then return "no law answers the ask clause '" || r["ask"] || "'"
  return "no law binds:" tried

/* law + read result -> Directory name -> mention, or a String saying why not */
::method bindLaw
  use strict arg law, r, given = (.directory~new)
  bind = .directory~new
  used = .identityTable~new
  do name over given~allIndexes; bind[name] = given[name]; end
  /* how many inputs share each dimension */
  same = .directory~new
  do inp over law~inputs
    cnt = same[inp["dim"]]
    if cnt == .nil then cnt = 0
    same[inp["dim"]] = cnt + 1
  end
  /* first pass: known quantities. An input that a stated-missing quantity
     fits by its cue words is left for the second pass. */
  claimed = .identityTable~new
  do inp over law~inputs
    if bind~hasIndex(inp["name"]) then iterate
    unk = .array~new
    do m over r["mentions"]
      if m["value"] == "unknown", \claimed~hasIndex(m) then unk~append(m)
    end
    unk = self~byCue(unk, inp["cues"], "missing")
    if unk~items > 0 then do; claimed[unk[1]] = 1; iterate; end
    cands = .array~new
    do m over r["mentions"]
      if used~hasIndex(m) | m["value"] == "unknown" then iterate
      if m["dim"] == inp["dim"] then cands~append(m)
    end
    if inp["sym"] then do
      if cands~items > 0 then do; bind[inp["name"]] = cands[1]; used[cands[1]] = 1; end
      iterate
    end
    if cands~items > 1 | same[inp["dim"]] > 1 then cands = self~byCue(cands, inp["cues"], "label")
    if cands~items = 1 then do; bind[inp["name"]] = cands[1]; used[cands[1]] = 1; end
    else if cands~items > 1 then return inp["name"] "matches" cands~items "quantities"
  end
  /* second pass: quantities the request says are not supplied */
  do inp over law~inputs
    if bind~hasIndex(inp["name"]) then iterate
    cands = .array~new
    do m over r["mentions"]
      if used~hasIndex(m) | m["value"] \== "unknown" then iterate
      cands~append(m)
    end
    cands = self~byCue(cands, inp["cues"], "missing")
    if cands~items = 1 then do; bind[inp["name"]] = cands[1]; used[cands[1]] = 1; end
    else return inp["name"] "is not given"
  end
  return bind

::method byCue
  use strict arg cands, cues, field
  out = .array~new
  do m over cands
    lab = m~at(field)
    if lab == .nil then iterate
    do c over cues~makeArray(" ")
      if wordpos(c, lab) > 0 then do; out~append(m); leave; end
    end
  end
  return out

/* validate and run a construction */
::method run
  use strict arg c
  numeric digits 50
  law = c~law
  miss = c~missingInputs
  if miss~items > 0 then do
    allUnknown = .true
    do name over miss
      if c~bind[name] == .nil then allUnknown = .false
    end
    if allUnknown then return self~outcome("NOT_ENOUGH", c, .nil, c~string "needs" miss~makeString("L", " ") "which the request does not supply")
    return self~outcome("REFUSED", c, .nil, c~string "has unbound inputs" miss~makeString("L", " "))
  end
  vars = .directory~new
  do inp over law~inputs
    m = c~bind[inp["name"]]
    if m["dim"] \== inp["dim"] then return self~outcome("REFUSED", c, .nil, inp["name"] "has dimension" m["dim"] "but the law needs" inp["dim"])
    vars[inp["name"]] = .Units~q(m["value"], m["unit"])
  end
  signal on syntax name failed
  q = .EngFormula~new(law~formula, vars)~value
  signal off syntax
  if q~dimension~canonical \== law~resultUnit~dimension~canonical then
    return self~outcome("REFUSED", c, q, "result dimension" q~dimension~canonical "is not" law~resultText)
  return self~outcome("VALUE", c, q, c~string "=" (q~canonicalValue~format(, , , 0)) law~resultText)
failed:
  co = condition("O")
  msg = "evaluation failed"
  if co~hasIndex("ADDITIONAL") then if co["ADDITIONAL"]~isA(.Array) then if co["ADDITIONAL"]~items > 0 then msg = msg || ":" co["ADDITIONAL"][1]
  return self~outcome("REFUSED", c, .nil, c~string msg)

::method outcome
  use strict arg status, c, q, why
  o = .directory~new
  o["status"] = status; o["construct"] = c; o["quantity"] = q; o["why"] = why
  return o

/* outcome + option texts -> Directory: pick (index or 0), code, why */
::method choose
  use strict arg o, options, sig = 3
  numeric digits 50
  res = .directory~new
  res["pick"] = 0; res["code"] = ""; res["why"] = o["why"]
  ne = 0
  do i = 1 to options~items
    if options[i]~caselessPos("not enough information") > 0 then ne = i
  end
  if o["status"] == "NOT_ENOUGH" then do
    if ne > 0 then do; res["pick"] = ne; return res; end
    res["code"] = "OUTSIDE"; res["why"] = o["why"] "| no option says so"; return res
  end
  if o["status"] \== "VALUE" then do; res["code"] = "OUTSIDE"; return res; end
  q = o["quantity"]
  hits = .array~new
  do i = 1 to options~items
    if i = ne then iterate
    parse value options[i]~strip with num unitText
    if \datatype(num, "N") then iterate
    if unitText~strip == "" then unitText = "1"
    u = self~unitOrNil(unitText~space(1)~changestr(" ", "*"))
    if u == .nil then iterate
    if u~dimension~canonical \== q~dimension~canonical then iterate
    v = u~fromCanonical(q~canonicalValue)
    if self~agrees(v, num, sig) then hits~append(i)
  end
  if hits~items = 1 then res["pick"] = hits[1]
  else do
    res["code"] = "OUTSIDE"
    if hits~items > 1 then res["code"] = "AMBIGUOUS"
    res["why"] = o["why"] "| options agreeing:" hits~items
  end
  return res

::method unitOrNil
  use strict arg text
  signal on syntax name no
  return .EngUnits~parse(text)
no:
  return .nil

/* is the option a rounding of the computed value to sig figures? */
::method agrees
  use strict arg v, opt, sig
  numeric digits 50
  if v = 0 then return opt = 0
  x = abs(v); e = 0
  do while x >= 10; x = x / 10; e = e + 1; end
  do while x < 1; x = x * 10; e = e - 1; end
  half = 0.5 * 10 ** (e - sig + 1)
  return abs(v - opt) <= half * 1.000001

/* ------------------------------------------------------------------ formula */
/* a small expression over quantities: + - * / ^n ( ) sqrt() numbers names */
::class EngFormula public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::method init
  expose toks pos vars
  use strict arg text, vars
  toks = .array~new
  t = text~space(0)
  i = 1
  do while i <= t~length
    c = t~substr(i, 1)
    if pos(c, "+-*/^()") > 0 then do; toks~append(c); i = i + 1; iterate; end
    j = i
    do while j <= t~length
      if pos(t~substr(j, 1), "+-*/^()") > 0 then leave
      j = j + 1
    end
    toks~append(t~substr(i, j - i)); i = j
  end
  pos = 1

::method value
  expose toks pos
  numeric digits 50
  q = self~sum
  if pos <= toks~items then raise syntax 93.900 array("formula has extra text at" toks[pos])
  return q

::method peek private
  expose toks pos
  if pos > toks~items then return ""
  return toks[pos]

::method take private
  expose toks pos
  t = toks[pos]; pos = pos + 1
  return t

::method sum private
  numeric digits 50
  q = self~product
  do forever
    op = self~peek
    if op \== "+" & op \== "-" then leave
    ignored = self~take
    r = self~product
    if op == "+" then q = q + r
    else q = q - r
  end
  return q

::method product private
  numeric digits 50
  q = self~power
  do forever
    op = self~peek
    if op \== "*" & op \== "/" then leave
    ignored = self~take
    r = self~power
    if op == "*" then q = q * r
    else q = q / r
  end
  return q

::method power private
  numeric digits 50
  q = self~atom
  if self~peek == "^" then do
    ignored = self~take
    n = self~take
    if \datatype(n, "W") | n < 1 then raise syntax 93.900 array("formula power must be a whole number above 0")
    base = q
    do n - 1; q = q * base; end
  end
  return q

::method atom private
  expose vars
  numeric digits 50
  t = self~take
  if t == "(" then do
    q = self~sum
    if self~take \== ")" then raise syntax 93.900 array("formula bracket not closed")
    return q
  end
  if t == "sqrt" then do
    if self~take \== "(" then raise syntax 93.900 array("sqrt needs a bracket")
    q = self~sum
    if self~take \== ")" then raise syntax 93.900 array("sqrt bracket not closed")
    return self~root(q)
  end
  if datatype(t, "N") then return .Units~q(t, .EngUnits~one)
  if vars~hasIndex(t) then return vars[t]
  raise syntax 93.900 array("formula names an unknown input:" t)

/* square root through Maths; every dimension exponent must be even */
::method root private
  use strict arg q
  numeric digits 50
  d = q~dimension
  e = .array~new
  do k = 1 to 7
    x = d~exponent(k)
    if x // 2 \= 0 then raise syntax 93.900 array("square root of an odd dimension" d~canonical)
    e~append(x % 2)
  end
  v = .Maths~sqrt(q~canonicalValue) + 0
  dim = .UnitDimension~new(e[1], e[2], e[3], e[4], e[5], e[6], e[7])
  return .UnitQuantity~fromCanonical(v, dim)
