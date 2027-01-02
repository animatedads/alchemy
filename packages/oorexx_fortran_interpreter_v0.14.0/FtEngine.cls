/* FtEngine.cls - Fortran interpreter core. Architecture: Tom Dyer.
   v0.1 code: Grok. v0.2-v0.4 fixes and additions: Muse
   (Muse Spark 1.3), 26 December 2026. Rule of the house: refuse
   by name, never silently wrong, never crash the host. A refusal
   is raised as a marked condition and answered by run() as
   outcome REFUSE with what naming the construct, so no nested
   loop, call or branch can swallow it. */
::class FtEngine public

::requires "FtDialect.cls"

::method init
  expose vars labels code lines stepBudget steps output input inputPos keepJournal stopAt journal writes dialect units unitConvert unitPos implicitNone implicitMap formats commonSlots commonValues aliases failWrite failRead failDiv failBounds failEOF dataSeen dataNames saveNames saveAllUnits saveValues types dims charLen params stmtFuncs externalNames valueNames specPhase unitStack rngState funcInfo subInfo kinds callDepth unitRecords unitForm debugFault pendingRefuse modulesInfo moduleOrder moduleStore procModule libraries libraryProcs useAssoc hostAssoc inModuleSpec currentPrivate currentPublic defaultPrivate externalMode externalJournal externalCount pendingExternal externalSource externalWrites inData fixedSource platform storageBlocks storageMap storageSnap equivSeq devices unitDevice clock frozenState resumeStep sourceText namelists blockDataPcs unitAccess unitRecl formatReversion storageOrder commonSeq unitOpen unitFile unitBlank
  vars = .directory~new
  dialect = .FtDialect~new
  units = .directory~new
  unitConvert = .directory~new
  unitPos = .directory~new
  implicitNone = .false
  implicitMap = .directory~new
  formats = .directory~new
  commonSlots = .directory~new
  commonValues = .directory~new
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
  inputPos = 1
  keepJournal = .false
  stopAt = 0
  journal = .array~new
  writes = .array~new
  dataSeen = .directory~new
  dataNames = .directory~new
  saveNames = .directory~new
  saveAllUnits = .directory~new
  saveValues = .directory~new
  types = .directory~new
  dims = .directory~new
  charLen = .directory~new
  params = .directory~new
  stmtFuncs = .directory~new
  externalNames = .directory~new
  valueNames = .directory~new
  specPhase = .true
  unitStack = .array~new
  rngState = 123456789
  funcInfo = .directory~new
  subInfo = .directory~new
  kinds = .directory~new
  callDepth = 0
  unitRecords = .directory~new
  unitForm = .directory~new
  unitAccess = .directory~new
  unitRecl = .directory~new
  debugFault = .false
  pendingRefuse = ""
  modulesInfo = .directory~new
  moduleOrder = .array~new
  moduleStore = .directory~new
  procModule = .directory~new
  libraries = .directory~new
  libraryProcs = .directory~new
  useAssoc = .directory~new
  hostAssoc = .directory~new
  inModuleSpec = 0
  inData = 0
  fixedSource = 0
  platform = .FtPlatform~named("aix-power-be")
  storageBlocks = .directory~new
  storageMap = .directory~new
  storageSnap = .directory~new
  storageOrder = .array~new
  commonSeq = 0
  unitOpen = .directory~new
  unitFile = .directory~new
  unitBlank = .directory~new
  equivSeq = 0
  devices = .directory~new
  unitDevice = .directory~new
  clock = .FtFixedClock~new(2026, 1, 1, 0, 0, 0, 0)
  frozenState = .nil
  resumeStep = 0
  sourceText = ""
  namelists = .directory~new
  blockDataPcs = .array~new
  currentPrivate = .directory~new
  currentPublic = .directory~new
  defaultPrivate = 0
  externalMode = 0
  externalJournal = .array~new
  externalCount = 0
  pendingExternal = .nil
  externalSource = ""
  externalWrites = .array~new

::attribute dialect
::attribute platform
::attribute clock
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
::attribute stepBudget
::attribute debugFault


::method run
  expose code lines vars labels steps output input inputPos stepBudget keepJournal stopAt journal dialect writes specPhase unitStack debugFault pendingRefuse sourceText blockDataPcs
  use arg source
  sourceText = source
  self~parse(source)
  steps = 0
  output = ""
  inputPos = 1
  journal = .array~new
  writes = .array~new
  specPhase = .true
  start = 1
  mainUnit = 1
  mainName = "MAIN"
  do i = 1 to code~items
    if code[i]["kind"] = "PROGRAM" then do
      start = i + 1
      mainUnit = code[i]["unit"]
      mainName = code[i]["name"]
      leave
    end
  end
  unitStack = .array~of(mainUnit":"mainName)
  do i = 1 to code~items
    if code[i]["kind"] = "REFUSESTMT" & -
       code[i]["what"]~abbrev("BLOCK_") then do
      r = .directory~new
      r["outcome"] = "REFUSE"
      r["what"] = code[i]["what"]
      r["output"] = output
      r["steps"] = steps
      r["vars"] = vars
      return r
    end
  end
  pendingRefuse = ""
  if \debugFault then signal on syntax name engineFault
  self~initModules
  do bdPc over blockDataPcs
    unitStack~append(code[bdPc]["unit"]":BLOCKDATA")
    self~execute(bdPc + 1, code~items)
    unitStack~remove(unitStack~items)
  end
  res = self~execute(start, code~items)
  if \debugFault then signal off syntax
  if res["outcome"] = "FALL" then res["outcome"] = "RETURN"
  if res["outcome"] = "CYCLE" | res["outcome"] = "EXIT" then do
    res["outcome"] = "REFUSE"
    res["what"] = res["outcome"]"_OUTSIDE_LOOP"
  end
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
  if pendingRefuse \= "" then do
    r["what"] = pendingRefuse
    if r["what"] = "STOPPED" then do
      r["outcome"] = "STOPPED"
      r["what"] = "stopAt"
    end
  end
  else do
    r["what"] = "ENGINE_FAULT" condition("D")
    if debugFault then -
      .error~lineout("ENGINE_FAULT" condition("C") condition("D") condition("I"))
  end
  r["output"] = output
  r["steps"] = steps
  r["vars"] = vars
  return r

::method runUntilExternal
  /* Run until the next CALL/function reference the engine
     cannot resolve itself (external machine code, Claude
     point 8). Stops with outcome EXTERNAL_CALL and an
     "external" directory: name, kind, args (descriptors
     with text/type/value and, for COMMON/EQUIVALENCE
     entities, block/offset/length in the storage image).
     resumeExternal(values, result) supplies argument
     copy-back values (nil = leave) and a function result,
     then continues. Continuation replays deterministically
     from the source with answers journalled, like freeze;
     host side effects outside the engine repeat. */
  expose externalMode externalJournal externalCount pendingExternal externalSource externalWrites
  use arg source
  externalMode = 1
  externalJournal = .array~new
  externalCount = 0
  pendingExternal = .nil
  externalWrites = .array~new
  externalSource = source
  r = self~run(source)
  if pendingExternal \= .nil then do
    r["outcome"] = "EXTERNAL_CALL"
    r["what"] = pendingExternal["name"]
    r["external"] = pendingExternal
  end
  return r

::method resumeExternal
  expose externalMode externalJournal externalCount pendingExternal externalSource externalWrites
  use arg values, resVal
  if arg(1, "O") then values = .array~new
  if arg(2, "O") then resVal = .nil
  if pendingExternal = .nil then -
    raise user EXTERNAL_NOT_HERE additional ("no external call pending")
  entry = .directory~new
  entry["values"] = values
  entry["result"] = resVal
  entry["writes"] = externalWrites
  externalJournal~append(entry)
  externalCount = 0
  pendingExternal = .nil
  externalWrites = .array~new
  r = self~run(externalSource)
  if pendingExternal \= .nil then do
    r["outcome"] = "EXTERNAL_CALL"
    r["what"] = pendingExternal["name"]
    r["external"] = pendingExternal
  end
  return r

::method addressOf
  /* Byte address of a COMMON/EQUIVALENCE entity in the
     storage image: block, offset, length, type. Locals
     and dummies are value-modelled and refuse by name. */
  expose storageMap unitStack
  use arg name
  name = name~translate
  curUnit = ""
  if unitStack~items > 0 then do
    top = unitStack[unitStack~items]
    parse var top curUnit ":" .
  end
  desc = .nil
  if storageMap~hasIndex(curUnit":"name) then -
    desc = storageMap[curUnit":"name]
  else do key over storageMap~allIndexes
    if storageMap[key]["name"] = name then desc = storageMap[key]
  end
  if desc = .nil then -
    raise user ADDRESS_NOT_HERE additional (name)
  out = .directory~new
  out["name"] = name
  out["block"] = desc["block"]
  out["offset"] = desc["offset"]
  out["length"] = desc["elem"] * desc["count"]
  out["type"] = desc["type"]
  return out

::method storageImage
  expose storageBlocks
  use arg block
  if \storageBlocks~hasIndex(block) then -
    raise user ADDRESS_NOT_HERE additional (block)
  return storageBlocks[block]

::method writeStorage
  /* Host/machine-code write into the storage image. While
     stopped at an external call the write is journalled
     and reapplied on replay at the same call. */
  expose pendingExternal externalWrites
  use arg block, offset, bytes
  self~spliceBytes(block, offset, bytes)
  if pendingExternal \= .nil then do
    w = .directory~new
    w["block"] = block; w["offset"] = offset; w["bytes"] = bytes
    externalWrites~append(w)
  end
  self~syncStorage
  return

::method externalStop private
  expose externalJournal externalCount pendingExternal vars dims storageMap unitStack
  use arg name, kind, argsText
  externalCount = externalCount + 1
  args = self~evalArgs(argsText)
  if externalCount <= externalJournal~items then do
    entry = externalJournal[externalCount]
    do w over entry["writes"]
      self~spliceBytes(w["block"], w["offset"], w["bytes"])
    end
    self~syncStorage
    values = entry["values"]
    do j = 1 to min(values~items, args["texts"]~items)
      if values[j] \= .nil then -
        self~storeTarget(args["texts"][j], values[j])
    end
    return entry["result"]
  end
  curUnit = ""
  if unitStack~items > 0 then do
    top = unitStack[unitStack~items]
    parse var top curUnit ":" .
  end
  descriptors = .array~new
  do j = 1 to args["texts"]~items
    text = args["texts"][j]
    d = .directory~new
    d["text"] = text
    if args["arrays"][j] \= .nil then d["value"] = args["arrays"][j]
    else d["value"] = args["vals"][j]
    d["block"] = .nil; d["offset"] = .nil; d["length"] = .nil
    base = text
    elemOff = 0
    if text~pos("(") > 0 then do
      parse var text base "(" elemArg ")"
      base = base~strip
      if dims~hasIndex(base) & self~findOp(elemArg, ":") = 0 then do
        idxVals = .array~new
        do pp over self~splitList(elemArg)
          idxVals~append(self~eval(pp~strip))
        end
        elemOff = self~flatIndex(base, idxVals) - 1
      end
    end
    d["type"] = self~typeOfName(base)
    if storageMap~hasIndex(curUnit":"base) then do
      desc = storageMap[curUnit":"base]
      d["block"] = desc["block"]
      d["offset"] = desc["offset"] + elemOff * desc["elem"]
      if text~pos("(") > 0 then d["length"] = desc["elem"]
      else d["length"] = desc["elem"] * desc["count"]
    end
    descriptors~append(d)
  end
  pendingExternal = .directory~new
  pendingExternal["name"] = name
  pendingExternal["kind"] = kind
  pendingExternal["args"] = descriptors
  self~refuse("EXTERNAL_CALL")

::method registerLibrary
  /* Host act: make an external library available to USE.
     Nothing is reachable that was not registered here. */
  expose libraries
  use arg lib
  if libraries~hasIndex(lib~name) then -
    raise syntax 98.915 additional ("library already registered:" lib~name)
  libraries[lib~name] = lib
  return self

::method refuse private
  expose pendingRefuse
  use arg what
  /* ooRexx user conditions do not propagate across method calls;
     a marked syntax condition does, and run() translates it back */
  pendingRefuse = what
  raise syntax 99.901 additional (what)

::method tick private
  expose steps stepBudget stopAt resumeStep
  steps = steps + 1
  if resumeStep > 0 & steps = resumeStep then do
    resumeStep = 0
    self~injectFrozen
  end
  if steps > stepBudget then self~refuse("STEP_BUDGET")
  if stopAt > 0 & steps >= stopAt then do
    r = .directory~new; r["outcome"] = "STOPPED"; r["what"] = "stopAt"
    return r
  end
  return .nil

::method resolve private
  expose aliases
  use arg name
  seen = 0
  do while aliases~hasIndex(name) & seen < 20
    name = aliases[name]
    seen = seen + 1
  end
  return name

::method copyDir private
  use arg d
  out = .directory~new
  do k over d~allIndexes
    out[k] = d[k]
  end
  return out

::method copyVars private
  use arg d
  out = .directory~new
  do k over d~allIndexes
    v = d[k]
    if v~isA(.array) then do
      a = .array~new
      do i over v~allIndexes
        a[i] = v[i]
      end
      out[k] = a
    end
    else out[k] = v
  end
  return out

::method implicitType private
  expose implicitMap
  use arg name
  c = name~left(1)
  if implicitMap~hasIndex(c) then return implicitMap[c]
  if c >= "I" & c <= "N" then return "INTEGER"
  return "REAL"

::method typeOfName private
  expose types implicitNone
  use arg name
  if types~hasIndex(name) then return types[name]
  if implicitNone then return ""
  return self~implicitType(name)

::method defaultValue private
  expose charLen
  use arg type, name = ""
  select
    when type = "INTEGER" then return 0
    when type = "LOGICAL" then return 0
    when type = "COMPLEX" then return .FtComplex~new(0, 0)
    when type = "CHARACTER" then do
      n = 1
      if name \= "" & charLen~hasIndex(name) then n = charLen[name]
      if n < 0 then n = 1
      return copies(" ", n)
    end
    otherwise return 0
  end

::method convert private
  expose charLen kinds inData
  numeric digits 18
  use arg val, type, name = ""
  if val~isA(.array) then self~refuse("ARRAY_TO_SCALAR")
  select
    when type = "COMPLEX" then return self~toComplex(val)
    when type = "INTEGER" then do
      if self~isComplex(val) then val = val~re
      /* F77 DATA: a character constant in a numeric variable is
         its bit pattern; modelled as the characters themselves
         until the platform object gives it bytes */
      if \datatype(val, "N") & inData then -
        return self~bytesInt(self~charBytes(left(val, 4)))
      if \datatype(val, "N") then self~refuse("TYPE_MISMATCH:INTEGER:"name)
      v = trunc(val)
      hi = 2147483647
      lo = -2147483648
      if name \= "" & kinds~hasIndex(name) then do
        select
          when kinds[name] = 1 then do; hi = 127; lo = -128; end
          when kinds[name] = 2 then do; hi = 32767; lo = -32768; end
          when kinds[name] = 8 then do
            hi = 9223372036854775807; lo = -9223372036854775808
          end
          otherwise nop
        end
      end
      if v > hi | v < lo then self~refuse("INTEGER_OVERFLOW")
      return v
    end
    when type = "REAL" | type = "DOUBLE" then do
      if self~isComplex(val) then val = val~re
      if \datatype(val, "N") & inData then do
        if type = "DOUBLE" then -
          return self~unpackFloat(self~charBytes(left(val, 8)))
        return self~unpackFloat(self~charBytes(left(val, 4)))
      end
      if \datatype(val, "N") then self~refuse("TYPE_MISMATCH:REAL:"name)
      return val + 0
    end
    when type = "LOGICAL" then do
      if self~isComplex(val) then self~refuse("TYPE_MISMATCH:LOGICAL")
      if val = ".TRUE." | val = "T" then return 1
      if val = ".FALSE." | val = "F" then return 0
      if datatype(val, "N") then return (val \= 0)
      self~refuse("TYPE_MISMATCH:LOGICAL")
    end
    when type = "CHARACTER" then do
      if self~isComplex(val) then self~refuse("TYPE_MISMATCH:CHARACTER")
      n = -1
      if name \= "" & charLen~hasIndex(name) then n = charLen[name]
      if n >= 0 then return left(val, n)
      return val
    end
    otherwise return val
  end

::method checkInt private
  numeric digits 18
  use arg v
  if v > 2147483647 | v < -2147483648 then self~refuse("INTEGER_OVERFLOW")
  return v

::method isComplex private
  use arg v
  return v~isA(.FtComplex)

::method toComplex private
  /* numeric or complex in, FtComplex out; anything else refuses */
  use arg v
  if v~isA(.FtComplex) then return v
  if datatype(v, "N") then return .FtComplex~new(v + 0, 0)
  self~refuse("TYPE_MISMATCH:COMPLEX")

::method complexArith private
  /* + - * / ** on complex-or-numeric operands, Fortran rules */
  expose failDiv
  numeric digits 18
  use arg op, a, b
  x = self~toComplex(a)
  y = self~toComplex(b)
  select
    when op = "+" then return .FtComplex~new(x~re + y~re, x~im + y~im)
    when op = "-" then return .FtComplex~new(x~re - y~re, x~im - y~im)
    when op = "*" then return .FtComplex~new( -
      x~re * y~re - x~im * y~im, x~re * y~im + x~im * y~re)
    when op = "/" then do
      if failDiv then self~refuse("DIV_ZERO")
      den = y~re * y~re + y~im * y~im
      if den = 0 then self~refuse("DIV_ZERO")
      return .FtComplex~new( -
        (x~re * y~re + x~im * y~im) / den, -
        (x~im * y~re - x~re * y~im) / den)
    end
    when op = "**" then do
      if \self~isComplex(b) & datatype(b, "W") then do
        /* integer power by repeated multiplication */
        if b = 0 then return .FtComplex~new(1, 0)
        acc = .FtComplex~new(1, 0)
        base = x
        e = abs(b)
        do while e > 0
          if e // 2 = 1 then acc = self~complexArith("*", acc, base)
          e = e % 2
          if e > 0 then base = self~complexArith("*", base, base)
        end
        if b < 0 then return self~complexArith("/", .FtComplex~new(1, 0), acc)
        return acc
      end
      if x~re = 0 & x~im = 0 then do
        if y~re = 0 & y~im = 0 then return .FtComplex~new(1, 0)
        self~refuse("POW_DOMAIN:COMPLEX")
      end
      return self~complexExp(self~complexArith("*", y, self~complexLog(x)))
    end
    otherwise self~refuse("COMPLEX_OP_NOT_HERE:"op)
  end

::method complexAbs private
  numeric digits 18
  use arg z
  return self~sqrtReal(z~re * z~re + z~im * z~im)

::method sqrtReal private
  numeric digits 18
  use arg v
  if v < 0 then self~refuse("SQRT_DOMAIN")
  if v = 0 then return 0
  x = self~expReal(0.5 * self~logReal(v))
  do 3
    x = (x + v / x) / 2
  end
  return x

::method complexExp private
  numeric digits 18
  use arg z
  e = self~expReal(z~re)
  return .FtComplex~new(e * self~cosReal(z~im), e * self~sinReal(z~im))

::method complexLog private
  numeric digits 18
  use arg z
  if z~re = 0 & z~im = 0 then self~refuse("LOG_DOMAIN:COMPLEX")
  return .FtComplex~new( -
    self~logReal(self~complexAbs(z)), self~atan2Real(z~im, z~re))

::method atan2Real private
  numeric digits 18
  use arg y, x
  if x > 0 then return self~atanReal(y / x)
  if x < 0 then do
    if y >= 0 then return self~atanReal(y / x) + 3.141592653589793
    return self~atanReal(y / x) - 3.141592653589793
  end
  if y > 0 then return 1.5707963267948966
  if y < 0 then return -1.5707963267948966
  self~refuse("ATAN2_DOMAIN")


::method parse private
  expose code lines labels formats funcInfo subInfo modulesInfo moduleOrder procModule fixedSource blockDataPcs
  use arg source
  code = .array~new
  lines = .array~new
  labels = .directory~new
  formats = .directory~new
  funcInfo = .directory~new
  subInfo = .directory~new
  modulesInfo = .directory~new
  moduleOrder = .array~new
  procModule = .directory~new
  raw = source~makeArray
  /* sequence-numbered fixed-form cards: columns 73-80 are not
     source, and must not end up inside continued statements.
     Their presence also settles the source form: in fixed form
     C/D/star in column 1 is a comment card, full stop. */
  fixedSource = 0
  do i = 1 to raw~items
    if raw[i]~length > 72 & raw[i]~substr(73)~verify(" 0123456789") = 0 & -
       raw[i]~substr(73)~strip \= "" then do
      raw[i] = raw[i]~substr(1, 72)
      fixedSource = 1
    end
    if raw[i]~length >= 7 & raw[i]~substr(1,5)~verify(" 0123456789") = 0 & -
       raw[i]~substr(6,1) \= " " & raw[i]~substr(6,1) \= "0" then -
      fixedSource = 1
  end
  logical = .array~new
  pending = 0
  do line over raw
    lines~append(line)
    if pending > 0 then do
      cont = line~strip("Leading")
      if cont~left(1) = "&" then cont = cont~substr(2)
      logical[pending] = logical[pending] || cont
      if self~endsWithAmp(logical[pending]) then -
        logical[pending] = logical[pending]~substr(1, logical[pending]~length - 1)
      else pending = 0
      iterate
    end
    /* fixed-form continuation: cols 1-5 blank/digits, col 6 marked */
    if logical~items > 0 & line~length >= 7 then do
      head = line~substr(1,5)
      col6 = line~substr(6,1)
      if head~verify(" 0123456789") = 0 & col6 \= " " & col6 \= "0" then do
        prev = logical[logical~items]
        if prev~length < 6 then prev = left(prev, 6)
        logical[logical~items] = prev || line~substr(7, 66)
        iterate
      end
    end
    logical~append(line)
    if self~endsWithAmp(line) then do
      pending = logical~items
      logical[pending] = line~substr(1, line~length - 1)
    end
  end
  unit = 0
  curModule = ""
  curUnitKind = ""
  curUnitName = ""
  blockDataPcs = .array~new
  do line over logical
    stmt = self~normalize(line)
    if stmt = "" then iterate
    parts = self~splitSemis(stmt)
    do p over parts
      p = p~strip
      if p = "" then iterate
      parsed = self~parseStmt(p)
      if wordpos(parsed["kind"], "PROGRAM SUBROUTINE FUNCTION MODULE BLOCKDATA") > 0 then do
        unit = unit + 1
        curUnitKind = parsed["kind"]
        curUnitName = parsed["name"]
      end
      if parsed["kind"] = "PROGRAM" then curModule = ""
      if parsed["kind"] = "MODULE" then curModule = parsed["name"]
      if parsed["kind"] = "ENDUNIT" & parsed["text"]~abbrev("END MODULE") then -
        curModule = ""
      if unit = 0 then unit = 1
      parsed["unit"] = unit
      code~append(parsed)
      if parsed["label"] \= "" then -
        labels[unit":"parsed["label"]] = code~items
      if parsed["kind"] = "FORMAT" & parsed["label"] \= "" then do
        t = parsed["text"]
        parse var t "FORMAT" body
        formats[unit":"parsed["label"]] = body~strip
      end
      if parsed["kind"] = "MODULE" then do
        if modulesInfo~hasIndex(parsed["name"]) then -
          parsed["kind"] = "REFUSESTMT"
        info = .directory~new
        info["pc"] = code~items
        info["unit"] = unit
        modulesInfo[parsed["name"]] = info
        moduleOrder~append(parsed["name"])
      end
      if parsed["kind"] = "FUNCTION" then do
        if curModule \= "" then procModule[parsed["name"]] = curModule
        info = .directory~new
        info["pc"] = code~items
        info["unit"] = unit
        info["type"] = parsed["ftype"]
        info["result"] = parsed["result"]
        info["dummies"] = parsed["dummies"]
        info["procName"] = parsed["name"]
        funcInfo[parsed["name"]] = info
      end
      if parsed["kind"] = "SUBROUTINE" then do
        if curModule \= "" then procModule[parsed["name"]] = curModule
        info = .directory~new
        info["pc"] = code~items
        info["unit"] = unit
        info["dummies"] = parsed["dummies"]
        info["procName"] = parsed["name"]
        subInfo[parsed["name"]] = info
      end
      if parsed["kind"] = "BLOCKDATA" then -
        blockDataPcs~append(code~items)
      if parsed["kind"] = "ENTRY" then do
        /* alternate entry: same unit, locals and statics as
           the host procedure; its own dummies and result */
        info = .directory~new
        info["pc"] = code~items
        info["unit"] = unit
        info["dummies"] = parsed["dummies"]
        info["procName"] = curUnitName
        if curUnitKind = "FUNCTION" then -
          info["hostPc"] = funcInfo[curUnitName]["pc"]
        else info["hostPc"] = subInfo[curUnitName]["pc"]
        if curUnitKind = "FUNCTION" then do
          info["type"] = funcInfo[curUnitName]["type"]
          info["result"] = parsed["name"]
          funcInfo[parsed["name"]] = info
        end
        else subInfo[parsed["name"]] = info
      end
    end
  end

