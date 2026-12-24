/* P42hTree.cls -- plan42 harvest: canonical form, fragments, generalisation
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
 *
 * Works only on Plan42 JSON trees, so it is language neutral: any front end
 * that emits Plan42 (py2plan42.py today, rexx2plan42.rex, a C front end
 * later) feeds the same generaliser.
 *
 * P42hCanon       one spelling per node: compatibility duplicates that the
 *                 front ends emit (then/body, value/expr, collection/obj ...)
 *                 collapse to the Plan42 1.1 node specification's names;
 *                 source locations and prose are removed; the Python-ism
 *                 x.__contains__(y) becomes the IN node
 * P42hFragmenter  cuts a routine into fragments: the whole routine, every
 *                 compound statement, and windows of 2 and 3 statements
 * P42hAbstractor  generalises one fragment:
 *                   parameters      -> p1 p2 ...   (in signature order)
 *                   local bindings  -> v1 v2 ...   (first binding = DECLARE)
 *                   free names      -> e1 e2 ...   (values from outside)
 *                   project calls   -> f1 f2 ...   (callable holes)
 *                   self attributes -> self.a1 ... and self methods -> m1 ...
 *                   literals        -> l1 l2 ...   unless the literal carries
 *                                      meaning by itself (0, 1, "", ",", "\t",
 *                                      "utf-8", "r", "w" ...)
 *                 API anchors stay: builtins, module-qualified names and
 *                 method names on values (append, strip, get, write ...)
 *                 because those are what a plan step is matched against
 * P42hUnify       least general generalisation (anti-unification, Plotkin)
 *                 of two abstracted fragments: differing expressions become
 *                 shared holes h1 h2 ...; anchors, binding structure and
 *                 statements may not differ
 */

::class P42hCanon public

::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-21"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method exprKeys class
  return .set~of("value", "expr", "cond", "left", "right", "obj", "index", "item", "collection", "from", "to", "step", "in", "then", "else", "message")
::method stmtKeys class
  return .set~of("body", "else_body", "methods", "finally")
::method dropKeys class
  return .set~of("python_location", "python", "business_purpose", "description", "abstract", "source", "conversion_stats", "flags", "attributes", "parents", -
                 "c_location", "c", "c_type", "c_char", "c_note")     /* dev2: C front end */

::method stmts class
  use strict arg list
  out = .array~new
  if list == .nil then return out
  if \list~isA(.Array) then return out
  do n over list
    c = self~stmt(n)
    if c \== .nil then out~append(c)
  end
  return out

::method stmt class
  use strict arg n
  if n == .nil then return .nil
  if \n~isA(.MapCollection) then return self~expr(n)
  op = n["op"]~string
  if op = "impl" then return .nil
  out = .directory~new
  out["op"] = op
  select
    when op = "assign" | op = "declare" then do
      out["op"] = "assign"
      t = n["target"]
      /* Plan42 dev9: attribute and subscript targets are structured nodes */
      if t \== .nil then do
        if t~isA(.MapCollection) then do
          out["target"] = self~expr(t)
          out["value"] = self~expr(self~pick(n, "value", "expr"))
          return out
        end
      end
      out["name"] = self~pick(n, "name", "target")~string
      out["value"] = self~expr(self~pick(n, "value", "expr"))
      return out
    end
    when op = "return" | op = "output" then do
      v = self~pick(n, "expr", "value")
      if v \== .nil then out["expr"] = self~expr(v)
      return out
    end
    when op = "if" then do
      out["cond"] = self~expr(n["cond"])
      out["body"] = self~stmts(self~pick(n, "then", "body"))
      e = self~stmts(self~pick(n, "else", "else_body"))
      if e~items > 0 then out["else_body"] = e
      return out
    end
    when op = "for_each" then do
      out["var"] = n["var"]~string
      it = n["iter_expr"]
      if it == .nil then it = n["in"]
      out["in"] = self~expr(it)
      out["body"] = self~stmts(n["body"])
      return out
    end
    when op = "try" then do
      out["body"] = self~stmts(n["body"])
      catches = .array~new
      cs = n["catches"]
      if cs \== .nil then do c over cs
        k = .directory~new
        k["op"] = "catch"
        k["condition"] = self~conditionHead(c["condition"])
        if c["name"] \== .nil then k["var"] = c["name"]~string
        k["body"] = self~stmts(c["body"])
        catches~append(k)
      end
      out["catches"] = catches
      return out
    end
    when op = "raise" then do
      out["condition"] = self~conditionHead(n["condition"])
      return out
    end
    otherwise nop
  end
  return self~generic(n, out)

