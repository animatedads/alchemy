/* PlCheck.cls - the CHECK condition of PL/I (F): (CHECK(A, B)): PROC; prints   */
/* each new value of A and B, or runs the ON CHECK unit that names them.        */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6).                             */
/*                                                                              */
/* The rules are from PL/I (F) Language Reference Manual, IBM C28-8201-1,       */
/* section H, CHECK. In short: the prefix stands on PROCEDURE or BEGIN and      */
/* gives a list of names of that block; a structure means each of its elements; */
/* a variable is checked when a statement has given it a value, or has passed   */
/* it to a procedure that came back; several names go in the order in which the */
/* statement has them; a label is checked before its statement and an entry     */
/* name before the call. INITIAL does not raise it.                             */
/*                                                                              */
/* Not said there: whether one element of an array prints the array or the      */
/* element. Here it is the whole array, as its name is what the list holds, and */
/* the note CHECK_ARRAY says so.                                                */
/*                                                                              */
/* enabled["CHECK"] is an array of entries: on, names, frame, and, once found,  */
/* leaves: the paths of the elements, each with the frame the root lives in.    */
::options digits 80 novalue error
::requires "PlRuntime.cls"
::requires "PlParser.cls"

::class PlCheck public mixinclass Object
::method module_version
  return "0.116"
::method module_lastChanged
  return "2027-01-01"

::attribute checkPuts unguarded private

/* a block with the prefix is entered: its names join those that hold outside */
::method checkPrefix
  use arg enabled, entries, f
  list = .array~new
  if enabled["CHECK"]~isA(.Array) then list = enabled["CHECK"]~copy
  do e over entries
    x = .directory~new
    x~on = e~on
    x~parts = e~parts
    x~frame = f
    x~leaves = .nil
    list~append(x)
  end
  enabled["CHECK"] = list
  self~checking = .true

/* (frame, full path) of a name, qualified or not; .nil when nothing has it */
::method checkPath
  use arg f, parts
  last = parts[parts~items]
  g = f
  do while g \== .nil
    if parts~items = 1 then if g~vars[last] \== .nil then return .array~of(g, parts)
    mi = g~block~memberIndex
    if mi \== .nil then if mi[last] \== .nil then do
      fits = .array~new
      do p over mi[last]
        k = 1
        do w over p
          if k <= parts~items then if w == parts[k] then k = k + 1
        end
        if k > parts~items then if p~makeString("L", ".") == parts~makeString("L", ".") then return .array~of(g, p)
        else fits~append(p)
      end
      if fits~items = 1 then return .array~of(g, fits[1])
    end
    g = g~parent
  end
  return .nil

/* the elements under a path: the path itself when it is no structure */
::method checkLeaves
  use arg g, path
  out = .array~new
  d = .nil
  if g~block~declMap \== .nil then d = g~block~declMap[path[1]]
  do i = 2 to path~items while d \== .nil
    found = .nil
    if d~kids \== .nil then do k over d~kids
      if k~name == path[i] then found = k
    end
    d = found
  end
  self~checkDescend(d, path, out)
  return out

::method checkDescend
  use arg d, path, out
  if d \== .nil then if d~kids \== .nil then do
    do k over d~kids
      p = path~copy
      p~append(k~name)
      self~checkDescend(k, p, out)
    end
    return
  end
  out~append(path)

/* is this element, in this frame, under a CHECK that holds here? the last word counts */
::method checkHolds
  use arg f, g, text
  on = 0
  do e over f~enabled["CHECK"]
    if e~leaves == .nil then do
      r = self~checkPath(e~frame, e~parts)
      if r == .nil then iterate
      e~home = r[1]
      e~leaves = .set~new
      do p over self~checkLeaves(r[1], r[2])
        e~leaves~put(p~makeString("L", "."))
      end
      self~checkAllowed(e, r[1], r[2])
    end
    if e~home == g then if e~leaves~hasIndex(text) then on = e~on
  end
  return on