::method endsWithAmp private
  use arg line
  t = line~strip("Trailing")
  if t~right(1) \= "&" then return .false
  /* an ampersand inside a character literal is not a continuation */
  inq = 0
  q = ""
  i = 1
  do while i < length(t)
    c = substr(t, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do; inq = 1; q = c; end
    else if inq = 1 & c = q then do
      if substr(t, i+1, 1) = q then i = i + 1
      else inq = 0
    end
    i = i + 1
  end
  return inq = 0

::method upperOutside private
  use arg text
  out = ""
  inq = 0
  q = ""
  i = 1
  do while i <= length(text)
    c = substr(text, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do
      inq = 1; q = c; out = out || c
    end
    else if inq = 1 & c = q then do
      out = out || c
      if substr(text, i+1, 1) = q then do
        out = out || q
        i = i + 1
      end
      else inq = 0
    end
    else if inq = 1 then out = out || c
    else out = out || c~translate
    i = i + 1
  end
  return out

::method splitSemis private
  use arg text
  out = .array~new
  inq = 0
  q = ""
  cur = ""
  i = 1
  do while i <= length(text)
    c = substr(text, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do
      inq = 1; q = c; cur = cur || c
    end
    else if inq = 1 & c = q then do
      cur = cur || c
      if substr(text, i+1, 1) = q then do
        cur = cur || q
        i = i + 1
      end
      else inq = 0
    end
    else if inq = 0 & c = ";" then do
      out~append(cur)
      cur = ""
    end
    else cur = cur || c
    i = i + 1
  end
  out~append(cur)
  return out


::method normalize private
  expose fixedSource
  use arg line
  /* fixed-form comment: C, star or D (debug) in column 1.
     Only an assignment to a variable named C or D is code:
     "C = 5" or "C(I) = 5"; every other such line is a comment,
     whatever = or ( it contains (FCVS comment banners do). */
  if line~length >= 1 then do
    c1 = line~substr(1,1)
    if c1 = "!" then return ""
    if fixedSource & wordpos(c1~translate, "C * D") > 0 then return ""
    /* a sequence-numbered card (digits in columns 73-80) is
       fixed form beyond doubt: C/D/star in column 1 is a
       comment card, CX010 control cards included */
    if line~length > 72 & wordpos(c1~translate, "C * D") > 0 & -
       line~substr(73)~verify(" 0123456789") = 0 & -
       line~substr(73)~strip \= "" then return ""
    if wordpos(c1~translate, "C * D") > 0 & -
       (line~length = 1 | line~substr(2,1) = " ") then do
      rest = line~substr(2)~strip
      if rest~left(1) \= "=" then return ""
    end
    /* CX010 control cards: C in column 1, text hard against it.
       Code only if it is an assignment to a short name. */
    if wordpos(c1~translate, "C D") > 0 & line~length > 1 & -
       line~substr(2,1) \= " " then do
      sq = self~squeezeSpaces(self~upperOutside(line))
      if sq~abbrev("CALL") | sq~abbrev("COMMON") | sq~abbrev("CONTINUE") | -
         sq~abbrev("COMPLEX") | sq~abbrev("CHARACTER") | sq~abbrev("CLOSE") | -
         sq~abbrev("CYCLE") | sq~abbrev("CASE") | sq~abbrev("DATA") | -
         sq~abbrev("DIMENSION") | sq~abbrev("DO") | sq~abbrev("DOUBLE") | -
         sq~abbrev("DEALLOCATE") | sq~abbrev("CONTAINS") then nop
      else do
      eq = sq~pos("=")
      if eq = 0 then return ""
      left = sq~substr(1, eq - 1)
      if left~length > 40 | -
         left~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_(),") \= 0 then -
        return ""
      end
    end
  end
  /* strip free-form comment outside character literals */
  inq = 0
  q = ""
  i = 1
  do while i <= length(line)
    c = substr(line, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do; inq = 1; q = c; end
    else if inq = 1 & c = q then do
      if substr(line, i+1, 1) = q then i = i + 1
      else inq = 0
    end
    else if inq = 0 & c = "!" then do
      line = line~substr(1, i - 1)
      leave
    end
    i = i + 1
  end
  /* fixed-form only if the line starts with a blank or a digit label */
  if line~length >= 7 then do
    c1 = line~substr(1,1)
    col6 = line~substr(6,1)
    if line~substr(1,5)~verify(" 0123456789") = 0 & -
       (col6 = " " | col6~datatype("W")) then do
      label = line~substr(1,5)~strip
      stmt = line~substr(7)
      /* a joined continuation line is longer than one card:
         only a single physical card truncates at column 72 */
      if stmt~length > 66 & line~length <= 80 then -
        stmt = stmt~substr(1,66)
      stmt = self~upperOutside(stmt~strip)
      /* F77 fixed form: blanks are insignificant outside
         character literals (DIM EN SION, DATA /3 2 7 6 7/).
         Keep blanks where they carry meaning or F90 syntax:
         FORMAT text, Hollerith constants, USE/MODULE/END x. */
      w1 = stmt~word(1)
      p1 = w1~pos("(")
      if p1 > 0 then w1 = w1~substr(1, p1 - 1)
      if wordpos(w1, "FORMAT USE MODULE CONTAINS END PRIVATE PUBLIC") = 0 & -
         \self~hasHollerith(stmt) then -
        stmt = self~squeezeSpaces(stmt)
      if label \= "" then return label ":" stmt
      return stmt
    end
  end
  return self~upperOutside(line~strip)

::method hasHollerith private
  use arg text
  inq = 0
  q = ""
  i = 1
  do while i < length(text)
    c = substr(text, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do; inq = 1; q = c; end
    else if inq = 1 & c = q then inq = 0
    else if inq = 0 & c~datatype("W") then do
      j = i
      do while j <= length(text) & substr(text, j, 1)~datatype("W")
        j = j + 1
      end
      if substr(text, j, 1) = "H" then return .true
      i = j - 1
    end
    i = i + 1
  end
  return .false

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
  colonPos = stmt~pos(":")
  if colonPos > 1 & colonPos < 10 & -
     stmt~substr(1, max(0, colonPos - 1))~strip~datatype("W") then do
    parse var stmt label ":" stmt
    label = label~strip
    stmt = stmt~strip
  end
  else if stmt~left(1)~datatype("W") then do
    /* label may be squeezed against the statement: 1102CONTINUE */
    j = 1
    do while j <= stmt~length & stmt~substr(j,1)~datatype("W")
      j = j + 1
    end
    label = stmt~substr(1, j - 1)
    stmt = stmt~substr(j)~strip
  end
  upper = stmt
  squeezed = self~squeezeSpaces(stmt)
  kind = "EXEC"
  what = ""
  name = ""
  ftype = ""
  resultName = ""
  dummies = ""
  /* a name immediately followed by = is an assignment, not a keyword */
  assignLike = 0
  eq = self~findOp(stmt, "=")
  if eq > 0 then do
    left = stmt~substr(1, eq - 1)~strip
    if left~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 then -
      assignLike = 1
  end
  select
    when upper~abbrev("END IF") | squeezed = "ENDIF" then kind = "ENDIF"
    when upper~abbrev("END DO") | squeezed = "ENDDO" then kind = "ENDDO"
    when upper~abbrev("END SELECT") | squeezed = "ENDSELECT" then kind = "ENDSELECT"
    when upper~abbrev("END PROGRAM") | upper~abbrev("END SUBROUTINE") | -
         upper~abbrev("END FUNCTION") | upper~abbrev("END MODULE") | -
         upper~abbrev("END BLOCK DATA") | squeezed = "ENDBLOCKDATA" then -
      kind = "ENDUNIT"
    when upper = "END" then kind = "END"
    when upper~abbrev("END ") then do
      kind = "REFUSESTMT"
      what = "END_"upper~word(2)"_NOT_HERE"
    end
    when upper~abbrev("PROGRAM") & \assignLike then do
      kind = "PROGRAM"
      name = upper~word(2)
      if name = "" then name = "MAIN"
    end
    when self~unitHeader(upper, "SUBROUTINE") \= "" then do
      kind = "SUBROUTINE"
      parse var upper . "SUBROUTINE" rest
      rest = rest~strip
      if rest~pos("(") > 0 then do
        name = rest~substr(1, rest~pos("(") - 1)~strip
        dummies = rest~substr(rest~pos("(") + 1)
        if dummies~pos(")") > 0 then -
          dummies = dummies~substr(1, dummies~pos(")") - 1)
      end
      else name = rest~word(1)
    end
    when self~unitHeader(upper, "FUNCTION") \= "" then do
      kind = "FUNCTION"
      ftype = self~unitHeader(upper, "FUNCTION")
      parse var upper . "FUNCTION" rest
      rest = rest~strip
      if rest~pos("(") > 0 then do
        name = rest~substr(1, rest~pos("(") - 1)~strip
        tail = rest~substr(rest~pos("(") + 1)
        close = self~matchingParen(rest, rest~pos("("))
        dummies = rest~substr(rest~pos("(") + 1, close - rest~pos("(") - 1)
        tail = rest~substr(close + 1)~strip
        if tail~abbrev("RESULT") then do
          parse var tail "RESULT" "(" resultName ")"
          resultName = resultName~strip
        end
      end
      else name = rest~word(1)
      if resultName = "" then resultName = name
    end
    when (upper~abbrev("BLOCK DATA") | squeezed~abbrev("BLOCKDATA")) & -
         \assignLike then do
      kind = "BLOCKDATA"
      name = upper~word(3)
      if squeezed~abbrev("BLOCKDATA") & upper~words < 3 then -
        name = squeezed~substr(10)
    end
    when upper~abbrev("ENTRY") & \assignLike then do
      kind = "ENTRY"
      rest = upper~substr(6)~strip
      if rest~pos("(") > 0 then do
        name = rest~substr(1, rest~pos("(") - 1)~strip
        close = self~matchingParen(rest, rest~pos("("))
        dummies = rest~substr(rest~pos("(") + 1, close - rest~pos("(") - 1)
      end
      else name = rest~word(1)
    end
    when upper~abbrev("NAMELIST") & \assignLike then kind = "NAMELIST"
    when upper~abbrev("ASSIGN") & \assignLike then kind = "ASSIGNSTMT"
    when upper~abbrev("RETURN") then kind = "RETURN"
    when upper~abbrev("STOP") & \assignLike then kind = "STOP"
    when (upper~abbrev("GOTO") | upper~abbrev("GO TO")) & \assignLike then kind = "GOTO"
    when upper~abbrev("ELSEIF") | upper~abbrev("ELSE IF") then kind = "ELSEIF"
    when upper~abbrev("ELSE") then kind = "ELSE"
    when (upper~abbrev("IF(") | upper~word(1) = "IF") & \assignLike then -
      kind = "IF"
    when upper~word(1) = "DO" | squeezed~abbrev("DOWHILE") | -
         (squeezed~abbrev("DO") & eq > 0 & -
          self~findOp(squeezed~substr(squeezed~pos("=") + 1), ",") > 0) then -
      kind = "DO"
    when upper~abbrev("CONTINUE") then kind = "CONTINUE"
    when (upper~abbrev("WRITE") | upper~abbrev("PRINT")) & \assignLike then kind = "WRITE"
    when upper~abbrev("READ") & \assignLike then kind = "READ"
    when upper~abbrev("INQUIRE") & \assignLike then kind = "INQUIRE"
    when upper~abbrev("SELECT CASE") then kind = "SELECT"
    when upper~abbrev("SELECT") then do
      kind = "REFUSESTMT"; what = "SELECT_"upper~word(2)"_NOT_HERE"
    end
    when upper~abbrev("CASE") & \assignLike then kind = "CASE"
    when upper~abbrev("CYCLE") then kind = "CYCLE"
    when upper~abbrev("EXIT") & upper~words <= 2 then kind = "EXIT"
    when upper~abbrev("SAVE") & \assignLike then kind = "SAVE"
    when (upper~abbrev("COMPLEX") | upper~abbrev("DOUBLE COMPLEX") | -
         upper~abbrev("INTEGER") | upper~abbrev("REAL") | -
         upper~abbrev("CHARACTER") | upper~abbrev("DOUBLE") | -
         upper~abbrev("LOGICAL")) & \assignLike then kind = "DECL"
    when upper~abbrev("PARAMETER") then kind = "PARAMETER"
    when upper~abbrev("DATA") & \assignLike then kind = "DATA"
    when upper~abbrev("EQUIVALENCE") then kind = "EQUIV"
    when upper~abbrev("CALL") & \assignLike then kind = "CALL"
    when upper~abbrev("OPEN") & \assignLike then kind = "OPEN"
    when upper~abbrev("CLOSE") & \assignLike then kind = "CLOSE"
    when upper~abbrev("REWIND") | upper~abbrev("BACKSPACE") | -
         upper~abbrev("ENDFILE") then kind = "REWIND"
    when upper~abbrev("IMPLICIT") then kind = "IMPLICIT"
    when upper~abbrev("FORMAT") & \assignLike then kind = "FORMAT"
    when upper~abbrev("COMMON") then kind = "COMMON"
    when upper~abbrev("DIMENSION") then kind = "DIMENSION"
    when upper~abbrev("EXTERNAL") then kind = "EXTERNAL"
    when upper~abbrev("INTRINSIC") then kind = "INTRINSIC"
    when upper~abbrev("MODULE") & \assignLike then do
      kind = "MODULE"
      name = upper~word(2)
    end
    when upper~abbrev("USE") & \assignLike then kind = "USE"
    when squeezed = "CONTAINS" then kind = "CONTAINS"
    when upper~abbrev("PRIVATE") & \assignLike then kind = "PRIVATE"
    when upper~abbrev("PUBLIC") & \assignLike then kind = "PUBLIC"
    otherwise do
      w = upper~word(1)
      p = w~pos("(")
      if p > 0 then w = w~substr(1, p - 1)
      if wordpos(w, "INTERFACE WHERE FORALL ASSOCIATE " || -
          "ALLOCATE DEALLOCATE NULLIFY PAUSE " || -
          "TYPE CLASS PROCEDURE ABSTRACT ENUM VOLATILE " || -
          "ASYNCHRONOUS BIND IMPORT FINAL GENERIC EXTENDS POINTER TARGET " || -
          "ALLOCATABLE OPTIONAL INTENT SEQUENCE PROTECTED") > 0 then do
        kind = "REFUSESTMT"
        what = w"_NOT_HERE"
      end
    end
  end
  d = .directory~new
  d["label"] = label
  d["kind"] = kind
  d["text"] = stmt
  d["upper"] = upper
  d["what"] = what
  d["name"] = name
  d["ftype"] = ftype
  d["result"] = resultName
  d["dummies"] = dummies
  d["unit"] = 1
  return d

::method unitHeader private
  /* "INTEGER FUNCTION F" -> INTEGER ; "RECURSIVE SUBROUTINE S" -> RECURSIVE ;
     plain "FUNCTION F" -> FUNCTION ; not a header -> "" */
  use arg upper, kw
  sq = self~squeezeSpaces(upper)
  if sq~abbrev(kw) then return kw
  if sq~pos(kw) > 1 then do
    head = sq~substr(1, sq~pos(kw) - 1)
    do while wordpos(head, "RECURSIVE PURE ELEMENTAL") > 0
      return kw
    end
    select
      when head = "INTEGER" then return "INTEGER"
      when head = "REAL" then return "REAL"
      when head = "LOGICAL" then return "LOGICAL"
      when head = "CHARACTER" then return "CHARACTER"
      when head = "COMPLEX" then return "COMPLEX"
      when head = "DOUBLEPRECISION" then return "DOUBLE"
      when head = "DOUBLECOMPLEX" then return "COMPLEX"
      when head = "RECURSIVE" | head = "PURE" | head = "ELEMENTAL" then -
        return kw
      when head~abbrev("RECURSIVE") then do
        tail = head~substr(10)
        if wordpos(tail, "INTEGER REAL LOGICAL CHARACTER COMPLEX") > 0 then -
          return tail
        if tail = "DOUBLEPRECISION" then return "DOUBLE"
        if tail = "DOUBLECOMPLEX" then return "COMPLEX"
      end
      otherwise nop
    end
  end
  p = upper~pos(" "kw" ")
  if upper~abbrev(kw" ") | upper~abbrev(kw"(") then return kw
  if p = 0 then return ""
  head = upper~substr(1, p - 1)~strip
  do while wordpos(head~word(1), "RECURSIVE PURE ELEMENTAL") > 0 & -
      head~words > 1
    head = head~substr(head~wordIndex(2))~strip
  end
  if head = "DOUBLE COMPLEX" then return "COMPLEX"
  if wordpos(head, "INTEGER REAL LOGICAL CHARACTER COMPLEX DOUBLE PRECISION " || -
      "RECURSIVE PURE ELEMENTAL") > 0 then do
    if head = "DOUBLE" | head = "PRECISION" then return "DOUBLE"
    if wordpos(head, "RECURSIVE PURE ELEMENTAL") > 0 then return kw
    return head
  end
  if head~abbrev("DOUBLE PRECISION") then return "DOUBLE"
  if head~abbrev("CHARACTER") then return "CHARACTER"
  if head~abbrev("RECURSIVE") | head~abbrev("PURE") | -
     head~abbrev("ELEMENTAL") then return kw
  return ""

::method matchingParen private
  use arg text, openPos
  depth = 0
  inq = 0
  q = ""
  i = openPos
  do while i <= length(text)
    c = substr(text, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do; inq = 1; q = c; end
    else if inq = 1 & c = q then do
      if substr(text, i+1, 1) = q then i = i + 1
      else inq = 0
    end
    else if inq = 0 then do
      if c = "(" then depth = depth + 1
      if c = ")" then do
        depth = depth - 1
        if depth = 0 then return i
      end
    end
    i = i + 1
  end
  return length(text) + 1


::method execute private
  expose code steps stepBudget output vars keepJournal stopAt journal writes implicitNone formats commonSlots aliases labels dataSeen specPhase inModuleSpec procModule storageMap
  use arg from, to
  pc = from
  do while pc <= to & pc <= code~items
    t = self~tick
    if t \= .nil then return t
    if keepJournal then do
      snap = .directory~new
      snap["outcome"] = "STOPPED"
      snap["what"] = ""
      snap["output"] = output
      snap["steps"] = steps
      snap["vars"] = self~copyVars(vars)
      journal[steps] = snap
    end
    stmt = code[pc]
    curPc = pc
    if storageMap~items > 0 then self~syncStorage
    kind = stmt["kind"]
    text = stmt["text"]
    if wordpos(kind, "DECL PARAMETER DATA COMMON EQUIV SAVE IMPLICIT " || -
        "FORMAT DIMENSION EXTERNAL INTRINSIC PROGRAM SUBROUTINE FUNCTION EXEC " || -
        "USE MODULE CONTAINS PRIVATE PUBLIC ASSIGN") = 0 then -
      specPhase = .false
    if inModuleSpec & wordpos(kind, "DECL PARAMETER DATA COMMON EQUIV SAVE " || -
        "IMPLICIT FORMAT DIMENSION EXTERNAL INTRINSIC USE PRIVATE PUBLIC EXEC") = 0 then -
      self~refuse("MODULE_SPEC_NOT_HERE:"kind)
    select
      when kind = "USE" then do
        self~doUse(text)
        pc = pc + 1
      end
      when kind = "PRIVATE" | kind = "PUBLIC" then do
        self~doPrivatePublic(text, kind)
        pc = pc + 1
      end
      when kind = "CONTAINS" then do
        /* module CONTAINS is consumed by initModules; reaching it
           in execution means a program/subroutine internal part */
        self~refuse("CONTAINS_NOT_HERE:internal-procedures")
      end
      when kind = "MODULE" then do
        /* module bodies are not executed in line */
        pc = self~skipModule(pc)
      end
      when kind = "ENTRY" | kind = "BLOCKDATA" then pc = pc + 1
      when kind = "ASSIGNSTMT" then do
        self~doAssignStmt(text)
        pc = pc + 1
      end
      when kind = "NAMELIST" then do
        self~doNamelist(text, stmt["unit"])
        pc = pc + 1
      end
      when kind = "END" | kind = "ENDUNIT" | kind = "PROGRAM" | -
           kind = "SUBROUTINE" | kind = "FUNCTION" then do
        r = .directory~new; r["outcome"] = "RETURN"; r["what"] = 0; return r
      end
      when kind = "STOP" then do
        rest = text~substr(5)~strip
        code_ = 0
        if rest \= "" then do
          if rest~left(1) = "'" | rest~left(1) = '"' then -
            output = output || "STOP " || self~eval(rest) || "0A"x
          else code_ = self~eval(rest)
        end
        r = .directory~new; r["outcome"] = "RETURN"; r["what"] = code_
        return r
      end
      when kind = "RETURN" then do
        rest = text~substr(7)~strip
        if rest \= "" then do
          n = self~eval(rest)
          if n > 0 then do
            r = .directory~new; r["outcome"] = "ALTRETURN"; r["what"] = n
            return r
          end
        end
        r = .directory~new; r["outcome"] = "RETURN"; r["what"] = 0; return r
      end
      when kind = "REFUSESTMT" | kind = "REFUSEDECL" then -
        self~refuse(stmt["what"])
      when kind = "GOTO" then do
        rest = text
        if rest~abbrev("GO TO") then rest = rest~substr(6)~strip
        else rest = rest~substr(5)~strip
        if rest~left(1) = "(" then do
          close = self~matchingParen(rest, 1)
          labs = rest~substr(2, close - 2)
          idx = rest~substr(close + 1)~strip
          if idx~left(1) = "," then idx = idx~substr(2)~strip
          lablist = self~splitList(labs)
          i = self~eval(idx)
          if i >= 1 & i <= lablist~items then -
            pc = self~labelPc(stmt, lablist[i]~strip)
          else pc = pc + 1
        end
        else if rest~datatype("W") then pc = self~labelPc(stmt, rest)
        else do
          parse var rest varName "(" .
          varName = varName~strip
          if varName~right(1) = "," then -
            varName = varName~substr(1, varName~length - 1)
          lab = self~eval(varName)
          pc = self~labelPc(stmt, lab)
        end
      end
      when kind = "IF" then do
        pc = self~doIf(stmt, pc)
        if pc = -1 then return self~pendingOutcome
      end
      when kind = "DO" then do
        res = self~doDo(stmt, pc)
        if res~isA(.directory) then do
          if res["outcome"] = "GOTO" then pc = res["what"]
          else return res
        end
        else pc = res
      end
      when kind = "WRITE" then do
        self~doWrite(text, stmt["unit"])
        pc = pc + 1
      end
      when kind = "INQUIRE" then do
        jumpPc = self~doInquire(text, stmt)
        if jumpPc = .nil then pc = pc + 1
        else pc = jumpPc
      end
      when kind = "READ" then do
        jumpPc = self~doRead(text, stmt["unit"], stmt)
        if jumpPc = .nil then pc = pc + 1
        else pc = jumpPc
      end
      when kind = "DECL" then do
        self~doDecl(text)
        pc = pc + 1
      end
      when kind = "DIMENSION" then do
        self~doDimension(text)
        pc = pc + 1
      end
      when kind = "EXTERNAL" | kind = "INTRINSIC" then do
        self~doExternal(text)
        pc = pc + 1
      end
      when kind = "EQUIV" then do
        self~doEquiv(text, stmt["unit"])
        pc = pc + 1
      end
      when kind = "DATA" then do
        if \dataSeen~hasIndex(pc) then do
          dataSeen[pc] = 1
          self~doData(text, stmt["unit"])
        end
        pc = pc + 1
      end
      when kind = "PARAMETER" then do
        self~doParameter(text)
        pc = pc + 1
      end
      when kind = "CALL" then do
        res = self~doCall(text, stmt)
        if res~isA(.directory) then do
          if res["outcome"] = "ALTRETURN" then pc = res["what"]
          else return res
        end
        else pc = pc + 1
      end
      when kind = "OPEN" then do
        self~doOpen(text)
        pc = pc + 1
      end
      when kind = "CLOSE" then do
        self~doClose(text)
        pc = pc + 1
      end
      when kind = "REWIND" then do
        self~doRewind(text)
        pc = pc + 1
      end
      when kind = "IMPLICIT" then do
        self~doImplicit(text)
        pc = pc + 1
      end
      when kind = "FORMAT" then pc = pc + 1
      when kind = "COMMON" then do
        self~doCommon(text, stmt["unit"])
        pc = pc + 1
      end
      when kind = "CONTINUE" | kind = "ENDIF" | kind = "ENDDO" | -
           kind = "ENDSELECT" then pc = pc + 1
      when kind = "SAVE" then do
        self~doSave(text, stmt["unit"])
        pc = pc + 1
      end
      when kind = "CYCLE" then do
        if text~words > 1 then self~refuse("CONSTRUCT_NAME_NOT_HERE")
        r = .directory~new; r["outcome"] = "CYCLE"; r["what"] = 0
        return r
      end
      when kind = "EXIT" then do
        if text~words > 1 then self~refuse("CONSTRUCT_NAME_NOT_HERE")
        r = .directory~new; r["outcome"] = "EXIT"; r["what"] = 0
        return r
      end
      when kind = "SELECT" then pc = self~doSelect(stmt, pc)
      when kind = "CASE" then do
        /* reached from the previous branch: skip to END SELECT */
        pc = self~skipSelect(pc) + 1
      end
      when kind = "ELSE" | kind = "ELSEIF" then do
        /* a branch was taken; skip to matching END IF */
        pc = self~skipIf(pc) + 1
      end
      otherwise do
        if text~pos("=>") > 0 then self~refuse("POINTER_ASSIGN_NOT_HERE")
        eq = self~assignPos(text)
        if eq = 0 then do
          w = text~word(1)
          p = w~pos("(")
          if p > 0 then w = w~substr(1, p - 1)
          self~refuse("UNKNOWN_STATEMENT:"w)
        end
        assignKind = self~doAssign(text, eq)
        if inModuleSpec & assignKind \= "STMTFUNC" then -
          self~refuse("MODULE_SPEC_NOT_HERE:assignment")
        if assignKind \= "STMTFUNC" then specPhase = .false
        pc = pc + 1
      end
    end
    if (pc > to | pc < from) & pc \= curPc + 1 & -
       \(kind = "DO" & pc = to + 1) then do
      r = .directory~new; r["outcome"] = "GOTO"; r["what"] = pc
      return r
    end
  end
  r = .directory~new; r["outcome"] = "FALL"; r["what"] = 0; return r

::method labelPc private
  expose labels
  use arg stmt, lab
  key = stmt["unit"]":"lab~strip
  if \labels~hasIndex(key) then self~refuse("UNDEFINED_LABEL:"lab~strip)
  return labels[key]

::method assignPos private
  /* position of a top-level assignment =, not == <= >= /= */
  use arg text
  depth = 0
  inq = 0
  q = ""
  i = 1
  do while i <= length(text)
    c = substr(text, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do; inq = 1; q = c; end
    else if inq = 1 & c = q then do
      if substr(text, i+1, 1) = q then i = i + 1
      else inq = 0
    end
    else if inq = 0 then do
      if c = "(" then depth = depth + 1
      if c = ")" then depth = depth - 1
      if depth = 0 & c = "=" then do
        prev = substr(text, i-1, 1)
        next = substr(text, i+1, 1)
        if prev \= "<" & prev \= ">" & prev \= "/" & prev \= "=" & -
           next \= "=" & next \= ">" then return i
      end
    end
    i = i + 1
  end
  return 0

::method skipIf private
  expose code
  use arg pc
  depth = 1
  do i = pc + 1 to code~items
    k = code[i]["kind"]
    if k = "IF" & code[i]["text"]~pos("THEN") > 0 then depth = depth + 1
    if k = "ENDIF" then do
      depth = depth - 1
      if depth = 0 then return i
    end
  end
  return code~items

::method skipSelect private
  expose code
  use arg pc
  depth = 1
  do i = pc + 1 to code~items
    k = code[i]["kind"]
    if k = "SELECT" then depth = depth + 1
    if k = "ENDSELECT" then do
      depth = depth - 1
      if depth = 0 then return i
    end
  end
  return code~items

::method doSelect private
  expose code
  use arg stmt, pc
  text = stmt["text"]
  parse var text "SELECT" "CASE" "(" selExpr ")"
  if selExpr = "" then parse var text "SELECT" "(" selExpr ")"
  selVal = self~eval(selExpr~strip)
  selType = self~exprType(selExpr~strip)
  if selType = "COMPLEX" | self~isComplex(selVal) then -
    self~refuse("SELECT_NOT_HERE:COMPLEX")
  defaultPc = 0
  targetPc = 0
  depth = 1
  endPc = code~items
  do i = pc + 1 to code~items
    k = code[i]["kind"]
    if k = "SELECT" then depth = depth + 1
    if k = "ENDSELECT" then do
      depth = depth - 1
      if depth = 0 then do
        endPc = i
        leave
      end
    end
    if depth = 1 & k = "CASE" then do
      ct = code[i]["text"]
      if ct~pos("DEFAULT") > 0 then defaultPc = i
      else do
        open = ct~pos("(")
        close = self~matchingParen(ct, open)
        caseList = ct~substr(open + 1, close - open - 1)
        do item over self~splitList(caseList)
          item = item~strip
          colon = self~findOp(item, ":")
          if colon > 0 then do
            lo = item~substr(1, colon - 1)~strip
            hi = item~substr(colon + 1)~strip
            ok = 1
            if lo \= "" & self~compareVals(selVal, self~eval(lo), selType) < 0 then ok = 0
            if hi \= "" & self~compareVals(selVal, self~eval(hi), selType) > 0 then ok = 0
            if ok then targetPc = i
          end
          else if self~compareVals(selVal, self~eval(item), selType) = 0 then -
            targetPc = i
        end
      end
    end
  end
  if targetPc = 0 then targetPc = defaultPc
  if targetPc > 0 then return targetPc + 1
  return endPc + 1

::method compareVals private
  use arg a, b, type = ""
  if self~isComplex(a) | self~isComplex(b) then do
    x = self~toComplex(a)
    y = self~toComplex(b)
    if x~re = y~re & x~im = y~im then return 0
    return 1
  end
  if type = "CHARACTER" | \datatype(a, "N") | \datatype(b, "N") then do
    n = max(length(a), length(b))
    a = left(a, n)
    b = left(b, n)
    if a < b then return -1
    if a > b then return 1
    return 0
  end
  if a < b then return -1
  if a > b then return 1
  return 0


::method currentUnit private
  expose unitStack
  if unitStack~items = 0 then return "1:MAIN"
  return unitStack[unitStack~items]

::method parseDims private
  use arg spec
  out = .array~new
  do item over self~splitList(spec)
    item = item~strip
    colon = self~findOp(item, ":")
    if colon > 0 then do
      lo = item~substr(1, colon - 1)~strip
      hi = item~substr(colon + 1)~strip
      if lo = "" then lo = 1
      else lo = self~eval(lo)
      if hi = "" | hi = "*" then hi = "*"
      else hi = self~eval(hi)
    end
    else if item = "*" then do
      lo = 1; hi = "*"
    end
    else do
      lo = 1
      hi = self~eval(item)
    end
    out~append(lo":"hi)
  end
  return out

::method dimsSize private
  use arg d
  if d = .nil then return 0
  n = 1
  do item over d
    parse var item lo ":" hi
    if hi = "*" then return 0
    n = n * (hi - lo + 1)
  end
  return n

::method flatIndex private
  expose dims failBounds
  use arg name, idxVals
  if failBounds then self~refuse("BOUNDS")
  d = .nil
  if dims~hasIndex(name) then d = dims[name]
  else if dims~hasIndex(self~resolve(name)) then d = dims[self~resolve(name)]
  if d = .nil then do
    if idxVals~items = 1 then return idxVals[1]
    if idxVals~items = 2 then return (idxVals[1] - 1) * 10000 + idxVals[2]
    return (idxVals[1] - 1) * 100000000 + (idxVals[2] - 1) * 10000 + idxVals[3]
  end
  if idxVals~items \= d~items then self~refuse("ARRAY_RANK:"name)
  flat = 1
  stride = 1
  do i = 1 to d~items
    tmpDim = d[i]
    parse var tmpDim lo ":" hi
    v = idxVals[i]
    if v < lo then self~refuse("BOUNDS:"name)
    if hi \= "*" & v > hi then self~refuse("BOUNDS:"name)
    flat = flat + (v - lo) * stride
    if hi \= "*" then stride = stride * (hi - lo + 1)
    else stride = stride * 10000
  end
  return flat

::method arrayValues private
  expose vars dims types
  use arg name
  resolved = self~resolve(name)
  out = .array~new
  if \vars~hasIndex(resolved) | \vars[resolved]~isA(.array) then return out
  arr = vars[resolved]
  d = .nil
  if dims~hasIndex(name) then d = dims[name]
  else if dims~hasIndex(resolved) then d = dims[resolved]
  type = self~typeOfName(name)
  if d \= .nil & self~dimsSize(d) > 0 then do
    do i = 1 to self~dimsSize(d)
      if arr~hasIndex(i) then out~append(arr[i])
      else out~append(self~defaultValue(type, name))
    end
  end
  else do
    idx = arr~allIndexes
    call sortIndexes idx
    do i over idx
      out~append(arr[i])
    end
  end
  return out
  sortIndexes:
  use arg a
  do i = 1 to a~items - 1
    do j = i + 1 to a~items
      if a[j] < a[i] then do
        t = a[i]; a[i] = a[j]; a[j] = t
      end
    end
  end
  return


::method elementTargets private
  expose dims
  use arg name
  out = .array~new
  d = .nil
  if dims~hasIndex(name) then d = dims[name]
  else if dims~hasIndex(self~resolve(name)) then d = dims[self~resolve(name)]
  if d = .nil | self~dimsSize(d) = 0 then do
    out~append(name)
    return out
  end
  do flat = 0 to self~dimsSize(d) - 1
    rem = flat
    idx = ""
    do dim = 1 to d~items
      tmpDim = d[dim]
        parse var tmpDim lo ":" hi
      n = hi - lo + 1
      v = lo + (rem // n)
      rem = rem % n
      if dim > 1 then idx = idx","
      idx = idx || v
    end
    out~append(name"("idx")")
  end
  return out

::method splitNameParen private
  /* NAME(arg)rest with nested parentheses in arg */
  use arg text
  out = .directory~new
  openP = text~pos("(")
  if openP = 0 then do
    out["name"] = text~strip; out["arg"] = ""; out["rest"] = ""
    return out
  end
  closeP = self~matchingParen(text, openP)
  out["name"] = text~substr(1, openP - 1)~strip
  out["arg"] = text~substr(openP + 1, closeP - openP - 1)
  out["rest"] = text~substr(closeP + 1)~strip
  return out

::method storeScalar private
  expose vars types params writes steps implicitNone
  use arg name, val
  if params~hasIndex(name) then self~refuse("PARAMETER_ASSIGN:"name)
  type = self~typeOfName(name)
  if type = "" then self~refuse("UNDECLARED:"name)
  if \types~hasIndex(name) then types[name] = type
  resolved = self~resolve(name)
  old = self~defaultValue(type, name)
  if vars~hasIndex(resolved) & \vars[resolved]~isA(.array) then -
    old = vars[resolved]
  converted = self~convert(val, type, name)
  vars[resolved] = converted
  writes~append(.array~of(steps, name, old, converted))
  return converted

::method storeTarget private
  expose vars dims types
  use arg target, val
  target = target~strip
  if target~pos("(") = 0 then do
    if dims~hasIndex(target) then do
      targets = self~elementTargets(target)
      if val~isA(.array) then do
        do i = 1 to min(targets~items, val~items)
          self~storeTarget(targets[i], val[i])
        end
      end
      else do t over targets
        self~storeTarget(t, val)
      end
      return
    end
    self~storeScalar(target, val)
    return
  end
  openP = target~pos("(")
  closeP = self~matchingParen(target, openP)
  name = target~substr(1, openP - 1)~strip
  arg = target~substr(openP + 1, closeP - openP - 1)~strip
  restT = target~substr(closeP + 1)~strip
  if restT \= "" then do
    /* character array element substring A(1,2)(1:6) */
    if restT~left(1) = "(" & restT~right(1) = ")" then do
      idxVals = .array~new
      do part over self~splitList(arg)
        idxVals~append(self~eval(part~strip))
      end
      flat = self~flatIndex(name, idxVals)
      cur = self~loadElement(name, idxVals)
      sub = restT~substr(2, restT~length - 2)
      parse var sub lo ":" hi
      if lo = "" then lo = 1
      else lo = self~eval(lo)
      if hi = "" then hi = cur~length
      else hi = self~eval(hi)
      newVal = cur~substr(1, lo - 1) || val~left(hi - lo + 1)~left(hi - lo + 1, " ") || cur~substr(hi + 1)
      vars[self~resolve(name)][flat] = newVal
      return
    end
    self~refuse("TARGET_NOT_HERE:"target)
  end
  if self~typeOfName(name) = "CHARACTER" & \dims~hasIndex(name) & -
     self~findOp(arg, ":") > 0 then do
    self~storeSubstring(name, arg, val)
    return
  end
  idxVals = .array~new
  do part over self~splitList(arg)
    idxVals~append(self~eval(part~strip))
  end
  type = self~typeOfName(name)
  if type = "" then self~refuse("UNDECLARED:"name)
  if \types~hasIndex(name) then types[name] = type
  resolved = self~resolve(name)
  if \vars~hasIndex(resolved) | \vars[resolved]~isA(.array) then -
    vars[resolved] = .array~new
  flat = self~flatIndex(name, idxVals)
  converted = self~convert(val, type, name)
  vars[resolved][flat] = converted
  return

::method storeSubstring private
  expose vars charLen
  use arg name, arg, val
  resolved = self~resolve(name)
  cur = ""
  if vars~hasIndex(resolved) then cur = vars[resolved]
  n = length(cur)
  if charLen~hasIndex(name) then -
    if charLen[name] \= .nil & charLen[name] > n then n = charLen[name]
  cur = left(cur, n)
  colon = self~findOp(arg, ":")
  lo = arg~substr(1, colon - 1)~strip
  hi = arg~substr(colon + 1)~strip
  if lo = "" then lo = 1
  else lo = self~eval(lo)
  if hi = "" then hi = n
  else hi = self~eval(hi)
  if lo < 1 | hi > n | lo > hi + 1 then self~refuse("BOUNDS:"name)
  width = hi - lo + 1
  piece = left(val, width)
  vars[resolved] = cur~substr(1, lo - 1) || piece || cur~substr(hi + 1)
  return

::method substituteName private
  use arg expr, name, value
  out = ""
  inq = 0
  q = ""
  i = 1
  do while i <= length(expr)
    c = substr(expr, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do
      inq = 1; q = c; out = out || c; i = i + 1; iterate
    end
    if inq = 1 & c = q then do
      out = out || c
      if substr(expr, i+1, 1) = q then do
        out = out || q; i = i + 1
      end
      else inq = 0
      i = i + 1; iterate
    end
    if inq = 0 & c~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ_") = 0 then do
      j = i
      do while j <= length(expr) & -
          substr(expr, j, 1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0
        j = j + 1
      end
      word = expr~substr(i, j - i)
      if word = name then out = out || "("value")"
      else out = out || word
      i = j; iterate
    end
    out = out || c
    i = i + 1
  end
  return out

::method expandItems private
  /* unroll implied DOs in a comma list into concrete item strings */
  use arg listText
  out = .array~new
  do item over self~splitList(listText)
    item = item~strip
    if item = "" then iterate
    if item~left(1) = "(" & item~right(1) = ")" & -
       self~matchingParen(item, 1) = item~length then do
      inner = item~substr(2, item~length - 2)
      parts = self~splitList(inner)
      ctrl = 0
      do i = 2 to parts~items
        eq = self~assignPos(parts[i])
        if eq > 0 then do
          lhs = parts[i]~substr(1, eq - 1)~strip
          if lhs~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 & -
             lhs~left(1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ_") = 0 then do
            ctrl = i
            leave
          end
        end
      end
      if ctrl > 0 then do
        eq = self~assignPos(parts[ctrl])
        var = parts[ctrl]~substr(1, eq - 1)~strip
        start = self~eval(parts[ctrl]~substr(eq + 1)~strip)
        finish = self~eval(parts[ctrl + 1]~strip)
        step = 1
        if ctrl + 2 <= parts~items then step = self~eval(parts[ctrl + 2]~strip)
        if step = 0 then self~refuse("DO_STEP_ZERO")
        body = ""
        do i = 1 to ctrl - 1
          if i > 1 then body = body","
          body = body || parts[i]
        end
        v = start
        guard = 0
        do while (step > 0 & v <= finish) | (step < 0 & v >= finish)
          guard = guard + 1
          if guard > 100000 then self~refuse("STEP_BUDGET")
          sub = self~substituteName(body, var, v)
          do x over self~expandItems(sub)
            out~append(x)
          end
          v = v + step
        end
        iterate
      end
    end
    out~append(item)
  end
  return out


::method doAssign private
  expose vars writes steps implicitNone aliases dims types stmtFuncs specPhase params
  numeric digits 18
  use arg text, eq = 0
  if eq = 0 then eq = self~assignPos(text)
  left = text~substr(1, eq - 1)~strip
  right = text~substr(eq + 1)~strip
  /* statement function definition, in the specification part */
  if specPhase & left~pos("(") > 0 then do
    parse var left fname "(" dummies ")"
    fname = fname~strip
    if \dims~hasIndex(fname) & fname~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 then do
      ds = self~splitList(dummies)
      allNames = ds~items > 0
      do d over ds
        d = d~strip
        if d~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") \= 0 | -
           d~left(1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ_") \= 0 then -
          allNames = 0
      end
      if allNames & (\implicitNone | types~hasIndex(fname)) then do
        info = .directory~new
        info["dummies"] = dummies
        info["expr"] = right
        stmtFuncs[fname] = info
        if \types~hasIndex(fname) then types[fname] = self~implicitType(fname)
        return "STMTFUNC"
      end
    end
  end
  val = self~eval(right)
  if left~pos("(") = 0 then do
    if dims~hasIndex(left) then do
      /* whole-array assignment: scalar broadcast or array value */
      targets = self~elementTargets(left)
      if val~isA(.array) then do
        if val~items \= targets~items & self~dimsSize(dims[left]) > 0 then -
          self~refuse("ARRAY_SIZE_MISMATCH:"left)
        do i = 1 to targets~items
          if i <= val~items then self~storeTarget(targets[i], val[i])
        end
      end
      else do t over targets
        self~storeTarget(t, val)
      end
      return .nil
    end
    if val~isA(.array) then do
      if val~items = 1 then val = val[1]
      else self~refuse("ARRAY_TO_SCALAR:"left)
    end
    self~storeScalar(left, val)
    return .nil
  end
  np = self~splitNameParen(left)
  name = np["name"]
  arg = np["arg"]~strip
  if np["rest"] \= "" then do
    self~storeTarget(left, val)
    return .nil
  end
  if self~findOp(arg, ":") > 0 & self~typeOfName(name) \= "CHARACTER" then do
    /* array section assignment, one dimension */
    parts = self~splitList(arg)
    if parts~items \= 1 then self~refuse("SECTION_NOT_HERE:"name)
    colon = self~findOp(arg, ":")
    lo = arg~substr(1, colon - 1)~strip
    hi = arg~substr(colon + 1)~strip
    stride = 1
    if hi~pos(":") > 0 then do
      parse var hi hi ":" stride
      stride = self~eval(stride~strip)
    end
    if lo = "" then lo = 1
    else lo = self~eval(lo)
    if hi = "" then do
      if dims~hasIndex(name) then do
        tmpDim = dims[name][1]
        parse var tmpDim . ":" hi
      end
      else self~refuse("SECTION_NOT_HERE:"name)
    end
    else hi = self~eval(hi)
    k = 0
    v = lo
    do while (stride > 0 & v <= hi) | (stride < 0 & v >= hi)
      k = k + 1
      if val~isA(.array) then do
        if k <= val~items then self~storeTarget(name"("v")", val[k])
      end
      else self~storeTarget(name"("v")", val)
      v = v + stride
    end
    return .nil
  end
  if val~isA(.array) then self~refuse("ARRAY_TO_SCALAR:"name)
  self~storeTarget(left, val)
  return .nil


::method doDecl private
  expose vars types dims charLen kinds params saveNames valueNames externalNames useAssoc hostAssoc aliases currentPrivate currentPublic
  use arg text
  /* split head (type and attributes) from entities at :: */
  dc = 0
  depth = 0
  inq = 0
  q = ""
  i = 1
  do while i < length(text)
    c = substr(text, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do; inq = 1; q = c; end
    else if inq = 1 & c = q then inq = 0
    else if inq = 0 then do
      if c = "(" then depth = depth + 1
      if c = ")" then depth = depth - 1
      if depth = 0 & substr(text, i, 2) = "::" then do
        dc = i
        leave
      end
    end
    i = i + 1
  end
  if dc > 0 then do
    head = text~substr(1, dc - 1)~strip
    entities = text~substr(dc + 2)~strip
  end
  else do
    head = text
    entities = ""
  end
  /* type prefix */
  type = ""
  kind = 0
  clen = -2
  rest = head
  select
    when head~abbrev("DOUBLE COMPLEX") | head~abbrev("DOUBLECOMPLEX") then do
      type = "COMPLEX"; kind = 8
      if head~abbrev("DOUBLECOMPLEX") then rest = head~substr(14)~strip
      else rest = head~substr(15)~strip
    end
    when head~abbrev("COMPLEX") then do
      type = "COMPLEX"; kind = 4
      rest = head~substr(8)~strip
    end
    when head~abbrev("DOUBLE PRECISION") | -
         head~abbrev("DOUBLEPRECISION") then do
      type = "DOUBLE"
      if head~abbrev("DOUBLEPRECISION") then rest = head~substr(16)~strip
      else rest = head~substr(17)~strip
    end
    when head~abbrev("DOUBLE") then do
      type = "DOUBLE"
      rest = head~substr(7)~strip
    end
    when head~abbrev("INTEGER") then do
      type = "INTEGER"; kind = 4
      rest = head~substr(8)~strip
    end
    when head~abbrev("REAL") then do
      type = "REAL"; kind = 4
      rest = head~substr(5)~strip
    end
    when head~abbrev("LOGICAL") then do
      type = "LOGICAL"; kind = 4
      rest = head~substr(8)~strip
    end
    when head~abbrev("CHARACTER") then do
      type = "CHARACTER"; clen = 1
      rest = head~substr(10)~strip
    end
    otherwise self~refuse("DECL_NOT_HERE:"head~word(1))
  end
  /* kind / length spec straight after the type */
  if rest~left(1) = "*" then do
    rest = rest~substr(2)~strip
    if rest~left(1) = "(" then do
      close = self~matchingParen(rest, 1)
      spec = rest~substr(2, close - 2)~strip
      rest = rest~substr(close + 1)~strip
      if spec = "*" then clen = -1
      else clen = self~eval(spec)
    end
    else do
      /* *1CATN11(47) squeezed: length digits hard against name */
      j = 1
      do while j <= rest~length & rest~substr(j,1)~datatype("W")
        j = j + 1
      end
      clen = rest~substr(1, j - 1)
      rest = rest~substr(j)~strip
    end
  end
  else if rest~left(1) = "(" then do
    close = self~matchingParen(rest, 1)
    spec = rest~substr(2, close - 2)~strip
    rest = rest~substr(close + 1)~strip
    do part over self~splitList(spec)
      part = part~strip
      eq = self~assignPos(part)
      if eq > 0 then do
        key = part~substr(1, eq - 1)~strip
        v = part~substr(eq + 1)~strip
      end
      else do
        key = ""
        v = part
      end
      select
        when key = "LEN" | (key = "" & type = "CHARACTER") then do
          if v = "*" then clen = -1
          else clen = self~eval(v)
        end
        when key = "KIND" | key = "" then do
          kv = self~eval(v)
          if type = "CHARACTER" & kv \= 1 then -
            self~refuse("KIND_NOT_HERE:CHARACTER("kv")")
          kind = kv
        end
        otherwise self~refuse("DECL_SPEC_NOT_HERE:"key)
      end
    end
  end
  if type = "COMPLEX" & clen > 0 then do
    /* COMPLEX*8 is kind 4, COMPLEX*16 is kind 8 */
    if clen = 8 then kind = 4
    else if clen = 16 then kind = 8
    else self~refuse("KIND_NOT_HERE:COMPLEX*"clen)
    clen = -2
  end
  if type = "COMPLEX" & kind \= 4 & kind \= 8 then -
    self~refuse("KIND_NOT_HERE:COMPLEX("kind")")
  if type = "REAL" & kind = 8 then type = "DOUBLE"
  if type = "REAL" & kind \= 4 & kind \= 8 then -
    self~refuse("KIND_NOT_HERE:REAL("kind")")
  if type = "INTEGER" & wordpos(kind, "1 2 4 8") = 0 then -
    self~refuse("KIND_NOT_HERE:INTEGER("kind")")
  if dc = 0 then do
    entities = rest
    rest = ""
  end
  /* attributes between type and :: */
  attrDims = .nil
  isParam = 0
  isSave = 0
  isValue = 0
  isPrivate = 0
  isPublic = 0
  if rest \= "" then do
    if rest~left(1) = "," then rest = rest~substr(2)~strip
    do attr over self~splitList(rest)
      attr = attr~strip
      if attr = "" then iterate
      select
        when attr~abbrev("DIMENSION") then do
          parse var attr "DIMENSION" "(" spec ")"
          attrDims = self~parseDims(spec)
        end
        when attr = "PARAMETER" then isParam = 1
        when attr = "SAVE" then isSave = 1
        when attr = "VALUE" then isValue = 1
        when attr = "PRIVATE" then isPrivate = 1
        when attr = "PUBLIC" then isPublic = 1
        when attr~abbrev("INTENT") then nop
        when attr = "EXTERNAL" | attr = "INTRINSIC" then nop
        when wordpos(attr~word(1), "OPTIONAL POINTER TARGET ALLOCATABLE " || -
            "VOLATILE ASYNCHRONOUS CONTIGUOUS CODIMENSION") > 0 then -
          self~refuse("ATTR_NOT_HERE:"attr~word(1))
        otherwise self~refuse("ATTR_NOT_HERE:"attr~word(1))
      end
    end
  end
  unitKey = self~currentUnit()
  do entity over self~splitList(entities)
    entity = entity~strip
    if entity = "" then iterate
    if entity~pos("=>") > 0 then self~refuse("POINTER_NOT_HERE")
    eq = self~assignPos(entity)
    init = ""
    if eq > 0 then do
      init = entity~substr(eq + 1)~strip
      entity = entity~substr(1, eq - 1)~strip
    end
    name = entity
    entityDims = attrDims
    entityLen = clen
    if entity~pos("(") > 0 then do
      np = self~splitNameParen(entity)
      name = np["name"]
      entityDims = self~parseDims(np["arg"])
      tail = np["rest"]
      if tail~left(1) = "*" then entityLen = tail~substr(2)~strip
    end
    else if entity~pos("*") > 0 then do
      parse var entity name "*" entityLen
      name = name~strip
      entityLen = entityLen~strip
      if entityLen = "*" then entityLen = -1
      else if entityLen~left(1) = "(" then -
        entityLen = self~eval(entityLen~substr(2, entityLen~length - 2))
    end
    name = name~strip
    if name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") \= 0 then -
      self~refuse("DECL_NOT_HERE:"name)
    if useAssoc~hasIndex(name) then self~refuse("DECL_CONFLICT:"name)
    if hostAssoc~hasIndex(name) then do
      /* a local declaration shadows the host-associated entity */
      hostAssoc~remove(name)
      if aliases~hasIndex(name) then aliases~remove(name)
    end
    types[name] = type
    if kind > 0 then kinds[name] = kind
    if type = "CHARACTER" then charLen[name] = entityLen
    if entityDims \= .nil then do
      if dims~hasIndex(name) & self~dimsSize(entityDims) = 0 & -
         self~dimsSize(dims[name]) > 0 then nop
      else dims[name] = entityDims
    end
    if isValue then valueNames[name] = 1
    if isSave then saveNames[unitKey":"name] = 1
    resolved = self~resolve(name)
    if entityDims \= .nil then do
      if \vars~hasIndex(resolved) | \vars[resolved]~isA(.array) then -
        vars[resolved] = .array~new
    end
    else if \vars~hasIndex(resolved) then -
      vars[resolved] = self~defaultValue(type, name)
    else if \vars[resolved]~isA(.array) then do
      if type = "CHARACTER" & entityLen = -1 then -
        charLen[name] = length(vars[resolved])
      else vars[resolved] = self~convert(vars[resolved], type, name)
    end
    if init \= "" then do
      val = self~eval(init)
      if entityDims \= .nil then do
        targets = self~elementTargets(name)
        if val~isA(.array) then do
          do i = 1 to targets~items
            if i <= val~items then self~storeTarget(targets[i], val[i])
          end
        end
        else do t over targets
          self~storeTarget(t, val)
        end
      end
      else vars[resolved] = self~convert(val, type, name)
    end
    if isParam then params[name] = 1
    if isPrivate then currentPrivate[name] = 1
    if isPublic then currentPublic[name] = 1
  end

::method doDimension private
  expose vars types dims
  use arg text
  rest = text~substr(10)~strip
  do entity over self~splitList(rest)
    entity = entity~strip
    np = self~splitNameParen(entity)
    name = np["name"]
    dims[name] = self~parseDims(np["arg"])
    if \types~hasIndex(name) then types[name] = self~implicitType(name)
    resolved = self~resolve(name)
    if \vars~hasIndex(resolved) | \vars[resolved]~isA(.array) then -
      vars[resolved] = .array~new
  end

::method doExternal private
  expose externalNames types
  use arg text
  if text~abbrev("EXTERNAL") then kind = "EXTERNAL"
  else kind = "INTRINSIC"
  rest = text~substr(kind~length + 1)~strip
  if rest~left(1) = ":" then rest = rest~substr(3)~strip
  do name over self~splitList(rest)
    name = name~strip
    externalNames[name] = kind
    if \types~hasIndex(name) then types[name] = self~implicitType(name)
  end

::method doImplicit private
  expose implicitNone implicitMap
  use arg text
  rest = text~substr(9)~strip
  if rest~abbrev("NONE") then do
    implicitNone = .true
    return
  end
  do while rest \= ""
    type = ""
    select
      when rest~abbrev("DOUBLE PRECISION") | -
           rest~abbrev("DOUBLEPRECISION") then do
        type = "DOUBLE"
        if rest~abbrev("DOUBLEPRECISION") then rest = rest~substr(16)~strip
        else rest = rest~substr(17)~strip
      end
      when rest~abbrev("INTEGER") then do; type = "INTEGER"; rest = rest~substr(8)~strip; end
      when rest~abbrev("REAL") then do; type = "REAL"; rest = rest~substr(5)~strip; end
      when rest~abbrev("LOGICAL") then do; type = "LOGICAL"; rest = rest~substr(8)~strip; end
      when rest~abbrev("CHARACTER") then do; type = "CHARACTER"; rest = rest~substr(10)~strip; end
      when rest~abbrev("DOUBLE COMPLEX") | rest~abbrev("DOUBLECOMPLEX") then do
        type = "COMPLEX"
        if rest~abbrev("DOUBLECOMPLEX") then rest = rest~substr(14)~strip
        else rest = rest~substr(15)~strip
      end
      when rest~abbrev("COMPLEX") then do; type = "COMPLEX"; rest = rest~substr(8)~strip; end
      otherwise self~refuse("IMPLICIT_NOT_HERE:"rest~word(1))
    end
    if rest~left(1) = "*" then do
      /* CHARACTER*14(C) squeezed, or CHARACTER*14 (C) */
      rest = rest~substr(2)~strip
      if rest~left(1) = "(" then do
        close = self~matchingParen(rest, 1)
        rest = rest~substr(close + 1)~strip
      end
      else do
        j = 1
        do while j <= rest~length & rest~substr(j,1)~datatype("W")
          j = j + 1
        end
        rest = rest~substr(j)~strip
      end
    end
    if rest~left(1) = "(" & rest~substr(2, 4) = "KIND" then do
      close = self~matchingParen(rest, 1)
      rest = rest~substr(close + 1)~strip
    end
    if rest~left(1) \= "(" then self~refuse("IMPLICIT_NOT_HERE")
    close = self~matchingParen(rest, 1)
    ranges = rest~substr(2, close - 2)
    rest = rest~substr(close + 1)~strip
    if rest~left(1) = "," then rest = rest~substr(2)~strip
    do item over self~splitList(ranges)
      item = item~strip
      if item~pos("-") > 0 then do
        parse var item a "-" b
        do c = a~strip~c2d to b~strip~c2d
          implicitMap[d2c(c)] = type
        end
      end
      else implicitMap[item] = type
    end
  end

::method doSave private
  expose saveNames saveAllUnits commonSlots
  use arg text, unit
  rest = text~substr(5)~strip
  if rest~left(1) = ":" then rest = rest~substr(3)~strip
  if rest = "" then do
    saveAllUnits[unit] = 1
    return
  end
  do item over self~splitList(rest)
    item = item~strip
    if item~left(1) = "/" then do
      block = item~substr(2, item~length - 2)
      if commonSlots~hasIndex(block) then do
        do canonical over commonSlots[block]
          saveNames[unit":"canonical] = 1
        end
      end
    end
    else saveNames[unit":"item] = 1
  end


::method doParameter private
  expose vars types params dims
  use arg text
  rest = text~substr(10)~strip
  if rest~left(1) = "(" & self~matchingParen(rest, 1) = rest~length then -
    rest = rest~substr(2, rest~length - 2)
  do part over self~splitList(rest)
    eq = self~assignPos(part)
    if eq = 0 then self~refuse("PARAMETER_NOT_HERE:"part~strip)
    name = part~substr(1, eq - 1)~strip
    val = self~eval(part~substr(eq + 1)~strip)
    if \types~hasIndex(name) then types[name] = self~implicitType(name)
    if val~isA(.array) then do
      dims[name] = .array~of("1:"val~items)
      arr = .array~new
      do i = 1 to val~items
        arr[i] = val[i]
      end
      vars[self~resolve(name)] = arr
    end
    else vars[self~resolve(name)] = self~convert(val, types[name], name)
    params[name] = 1
  end

/* ---- storage by bytes (Claude points 1-2, REQ-00015825) ----
   One byte image per COMMON block / EQUIVALENCE group, laid
   out as the host-chosen platform lays it out. vars stays
   the working cache; syncStorage encodes entities whose
   cached value changed into the image, then decodes every
   entity back, so aliasing is by byte offset: a COMPLEX
   aliases two REALs, an array aliases its scalars, a
   CHARACTER aliases the integer holding its bytes. */

::method elementBytes private
  expose types kinds charLen platform
  use arg name
  type = self~typeOfName(name)
  select
    when type = "INTEGER" then do
      if kinds~hasIndex(name) then return kinds[name]
      return platform~integerSize
    end
    when type = "REAL" then return 4
    when type = "DOUBLE" then return 8
    when type = "COMPLEX" then do
      if kinds~hasIndex(name) & kinds[name] = 8 then return 16
      return 8
    end
    when type = "LOGICAL" then do
      if kinds~hasIndex(name) then return kinds[name]
      return 4
    end
    when type = "CHARACTER" then do
      if charLen~hasIndex(name) then -
        if charLen[name] \= .nil & charLen[name] > 0 then -
          return charLen[name]
      return 1
    end
    otherwise return 4
  end

::method entityCount private
  expose dims
  use arg name
  if \dims~hasIndex(name) then return 1
  n = 1
  do d over dims[name]
    parse var d lo ":" hi
    n = n * max(0, hi - lo + 1)
  end
  return n

::method entityBytes private
  use arg name
  return self~elementBytes(name) * self~entityCount(name)

::method registerStorage private
  expose vars types dims charLen kinds storageBlocks storageMap storageSnap dataNames storageOrder
  use arg unit, name, block, offset, group = "", anchorKey = ""
  if offset < 0 then self~refuse("STORAGE_NOT_HERE:negative-offset:"name)
  if \storageBlocks~hasIndex(block) then storageBlocks[block] = ""
  desc = .directory~new
  desc["name"] = name
  desc["block"] = block
  desc["offset"] = offset
  desc["type"] = self~typeOfName(name)
  desc["elem"] = self~elementBytes(name)
  desc["count"] = self~entityCount(name)
  if kinds~hasIndex(name) then desc["kind"] = kinds[name]
  else desc["kind"] = 0
  if charLen~hasIndex(name) then desc["clen"] = charLen[name]
  else desc["clen"] = 1
  desc["unit"] = unit
  desc["group"] = group
  desc["common"] = 0
  if group \= "" then desc["common"] = 1
  desc["anchorKey"] = anchorKey
  desc["anchorDelta"] = 0
  if anchorKey \= "" & storageMap~hasIndex(anchorKey) then -
    desc["anchorDelta"] = offset - storageMap[anchorKey]["offset"]
  key = unit":"name
  if storageMap~hasIndex(key) then do
    /* EQUIVALENCE group meets COMMON: migrate the whole
       group into the common block at the new offset */
    old = storageMap[key]
    if old["block"] \= block & block~abbrev("COMMON:") then do
      shift = offset - old["offset"]
      oldBlock = old["block"]
      do k2 over storageMap~allIndexes
        d2 = storageMap[k2]
        if d2["block"] = oldBlock & d2["unit"] = unit then do
          d2["block"] = block
          d2["anchorKey"] = key
          d2["anchorDelta"] = d2["offset"] - old["offset"]
          d2["offset"] = d2["offset"] + shift
          d2["group"] = group
        end
      end
    end
    else if old["block"] \= block & old["block"]~abbrev("COMMON:") then do
      /* COMMON first, EQUIVALENCE after: keep the common
         block and offset */
      desc["block"] = old["block"]
      desc["offset"] = old["offset"]
      desc["group"] = old["group"]
    end
  end
  if \storageMap~hasIndex(key) then storageOrder~append(key)
  storageMap[key] = desc
  /* A DATA value from this unit is initial image content.
     Anything else in the cache is a default or another
     unit's view: the image wins, never the cache. */
  if dataNames~hasIndex(unit":"name) & vars~hasIndex(name) then do
    self~encodeEntity(desc, vars[name])
    storageSnap[key] = self~copyValue(vars[name])
  end
  else do
    vars[name] = self~decodeEntity(desc)
    storageSnap[key] = self~copyValue(vars[name])
  end

::method copyValue private
  use arg v
  if v~isA(.array) then do
    out = .array~new
    do i = 1 to v~items
      out[i] = v[i]
    end
    return out
  end
  return v

::method sameValue private
  use arg a, b
  if a~isA(.array) | b~isA(.array) then do
    if \(a~isA(.array) & b~isA(.array)) then return .false
    if a~items \= b~items then return .false
    do i = 1 to a~items
      if \self~sameValue(a[i], b[i]) then return .false
    end
    return .true
  end
  if a~isA(.FtComplex) | b~isA(.FtComplex) then do
    if \(a~isA(.FtComplex) & b~isA(.FtComplex)) then return .false
    return a~re = b~re & a~im = b~im
  end
  return a = b

::method syncStorage private
  expose vars storageMap storageSnap types charLen kinds dims storageOrder unitStack
  if storageMap~items = 0 then return
  curUnit = 1
  if unitStack~items > 0 then do
    topKey = unitStack[unitStack~items]
    parse var topKey curUnit ":" .
  end
  /* COMMON layout follows the declarations, which may come
     after the COMMON statement: recompute offsets per unit
     and block in registration order */
  offsets = .directory~new
  do key over storageOrder
    desc = storageMap[key]
    if desc["block"]~abbrev("COMMON:") & desc["common"] = 1 then do
      gkey = desc["unit"]":"desc["block"]
      if \offsets~hasIndex(gkey) then offsets[gkey] = 0
      desc["offset"] = offsets[gkey]
      if types~hasIndex(desc["name"]) then do
        desc["elem"] = self~elementBytes(desc["name"])
        desc["count"] = self~entityCount(desc["name"])
      end
      offsets[gkey] = offsets[gkey] + desc["elem"] * desc["count"]
    end
  end
  do key over storageOrder
    desc = storageMap[key]
    if desc["common"] = 0 & desc["anchorKey"] \= "" & -
       storageMap~hasIndex(desc["anchorKey"]) then -
      desc["offset"] = storageMap[desc["anchorKey"]]["offset"] + -
        desc["anchorDelta"]
  end
  do key over storageMap~allIndexes
    desc = storageMap[key]
    if desc["unit"] \= curUnit then iterate
    /* a type declaration may follow the COMMON/EQUIVALENCE
       statement; the descriptor follows the declaration */
    if types~hasIndex(desc["name"]) then do
      desc["type"] = types[desc["name"]]
      desc["elem"] = self~elementBytes(desc["name"])
      desc["count"] = self~entityCount(desc["name"])
      if charLen~hasIndex(desc["name"]) then -
        desc["clen"] = charLen[desc["name"]]
    end
    name = desc["name"]
    if vars~hasIndex(name) & storageSnap~hasIndex(key) then do
      /* a declaration after COMMON can change the shape in
         the cache; the image wins until shapes agree */
      if vars[name]~isA(.array) = storageSnap[key]~isA(.array) & -
         \self~sameValue(vars[name], storageSnap[key]) then -
        self~encodeEntity(desc, vars[name])
    end
  end
  do key over storageMap~allIndexes
    desc = storageMap[key]
    if desc["unit"] \= curUnit then iterate
    vars[desc["name"]] = self~decodeEntity(desc)
    storageSnap[key] = self~copyValue(vars[desc["name"]])
  end

::method spliceBytes private
  expose storageBlocks
  use arg block, offset, bytes
  image = storageBlocks[block]
  need = offset + bytes~length
  if image~length < need then image = left(image, need, "00"x)
  image = image~substr(1, offset) || bytes || -
          image~substr(offset + bytes~length + 1)
  storageBlocks[block] = image

::method encodeEntity private
  use arg desc, val
  do i = 1 to desc["count"]
    if val~isA(.array) then do
      if i <= val~items & val~hasIndex(i) then elem = val[i]
      else elem = self~defaultValue(desc["type"], desc["name"])
    end
    else elem = val
    bytes = self~encodeValue(elem, desc)
    self~spliceBytes(desc["block"], -
      desc["offset"] + (i - 1) * desc["elem"], bytes)
  end

::method decodeEntity private
  expose storageBlocks
  use arg desc
  image = storageBlocks[desc["block"]]
  need = desc["offset"] + desc["count"] * desc["elem"]
  if image~length < need then image = left(image, need, "00"x)
  if desc["count"] = 1 & \self~isArrayName(desc["name"]) then do
    bytes = image~substr(desc["offset"] + 1, desc["elem"])
    return self~decodeValue(bytes, desc)
  end
  out = .array~new
  do i = 1 to desc["count"]
    bytes = image~substr(desc["offset"] + (i - 1) * desc["elem"] + 1, -
      desc["elem"])
    out[i] = self~decodeValue(bytes, desc)
  end
  return out

::method isArrayName private
  expose dims
  use arg name
  return dims~hasIndex(name)

::method encodeValue private
  expose platform
  use arg val, desc
  type = desc["type"]
  size = desc["elem"]
  select
    when type = "CHARACTER" then do
      text = val || ""
      if val~isA(.FtComplex) then text = ""
      return self~charBytes(left(text, size))
    end
    when type = "COMPLEX" then do
      half = size % 2
      if val~isA(.FtComplex) then do
        return self~packFloat(val~re, half) || self~packFloat(val~im, half)
      end
      if datatype(val, "N") then -
        return self~packFloat(val, half) || self~packFloat(0, half)
      return self~charBytes(left(val, size))
    end
    when type = "REAL" | type = "DOUBLE" then do
      if datatype(val, "N") then return self~packFloat(val, size)
      return self~charBytes(left(val, size))
    end
    otherwise do
      /* INTEGER / LOGICAL */
      if datatype(val, "N") then return self~intBytes(val, size)
      return self~charBytes(left(val, size))
    end
  end

::method decodeValue private
  expose platform
  use arg bytes, desc
  type = desc["type"]
  select
    when type = "CHARACTER" then return self~bytesChar(bytes)
    when type = "COMPLEX" then do
      half = bytes~length % 2
      return .FtComplex~new(self~unpackFloat(bytes~substr(1, half)), -
        self~unpackFloat(bytes~substr(half + 1, half)))
    end
    when type = "REAL" | type = "DOUBLE" then -
      return self~unpackFloat(bytes)
    when type = "LOGICAL" then return self~bytesInt(bytes) \= 0
    otherwise return self~bytesInt(bytes)
  end

::method intBytes private
  expose platform
  numeric digits 25
  use arg val, size
  v = trunc(val)
  if v < 0 then v = v + 256 ** size
  out = ""
  do size
    out = d2c(v // 256) || out
    v = v % 256
  end
  if platform~byteOrder = "LITTLE" then out = out~reverse
  return out

::method bytesInt private
  expose platform
  numeric digits 25
  use arg bytes
  if platform~byteOrder = "LITTLE" then bytes = bytes~reverse
  v = 0
  do i = 1 to bytes~length
    v = v * 256 + c2d(bytes~substr(i, 1))
  end
  if v >= 256 ** bytes~length / 2 then v = v - 256 ** bytes~length
  return v

::method packFloat private
  expose platform
  numeric digits 25
  use arg val, size
  if platform~realForm = "IBM" then return self~packIbm(val, size)
  /* IEEE 754 binary32 / binary64 */
  if size = 4 then do; expBits = 8; fracBits = 23; end
  else do; expBits = 11; fracBits = 52; end
  bias = 2 ** (expBits - 1) - 1
  sign = 0
  if val < 0 then do; sign = 1; val = -val; end
  if val = 0 then return self~intBytes(sign * 2 ** (size * 8 - 1), size)
  m = val + 0
  e = 0
  do while m >= 2
    m = m / 2; e = e + 1
  end
  do while m < 1
    m = m * 2; e = e - 1
  end
  frac = trunc((m - 1) * 2 ** fracBits + 0.5)
  if frac >= 2 ** fracBits then do; frac = 0; e = e + 1; end
  exp = e + bias
  if exp <= 0 then return self~intBytes(sign * 2 ** (size * 8 - 1), size)
  if exp >= 2 ** expBits - 1 then -
    self~refuse("REAL_OVERFLOW:"platform~name)
  bits = sign * 2 ** (size * 8 - 1) + exp * 2 ** fracBits + frac
  return self~intBytes(bits, size)

::method unpackFloat private
  expose platform
  numeric digits 25
  use arg bytes
  if platform~realForm = "IBM" then return self~unpackIbm(bytes)
  size = bytes~length
  if size = 4 then do; expBits = 8; fracBits = 23; end
  else do; expBits = 11; fracBits = 52; end
  bias = 2 ** (expBits - 1) - 1
  bits = self~bytesUint(bytes)
  sign = 1
  if bits >= 2 ** (size * 8 - 1) then do
    sign = -1
    bits = bits - 2 ** (size * 8 - 1)
  end
  exp = bits % 2 ** fracBits
  frac = bits // 2 ** fracBits
  if exp = 0 then return sign * (frac / 2 ** fracBits) * 2 ** (1 - bias)
  if exp >= 2 ** expBits - 1 then return 0
  return sign * (1 + frac / 2 ** fracBits) * 2 ** (exp - bias)

::method bytesUint private
  expose platform
  numeric digits 25
  use arg bytes
  if platform~byteOrder = "LITTLE" then bytes = bytes~reverse
  v = 0
  do i = 1 to bytes~length
    v = v * 256 + c2d(bytes~substr(i, 1))
  end
  return v

::method packIbm private
  /* IBM hexadecimal floating point: sign, 7-bit exponent
     base 16 biased 64, fraction 24 or 56 bits */
  numeric digits 25
  use arg val, size
  fracBits = size * 8 - 8
  sign = 0
  if val < 0 then do; sign = 1; val = -val; end
  if val = 0 then return copies("00"x, size)
  m = val + 0
  e = 0
  do while m >= 1
    m = m / 16; e = e + 1
  end
  do while m < 1 / 16
    m = m * 16; e = e - 1
  end
  frac = trunc(m * 2 ** fracBits + 0.5)
  if frac >= 2 ** fracBits then do
    frac = frac % 16; e = e + 1
  end
  exp = e + 64
  if exp < 0 | exp > 127 then self~refuse("REAL_OVERFLOW:s370")
  bits = sign * 2 ** (size * 8 - 1) + exp * 2 ** fracBits + frac
  return self~intBytes(bits, size)

::method unpackIbm private
  numeric digits 25
  use arg bytes
  size = bytes~length
  fracBits = size * 8 - 8
  bits = self~bytesUint(bytes)
  sign = 1
  if bits >= 2 ** (size * 8 - 1) then do
    sign = -1
    bits = bits - 2 ** (size * 8 - 1)
  end
  exp = bits % 2 ** fracBits
  frac = bits // 2 ** fracBits
  return sign * (frac / 2 ** fracBits) * 16 ** (exp - 64)

::method charBytes private
  expose platform
  use arg text
  if platform~charCode \= "EBCDIC" then return text
  out = ""
  do i = 1 to text~length
    out = out || d2c(self~ebcdicCode(text~substr(i, 1)))
  end
  return out

::method bytesChar private
  expose platform
  use arg bytes
  if platform~charCode \= "EBCDIC" then return bytes
  out = ""
  do i = 1 to bytes~length
    out = out || self~ebcdicChar(c2d(bytes~substr(i, 1)))
  end
  return out

::method ebcdicCode private
  use arg c
  select
    when c = " " then return 64
    when c >= "A" & c <= "I" then return 193 + c2d(c) - c2d("A")
    when c >= "J" & c <= "R" then return 209 + c2d(c) - c2d("J")
    when c >= "S" & c <= "Z" then return 226 + c2d(c) - c2d("S")
    when c >= "a" & c <= "i" then return 129 + c2d(c) - c2d("a")
    when c >= "j" & c <= "r" then return 145 + c2d(c) - c2d("j")
    when c >= "s" & c <= "z" then return 162 + c2d(c) - c2d("s")
    when c >= "0" & c <= "9" then return 240 + c2d(c) - c2d("0")
    otherwise do
      p = ". , + - * / ( ) = ' : ; ! ? $ % & _ < > # @"
      codes = "75 107 78 96 92 97 77 93 126 125 122 94 90 111 91 108 80 109 76 110 123 124"
      i = wordpos(c, p)
      if i > 0 then return word(codes, i)
      return 64
    end
  end

::method ebcdicChar private
  use arg code
  select
    when code = 64 then return " "
    when code >= 193 & code <= 201 then return d2c(c2d("A") + code - 193)
    when code >= 209 & code <= 217 then return d2c(c2d("J") + code - 209)
    when code >= 226 & code <= 233 then return d2c(c2d("S") + code - 226)
    when code >= 129 & code <= 137 then return d2c(c2d("a") + code - 129)
    when code >= 145 & code <= 153 then return d2c(c2d("j") + code - 145)
    when code >= 162 & code <= 169 then return d2c(c2d("s") + code - 162)
    when code >= 240 & code <= 249 then return d2c(c2d("0") + code - 240)
    otherwise do
      p = ". , + - * / ( ) = ' : ; ! ? $ % & _ < > # @"
      codes = "75 107 78 96 92 97 77 93 126 125 122 94 90 111 91 108 80 109 76 110 123 124"
      i = wordpos(code, codes)
      if i > 0 then return word(p, i)
      return " "
    end
  end


::method doCommon private
  expose vars types dims aliases commonSlots commonValues storageMap commonSeq
  use arg text, unit = 1
  commonSeq = commonSeq + 1
  stmtSeq = commonSeq
  rest = text~substr(7)~strip
  block = "BLANK"
  seen = .directory~new
  i = 1
  do while i <= length(rest)
    do while i <= length(rest) & (substr(rest, i, 1) = " " | substr(rest, i, 1) = ",")
      i = i + 1
    end
    if i > length(rest) then leave
    if substr(rest, i, 1) = "/" then do
      j = rest~pos("/", i + 1)
      block = rest~substr(i + 1, j - i - 1)~strip
      if block = "" then block = "BLANK"
      i = j + 1
      iterate
    end
    j = i
    do while j <= length(rest) & -
        substr(rest, j, 1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0
      j = j + 1
    end
    name = rest~substr(i, j - i)
    i = j
    entityDims = .nil
    do while i <= length(rest) & substr(rest, i, 1) = " "
      i = i + 1
    end
    if i <= length(rest) & substr(rest, i, 1) = "(" then do
      close = self~matchingParen(rest, i)
      entityDims = self~parseDims(rest~substr(i + 1, close - i - 1))
      i = close + 1
    end
    if \types~hasIndex(name) then types[name] = self~implicitType(name)
    if entityDims \= .nil then dims[name] = entityDims
    /* storage by bytes: the entity sits at a byte offset in
       the block image; another unit's layout over the same
       bytes aliases exactly as the platform lays it out */
    if \seen~hasIndex(block) then seen[block] = 0
    offset = seen[block]
    seen[block] = offset + self~entityBytes(name)
    if \commonSlots~hasIndex(block) then commonSlots[block] = .array~new
    commonSlots[block]~append(name)
    self~registerStorage(unit, name, "COMMON:"block, offset, unit":"block":"stmtSeq)
  end
  self~syncStorage

::method doEquiv private
  expose vars types dims aliases storageMap storageBlocks equivSeq
  use arg text, unit = 1
  rest = text~substr(12)~strip
  i = 1
  do while i <= length(rest)
    do while i <= length(rest) & (substr(rest, i, 1) = " " | substr(rest, i, 1) = ",")
      i = i + 1
    end
    if i > length(rest) then leave
    if substr(rest, i, 1) \= "(" then self~refuse("EQUIVALENCE_NOT_HERE")
    close = self~matchingParen(rest, i)
    group = rest~substr(i + 1, close - i - 1)
    i = close + 1
    /* each item: name with optional subscript giving its
       byte offset inside the entity */
    items = .array~new
    do item over self~splitList(group)
      item = item~strip
      name = item
      byteOff = 0
      pp = item~pos("(")
      if pp > 0 then do
        name = item~substr(1, pp - 1)~strip
        subs = item~substr(pp + 1, item~length - pp - 1)
        if \types~hasIndex(name) then types[name] = self~implicitType(name)
        idxVals = .array~new
        do part over self~splitList(subs)
          idxVals~append(self~eval(part~strip))
        end
        byteOff = (self~flatIndex(name, idxVals) - 1) * self~elementBytes(name)
      end
      if \types~hasIndex(name) then types[name] = self~implicitType(name)
      d = .directory~new
      d["name"] = name
      d["off"] = byteOff
      items~append(d)
    end
    /* anchor: the byte position all items share. An entity
       starts at anchor minus its item offset. */
    block = ""
    anchor = 0
    anchorKey = ""
    do d over items
      key = unit":"d["name"]
      if storageMap~hasIndex(key) then do
        block = storageMap[key]["block"]
        anchor = storageMap[key]["offset"] + d["off"]
        anchorKey = key
        leave
      end
    end
    if block = "" then do
      equivSeq = equivSeq + 1
      block = "EQUIV:"equivSeq
      do d over items
        if d["off"] > anchor then anchor = d["off"]
      end
    end
    do d over items
      self~registerStorage(unit, d["name"], block, anchor - d["off"], "", anchorKey)
    end
  end
  self~syncStorage

::method doData private
  expose vars types dims dataNames inData params
  use arg text, unit
  rest = text~substr(5)~strip
  do while rest \= ""
    slash = self~findSlash(rest)
    if slash = 0 then self~refuse("DATA_NOT_HERE:"rest~left(50))
    namesText = rest~substr(1, slash - 1)~strip
    rest2 = rest~substr(slash + 1)
    slash2 = self~findSlash(rest2)
    if slash2 = 0 then self~refuse("DATA_NOT_HERE:"rest~left(50))
    valuesText = rest2~substr(1, slash2 - 1)~strip
    rest = rest2~substr(slash2 + 1)~strip
    if rest~left(1) = "," then rest = rest~substr(2)~strip
    targets = .array~new
    do item over self~expandItems(namesText)
      item = item~strip
      if item~pos("(") = 0 & dims~hasIndex(item) then do
        do t over self~elementTargets(item)
          targets~append(t)
        end
      end
      else targets~append(item)
      base = item
      p = base~pos("(")
      if p > 0 then base = base~substr(1, p - 1)
      dataNames[unit":"base~strip] = 1
    end
    values = .array~new
    do item over self~splitList(valuesText)
      item = item~strip
      star = self~findOp(item, "*")
      leftStar = ""
      if star > 1 then leftStar = item~substr(1, star - 1)~strip
      if star > 1 & (leftStar~datatype("W") | params~hasIndex(leftStar)) then do
        n = self~eval(leftStar)
        v = self~eval(item~substr(star + 1)~strip)
        do n
          values~append(v)
        end
      end
      else values~append(self~eval(item))
    end
    if values~items < targets~items then self~refuse("DATA_TOO_FEW_VALUES")
    inData = 1
    do i = 1 to targets~items
      self~storeTarget(targets[i], values[i])
    end
    inData = 0
  end

::method findSlash private
  use arg text
  inq = 0
  q = ""
  depth = 0
  i = 1
  do while i <= length(text)
    c = substr(text, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do; inq = 1; q = c; end
    else if inq = 1 & c = q then do
      if substr(text, i+1, 1) = q then i = i + 1
      else inq = 0
    end
    else if inq = 0 then do
      if c = "(" then depth = depth + 1
      if c = ")" then depth = depth - 1
      if c = "/" & depth = 0 then return i
    end
    i = i + 1
  end
  return 0


/* ---- devices, clock, freeze/thaw (Claude points 5-7) ---- */

::method registerDevice
  /* Host act: name a record store the program may OPEN.
     FILE= names a registered device, never a host path. */
  expose devices
  use arg name, device
  devices[name~translate] = device
  return device

::method freeze
  /* Snapshot at a stopped statement boundary, as a string
     the host may keep. Corruption is detected on thaw;
     this is not authentication. */
  expose vars units storageBlocks steps output sourceText unitDevice
  out = "FT-FREEZE/1" || "0A"x
  out = out || self~freezeField("source", sourceText)
  out = out || self~freezeField("steps", steps)
  out = out || self~freezeField("output", output)
  do name over vars~allIndexes
    out = out || self~freezeField("var:"name, self~freezeValue(vars[name]))
  end
  do unit over units~allIndexes
    out = out || self~freezeField("unit:"unit, units[unit])
  end
  do unit over unitDevice~allIndexes
    out = out || self~freezeField("device:"unit, unitDevice[unit])
  end
  do block over storageBlocks~allIndexes
    out = out || self~freezeField("storage:"block, storageBlocks[block])
  end
  out = out || "checksum:"self~freezeChecksum(out) || "0A"x
  return out

::method freezeField private
  use arg name, value
  return name~length":"name":"value~length":" || value || "0A"x

::method freezeValue private
  use arg v
  if v~isA(.array) then do
    out = "A"v~items
    do i = 1 to v~items
      if v~hasIndex(i) then out = out"|"self~freezeScalar(v[i])
      else out = out"|N0"
    end
    return out
  end
  return "S"self~freezeScalar(v)

::method freezeScalar private
  use arg v
  if v~isA(.FtComplex) then return "C"v~re","v~im
  if datatype(v, "N") then return "N"v
  return "T"v~length":"v

::method freezeChecksum private
  numeric digits 18
  use arg text
  sum = 0
  do i = 1 to text~length
    sum = (sum + c2d(text~substr(i, 1)) * i) // 4294967296
  end
  return sum

::method thaw
  expose frozenState
  use arg text
  if \text~abbrev("FT-FREEZE/1") then -
    raise user FREEZE_NOT_HERE additional ("FREEZE_NOT_HERE:bad-header")
  if text~right(1) = "0A"x then text = text~substr(1, text~length - 1)
  nl = text~lastPos("0A"x)
  tail = text~substr(nl + 1)~strip
  if \tail~abbrev("checksum:") then -
    raise user FREEZE_NOT_HERE additional ("FREEZE_NOT_HERE:no-checksum")
  body = text~substr(1, nl)
  if self~freezeChecksum(body) \= tail~substr(10) then -
    raise user FREEZE_NOT_HERE additional ("FREEZE_NOT_HERE:checksum")
  state = .directory~new
  state["vars"] = .directory~new
  state["units"] = .directory~new
  state["devices"] = .directory~new
  state["storage"] = .directory~new
  pos = text~pos("0A"x) + 1
  do while pos < nl
    colon = text~pos(":", pos)
    nameLen = text~substr(pos, colon - pos)
    if \nameLen~datatype("W") then -
      raise user FREEZE_NOT_HERE additional ("FREEZE_NOT_HERE:field")
    name = text~substr(colon + 1, nameLen)
    colon = colon + 1 + nameLen
    colon2 = text~pos(":", colon + 1)
    len = text~substr(colon + 1, colon2 - colon - 1)
    if \len~datatype("W") then -
      raise user FREEZE_NOT_HERE additional ("FREEZE_NOT_HERE:field")
    value = text~substr(colon2 + 1, len)
    pos = colon2 + 1 + len + 1
    select
      when name = "source" then state["source"] = value
      when name = "steps" then state["steps"] = value
      when name = "output" then state["output"] = value
      when name~abbrev("var:") then -
        state["vars"][name~substr(5)] = self~thawValue(value)
      when name~abbrev("unit:") then state["units"][name~substr(6)] = value
      when name~abbrev("device:") then -
        state["devices"][name~substr(8)] = value
      when name~abbrev("storage:") then -
        state["storage"][name~substr(9)] = value
      otherwise raise syntax 99.941 additional ("FREEZE_NOT_HERE:field:"name)
    end
  end
  frozenState = state
  return self

::method thawValue private
  use arg text
  if text~left(1) = "S" then return self~thawScalar(text~substr(2))
  /* A<count>|scalar|scalar... */
  bar = text~pos("|")
  count = text~substr(2, bar - 2)
  out = .array~new
  rest = text~substr(bar + 1)
  do i = 1 to count
    if i < count then do
      /* scalar may be T<len>:text containing | */
      if rest~left(1) = "T" then do
        colon = rest~pos(":")
        len = rest~substr(2, colon - 2)
        item = rest~substr(1, colon + len)
        rest = rest~substr(colon + len + 2)
      end
      else do
        bar = rest~pos("|")
        item = rest~substr(1, bar - 1)
        rest = rest~substr(bar + 1)
      end
    end
    else item = rest
    out[i] = self~thawScalar(item)
  end
  return out

::method thawScalar private
  use arg text
  select
    when text~left(1) = "N" then return text~substr(2) + 0
    when text~left(1) = "C" then do
      parse var text . re "," im
      return .FtComplex~new(re, im)
    end
    when text~left(1) = "T" then do
      colon = text~pos(":")
      return text~substr(colon + 1)
    end
    otherwise raise user FREEZE_NOT_HERE additional ("FREEZE_NOT_HERE:value")
  end

::method resumeRun
  /* Deterministic replay to the frozen step, inject the
     frozen state there, and continue. The engine is
     deterministic (fixed clock, registered devices), so
     replay reaches the same boundary. */
  expose frozenState resumeStep stopAt
  if frozenState == .nil then -
    raise user FREEZE_NOT_HERE additional ("FREEZE_NOT_HERE:nothing-thawed")
  resumeStep = frozenState["steps"]
  stopAt = 0
  resumeResult = self~run(frozenState["source"])
  return resumeResult

::method injectFrozen private
  expose frozenState vars units storageBlocks storageSnap output unitDevice
  vars = frozenState["vars"]
  units = frozenState["units"]
  storageBlocks = frozenState["storage"]
  unitDevice = frozenState["devices"]
  output = frozenState["output"]
  storageSnap = .directory~new


::method doClock private
  expose clock
  use arg name, argsText
  now = clock~now
  parts = .array~new
  if argsText~strip \= "" then parts = self~splitList(argsText)
  select
    when name = "DATE_AND_TIME" then do
      positional = .array~of("DATE", "TIME", "ZONE", "VALUES")
      pi = 0
      do part over parts
        part = part~strip
        eq = self~assignPos(part)
        if eq > 0 then do
          key = part~substr(1, eq - 1)~strip
          target = part~substr(eq + 1)~strip
        end
        else do
          pi = pi + 1
          key = positional[pi]
          target = part
        end
        select
          when key = "DATE" then self~storeTarget(target, -
            right(now["year"], 4, "0") || right(now["month"], 2, "0") || -
            right(now["day"], 2, "0"))
          when key = "TIME" then self~storeTarget(target, -
            right(now["hour"], 2, "0") || right(now["minute"], 2, "0") || -
            right(now["second"], 2, "0") || "." || -
            right(now["millisecond"], 3, "0"))
          when key = "ZONE" then self~storeTarget(target, "+0000")
          when key = "VALUES" then do
            vals = .array~of(now["year"], now["month"], now["day"], 0, -
              now["hour"], now["minute"], now["second"], -
              now["millisecond"])
            do i = 1 to 8
              self~storeTarget(target"("i")", vals[i])
            end
          end
          otherwise self~refuse("CLOCK_NOT_HERE:DATE_AND_TIME:"key)
        end
      end
    end
    when name = "SYSTEM_CLOCK" then do
      count = ((now["hour"] * 60 + now["minute"]) * 60 + -
        now["second"]) * 1000 + now["millisecond"]
      positional = .array~of("COUNT", "COUNT_RATE", "COUNT_MAX")
      pi = 0
      do part over parts
        part = part~strip
        eq = self~assignPos(part)
        if eq > 0 then do
          key = part~substr(1, eq - 1)~strip
          target = part~substr(eq + 1)~strip
        end
        else do
          pi = pi + 1
          key = positional[pi]
          target = part
        end
        select
          when key = "COUNT" then self~storeTarget(target, count)
          when key = "COUNT_RATE" then self~storeTarget(target, 1000)
          when key = "COUNT_MAX" then -
            self~storeTarget(target, 2147483647)
          otherwise self~refuse("CLOCK_NOT_HERE:SYSTEM_CLOCK:"key)
        end
      end
    end
    when name = "CPU_TIME" then do
      if parts~items \= 1 then self~refuse("ARG_COUNT:CPU_TIME")
      secs = now["hour"] * 3600 + now["minute"] * 60 + -
        now["second"] + now["millisecond"] / 1000
      self~storeTarget(parts[1]~strip, secs)
    end
  end

/* ---- ENTRY spec, NAMELIST (Claude point 4) ---- */

::method executeEntrySpec private
  /* An ENTRY call must see the host unit's specification
     part, which sits before the ENTRY statement. DATA is
     skipped when saved values were restored, so statics
     are not reinitialised. */
  expose code saveValues
  use arg info
  if \info~hasIndex("hostPc") then return
  restored = 0
  do key over saveValues~allIndexes
    parse var key u ":" nm
    if u = info["unit"] then restored = 1
  end
  do i = info["hostPc"] + 1 to info["pc"] - 1
    kind = code[i]["kind"]
    if wordpos(kind, "DECL DIMENSION COMMON EQUIV PARAMETER " || -
        "IMPLICIT SAVE NAMELIST USE EXTERNAL INTRINSIC FORMAT") > 0 then -
      self~execute(i, i)
    else if kind = "DATA" & \restored then self~execute(i, i)
  end

::method doNamelist private
  expose namelists
  use arg text, unitIdx
  rest = text~substr(9)~strip
  do while rest~left(1) = "/"
    close = rest~pos("/", 2)
    if close = 0 then self~refuse("NAMELIST_NOT_HERE:"text)
    group = rest~substr(2, close - 2)~strip
    rest = rest~substr(close + 1)~strip
    /* variable list runs to the next group or end */
    nextSlash = rest~pos("/")
    if nextSlash > 0 then do
      varsText = rest~substr(1, nextSlash - 1)
      rest = rest~substr(nextSlash)
    end
    else do
      varsText = rest
      rest = ""
    end
    names = .array~new
    do part over self~splitList(varsText)
      names~append(part~strip)
    end
    namelists[unitIdx":"group] = names
  end

::method namelistNames private
  expose namelists
  use arg group, unitIdx
  if namelists~hasIndex(unitIdx":"group) then -
    return namelists[unitIdx":"group]
  self~refuse("NAMELIST_NOT_HERE:"group)

::method namelistLine private
  expose vars dims
  use arg group, unitIdx
  names = self~namelistNames(group, unitIdx)
  parts = .array~new
  do name over names
    if dims~hasIndex(name) then do
      vals = self~arrayValues(name)
      rendered = .array~new
      do v over vals
        rendered~append(self~formatListValue(v, self~typeOfName(name)))
      end
      parts~append(name"="self~joinWith(rendered, ", "))
    end
    else do
      v = self~eval(name)
      if self~typeOfName(name) = "CHARACTER" then -
        parts~append(name"='"v"'")
      else parts~append(name"="self~formatListValue(v, self~typeOfName(name)))
    end
  end
  return "&"group" "self~joinWith(parts, ", ")" /"

::method joinWith private
  use arg parts, sep
  out = ""
  do i = 1 to parts~items
    if i > 1 then out = out || sep
    out = out || parts[i]
  end
  return out


::method doAssignStmt private
  use arg text
  rest = text~substr(7)~strip
  j = 1
  do while j <= rest~length & rest~substr(j, 1)~datatype("W")
    j = j + 1
  end
  lab = rest~substr(1, j - 1)
  rest = rest~substr(j)~strip
  if rest~abbrev("TO") then rest = rest~substr(3)~strip
  self~storeScalar(rest~word(1), lab)

::method directOffset private
  expose unitRecl
  use arg unit, recText
  if \unitRecl~hasIndex(unit) then -
    self~refuse("DIRECT_NOT_HERE:no-recl:"unit)
  recl = self~eval(unitRecl[unit])
  rec = self~eval(recText)
  if rec < 1 then self~refuse("DIRECT_NOT_HERE:rec:"rec)
  return (rec - 1) * recl

::method spliceUnit private
  expose units
  use arg unit, offset, bytes
  if \units~hasIndex(unit) then units[unit] = ""
  image = units[unit]
  need = offset + bytes~length
  if image~length < need then image = left(image, need, "00"x)
  units[unit] = image~substr(1, offset) || bytes || -
    image~substr(offset + bytes~length + 1)

::method doInquire private
  expose units unitOpen unitFile unitForm unitAccess unitBlank unitRecl unitPos devices
  use arg text, stmt
  rest = text~substr(8)~strip
  if rest~left(1) \= "(" then self~refuse("INQUIRE_NOT_HERE")
  close = self~matchingParen(rest, 1)
  body = rest~substr(2, close - 2)
  unit = ""
  fileName = ""
  specs = .directory~new
  do part over self~splitList(body)
    part = part~strip
    eq = self~assignPos(part)
    if eq = 0 then unit = part
    else do
      key = part~substr(1, eq - 1)~strip
      val = part~substr(eq + 1)~strip
      if key = "UNIT" then unit = val
      else if key = "FILE" then fileName = val
      else specs[key] = val
    end
  end
  if fileName \= "" then do
    fv = fileName
    if fv~left(1) = "'" | fv~left(1) = '"' then -
      fv = fv~substr(2, fv~length - 2)
    else fv = self~eval(fv)
    fileName = fv~strip
    /* find unit opened on this modelled file */
    unit = ""
    do u over unitFile~allIndexes
      if unitFile[u] = fileName then unit = u
    end
  end
  if unit \= "" then unit = self~resolveUnit(unit)
  opened = 0
  if unit \= "" & unitOpen~hasIndex(unit) then opened = unitOpen[unit]
  exists = opened
  if fileName \= "" & devices~hasIndex(fileName~translate) then exists = 1
  if unit = "5" | unit = "6" | unit = "0" then do
    opened = 1; exists = 1
  end
  access = "SEQUENTIAL"
  if unit \= "" & unitAccess~hasIndex(unit) then access = unitAccess[unit]
  form = "FORMATTED"
  if unit \= "" & unitForm~hasIndex(unit) then form = unitForm[unit]
  else if access = "DIRECT" then form = "UNFORMATTED"
  blank = "NULL"
  if unit \= "" & unitBlank~hasIndex(unit) then blank = unitBlank[unit]
  do key over specs~allIndexes
    target = specs[key]
    select
      when key = "EXIST" then self~storeTarget(target, exists)
      when key = "OPENED" then self~storeTarget(target, opened)
      when key = "NUMBER" then do
        if opened then self~storeTarget(target, unit)
        else self~storeTarget(target, -1)
      end
      when key = "NAMED" then do
        if unit \= "" & unitFile~hasIndex(unit) then -
          self~storeTarget(target, 1)
        else self~storeTarget(target, 0)
      end
      when key = "NAME" then do
        if unit \= "" & unitFile~hasIndex(unit) then -
          self~storeTarget(target, unitFile[unit])
        else self~storeTarget(target, " ")
      end
      when key = "ACCESS" then self~storeTarget(target, access)
      when key = "SEQUENTIAL" then do
        if access = "SEQUENTIAL" then self~storeTarget(target, "YES")
        else self~storeTarget(target, "NO")
      end
      when key = "DIRECT" then do
        if access = "DIRECT" then self~storeTarget(target, "YES")
        else self~storeTarget(target, "NO")
      end
      when key = "FORM" then self~storeTarget(target, form)
      when key = "FORMATTED" then do
        if form = "FORMATTED" then self~storeTarget(target, "YES")
        else self~storeTarget(target, "NO")
      end
      when key = "UNFORMATTED" then do
        if form = "UNFORMATTED" then self~storeTarget(target, "YES")
        else self~storeTarget(target, "NO")
      end
      when key = "BLANK" then self~storeTarget(target, blank)
      when key = "RECL" then do
        if unit \= "" & unitRecl~hasIndex(unit) then -
          self~storeTarget(target, self~eval(unitRecl[unit]))
        else self~storeTarget(target, 0)
      end
      when key = "NEXTREC" then do
        if access = "DIRECT" & unit \= "" & unitRecl~hasIndex(unit) then do
          recl = self~eval(unitRecl[unit])
          pos = 1
          if unitPos~hasIndex(unit) then pos = unitPos[unit]
          self~storeTarget(target, (pos - 1) % recl + 1)
        end
        else self~storeTarget(target, 0)
      end
      when key = "IOSTAT" then self~storeTarget(target, 0)
      when key = "ERR" then nop
      otherwise self~refuse("INQUIRE_NOT_HERE:"key)
    end
  end
  return .nil

::method doOpen private
  expose unitConvert unitForm units unitPos devices unitDevice unitAccess unitRecl unitOpen unitFile unitBlank
  use arg text
  rest = text~substr(5)~strip
  if rest~left(1) \= "(" then self~refuse("OPEN_NOT_HERE")
  close = self~matchingParen(rest, 1)
  body = rest~substr(2, close - 2)
  unit = ""
  fileDevice = ""
  specs = .directory~new
  do part over self~splitList(body)
    part = part~strip
    eq = self~assignPos(part)
    if eq = 0 then unit = part
    else do
      key = part~substr(1, eq - 1)~strip
      val = part~substr(eq + 1)~strip
      if val~left(1) = "'" | val~left(1) = '"' then -
        val = val~substr(2, val~length - 2)
      if key = "UNIT" then unit = val
      else specs[key] = val
    end
  end
  if unit = "" then self~refuse("OPEN_NOT_HERE")
  unit = self~resolveUnit(unit)
  do key over specs~allIndexes
    val = specs[key]
    select
      when key = "FILE" then do
        fv = val
        if fv~left(1) = "'" | fv~left(1) = '"' then -
          fv = fv~substr(2, fv~length - 2)
        else if fv~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 then -
          fv = self~eval(fv)
        fv = fv~strip
        if devices~hasIndex(fv~translate) then fileDevice = fv~translate
        else if fv~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.-") = 0 & -
                fv~pos("/") = 0 & fv~pos("..") = 0 then do
          /* modelled file: an in-memory record store under
             this name, never a host path */
          devices[fv~translate] = .FtMemoryDevice~new("")
          fileDevice = fv~translate
        end
        else self~refuse("OPEN_DEVICE_NOT_HERE:"fv)
        unitFile[unit] = fv
      end
      when key = "CONVERT" then unitConvert[unit] = val~translate
      when key = "FORM" then do
        if wordpos(val~translate, "FORMATTED UNFORMATTED") = 0 then -
          self~refuse("OPEN_FORM_NOT_HERE:"val)
        unitForm[unit] = val~translate
      end
      when key = "ACCESS" then do
        if wordpos(val~translate, "SEQUENTIAL DIRECT") = 0 then -
          self~refuse("OPEN_ACCESS_NOT_HERE:"val)
        unitAccess[unit] = val~translate
      end
      when key = "RECL" then unitRecl[unit] = val
      when key = "BLANK" then do
        if wordpos(val~translate, "NULL ZERO") = 0 then -
          self~refuse("OPEN_SPEC_NOT_HERE:BLANK="val)
        unitBlank[unit] = val~translate
      end
      when key = "STATUS" then do
        if wordpos(val~translate, "UNKNOWN SCRATCH OLD NEW REPLACE") = 0 then -
          self~refuse("OPEN_STATUS_NOT_HERE:"val)
      end
      when key = "ACTION" then do
        if wordpos(val~translate, "READ WRITE READWRITE") = 0 then -
          self~refuse("OPEN_ACTION_NOT_HERE:"val)
      end
      when key = "ERR" then nop
      when key = "IOSTAT" then self~storeTarget(val, 0)
      otherwise self~refuse("OPEN_SPEC_NOT_HERE:"key)
    end
  end
  if fileDevice \= "" then do
    unitDevice[unit] = fileDevice
    units[unit] = devices[fileDevice]~content
  end
  else if \units~hasIndex(unit) then units[unit] = ""
  unitPos[unit] = 1
  unitOpen[unit] = 1

::method doClose private
  expose unitConvert unitPos units devices unitDevice unitOpen unitFile
  use arg text
  rest = text~substr(6)~strip
  if rest~left(1) = "(" then do
    close = self~matchingParen(rest, 1)
    body = rest~substr(2, close - 2)
    unit = self~splitList(body)[1]~strip
    eq = self~assignPos(unit)
    if eq > 0 then unit = unit~substr(eq + 1)~strip
    do part over self~splitList(body)
      eq = self~assignPos(part)
      if eq > 0 & part~substr(1, max(0, eq - 1))~strip \= "UNIT" & -
         part~substr(1, max(0, eq - 1))~strip \= "STATUS" then -
        self~refuse("CLOSE_SPEC_NOT_HERE:"part~substr(1, eq - 1)~strip)
    end
  end
  else unit = rest~word(1)
  if unitDevice~hasIndex(unit) then do
    devName = unitDevice[unit]
    if devices~hasIndex(devName) & units~hasIndex(unit) then -
      devices[devName]~content = units[unit]
    unitDevice~remove(unit)
  end
  if unitConvert~hasIndex(unit) then unitConvert~remove(unit)
  unit = self~resolveUnit(unit)
  unitPos[unit] = 1
  unitOpen[unit] = 0

::method doRewind private
  expose unitPos unitRecords units
  use arg text
  verb = "REWIND"
  if text~abbrev("BACKSPACE") then verb = "BACKSPACE"
  if text~abbrev("ENDFILE") then verb = "ENDFILE"
  rest = text~substr(verb~length + 1)~strip
  if rest~left(1) = "(" then do
    close = self~matchingParen(rest, 1)
    unit = self~splitList(rest~substr(2, close - 2))[1]~strip
    eq = self~assignPos(unit)
    if eq > 0 then unit = unit~substr(eq + 1)~strip
  end
  else unit = rest~word(1)
  unit = self~resolveUnit(unit)
  if verb = "BACKSPACE" then do
    pos = 1
    if unitPos~hasIndex(unit) then pos = unitPos[unit]
    if unitRecords~hasIndex(unit) then do
      acc = 1
      prev = 1
      do len over unitRecords[unit]
        if acc >= pos then leave
        prev = acc
        acc = acc + len
      end
      unitPos[unit] = prev
    end
    else unitPos[unit] = 1
    return
  end
  unitPos[unit] = 1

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
  expose units dialect unitRecords unitRecl
  use arg unit, list, recText = ""
  if \units~hasIndex(unit) then units[unit] = ""
  order = self~effectiveOrder(unit)
  d = dialect
  if order \= dialect~byteOrder then do
    opts = .directory~new
    opts["BYTEORDER"] = order
    d = .FtDialect~new(opts)
  end
  payload = ""
  do item over self~expandItems(list)
    item = item~strip
    if item~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 & -
       self~exprType(item) \= "CHARACTER" then do
      vals = self~eval(item)
      if vals~isA(.array) then do
        do v over vals
          payload = payload || self~packValue(d, v, self~exprType(item))
        end
        iterate
      end
    end
    payload = payload || self~packValue(d, self~eval(item), self~exprType(item))
  end
  if recText \= "" then do
    recl = self~eval(unitRecl[unit])
    self~spliceUnit(unit, self~directOffset(unit, recText), -
      left(payload, recl, "00"x))
    return
  end
  lenb = d~packInteger(length(payload), 4)
  units[unit] = units[unit] || lenb || payload || lenb
  if \unitRecords~hasIndex(unit) then unitRecords[unit] = .array~new
  unitRecords[unit]~append(length(payload) + 8)

::method packValue private
  use arg d, val, type
  select
    when type = "COMPLEX" then do
      z = self~toComplex(val)
      return d~packReal(z~re, 4) || d~packReal(z~im, 4)
    end
    when type = "REAL" then return d~packReal(val, 4)
    when type = "DOUBLE" then return d~packReal(val, 8)
    when type = "CHARACTER" then return val
    otherwise return d~packInteger(val, d~integerBytes)
  end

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
    else if inq = 0 & c~datatype("W") & cur~strip = "" then do
      /* Hollerith: nH plus n characters, commas included */
      j = i
      do while j <= length(text) & substr(text, j, 1)~datatype("W")
        j = j + 1
      end
      if substr(text, j, 1) = "H" then do
        n = substr(text, i, j - i)
        cur = cur || substr(text, i, j - i + 1 + n)
        i = j + n
      end
      else cur = cur || c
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



::method parseFormat private
  /* expand a format into descriptor directories */
  expose formatReversion
  use arg fmt
  fmt = fmt~strip
  if fmt~left(1) = "(" & self~matchingParen(fmt, 1) = fmt~length then -
    fmt = fmt~substr(2, fmt~length - 2)
  out = .array~new
  formatReversion = 1
  do item over self~splitList(fmt)
    if item~pos("(") > 0 & item~left(1) \= "'" then -
      formatReversion = out~items + 1
    self~parseFormatItem(item~strip, out)
  end
  return out

::method parseFormatItem private
  use arg item, out
  item = item~strip
  if item = "" then return
  /* slash and colon may be glued to neighbours: I5/I5, I5: */
  if item = "/" then do
    d = .directory~new; d["kind"] = "SLASH"; out~append(d)
    return
  end
  if item~pos("/") > 0 & item~left(1) \= "'" & item~left(1) \= '"' then do
    /* slash only at paren depth 0, outside quotes */
    parts = .array~new
    cur = ""; depth = 0; inq = 0; q = ""
    do ci = 1 to item~length
      c = item~substr(ci, 1)
      if inq = 0 & (c = "'" | c = '"') then do; inq = 1; q = c; end
      else if inq = 1 & c = q then inq = 0
      else if inq = 0 & c = "(" then depth = depth + 1
      else if inq = 0 & c = ")" then depth = depth - 1
      if inq = 0 & depth = 0 & c = "/" then do
        parts~append(cur); cur = ""
      end
      else cur = cur || c
    end
    parts~append(cur)
    if parts~items > 1 then do
      do part over parts
        self~parseFormatItem(part, out)
        d = .directory~new; d["kind"] = "SLASH"; out~append(d)
      end
      out~remove(out~items)
      return
    end
  end
  if item~right(1) = ":" & item~length > 1 then do
    self~parseFormatItem(item~substr(1, item~length - 1), out)
    d = .directory~new; d["kind"] = "COLON"; out~append(d)
    return
  end
  if item = ":" then do
    d = .directory~new; d["kind"] = "COLON"; out~append(d)
    return
  end
  if item~left(1) = "'" | item~left(1) = '"' then do
    q = item~left(1)
    d = .directory~new
    d["kind"] = "LITERAL"
    d["text"] = item~substr(2, item~length - 2)~changeStr(q||q, q)
    out~append(d)
    return
  end
  /* repeat count */
  repeat = 1
  scaleSign = 1
  if (item~left(1) = "-" | item~left(1) = "+") & item~right(1) = "P" then do
    if item~left(1) = "-" then scaleSign = -1
    item = item~substr(2)
  end
  i = 1
  do while i <= length(item) & substr(item, i, 1)~datatype("W")
    i = i + 1
  end
  if i > 1 then do
    repeat = item~substr(1, i - 1)
    rest = item~substr(i)
  end
  else rest = item
  if rest~left(1) = "(" then do
    if rest~length < 2 then self~refuse("FORMAT_NOT_HERE:"item)
    inner = rest~substr(2, rest~length - 2)
    do repeat
      do sub over self~splitList(inner)
        self~parseFormatItem(sub~strip, out)
      end
    end
    return
  end
  if rest~left(1) = "H" & i > 1 then do
    d = .directory~new
    d["kind"] = "LITERAL"
    d["text"] = rest~substr(2, repeat)
    out~append(d)
    return
  end
  if rest~abbrev("SP") | rest~abbrev("SS") then do
    d = .directory~new; d["kind"] = rest~left(2); out~append(d)
    return
  end
  if rest = "S" | rest~abbrev("BN") | rest~abbrev("BZ") then return
  if rest~left(1) = "P" then do
    d = .directory~new
    d["kind"] = "P"
    d["scale"] = scaleSign * repeat
    out~append(d)
    if rest~length > 1 then -
      self~parseFormatItem(rest~substr(2), out)
    return
  end
  kind = rest~left(1)
  spec = rest~substr(2)
  if rest~abbrev("ES") | rest~abbrev("EN") then do
    kind = rest~left(2)
    spec = rest~substr(3)
    if kind = "EN" then self~refuse("FORMAT_NOT_HERE:EN")
  end
  if wordpos(kind, "I F E ES D G A L X T B O Z") = 0 then -
    self~refuse("FORMAT_NOT_HERE:"kind)
  if kind = "T" & spec~left(1) = "R" then do
    kind = "TR"
    spec = spec~substr(2)
  end
  if kind = "T" & spec~left(1) = "L" then do
    kind = "TL"
    spec = spec~substr(2)
  end
  w = ""
  dgt = ""
  if spec~pos(".") > 0 then parse var spec w "." dgt
  else w = spec
  w = w~strip
  dgt = dgt~strip
  if dgt~pos("E") > 0 then parse var dgt dgt "E" .
  do repeat
    d = .directory~new
    d["kind"] = kind
    d["w"] = w
    d["d"] = dgt
    out~append(d)
  end

::method fieldFormat private
  numeric digits 18
  use arg desc, val, type, signPlus, scaleF = 0
  kind = desc["kind"]
  w = desc["w"]
  dgt = desc["d"]
  select
    when kind = "A" then do
      if type \= "CHARACTER" & datatype(val, "N") then do
        if type = "REAL" then val = self~bytesChar(self~packFloat(val, 4))
        else if type = "DOUBLE" then -
          val = self~bytesChar(self~packFloat(val, 8))
        else val = self~bytesChar(self~intBytes(val, 4))
      end
      if w = "" then return val
      if length(val) >= w then return val~substr(1, w)
      return left(val, w)
    end
    when kind = "L" then do
      if w = "" then w = 2
      if val \= 0 then return right("T", w)
      return right("F", w)
    end
    when wordpos(kind, "I B O Z") > 0 then do
      if w = "" then w = 10
      v = trunc(val)
      neg = v < 0
      av = abs(v)
      select
        when kind = "B" then str = av~d2x
        when kind = "Z" then str = av~d2x
        when kind = "O" then do
          str = ""
          if av = 0 then str = "0"
          do while av > 0
            str = (av // 8) || str
            av = av % 8
          end
        end
        otherwise str = av
      end
      if kind = "B" then do
        /* d2x gives hex; rebuild binary */
        str = ""
        if av = 0 then str = "0"
        do while av > 0
          str = (av // 2) || str
          av = av % 2
        end
      end
      if dgt \= "" & length(str) < dgt then str = right(str, dgt, "0")
      if neg then str = "-"str
      else if signPlus then str = "+"str
      if length(str) > w then return copies("*", w)
      return right(str, w)
    end
    when kind = "F" then do
      if w = "" then w = 10
      if dgt = "" then dgt = 2
      str = self~fixedString(val * (10**scaleF), dgt, signPlus)
      if length(str) > w then return copies("*", w)
      return right(str, w)
    end
    when kind = "E" | kind = "ES" | kind = "D" then do
      if w = "" then w = 14
      if dgt = "" then dgt = 6
      str = self~sciString(val, dgt, kind, signPlus, scaleF)
      if length(str) > w then return copies("*", w)
      return right(str, w)
    end
    when kind = "G" then do
      if w = "" then w = 12
      if dgt = "" then dgt = 6
      if val = 0 then str = "0."copies("0", dgt - 1)
      else do
        exp = trunc(self~logReal(abs(val)) / self~logReal(10))
        if abs(val) < 1 then exp = exp - 1
        if exp >= -1 & exp < dgt then -
          str = self~fixedString(val, max(0, dgt - exp - 1), signPlus)
        else str = self~sciString(val, dgt - 1, "ES", signPlus)
      end
      if length(str) > w then return copies("*", w)
      return right(str, w)
    end
    otherwise self~refuse("FORMAT_NOT_HERE:"kind)
  end

::method fixedString private
  numeric digits 18
  use arg val, dgt, signPlus
  neg = val < 0
  scaled = trunc(abs(val) * (10**dgt) + 0.5)
  str = scaled
  if dgt = 0 then str = str"."
  if dgt > 0 then do
    if length(str) < dgt + 1 then str = right(str, dgt + 1, "0")
    str = str~substr(1, length(str) - dgt) || "." || str~substr(length(str) - dgt + 1)
  end
  if neg then return "-"str
  if signPlus then return "+"str
  return str

::method sciString private
  numeric digits 18
  use arg val, dgt, kind, signPlus, scaleF = 0
  letter = "E"
  if kind = "D" then letter = "D"
  if val = 0 then do
    if kind = "ES" then mant = "0."copies("0", dgt)
    else mant = "0."copies("0", dgt)
    return mant || letter || "+00"
  end
  exp = trunc(self~logReal(abs(val)) / self~logReal(10))
  if abs(val) < 1 then exp = exp - 1
  exp = exp - scaleF
  if kind = "ES" then do
    mantVal = val / (10**exp)
    mant = self~fixedString(mantVal, dgt, 0)
    if abs(mantVal) >= 9.9999995 & dgt = 6 then do
      exp = exp + 1
      mant = self~fixedString(val / (10**exp), dgt, 0)
    end
  end
  else do
    exp = exp + 1
    mantVal = val / (10**exp)
    mant = self~fixedString(mantVal, dgt, 0)
    if mant~left(2) = "1." | mant~left(3) = "-1." then do
      exp = exp + 1
      mant = self~fixedString(val / (10**exp), dgt, 0)
    end
  end
  if mant~left(1) \= "-" & signPlus then mant = "+"mant
  esign = "+"
  if exp < 0 then do
    esign = "-"
    exp = -exp
  end
  return mant || letter || esign || right(exp, 2, "0")

::method applyFormat private
  expose formatReversion
  use arg fmt, items
  descriptors = self~parseFormat(fmt)
  reversion = formatReversion
  firstPass = 1
  lines = .array~new
  line = ""
  itemIdx = 1
  pendingIm = .nil
  signPlus = 0
  scaleF = 0
  guard = 0
  do forever
    guard = guard + 1
    if guard > 1000 then self~refuse("FORMAT_NOT_HERE:reversion")
    consumed = 0
    startDesc = 1
    if \firstPass then startDesc = reversion
    firstPass = 0
    do di = startDesc to descriptors~items
      desc = descriptors[di]
      kind = desc["kind"]
      select
        when kind = "LITERAL" then line = line || desc["text"]
        when kind = "X" then do
          n = desc["w"]
          if n = "" then n = 1
          line = line || copies(" ", n)
        end
        when kind = "T" then do
          n = desc["w"]
          if length(line) < n - 1 then line = left(line, n - 1)
          else line = line~substr(1, n - 1)
        end
        when kind = "TR" then line = line || copies(" ", desc["w"])
        when kind = "TL" then do
          n = max(0, length(line) - desc["w"])
          line = line~substr(1, n)
        end
        when kind = "SLASH" then do
          lines~append(line)
          line = ""
        end
        when kind = "COLON" then do
          if itemIdx > items~items & pendingIm = .nil then do
            lines~append(line)
            return lines
          end
        end
        when kind = "P" then scaleF = desc["scale"]
        when kind = "SP" then signPlus = 1
        when kind = "SS" then signPlus = 0
        otherwise do
          if pendingIm \= .nil then do
            line = line || self~fieldFormat(desc, pendingIm, "REAL", signPlus, scaleF)
            pendingIm = .nil
            consumed = 1
            iterate
          end
          if itemIdx > items~items then do
            lines~append(line)
            return lines
          end
          item = items[itemIdx]
          if self~isComplex(item["v"]) then do
            line = line || self~fieldFormat(desc, item["v"]~re, "REAL", signPlus, scaleF)
            pendingIm = item["v"]~im
          end
          else line = line || self~fieldFormat(desc, item["v"], item["t"], signPlus, scaleF)
          itemIdx = itemIdx + 1
          consumed = 1
        end
      end
    end
    lines~append(line)
    line = ""
    if itemIdx > items~items & pendingIm = .nil then return lines
    if \consumed then self~refuse("FORMAT_NOT_HERE:no-item-descriptor")
  end

::method enterUnit private
  expose vars types dims charLen kinds params aliases stmtFuncs externalNames valueNames implicitNone implicitMap specPhase unitStack commonValues commonSlots saveValues saveNames dataNames saveAllUnits libraryProcs useAssoc hostAssoc moduleStore
  use arg info, name
  self~syncModuleVarsOut
  snap = .directory~new
  snap["vars"] = vars
  snap["types"] = types
  snap["dims"] = dims
  snap["charLen"] = charLen
  snap["kinds"] = kinds
  snap["params"] = params
  snap["aliases"] = aliases
  snap["stmtFuncs"] = stmtFuncs
  snap["externalNames"] = externalNames
  snap["valueNames"] = valueNames
  snap["implicitNone"] = implicitNone
  snap["implicitMap"] = implicitMap
  snap["specPhase"] = specPhase
  snap["libraryProcs"] = libraryProcs
  snap["useAssoc"] = useAssoc
  snap["hostAssoc"] = hostAssoc
  vars = .directory~new
  types = .directory~new
  dims = .directory~new
  charLen = .directory~new
  kinds = .directory~new
  params = .directory~new
  aliases = .directory~new
  stmtFuncs = .directory~new
  externalNames = .directory~new
  valueNames = .directory~new
  implicitNone = .false
  implicitMap = .directory~new
  libraryProcs = .directory~new
  useAssoc = .directory~new
  hostAssoc = .directory~new
  specPhase = .true
  unitKey = info["unit"]":"name
  unitStack~append(unitKey)
  self~syncModuleVarsIn
  do key over saveValues~allIndexes
    parse var key u ":" nm
    if u = info["unit"] then vars[nm] = saveValues[key]
  end
  return snap

::method exitUnit private
  expose vars types dims charLen kinds params aliases stmtFuncs externalNames valueNames implicitNone implicitMap specPhase unitStack commonValues commonSlots saveValues saveNames dataNames saveAllUnits libraryProcs useAssoc hostAssoc moduleStore
  use arg snap, info, name
  unitKey = info["unit"]":"name
  do key over saveNames~allIndexes
    parse var key u ":" nm
    if u = info["unit"] & vars~hasIndex(nm) then saveValues[key] = vars[nm]
  end
  do key over dataNames~allIndexes
    parse var key u ":" nm
    if u = info["unit"] & vars~hasIndex(nm) then saveValues[key] = vars[nm]
  end
  if saveAllUnits~hasIndex(info["unit"]) then do
    do nm over vars~allIndexes
      saveValues[info["unit"]":"nm] = vars[nm]
    end
  end
  self~syncModuleVarsOut
  vars = snap["vars"]
  types = snap["types"]
  dims = snap["dims"]
  charLen = snap["charLen"]
  kinds = snap["kinds"]
  params = snap["params"]
  aliases = snap["aliases"]
  stmtFuncs = snap["stmtFuncs"]
  externalNames = snap["externalNames"]
  valueNames = snap["valueNames"]
  implicitNone = snap["implicitNone"]
  implicitMap = snap["implicitMap"]
  specPhase = snap["specPhase"]
  libraryProcs = snap["libraryProcs"]
  useAssoc = snap["useAssoc"]
  hostAssoc = snap["hostAssoc"]
  unitStack~remove(unitStack~items)
  self~syncModuleVarsIn

::method executeUnitBody private
  expose code
  use arg info, ds
  start = info["pc"] + 1
  specEnd = start - 1
  do i = start to code~items
    kind = code[i]["kind"]
    if wordpos(kind, "DECL DIMENSION COMMON EQUIV PARAMETER " || -
        "IMPLICIT SAVE NAMELIST USE EXTERNAL INTRINSIC FORMAT " || -
        "DATA ENTRY BLOCKDATA PRIVATE PUBLIC") = 0 then leave
    specEnd = i
  end
  if specEnd >= start then do
    res = self~execute(start, specEnd)
    if res["outcome"] \= "FALL" then return res
  end
  self~adjustDummyScalars(ds)
  return self~execute(specEnd + 1, code~items)

::method adjustDummyScalars private
  expose vars dims
  use arg ds
  do dummy over ds
    dummy = dummy~strip
    if vars~hasIndex(dummy) & vars[dummy]~isA(.array) & -
       \dims~hasIndex(dummy) then do
      if vars[dummy]~items > 0 then vars[dummy] = vars[dummy][1]
      else vars[dummy] = 0
    end
  end

::method bindArgs private
  expose vars dims charLen valueNames
  use arg dummiesText, argVals, argArrays, argDims
  ds = .array~new
  if dummiesText~strip \= "" then ds = self~splitList(dummiesText)
  if argVals~items > ds~items then self~refuse("ARG_COUNT")
  if argVals~items < ds~items then self~refuse("ARG_COUNT")
  do j = 1 to ds~items
    dummy = ds[j]~strip
    if dummy = "*" then iterate
    if argArrays[j] \= .nil then do
      vars[dummy] = argArrays[j]
      if argDims[j] \= .nil then dims[dummy] = argDims[j]
    end
    else do
      vars[dummy] = argVals[j]
      if \argVals[j]~isA(.array) & \self~isComplex(argVals[j]) & -
         datatype(argVals[j], "N") = 0 then -
        charLen[dummy] = length(argVals[j])
    end
  end
  return ds

::method evalArgs private
  expose vars dims funcInfo stmtFuncs externalNames subInfo
  use arg argsText
  argTexts = .array~new
  argVals = .array~new
  argArrays = .array~new
  argDims = .array~new
  if argsText~strip \= "" then do
    do part over self~splitList(argsText)
      part = part~strip
      if part = "" then self~refuse("OPTIONAL_NOT_HERE")
      if part~left(1) = "*" then do
        argTexts~append(part)
        argArrays~append(.nil)
        argDims~append(.nil)
        argVals~append("*"part~substr(2)~strip)
        iterate
      end
      eq = self~assignPos(part)
      if eq > 0 then do
        lhs = part~substr(1, eq - 1)~strip
        if lhs~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 then -
          self~refuse("KEYWORD_ARG_NOT_HERE:"lhs)
      end
      argTexts~append(part)
      elemName = ""
      if part~pos("(") > 0 & part~right(1) = ")" then do
        parse var part elemName "(" elemArg ")"
        elemName = elemName~strip
      end
      if elemName \= "" & dims~hasIndex(elemName) & -
         vars~hasIndex(self~resolve(elemName)) & -
         vars[self~resolve(elemName)]~isA(.array) & -
         self~findOp(elemArg, ":") = 0 then do
        /* sequence association: dummy array starts at element */
        idxVals = .array~new
        do pp over self~splitList(elemArg)
          idxVals~append(self~eval(pp~strip))
        end
        flat = self~flatIndex(elemName, idxVals)
        parent = vars[self~resolve(elemName)]
        slice = .array~new
        parentSize = self~dimsSize(dims[elemName])
        if parentSize = 0 then parentSize = parent~items
        do fi = flat to parentSize
          if parent~hasIndex(fi) then slice~append(parent[fi])
          else slice~append(0)
        end
        argArrays~append(slice)
        argDims~append(.nil)
        argVals~append(.nil)
      end
      else if part~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 & -
         vars~hasIndex(self~resolve(part)) & -
         vars[self~resolve(part)]~isA(.array) then do
        argArrays~append(vars[self~resolve(part)])
        if dims~hasIndex(part) then argDims~append(dims[part])
        else argDims~append(.nil)
        argVals~append(.nil)
      end
      else do
        argArrays~append(.nil)
        argDims~append(.nil)
        if part~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 & -
           \dims~hasIndex(part) & -
           (externalNames~hasIndex(part) | subInfo~hasIndex(part) | -
            (\vars~hasIndex(self~resolve(part)) & -
             (self~isIntrinsic(part) | funcInfo~hasIndex(part) | -
              stmtFuncs~hasIndex(part)))) then -
          argVals~append("PROC:"part)
        else if part~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 & -
           part~left(1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ_") = 0 & -
           \vars~hasIndex(self~resolve(part)) then -
          argVals~append(0)
        else argVals~append(self~eval(part))
      end
    end
  end
  out = .directory~new
  out["texts"] = argTexts
  out["vals"] = argVals
  out["arrays"] = argArrays
  out["dims"] = argDims
  return out

::method copyBack private
  expose valueNames dims types vars
  use arg ds, argTexts, captured
  do j = 1 to ds~items
    dummy = ds[j]~strip
    if valueNames~hasIndex(dummy) then iterate
    if captured[j] = .nil then iterate
    arg = argTexts[j]
    if captured[j]~isA(.array) & arg~pos("(") > 0 then do
      parse var arg nm "(" elemArg ")"
      nm = nm~strip
      if dims~hasIndex(nm) & vars~hasIndex(self~resolve(nm)) then do
        idxVals = .array~new
        do pp over self~splitList(elemArg)
          idxVals~append(self~eval(pp~strip))
        end
        flat = self~flatIndex(nm, idxVals)
        parent = vars[self~resolve(nm)]
        do fi = 1 to captured[j]~items
          if flat + fi - 1 <= parent~items then -
            parent[flat + fi - 1] = captured[j][fi]
        end
      end
      iterate
    end
    if captured[j]~isA(.string) then -
      if captured[j]~abbrev("PROC:") then iterate
    if arg~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 then -
      self~storeTarget(arg, captured[j])
    else if arg~pos("(") > 0 & arg~right(1) = ")" then do
      parse var arg nm "(" .
      nm = nm~strip
      if nm~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 & -
         self~findOp(arg, ":") = 0 & -
         (dims~hasIndex(nm) | types[nm] = "CHARACTER") then -
        self~storeTarget(arg, captured[j])
    end
  end

::method captureArgs private
  expose vars
  use arg ds, argArrays
  captured = .array~new
  do j = 1 to ds~items
    dummy = ds[j]~strip
    if argArrays[j] \= .nil then captured~append(.nil)
    else if vars~hasIndex(dummy) then captured~append(vars[dummy])
    else captured~append(.nil)
  end
  return captured

::method doFunction private
  expose code vars types stmtFuncs externalNames funcInfo callDepth externalMode
  use arg fname, fargs
  fname = fname~strip
  if vars~hasIndex(fname) & vars[fname]~isA(.string) then -
    if vars[fname]~abbrev("PROC:") then do
      realName = vars[fname]~substr(6)
      if self~isIntrinsic(realName) then -
        return self~intrinsicEval(realName, fargs)
      return self~doFunction(realName, fargs)
    end
  if stmtFuncs~hasIndex(fname) then do
    info = stmtFuncs[fname]
    args = self~evalArgs(fargs)
    ds = self~splitList(info["dummies"])
    if args["vals"]~items \= ds~items then self~refuse("ARG_COUNT:"fname)
    saved = .directory~new
    do j = 1 to ds~items
      dummy = ds[j]~strip
      if vars~hasIndex(dummy) then saved[dummy] = vars[dummy]
      if args["arrays"][j] \= .nil then vars[dummy] = args["arrays"][j][1]
      else vars[dummy] = args["vals"][j]
    end
    callDepth = callDepth + 1
    if callDepth > 200 then self~refuse("RECURSION_LIMIT")
    val = self~eval(info["expr"])
    callDepth = callDepth - 1
    do j = 1 to ds~items
      dummy = ds[j]~strip
      if saved~hasIndex(dummy) then vars[dummy] = saved[dummy]
      else vars~remove(dummy)
    end
    return self~convert(val, self~typeOfName(fname), fname)
  end
  if \funcInfo~hasIndex(fname) then do
    if externalMode then -
      return self~externalStop(fname, "FUNCTION", fargs)
    if externalNames~hasIndex(fname) then -
      self~refuse("EXTERNAL_NOT_HERE:"fname)
    self~refuse("UNKNOWN_FUNCTION:"fname)
  end
  info = funcInfo[fname]
  args = self~evalArgs(fargs)
  callDepth = callDepth + 1
  if callDepth > 500 then self~refuse("RECURSION_LIMIT")
  snap = self~enterUnit(info, fname)
  ds = self~bindArgs(info["dummies"], args["vals"], args["arrays"], args["dims"])
  self~hostAssociate(info["procName"], ds)
  resultName = info["result"]
  if info["type"] \= "" & info["type"] \= "FUNCTION" then -
    types[resultName] = info["type"]
  if \vars~hasIndex(resultName) then -
    vars[resultName] = self~defaultValue(self~typeOfName(resultName), resultName)
  self~executeEntrySpec(info)
  res = self~executeUnitBody(info, ds)
  captured = self~captureArgs(ds, args["arrays"])
  if vars~hasIndex(resultName) then val = vars[resultName]
  else val = self~defaultValue(self~typeOfName(resultName), resultName)
  self~exitUnit(snap, info, fname)
  callDepth = callDepth - 1
  if res["outcome"] = "STOPPED" then self~refuse("STOPPED")
  self~copyBack(ds, args["texts"], captured)
  return val


::method formatItem private
  use arg fmt, val
  self~refuse("FORMAT_NOT_HERE:formatItem")

::method parseIoControl private
  /* returns directory: unit, fmt, list, unformatted */
  use arg text, verb
  out = .directory~new
  out["unit"] = "*"
  out["fmt"] = "*"
  out["list"] = ""
  out["unformatted"] = 0
  out["advance"] = "YES"
  out["nml"] = ""
  out["rec"] = ""
  out["end"] = ""
  out["err"] = ""
  out["iostat"] = ""
  rest = text~substr(verb~length + 1)~strip
  if verb = "PRINT" then do
    if rest~left(1) = "*" then do
      out["list"] = rest~substr(2)~strip
      if out["list"]~left(1) = "," then out["list"] = out["list"]~substr(2)~strip
    end
    else if rest~left(1) = "'" | rest~left(1) = '"' then do
      q = rest~left(1)
      close = rest~pos(q, 2)
      out["fmt"] = rest~substr(2, close - 2)
      out["list"] = rest~substr(close + 1)~strip
      if out["list"]~left(1) = "," then out["list"] = out["list"]~substr(2)~strip
    end
    else do
      parse var rest fmt "," list
      out["fmt"] = fmt~strip
      out["list"] = list~strip
    end
    return out
  end
  if rest~left(1) \= "(" then do
    /* READ fmtlabel, list  or  READ *, list */
    parse var rest fmt "," list
    out["fmt"] = fmt~strip
    out["list"] = list~strip
    return out
  end
  close = self~matchingParen(rest, 1)
  control = rest~substr(2, close - 2)
  out["list"] = rest~substr(close + 1)~strip
  parts = self~splitList(control)
  if parts~items = 1 & self~assignPos(parts[1]) = 0 then do
    out["unit"] = parts[1]~strip
    out["unformatted"] = 1
    return out
  end
  positional = 0
  do part over parts
    part = part~strip
    eq = self~assignPos(part)
    if eq > 0 then do
      key = part~substr(1, eq - 1)~strip
      val = part~substr(eq + 1)~strip
      select
        when key = "UNIT" then out["unit"] = val
        when key = "FMT" then out["fmt"] = self~ioFmtValue(val)
        when key = "NML" then out["nml"] = val~strip
        when key = "REC" then out["rec"] = val~strip
        when key = "END" then out["end"] = val~strip
        when key = "ERR" then out["err"] = val~strip
        when key = "IOSTAT" then out["iostat"] = val~strip
        when key = "ADVANCE" then do
          v = val~strip
          if v~left(1) = "'" | v~left(1) = '"' then -
            v = v~substr(2, v~length - 2)
          if wordpos(v, "YES NO") = 0 then -
            self~refuse("IO_SPEC_NOT_HERE:ADVANCE="v)
          out["advance"] = v
        end
        otherwise self~refuse("IO_SPEC_NOT_HERE:"key)
      end
    end
    else do
      positional = positional + 1
      if positional = 1 then out["unit"] = part
      else if positional = 2 then out["fmt"] = self~ioFmtValue(part)
      else self~refuse("IO_SPEC_NOT_HERE")
    end
  end
  return out

::method ioFmtValue private
  expose vars dims formats
  use arg val
  val = val~strip
  if val = "*" then return "*"
  if val~datatype("W") then return val
  if val~left(1) = "'" | val~left(1) = '"' then do
    q = val~left(1)
    body = val~substr(2, val~length - 2)
    return body~changeStr(q||q, q)
  end
  /* character variable, array or element as format */
  v = self~eval(val)
  if v~isA(.array) then do
    out = ""
    do e over v
      out = out || e
    end
    return out
  end
  return v

::method formatListValue private
  numeric digits 18
  use arg val, type
  select
    when type = "LOGICAL" then do
      if val \= 0 then return "T"
      return "F"
    end
    when type = "CHARACTER" then return val
    when type = "COMPLEX" | self~isComplex(val) then do
      z = self~toComplex(val)
      return "("self~formatListValue(z~re, "REAL")"," || -
        self~formatListValue(z~im, "REAL")")"
    end
    when type = "REAL" | type = "DOUBLE" then do
      if val = trunc(val) & abs(val) < 1000000000000000 then -
        return trunc(val) || ".0"
      return val + 0
    end
    otherwise return val
  end

::method writeItems private
  /* expand a WRITE list into array of directories v/t */
  expose dims vars
  use arg list
  out = .array~new
  if list~strip = "" then return out
  do item over self~expandItems(list)
    item = item~strip
    type = self~exprType(item)
    val = self~eval(item)
    if val~isA(.array) then do
      do v over val
        d = .directory~new
        d["v"] = v
        d["t"] = type
        out~append(d)
      end
    end
    else do
      d = .directory~new
      d["v"] = val
      d["t"] = type
      out~append(d)
    end
  end
  return out


::method resolveUnit private
  /* WRITE(I02,...) with I02=6: a unit may be an integer
     expression, not only a literal (FCVS boilerplate) */
  use arg unit
  if unit = "*" | unit~datatype("W") then return unit
  base = unit
  if base~pos("(") > 0 then base = base~substr(1, base~pos("(") - 1)
  if self~typeOfName(base~strip) = "CHARACTER" then return unit
  return self~eval(unit) || ""

::method unitBaseName private
  use arg unit
  if unit~pos("(") > 0 then -
    return unit~substr(1, unit~pos("(") - 1)~strip
  return unit~strip

::method internalSource private
  /* character variable, element, or whole array (each
     element one record) as an internal file */
  expose vars dims
  use arg unit
  base = self~unitBaseName(unit)
  if self~typeOfName(base) \= "CHARACTER" then -
    self~refuse("UNIT_NOT_HERE:"unit)
  if unit~pos("(") = 0 & dims~hasIndex(base) then do
    out = ""
    do t over self~elementTargets(base)
      out = out || self~eval(t) || "0A"x
    end
    return out
  end
  return self~eval(unit)

::method doWrite private
  expose output vars formats failWrite units types charLen unitRecords unitPos unitRecl unitForm dims
  use arg text, unitIdx = 1
  if failWrite then self~refuse("WRITE_FAILURE")
  verb = "WRITE"
  if text~abbrev("PRINT") then verb = "PRINT"
  ctl = self~parseIoControl(text, verb)
  unit = self~resolveUnit(ctl["unit"])
  fmt = ctl["fmt"]
  list = ctl["list"]
  if \ctl["unformatted"] & fmt = "*" & unitForm~hasIndex(unit) then -
    if unitForm[unit] = "UNFORMATTED" then ctl["unformatted"] = 1
  if ctl["unformatted"] then do
    if unit = "*" | unit = "5" then self~refuse("UNIT_NOT_HERE:"unit)
    self~doWriteUnformatted(unit, list, ctl["rec"])
    return .nil
  end
  if ctl["nml"] \= "" then do
    lines = .array~of(self~namelistLine(ctl["nml"], unitIdx))
    if unit = "*" | unit = "6" | unit = "0" then -
      output = output || lines[1] || "0A"x
    else if unit~datatype("W") then do
      if \units~hasIndex(unit) then units[unit] = ""
      units[unit] = units[unit] || lines[1] || "0A"x
    end
    else self~refuse("UNIT_NOT_HERE:"unit)
    return .nil
  end
  items = self~writeItems(list)
  if fmt = "*" then do
    parts = .array~new
    do item over items
      parts~append(self~formatListValue(item["v"], item["t"]))
    end
    line = ""
    do i = 1 to parts~items
      if i > 1 then line = line" "
      line = line || parts[i]
    end
    lines = .array~of(line~strip("Trailing"))
    if items~items > 0 then do
      if items[items~items]["t"] = "CHARACTER" then -
        lines = .array~of(line)
    end
  end
  else do
    if fmt~datatype("W") then do
      key = unitIdx":"fmt
      if \formats~hasIndex(key) then self~refuse("UNDEFINED_FORMAT:"fmt)
      fmt = formats[key]
    end
    lines = self~applyFormat(fmt, items)
  end
  if unit = "*" | unit = "6" | unit = "0" then do
    do i = 1 to lines~items
      output = output || lines[i]
      if ctl["advance"] = "YES" | i < lines~items then -
        output = output || "0A"x
    end
  end
  else if unit~datatype("W") then do
    if unit = "5" then self~refuse("UNIT_NOT_HERE:5")
    if \units~hasIndex(unit) then units[unit] = ""
    if \unitRecords~hasIndex(unit) then unitRecords[unit] = .array~new
    do i = 1 to lines~items
      units[unit] = units[unit] || lines[i]
      if ctl["advance"] = "YES" | i < lines~items then do
        units[unit] = units[unit] || "0A"x
        unitRecords[unit]~append(lines[i]~length + 1)
      end
    end
    unitPos[unit] = units[unit]~length + 1
  end
  else do
    /* internal file: character variable/element/array */
    base = self~unitBaseName(unit)
    if self~typeOfName(base) \= "CHARACTER" then -
      self~refuse("UNIT_NOT_HERE:"unit)
    if unit~pos("(") = 0 & dims~hasIndex(base) then do
      targets = self~elementTargets(base)
      do i = 1 to min(targets~items, lines~items)
        self~storeTarget(targets[i], lines[i])
      end
    end
    else do
      line = ""
      if lines~items > 0 then line = lines[1]
      self~storeTarget(unit, line)
    end
  end
  return .nil


::method doRead private
  expose input inputPos vars units unitPos formats failRead failEOF dims types dialect unitRecords unitForm
  use arg text, unitIdx = 1, stmt = .nil
  if failRead then self~refuse("READ_FAILURE")
  if failEOF then self~refuse("EOF")
  ctl = self~parseIoControl(text, "READ")
  unit = self~resolveUnit(ctl["unit"])
  fmt = ctl["fmt"]
  list = ctl["list"]
  targets = .array~new
  do item over self~expandItems(list)
    item = item~strip
    if item~pos("(") = 0 & dims~hasIndex(item) then do
      do t over self~elementTargets(item)
        targets~append(t)
      end
    end
    else targets~append(item)
  end
  if \ctl["unformatted"] & fmt = "*" & unitForm~hasIndex(unit) then -
    if unitForm[unit] = "UNFORMATTED" then ctl["unformatted"] = 1
  if ctl["rec"] \= "" then -
    unitPos[unit] = self~directOffset(unit, ctl["rec"]) + 1
  if ctl["unformatted"] then do
    if unit = "*" | unit = "6" | unit = "0" then -
      self~refuse("UNIT_NOT_HERE:"unit)
    self~doReadUnformatted(unit, targets, ctl["rec"])
    return .nil
  end
  /* choose the source */
  source = ""
  pos = 1
  sourceKind = "STDIN"
  if unit = "*" | unit = "5" then do
    source = input
    pos = inputPos
  end
  else if unit~datatype("W") then do
    if unit = "6" | unit = "0" then self~refuse("UNIT_NOT_HERE:"unit)
    sourceKind = "UNIT"
    if units~hasIndex(unit) then source = units[unit]
    if unitPos~hasIndex(unit) then pos = unitPos[unit]
  end
  else do
    sourceKind = "INTERNAL"
    source = self~internalSource(unit)
    pos = 1
  end
  if pos > source~length & sourceKind \= "INTERNAL" then do
    if ctl["iostat"] \= "" then self~storeTarget(ctl["iostat"], -1)
    if ctl["end"] \= "" & stmt \= .nil then -
      return self~labelPc(stmt, ctl["end"])
    if ctl["err"] \= "" & stmt \= .nil then -
      return self~labelPc(stmt, ctl["err"])
    if ctl["iostat"] \= "" then return .nil
    self~refuse("EOF")
  end
  if ctl["nml"] \= "" then do
    self~namelistNames(ctl["nml"], unitIdx)
    textIn = source~substr(pos)
    amp = textIn~pos("&")
    if amp = 0 then self~refuse("NAMELIST_INPUT_NOT_HERE")
    textIn = textIn~substr(amp)
    slash = textIn~pos("/")
    if slash = 0 then self~refuse("NAMELIST_INPUT_NOT_HERE")
    body = textIn~substr(1, slash - 1)
    consumed = amp - 1 + slash
    /* strip &GROUP */
    sp = body~pos(" ")
    if sp > 0 then body = body~substr(sp + 1)
    else body = ""
    do part over self~splitList(body)
      part = part~strip
      if part = "" then iterate
      eq = self~assignPos(part)
      if eq = 0 then self~refuse("NAMELIST_INPUT_NOT_HERE:"part)
      target = part~substr(1, eq - 1)~strip
      valText = part~substr(eq + 1)~strip
      self~storeTarget(target, self~eval(valText))
    end
    pos = pos + consumed
    if sourceKind = "STDIN" then inputPos = pos
    if sourceKind = "UNIT" then unitPos[unit] = pos
    return .nil
  end
  if fmt = "*" then do
    readResult = self~readListValues(source, pos, targets~items)
    values = readResult["values"]
    pos = readResult["pos"]
  end
  else do
    if fmt~datatype("W") then do
      key = unitIdx":"fmt
      if \formats~hasIndex(key) then self~refuse("UNDEFINED_FORMAT:"fmt)
      fmt = formats[key]
    end
    readResult = self~readFormatValues(fmt, source, pos, targets)
    values = readResult["values"]
    pos = readResult["pos"]
  end
  do i = 1 to targets~items
    if i <= values~items & values[i] \= .nil then -
      self~storeTarget(targets[i], values[i])
  end
  if sourceKind = "STDIN" then inputPos = pos
  if sourceKind = "UNIT" then unitPos[unit] = pos
  return .nil

::method readListValues private
  use arg source, pos, count
  values = .array~new
  do while values~items < count
    /* skip whitespace */
    do while pos <= length(source) & -
        substr(source, pos, 1)~verify(" " || "09"x || "0A"x || "0D"x) = 0
      pos = pos + 1
    end
    if pos > length(source) then self~refuse("EOF")
    c = substr(source, pos, 1)
    /* complex value, optionally repeated: (re,im) or n*(re,im) */
    cxRepeat = 0
    cxStart = 0
    if c = "(" then do; cxRepeat = 1; cxStart = pos; end
    else if c~datatype("W") then do
      scan = pos
      do while scan <= length(source) & substr(source, scan, 1)~datatype("W")
        scan = scan + 1
      end
      if substr(source, scan, 2) = "*(" then do
        cxRepeat = source~substr(pos, scan - pos)
        cxStart = scan + 1
      end
    end
    if cxStart > 0 then do
      close = self~matchingParen(source, cxStart)
      if close > length(source) then self~refuse("EOF:complex")
      inner = source~substr(cxStart + 1, close - cxStart - 1)
      cparts = self~splitList(inner)
      if cparts~items \= 2 then self~refuse("COMPLEX_INPUT_NOT_HERE:"inner)
      cxVal = .FtComplex~new( -
        self~listTokenValue(cparts[1]~strip) + 0, -
        self~listTokenValue(cparts[2]~strip) + 0)
      do cxRepeat
        if values~items < count then values~append(cxVal)
      end
      pos = close + 1
      do while pos <= length(source) & -
          (substr(source, pos, 1) = " " | substr(source, pos, 1) = "09"x)
        pos = pos + 1
      end
      if pos <= length(source) & substr(source, pos, 1) = "," then pos = pos + 1
      iterate
    end
    if c = "/" then do
      pos = pos + 1
      do while values~items < count
        values~append(.nil)
      end
      leave
    end
    if c = "," then do
      values~append(.nil)
      pos = pos + 1
      iterate
    end
    if c = "'" | c = '"' then do
      q = c
      endq = pos + 1
      body = ""
      do while endq <= length(source)
        if substr(source, endq, 1) = q then do
          if substr(source, endq + 1, 1) = q then do
            body = body || q
            endq = endq + 2
            iterate
          end
          leave
        end
        body = body || substr(source, endq, 1)
        endq = endq + 1
      end
      values~append(body)
      pos = endq + 1
    end
    else do
      start = pos
      do while pos <= length(source) & -
          substr(source, pos, 1)~verify(" " || "09"x || "0A"x || "0D"x || ",/") \= 0
        pos = pos + 1
      end
      token = source~substr(start, pos - start)
      star = token~pos("*")
      if star > 1 & token~substr(1, max(0, star - 1))~datatype("W") then do
        n = token~substr(1, star - 1)
        v = token~substr(star + 1)
        do n
          if values~items < count then do
            if v = "" then values~append(.nil)
            else values~append(self~listTokenValue(v))
          end
        end
      end
      else values~append(self~listTokenValue(token))
    end
    /* one separator comma after a value */
    do while pos <= length(source) & -
        (substr(source, pos, 1) = " " | substr(source, pos, 1) = "09"x)
      pos = pos + 1
    end
    if pos <= length(source) & substr(source, pos, 1) = "," then pos = pos + 1
  end
  out = .directory~new
  out["values"] = values
  out["pos"] = pos
  return out

::method listTokenValue private
  use arg token
  t = token~translate
  if t = ".TRUE." | t = "T" then return 1
  if t = ".FALSE." | t = "F" then return 0
  if datatype(token, "N") then return token + 0
  if token~verify("0123456789.+-DEde") = 0 & -
     token~verify("0123456789.+-") \= 0 then -
    return token~translate~changeStr("D", "E") + 0
  return token

::method readFormatValues private
  expose formatReversion charLen
  use arg fmt, source, pos, targets
  descriptors = self~parseFormat(fmt)
  reversion = formatReversion
  firstPass = 1
  values = .array~new
  targetIdx = 1
  pendingRe = .nil
  scaleF = 0
  guard = 0
  do while targetIdx <= targets~items
    guard = guard + 1
    if guard > 1000 then self~refuse("FORMAT_NOT_HERE:reversion")
    consumed = 0
    startDesc = 1
    if \firstPass then startDesc = reversion
    firstPass = 0
    do di = startDesc to descriptors~items
      desc = descriptors[di]
      if targetIdx > targets~items then leave
      kind = desc["kind"]
      select
        when kind = "LITERAL" then nop
        when kind = "X" then do
          n = desc["w"]
          if n = "" then n = 1
          pos = pos + n
        end
        when kind = "T" then do
          /* column within the current record: approximate from pos */
          lineStart = source~lastPos("0A"x, pos - 1) + 1
          pos = lineStart + desc["w"] - 1
        end
        when kind = "TR" then pos = pos + desc["w"]
        when kind = "TL" then pos = max(1, pos - desc["w"])
        when kind = "SLASH" then pos = self~nextRecord(source, pos)
        when kind = "COLON" then nop
        when kind = "P" then scaleF = desc["scale"]
        when kind = "SP" | kind = "SS" then nop
        otherwise do
          w = desc["w"]
          if w = "" then w = 10
          if kind = "A" & desc["w"] = "" then do
            /* A without width: width is the target length */
            tbase = self~unitBaseName(targets[targetIdx]~strip)
            w = 1
            if charLen~hasIndex(tbase) then w = charLen[tbase]
            field = source~substr(pos, w)
            pos = pos + w
          end
          else do
            /* a field past the end of the record reads blanks */
            eol = source~pos("0A"x, pos)
            if eol > 0 & pos + w - 1 >= eol then do
              field = left(source~substr(pos, max(0, eol - pos)), w)
              pos = eol
            end
            else do
              field = source~substr(pos, w)
              pos = pos + w
            end
          end
          if kind = "A" then do
            tbase = self~unitBaseName(targets[targetIdx]~strip)
            if charLen~hasIndex(tbase) & field~length > charLen[tbase] then -
              field = field~right(charLen[tbase])
          end
          fv = self~fieldValue(desc, field, scaleF)
          if pendingRe \= .nil then do
            values~append(.FtComplex~new(pendingRe + 0, fv + 0))
            pendingRe = .nil
            targetIdx = targetIdx + 1
          end
          else if self~exprType(targets[targetIdx]~strip) = "COMPLEX" then -
            pendingRe = fv
          else do
            values~append(fv)
            targetIdx = targetIdx + 1
          end
          consumed = 1
        end
      end
    end
    if targetIdx <= targets~items then do
      if \consumed then self~refuse("FORMAT_NOT_HERE:no-item-descriptor")
      pos = self~nextRecord(source, pos)
    end
  end
  pos = self~nextRecord(source, pos)
  out = .directory~new
  out["values"] = values
  out["pos"] = pos
  return out

::method nextRecord private
  use arg source, pos
  eol = source~pos("0A"x, pos)
  if eol = 0 then return length(source) + 1
  return eol + 1

::method fieldValue private
  use arg desc, field, scaleF = 0
  kind = desc["kind"]
  select
    when kind = "A" then return field
    when kind = "L" then do
      f = field~strip~translate
      if f~left(1) = "T" | f~left(2) = ".T" then return 1
      return 0
    end
    when wordpos(kind, "I B O Z") > 0 then do
      f = field~strip
      if f = "" | f~pos("*") > 0 then return 0
      if kind = "Z" then return f~x2d
      if kind = "B" then return f~x2d
      if kind = "O" then do
        v = 0
        do i = 1 to length(f)
          v = v * 8 + substr(f, i, 1)
        end
        return v
      end
      return f + 0
    end
    otherwise do
      f = field~strip~translate~changeStr("D", "E")
      if f = "" | f~pos("*") > 0 then return 0
      if kind = "F" & scaleF \= 0 then do
        v = f + 0
        if f~pos(".") = 0 & desc["d"] \= "" & desc["d"] > 0 then -
          v = v / (10**desc["d"])
        return v / (10**scaleF)
      end
      if f~pos(".") = 0 & f~pos("E") = 0 & desc["d"] \= "" & desc["d"] > 0 then -
        return f / (10**desc["d"])
      return f + 0
    end
  end

::method doReadUnformatted private
  expose units unitPos dialect unitRecords unitRecl
  use arg unit, targets, recText = ""
  if \units~hasIndex(unit) then self~refuse("EOF")
  raw = units[unit]
  pos = 1
  if unitPos~hasIndex(unit) then pos = unitPos[unit]
  order = self~effectiveOrder(unit)
  d = dialect
  if order \= dialect~byteOrder then do
    opts = .directory~new
    opts["BYTEORDER"] = order
    d = .FtDialect~new(opts)
  end
  if recText \= "" then do
    reclen = self~eval(unitRecl[unit])
    if pos + reclen - 1 > length(raw) then self~refuse("EOF")
    payload = raw~substr(pos, reclen)
  end
  else do
    if pos + 3 > length(raw) then self~refuse("EOF")
    reclen = d~unpackInteger(raw~substr(pos, 4))
    payload = raw~substr(pos + 4, reclen)
  end
  p = 1
  do target over targets
    type = self~exprType(target)
    select
      when type = "COMPLEX" then do
        val = .FtComplex~new( -
          self~unpackReal(d, payload~substr(p, 4), 4), -
          self~unpackReal(d, payload~substr(p + 4, 4), 4))
        p = p + 8
      end
      when type = "REAL" then do
        val = self~unpackReal(d, payload~substr(p, 4), 4)
        p = p + 4
      end
      when type = "DOUBLE" then do
        val = self~unpackReal(d, payload~substr(p, 8), 8)
        p = p + 8
      end
      when type = "CHARACTER" then do
        n = 1
        parse var target nm "(" .
        nm = nm~strip
        val = payload~substr(p, n)
        p = p + n
      end
      otherwise do
        val = d~unpackInteger(payload~substr(p, d~integerBytes))
        p = p + d~integerBytes
      end
    end
    self~storeTarget(target, val)
  end
  unitPos[unit] = pos + 4 + reclen + 4

::method unpackReal private
  /* inverse of FtDialect packReal, via the integer bits */
  numeric digits 18
  use arg d, bytes, kind
  if kind = 4 then do
    bits = d~unpackInteger(bytes)
    if bits < 0 then bits = bits + 4294967296
    sign = 1
    if bits >= 2147483648 then do
      sign = -1
      bits = bits - 2147483648
    end
    exp = bits % 8388608
    frac = bits // 8388608
    if exp = 0 then return 0
    return sign * (1 + frac / 8388608) * (2**(exp - 127))
  end
  /* double: two halves in dialect order */
  if d~byteOrder = "big" then do
    hi = d~unpackInteger(bytes~substr(1, 4))
    lo = d~unpackInteger(bytes~substr(5, 4))
  end
  else do
    lo = d~unpackInteger(bytes~substr(1, 4))
    hi = d~unpackInteger(bytes~substr(5, 4))
  end
  if hi < 0 then hi = hi + 4294967296
  if lo < 0 then lo = lo + 4294967296
  sign = 1
  if hi >= 2147483648 then do
    sign = -1
    hi = hi - 2147483648
  end
  exp = hi % 1048576
  fracHi = hi // 1048576
  if exp = 0 then return 0
  mant = 1 + (fracHi * 4294967296 + lo) / 4503599627370496
  return sign * mant * (2**(exp - 1023))

::method doCall private
  expose code vars subInfo externalNames callDepth rngState dims libraryProcs externalMode
  use arg text, stmt = .nil
  rest = text~substr(5)~strip
  if rest~pos("(") > 0 then do
    name = rest~substr(1, rest~pos("(") - 1)~strip
    close = self~matchingParen(rest, rest~pos("("))
    argsText = rest~substr(rest~pos("(") + 1, close - rest~pos("(") - 1)
  end
  else do
    name = rest~word(1)
    argsText = ""
  end
  select
    when name = "EXIT" then do
      code_ = 0
      if argsText~strip \= "" then code_ = self~eval(argsText~strip)
      r = .directory~new; r["outcome"] = "RETURN"; r["what"] = code_
      return r
    end
    when name = "FLUSH" then return .nil
    when name = "RANDOM_SEED" then do
      if argsText~strip \= "" then self~refuse("RANDOM_SEED_NOT_HERE")
      rngState = 123456789
      return .nil
    end
    when name = "RANDOM_NUMBER" then do
      target = argsText~strip
      if dims~hasIndex(target) then do
        do t over self~elementTargets(target)
          self~storeTarget(t, self~nextRandom)
        end
      end
      else self~storeTarget(target, self~nextRandom)
      return .nil
    end
    when name = "MVBITS" then do
      parts = self~splitList(argsText)
      if parts~items \= 5 then self~refuse("ARG_COUNT:MVBITS")
      from = self~eval(parts[1])
      frompos = self~eval(parts[2])
      len = self~eval(parts[3])
      to = self~eval(parts[4])
      topos = self~eval(parts[5])
      mask = 2**len - 1
      bits = self~bitAnd(self~bitShift(from, -frompos), mask)
      cleared = self~bitAnd(to, self~bitNot(self~bitShift(mask, topos)))
      self~storeTarget(parts[4]~strip, -
        self~bitOr(cleared, self~bitShift(bits, topos)))
      return .nil
    end
    when wordpos(name, "DATE_AND_TIME CPU_TIME SYSTEM_CLOCK") > 0 then do
      self~doClock(name, argsText)
      return .nil
    end
    when name = "SLEEP" then self~refuse("CLOCK_NOT_HERE:SLEEP")
    when wordpos(name, "GET_COMMAND_ARGUMENT GET_ENVIRONMENT_VARIABLE " || -
        "EXECUTE_COMMAND_LINE") > 0 then -
      self~refuse("HOST_NOT_HERE:"name)
    otherwise nop
  end
  if vars~hasIndex(name) & vars[name]~isA(.string) then -
    if vars[name]~abbrev("PROC:") then name = vars[name]~substr(6)
  if libraryProcs~hasIndex(name) then do
    self~callLibrary(name, argsText, "SUBROUTINE")
    return .nil
  end
  if \subInfo~hasIndex(name) then do
    if externalMode then do
      self~externalStop(name, "SUBROUTINE", argsText)
      return .nil
    end
    if externalNames~hasIndex(name) then -
      self~refuse("EXTERNAL_NOT_HERE:"name)
    self~refuse("UNKNOWN_SUBROUTINE:"name)
  end
  info = subInfo[name]
  args = self~evalArgs(argsText)
  callDepth = callDepth + 1
  if callDepth > 500 then self~refuse("RECURSION_LIMIT")
  snap = self~enterUnit(info, name)
  ds = self~bindArgs(info["dummies"], args["vals"], args["arrays"], args["dims"])
  self~hostAssociate(info["procName"], ds)
  self~executeEntrySpec(info)
  res = self~executeUnitBody(info, ds)
  captured = self~captureArgs(ds, args["arrays"])
  self~exitUnit(snap, info, name)
  callDepth = callDepth - 1
  if res["outcome"] = "STOPPED" then return res
  self~copyBack(ds, args["texts"], captured)
  if res["outcome"] = "ALTRETURN" then do
    altLabels = .array~new
    do t over args["texts"]
      if t~left(1) = "*" then altLabels~append(t~substr(2)~strip)
    end
    n = res["what"]
    if n < 1 | n > altLabels~items then return .nil
    r = .directory~new; r["outcome"] = "ALTRETURN"
    r["what"] = self~labelPc(stmt, altLabels[n])
    return r
  end
  if res["outcome"] = "RETURN" & res["what"] \= 0 then return res
  return .nil

::method nextRandom private
  expose rngState
  numeric digits 18
  rngState = (1103515245 * rngState + 12345) // 2147483648
  return rngState / 2147483648


::method doIf private
  expose code labels
  use arg stmt, pc
  text = stmt["text"]
  open = text~pos("(")
  close = self~matchingParen(text, open)
  cond = text~substr(open + 1, close - open - 1)
  rest = text~substr(close + 1)~strip
  if self~exprType(cond) = "COMPLEX" then -
    self~refuse("IF_NOT_HERE:COMPLEX condition")
  if rest = "THEN" then do
    if self~eval(cond) \= 0 then return pc + 1
    depth = 1
    do i = pc + 1 to code~items
      k = code[i]["kind"]
      if k = "IF" & code[i]["text"]~pos("THEN") > 0 then depth = depth + 1
      else if k = "ENDIF" then do
        depth = depth - 1
        if depth = 0 then return i + 1
      end
      else if depth = 1 & k = "ELSEIF" then do
        t = code[i]["text"]
        o = t~pos("(")
        c = self~matchingParen(t, o)
        if self~eval(t~substr(o + 1, c - o - 1)) \= 0 then return i + 1
      end
      else if depth = 1 & k = "ELSE" then return i + 1
    end
    return code~items + 1
  end
  if rest = "" then self~refuse("IF_NOT_HERE")
    if rest~left(1)~datatype("W") then do
    /* arithmetic IF */
    val = self~eval(cond)
    if self~isComplex(val) then self~refuse("IF_NOT_HERE:COMPLEX arithmetic")
    lablist = rest~makeArray(",")
    if lablist~items \= 3 then self~refuse("ARITHMETIC_IF_NOT_HERE")
    if val < 0 then target = lablist[1]
    else if val = 0 then target = lablist[2]
    else target = lablist[3]
    return self~labelPc(stmt, target~strip)
  end
  /* logical IF: one statement */
  if self~eval(cond) = 0 then return pc + 1
  if rest~abbrev("GOTO") | rest~abbrev("GO TO") then do
    target = rest
    if target~abbrev("GO TO") then target = target~substr(6)~strip
    else target = target~substr(5)~strip
    if target~datatype("W") then return self~labelPc(stmt, target)
    if target~left(1) = "(" then do
      close2 = self~matchingParen(target, 1)
      labs = target~substr(2, close2 - 2)
      idx = target~substr(close2 + 1)~strip
      if idx~left(1) = "," then idx = idx~substr(2)~strip
      lablist = self~splitList(labs)
      i = self~eval(idx)
      if i >= 1 & i <= lablist~items then -
        return self~labelPc(stmt, lablist[i]~strip)
      return pc + 1
    end
    self~refuse("ASSIGNED_GOTO_NOT_HERE")
  end
  savedCode = code
  single = self~parseStmt(rest)
  single["unit"] = stmt["unit"]
  code = .array~of(single)
  res = self~execute(1, 1)
  code = savedCode
  if wordpos(single["kind"], "RETURN STOP CYCLE EXIT") > 0 | -
     res["outcome"] = "STOPPED" then do
    self~pendingOutcome = res
    return -1
  end
  return pc + 1


::method doDo private
  expose code vars labels
  numeric digits 18
  use arg stmt, pc
  text = stmt["text"]
  rest = text~substr(3)~strip
  label = ""
  var = ""
  start = 0
  finish = 0
  step = 1
  mode = "INFINITE"
  cond = ""
  if rest~abbrev("WHILE") then do
    mode = "WHILE"
    open = rest~pos("(")
    close = self~matchingParen(rest, open)
    cond = rest~substr(open + 1, close - open - 1)
  end
  else if rest \= "" then do
    if rest~left(1)~datatype("W") then do
      /* label may be squeezed against the variable: DO10I=1,3 */
      j = 1
      do while j <= rest~length & rest~substr(j,1)~datatype("W")
        j = j + 1
      end
      label = rest~substr(1, j - 1)
      rest = rest~substr(j)~strip
      if rest~left(1) = "," then rest = rest~substr(2)~strip
    end
    if rest \= "" then do
      eq = self~assignPos(rest)
      if eq = 0 then self~refuse("DO_NOT_HERE:"text)
      var = rest~substr(1, eq - 1)~strip
      bounds = self~splitList(rest~substr(eq + 1))
      if bounds~items < 2 | bounds~items > 3 then -
        self~refuse("DO_NOT_HERE:"text)
      start = self~eval(bounds[1]~strip)
      finish = self~eval(bounds[2]~strip)
      if bounds~items = 3 then step = self~eval(bounds[3]~strip)
      if step = 0 then self~refuse("DO_STEP_ZERO")
      mode = "COUNT"
    end
  end
  bodyEnd = self~doBodyEnd(pc, label)
  bodyLast = bodyEnd - 1
  if label \= "" then bodyLast = bodyEnd
  if mode = "COUNT" then do
    type = self~typeOfName(var)
    if type = "" then self~refuse("UNDECLARED:"var)
    if wordpos(type, "COMPLEX CHARACTER LOGICAL") > 0 then -
      self~refuse("DO_NOT_HERE:"type" variable")
    if self~isComplex(start) | self~isComplex(finish) | -
       self~isComplex(step) then self~refuse("DO_NOT_HERE:COMPLEX bound")
    if step > 0 then count = max(0, trunc((finish - start) / step + 1 + 0.000000001))
    else count = max(0, trunc((start - finish) / (-step) + 1 + 0.000000001))
    do k = 0 to count - 1
      t = self~tick
      if t \= .nil then return t
      self~storeScalar(var, start + k * step)
      res = self~execute(pc + 1, bodyLast)
      if res["outcome"] = "EXIT" then return bodyEnd + 1
      if res["outcome"] = "GOTO" then do
        if res["what"] = bodyEnd then -
          self~execute(bodyEnd, bodyEnd)
        else if res["what"] = bodyEnd + 1 then return bodyEnd + 1
        else return res
      end
      if res["outcome"] = "RETURN" | res["outcome"] = "STOPPED" then return res
    end
    self~storeScalar(var, start + count * step)
    return bodyEnd + 1
  end
  do forever
    t = self~tick
    if t \= .nil then return t
    if mode = "WHILE" then do
      if self~exprType(cond) = "COMPLEX" then -
        self~refuse("DO_NOT_HERE:COMPLEX condition")
      if self~eval(cond) = 0 then leave
    end
    res = self~execute(pc + 1, bodyLast)
    if res["outcome"] = "EXIT" then leave
    if res["outcome"] = "GOTO" then do
      if res["what"] = bodyEnd then -
        self~execute(bodyEnd, bodyEnd)
      else if res["what"] = bodyEnd + 1 then leave
      else return res
    end
    if res["outcome"] = "RETURN" | res["outcome"] = "STOPPED" then return res
  end
  return bodyEnd + 1

::method doBodyEnd private
  expose code
  use arg pc, label
  stack = .array~new
  if label \= "" then stack~append(label)
  else stack~append("ENDDO")
  do i = pc + 1 to code~items
    k = code[i]["kind"]
    if k = "DO" then do
      rest = code[i]["text"]~substr(3)~strip
      innerLabel = ""
      if rest \= "" & rest~left(1)~datatype("W") then do
        j = 1
        do while j <= rest~length & rest~substr(j, 1)~datatype("W")
          j = j + 1
        end
        innerLabel = rest~substr(1, j - 1)
      end
      if innerLabel \= "" then stack~append(innerLabel)
      else stack~append("ENDDO")
    end
    else if k = "ENDDO" then do
      if stack[stack~items] = "ENDDO" then do
        stack~remove(stack~items)
        if stack~items = 0 then return i
      end
    end
    else if code[i]["label"] \= "" & k \= "FORMAT" then do
      /* any labelled statement can terminate a DO */
      lab = code[i]["label"]
      popped = 0
      do while stack~items > 0 & stack[max(1, stack~items)] = lab
        stack~remove(stack~items)
        popped = 1
      end
      if popped & stack~items = 0 then return i
    end
  end
  self~refuse("DO_WITHOUT_END")


::method isIntrinsic private
  use arg name
  return wordpos(name, "ABS IABS DABS INT IFIX IDINT NINT IDNINT REAL FLOAT " || -
    "SNGL DBLE AINT DINT ANINT DNINT FLOOR CEILING MOD AMOD DMOD MODULO SIGN ISIGN " || -
    "DSIGN DIM IDIM DDIM MAX MIN AMAX0 AMAX1 MAX0 MAX1 AMIN0 AMIN1 MIN0 MIN1 " || -
    "SQRT DSQRT CSQRT CDSQRT EXP DEXP CEXP CDEXP LOG ALOG DLOG CLOG CDLOG LOG10 ALOG10 DLOG10 SIN DSIN CSIN CDSIN COS DCOS CCOS CDCOS " || -
    "CABS CDABS DPROD DMAX1 DMIN1 CTAN CDTAN " || -
    "TAN DTAN ASIN DASIN ACOS DACOS ATAN DATAN ATAN2 DATAN2 SINH DSINH COSH " || -
    "DCOSH TANH DTANH IAND IOR IEOR NOT ISHFT ISHFTC IBSET IBCLR BTEST IBITS " || -
    "SHIFTL SHIFTR POPCNT POPPAR LEADZ TRAILZ MASKL MASKR MASK " || -
    "LEN LEN_TRIM TRIM ADJUSTL ADJUSTR INDEX SCAN VERIFY REPEAT CHAR ICHAR " || -
    "ACHAR IACHAR LGE LGT LLE LLT NEW_LINE KIND HUGE TINY EPSILON RANGE " || -
    "PRECISION RADIX DIGITS MINEXPONENT MAXEXPONENT SELECTED_INT_KIND " || -
    "SELECTED_REAL_KIND SUM PRODUCT MAXVAL MINVAL COUNT ANY ALL SIZE SHAPE " || -
    "LBOUND UBOUND DOT_PRODUCT MAXLOC MINLOC PRESENT ALLOCATED ASSOCIATED " || -
    "TRANSFER RESHAPE PACK UNPACK SPREAD CSHIFT EOSHIFT MATMUL TRANSPOSE " || -
    "GAMMA ERF ERFC BESSEL_J0 BESSEL_J1 LOC CMPLX DCMPLX AIMAG CONJG") > 0

::method intrinsicType private
  use arg name, arg
  select
    when wordpos(name, "INT IFIX IDINT NINT IDNINT FLOOR CEILING INDEX SCAN " || -
        "VERIFY LEN LEN_TRIM ICHAR IACHAR KIND SIZE COUNT POPCNT POPPAR " || -
        "LEADZ TRAILZ IAND IOR IEOR NOT ISHFT ISHFTC IBSET IBCLR IBITS " || -
        "SHIFTL SHIFTR MASKL MASKR MASK SELECTED_INT_KIND SELECTED_REAL_KIND " || -
        "RADIX DIGITS MINEXPONENT MAXEXPONENT RANGE PRECISION LBOUND UBOUND " || -
        "SHAPE MAXLOC MINLOC") > 0 then -
      return "INTEGER"
    when wordpos(name, "REAL FLOAT SNGL AIMAG") > 0 then return "REAL"
    when wordpos(name, "CMPLX DCMPLX CONJG") > 0 then return "COMPLEX"
    when name = "DBLE" then return "DOUBLE"
    when wordpos(name, "CHAR ACHAR TRIM ADJUSTL ADJUSTR REPEAT NEW_LINE") > 0 then -
      return "CHARACTER"
    when wordpos(name, "LGE LGT LLE LLT BTEST ANY ALL PRESENT ALLOCATED ASSOCIATED") > 0 then -
      return "LOGICAL"
    when name = "ABS" then do
      parts = self~splitList(arg)
      if parts~items > 0 then do
        t = self~exprType(parts[1])
        if t = "COMPLEX" then return "REAL"
        return t
      end
      return "REAL"
    end
    when wordpos(name, "MAX1 MIN1") > 0 then return "INTEGER"
    when wordpos(name, "AMAX0 AMIN0 MAX0 MIN0 AMAX1 AMIN1") > 0 then -
      return "REAL"
    when wordpos(name, "IABS DABS AINT DINT ANINT DNINT MOD MODULO SIGN " || -
        "ISIGN DSIGN DIM IDIM DDIM MAX MIN " || -
        "SUM PRODUCT MAXVAL MINVAL DOT_PRODUCT HUGE TINY EPSILON") > 0 then do
      parts = self~splitList(arg)
      if parts~items > 0 then return self~exprType(parts[1])
      return "REAL"
    end
    when wordpos(name, "SQRT DSQRT EXP DEXP LOG ALOG DLOG LOG10 ALOG10 DLOG10 " || -
        "SIN DSIN COS DCOS TAN DTAN ASIN DASIN ACOS DACOS ATAN DATAN ATAN2 " || -
        "DATAN2 SINH DSINH COSH DCOSH TANH DTANH") > 0 then do
      parts = self~splitList(arg)
      if parts~items > 0 then do
        if self~exprType(parts[1]) = "COMPLEX" then return "COMPLEX"
        if self~exprType(parts[1]) = "DOUBLE" then return "DOUBLE"
      end
      return "REAL"
    end
    otherwise return ""
  end

::method intrinsicEval private
  expose vars dims types charLen kinds dialect
  numeric digits 18
  use arg name, argText
  select
    when wordpos(name, "CABS CDABS") > 0 then name = "ABS"
    when wordpos(name, "CSQRT CDSQRT") > 0 then name = "SQRT"
    when wordpos(name, "CEXP CDEXP") > 0 then name = "EXP"
    when wordpos(name, "CLOG CDLOG") > 0 then name = "LOG"
    when wordpos(name, "CSIN CDSIN") > 0 then name = "SIN"
    when wordpos(name, "CCOS CDCOS") > 0 then name = "COS"
    when wordpos(name, "CTAN CDTAN") > 0 then name = "TAN"
    when name = "DMAX1" then name = "MAX"
    when name = "DMIN1" then name = "MIN"
    otherwise nop
  end
  parts = .array~new
  if argText~strip \= "" then parts = self~splitList(argText)
  /* refusals first, by name */
  if wordpos(name, "PRESENT ALLOCATED ASSOCIATED") > 0 then -
    self~refuse(name"_NOT_HERE")
  if wordpos(name, "TRANSFER RESHAPE PACK UNPACK SPREAD CSHIFT EOSHIFT " || -
      "MATMUL TRANSPOSE GAMMA ERF ERFC BESSEL_J0 BESSEL_J1 LOC") > 0 then -
    self~refuse(name"_NOT_HERE")
  select
    when name = "LEN" then do
      a = parts[1]~strip
      if a~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 & -
         charLen~hasIndex(a) & charLen[a] >= 0 then return charLen[a]
      return length(self~eval(a))
    end
    when name = "LEN_TRIM" then return length(self~eval(parts[1])~strip("Trailing"))
    when name = "TRIM" then return self~eval(parts[1])~strip("Trailing")
    when name = "ADJUSTL" then do
      v = self~eval(parts[1])
      return left(v~strip("Leading"), length(v))
    end
    when name = "ADJUSTR" then do
      v = self~eval(parts[1])
      return right(v~strip("Trailing"), length(v))
    end
    when name = "INDEX" | name = "SCAN" | name = "VERIFY" then do
      str = self~eval(parts[1])
      set = self~eval(parts[2])
      back = 0
      if parts~items >= 3 then back = self~eval(parts[3]) \= 0
      if name = "INDEX" then do
        if back then return str~lastPos(set)
        return str~pos(set)
      end
      if name = "SCAN" then do
        if back then do
          do i = length(str) to 1 by -1
            if set~pos(substr(str, i, 1)) > 0 then return i
          end
          return 0
        end
        do i = 1 to length(str)
          if set~pos(substr(str, i, 1)) > 0 then return i
        end
        return 0
      end
      if back then do
        do i = length(str) to 1 by -1
          if set~pos(substr(str, i, 1)) = 0 then return i
        end
        return 0
      end
      do i = 1 to length(str)
        if set~pos(substr(str, i, 1)) = 0 then return i
      end
      return 0
    end
    when name = "REPEAT" then return copies(self~eval(parts[1]), self~eval(parts[2]))
    when name = "CHAR" | name = "ACHAR" then return d2c(self~eval(parts[1]))
    when name = "ICHAR" | name = "IACHAR" then return c2d(self~eval(parts[1])~left(1))
    when name = "NEW_LINE" then return "0A"x
    when wordpos(name, "LGE LGT LLE LLT") > 0 then do
      cmp = self~compareVals(self~eval(parts[1]), self~eval(parts[2]), "CHARACTER")
      select
        when name = "LGE" then return (cmp >= 0)
        when name = "LGT" then return (cmp > 0)
        when name = "LLE" then return (cmp <= 0)
        otherwise return (cmp < 0)
      end
    end
    when name = "KIND" then do
      a = parts[1]~strip
      if a~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 & -
         kinds~hasIndex(a) then return kinds[a]
      t = self~exprType(a)
      if t = "DOUBLE" then return 8
      return 4
    end
    when name = "SELECTED_INT_KIND" then do
      r = self~eval(parts[1])
      select
        when r <= 2 then return 1
        when r <= 4 then return 2
        when r <= 9 then return 4
        when r <= 18 then return 8
        otherwise return -1
      end
    end
    when name = "SELECTED_REAL_KIND" then do
      p = 0
      if parts~items >= 1 then do
        if parts[1]~strip \= "" then p = self~eval(parts[1])
      end
      select
        when p <= 6 then return 4
        when p <= 15 then return 8
        otherwise return -1
      end
    end
    when wordpos(name, "HUGE TINY EPSILON RANGE PRECISION RADIX DIGITS " || -
        "MINEXPONENT MAXEXPONENT") > 0 then do
      t = self~exprType(parts[1])
      select
        when name = "RADIX" then return 2
        when name = "HUGE" then do
          if t = "INTEGER" then do
            a = parts[1]~strip
            if kinds~hasIndex(a) then return dialect~huge(kinds[a])
            return dialect~huge(4)
          end
          if t = "DOUBLE" then return 1.7976931348623157E308
          return 3.4028235E38
        end
        when name = "TINY" then do
          if t = "DOUBLE" then return 2.2250738585072014E-308
          return 1.17549435E-38
        end
        when name = "EPSILON" then do
          if t = "DOUBLE" then return 2.220446049250313E-16
          return 1.1920929E-7
        end
        when name = "RANGE" then do
          if t = "INTEGER" then return 9
          if t = "DOUBLE" then return 307
          return 37
        end
        when name = "PRECISION" then do
          if t = "DOUBLE" then return 15
          return 6
        end
        when name = "DIGITS" then do
          if t = "INTEGER" then return 31
          if t = "DOUBLE" then return 53
          return 24
        end
        when name = "MINEXPONENT" then do
          if t = "DOUBLE" then return -1021
          return -125
        end
        otherwise do
          if t = "DOUBLE" then return 1024
          return 128
        end
      end
    end
    when wordpos(name, "SUM PRODUCT MAXVAL MINVAL COUNT ANY ALL MAXLOC MINLOC") > 0 then do
      if parts~items > 1 then self~refuse(name"_MASK_NOT_HERE")
      vals = self~eval(parts[1])
      if \vals~isA(.array) then self~refuse(name"_NOT_ARRAY")
      select
        when name = "SUM" then do
          v = 0
          do x over vals
            if self~isComplex(v) | self~isComplex(x) then -
              v = self~complexArith("+", v, x)
            else v = v + x
          end
          return v
        end
        when name = "PRODUCT" then do
          v = 1
          do x over vals
            if self~isComplex(v) | self~isComplex(x) then -
              v = self~complexArith("*", v, x)
            else v = v * x
          end
          return v
        end
        when name = "COUNT" then do
          v = 0
          do x over vals
            if x \= 0 then v = v + 1
          end
          return v
        end
        when name = "ANY" then do
          do x over vals
            if x \= 0 then return 1
          end
          return 0
        end
        when name = "ALL" then do
          do x over vals
            if x = 0 then return 0
          end
          return 1
        end
        when name = "MAXVAL" | name = "MAXLOC" then do
          if vals~items > 0 & self~isComplex(vals[1]) then -
            self~refuse(name"_NOT_HERE:COMPLEX")
          if vals~items = 0 then return -2147483647
          best = vals[1]
          besti = 1
          do i = 2 to vals~items
            if vals[i] > best then do; best = vals[i]; besti = i; end
          end
          if name = "MAXLOC" then return .array~of(besti)
          return best
        end
        otherwise do
          if vals~items > 0 & self~isComplex(vals[1]) then -
            self~refuse(name"_NOT_HERE:COMPLEX")
          if vals~items = 0 then return 2147483647
          best = vals[1]
          besti = 1
          do i = 2 to vals~items
            if vals[i] < best then do; best = vals[i]; besti = i; end
          end
          if name = "MINLOC" then return .array~of(besti)
          return best
        end
      end
    end
    when name = "SIZE" | name = "SHAPE" | name = "LBOUND" | name = "UBOUND" then do
      a = parts[1]~strip
      d = .nil
      if dims~hasIndex(a) then d = dims[a]
      else if dims~hasIndex(self~resolve(a)) then d = dims[self~resolve(a)]
      if name = "SIZE" then do
        if d = .nil then do
          v = self~eval(a)
          if v~isA(.array) then return v~items
          self~refuse("SIZE_NOT_ARRAY")
        end
        if parts~items >= 2 then do
          dim = self~eval(parts[2])
          tmpDim = d[dim]
        parse var tmpDim lo ":" hi
          if hi = "*" then return self~arrayValues(a)~items
          return hi - lo + 1
        end
        n = self~dimsSize(d)
        if n = 0 then return self~arrayValues(a)~items
        return n
      end
      if d = .nil then self~refuse(name"_NOT_ARRAY")
      if parts~items >= 2 & name \= "SHAPE" then do
        dim = self~eval(parts[2])
        tmpDim = d[dim]
        parse var tmpDim lo ":" hi
        if name = "LBOUND" then return lo
        return hi
      end
      out = .array~new
      do item over d
        parse var item lo ":" hi
        select
          when name = "SHAPE" then out~append(hi - lo + 1)
          when name = "LBOUND" then out~append(lo)
          otherwise out~append(hi)
        end
      end
      return out
    end
    when name = "DOT_PRODUCT" then do
      a = self~eval(parts[1])
      b = self~eval(parts[2])
      v = 0
      do i = 1 to min(a~items, b~items)
        ai = a[i]
        /* Fortran conjugates the first argument for complex */
        if self~isComplex(ai) then ai = .FtComplex~new(ai~re, -ai~im)
        if self~isComplex(ai) | self~isComplex(b[i]) then -
          v = self~complexArith("+", v, self~complexArith("*", ai, b[i]))
        else v = v + ai * b[i]
      end
      return v
    end
    otherwise nop
  end
  /* scalar numeric and bit intrinsics */
  vals = .array~new
  do part over parts
    if part~strip = "" then vals~append(0)
    else vals~append(self~eval(part))
  end
  /* complex intrinsics, and a named refusal for the rest */
  if wordpos(name, "CMPLX DCMPLX") > 0 then do
    if vals~items >= 1 & self~isComplex(vals[1]) then do
      if vals~items >= 2 then self~refuse("CMPLX_NOT_HERE:two-complex")
      return vals[1]
    end
    im = 0
    if vals~items >= 2 then im = vals[2]
    if self~isComplex(im) then self~refuse("CMPLX_NOT_HERE:complex-imag")
    return .FtComplex~new(vals[1] + 0, im + 0)
  end
  if vals~items >= 1 & self~isComplex(vals[1]) then do
    z = vals[1]
    select
      when name = "ABS" then return self~complexAbs(z)
      when name = "AIMAG" then return z~im
      when name = "CONJG" then return .FtComplex~new(z~re, -z~im)
      when wordpos(name, "REAL FLOAT SNGL DBLE") > 0 then return z~re
      when wordpos(name, "INT IFIX IDINT") > 0 then return trunc(z~re)
      when name = "EXP" | name = "DEXP" then return self~complexExp(z)
      when wordpos(name, "LOG ALOG DLOG") > 0 then return self~complexLog(z)
      when name = "SQRT" | name = "DSQRT" then do
        /* principal root by the direct formula: exact on the axes,
           where exp/log would leave cos(pi/2) noise behind */
        if z~re = 0 & z~im = 0 then return .FtComplex~new(0, 0)
        r = self~complexAbs(z)
        re = self~sqrtReal((r + z~re) / 2)
        im = self~sqrtReal((r - z~re) / 2)
        if z~im < 0 then im = -im
        return .FtComplex~new(re, im)
      end
      when name = "SIN" | name = "DSIN" then do
        /* sin(a+bi) = sin a cosh b + i cos a sinh b */
        return .FtComplex~new( -
          self~sinReal(z~re) * self~coshReal(z~im), -
          self~cosReal(z~re) * self~sinhReal(z~im))
      end
      when name = "COS" | name = "DCOS" then do
        return .FtComplex~new( -
          self~cosReal(z~re) * self~coshReal(z~im), -
          -self~sinReal(z~re) * self~sinhReal(z~im))
      end
      when name = "TAN" | name = "DTAN" then do
        sn = .FtComplex~new(self~sinReal(z~re) * self~coshReal(z~im), -
          self~cosReal(z~re) * self~sinhReal(z~im))
        cs = .FtComplex~new(self~cosReal(z~re) * self~coshReal(z~im), -
          -self~sinReal(z~re) * self~sinhReal(z~im))
        return self~complexArith("/", sn, cs)
      end
      otherwise self~refuse("INTRINSIC_NOT_HERE:"name":COMPLEX")
    end
  end
  if wordpos(name, "AIMAG CONJG") > 0 then -
    self~refuse("INTRINSIC_NOT_HERE:"name":not-complex")
  select
    when wordpos(name, "ABS IABS DABS") > 0 then return abs(vals[1])
    when wordpos(name, "INT IFIX IDINT") > 0 then return trunc(vals[1])
    when wordpos(name, "NINT IDNINT") > 0 then do
      if vals[1] >= 0 then return trunc(vals[1] + 0.5)
      return -trunc(-vals[1] + 0.5)
    end
    when wordpos(name, "REAL FLOAT SNGL DBLE") > 0 then return vals[1] + 0
    when wordpos(name, "AINT DINT") > 0 then return trunc(vals[1])
    when wordpos(name, "ANINT DNINT") > 0 then do
      if vals[1] >= 0 then return trunc(vals[1] + 0.5)
      return -trunc(-vals[1] + 0.5)
    end
    when name = "FLOOR" then do
      v = trunc(vals[1])
      if vals[1] < v then v = v - 1
      return v
    end
    when name = "CEILING" then do
      v = trunc(vals[1])
      if vals[1] > v then v = v + 1
      return v
    end
    when wordpos(name, "MOD AMOD DMOD") > 0 then do
      if vals[2] = 0 then self~refuse("DIV_ZERO")
      if datatype(vals[1], "W") & datatype(vals[2], "W") then -
        return vals[1] - trunc(vals[1] / vals[2]) * vals[2]
      return vals[1] - trunc(vals[1] / vals[2]) * vals[2]
    end
    when name = "MODULO" then do
      if vals[2] = 0 then self~refuse("DIV_ZERO")
      v = vals[1] - trunc(vals[1] / vals[2]) * vals[2]
      if v \= 0 & ((v < 0) \= (vals[2] < 0)) then v = v + vals[2]
      return v
    end
    when wordpos(name, "SIGN ISIGN DSIGN") > 0 then do
      if vals[2] >= 0 then return abs(vals[1])
      return -abs(vals[1])
    end
    when wordpos(name, "DIM IDIM DDIM") > 0 then return max(0, vals[1] - vals[2])
    when name = "DPROD" then return vals[1] * vals[2]
    when wordpos(name, "MAX AMAX0 AMAX1 MAX0 MAX1") > 0 then do
      v = vals[1]
      do i = 2 to vals~items
        v = max(v, vals[i])
      end
      if name = "MAX1" then return trunc(v)
      return v
    end
    when wordpos(name, "MIN AMIN0 AMIN1 MIN0 MIN1") > 0 then do
      v = vals[1]
      do i = 2 to vals~items
        v = min(v, vals[i])
      end
      if name = "MIN1" then return trunc(v)
      return v
    end
    when wordpos(name, "SQRT DSQRT") > 0 then -
      return self~sqrtReal(vals[1])
    when wordpos(name, "EXP DEXP") > 0 then return self~expReal(vals[1])
    when wordpos(name, "LOG ALOG DLOG") > 0 then do
      if vals[1] <= 0 then self~refuse("LOG_DOMAIN")
      return self~logReal(vals[1])
    end
    when wordpos(name, "LOG10 ALOG10 DLOG10") > 0 then do
      if vals[1] <= 0 then self~refuse("LOG_DOMAIN")
      return self~logReal(vals[1]) / self~logReal(10)
    end
    when wordpos(name, "SIN DSIN") > 0 then return self~sinReal(vals[1])
    when wordpos(name, "COS DCOS") > 0 then return self~cosReal(vals[1])
    when wordpos(name, "TAN DTAN") > 0 then do
      c = self~cosReal(vals[1])
      if c = 0 then self~refuse("TAN_DOMAIN")
      return self~sinReal(vals[1]) / c
    end
    when wordpos(name, "ASIN DASIN") > 0 then do
      if abs(vals[1]) > 1 then self~refuse("ASIN_DOMAIN")
      if abs(vals[1]) = 1 then return vals[1] * 1.5707963267948966
      return self~atanReal(vals[1] / self~expReal(0.5 * self~logReal(1 - vals[1]**2)))
    end
    when wordpos(name, "ACOS DACOS") > 0 then do
      if abs(vals[1]) > 1 then self~refuse("ACOS_DOMAIN")
      if vals[1] = 1 then return 0
      if vals[1] = -1 then return 3.141592653589793
      return 1.5707963267948966 - -
        self~atanReal(vals[1] / self~expReal(0.5 * self~logReal(1 - vals[1]**2)))
    end
    when wordpos(name, "ATAN DATAN") > 0 then return self~atanReal(vals[1])
    when wordpos(name, "ATAN2 DATAN2") > 0 then -
      return self~atan2Real(vals[1], vals[2])
    when wordpos(name, "SINH DSINH") > 0 then do
      if abs(vals[1]) < 0.001 then -
        return vals[1] + vals[1]**3 / 6
      return (self~expReal(vals[1]) - self~expReal(-vals[1])) / 2
    end
    when wordpos(name, "COSH DCOSH") > 0 then do
      if abs(vals[1]) < 0.001 then -
        return 1 + vals[1]**2 / 2
      return (self~expReal(vals[1]) + self~expReal(-vals[1])) / 2
    end
    when wordpos(name, "TANH DTANH") > 0 then do
      if abs(vals[1]) < 0.001 then -
        return vals[1] - vals[1]**3 / 3
      if vals[1] > 20 then return 1
      if vals[1] < -20 then return -1
      e = self~expReal(2 * vals[1])
      return (e - 1) / (e + 1)
    end
    when name = "IAND" then return self~bitAnd(vals[1], vals[2])
    when name = "IOR" then return self~bitOr(vals[1], vals[2])
    when name = "IEOR" then return self~bitXor(vals[1], vals[2])
    when name = "NOT" then return self~bitNot(vals[1])
    when name = "ISHFT" then return self~bitShift(vals[1], vals[2])
    when name = "ISHFTC" then do
      size = 32
      if vals~items >= 3 then size = vals[3]
      shift = vals[2] // size
      if shift < 0 then shift = shift + size
      mask = 2**size - 1
      u = self~bitAnd(vals[1], mask)
      v = self~bitOr(self~bitShift(u, shift), self~bitShift(u, shift - size))
      return self~bitAnd(v, mask)
    end
    when name = "SHIFTL" then return self~bitShift(vals[1], vals[2])
    when name = "SHIFTR" then do
      u = vals[1]
      if u < 0 then u = u + 4294967296
      return self~toSigned(u % (2**vals[2]))
    end
    when name = "IBSET" then return self~bitOr(vals[1], 2**vals[2])
    when name = "IBCLR" then return self~bitAnd(vals[1], self~bitNot(2**vals[2]))
    when name = "BTEST" then -
      return (self~bitAnd(vals[1], 2**vals[2]) \= 0)
    when name = "IBITS" then do
      mask = 2**vals[3] - 1
      return self~bitAnd(self~bitShift(vals[1], -vals[2]), mask)
    end
    when name = "POPCNT" | name = "POPPAR" then do
      u = vals[1]
      if u < 0 then u = u + 4294967296
      n = 0
      do 32
        n = n + (u // 2)
        u = u % 2
      end
      if name = "POPPAR" then return n // 2
      return n
    end
    when name = "LEADZ" then do
      u = vals[1]
      if u < 0 then return 0
      if u = 0 then return 32
      n = 0
      bit = 2**31
      do while self~bitAnd(u, bit) = 0
        n = n + 1
        bit = bit % 2
      end
      return n
    end
    when name = "TRAILZ" then do
      u = vals[1]
      if u = 0 then return 32
      n = 0
      do while (u // 2) = 0
        n = n + 1
        u = u % 2
      end
      return n
    end
    when name = "MASKL" then return self~bitShift(-1, 32 - vals[1])
    when name = "MASKR" then return 2**vals[1] - 1
    when name = "MASK" then do
      if vals[2] = 0 then return 2**vals[1] - 1
      return self~bitShift(-1, 32 - vals[1])
    end
    otherwise self~refuse("INTRINSIC_NOT_HERE:"name)
  end

::method toSigned private
  numeric digits 18
  use arg u
  u = u // 4294967296
  if u < 0 then u = u + 4294967296
  if u >= 2147483648 then return u - 4294967296
  return u

::method toUnsigned private
  numeric digits 18
  use arg v
  u = trunc(v) // 4294967296
  if u < 0 then u = u + 4294967296
  return u

::method expReal private
  numeric digits 18
  use arg x
  if x > 709 then self~refuse("EXP_OVERFLOW")
  if x < -745 then return 0
  ln2 = 0.6931471805599453
  k = trunc(x / ln2 + 0.5)
  if x < 0 then k = trunc(x / ln2 - 0.5)
  r = x - k * ln2
  sum = 1
  term = 1
  do i = 1 to 25
    term = term * r / i
    sum = sum + term
  end
  if k >= 0 then return sum * (2**k)
  return sum / (2**(-k))

::method logReal private
  numeric digits 18
  use arg x
  ln2 = 0.6931471805599453
  k = 0
  m = x
  do while m >= 1.4142135623730951
    m = m / 2
    k = k + 1
  end
  do while m < 0.7071067811865476
    m = m * 2
    k = k - 1
  end
  z = (m - 1) / (m + 1)
  z2 = z * z
  sum = 0
  term = z
  do i = 1 to 31 by 2
    sum = sum + term / i
    term = term * z2
  end
  return k * ln2 + 2 * sum

::method sinhReal private
  numeric digits 18
  use arg x
  return (self~expReal(x) - self~expReal(-x)) / 2

::method coshReal private
  numeric digits 18
  use arg x
  return (self~expReal(x) + self~expReal(-x)) / 2

::method sinReal private
  numeric digits 18
  use arg x
  pi = 3.141592653589793
  x = x - trunc(x / (2 * pi)) * 2 * pi
  if x > pi then x = x - 2 * pi
  if x < -pi then x = x + 2 * pi
  sum = x
  term = x
  do i = 3 to 25 by 2
    term = -term * x * x / ((i - 1) * i)
    sum = sum + term
  end
  return sum

::method cosReal private
  numeric digits 18
  use arg x
  pi = 3.141592653589793
  x = x - trunc(x / (2 * pi)) * 2 * pi
  if x > pi then x = x - 2 * pi
  if x < -pi then x = x + 2 * pi
  sum = 1
  term = 1
  do i = 2 to 24 by 2
    term = -term * x * x / ((i - 1) * i)
    sum = sum + term
  end
  return sum

::method atanReal private
  numeric digits 18
  use arg x
  pi = 3.141592653589793
  sign = 1
  if x < 0 then do
    sign = -1
    x = -x
  end
  invert = 0
  if x > 1 then do
    invert = 1
    x = 1 / x
  end
  /* halve the argument twice: atan(x) = 2*atan(x/(1+sqrt(1+x^2))) */
  do 2
    x = x / (1 + self~expReal(0.5 * self~logReal(1 + x * x)))
  end
  sum = x
  term = x
  do i = 3 to 25 by 2
    term = -term * x * x
    sum = sum + term / i
  end
  sum = sum * 4
  if invert then sum = pi / 2 - sum
  return sign * sum

::method powReal private
  numeric digits 18
  use arg a, b
  if b = trunc(b) & abs(b) < 10000 then do
    if b >= 0 then return self~powInt(a, b)
    if a = 0 then self~refuse("DIV_ZERO")
    return 1 / self~powInt(a, -b)
  end
  if a < 0 then self~refuse("POW_DOMAIN")
  if a = 0 then do
    if b < 0 then self~refuse("DIV_ZERO")
    if b = 0 then return 1
    return 0
  end
  return self~expReal(b * self~logReal(a))


::method bitAnd private
  numeric digits 18
  use arg a, b
  a = self~toUnsigned(a)
  b = self~toUnsigned(b)
  r = 0
  m = 1
  do 32
    if (a // 2) = 1 & (b // 2) = 1 then r = r + m
    a = a % 2
    b = b % 2
    m = m * 2
  end
  return self~toSigned(r)


::method bitXor private
  numeric digits 18
  use arg a, b
  a = self~toUnsigned(a)
  b = self~toUnsigned(b)
  r = 0
  m = 1
  do 32
    if (a // 2) \= (b // 2) then r = r + m
    a = a % 2
    b = b % 2
    m = m * 2
  end
  return self~toSigned(r)


::method bitNot private
  numeric digits 18
  use arg a
  return self~toSigned(4294967295 - self~toUnsigned(a))


::method bitShift private
  numeric digits 18
  use arg a, n
  if n >= 32 then return 0
  if n <= -32 then do
    if a < 0 then return -1
    return 0
  end
  if n = 0 then return self~toSigned(self~toUnsigned(a))
  if n > 0 then return self~toSigned(self~toUnsigned(a) * (2**n))
  /* arithmetic right shift */
  u = self~toUnsigned(a)
  v = u % (2**(-n))
  if a < 0 then v = v + (4294967296 - 2**(32 + n))
  return self~toSigned(v)


::method bitOr private
  numeric digits 18
  use arg a, b
  a = self~toUnsigned(a)
  b = self~toUnsigned(b)
  r = 0
  m = 1
  do 32
    if (a // 2) = 1 | (b // 2) = 1 then r = r + m
    a = a % 2
    b = b % 2
    m = m * 2
  end
  return self~toSigned(r)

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


::method findBinary private
  /* last top-level occurrence of any op in the space-separated list;
     returns "pos op" or "0 " */
  use arg expr, ops
  depth = 0
  inq = 0
  q = ""
  foundPos = 0
  foundOp = ""
  i = 1
  do while i <= length(expr)
    c = substr(expr, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do; inq = 1; q = c; end
    else if inq = 1 & c = q then do
      if substr(expr, i+1, 1) = q then i = i + 1
      else inq = 0
    end
    else if inq = 0 then do
      if c = "(" then depth = depth + 1
      if c = ")" then depth = depth - 1
      if depth = 0 then do
        do w = 1 to ops~words
          op = ops~word(w)
          if substr(expr, i, length(op)) = op then do
            foundPos = i
            foundOp = op
            i = i + length(op) - 1
            leave
          end
        end
      end
    end
    i = i + 1
  end
  return foundPos foundOp

::method promoteType private
  use arg a, b
  if a = "COMPLEX" | b = "COMPLEX" then return "COMPLEX"
  if a = "DOUBLE" | b = "DOUBLE" then return "DOUBLE"
  if a = "REAL" | b = "REAL" then return "REAL"
  if a = "INTEGER" & b = "INTEGER" then return "INTEGER"
  if a = "" then return b
  if b = "" then return a
  return a

::method exprType private
  expose types dims funcInfo stmtFuncs
  use arg expr
  expr = expr~strip
  if expr = "" then return ""
  if expr = ".TRUE." | expr = ".FALSE." then return "LOGICAL"
  if expr~left(1) = "'" | expr~left(1) = '"' then return "CHARACTER"
  if expr~length >= 3 & wordpos(expr~left(1), "Z B O X") > 0 & -
     expr~substr(2,1) = "'" then return "INTEGER"
  if expr~left(2) = "(/" then do
    inner = expr~substr(3, expr~length - 4)
    parts = self~splitList(inner)
    if parts~items > 0 then return self~exprType(parts[1])
    return "INTEGER"
  end
  if self~isNumericLiteral(expr) & -
     expr~pos("D") + expr~pos("E") + expr~pos(".") > 0 then -
    return "REAL"
  if expr~datatype("W") then return "INTEGER"
  if expr~left(1) = "(" & self~matchingParen(expr, 1) = expr~length then do
    inner = expr~substr(2, expr~length - 2)
    if self~splitList(inner)~items = 2 then return "COMPLEX"
    return self~exprType(inner)
  end
  parse value self~findBinary(expr, ".EQV. .NEQV. .OR. .AND.") with p op
  if p > 0 then return "LOGICAL"
  if expr~abbrev(".NOT.") then return "LOGICAL"
  parse value self~findBinary(expr, ".LE. .GE. .EQ. .NE. .LT. .GT. <= >= == /= < >") with p op
  if p > 0 then return "LOGICAL"
  parse value self~findBinary(expr, "//") with p op
  if p > 0 then return "CHARACTER"
  parse value self~findAdditive(expr) with p op
  if p > 0 then return self~promoteType( -
    self~exprType(expr~substr(1, p - 1)), self~exprType(expr~substr(p + 1)))
  parse value self~findMultiplicative(expr) with p op
  if p > 0 then return self~promoteType( -
    self~exprType(expr~substr(1, p - 1)), self~exprType(expr~substr(p + 1)))
  p = self~findOp(expr, "**")
  if p > 0 then return self~promoteType( -
    self~exprType(expr~substr(1, p - 1)), self~exprType(expr~substr(p + 2)))
  if expr~left(1) = "-" | expr~left(1) = "+" then -
    return self~exprType(expr~substr(2))
  if expr~pos("(") > 0 then do
    np = self~splitNameParen(expr)
    name = np["name"]
    arg = np["arg"]
    if self~findOp(arg, ":") > 0 & self~typeOfName(name) = "CHARACTER" & -
       \dims~hasIndex(name) then return "CHARACTER"
    t = self~intrinsicType(name, arg)
    if t \= "" then return t
    if funcInfo~hasIndex(name) then do
      ft = funcInfo[name]["type"]
      if ft \= "" & ft \= "FUNCTION" then return ft
    end
    return self~typeOfName(name)
  end
  return self~typeOfName(expr)

::method findAdditive private
  use arg expr
  depth = 0
  inq = 0
  q = ""
  foundPos = 0
  foundOp = ""
  i = 1
  do while i <= length(expr)
    c = substr(expr, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do; inq = 1; q = c; end
    else if inq = 1 & c = q then do
      if substr(expr, i+1, 1) = q then i = i + 1
      else inq = 0
    end
    else if inq = 0 then do
      if c = "(" then depth = depth + 1
      if c = ")" then depth = depth - 1
      if depth = 0 & (c = "+" | c = "-") & i > 1 then do
        prevIdx = i - 1
        do while prevIdx > 1 & substr(expr, prevIdx, 1) = " "
          prevIdx = prevIdx - 1
        end
        prev = substr(expr, prevIdx, 1)
        if prev~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.)") = 0 | -
           prev = "'" | prev = '"' then do
          /* exponent sign: 1.0E-3 */
          if (prev = "E" | prev = "D") & prevIdx > 1 & -
             substr(expr, max(1, prevIdx - 1), 1)~verify("0123456789.") = 0 then nop
          else do
            foundPos = i
            foundOp = c
          end
        end
      end
    end
    i = i + 1
  end
  return foundPos foundOp

::method findMultiplicative private
  use arg expr
  depth = 0
  inq = 0
  q = ""
  foundPos = 0
  foundOp = ""
  i = 1
  do while i <= length(expr)
    c = substr(expr, i, 1)
    if inq = 0 & (c = "'" | c = '"') then do; inq = 1; q = c; end
    else if inq = 1 & c = q then do
      if substr(expr, i+1, 1) = q then i = i + 1
      else inq = 0
    end
    else if inq = 0 then do
      if c = "(" then depth = depth + 1
      if c = ")" then depth = depth - 1
      if depth = 0 & i > 1 then do
        if c = "*" & substr(expr, i + 1, 1) \= "*" & -
           substr(expr, i - 1, 1) \= "*" then do
          foundPos = i; foundOp = "*"
        end
        if c = "/" & substr(expr, i + 1, 1) \= "/" & -
           substr(expr, i + 1, 1) \= "=" & -
           substr(expr, i - 1, 1) \= "/" then do
          foundPos = i; foundOp = "/"
        end
      end
    end
    i = i + 1
  end
  return foundPos foundOp



::method isNumericLiteral private
  use arg expr
  i = 1
  if substr(expr, i, 1) = "+" | substr(expr, i, 1) = "-" then i = i + 1
  digits = 0
  do while i <= length(expr) & substr(expr, i, 1)~datatype("W")
    i = i + 1
    digits = digits + 1
  end
  if substr(expr, i, 1) = "." then do
    i = i + 1
    do while i <= length(expr) & substr(expr, i, 1)~datatype("W")
      i = i + 1
      digits = digits + 1
    end
  end
  if digits = 0 then return 0
  if i > length(expr) then return 1
  c = substr(expr, i, 1)
  if c \= "E" & c \= "D" then return 0
  i = i + 1
  if substr(expr, i, 1) = "+" | substr(expr, i, 1) = "-" then i = i + 1
  expDigits = 0
  do while i <= length(expr) & substr(expr, i, 1)~datatype("W")
    i = i + 1
    expDigits = expDigits + 1
  end
  return expDigits > 0 & i > length(expr)

::method eval private
  expose vars failDiv aliases dims types charLen funcInfo stmtFuncs externalNames libraryProcs
  numeric digits 18
  use arg expr
  expr = expr~strip
  if expr = "" then return 0
  if expr = ".TRUE." then return 1
  if expr = ".FALSE." then return 0
  /* character literal */
  if (expr~left(1) = "'" | expr~left(1) = '"') & expr~length >= 2 then do
    q = expr~left(1)
    i = 2
    isLiteral = 0
    do while i <= expr~length
      if substr(expr, i, 1) = q then do
        if substr(expr, i + 1, 1) = q then i = i + 2
        else do
          isLiteral = (i = expr~length)
          leave
        end
      end
      else i = i + 1
    end
    if isLiteral then do
      body = expr~substr(2, expr~length - 2)
      return body~changeStr(q||q, q)
    end
  end
  /* BOZ constants */
  if expr~length >= 3 & wordpos(expr~left(1), "Z B O X") > 0 & -
     expr~substr(2,1) = "'" & expr~right(1) = "'" then do
    digits = expr~substr(3, expr~length - 3)
    select
      when expr~left(1) = "B" then do
        v = 0
        do i = 1 to length(digits)
          v = v * 2 + substr(digits, i, 1)
        end
        return v
      end
      when expr~left(1) = "O" then do
        v = 0
        do i = 1 to length(digits)
          v = v * 8 + substr(digits, i, 1)
        end
        return v
      end
      otherwise return digits~x2d
    end
  end
  /* numeric literal */
  if self~isNumericLiteral(expr) then -
    return expr~changeStr("D", "E") + 0
  /* array constructor */
  if expr~left(2) = "(/" & expr~right(2) = "/)" then do
    inner = expr~substr(3, expr~length - 4)
    out = .array~new
    do item over self~expandItems(inner)
      v = self~eval(item)
      if v~isA(.array) then do
        do x over v
          out~append(x)
        end
      end
      else out~append(v)
    end
    return out
  end
  if expr~left(1) = "[" & expr~right(1) = "]" then do
    inner = expr~substr(2, expr~length - 2)
    out = .array~new
    do item over self~expandItems(inner)
      out~append(self~eval(item))
    end
    return out
  end
  /* parenthesized */
  if expr~left(1) = "(" & self~matchingParen(expr, 1) = expr~length then do
    inner = expr~substr(2, expr~length - 2)
    parts = self~splitList(inner)
    if parts~items = 2 then do
      /* complex literal (re,im); parts are expressions here,
         Fortran wants constants, accepting more is stated */
      re = self~eval(parts[1]~strip)
      im = self~eval(parts[2]~strip)
      if self~isComplex(re) | self~isComplex(im) then -
        self~refuse("COMPLEX_LITERAL_NOT_HERE")
      if \datatype(re, "N") | \datatype(im, "N") then -
        self~refuse("COMPLEX_LITERAL_NOT_HERE")
      return .FtComplex~new(re + 0, im + 0)
    end
    if parts~items > 2 then self~refuse("EXPR_NOT_HERE:"expr)
    return self~eval(inner)
  end
  /* logical operators, lowest precedence first */
  parse value self~findBinary(expr, ".EQV. .NEQV.") with p op
  if p > 0 then do
    a = self~eval(expr~substr(1, p - 1)) \= 0
    b = self~eval(expr~substr(p + length(op))) \= 0
    if op = ".EQV." then return (a = b)
    return (a \= b)
  end
  parse value self~findBinary(expr, ".OR.") with p op
  if p > 0 then do
    if self~eval(expr~substr(1, p - 1)) \= 0 then return 1
    return (self~eval(expr~substr(p + 4)) \= 0)
  end
  parse value self~findBinary(expr, ".AND.") with p op
  if p > 0 then do
    if self~eval(expr~substr(1, p - 1)) = 0 then return 0
    return (self~eval(expr~substr(p + 5)) \= 0)
  end
  if expr~abbrev(".NOT.") then -
    return (self~eval(expr~substr(6)) = 0)
  /* relational */
  parse value self~findBinary(expr, ".LE. .GE. .EQ. .NE. .LT. .GT. <= >= == /= < >") with p op
  if p > 0 then do
    left = expr~substr(1, p - 1)
    right = expr~substr(p + length(op))
    if (self~exprType(left) = "COMPLEX" | self~exprType(right) = "COMPLEX") & -
       wordpos(op, ".EQ. .NE. == /=") = 0 then -
      self~refuse("RELATIONAL_NOT_HERE:COMPLEX "op)
    cmp = self~compareVals(self~eval(left), self~eval(right), -
      self~exprType(left))
    select
      when op = ".LT." | op = "<" then return (cmp < 0)
      when op = ".LE." | op = "<=" then return (cmp <= 0)
      when op = ".GT." | op = ">" then return (cmp > 0)
      when op = ".GE." | op = ">=" then return (cmp >= 0)
      when op = ".EQ." | op = "==" then return (cmp = 0)
      otherwise return (cmp \= 0)
    end
  end
  /* concatenation */
  parse value self~findBinary(expr, "//") with p op
  if p > 0 then do
    left = expr~substr(1, p - 1)
    right = expr~substr(p + 2)
    if self~exprType(left) \= "CHARACTER" | -
       self~exprType(right) \= "CHARACTER" then -
      self~refuse("CONCAT_TYPE")
    return self~eval(left) || self~eval(right)
  end
  /* additive */
  parse value self~findAdditive(expr) with p op
  if p > 0 then do
    left = expr~substr(1, p - 1)
    right = expr~substr(p + 1)
    a = self~eval(left)
    b = self~eval(right)
    if self~isComplex(a) | self~isComplex(b) then -
      return self~complexArith(op, a, b)
    if op = "+" then v = a + b
    else v = a - b
    if self~exprType(left) = "INTEGER" & self~exprType(right) = "INTEGER" then -
      return self~checkInt(v)
    return v
  end
  /* multiplicative */
  parse value self~findMultiplicative(expr) with p op
  if p > 0 then do
    left = expr~substr(1, p - 1)
    right = expr~substr(p + 1)
    a = self~eval(left)
    b = self~eval(right)
    if self~isComplex(a) | self~isComplex(b) then -
      return self~complexArith(op, a, b)
    intOp = self~exprType(left) = "INTEGER" & self~exprType(right) = "INTEGER"
    if op = "*" then do
      v = a * b
      if intOp then return self~checkInt(v)
      return v
    end
    if failDiv then self~refuse("DIV_ZERO")
    if b = 0 then self~refuse("DIV_ZERO")
    if intOp then return trunc(a / b)
    return a / b
  end
  /* unary sign binds less tightly than ** */
  if expr~left(1) = "-" | expr~left(1) = "+" then do
    rest = expr~substr(2)~strip
    v = self~eval(rest)
    if expr~left(1) = "-" then do
      if self~isComplex(v) then return .FtComplex~new(-v~re, -v~im)
      if self~exprType(rest) = "INTEGER" then return self~checkInt(-v)
      return -v
    end
    return v
  end
  /* power, right associative */
  p = self~findOp(expr, "**")
  if p > 0 then do
    left = expr~substr(1, p - 1)
    right = expr~substr(p + 2)
    a = self~eval(left)
    b = self~eval(right)
    if self~isComplex(a) | self~isComplex(b) then -
      return self~complexArith("**", a, b)
    if self~exprType(left) = "INTEGER" & self~exprType(right) = "INTEGER" then do
      if b < 0 then do
        if a = 1 then return 1
        if a = -1 then return 1 - 2 * (abs(b) // 2)
        if a = 0 then self~refuse("DIV_ZERO")
        return 0
      end
      return self~checkInt(self~powInt(a, b))
    end
    return self~powReal(a, b)
  end
  /* character array element substring NAME(i,j)(lo:hi) */
  if expr~pos("(") > 0 & expr~right(1) = ")" then do
    openP = expr~pos("(")
    closeP = self~matchingParen(expr, openP)
    if closeP < expr~length & expr~substr(closeP + 1, 1) = "(" then do
      nm = expr~substr(1, openP - 1)~strip
      if dims~hasIndex(nm) then do
        idxVals = .array~new
        do part over self~splitList(expr~substr(openP + 1, closeP - openP - 1))
          idxVals~append(self~eval(part~strip))
        end
        cur = self~loadElement(nm, idxVals)
        sub = expr~substr(closeP + 2, expr~length - closeP - 2)
        parse var sub lo ":" hi
        if lo = "" then lo = 1
        else lo = self~eval(lo)
        if hi = "" then hi = cur~length
        else hi = self~eval(hi)
        if lo > hi then return ""
        return cur~substr(lo, hi - lo + 1)
      end
    end
  end
  /* primary: name(args) */
  if expr~pos("(") > 0 & expr~right(1) = ")" then do
    open = expr~pos("(")
    name = expr~substr(1, open - 1)~strip
    if name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 & -
       self~matchingParen(expr, open) = expr~length then do
      arg = expr~substr(open + 1, expr~length - open - 1)
      if vars~hasIndex(name) & vars[name]~isA(.string) then -
        if vars[name]~abbrev("PROC:") then -
          return self~doFunction(name, arg)
      if libraryProcs~hasIndex(name) & \stmtFuncs~hasIndex(name) then -
        return self~callLibrary(name, arg, "FUNCTION")
      if self~isIntrinsic(name) & \stmtFuncs~hasIndex(name) & -
         \funcInfo~hasIndex(name) then -
        return self~intrinsicEval(name, arg)
      if stmtFuncs~hasIndex(name) | funcInfo~hasIndex(name) | -
         externalNames~hasIndex(name) then -
        return self~doFunction(name, arg)
      if self~typeOfName(name) = "CHARACTER" & \dims~hasIndex(name) & -
         self~findOp(arg, ":") > 0 then do
        resolved = self~resolve(name)
        if \vars~hasIndex(resolved) then -
          self~refuse("UNDEFINED_VARIABLE:"name)
        cur = vars[resolved]
        colon = self~findOp(arg, ":")
        lo = arg~substr(1, colon - 1)~strip
        hi = arg~substr(colon + 1)~strip
        if lo = "" then lo = 1
        else lo = self~eval(lo)
        if hi = "" then hi = length(cur)
        else hi = self~eval(hi)
        if lo < 1 | hi > length(cur) | lo > hi + 1 then -
          self~refuse("BOUNDS:"name)
        if lo > hi then return ""
        return cur~substr(lo, hi - lo + 1)
      end
      if dims~hasIndex(name) | -
         (vars~hasIndex(self~resolve(name)) & -
          vars[self~resolve(name)]~isA(.array)) then do
        if self~findOp(arg, ":") > 0 then do
          parts = self~splitList(arg)
          if parts~items \= 1 then self~refuse("SECTION_NOT_HERE:"name)
          colon = self~findOp(arg, ":")
          lo = arg~substr(1, colon - 1)~strip
          hi = arg~substr(colon + 1)~strip
          stride = 1
          if hi~pos(":") > 0 then do
            parse var hi hi ":" stride
            stride = self~eval(stride~strip)
          end
          if lo = "" then lo = 1
          else lo = self~eval(lo)
          if hi = "" then do
            tmpDim = dims[name][1]
            parse var tmpDim . ":" hi
          end
          else hi = self~eval(hi)
          out = .array~new
          v = lo
          do while (stride > 0 & v <= hi) | (stride < 0 & v >= hi)
            out~append(self~loadElement(name, .array~of(v)))
            v = v + stride
          end
          return out
        end
        idxVals = .array~new
        do part over self~splitList(arg)
          idxVals~append(self~eval(part~strip))
        end
        return self~loadElement(name, idxVals)
      end
      return self~doFunction(name, arg)
    end
  end
  /* Hollerith constant: nH followed by n characters */
  if expr~left(1)~datatype("W") then do
    j = 1
    do while j <= expr~length & expr~substr(j, 1)~datatype("W")
      j = j + 1
    end
    if expr~substr(j, 1) = "H" then do
      n = expr~substr(1, j - 1)
      return expr~substr(j + 1, n)
    end
  end
  /* plain name */
  if expr~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 & -
     expr~left(1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ_") = 0 then do
    if self~typeOfName(expr) = "" then self~refuse("UNDECLARED:"expr)
    resolved = self~resolve(expr)
    if vars~hasIndex(resolved) then do
      if vars[resolved]~isA(.array) then return self~arrayValues(expr)
      return vars[resolved]
    end
    if dims~hasIndex(expr) then return self~arrayValues(expr)
    self~refuse("UNDEFINED_VARIABLE:"expr)
  end
  self~refuse("EXPR_NOT_HERE:"expr)

::method loadElement private
  expose vars types
  use arg name, idxVals
  resolved = self~resolve(name)
  flat = self~flatIndex(name, idxVals)
  if vars~hasIndex(resolved) & vars[resolved]~isA(.array) & -
     vars[resolved]~hasIndex(flat) then return vars[resolved][flat]
  return self~defaultValue(self~typeOfName(name), name)

::method powInt private
  numeric digits 18
  use arg a, b
  acc = 1
  base = a
  e = b
  do while e > 0
    if e // 2 = 1 then acc = acc * base
    e = e % 2
    if e > 0 then base = base * base
  end
  return acc

::method debugDump
  expose code steps
  say "code items:" code~items "steps:" steps
  do i = 1 to code~items
    say i code[i]["kind"] "[" code[i]["text"] "]"
  end

::method syncModuleVarsIn private
  expose vars moduleStore
  do modName over moduleStore~allIndexes
    store = moduleStore[modName]
    do canonical over store["vars"]~allIndexes
      vars[canonical] = store["vars"][canonical]
    end
  end
  return

::method syncModuleVarsOut private
  expose vars moduleStore
  do modName over moduleStore~allIndexes
    store = moduleStore[modName]
    do canonical over store["vars"]~allIndexes
      if vars~hasIndex(canonical) then -
        store["vars"][canonical] = vars[canonical]
    end
  end
  return

::method skipModule private
  expose code
  use arg pc
  do i = pc + 1 to code~items
    if code[i]["kind"] = "ENDUNIT" & -
       code[i]["text"]~abbrev("END MODULE") then return i + 1
  end
  self~refuse("MODULE_WITHOUT_END")

::method initModules private
  /* execute each module specification part once, in dependency
     order, and capture its entities under canonical MOD$NAME keys */
  expose code modulesInfo moduleOrder moduleStore inModuleSpec currentPrivate currentPublic defaultPrivate vars types dims charLen kinds params aliases stmtFuncs funcInfo subInfo
  done = .directory~new
  remaining = moduleOrder~items
  do while remaining > 0
    progressed = 0
    do modName over moduleOrder
      if done~hasIndex(modName) then iterate
      info = modulesInfo[modName]
      depsReady = 1
      specEnd = self~moduleSpecEnd(info["pc"])
      do i = info["pc"] + 1 to specEnd - 1
        if code[i]["kind"] = "USE" then do
          dep = self~useModuleName(code[i]["text"])
          if modulesInfo~hasIndex(dep) & \done~hasIndex(dep) then -
            depsReady = 0
        end
      end
      if \depsReady then iterate
      snap = self~enterUnit(info, modName)
      inModuleSpec = 1
      currentPrivate = .directory~new
      currentPublic = .directory~new
      defaultPrivate = 0
      if specEnd - 1 >= info["pc"] + 1 then -
        self~execute(info["pc"] + 1, specEnd - 1)
      self~captureModule(modName)
      inModuleSpec = 0
      self~exitUnit(snap, info, modName)
      done[modName] = 1
      remaining = remaining - 1
      progressed = 1
    end
    if \progressed then self~refuse("MODULE_CYCLE")
  end
  return

::method moduleSpecEnd private
  expose code
  use arg pc
  do i = pc + 1 to code~items
    k = code[i]["kind"]
    if wordpos(k, "CONTAINS FUNCTION SUBROUTINE ENDUNIT") > 0 then return i
  end
  return code~items + 1

::method captureModule private
  expose vars types dims charLen kinds params aliases stmtFuncs funcInfo subInfo moduleStore procModule currentPrivate currentPublic defaultPrivate
  use arg modName
  store = .directory~new
  store["vars"] = .directory~new
  store["types"] = .directory~new
  store["dims"] = .directory~new
  store["charLen"] = .directory~new
  store["kinds"] = .directory~new
  store["params"] = .directory~new
  store["aliases"] = .directory~new
  store["private"] = .directory~new
  store["stmtFuncs"] = .directory~new
  do entity over types~allIndexes
    if entity~pos("$") > 0 then iterate
    if funcInfo~hasIndex(entity) | subInfo~hasIndex(entity) then iterate
    canonical = self~resolve(entity)
    if canonical~pos("$") = 0 then canonical = modName"$"entity
    store["aliases"][entity] = canonical
    store["types"][entity] = types[entity]
    if dims~hasIndex(entity) then store["dims"][entity] = dims[entity]
    if charLen~hasIndex(entity) then -
      store["charLen"][entity] = charLen[entity]
    if kinds~hasIndex(entity) then store["kinds"][entity] = kinds[entity]
    if params~hasIndex(entity) then store["params"][entity] = 1
    if vars~hasIndex(canonical) then -
      store["vars"][canonical] = vars[canonical]
    else if vars~hasIndex(entity) then -
      store["vars"][canonical] = vars[entity]
    else if dims~hasIndex(entity) then -
      store["vars"][canonical] = .array~new
    else store["vars"][canonical] = -
      self~defaultValue(types[entity], entity)
    vars[canonical] = store["vars"][canonical]
    if currentPrivate~hasIndex(entity) | -
       (defaultPrivate & \currentPublic~hasIndex(entity)) then -
      store["private"][entity] = 1
  end
  do entity over stmtFuncs~allIndexes
    store["stmtFuncs"][entity] = stmtFuncs[entity]
    if \store["types"]~hasIndex(entity) then -
      store["types"][entity] = self~typeOfName(entity)
    if currentPrivate~hasIndex(entity) | -
       (defaultPrivate & \currentPublic~hasIndex(entity)) then -
      store["private"][entity] = 1
  end
  moduleStore[modName] = store
  return

::method doPrivatePublic private
  expose inModuleSpec currentPrivate currentPublic defaultPrivate
  use arg text, kind
  if \inModuleSpec then self~refuse(kind"_NOT_HERE:outside-module")
  rest = text~substr(kind~length + 1)~strip
  if rest~left(1) = ":" then rest = rest~substr(3)~strip
  if rest = "" then do
    if kind = "PRIVATE" then defaultPrivate = 1
    else defaultPrivate = 0
    return
  end
  do item over self~splitList(rest)
    item = item~strip
    if kind = "PRIVATE" then currentPrivate[item] = 1
    else currentPublic[item] = 1
  end
  return

::method useModuleName private
  use arg text
  rest = text~substr(4)~strip
  if rest~left(1) = "," then do
    rest = rest~substr(2)~strip
    parse var rest nature "::" rest
    rest = rest~strip
  end
  if rest~left(2) = "::" then rest = rest~substr(3)~strip
  name = rest
  comma = self~findOp(rest, ",")
  if comma > 0 then name = rest~substr(1, comma - 1)
  return name~strip

::method doUse private
  expose modulesInfo libraries
  use arg text
  rest = text~substr(4)~strip
  if rest~left(1) = "," then do
    rest = rest~substr(2)~strip
    parse var rest nature "::" rest
    nature = nature~strip
    if wordpos(nature, "INTRINSIC NON_INTRINSIC") = 0 then -
      self~refuse("USE_NOT_HERE:"nature)
    rest = rest~strip
  end
  if rest~left(2) = "::" then rest = rest~substr(3)~strip
  comma = self~findOp(rest, ",")
  if comma = 0 then do
    modName = rest~strip
    tail = ""
  end
  else do
    modName = rest~substr(1, comma - 1)~strip
    tail = rest~substr(comma + 1)~strip
  end
  requested = .nil
  renames = .directory~new
  if tail \= "" then do
    if tail~abbrev("ONLY") then do
      tail = tail~substr(5)~strip
      if tail~left(1) = ":" then tail = tail~substr(2)~strip
      requested = .directory~new
      do item over self~splitList(tail)
        item = item~strip
        if item = "" then iterate
        arrow = item~pos("=>")
        if arrow > 0 then -
          requested[item~substr(arrow + 2)~strip] = -
            item~substr(1, arrow - 1)~strip
        else requested[item] = item
      end
    end
    else do
      do item over self~splitList(tail)
        item = item~strip
        arrow = item~pos("=>")
        if arrow = 0 then self~refuse("USE_NOT_HERE:"item)
        renames[item~substr(arrow + 2)~strip] = -
          item~substr(1, arrow - 1)~strip
      end
    end
  end
  select
    when modulesInfo~hasIndex(modName) then -
      self~importModule(modName, requested, renames, 0, 0, .directory~new)
    when libraries~hasIndex(modName) then -
      self~importLibrary(modName, requested, renames)
    when modName = "ISO_FORTRAN_ENV" then -
      self~importIsoEnv(requested, renames)
    otherwise self~refuse("UNKNOWN_MODULE:"modName)
  end
  return

::method importModule private
  expose vars types dims charLen kinds params aliases useAssoc hostAssoc moduleStore procModule funcInfo subInfo stmtFuncs
  use arg modName, requested, renames, includePrivate, host, skip
  if \moduleStore~hasIndex(modName) then -
    self~refuse("UNKNOWN_MODULE:"modName)
  store = moduleStore[modName]
  found = .directory~new
  do entity over store["types"]~allIndexes
    isPrivate = store["private"]~hasIndex(entity)
    if isPrivate & \includePrivate then iterate
    if requested \= .nil then do
      if \requested~hasIndex(entity) then iterate
      local = requested[entity]
    end
    else if renames~hasIndex(entity) then local = renames[entity]
    else local = entity
    found[entity] = 1
    if skip~hasIndex(local) then iterate
    if store["stmtFuncs"]~hasIndex(entity) then do
      stmtFuncs[local] = store["stmtFuncs"][entity]
      types[local] = store["types"][entity]
    end
    else do
      canonical = store["aliases"][entity]
      aliases[local] = canonical
      types[local] = store["types"][entity]
      if store["dims"]~hasIndex(entity) then -
        dims[local] = store["dims"][entity]
      if store["charLen"]~hasIndex(entity) then -
        charLen[local] = store["charLen"][entity]
      if store["kinds"]~hasIndex(entity) then -
        kinds[local] = store["kinds"][entity]
      if store["params"]~hasIndex(entity) then params[local] = 1
      if store["vars"]~hasIndex(canonical) then -
        vars[canonical] = store["vars"][canonical]
    end
    if host then hostAssoc[local] = modName
    else useAssoc[local] = modName
  end
  do procName over procModule~allIndexes
    if procModule[procName] \= modName then iterate
    if store["private"]~hasIndex(procName) & \includePrivate then iterate
    if requested \= .nil then do
      if \requested~hasIndex(procName) then iterate
      local = requested[procName]
    end
    else if renames~hasIndex(procName) then local = renames[procName]
    else local = procName
    found[procName] = 1
    if skip~hasIndex(local) then iterate
    if funcInfo~hasIndex(procName) then do
      funcInfo[local] = funcInfo[procName]
      if funcInfo[procName]["type"] \= "" & -
         funcInfo[procName]["type"] \= "FUNCTION" then -
        types[local] = funcInfo[procName]["type"]
    end
    if subInfo~hasIndex(procName) then -
      subInfo[local] = subInfo[procName]
    if host then hostAssoc[local] = modName
    else useAssoc[local] = modName
  end
  if requested \= .nil then do
    do orig over requested~allIndexes
      if \found~hasIndex(orig) then -
        self~refuse("UNKNOWN_ENTITY:"modName":"orig)
    end
  end
  return

::method importLibrary private
  expose types useAssoc libraryProcs libraries
  use arg libName, requested, renames
  procs = libraries[libName]~procs
  found = .directory~new
  do procName over procs~allIndexes
    if requested \= .nil then do
      if \requested~hasIndex(procName) then iterate
      local = requested[procName]
    end
    else if renames~hasIndex(procName) then local = renames[procName]
    else local = procName
    found[procName] = 1
    entry = .directory~new
    entry["lib"] = libName
    entry["proc"] = procName
    entry["desc"] = procs[procName]
    libraryProcs[local] = entry
    useAssoc[local] = libName
    if procs[procName]["kind"] = "FUNCTION" then do
      t = procs[procName]["type"]
      if t~right(6) = " ARRAY" then t = t~left(t~length - 6)~strip
      types[local] = t
    end
  end
  if requested \= .nil then do
    do orig over requested~allIndexes
      if \found~hasIndex(orig) then -
        self~refuse("UNKNOWN_PROCEDURE:"libName":"orig)
    end
  end
  return

::method importIsoEnv private
  expose vars types params useAssoc
  use arg requested, renames
  consts = .directory~new
  consts["INPUT_UNIT"] = 5
  consts["OUTPUT_UNIT"] = 6
  consts["ERROR_UNIT"] = 0
  consts["INT8"] = 1
  consts["INT16"] = 2
  consts["INT32"] = 4
  consts["INT64"] = 8
  consts["REAL32"] = 4
  consts["REAL64"] = 8
  consts["REAL128"] = 16
  consts["LOGICAL8"] = 1
  consts["LOGICAL16"] = 2
  consts["LOGICAL32"] = 4
  consts["LOGICAL64"] = 8
  found = .directory~new
  do entity over consts~allIndexes
    if requested \= .nil then do
      if \requested~hasIndex(entity) then iterate
      local = requested[entity]
    end
    else if renames~hasIndex(entity) then local = renames[entity]
    else local = entity
    found[entity] = 1
    vars[local] = consts[entity]
    types[local] = "INTEGER"
    params[local] = 1
    useAssoc[local] = "ISO_FORTRAN_ENV"
  end
  if requested \= .nil then do
    do orig over requested~allIndexes
      if \found~hasIndex(orig) then -
        self~refuse("UNKNOWN_ENTITY:ISO_FORTRAN_ENV:"orig)
    end
  end
  return

::method hostAssociate private
  expose procModule
  use arg procName, ds
  if \procModule~hasIndex(procName) then return
  skip = .directory~new
  skip[procName] = 1
  do d over ds
    skip[d~strip] = 1
  end
  self~importModule(procModule[procName], .nil, .directory~new, 1, 1, skip)
  return

::method convertLibraryValue private
  use arg val, typeSpec, libName, procName
  if typeSpec~right(6) = " ARRAY" then do
    base = typeSpec~left(typeSpec~length - 6)~strip
    if \val~isA(.array) then -
      self~refuse("LIBRARY_ARG_TYPE:"libName":"procName)
    out = .array~new
    do v over val
      out~append(self~convert(v, base))
    end
    return out
  end
  if val~isA(.array) then -
    self~refuse("LIBRARY_ARG_TYPE:"libName":"procName)
  return self~convert(val, typeSpec)

::method callLibrary private
  expose libraryProcs libraries dims params pendingRefuse
  use arg localName, argsText, wantKind
  entry = libraryProcs[localName]
  libName = entry["lib"]
  procName = entry["proc"]
  desc = entry["desc"]
  if desc["kind"] \= wantKind then -
    self~refuse("LIBRARY_KIND:"libName":"procName)
  args = self~evalArgs(argsText)
  if args["texts"]~items \= desc["args"]~items then -
    self~refuse("LIBRARY_ARG_COUNT:"libName":"procName)
  argsArray = .array~new
  do j = 1 to desc["args"]~items
    if args["arrays"][j] \= .nil then val = args["arrays"][j]
    else val = args["vals"][j]
    argsArray~append(self~convertLibraryValue( -
      val, desc["args"][j], libName, procName))
    target = args["texts"][j]~strip
    if target~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 & -
       params~hasIndex(target) then -
      self~refuse("LIBRARY_ARG_TYPE:"libName":"procName":parameter")
  end
  handler = libraries[libName]~handler
  signal on syntax name libraryFault
  libResult = handler~sendWith(desc["method"], .array~of(argsArray))
  signal off syntax
  /* copy OUT/INOUT results back to Fortran targets */
  do j = 1 to desc["args"]~items
    target = args["texts"][j]~strip
    if target~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 then do
      if dims~hasIndex(target) & argsArray[j]~isA(.array) then do
        targets = self~elementTargets(target)
        do k = 1 to targets~items
          if k <= argsArray[j]~items then -
            self~storeTarget(targets[k], argsArray[j][k])
        end
      end
      else if \argsArray[j]~isA(.array) then -
        self~storeTarget(target, argsArray[j])
    end
    else if target~pos("(") > 0 & target~right(1) = ")" & -
        self~findOp(target, ":") = 0 & -
        \argsArray[j]~isA(.array) then -
      self~storeTarget(target, argsArray[j])
  end
  if wantKind = "FUNCTION" then do
    if libResult = .nil then -
      self~refuse("LIBRARY_FAULT:"libName":"procName":no-result")
    return self~convertLibraryValue(libResult, desc["type"], libName, procName)
  end
  return .nil
  libraryFault:
  signal off syntax
  if pendingRefuse \= "" then self~refuse(pendingRefuse)
  self~refuse("LIBRARY_FAULT:"libName":"procName)

::class FtComplex public
/* A Fortran complex value: immutable pair of reals. Engine values
   are otherwise plain Rexx numbers/strings and .array for Fortran
   arrays, so a distinct class keeps complex from colliding with
   either. Host code reading vars/journal sees re and im. */

::method init
  expose re im
  use arg re, im
  re = re + 0
  im = im + 0

::attribute re get
::attribute im get

::method string
  expose re im
  return "("re","im")"

::class FtPlatform public
/* The host-chosen platform: what the storage bytes mean.
   Architecture: Tom Dyer; Claude's point 1, REQ-00015825
   (aix-power-be first, s370 second). Muse, 27 Dec 2026.
   The program cannot choose this; the host can:
     engine~platform = .FtPlatform~named("s370") */
::attribute name
::attribute byteOrder
::attribute realForm
::attribute charCode
::attribute integerSize
::attribute recordForm

::method named class
  use arg name
  p = .FtPlatform~new
  select
    when name = "aix-power-be" then do
      p~name = "aix-power-be"
      p~byteOrder = "BIG"
      p~realForm = "IEEE"
      p~charCode = "ASCII"
      p~integerSize = 4
      p~recordForm = "XL-4BYTE-BE"
    end
    when name = "s370" then do
      p~name = "s370"
      p~byteOrder = "BIG"
      p~realForm = "IBM"
      p~charCode = "EBCDIC"
      p~integerSize = 4
      p~recordForm = "VS-4BYTE-BE"
    end
    otherwise raise syntax 98.940 additional ("PLATFORM_NOT_HERE:"name)
  end
  return p

::class FtMemoryDevice public
/* A named record store the host registers for OPEN FILE=.
   Content is the unit's records as text; seeded by the
   host before the run, written back on CLOSE. */
::attribute content
::method init
  expose content
  use arg content = ""

::class FtFixedClock public
/* The host clock. Deterministic: the host sets it, the
   program reads it. DATE_AND_TIME, SYSTEM_CLOCK and
   CPU_TIME answer from this, never from the wall. */
::attribute year
::attribute month
::attribute day
::attribute hour
::attribute minute
::attribute second
::attribute millisecond
::method init
  expose year month day hour minute second millisecond
  use arg year = 2026, month = 1, day = 1, hour = 0, -
    minute = 0, second = 0, millisecond = 0
::method now
  expose year month day hour minute second millisecond
  d = .directory~new
  d["year"] = year; d["month"] = month; d["day"] = day
  d["hour"] = hour; d["minute"] = minute; d["second"] = second
  d["millisecond"] = millisecond
  return d