/* any other statement or expression node: keep known keys, canonicalise by
 * position (expression keys, statement-list keys, argument lists) */
::method generic class private
  use strict arg n, out
  drops = self~dropKeys
  exprs = self~exprKeys
  stmtLists = self~stmtKeys
  do key over n~allIndexes
    if key = "op" then iterate
    if drops~hasIndex(key) then iterate
    v = n[key]
    select
      when stmtLists~hasIndex(key) then out[key] = self~stmts(v)
      when exprs~hasIndex(key) then out[key] = self~expr(v)
      when key = "args" | key = "parts" | key = "ifs" then out[key] = self~exprList(v)
      when key = "kwargs" | key = "entries" | key = "items" then out[key] = self~pairList(v)
      when key = "params" then out[key] = self~nameList(v)
      otherwise do
        if v == .nil then iterate
        if v~isA(.String) then out[key] = v~string
        else out[key] = v
      end
    end
  end
  return out

::method expr class
  use strict arg x
  if x == .nil then return self~node("nil")
  if x~isA(.MapCollection) then do
    if \x~hasIndex("op") then return self~literal(x)
    op = x["op"]~string
    out = .directory~new
    out["op"] = op
    select
      when op = "literal" then do
        out["value"] = x["value"]
        return out
      end
      when op = "nil" then return out
      when op = "var" then do
        out["name"] = x["name"]~string
        return out
      end
      when op = "not" then do
        out["value"] = self~expr(self~pick(x, "value", "expr"))
        return out
      end
      when op = "index" then do
        out["obj"] = self~expr(self~pick(x, "obj", "collection"))
        out["index"] = self~expr(self~pick(x, "index", "key"))
        return out
      end
      when op = "method" then do
        obj = self~expr(self~pick(x, "obj", "on"))
        name = x["name"]~string
        args = self~exprList(x["args"])
        if name = "__contains__" then do
          if args~items = 1 then do
            out["op"] = "in"
            out["item"] = args[1]
            out["collection"] = obj
            return out
          end
        end
        out["obj"] = obj
        out["name"] = name
        out["args"] = args
        if x["kwargs"] \== .nil then out["kwargs"] = self~pairList(x["kwargs"])
        return out
      end
      when op = "call" then do
        out["routine"] = x["routine"]~string
        out["args"] = self~exprList(x["args"])
        if x["kwargs"] \== .nil then out["kwargs"] = self~pairList(x["kwargs"])
        return out
      end
      when op = "lambda" then do
        out["params"] = self~nameList(x["params"])
        out["body"] = self~expr(x["body"])
        return out
      end
      otherwise nop
    end
    return self~generic(x, out)
  end
  if x~isA(.Array) then return self~literal(x)
  if x~isA(.JsonBoolean) then return self~literal(x)
  if x~isA(.String) then do
    /* a bare string in an expression position is a variable reference */
    out = .directory~new
    out["op"] = "var"
    out["name"] = x~string
    return out
  end
  return self~literal(x)

/* lists of small records without an op of their own (keyword arguments,
 * dict entries, with items): canonicalise the expressions inside each */
::method pairList class
  use strict arg list
  out = .array~new
  if list == .nil then return out
  if \list~isA(.Array) then return out
  do item over list
    if \item~isA(.MapCollection) then do
      out~append(self~expr(item))
      iterate
    end
    if item~hasIndex("op") then do
      out~append(self~expr(item))
      iterate
    end
    rec = .directory~new
    do k over item~allIndexes
      w = item[k]
      if w == .nil then iterate
      if wordpos(k, "name var as") > 0 then rec[k] = w~string
      else rec[k] = self~expr(w)
    end
    out~append(rec)
  end
  return out

::method exprList class
  use strict arg list
  out = .array~new
  if list == .nil then return out
  if \list~isA(.Array) then do
    out~append(self~expr(list))
    return out
  end
  do a over list
    out~append(self~expr(a))
  end
  return out

::method nameList class
  use strict arg list
  out = .array~new
  if list == .nil then return out
  do a over list
    out~append(a~string)
  end
  return out

::method literal class
  use strict arg v
  out = .directory~new
  out["op"] = "literal"
  out["value"] = v
  return out