/* no parameter, and nothing DEFINED or BASED */
::method checkAllowed
  use arg e, g, path
  thing = g~vars[path[1]]
  why = ""
  if thing~isA(.PlBased) then why = "is BASED"
  if thing~isA(.PlDefined) then why = "is DEFINED"
  if g~block~kind == "PROC" then if g~block~params~hasItem(path[1]) then why = "is a parameter"
  if why \== "" then self~refuseAt(f2line(e~frame), "CHECK", path[1] why": it cannot stand in a CHECK list (PL/I (F) Reference Manual, CHECK)")

/* the references that a statement gives a value to, in the order they stand */
::method checkTargets
  use arg s
  out = .array~new
  k = s~kind
  select
    when k == "ASSIGN" then do r over s~targets
      out~append(r)
    end
    when k == "GET" then if s~mode \== "DATA" then do
      if s~specs \== .nil then do sp over s~specs
        if sp~data \== .nil then self~checkItems(sp~data, out)
      end
    end
    when k == "PUT" then if s~stringE \== .nil then out~append(s~stringE)
    when k == "READ" | k == "LOCATE" then do r over .array~of(s~into, s~keyTo, s~setRef)
      if r \== .nil then out~append(r)
    end
    when k == "DISPLAY" then if s~reply \== .nil then out~append(s~reply)
    when k == "ALLOCATE" then do it over s~refs
      if it~setRef \== .nil then out~append(it~setRef)
    end
    otherwise nop
  end
  return out

::method checkItems
  use arg list, out
  do it over list
    if it~kind == "DOLIST" then do
      self~checkItems(it~list, out)
      out~append(it~var)
    end
    else out~append(it)
  end

/* SUBSTR(A, 1, 2) = gives A a value */
::method checkBase
  use arg ref, f
  if ref~kind \== "REF" then return .nil
  p = ref~parts[1]
  if ref~parts~items = 1 then if p~args \== .nil then if "SUBSTR UNSPEC REAL IMAG STRING"~wordPos(p~name) > 0 then do
    t = self~lookupAny(f, p~name)
    if t == .nil | t == "BUILTIN" then return p~args[1]
  end
  return ref

/* one reference has a new value */
::method checkRef
  use arg ref, f
  ref = self~checkBase(ref, f)
  if ref == .nil then return
  if ref~kind \== "REF" then return
  parts = .array~new
  subs = .false
  do p over ref~parts
    parts~append(p~name)
    if p~args \== .nil then subs = .true
  end
  r = self~checkPath(f, parts)
  if r == .nil then return
  do p over self~checkLeaves(r[1], r[2])
    text = p~makeString("L", ".")
    if self~checkHolds(f, r[1], text) = 1 then do
      if subs then self~note("CHECK_ARRAY", "one element of" text "has a new value and the whole array is printed by CHECK. The manual of PL/I (F) does not say whether the array or the element is")
      self~raiseCond("CHECK:"text, 511, "CHECK("text")")
    end
  end

/* a statement has been carried out in f */
::method checkAfter
  use arg s, f
  if \f~enabled["CHECK"]~isA(.Array) then return
  do ref over self~checkTargets(s)
    self~checkRef(ref, f)
  end
  self~checkDone(f)

::method checkDone
  use arg f
  due = f~checkDue
  f~checkDue = .nil
  if due \== .nil then do ref over due
    self~checkRef(ref, f)
  end

/* a procedure has come back: what was passed to it counts as changed, when the */
/* statement with the call is done                                               */
::method checkArguments
  use arg args, f
  if \f~enabled["CHECK"]~isA(.Array) then return
  do a over args
    if a == .nil then iterate
    if a~kind \== "REF" then iterate
    if \self~isVarRef(a, f) then iterate
    if f~checkDue == .nil then f~checkDue = .array~new
    f~checkDue~append(a)
  end