::method node class
  use strict arg op
  out = .directory~new
  out["op"] = op
  return out

::method pick class private
  use strict arg n, first, second
  if n~hasIndex(first) then do
    if n[first] \== .nil then return n[first]
  end
  if n~hasIndex(second) then return n[second]
  return .nil

/* "ValueError('bad row')" -> "ValueError" */
::method conditionHead class
  use strict arg text
  if text == .nil then return "Exception"
  t = text~string~strip
  p = t~pos("(")
  if p > 0 then t = t~left(p - 1)
  return t~strip

/* count of Plan42 nodes in a tree: the size measure for fragments */
::method size class
  use strict arg x
  if x == .nil then return 0
  if x~isA(.Array) then do
    total = 0
    do item over x
      total = total + self~size(item)
    end
    return total
  end
  if x~isA(.MapCollection) then do
    total = 0
    if x~hasIndex("op") then total = 1
    do key over x~allIndexes
      v = x[key]
      if v == .nil then iterate
      if v~isA(.Array) then total = total + self~size(v)
      else do
        if v~isA(.MapCollection) then total = total + self~size(v)
      end
    end
    return total
  end
  return 0

/* true if the tree holds a front-end fallback (python.raw.NNNN):
 * such a fragment is not language neutral and is not harvested */
::method hasRaw class
  use strict arg x
  if x == .nil then return .false
  if x~isA(.Array) then do
    do item over x
      if self~hasRaw(item) then return .true
    end
    return .false
  end
  if x~isA(.MapCollection) then do
    if x["op"] == "impl_use" then do
      nm = x["name"]
      if nm \== .nil then do
        if nm~string~left(4) = "raw." then return .true
        if nm~string~pos(".raw.") > 0 then return .true
      end
    end
    do key over x~allIndexes
      v = x[key]
      if v == .nil then iterate
      if v~isA(.Array) then do
        if self~hasRaw(v) then return .true
      end
      else do
        if v~isA(.MapCollection) then do
          if self~hasRaw(v) then return .true
        end
      end
    end
  end
  return .false


::class P42hFragmenter public

::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-21"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

/* All routines and methods in a raw front-end tree, with their class name
 * (if any) and intent text (docstring).  Returns Array of Directory. */
::method routines class
  use strict arg spec
  out = .array~new
  nodes = spec["nodes"]
  if nodes == .nil then return out
  do n over nodes
    if \n~isA(.MapCollection) then iterate
    op = n["op"]
    if op == "routine" then out~append(self~unit(n, ""))
    if op == "class" then do
      ms = n["methods"]
      if ms \== .nil then do m over ms
        if m~isA(.MapCollection) then out~append(self~unit(m, n["name"]~string))
      end
    end
  end
  return out

::method unit class private
  use strict arg n, className
  u = .directory~new
  u["name"] = n["name"]~string
  u["class"] = className
  u["params"] = .P42hCanon~nameList(n["params"])
  intent = ""
  if n["business_purpose"] \== .nil then intent = n["business_purpose"]~string
  u["intent"] = intent
  u["body"] = n["body"]
  return u

/* Fragments of one unit.  Each: kind, rawStmts, params (routine kind only),
 * span (first and last source line). */
::method fragments class
  use strict arg unit, windowSizes = (.array~of(2, 3))
  out = .array~new
  body = unit["body"]
  if body == .nil then return out
  whole = .directory~new
  whole["kind"] = "routine"
  whole["raw"] = body
  whole["params"] = unit["params"]
  out~append(whole)
  self~walkBlock(body, out, windowSizes)
  return out

::method walkBlock class private
  use strict arg block, out, windowSizes
  if block == .nil then return
  if \block~isA(.Array) then return
  n = block~items
  do i = 1 to n
    s = block[i]
    if \s~isA(.MapCollection) then iterate
    op = s["op"]~string
    isCompound = .false
    if wordpos(op, "if while for_each for_range try with") > 0 then isCompound = .true
    if isCompound then do
      f = .directory~new
      f["kind"] = "block"
      f["raw"] = .array~of(s)
      out~append(f)
      self~walkBlock(s["body"], out, windowSizes)
      self~walkBlock(s["then"], out, windowSizes)
      self~walkBlock(s["else"], out, windowSizes)
      self~walkBlock(s["else_body"], out, windowSizes)
      cs = s["catches"]
      if cs \== .nil then do c over cs
        self~walkBlock(c["body"], out, windowSizes)
      end
      self~walkBlock(s["finally"], out, windowSizes)
    end
  end
  do w over windowSizes
    do i = 1 to n - w + 1
      win = .array~new
      do j = i to i + w - 1
        win~append(block[j])
      end
      f = .directory~new
      f["kind"] = "window" || w
      f["raw"] = win
      out~append(f)
    end
  end
  return