/* a label before its statement, an entry name before the call */
::method checkName
  use arg name, home, f
  if \f~enabled["CHECK"]~isA(.Array) then return
  if self~checkHolds(f, home, name) = 1 then self~raiseCond("CHECK:"name, 510, "CHECK("name")")

/* no ON-unit: the name and the new value go to SYSPRINT as PUT DATA writes them; */
/* of a label, an entry name, a locator or an area only the name                  */
::method checkShow
  use arg path, f
  if self~checkPuts == .nil then self~checkPuts = .directory~new
  parse var path root "." .
  thing = self~lookupAny(f, root)
  g = self~checkPath(f, path~makeArray("."))
  if g \== .nil then thing = g[1]~vars[root]
  nameOnly = \(thing~isA(.PlVar) | thing~isA(.PlArray) | thing~isA(.PlStruct) | thing~isA(.PlCtl))
  if \nameOnly then do
    now = thing
    if thing~isA(.PlCtl) then do
      now = self~reachNow(thing, f)
      if now == .nil then self~refuse("CHECK", path "is CONTROLLED and has no generation: CHECK has nothing to print")
    end
    pairs = .array~new
    self~namedLeaves(now, root, pairs)
    do pr over pairs
      parse value pr[1] with nm "("
      if nm == path then if "CHAR BIT PIC FIXED FLOAT CPLX"~wordPos(pr[2]~t~kind) = 0 then nameOnly = .true
    end
  end
  if nameOnly then do
    out = self~sysprint
    out~start
    out~tab
    self~emit(out, path";")
    return
  end
  if self~checkPuts[path] == .nil then self~checkPuts[path] = self~parseStatements("PUT DATA("path");")[1]
  self~xPUT(self~checkPuts[path], f)

/* the keys of ON CHECK(list): a structure stands for its elements */
::method checkKeys
  use arg c, f
  keys = .array~new
  do parts over c~names
    r = self~checkPath(f, parts)
    if r == .nil then keys~append("CHECK:"parts~makeString("L", "."))
    else do p over self~checkLeaves(r[1], r[2])
      keys~append("CHECK:"p~makeString("L", "."))
    end
  end
  return keys

/* where the prefix may stand */
::method checkPlace
  use arg s
  if self~dialect~name \== "f" then do
    self~noteAt(s~line, "CHECK_IGNORED", "the prefix CHECK or NOCHECK is ignored: it belongs to PL/I (F) and the compilers after it up to OS PL/I. Enterprise PL/I says so in the message IBM1111I and goes on. Run it as f to have the values printed")
    s~prefix~remove("CHECKS")
    return
  end
  if s~prefix["CHECKBARE"] \== .nil then self~refuseAt(s~line, "CHECK", "in PL/I (F) CHECK and NOCHECK need a list of names: (CHECK(A, B)):")
  if s~kind \== "PROC" & s~kind \== "BEGIN" then self~refuseAt(s~line, "CHECK", "in PL/I (F) the prefixes CHECK and NOCHECK stand only on PROCEDURE and BEGIN")

/* ON CHECK(A, B): one condition for each element that the names mean */
::method checkSpread
  use arg conds, f
  out = .array~new
  do c over conds
    if c~name \== "CHECK" then do
      out~append(c)
      iterate
    end
    if self~dialect~name \== "f" then self~note("CHECK_IGNORED", "the CHECK condition belongs to PL/I (F) and the compilers after it up to OS PL/I: here it is never raised, and this unit never runs")
    if c~names == .nil then do
      out~append(c)
      iterate
    end
    do key over self~checkKeys(c, f)
      one = .directory~new
      one~name = "CHECK"
      one~arg = key~substr(7)
      one~key = key
      out~append(one)
    end
  end
  return out

::method signalCheck
  use arg c, f
  extra = .directory~new
  extra~signalled = 1
  do key over self~checkKeys(c, f)
    self~raiseCond(key, 511, "SIGNAL" key, extra)
  end

::routine f2line
  use arg f
  return f~block~line