/* first and last source line of a raw statement list, from the front end's
 * location records (python_location; c_location from dev2) */
::method span class
  use strict arg raw
  first = 0
  last = 0
  do s over raw
    if \s~isA(.MapCollection) then iterate
    loc = s["python_location"]
    if loc == .nil then loc = s["location"]
    if loc == .nil then loc = s["c_location"]                  /* dev2 */
    if loc == .nil then iterate
    if \loc~isA(.MapCollection) then iterate
    a = loc["lineno"]
    b = loc["end_lineno"]
    if a == .nil then a = loc["line"]                          /* c_location */
    if b == .nil then b = loc["end_line"]
    if a \== .nil then do
      if first = 0 then first = a
      if a < first then first = a
    end
    if b \== .nil then do
      if b > last then last = b
    end
  end
  span = .directory~new
  span["first"] = first
  span["last"] = last
  return span


::class P42hAbstractor public
::attribute holes get
::attribute bindings get
::attribute params get

::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-21"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method anchors class
  return .set~of("len", "range", "open", "print", "int", "str", "float", "bool", "list", "dict", "set", "tuple", "sorted", "reversed", "enumerate", "zip", "map", "filter", "min", "max", "sum", "any", "all", "isinstance", "issubclass", "hasattr", "getattr", "setattr", "repr", "abs", "round", "iter", "next", "type", "id", "hash", "ord", "chr", "format", "divmod", "pow", "super", "object", "bytes", "bytearray", "frozenset", "callable", "vars", "input", "self", "cls", "True", "False", "None", "NotImplemented", "Ellipsis", "Exception", "ValueError", "TypeError", "KeyError", "IndexError", "OSError", "IOError", "RuntimeError", "StopIteration", "AttributeError", "NotImplementedError")

::method keepStrings class
  return .set~of("", " ", ",", ";", ":", "|", "/", ".", "-", "_", "=", "#", "*", "'", '"', "09"x, "0a"x, "0d0a"x, "r", "w", "a", "rb", "wb", "ab", "r+", "w+", "utf-8", "utf8", "ascii", "latin-1", "strict", "ignore", "replace", "surrogateescape", "%s", "{}", "\")

::method keepNumbers class
  return .set~of("-1", "0", "1", "2")

::method init
  expose map holes bindings params counters bound
  use strict arg signature = .nil
  map = .directory~new
  holes = .directory~new
  bindings = .directory~new
  params = .array~new
  counters = .directory~new
  do k over .array~of("p", "v", "e", "f", "a", "m", "l")
    counters[k] = 0
  end
  bound = .set~new
  if signature \== .nil then do name over signature
    if name = "self" | name = "cls" then do
      map[name] = name
      bound~put(name)
      params~append(name)
      iterate
    end
    h = self~newHole("p", "param", name)
    map[name] = h
    bound~put(h)
  end

::method newHole private
  expose holes bindings params counters
  use strict arg kind, role, original, typeHint = ""
  counters[kind] = counters[kind] + 1
  h = kind || counters[kind]
  info = .directory~new
  info["role"] = role
  if typeHint \= "" then info["type"] = typeHint
  holes[h] = info
  bindings[h] = original
  /* parameters, free values, literals and callables are supplied from
   * outside the fragment: they become the pattern routine's parameters */
  if wordpos(kind, "p e l f") > 0 then params~append(h)
  return h

::method stmts public
  use strict arg list
  out = .array~new
  do s over list
    out~append(self~stmt(s))
  end
  return out

::method stmt public
  expose map bound
  use strict arg n
  op = n["op"]
  out = .directory~new
  out["op"] = op
  select
    when op = "assign" & n~hasIndex("target") then do
      /* structured target (attribute / subscript): abstract it as an
         expression; the source-text name is not carried */
      out["value"] = self~expr(n["value"])
      out["target"] = self~expr(n["target"])
      return out
    end
    when op = "with" then do
      items = .array~new
      do it over n["items"]
        rec = .directory~new
        rec["context"] = self~expr(it["context"])
        v = it["var"]
        if v \== .nil then do
          h = self~newHole("v", "context", v)
          map[v] = h
          bound~put(h)
          rec["var"] = h
        end
        items~append(rec)
      end
      out["items"] = items
      out["body"] = self~stmts(n["body"])
      return out
    end
    when op = "assign" then do
      out["value"] = self~expr(n["value"])
      target = n["name"]
      if self~isIdent(target) then do
        if map~hasIndex(target) then do
          out["op"] = "assign"
          out["name"] = map[target]
        end
        else do
          h = self~newHole("v", "local", target)
          map[target] = h
          bound~put(h)
          out["op"] = "declare"
          out["name"] = h
        end
      end
      else do
        out["op"] = "assign"
        out["name"] = self~targetText(target)
      end
      return out
    end
    when op = "for_each" | op = "for_range" then do
      if op = "for_each" then out["in"] = self~expr(n["in"])
      else do
        out["from"] = self~expr(n["from"])
        out["to"] = self~expr(n["to"])
        if n["step"] \== .nil then out["step"] = self~expr(n["step"])
      end
      v = n["var"]
      if map~hasIndex(v) then out["var"] = map[v]
      else do
        h = self~newHole("v", "loop", v)
        map[v] = h
        bound~put(h)
        out["var"] = h
      end
      out["body"] = self~stmts(n["body"])
      return out
    end
    when op = "try" then do
      out["body"] = self~stmts(n["body"])
      catches = .array~new
      do c over n["catches"]
        k = .directory~new
        k["op"] = "catch"
        k["condition"] = c["condition"]
        if c["var"] \== .nil then do
          h = self~newHole("v", "error", c["var"])
          map[c["var"]] = h
          k["var"] = h
        end
        k["body"] = self~stmts(c["body"])
        catches~append(k)
      end
      out["catches"] = catches
      return out
    end
    otherwise nop
  end
  return self~walk(n, out)

/* expressions and remaining statements: recurse by key */
::method walk private
  use strict arg n, out
  do key over n~allIndexes
    if key = "op" then iterate
    v = n[key]
    if v == .nil then do
      out[key] = .nil
      iterate
    end
    if v~isA(.Array) then do
      arr = .array~new
      do item over v
        if item~isA(.MapCollection) then do
          if item~hasIndex("op") then do
            if wordpos(item["op"], "assign if while for_each for_range try return output raise break continue impl_use expr assert with pass delete import") > 0 then arr~append(self~stmt(item))
            else arr~append(self~expr(item))
          end
          else arr~append(self~record(item))
        end
        else arr~append(item)
      end
      out[key] = arr
      iterate
    end
    if v~isA(.MapCollection) then do
      if v~hasIndex("op") then out[key] = self~expr(v)
      else out[key] = self~record(v)
      iterate
    end
    out[key] = v
  end
  return out

/* a record without an op (keyword argument, dict entry): its expressions
 * are abstracted, its keyword names stay (they are API anchors) */
::method record private
  use strict arg r
  out = .directory~new
  do k over r~allIndexes
    w = r[k]
    if w == .nil then iterate
    if w~isA(.MapCollection) then do
      if w~hasIndex("op") then out[k] = self~expr(w)
      else out[k] = self~record(w)
    end
    else out[k] = w
  end
  return out

::method expr public
  expose map
  use strict arg x
  /* an absent optional expression (for_range without from, bare return
   * value) is the NIL node, never a crash */
  if x == .nil then return .P42hCanon~node("nil")
  if \x~isA(.MapCollection) then x = .P42hCanon~expr(x)
  op = x["op"]
  select
    when op = "var" then do
      out = .directory~new
      out["op"] = "var"
      out["name"] = self~varName(x["name"])
      return out
    end
    when op = "literal" then return self~literal(x)
    when op = "call" then do
      out = .directory~new
      out["op"] = "call"
      r = x["routine"]
      select
        when self~class~anchors~hasIndex(r) then out["routine"] = r
        when map~hasIndex(r) then out["routine"] = map[r]
        when r~pos(".") > 0 then out["routine"] = r
        otherwise do
          h = self~newHole("f", "callable", r)
          map[r] = h
          out["routine"] = h
        end
      end
      out["args"] = self~exprs(x["args"])
      return out
    end
    when wordpos(op, "list_comp set_comp gen_expr dict_comp") > 0 then do
      out = .directory~new
      out["op"] = op
      out["in"] = self~expr(x["in"])              /* outer scope first */
      v = x["var"]
      saved = map[v]
      h = self~newHole("v", "comprehension", v)
      map[v] = h
      out["var"] = h
      do key over .array~of("expr", "key", "value")
        if x[key] \== .nil then out[key] = self~expr(x[key])
      end
      ifs = .array~new
      if x["ifs"] \== .nil then do c over x["ifs"]
        ifs~append(self~expr(c))
      end
      out["ifs"] = ifs
      if saved == .nil then map~remove(v)
      else map[v] = saved
      return out
    end
    when op = "lambda" then do
      out = .directory~new
      out["op"] = "lambda"
      saves = .directory~new
      ps = .array~new
      do p over x["params"]
        if map~hasIndex(p) then saves[p] = map[p]
        h = self~newHole("v", "lambda", p)
        map[p] = h
        ps~append(h)
      end
      out["params"] = ps
      out["body"] = self~expr(x["body"])
      do p over x["params"]
        if saves~hasIndex(p) then map[p] = saves[p]
        else map~remove(p)
      end
      return out
    end
    when op = "method" then do
      out = .directory~new
      out["op"] = "method"
      obj = self~expr(x["obj"])
      out["obj"] = obj
      name = x["name"]
      onSelf = .false
      if obj["op"] = "var" then do
        if obj["name"] = "self" then onSelf = .true
      end
      if onSelf then do
        key = "self." || name || "()"
        if \map~hasIndex(key) then map[key] = self~newHole("m", "self-method", name)
        out["name"] = map[key]
      end
      else out["name"] = name
      out["args"] = self~exprs(x["args"])
      return out
    end
    otherwise nop
  end
  out = .directory~new
  out["op"] = op
  return self~walk(x, out)

::method exprs private
  use strict arg list
  out = .array~new
  if list == .nil then return out
  do a over list
    out~append(self~expr(a))
  end
  return out

/* name use: local or parameter -> its hole; self.attr -> self.aN;
 * module-qualified -> kept; other free names -> eN */
::method varName private
  expose map
  use strict arg name
  if map~hasIndex(name) then return map[name]
  if self~class~anchors~hasIndex(name) then return name
  p = name~pos(".")
  if p > 0 then do
    head = name~left(p - 1)
    tail = name~substr(p + 1)
    if head = "self" then do
      key = "self." || tail
      if \map~hasIndex(key) then map[key] = "self." || self~newHole("a", "self-attribute", tail)
      return map[key]
    end
    if map~hasIndex(head) then return map[head] || "." || tail
    return name
  end
  if \self~isIdent(name) then return name
  h = self~newHole("e", "free", name)
  map[name] = h
  return h

/* a non-simple assignment target arrives as source text ("row['x']",
 * "self.count"): rename its head identifier, keep the rest */
::method targetText private
  expose map
  use strict arg text
  t = text~string
  i = t~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_")
  if i = 0 then return self~varName(t)
  head = t~left(i - 1)
  rest = t~substr(i)
  if head = "self" then do
    if rest~left(1) = "." then do
      j = rest~substr(2)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_")
      if j = 0 then return self~varName(t)
      return self~varName("self." || rest~substr(2, j - 1)) || rest~substr(j + 1)
    end
    return t
  end
  if map~hasIndex(head) then return map[head] || rest
  if head = "" then return t
  return self~varName(head) || rest

::method literal private
  use strict arg x
  v = x["value"]
  out = .directory~new
  out["op"] = "literal"
  if v == .nil then do
    out["value"] = .nil
    return out
  end
  if v~isA(.JsonBoolean) then do
    out["value"] = v
    return out
  end
  if v~isA(.Array) then do
    if v~items = 0 then do
      out["value"] = v
      return out
    end
    return self~holeVar("list", v)
  end
  if v~isA(.MapCollection) then do
    if v~items = 0 then do
      out["value"] = v
      return out
    end
    return self~holeVar("dict", v)
  end
  if v~isA(.JsonString) then do
    if self~class~keepStrings~hasIndex(v~string) then do
      out["value"] = v
      return out
    end
    return self~holeVar("str", v)
  end
  if self~class~keepNumbers~hasIndex(v~string) then do
    out["value"] = v
    return out
  end
  t = "int"
  if v~string~pos(".") > 0 then t = "float"
  return self~holeVar(t, v)

::method holeVar private
  use strict arg typeHint, original
  h = self~newHole("l", "literal", original, typeHint)
  out = .directory~new
  out["op"] = "var"
  out["name"] = h
  return out

::method isIdent private
  use strict arg s
  if s == .nil then return .false
  s = s~string
  if s = "" then return .false
  if s~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_") \= 0 then return .false
  if datatype(s~left(1), "W") then return .false
  return .true


/* Least general generalisation of two abstracted fragments.  A difference
 * is allowed only between two expressions; it becomes hole hN, and the same
 * pair of differing expressions reuses the same hole.  Anything else that
 * differs (an anchor, a statement, a binding, a list length) refuses the
 * merge: the answer is .nil. */
::class P42hUnify public
::attribute holes get

::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-21"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

/* first: the number of h-holes the base pattern already carries, so a
 * second merge into the same base never reuses a hole name */
::method init
  expose pairs holes limit first
  use strict arg limit = 2, first = 0
  pairs = .directory~new
  holes = .array~new

::method lgg public
  use strict arg a, b
  return self~merge(a, b, "stmt")

::method merge private
  expose pairs holes limit
  use strict arg a, b, position
  ka = .P42hJson~encode(a)
  kb = .P42hJson~encode(b)
  if ka == kb then return a
  if a == .nil | b == .nil then return .nil
  if a~isA(.Array) then do
    if \b~isA(.Array) then return .nil
    if a~items \= b~items then return .nil
    out = .array~new
    do i = 1 to a~items
      m = self~merge(a[i], b[i], position)
      if m == .nil then return .nil
      out~append(m)
    end
    return out
  end
  if a~isA(.MapCollection) then do
    if \b~isA(.MapCollection) then return .nil
    /* two values supplied from outside the fragment (parameter, free value,
     * literal hole, literal) generalise to one shared hole; a local binding
     * or an anchor never does */
    if position = "expr" then do
      if self~outsideLeaf(a) then do
        if self~outsideLeaf(b) then return self~holeFor(ka, kb)
      end
    end
    sameShape = .false
    if a["op"] == b["op"] then do
      if a~items = b~items then sameShape = .true
    end
    if sameShape then do
      out = .directory~new
      do key over a~allIndexes
        if \b~hasIndex(key) then return .nil
        childPosition = "value"
        if wordpos(key, "body else_body catches") > 0 then childPosition = "stmt"
        if wordpos(key, "value expr cond left right obj index item collection in from to step args parts") > 0 then childPosition = "expr"
        if childPosition = "value" then do
          if .P42hJson~encode(a[key]) \== .P42hJson~encode(b[key]) then return .nil
          out[key] = a[key]
        end
        else do
          m = self~merge(a[key], b[key], childPosition)
          if m == .nil then return .nil
          out[key] = m
        end
      end
      return out
    end
    if position \= "expr" then return .nil
    /* a local binding on either side may not be hidden inside a hole */
    if self~localLeaf(a) then return .nil
    if self~localLeaf(b) then return .nil
    return self~holeFor(ka, kb)
  end
  return .nil

::method holeFor private
  expose pairs holes limit first
  use strict arg ka, kb
  pairKey = ka || "|" || kb
  if pairs~hasIndex(pairKey) then return self~holeNode(pairs[pairKey])
  if holes~items >= limit then return .nil
  h = "h" || (first + holes~items + 1)
  pairs[pairKey] = h
  holes~append(h)
  return self~holeNode(h)

::method outsideLeaf private
  use strict arg x
  op = x["op"]
  if op == "literal" then return .true
  if op == "nil" then return .true
  if op \== "var" then return .false
  n = x["name"]~string
  if n~length < 2 then return .false
  if "pelh"~pos(n~left(1)) = 0 then return .false
  return datatype(n~substr(2), "W")

::method localLeaf private
  use strict arg x
  if x["op"] \== "var" then return .false
  n = x["name"]~string
  if n~length < 2 then return .false
  if n~left(1) \== "v" then return .false
  return datatype(n~substr(2), "W")

::method holeNode private
  use strict arg h
  out = .directory~new
  out["op"] = "var"
  out["name"] = h
  return out

::requires "P42hSupport.cls"
