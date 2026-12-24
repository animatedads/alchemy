/* CppInterpreter.cls - a C++ interpreter, entirely in ooRexx.
   Rexxmas project, architecture Tom Dyer, code Muse, 24 Dec 2026.
   "Have you ever thought, what would a c++ interpreter look like?"
   Answer: ooRexx objects executing it, naturally.
   Subset v0.1: types, functions/overloads, classes, constructors,
   references, pointers (boxed), templates (function, deduction),
   namespaces, cout/cin, control flow, strings, vectors-lite.
   UB is not undefined here: it raises, with a line number. Testing
   C++ stops being a nightmare when the interpreter refuses to lie.

   v32.0, 24 Dec 2026. Architecture: Tom Dyer. Code up to v31.0: Muse.
   Candidate on v31.0 (double printing, object lifetime, constructors,
   smart pointers, vector capacity, maps, exceptions by family): Claude
   (Opus 5.6), lane rexxmas-objc. Merge and the v32.0 additions (template
   type binding, specialisations, brace members, digit separators, fold
   with a start value, throw of a named object, C++17 assignment order):
   Claude (Fable 5.2), holding lane rexxmas-c-cpp for Muse. */

::class CppDir public
::constant module_version "32.0"
::constant module_lastChanged "2026-12-24"
::method of class
  use arg a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14, a15, a16, a17, a18, a19, a20, a21, a22, a23, a24
  args = .array~new
  args~append(a1); args~append(a2); args~append(a3); args~append(a4)
  args~append(a5); args~append(a6); args~append(a7); args~append(a8)
  args~append(a9); args~append(a10); args~append(a11); args~append(a12)
  args~append(a13); args~append(a14); args~append(a15); args~append(a16)
  args~append(a17); args~append(a18); args~append(a19); args~append(a20)
  args~append(a21); args~append(a22); args~append(a23); args~append(a24)
  d = .directory~new
  do i = 1 to args~items by 2
    if args[i] = .nil then leave
    d[args[i]] = args[i + 1]
  end
  return d

::class CppValue public
::constant module_version "32.0"
::constant module_lastChanged "2026-12-24"
::attribute type
::attribute value
::attribute initialized
::attribute expired
::attribute dangling
::attribute tainted
::attribute lastWriter
::attribute isStatic
::attribute partial
::attribute isConst
::attribute failed
::attribute capacity                        /* of a vector: how many fit before it moves */
::attribute isLiteral                       /* "text" as written: a const char*, not a std::string */
::method init
  expose type value initialized expired tainted lastWriter isStatic partial dangling isConst failed isLiteral capacity
  failed = 0
  capacity = 0
  isLiteral = 0
  use strict arg type = "int", value = 0
  initialized = 1
  expired = 0
  dangling = 0
  tainted = 0
  lastWriter = ""
  isStatic = 0
  partial = 0
  isConst = 0
  return self
::method copy
  expose type value initialized expired tainted lastWriter
  copiedValue = value
  if value~isA(.Array) then do
    copiedValue = .array~new
    do elem over value
      copiedValue~append(elem~copy)
    end
  end
  if value~isA(.Directory), (left(type, 4) = "map<" | left(type, 4) = "set<" | left(type, 14) = "unordered_map<") then do
    copiedValue = .directory~new
    do k over value
      copiedValue[k] = value[k]~copy
    end
  end
  if value~isA(.CppObject) then do
    copiedValue = .CppObject~new(value~className)
    copiedValue~typeBindings = value~typeBindings
    do k over value~fields
      copiedValue~fields[k] = value~fields[k]~copy
    end
  end
  c = .CppValue~new(type, copiedValue)
  c~initialized = initialized
  c~expired = 0
  c~dangling = expired
  c~tainted = tainted
  c~lastWriter = lastWriter
  return c
::method toString
  expose type value
  numeric digits 40
  if type = "bool" then do
    if value then return "1"
    return "0"
  end
  if type = "string" | type = "string_view" then return value
  if type = "char*", value~isA(.Directory), value~hasIndex("holder"), value["holder"]~isA(.Array), datatype(value["key"], "W") then do
    text = ""                                          /* up to its zero */
    do ci = value["key"] to value["holder"]~items
      if value["holder"][ci]~value = 0 then leave
      text ||= value["holder"][ci]~toString
    end
    return text
  end
  if type = "char" | type = "signed char" | type = "unsigned char" then do
    if datatype(value, "N") then return d2c((value // 256 + 256) // 256, 1)
    return value
  end
  if type = "double" | type = "float" then do
    if \datatype(value, "N") then return value
    return cppGeneral(value, 6)
  end
  if datatype(value, "N") then return format(value, , 0)
  if value~isA(.Directory), value~hasIndex("holder") then do
    target = value["holder"][value["key"]]
    if target = .nil then return "null"
    return "&" || target~toString
  end
  if value~isA(.CppObject) then do
    parts = ""
    do fieldName over value~fields
      parts ||= fieldName || "=" || value~fields[fieldName]~toString || " "
    end
    return value~className || "{" || strip(parts) || "}"
  end
  if value~isA(.Array) then do
    parts = ""
    do elem over value
      if elem~isA(.CppValue) then parts ||= elem~toString || " "
    end
    return "[" || strip(parts) || "]"
  end
  return value
::method truthy
  expose value type failed
  if type = "stringstream" then return \failed
  if value = .nil then return 0
  return value \= 0 & value \= ""

::class CppObject public
::constant module_version "32.0"
::constant module_lastChanged "2026-12-24"
::attribute className
::attribute fields
::attribute typeBindings                    /* of an object of a class template: T is int */
::method init
  expose className fields typeBindings
  use strict arg className
  fields = .directory~new
  typeBindings = .nil
  return self

::class CppLexer public
::constant module_version "32.0"
::constant module_lastChanged "2026-12-24"
::method tokenize class
  use strict arg source
  tokens = .array~new
  i = 1
  n = length(source)
  line = 1
  do while i <= n
    c = substr(source, i, 1)
    if c = "0a"x then do
      line += 1; i += 1; iterate
    end
    if c = " " | c = "09"x | c = "0d"x then do
      i += 1; iterate
    end
    if substr(source, i, 2) = "//" then do
      do while i <= n & substr(source, i, 1) \= "0a"x
        i += 1
      end
      iterate
    end
    if substr(source, i, 2) = "/*" then do
      i += 2
      do while i < n & substr(source, i, 2) \= "*/"
        if substr(source, i, 1) = "0a"x then line += 1
        i += 1
      end
      i += 2
      iterate
    end
    if c = "#" then do
      /* preprocessor line: handled before lexing, skip here */
      do while i <= n & substr(source, i, 1) \= "0a"x
        i += 1
      end
      iterate
    end
    if pos(c, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_") > 0 then do
      start = i
      do while i <= n & pos(substr(source, i, 1), "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") > 0
        i += 1
      end
      word = substr(source, start, i - start)
      tokens~append(.CppDir~of("kind", "id", "text", word, "line", line))
      iterate
    end
    if datatype(c, "N") | (c = "." & datatype(substr(source, i + 1, 1), "N")) then do
      start = i
      isDouble = 0
      if substr(source, i, 2) = "0x" | substr(source, i, 2) = "0X" then do
        i += 2
        hexStart = i
        do while i <= n & pos(substr(source, i, 1), "0123456789abcdefABCDEF") > 0
          i += 1
        end
        hexText = substr(source, hexStart, i - hexStart)
        do while i <= n & pos(substr(source, i, 1), "uUlL") > 0
          i += 1
        end
        value = 0
        do hi = 1 to length(hexText)
          value = value * 16 + pos(upper(substr(hexText, hi, 1)), "0123456789ABCDEF") - 1
        end
        tokens~append(.CppDir~of("kind", "int", "text", value, "line", line))
        iterate
      end
      if substr(source, start, 2) = "0b" | substr(source, start, 2) = "0B" then do
        i = start + 2
        binValue = 0
        do while i <= n & pos(substr(source, i, 1), "01") > 0
          binValue = binValue * 2 + substr(source, i, 1)
          i += 1
        end
        tokens~append(.CppDir~of("kind", "int", "text", binValue, "line", line, "litType", "int"))
        iterate
      end
      do while i <= n & (datatype(substr(source, i, 1), "W") | (substr(source, i, 1) = "'" & datatype(substr(source, i + 1, 1), "W")))
        i += 1
      end
      if i <= n & substr(source, i, 1) = "." & datatype(substr(source, i + 1, 1), "N") then do
        isDouble = 1; i += 1
        do while i <= n & datatype(substr(source, i, 1), "N")
          i += 1
        end
      end
      if i <= n & (substr(source, i, 1) = "e" | substr(source, i, 1) = "E") then do
        isDouble = 1; i += 1
        if substr(source, i, 1) = "+" | substr(source, i, 1) = "-" then i += 1
        do while i <= n & datatype(substr(source, i, 1), "N")
          i += 1
        end
      end
      suffixStart = i
      do while i <= n & pos(substr(source, i, 1), "uUlLfF") > 0
        i += 1
      end
      text = changestr("'", substr(source, start, suffixStart - start), "")
      if \isDouble, length(text) > 1, left(text, 1) = "0", datatype(text, "W") then do
        value = 0
        do oi = 2 to length(text)
          value = value * 8 + substr(text, oi, 1)
        end
        text = value
      end
      kind = "int"
      if isDouble then kind = "double"
      suffix = upper(substr(source, suffixStart, i - suffixStart))
      litType = "int"
      if pos("U", suffix) > 0 & pos("L", suffix) > 0 then litType = "unsigned long"
      else if pos("U", suffix) > 0 then litType = "unsigned"
      else if pos("L", suffix) > 0 then litType = "long"
      tokens~append(.CppDir~of("kind", kind, "text", text, "line", line, "litType", litType))
      iterate
    end
    if c = '"' then do
      i += 1
      text = ""
      do while i <= n & substr(source, i, 1) \= '"'
        ch = substr(source, i, 1)
        if ch = "\" then do
          i += 1
          esc = substr(source, i, 1)
          select
            when esc = "n" then text ||= "0a"x
            when esc = "t" then text ||= "09"x
            when esc = "0" then text ||= "00"x
            otherwise text ||= esc
          end
        end
        else text ||= ch
        i += 1
      end
      i += 1
      tokens~append(.CppDir~of("kind", "string", "text", text, "line", line))
      iterate
    end
    if c = "'" then do
      i += 1
      text = ""
      do while i <= n & substr(source, i, 1) \= "'"
        ch = substr(source, i, 1)
        if ch = "\" then do
          i += 1
          esc = substr(source, i, 1)
          select
            when esc = "n" then text ||= "0a"x
            when esc = "t" then text ||= "09"x
            when esc = "0" then text ||= "00"x
            otherwise text ||= esc
          end
        end
        else text ||= ch
        i += 1
      end
      i += 1
      tokens~append(.CppDir~of("kind", "char", "text", text, "line", line))
      iterate
    end
    three = substr(source, i, 3)
    two = substr(source, i, 2)
    if two = "&=" | two = "|=" | two = "^=" then do
      tokens~append(.CppDir~of("kind", "op", "text", two, "line", line))
      i += 2; iterate
    end
    if three = "<<=" | three = ">>=" | three = "..." | three = "<=>" then do
      tokens~append(.CppDir~of("kind", "op", "text", three, "line", line))
      i += 3; iterate
    end
    if wordpos(two, "<< >> <= >= == != && || ++ -- += -= *= /= %= -> :: [[ ]]") > 0 then do
      tokens~append(.CppDir~of("kind", "op", "text", two, "line", line))
      i += 2; iterate
    end
    tokens~append(.CppDir~of("kind", "op", "text", c, "line", line))
    i += 1
  end
  tokens~append(.CppDir~of("kind", "eof", "text", "", "line", line))
  return tokens

::class CppParser public
::constant module_version "32.0"
::constant module_lastChanged "2026-12-24"
::attribute tokens
::attribute pos
::attribute macros
::attribute knownTypes
::attribute typeAliases
::method init
  expose tokens pos macros knownTypes typeAliases
  knownTypes = .directory~new
  do kt over .array~of("array", "string_view", "span", "initializer_list", "optional", "variant", "any", "function", "unique_ptr", "shared_ptr", "weak_ptr", "vector", "map", "set", "deque", "unordered_map", "priority_queue", "stack", "queue", "bitset", "complex", "future", "regex", "expected", "generator", "source_location", "mdspan", "extents", "inplace_vector", "flat_map", "flat_set", "hive", "simd", "thread", "mutex", "atomic", "pair", "tuple", "stringstream", "ostringstream", "istringstream", "ofstream", "ifstream", "fstream")
    knownTypes[kt] = 1
  end
  typeAliases = .directory~new
  use arg tokens, macros
  if macros = .nil then macros = .directory~new
  pos = 1
  return self
::method peek
  expose tokens pos
  return tokens[pos]
::method next
  expose tokens pos
  t = tokens[pos]
  if pos < tokens~items then pos += 1
  return t
::method atOp
  expose tokens pos
  use strict arg text
  t = self~peek
  if text = "<", t["text"] = "<>" then do
    t["text"] = "<"
    tokens~insert(.CppDir~of("kind", "op", "text", ">", "line", t["line"]), pos)
    return 1
  end
  if text = "]", t["text"] = "]]" then do
    t["text"] = "]"
    tokens~insert(.CppDir~of("kind", "op", "text", "]", "line", t["line"]), pos)
    return 1
  end
  return t["kind"] = "op" & t["text"] = text
::method atId
  use strict arg text
  t = self~peek
  return t["kind"] = "id" & t["text"] = text
::method expectOp
  use strict arg text
  if \self~atOp(text) then self~fail("expected" text "got" self~peek["text"])
  return self~next
::method expectId
  t = self~next
  if t["kind"] \= "id" then self~fail("expected identifier got" t["text"])
  return t["text"]
::method fail
  use strict arg message
  raise syntax 93.900 additional ("C++ parse error line" self~peek["line"]":" message)
::method isTypeStart
  t = self~peek
  if t["kind"] \= "id" then return 0
  if wordpos(t["text"], "const constexpr static int long short char bool double float void string auto unsigned signed size_t vector std map set pair unique_ptr shared_ptr thread mutex stringstream struct enum") > 0 then return 1
  return self~knownTypes~hasIndex(t["text"])
::method typeSuffix
  suffix = ""
  do while self~atOp("*") | self~atOp("&") | self~atId("const") | self~atOp("[")
    tok = self~next["text"]
    if tok = "[" then do
      self~expectOp("]")
      suffix ||= "[]"
    end
    else if tok \= "const" then suffix ||= tok
  end
  return suffix
::method parseType
  /* returns type name string; consumes qualifiers/pointers/refs/templates */
  type = ""
  do while self~atId("const") | self~atId("static") | self~atId("virtual") | self~atId("inline") | self~atId("constexpr") | self~atId("signed")
    self~next
  end
  if self~atId("unsigned") then do
    self~next
    type = "unsigned"
    if self~atId("char") then do
      self~next
      return "unsigned char" || self~typeSuffix
    end
    if self~atId("long") then do
      self~next
      if self~atId("long") then self~next
      return "unsigned long" || self~typeSuffix
    end
    if self~atId("short") then do
      self~next
      return "unsigned short" || self~typeSuffix
    end
    if self~atId("int") then self~next
    return type || self~typeSuffix
  end
  if self~atId("long") then do
    self~next
    if self~atId("long") then self~next
    if self~atId("int") then self~next
    return "long" || self~typeSuffix
  end
  if self~atId("short") then do
    self~next
    if self~atId("int") then self~next
    return "short" || self~typeSuffix
  end
  if self~atOp("(") then do
    saveFn = self~pos
    self~next
    if self~atOp("*") then do
      self~next
      self~expectOp(")")
      innerParams = self~parseParams
      return "functionptr"
    end
    self~pos = saveFn
  end
  if self~atId("enum") then do
    self~next
    self~expectId
    return "int" || self~typeSuffix
  end
  if self~atId("struct") | self~atId("class") then self~next
  if self~atId("std") then do
    self~next
    if self~atOp("::") then self~next
  end
  base = self~expectId
  if type = "long" & base = "long" then base = "long"
  else if type = "unsigned" then base = "unsigned"
  else if type \= "" & base \= "int" then base = type
  type = base
  if self~typeAliases~hasIndex(base) then type = self~typeAliases[base]
  if self~atOp("<") then do
    self~next
    if base = "function" then do
      depth = 1
      inner = ""
      do while depth > 0
        token = self~next
        if token["text"] = "<" then depth += 1
        if token["text"] = ">" then depth -= 1
        if depth > 0 then inner ||= token["text"]
      end
      type = type || "<" || inner || ">"
      return type || self~typeSuffix
    end
    if self~peek["kind"] = "int" then inner = self~next["text"]
    else inner = self~parseType
    do while self~atOp(",")
      self~next
      if self~peek["kind"] = "int" then inner ||= "," || self~next["text"]
      else inner ||= "," || self~parseType
    end
    if self~atOp(">>") then self~peek["text"] = ">"
    else self~expectOp(">")
    type = type || "<" || inner || ">"
  end
  do while self~atOp("*") | self~atOp("&") | self~atOp("const") | self~atOp("[")
    suffix = self~next["text"]
    if suffix = "[" then do
      if self~atOp("]") then do
        self~next
        type ||= "[]"
      end
      else if self~peek["kind"] = "int" then do
        dim = self~next["text"]
        self~expectOp("]")
        type ||= "[" || dim || "]"
      end
      else do
        self~pos -= 1
        leave
      end
    end
    else if suffix \= "const" then type ||= suffix
  end
  return type
::method skipAttributes
  do while self~atOp("[[")
    depth = 1
    self~next
    do while depth > 0
      t = self~next
      if t["text"] = "[[" then depth += 1
      if t["text"] = "]]" then depth -= 1
      if t["kind"] = "eof" then leave
    end
  end
  return
::method parseProgram
  decls = .array~new
  do while self~peek["kind"] \= "eof"
    self~skipAttributes
    if self~atId("import") | self~atId("export") then do
      do while \self~atOp(";")
        self~next
      end
      self~expectOp(";")
      iterate
    end
    if self~atId("using") then do
      self~next
      if self~atId("namespace") then do
        do while \self~atOp(";")
          self~next
        end
        self~expectOp(";")
        iterate
      end
      aliasName = self~expectId
      self~expectOp("=")
      targetType = self~parseType
      self~expectOp(";")
      self~knownTypes[aliasName] = 1
      self~typeAliases[aliasName] = targetType
      iterate
    end
    if self~atId("typedef") then do
      self~next
      targetType = self~parseType
      if self~atOp("(") then do
        self~next
        self~expectOp("*")
        aliasName = self~expectId
        self~expectOp(")")
        innerParams = self~parseParams
        targetType = "functionptr"
        if innerParams~items >= 1 then targetType = "functionptr:" || innerParams[1]["type"]
      end
      else aliasName = self~expectId
      self~expectOp(";")
      self~knownTypes[aliasName] = 1
      self~typeAliases[aliasName] = targetType
      iterate
    end
    decls~append(self~parseDeclaration)
  end
  return decls
::method parseDeclaration
  if self~atId("constexpr") | self~atId("consteval") | self~atId("constinit") | self~atId("inline") then do
    self~next
    return self~parseDeclaration
  end
  if self~atId("template") then do
    self~next
    if self~atOp("<>") then do
      self~next
      inner = self~parseDeclaration
      inner["templateParams"] = .array~new
      return inner
    end
    self~expectOp("<")
    params = .array~new
    do while \self~atOp(">")
      if self~atId("typename") | self~atId("class") then self~next
      else if self~peek["kind"] = "id" then do
        saveConcept = self~pos
        self~next
        if self~peek["kind"] = "id" then do
          params~append(self~expectId)
          if self~atOp(",") then self~next
          iterate
        end
        self~pos = saveConcept
      end
      if self~atOp("...") then self~next
      templateTypeName = self~expectId
      params~append(templateTypeName)
      self~knownTypes[templateTypeName] = 1
      if self~atOp(",") then self~next
    end
    self~expectOp(">")
    inner = self~parseDeclaration
    inner["templateParams"] = params
    return inner
  end
  if self~atId("namespace") then do
    self~next
    name = self~expectId
    self~expectOp("{")
    body = .array~new
    do while \self~atOp("}")
      body~append(self~parseDeclaration)
    end
    self~expectOp("}")
    return .CppDir~of("node", "namespace", "name", name, "body", body)
  end
  if self~atId("class") | self~atId("struct") | self~atId("union") then do
    save = self~pos
    self~next
    if self~peek["kind"] = "id" then do
      self~next
      if self~atOp("{") | self~atOp(":") | self~atOp(";") | self~atOp("<") then do
        self~pos = save
        return self~parseClass
      end
    end
    self~pos = save
  end
  if self~atOp("(") then do
    saveFn = self~pos
    self~next
    if self~atOp("*") then do
      self~next
      self~expectOp(")")
      innerParams = self~parseParams
      return "functionptr"
    end
    self~pos = saveFn
  end
  if self~atId("enum") then do
    self~next
    if self~atId("class") then self~next
    name = self~expectId
    self~knownTypes[name] = 1
    if self~atOp(":") then do; self~next; self~parseType; end
    self~expectOp("{")
    values = .array~new
    nextValue = 0
    do while \self~atOp("}")
      valueName = self~expectId
      if self~atOp("=") then do
        self~next
        expr = self~parseAssign
        if expr["node"] = "literal" then nextValue = expr["value"]
        else if expr["node"] = "binary" then do
          leftValue = 0
          do prior over values
            if prior["name"] = expr["left"]["name"] then leftValue = prior["value"]
          end
          if expr["op"] = "+" then nextValue = leftValue + expr["right"]["value"]
          if expr["op"] = "-" then nextValue = leftValue - expr["right"]["value"]
        end
      end
      values~append(.CppDir~of("name", valueName, "value", nextValue))
      nextValue += 1
      if self~atOp(",") then self~next
    end
    self~expectOp("}")
    self~expectOp(";")
    return .CppDir~of("node", "enum", "name", name, "values", values)
  end
  type = self~parseType
  if self~atOp(";") then do
    self~next
    return .CppDir~of("node", "empty")
  end
  if self~atOp("(") then do
    saveFn = self~pos
    self~next
    if self~atOp("*") then do
      self~next
      name = self~expectId
      self~expectOp(")")
      innerParams = self~parseParams
      init = .nil
      if self~atOp("=") then do
        self~next
        init = self~parseAssign
      end
      self~expectOp(";")
      return .CppDir~of("node", "global", "type", "functionptr", "name", name, "init", init, "arraySize", .nil)
    end
    self~pos = saveFn
  end
  name = self~expectId
  if name = "operator" then name ||= self~next["text"]
  else if self~atOp("<") then do
    specDepth = 0
    do forever
      specToken = self~next["text"]
      if specToken = "<" then specDepth += 1
      if specToken = ">" then do
        specDepth -= 1
        if specDepth = 0 then leave
      end
    end
  end
  if self~atOp("::") then do
    self~next
    memberName = self~expectId
    init = .nil
    if self~atOp("=") then do
      self~next
      init = self~parseAssign
    end
    self~expectOp(";")
    return .CppDir~of("node", "staticmember", "class", name, "member", memberName, "type", type, "init", init)
  end
  if self~atOp("(") then do
    params = self~parseParams
    if self~atOp(";") then do
      self~next
      return .CppDir~of("node", "prototype", "type", type, "name", name, "params", params)
    end
    body = self~parseBlock
    return .CppDir~of("node", "function", "type", type, "name", name, "params", params, "body", body)
  end
  arraySize = .nil
  arraySize2 = .nil
  if self~atOp("[") then do
    self~next
    arraySize = self~parseExpression
    self~expectOp("]")
    if self~atOp("[") then do
      self~next
      arraySize2 = self~parseExpression
      self~expectOp("]")
    end
  end
  init= .nil
  if self~atOp("=") then do
    self~next
    init = self~parseAssign
  end
  if self~atOp(",") then do
    decls = .array~of(.CppDir~of("node", "global", "type", type, "name", name, "init", init, "arraySize", arraySize))
    do while self~atOp(",")
      self~next
      extraType = type
      do while self~atOp("*") | self~atOp("&")
        extraType ||= self~next["text"]
      end
      extraName = self~expectId
      extraInit = .nil
      if self~atOp("=") then do
        self~next
        extraInit = self~parseAssign
      end
      decls~append(.CppDir~of("node", "global", "type", extraType, "name", extraName, "init", extraInit, "arraySize", .nil))
    end
    self~expectOp(";")
    return .CppDir~of("node", "namespace", "name", "", "body", decls)
  end
  self~expectOp(";")
  return .CppDir~of("node", "global", "type", type, "name", name, "init", init, "arraySize", arraySize, "arraySize2", arraySize2)
::method parseClass
  kind = self~next["text"]
  name = self~expectId
  if self~atOp("<") then do                          /* a specialisation, F<0> */
    self~next
    name ||= "<"
    depth = 0
    do forever
      tok = self~next
      name ||= tok["text"]
      if tok["text"] = "<" then depth += 1
      if tok["text"] = ">" then do
        if depth = 0 then leave
        depth -= 1
      end
    end
  end
  self~knownTypes[name] = 1
  base = ""
  if self~atOp(":") then do
    self~next
    do while self~atId("public") | self~atId("private") | self~atId("protected") | self~atId("virtual")
      self~next
    end
    base = self~expectId
    do while self~atOp("::")
      self~next
      base ||= "::" || self~expectId
    end
    do while \self~atOp("{")
      self~next
    end
  end
  self~expectOp("{")
  members = .array~new
  do while \self~atOp("}")
    if self~atId("public") | self~atId("private") | self~atId("protected") then do
      self~next
      self~expectOp(":")
      iterate
    end
    if self~atId("explicit") then self~next
    if self~atId(name) then do
      save = self~pos
      self~next
      if \self~atOp("(") then self~pos = save
      else do
      params = self~parseParams
      initList = .array~new
      if self~atOp(":") then do
        self~next
        do while \self~atOp("{")
          fieldName = self~expectId
          do while self~atOp("::")
            self~next
            fieldName ||= "::" || self~expectId
          end
          fieldExpr = .nil
          if self~atOp("{") then do
            self~next
            if \self~atOp("}") then fieldExpr = self~parseExpression
            self~expectOp("}")
          end
          else do
            self~expectOp("(")
            if \self~atOp(")") then fieldExpr = self~parseExpression
            self~expectOp(")")
          end
          initList~append(.CppDir~of("field", fieldName, "expr", fieldExpr))
          if self~atOp(",") then self~next
        end
      end
      if self~atOp("=") then do
        self~next; self~next; self~expectOp(";")
        body = .CppDir~of("node", "block", "stmts", .array~new)
      end
      else body = self~parseBlock
      members~append(.CppDir~of("node", "ctor", "name", name, "params", params, "body", body, "initList", initList))
      iterate
      end
    end
    if self~atId("virtual") then do
      saveVirtual = self~pos
      self~next
      if \self~atOp("~") then self~pos = saveVirtual
    end
    if self~atOp("~") then do
      self~next
      self~expectId
      params = self~parseParams
      body = self~parseBlock
      members~append(.CppDir~of("node", "dtor", "name", name, "params", params, "body", body))
      iterate
    end
    if self~atId("using") then do
      do while \self~atOp(";")
        self~next
      end
      self~expectOp(";")
      iterate
    end
    if self~atId("friend") then do
      do while \self~atOp(";")
        self~next
      end
      self~expectOp(";")
      iterate
    end
    isStaticMember = self~atId("static")
    isVirtualMember = self~atId("virtual")
    type = self~parseType
    if self~atOp("(") then do
      saveFn = self~pos
      self~next
      if self~atOp("*") then do
        self~next
        memberName = self~expectId
        memberType = "functionptr"
        if self~atOp("[") then do
          self~next
          self~parseExpression
          self~expectOp("]")
          memberType = "functionptr[]"
        end
        self~expectOp(")")
        innerParams = self~parseParams
        self~expectOp(";")
        members~append(.CppDir~of("node", "field", "type", memberType, "name", memberName, "init", .nil, "static", 0))
        iterate
      end
      self~pos = saveFn
    end
    if self~atId("operator") then do
      self~next
      opToken = self~next
      memberName = "operator" || opToken["text"]
      if opToken["text"] = "[" then do
        self~expectOp("]")
        memberName = "operator[]"
      end
      if opToken["text"] = "(" then do
        self~expectOp(")")
        memberName = "operator()"
      end
    end
    else memberName = self~expectId
    if self~atOp("(") then do
      params = self~parseParams
      do while self~atId("const") | self~atId("override") | self~atId("final") | self~atId("noexcept")
        self~next
      end
      if self~atOp(";") then do
        self~next
        iterate
      end
      if self~atOp("=") then do
        self~next
        self~next
        self~expectOp(";")
        iterate
      end
      body = self~parseBlock
      members~append(.CppDir~of("node", "method", "type", type, "name", memberName, "params", params, "body", body, "virtual", isVirtualMember))
    end
    else do
      fieldType = type
      if self~atOp("[") then do
        self~next
        arraySize = self~parseExpression
        self~expectOp("]")
        fieldType = type || "[]"
        arraySize2 = .nil
        if self~atOp("[") then do
          self~next
          arraySize2 = self~parseExpression
          self~expectOp("]")
          fieldType ||= "[]"
        end
        members~append(.CppDir~of("node", "field", "type", fieldType, "name", memberName, "init", .nil, "static", isStaticMember, "arraySize", arraySize, "arraySize2", arraySize2))
      end
      else do
        init= .nil
        bits = 0
        if self~atOp(":") then do
          self~next
          bitNode = self~parsePrimary; if datatype(bitNode["value"], "W") then bits = bitNode["value"]
        end
        if self~atOp("=") then do
          self~next
          init = self~parseExpression
        end
        else if self~atOp("{") then do
          init = self~parsePrimary
          init["braced"] = 1
        end
        members~append(.CppDir~of("node", "field", "type", fieldType, "name", memberName, "init", init, "static", isStaticMember, "bits", bits))
      end
      do while self~atOp(",")
        self~next
        extraName = self~expectId
        members~append(.CppDir~of("node", "field", "type", type, "name", extraName, "init", .nil, "static", isStaticMember))
      end
      self~expectOp(";")
    end
  end
  self~expectOp("}")
  self~expectOp(";")
  return .CppDir~of("node", "class", "kind", kind, "name", name, "members", members, "base", base)
::method parseParams
  self~expectOp("(")
  params = .array~new
  if self~atOp(")") then do
    self~next
    return params
  end
  if self~atId("void") then do
    save = self~pos
    self~next
    if self~atOp(")") then do
      self~next
      return params
    end
    self~pos = save
  end
  do forever
    if self~atId("this") then do
      self~next
      type = self~parseType
      name = self~expectId
      params~append(.CppDir~of("node", "param", "type", "explicitthis", "name", name, "default", .nil))
      if self~atOp(",") then do
        self~next
        iterate
      end
      self~expectOp(")")
      return params
    end
    type = self~parseType
    name = ""
    if self~atOp("...") then do
      self~next
      type = "pack"
    end
    if self~atOp("(") then do
      self~next
      self~expectOp("*")
      name = self~expectId
      type = "functionptr"
      if self~atOp("[") then do
        self~next
        self~parseExpression
        self~expectOp("]")
        type = "functionptr[]"
      end
      self~expectOp(")")
      innerParams = self~parseParams
    end
    else if self~peek["kind"] = "id" then name = self~next["text"]
    default= .nil
    if self~atOp("=") then do
      self~next
      default = self~parseAssign
    end
    params~append(.CppDir~of("type", type, "name", name, "default", default))
    if self~atOp(",") then do
      self~next
      iterate
    end
    leave
  end
  self~expectOp(")")
  return params
::method parseBlock
  self~expectOp("{")
  stmts = .array~new
  do while \self~atOp("}")
    stmtLine = self~peek["line"]
    parsedStmt = self~parseStatement
    parsedStmt["line"] = stmtLine
    stmts~append(parsedStmt)
  end
  self~expectOp("}")
  return .CppDir~of("node", "block", "stmts", stmts)
::method parseStatement
  self~skipAttributes
  if self~atId("co_yield") then do
    self~next
    expr = self~parseExpression
    self~expectOp(";")
    return .CppDir~of("node", "coyield", "expr", expr)
  end
  if self~atId("co_return") then do
    self~next
    if \self~atOp(";") then self~parseExpression
    self~expectOp(";")
    return .CppDir~of("node", "return", "expr", .nil)
  end
  if self~atId("static_assert") then do
    do while \self~atOp(";")
      self~next
    end
    self~expectOp(";")
    return .CppDir~of("node", "expr", "expr", .CppDir~of("node", "literal", "type", "int", "value", 0))
  end
  if self~atOp("{") then return self~parseBlock
  if self~atId("if") then do
    self~next
    self~expectOp("(")
    save = self~pos
    initStmt = .nil
    if self~isTypeStart then do
      candidate = self~parseSimpleStatement(0)
      if self~atOp(";") then do
        self~next
        initStmt = candidate
      end
      else self~pos = save
    end
    cond = self~parseExpression
    self~expectOp(")")
    thenBranch = self~parseStatement
    elseBranch= .nil
    if self~atId("else") then do
      self~next
      elseBranch = self~parseStatement
    end
    return .CppDir~of("node", "if", "cond", cond, "then", thenBranch, "else", elseBranch, "init", initStmt)
  end
  if self~atId("while") then do
    self~next
    self~expectOp("(")
    cond = self~parseExpression
    self~expectOp(")")
    body = self~parseStatement
    return .CppDir~of("node", "while", "cond", cond, "body", body)
  end
  if self~atId("do") then do
    self~next
    body = self~parseStatement
    if \self~atId("while") then self~fail("expected while after do")
    self~next
    self~expectOp("(")
    cond = self~parseExpression
    self~expectOp(")")
    self~expectOp(";")
    return .CppDir~of("node", "dowhile", "cond", cond, "body", body)
  end
  if self~atId("using") then do
    do while \self~atOp(";")
      self~next
    end
    self~expectOp(";")
    return .CppDir~of("node", "expr", "expr", .CppDir~of("node", "literal", "type", "int", "value", 0))
  end
  if self~atId("enum") then do
    saveEnum = self~pos
    self~next
    if self~atId("class") | self~atId("struct") then self~next
    enumName = self~expectId
    if self~atOp(":") then do; self~next; self~parseType; end
    if \self~atOp("{") then self~pos = saveEnum
    else do
    self~knownTypes[enumName] = 1
    self~expectOp("{")
    enumValues = .array~new
    enumValue = 0
    do while \self~atOp("}")
      enumerator = self~expectId
      if self~atOp("=") then do
        self~next
        enumValue = self~parseAssign["value"]
      end
      enumValues~append(.CppDir~of("name", enumerator, "value", enumValue))
      enumValue += 1
      if self~atOp(",") then self~next
    end
    self~expectOp("}")
    self~expectOp(";")
    return .CppDir~of("node", "enumdecl", "name", enumName, "values", enumValues)
    end
  end
  if self~atId("for") then do
    self~next
    self~expectOp("(")
    /* range-for: type name : expr */
    save = self~pos
    if self~isTypeStart then do
      type = self~parseType
      if self~atOp("[") then do
        self~next
        bindNames = .array~new
        do while \self~atOp("]")
          bindNames~append(self~expectId)
          if self~atOp(",") then self~next
        end
        self~expectOp("]")
        if self~atOp(":") then do
          self~next
          range = self~parseExpression
          self~expectOp(")")
          body = self~parseStatement
          return .CppDir~of("node", "rangefor", "type", type, "name", bindNames[1], "bindNames", bindNames, "range", range, "body", body)
        end
      end
      if self~peek["kind"] = "id" then do
        name = self~next["text"]
        if self~atOp(":") then do
          self~next
          range = self~parseExpression
          self~expectOp(")")
          body = self~parseStatement
          return .CppDir~of("node", "rangefor", "type", type, "name", name, "range", range, "body", body)
        end
      end
      self~pos = save
    end
    init= .nil
    if \self~atOp(";") then init = self~parseSimpleStatement(0)
    self~expectOp(";")
    cond= .nil
    if \self~atOp(";") then cond = self~parseExpression
    self~expectOp(";")
    step= .nil
    if \self~atOp(")") then step = self~parseExpression
    self~expectOp(")")
    body = self~parseStatement
    return .CppDir~of("node", "for", "init", init, "cond", cond, "step", step, "body", body)
  end
  if self~atId("goto") then do
    self~next
    label = self~expectId
    self~expectOp(";")
    return .CppDir~of("node", "goto", "label", label)
  end
  if self~peek["kind"] = "id" then do
    save = self~pos
    label = self~next["text"]
    if self~atOp(":") then do
      self~next
      return .CppDir~of("node", "label", "label", label)
    end
    self~pos = save
  end
  if self~atId("try") then do
    self~next
    body = self~parseBlock
    catches = .array~new
    do while self~atId("catch")
      self~next
      self~expectOp("(")
      if self~atOp("...") then do
        self~next
        catchType = "..."
        catchName = ""
      end
      else do
        catchType = self~parseType
        catchName = ""
        if self~peek["kind"] = "id" then catchName = self~next["text"]
      end
      self~expectOp(")")
      catchBody = self~parseBlock
      catches~append(.CppDir~of("type", catchType, "name", catchName, "body", catchBody))
    end
    return .CppDir~of("node", "try", "body", body, "catches", catches)
  end
  if self~atId("throw") then do
    self~next
    expr = .nil
    if \self~atOp(";") then expr = self~parseExpression
    self~expectOp(";")
    return .CppDir~of("node", "throw", "expr", expr)
  end
  if self~atId("return") then do
    self~next
    expr= .nil
    if self~atOp("{") then expr = self~parsePrimary
    else if \self~atOp(";") then expr = self~parseExpression
    self~expectOp(";")
    return .CppDir~of("node", "return", "expr", expr)
  end
  if self~atId("break") then do
    self~next; self~expectOp(";")
    return .CppDir~of("node", "break")
  end
  if self~atId("continue") then do
    self~next; self~expectOp(";")
    return .CppDir~of("node", "continue")
  end
  if self~atId("switch") then do
    self~next
    self~expectOp("(")
    expr = self~parseExpression
    self~expectOp(")")
    self~expectOp("{")
    cases = .array~new
    do while \self~atOp("}")
      if self~atId("case") then do
        self~next
        value = self~parseExpression
        self~expectOp(":")
      end
      else if self~atId("default") then do
        self~next
        value= .nil
        self~expectOp(":")
      end
      else self~fail("expected case/default")
      stmts = .array~new
      do while \self~atId("case") & \self~atId("default") & \self~atOp("}")
        stmts~append(self~parseStatement)
      end
      cases~append(.CppDir~of("value", value, "stmts", stmts))
    end
    self~expectOp("}")
    return .CppDir~of("node", "switch", "expr", expr, "cases", cases)
  end
  stmt = self~parseSimpleStatement(1)
  return stmt
::method parseSimpleStatement
  use strict arg needSemi
  if self~atId("auto") then do
    save = self~pos
    self~next
    if self~atOp("[") then do
      self~next
      names = .array~new
      do while \self~atOp("]")
        names~append(self~expectId)
        if self~atOp(",") then self~next
      end
      self~expectOp("]")
      self~expectOp("=")
      init = self~parseAssign
      if needSemi then self~expectOp(";")
      return .CppDir~of("node", "structured", "names", names, "init", init)
    end
    self~pos = save
  end
  if self~isTypeStart then do
    save = self~pos
    isStatic = self~atId("static")
    isConstDecl = self~atId("const") | self~atId("constexpr")
    type = self~parseType
    if right(type, 1) = "*" then isConstDecl = 0
    if self~atId("const") then do
      self~next
      isConstDecl = 1
    end
    baseDeclType = type
    if self~atOp("(") then do
      saveFn = self~pos
      self~next
      if self~atOp("*") then do
        self~next
        name = self~expectId
        arrayCount = .nil
        if self~atOp("[") then do
          self~next
          arrayCount = self~parseExpression
          self~expectOp("]")
        end
        self~expectOp(")")
        innerParams = self~parseParams
        init = .nil
        if self~atOp("=") then do
          self~next
          if self~atOp("{") then do
            self~next
            fnItems = .array~new
            do while \self~atOp("}")
              fnItems~append(self~parseAssign)
              if self~atOp(",") then self~next
            end
            self~expectOp("}")
            init = .CppDir~of("node", "initlist", "items", fnItems)
          end
          else init = self~parseAssign
        end
        if arrayCount \= .nil then do
          if init = .nil then init = .CppDir~of("node", "arraysize", "size", arrayCount)
          if needSemi then self~expectOp(";")
          return .CppDir~of("node", "decl", "type", "functionptr[]", "name", name, "init", init, "ctorArgs", .nil, "static", isStatic)
        end
        if needSemi then self~expectOp(";")
        fnType = "functionptr"
        if innerParams~items >= 1 then fnType = "functionptr:" || innerParams[1]["type"]
        return .CppDir~of("node", "decl", "type", fnType, "name", name, "init", init, "ctorArgs", .nil, "static", isStatic)
      end
      self~pos = saveFn
    end
    if self~peek["kind"] = "id" then do
      name = self~next["text"]
      init= .nil
      ctorArgs= .nil
      if self~atOp("=") then do
        self~next
        if self~atOp("{") then do
          self~next
          items = .array~new
          do while \self~atOp("}")
            if self~atOp(".") then do
              self~next
              fieldName = self~expectId
              self~expectOp("=")
              items~append(.CppDir~of("node", "designated", "field", fieldName, "expr", self~parseAssign))
            end
            else items~append(self~parseAssign)
            if self~atOp(",") then self~next
          end
          self~expectOp("}")
          init = .CppDir~of("node", "initlist", "items", items)
        end
        else init = self~parseAssign
      end
      else if self~atOp("(") then do
        ctorArgs = self~parseArgs
      end
      else if self~atOp("{") then do
        self~next
        items = .array~new
        do while \self~atOp("}")
          if self~atOp(".") then do
            self~next
            fieldName = self~expectId
            self~expectOp("=")
            items~append(.CppDir~of("node", "designated", "field", fieldName, "expr", self~parseAssign))
          end
          else items~append(self~parseAssign)
          if self~atOp(",") then self~next
        end
        self~expectOp("}")
        init = .CppDir~of("node", "initlist", "items", items)
      end
      else if self~atOp("[") then do
        self~next
        size = .nil
        if \self~atOp("]") then size = self~parseExpression
        self~expectOp("]")
        type ||= "[]"
        if self~atOp("[") then do
          self~next
          size2 = self~parseExpression
          self~expectOp("]")
          type ||= "[]"
          init = .CppDir~of("node", "arraysize2", "size", size, "size2", size2)
        end
        else init = .CppDir~of("node", "arraysize", "size", size)
        if self~atOp("=") | self~atOp("{") then do
          if self~atOp("=") then self~next
          if self~peek["kind"] = "string" then do
            text = self~next["text"]
            items = .array~new
            do ci = 1 to length(text)
              items~append(.CppDir~of("node", "literal", "type", "int", "value", c2d(substr(text, ci, 1))))
            end
            items~append(.CppDir~of("node", "literal", "type", "int", "value", 0))
            init = .CppDir~of("node", "arrayinit", "size", size, "items", items)
          end
          else do
          self~expectOp("{")
          items = .array~new
          do while \self~atOp("}")
            if self~atOp("{") then do
              self~next
              subItems = .array~new
              do while \self~atOp("}")
                subItems~append(self~parseAssign)
                if self~atOp(",") then self~next
              end
              self~expectOp("}")
              items~append(.CppDir~of("node", "arrayinit", "size", .nil, "items", subItems))
            end
            else items~append(self~parseAssign)
            if self~atOp(",") then self~next
          end
          self~expectOp("}")
          init = .CppDir~of("node", "arrayinit", "size", size, "items", items, "size2", size2)
          end
        end
      end
      decl = .CppDir~of("node", "decl", "type", type, "name", name, "init", init, "ctorArgs", ctorArgs, "static", isStatic, "const", isConstDecl)
      if self~atOp(",") then do
        decls = .array~of(decl)
        do while self~atOp(",")
          self~next
          extraType = baseDeclType
          do while self~atOp("*") | self~atOp("&")
            extraType ||= self~next["text"]
          end
          extraName = self~expectId
          extraInit = .nil
          if self~atOp("[") then do
            self~next
            extraSize = self~parseExpression
            self~expectOp("]")
            extraType ||= "[]"
            extraInit = .CppDir~of("node", "arraysize", "size", extraSize)
          end
          extraCtorArgs = .nil
          if self~atOp("(") then extraCtorArgs = self~parseArgs
          if self~atOp("{") then extraInit = self~parsePrimary
          if self~atOp("=") then do
            self~next
            if extraInit \= .nil, self~atOp("{") then do
              self~next
              items = .array~new
              do while \self~atOp("}")
                if self~atOp(".") then do
                  self~next
                  fieldName = self~expectId
                  self~expectOp("=")
                  items~append(.CppDir~of("node", "designated", "field", fieldName, "expr", self~parseAssign))
                end
                else items~append(self~parseAssign)
                if self~atOp(",") then self~next
              end
              self~expectOp("}")
              extraInit = .CppDir~of("node", "arrayinit", "size", extraSize, "items", items)
            end
            else extraInit = self~parseAssign
          end
          decls~append(.CppDir~of("node", "decl", "type", extraType, "name", extraName, "init", extraInit, "ctorArgs", extraCtorArgs))
        end
        if needSemi then self~expectOp(";")
        return .CppDir~of("node", "block", "stmts", decls, "sameScope", 1)
      end
      if needSemi then self~expectOp(";")
      return decl
    end
    self~pos = save
  end
  expr = self~parseExpression
  if needSemi then self~expectOp(";")
  return .CppDir~of("node", "expr", "expr", expr)
::method parseArgs
  self~expectOp("(")
  args = .array~new
  if \self~atOp(")") then do forever
    args~append(self~parseAssign)
    if self~atOp(",") then do
      self~next
      iterate
    end
    leave
  end
  self~expectOp(")")
  return args
::method parseExpression
  left = self~parseAssign
  do while self~atOp(",")
    self~next
    right = self~parseAssign
    left = .CppDir~of("node", "comma", "left", left, "right", right)
  end
  return left
::method parseAssign
  left = self~parseTernary
  t = self~peek
  if t["kind"] = "op" & wordpos(t["text"], "= += -= *= /= %= <<= >>= &= |= ^=") > 0 then do
    op = self~next["text"]
    right = self~parseAssign
    return .CppDir~of("node", "assign", "op", op, "left", left, "right", right)
  end
  return left
::method parseTernary
  cond = self~parseBinary(1)
  if self~atOp("?") then do
    self~next
    thenExpr = self~parseExpression
    self~expectOp(":")
    elseExpr = self~parseTernary
    return .CppDir~of("node", "ternary", "cond", cond, "then", thenExpr, "else", elseExpr)
  end
  return cond
::method precedence
  use strict arg op
  select
    when op = "||" then return 1
    when op = "&&" then return 2
    when op = "|" then return 3
    when op = "^" then return 4
    when op = "&" then return 5
    when op = "==" | op = "!=" then return 6
    when wordpos(op, "< > <= >=") > 0 then return 7
    when op = "<<" | op = ">>" | op = "<=>" then return 8
    when op = "+" | op = "-" then return 9
    when wordpos(op, "* / %") > 0 then return 10
    otherwise return 0
  end
::method parseBinary
  use strict arg minPrec
  left = self~parseUnary
  do forever
    t = self~peek
    if t["kind"] \= "op" then leave
    prec = self~precedence(t["text"])
    if prec < minPrec | prec = 0 then leave
    op = self~next["text"]
    right = self~parseBinary(prec + 1)
    left = .CppDir~of("node", "binary", "op", op, "left", left, "right", right)
  end
  return left
::method parseUnary
  t = self~peek
  if t["kind"] = "op" & wordpos(t["text"], "- + ! ~ ++ -- * &") > 0 then do
    op = self~next["text"]
    operand = self~parseUnary
    return .CppDir~of("node", "unary", "op", op, "operand", operand)
  end
  if self~atId("sizeof") then do
    self~next
    if self~atOp("(") then do
      self~next
      if self~isTypeStart then do
        type = self~parseType
        if self~atOp("(") then do
          self~next
          self~expectOp("*")
          self~expectOp(")")
          innerParams = self~parseParams
          type = "functionptr"
        end
        self~expectOp(")")
        return .CppDir~of("node", "sizeof", "type", type)
      end
      expr = self~parseExpression
      self~expectOp(")")
      return .CppDir~of("node", "sizeofexpr", "expr", expr)
    end
    expr = self~parseUnary
    return .CppDir~of("node", "sizeofexpr", "expr", expr)
  end
  return self~parsePostfix
::method parsePostfix
  expr = self~parsePrimary
  do forever
    if self~atOp("(") then do
      args = self~parseArgs
      expr = .CppDir~of("node", "call", "callee", expr, "args", args)
      iterate
    end
    if self~atOp("[") then do
      self~next
      index = self~parseExpression
      self~expectOp("]")
      expr = .CppDir~of("node", "index", "object", expr, "index", index)
      iterate
    end
    if self~atOp(".") | self~atOp("->") then do
      op = self~next["text"]
      member = self~expectId
      expr = .CppDir~of("node", "member", "object", expr, "member", member, "arrow", op = "->")
      iterate
    end
    if self~atOp("++") | self~atOp("--") then do
      op = self~next["text"]
      expr = .CppDir~of("node", "postfix", "op", op, "operand", expr)
      iterate
    end
    leave
  end
  return expr
::method templateArgList
  expose tokens pos
  signal on syntax name notTemplateArgs
  args = .array~new
  do while \self~atOp(">")
    if self~peek["kind"] = "int" then args~append(self~next["text"])
    else if self~peek["kind"] = "id", tokens[pos + 1]["text"] = "-" then do
      argName = self~next["text"]
      self~next
      args~append(argName || "-" || self~next["text"])
    end
    else if self~isTypeStart | self~peek["kind"] = "id" then args~append(self~parseType)
    else return .nil
    if self~atOp(",") then self~next
  end
  return args
  notTemplateArgs:
  return .nil
::method parsePrimary
  expose tokens pos
  t = self~next
  if t["text"] = "::" then do
    globalName = self~expectId
    return .CppDir~of("node", "name", "name", "::" || globalName)
  end
  select
    when t["kind"] = "int" then do
        litType = "int"
        if t~hasIndex("litType") then litType = t["litType"]
        return .CppDir~of("node", "literal", "type", litType, "value", t["text"])
      end
    when t["kind"] = "double" then return .CppDir~of("node", "literal", "type", "double", "value", t["text"])
    when t["kind"] = "string" then return .CppDir~of("node", "literal", "type", "string", "value", t["text"])
    when t["kind"] = "char" then return .CppDir~of("node", "literal", "type", "char", "value", c2d(t["text"]))
    when t["kind"] = "id" then do
      if t["text"] = "true" then return .CppDir~of("node", "literal", "type", "bool", "value", 1)
      if t["text"] = "false" then return .CppDir~of("node", "literal", "type", "bool", "value", 0)
      if t["text"] = "nullptr" | t["text"] = "NULL" then return .CppDir~of("node", "literal", "type", "nullptr", "value", 0)
      if t["text"] = "this" then return .CppDir~of("node", "this")
      if t["text"] = "typeid" then do
        self~expectOp("(")
        if self~isTypeStart then do
          save = self~pos
          typeName = self~parseType
          if self~atOp(")") then do
            self~next
            return .CppDir~of("node", "typeidtype", "type", typeName)
          end
          self~pos = save
        end
        operand = self~parseExpression
        self~expectOp(")")
        return .CppDir~of("node", "typeid", "operand", operand)
      end
      if t["text"] = "new" then do
        newType = self~parseType
        newArgs = .array~new
        if right(newType, 1) = "]" then do                   /* the type has taken the [2] with it */
          parse value newType with newType "[" typeSize "]"
          arraySize = .nil; if datatype(typeSize, "W") then arraySize = .CppDir~of("node", "literal", "type", "int", "value", typeSize)
          if self~atOp("(") then do; self~next; self~expectOp(")"); newArgs~append(.CppDir~of("node", "literal", "type", "int", "value", 0)); end
          if self~atOp("{") then do
            self~next
            do while \self~atOp("}")
              newArgs~append(self~parseAssign)
              if self~atOp(",") then self~next
            end
            self~expectOp("}")
          end
          if arraySize \= .nil then return .CppDir~of("node", "newarray", "type", newType, "args", newArgs, "size", arraySize)
        end
        if self~atOp("[") then do
          self~next
          arraySize = self~parseExpression
          self~expectOp("]")
          if self~atOp("{") then do
            self~next
            do while \self~atOp("}")
              newArgs~append(self~parseAssign)
              if self~atOp(",") then self~next
            end
            self~expectOp("}")
          end
          return .CppDir~of("node", "newarray", "type", newType, "args", newArgs, "size", arraySize)
        end
        if self~atOp("(") then do
          self~next
          if \self~atOp(")") then do
            newArgs~append(self~parseAssign)
            do while self~atOp(",")
              self~next
              newArgs~append(self~parseAssign)
            end
          end
          self~expectOp(")")
        end
        return .CppDir~of("node", "new", "type", newType, "args", newArgs)
      end
      if t["text"] = "delete" then do
        whole = 0
        if self~atOp("[") then do
          self~next
          self~expectOp("]")
          whole = 1
        end
        operand = self~parseUnary
        return .CppDir~of("node", "delete", "operand", operand, "whole", whole)
      end
      name = t["text"]
      do while self~atOp("::")
        self~next
        name ||= "::" || self~expectId
      end
      if self~atOp("<") then do
        /* template args in call: name<T>(...) - try, backtrack */
        save = self~pos
        self~next
        /* v32: a < b < t[i] is two comparisons; when what follows the < is
           no list of template arguments, go back and read it as an expression */
        args = self~templateArgList
        ok = (args \= .nil)
        if ok & self~atOp(">") then do
          self~next
          if self~atOp("(") then return .CppDir~of("node", "name", "name", name, "line", t["line"], "templateArgs", args)
          if self~atOp("::") then do
            self~next
            name ||= "::" || self~expectId
            return .CppDir~of("node", "name", "name", name, "line", t["line"], "templateArgs", args)
          end
          if pos("_v", name) > 0 | pos("is_", name) > 0 then return .CppDir~of("node", "name", "name", name, "line", t["line"], "templateArgs", args)
          if self~atOp("{") then do
            self~next
            aggArgs = .array~new
            do while \self~atOp("}")
              aggArgs~append(self~parseAssign)
              if self~atOp(",") then self~next
            end
            self~expectOp("}")
            return .CppDir~of("node", "aggregate", "type", name || "<" || args[1] || ">", "args", aggArgs)
          end
        end
        self~pos = save
      end
      if self~atOp("{"), self~knownTypes~hasIndex(name) then do
        self~next
        aggArgs = .array~new
        do while \self~atOp("}")
          aggArgs~append(self~parseAssign)
          if self~atOp(",") then self~next
        end
        self~expectOp("}")
        return .CppDir~of("node", "aggregate", "type", name, "args", aggArgs)
      end
      return .CppDir~of("node", "name", "name", name, "line", t["line"])
    end
    when t["kind"] = "op" & t["text"] = "{" then do
      initItems = .array~new
      do while \self~atOp("}")
        initItems~append(self~parseAssign)
        if self~atOp(",") then self~next
      end
      self~expectOp("}")
      return .CppDir~of("node", "initlist", "items", initItems)
    end
    when t["kind"] = "op" & t["text"] = "[" then do
      captures = .array~new
      captureAll = ""
      do while \self~atOp("]")
        if self~atOp("&") then do
          self~next
          if self~peek["kind"] = "id" then captures~append(.CppDir~of("name", self~next["text"], "byRef", 1))
          else captureAll = "&"
        end
        else if self~atOp("=") then do
          self~next
          captureAll = "="
        end
        else do
          capName = self~expectId
          if self~atOp("=") then do
            self~next
            captures~append(.CppDir~of("name", capName, "byRef", 0, "init", self~parseAssign))
          end
          else captures~append(.CppDir~of("name", capName, "byRef", 0))
        end
        if self~atOp(",") then self~next
      end
      self~expectOp("]")
      params = .array~new
      if self~atOp("(") then params = self~parseParams
      if self~atId("mutable") then self~next
      if self~atOp("->") then do
        self~next
        self~parseType
      end
      body = self~parseBlock
      return .CppDir~of("node", "lambda", "captures", captures, "captureAll", captureAll, "params", params, "body", body)
    end
    when t["kind"] = "op" & t["text"] = "(" then do
      saveFold = self~pos
      if self~peek["kind"] = "id" then do
        packName = self~next["text"]
        if self~atOp("+") | self~atOp("*") then do
          foldOp = self~next["text"]
          if self~atOp("...") then do
            self~next
            foldInit = .nil
            if self~atOp(foldOp) then do
              self~next
              foldInit = self~parseAssign
            end
            self~expectOp(")")
            return .CppDir~of("node", "fold", "name", packName, "op", foldOp, "init", foldInit)
          end
        end
      end
      self~pos = saveFold
      if self~isTypeStart then do
        save = self~pos
        type = self~parseType
        if self~atOp("(") then do
          self~next
          self~expectOp("*")
          self~expectOp(")")
          innerParams = self~parseParams
          type = "functionptr"
        end
        if self~atOp(")") then do
          self~next
          operand = self~parseUnary
          return .CppDir~of("node", "cast", "type", type, "operand", operand)
        end
        self~pos = save
      end
      expr = self~parseExpression
      self~expectOp(")")
      return expr
    end
    otherwise self~fail("unexpected" t["text"])
  end

::class CppScope public
::constant module_version "32.0"
::constant module_lastChanged "2026-12-24"
::attribute vars
::attribute parent
::attribute order
::attribute refs                           /* names that are references */
::method init
  expose vars parent order refs
  refs = .directory~new
  use arg parent
  vars = .directory~new
  order = .array~new
  return self
::method lookup
  expose vars parent
  use strict arg name
  if vars~hasIndex(name) then return vars[name]
  if parent \= .nil then return parent~lookup(name)
  return .nil
::method define
  expose vars order
  use strict arg name, value
  if \vars~hasIndex(name) then order~append(name)
  vars[name] = value
  return value

::class CppEngine public
::constant module_version "32.0"
::constant module_lastChanged "2026-12-24"
::attribute functions
::attribute classes
::attribute globals
::attribute output
::attribute input
::attribute inputPos
::attribute steps
::attribute stepLimit
::attribute trace
::attribute traceEnabled
::attribute dummyApi
::attribute faultAtStep
::attribute faultKind
::attribute pendingThrow
::attribute pendingTemplateArgs
::attribute writeLedger
::attribute methodStack
::attribute sinks
::attribute callDepth
::attribute heap
::attribute threadCount
::attribute lastWriterByWhere
::attribute eventId
::attribute statics
::attribute dummyFiles
::attribute formatWidth
::attribute formatPrecision
::attribute formatFixed
::attribute modifiedNames
::attribute generatorValues
::attribute recording
::attribute snapshots
::attribute readLedger
::attribute overrides
::attribute currentLine
::attribute stopAt
::attribute allocCount
::attribute failAllocAt
::attribute formatBase
::attribute formatFill
::attribute frameScopes
::attribute activeScopes
::attribute digester
::attribute formatBool
::attribute formatAlign
::attribute formatUpper
::attribute currentException
::attribute currentNamespace
::attribute currentDtorClass
::attribute staticDepth
::attribute bindingStack
::attribute pendingBindings
::attribute phaseObject                    /* the object being made or destroyed */
::attribute preserveReturn
::method init
  expose functions classes globals output input inputPos steps stepLimit trace traceEnabled dummyApi faultAtStep faultKind pendingThrow writeLedger methodStack sinks callDepth heap threadCount lastWriterByWhere eventId statics dummyFiles formatWidth formatPrecision formatFixed modifiedNames generatorValues pendingTemplateArgs recording snapshots readLedger overrides currentLine stopAt allocCount failAllocAt formatBase formatFill frameScopes activeScopes digester formatBool formatAlign formatUpper currentException currentNamespace
  functions = .directory~new
  classes = .directory~new
  globals = .CppScope~new(.nil)
  output = ""
  input = ""
  inputPos = 1
  steps = 0
  stepLimit = 10000000
  trace = .array~new
  traceEnabled = 0
  dummyApi = .directory~new
  faultAtStep = 0
  faultKind = ""
  pendingThrow = .nil
  pendingTemplateArgs = .nil
  writeLedger = .array~new
  methodStack = .array~new
  sinks = .directory~new
  callDepth = 0
  heap = .directory~new
  threadCount = 0
  lastWriterByWhere = .directory~new
  eventId = 0
  statics = .directory~new
  dummyFiles = .directory~new
  formatWidth = 0
  formatPrecision = 6
  formatFixed = 0
  modifiedNames = .directory~new
  generatorValues = .array~new
  recording = 0
  snapshots = .array~new
  readLedger = .array~new
  overrides = .directory~new
  currentLine = 0
  stopAt = 0
  allocCount = 0
  failAllocAt = 0
  formatBase = 10
  formatFill = " "
  frameScopes = .array~new
  activeScopes = .array~new
  digester = .nil
  self~bindingStack = .array~new
  self~pendingBindings = .nil
  formatBool = 0
  formatAlign = "right"
  formatUpper = 0
  return self
::method raceReport
  /* Happens-before: a thread's interval is [CREATE, JOIN] in ledger
     order. Two thread writes to one location race only if their
     intervals overlap; sequential create/join pairs are ordered.
     Atomics excluded. */
  expose writeLedger
  createAt = .directory~new
  joinAt = .directory~new
  position = 0
  do entry over writeLedger
    position += 1
    if entry["category"] = "CREATE" then createAt[entry["where"]] = position
    if entry["category"] = "JOIN" then joinAt[entry["where"]] = position
  end
  writersByWhere = .directory~new
  do entry over writeLedger
    if entry["category"] = "WRITE", left(entry["writer"], 7) = "thread:" then do
      where = entry["where"]
      if right(where, 7) = ":atomic" then iterate
      if \writersByWhere~hasIndex(where) then writersByWhere[where] = .directory~new
      writersByWhere[where][entry["writer"]] = 1
    end
  end
  races = .array~new
  do where over writersByWhere
    writerNames = .array~new
    do writerName over writersByWhere[where]
      writerNames~append(writerName)
    end
    raceFound = 0
    do i = 1 to writerNames~items
      do j = i + 1 to writerNames~items
        a = writerNames[i]
        b = writerNames[j]
        aCreate = 0
        aJoin = 999999999
        bCreate = 0
        bJoin = 999999999
        if createAt~hasIndex(a) then aCreate = createAt[a]
        if joinAt~hasIndex(a) then aJoin = joinAt[a]
        if createAt~hasIndex(b) then bCreate = createAt[b]
        if joinAt~hasIndex(b) then bJoin = joinAt[b]
        if aCreate < bJoin & bCreate < aJoin then raceFound = 1
      end
    end
    if raceFound then races~append(.CppDir~of("where", where, "writers", writerNames~items))
  end
  return races
::method registerSink
  /* pen-test sink: dummy api name/arg index/kind command|sql|path|format|html */
  expose sinks
  use strict arg name, argIndex, kind
  sinks[name] = .CppDir~of("arg", argIndex, "kind", kind)
  return self
::method recordWrite
  expose writeLedger methodStack steps lastWriterByWhere eventId statics dummyFiles formatWidth formatPrecision formatFixed modifiedNames generatorValues pendingTemplateArgs recording snapshots readLedger overrides currentLine stopAt allocCount failAllocAt formatBase formatFill frameScopes activeScopes digester formatBool formatAlign formatUpper currentException
  use strict arg where, oldValue, newValue
  writer = "main"
  if methodStack~items > 0 then writer = methodStack[methodStack~items]
  if left(newValue~type, 7) = "atomic<" then where ||= ":atomic"
  eventId += 1
  previousWriter = ""
  if lastWriterByWhere~hasIndex(where) then previousWriter = lastWriterByWhere[where]
  writeLedger~append(.CppDir~of("id", eventId, "step", steps, "writer", writer, "where", where, -
    "old", oldValue, "new", newValue~toString, "tainted", newValue~tainted, -
    "previousWriter", previousWriter, "category", "WRITE", "line", currentLine))
  lastWriterByWhere[where] = writer || "#" || eventId
  newValue~lastWriter = writer
  return self
::method writesTo
  expose writeLedger
  use strict arg where
  found = .array~new
  do entry over writeLedger
    if entry["where"] = where then found~append(entry)
  end
  return found
::method registerDummy
  /* dummy API: name/arity -> CppValue to return, or "FAIL" to throw */
  expose dummyApi
  use strict arg name, arity, result
  dummyApi[name || "/" || arity] = result
  return self
::method injectFaultAt
  expose faultAtStep faultKind pendingThrow writeLedger methodStack sinks callDepth heap threadCount lastWriterByWhere eventId statics dummyFiles formatWidth formatPrecision formatFixed modifiedNames generatorValues pendingTemplateArgs recording snapshots readLedger overrides currentLine stopAt allocCount failAllocAt formatBase formatFill frameScopes activeScopes digester formatBool formatAlign formatUpper currentException
  use strict arg step, kind = "throw"
  faultAtStep = step
  faultKind = kind
  return self
::method injectAllocationFailure
  use strict arg ordinal
  self~failAllocAt = ordinal
  return self
::method runTo
  use arg source, stopStep, inputText, overrideDir
  if arg(3, "O") then inputText = ""
  if arg(4, "O") then overrideDir = .directory~new
  self~stopAt = stopStep
  session = self~recordSession(source, inputText, overrideDir)
  self~stopAt = 0
  return session

::method freezeSession
  use strict arg session
  lines = .array~new
  lines~append("schema rexxmas-cpp-freeze/1")
  lines~append("status" session["status"])
  lines~append("steps" session["steps"])
  lines~append("output-hex" c2x(session["output"]))
  do snap over session["snapshots"]
    lines~append("snapshot" snap["step"] snap["line"] snap["function"] snap["node"])
    vars = snap["variables"]
    do varName over vars
      lines~append("variable" snap["step"] vars[varName]["function"] varName vars[varName]["type"] vars[varName]["initialized"] c2x(vars[varName]["value"]) c2x(vars[varName]["fields"]))
    end
  end
  do entry over session["writes"]
    lines~append("write" entry["id"] entry["step"] entry["line"] entry["category"] entry["writer"] entry["where"] c2x(entry["old"]) c2x(entry["new"]))
  end
  do entry over session["reads"]
    lines~append("read" entry["step"] entry["line"] entry["where"] c2x(entry["value"]))
  end
  body = ""
  do line over lines
    body ||= line || "0a"x
  end
  return body || "sha256" self~sha256Hex(body) || "0a"x
::method thawSession
  use strict arg frozen
  digestPos = lastpos("0a"x || "sha256 ", frozen)
  if digestPos = 0 then raise syntax 93.900 additional ("freeze refused: no digest")
  body = left(frozen, digestPos)
  claimed = strip(substr(frozen, digestPos + 8), "B", "20090a0d"x)
  if self~sha256Hex(body) \= claimed then ,
    raise syntax 93.900 additional ("freeze refused: digest mismatch - altered or incomplete")
  if pos("schema rexxmas-cpp-freeze/1", body) = 0 then ,
    raise syntax 93.900 additional ("freeze refused: unknown schema")
  status = ""
  steps = 0
  outputText = ""
  snapshots = 0
  writes = 0
  reads = 0
  do line over body~makeArray("0a"x)
    parse var line kind rest
    select
      when kind = "status" then status = rest
      when kind = "steps" then steps = rest
      when kind = "output-hex" then outputText = x2c(rest)
      when kind = "snapshot" then snapshots += 1
      when kind = "write" then writes += 1
      when kind = "read" then reads += 1
      otherwise nop
    end
  end
  return .CppDir~of("status", status, "steps", steps, "output", outputText, -
    "snapshots", snapshots, "writes", writes, "reads", reads, "digest", claimed)
::method stateAt
  use strict arg session, stepWanted
  do snap over session["snapshots"]
    if snap["step"] = stepWanted then return snap
  end
  raise syntax 93.900 additional ("no snapshot at step" stepWanted)
::method recordSession
  use arg source, inputText, overrideDir
  if arg(2, "O") then inputText = ""
  if arg(3, "O") then overrideDir = .directory~new
  self~recording = 1
  self~steps = 0
  self~writeLedger = .array~new
  self~snapshots = .array~new
  self~readLedger = .array~new
  self~overrides = overrideDir
  signal on syntax name sessionStopped
  runValue = self~run(source, inputText)
  signal off syntax
  self~recording = 0
  return .CppDir~of("status", "finished", "returnValue", runValue, "output", self~output, "steps", self~steps, -
    "snapshots", self~snapshots, "writes", self~writeLedger, "reads", self~readLedger)
  sessionStopped:
    self~recording = 0
    stopMessage = condition("O")~message
    if pos("CPP_STOP", stopMessage) > 0 then ,
      return .CppDir~of("status", "stopped", "step", self~steps, "line", self~currentLine, -
        "output", self~output, "steps", self~steps, "snapshots", self~snapshots, -
        "writes", self~writeLedger, "reads", self~readLedger)
    refusalCode = "REFUSED"
    if pos("division by zero", stopMessage) > 0 then refusalCode = "UB_DIVISION"
    else if pos("out of bounds", stopMessage) > 0 then refusalCode = "OUT_OF_BOUNDS"
    else if pos("uninitialized", stopMessage) > 0 then refusalCode = "UNINITIALIZED"
    else if pos("null", stopMessage) > 0 then refusalCode = "NULL_POINTER"
    else if pos("dangling", stopMessage) > 0 | pos("use after free", stopMessage) > 0 then refusalCode = "DANGLING"
    else if pos("overflow", stopMessage) > 0 then refusalCode = "UB_OVERFLOW"
    else if pos("override refused", stopMessage) > 0 then refusalCode = "OVERRIDE_REFUSED"
    else if pos("parse error", stopMessage) > 0 then refusalCode = "PARSE"
    else if pos("step limit", stopMessage) > 0 then refusalCode = "LIMIT_STEPS"
    else if pos("tainted", stopMessage) > 0 then refusalCode = "TAINT"
    return .CppDir~of("status", "refused", "code", refusalCode, "line", self~currentLine, -
      "sentence", stopMessage, "output", self~output, "steps", self~steps, -
      "snapshots", self~snapshots, "writes", self~writeLedger, "reads", self~readLedger)
::method snapshotVariables
  use arg scope, functionName
  if arg(2, "O") then functionName = "main"
  vars = .directory~new
  chain = .array~new
  cursor = scope
  do while cursor \= .nil
    chain~append(cursor)
    cursor = cursor~parent
  end
  frames = .array~new
  do frame over self~frameScopes
    frames~append(frame)
  end
  do frame over self~activeScopes
    frames~append(frame)
  end
  if frames~items = 0 then frames~append(.CppDir~of("function", functionName, "scope", scope))
  do frame over frames
    frameChain = .array~of(frame["scope"])
    do ci = frameChain~items to 1 by -1
      do varName over frameChain[ci]~vars
        cell = frameChain[ci]~vars[varName]
        if cell~isA(.CppValue) then do
          fieldText = ""
          if cell~value~isA(.CppObject) then do
            do fieldName over cell~value~fields
              fieldText ||= fieldName || "=" || cell~value~fields[fieldName]~toString || " "
            end
          end
          valueText = cell~toString
          if cell~value~isA(.Array) then do
            valueText = "["
            do elem over cell~value
              if elem~isA(.CppValue) then valueText ||= elem~toString || " "
            end
            valueText = strip(valueText) || "]"
          end
          entry = .CppDir~of("function", frame["function"], "name", varName, "type", cell~type, -
            "value", valueText, "initialized", cell~initialized, "lastWriter", cell~lastWriter, "fields", strip(fieldText))
          vars[frame["function"] || ":" || varName] = entry
          if frame["function"] = functionName then vars[varName] = entry
        end
      end
    end
  end
  return vars
::method snapshotFrames
  frames = .array~new
  do depth = 1 to self~frameScopes~items
    frame = self~frameScopes[depth]
    vars = .directory~new
    scopes = .array~of(frame["scope"])
    do active over self~activeScopes
      if active~hasIndex("depth"), active["depth"] = depth then scopes~append(active["scope"])
    end
    do frameScope over scopes
      do varName over frameScope~vars
        cell = frameScope~vars[varName]
        if cell~isA(.CppValue) then do
          valueText = cell~toString
          if cell~value~isA(.Array) then do
            valueText = "["
            do elem over cell~value
              if elem~isA(.CppValue) then valueText ||= elem~toString || " "
            end
            valueText = strip(valueText) || "]"
          end
          fieldDir = .directory~new
          if cell~value~isA(.CppObject) then do
            do fieldName over cell~value~fields
              fieldCell = cell~value~fields[fieldName]
              fieldDir[fieldName] = .CppDir~of("name", fieldName, "type", fieldCell~type, "value", fieldCell~toString, "initialized", fieldCell~initialized)
            end
          end
          vars[varName] = .CppDir~of("function", frame["function"], "name", varName, "type", cell~type, -
            "value", valueText, "initialized", cell~initialized, "lastWriter", cell~lastWriter, "fields", fieldDir)
        end
      end
    end
    frames~append(.CppDir~of("function", frame["function"], "depth", depth, "variables", vars))
  end
  return frames
::method run
  expose output functions classes globals steps
  numeric digits 40
  use strict arg source, inputText = ""
  functions = .directory~new
  classes = .directory~new
  globals = .CppScope~new(.nil)
  output = ""
  steps = 0; self~staticDepth = 0
  self~input = inputText
  source = self~preprocess(source)
  tokens = .CppLexer~tokenize(source)
  parser = .CppParser~new(tokens)
  decls = parser~parseProgram
  do d over decls
    self~registerDecl(d, "")
  end
  result = self~callFunction("main", .array~new, .nil)
  return result
::method preprocess
  use strict arg source
  lines = source~makeArray("0a"x)
  out = ""
  macros = .directory~new
  fnMacros = .directory~new
  condStack = .array~new
  active = 1
  do line over lines
    trimmed = strip(line)
    if left(trimmed, 6) = "#ifdef" | left(trimmed, 7) = "#ifndef" then do
      negate = left(trimmed, 7) = "#ifndef"
      parse var trimmed . name .
      defined = macros~hasIndex(name) | fnMacros~hasIndex(name)
      if negate then defined = \defined
      condStack~append(.CppDir~of("parent", active, "taken", defined))
      active = active & defined
      out ||= "0a"x
      iterate
    end
    if left(trimmed, 3) = "#if" & left(trimmed, 6) \= "#ifdef" then do
      expr = strip(substr(trimmed, 4))
      if left(expr, 8) = "defined(" then do
        parse var expr "defined(" defName ")"
        if macros~hasIndex(defName) | fnMacros~hasIndex(defName) then expr = "1"
        else expr = "0"
      end
      do name over macros
        expr = self~expandMacro(expr, name, macros[name])
      end
      value = 0
      if datatype(expr, "N") then value = expr + 0
      condStack~append(.CppDir~of("parent", active, "taken", value \= 0))
      active = active & (value \= 0)
      out ||= "0a"x
      iterate
    end
    if left(trimmed, 5) = "#else" then do
      top = condStack[condStack~items]
      active = top["parent"] & \top["taken"]
      top["taken"] = 1
      out ||= "0a"x
      iterate
    end
    if left(trimmed, 6) = "#endif" then do
      top = condStack[condStack~items]
      condStack~delete(condStack~items)
      active = top["parent"]
      out ||= "0a"x
      iterate
    end
    if \active then do
      out ||= "0a"x
      iterate
    end
    if left(trimmed, 8) = "#include" then do
      out ||= "0a"x
      iterate
    end
    if left(trimmed, 7) = "#define" then do
      rest = strip(substr(trimmed, 8))
      parse var rest name value
      if pos("(", name) > 0 then do
        parse var name fnName "(" params ")"
        fnMacros[fnName] = .CppDir~of("params", params~makeArray(","), "body", strip(value))
      end
      else macros[name] = strip(value)
      out ||= "0a"x
      iterate
    end
    if left(trimmed, 6) = "#undef" then do
      rest = strip(substr(trimmed, 7))
      parse var rest name .
      macros~remove(name)
      fnMacros~remove(name)
      out ||= "0a"x
      iterate
    end
    if left(trimmed, 1) = "#" then do
      out ||= "0a"x
      iterate
    end
    do 10
      changed = 0
      do name over fnMacros
        expanded = self~expandFnMacro(line, name, fnMacros[name])
        if expanded \= line then changed = 1
        line = expanded
      end
      do name over macros
        expanded = self~expandMacro(line, name, macros[name])
        if expanded \= line then changed = 1
        line = expanded
      end
      if \changed then leave
    end
    out ||= line || "0a"x
  end
  return out
::method expandFnMacro
  use strict arg line, name, macro
  out = ""
  i = 1
  do while i <= length(line)
    if substr(line, i, length(name)) = name, substr(line, i + length(name), 1) = "(" then do
      depth = 0
      j = i + length(name)
      argText = ""
      do while j <= length(line)
        ch = substr(line, j, 1)
        if ch = "(" then depth += 1
        if ch = ")" then depth -= 1
        if depth = 0 then leave
        if depth > 1 | ch \= "(" then argText ||= ch
        j += 1
      end
      args = argText~makeArray(",")
      body = macro["body"]
      do pi = 1 to macro["params"]~items
        param = strip(macro["params"][pi])
        arg = ""
        if pi <= args~items then arg = strip(args[pi])
        body = self~expandMacro(body, param, "(" || arg || ")")
      end
      out ||= body
      i = j + 1
      iterate
    end
    out ||= substr(line, i, 1)
    i += 1
  end
  return out
::method expandMacro
  use strict arg line, name, value
  out = ""
  i = 1
  do while i <= length(line)
    if substr(line, i, length(name)) = name then do
      before = ""
      if i > 1 then before = substr(line, i - 1, 1)
      after = substr(line, i + length(name), 1)
      if pos(before, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 & ,
         pos(after, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0 then do
        out ||= value
        i += length(name)
        iterate
      end
    end
    out ||= substr(line, i, 1)
    i += 1
  end
  return out
::method registerDecl
  expose functions classes globals
  use strict arg decl, prefix
  select
    when decl["node"] = "function" then do
      decl["namespace"] = prefix
      key = prefix || decl["name"] || "/" || decl["params"]~items
      if \functions~hasIndex(key) then functions[key] = .array~new
      functions[key]~append(decl)
    end
    when decl["node"] = "class" then classes[decl["name"]] = decl
    when decl["node"] = "namespace" then do
      do d over decl["body"]
        if decl["name"] = "" then self~registerDecl(d, prefix)
        else self~registerDecl(d, prefix || decl["name"] || "::")
      end
    end
    when decl["node"] = "staticmember" then do
      value = self~defaultValue(decl["type"])
      if decl["init"] \= .nil then value = self~convert(self~eval(decl["init"], globals, .nil), decl["type"])
      globals~define(decl["class"] || "::" || decl["member"], value)
    end
    when decl["node"] = "global" then do
      if decl~hasIndex("arraySize"), decl["arraySize"] \= .nil then do
        size = self~eval(decl["arraySize"], globals, .nil)~value
        cells = .array~new
        if decl~hasIndex("arraySize2"), decl["arraySize2"] \= .nil then do
          size2 = self~eval(decl["arraySize2"], globals, .nil)~value
          do i = 1 to size
            row = .array~new
            do j = 1 to size2
              row~append(self~defaultValue(decl["type"]))
            end
            cells~append(.CppValue~new(decl["type"] || "[]", row))
          end
          globals~define(prefix || decl["name"], .CppValue~new(decl["type"] || "[][]", cells))
        end
        else do
          do i = 1 to size
            cells~append(self~defaultValue(decl["type"]))
          end
          globals~define(prefix || decl["name"], .CppValue~new(decl["type"] || "[]", cells))
        end
      end
      else if self~classes~hasIndex(decl["type"]) then do
        object = self~construct(decl["type"], .array~new)
        do fieldName over object~value~fields
          object~value~fields[fieldName]~initialized = 1
        end
        globals~define(prefix || decl["name"], object)
      end
      else do
        value = self~defaultValue(decl["type"])
        if decl["init"] \= .nil then value = self~eval(decl["init"], globals, .nil)
        globals~define(prefix || decl["name"], self~convert(value, decl["type"]))
      end
    end
    when decl["node"] = "enum" then do
      do entry over decl["values"]
        globals~define(entry["name"], .CppValue~new(decl["name"], entry["value"]))
        globals~define(decl["name"] || "::" || entry["name"], .CppValue~new(decl["name"], entry["value"]))
      end
    end
    otherwise nop
  end
::method defaultValue
  expose classes
  use strict arg type
  type = self~boundType(type)
  select
    when wordpos(type, "int size_t unsigned short") > 0 | type = "long" | type = "long long" | type = "unsigned long" | type = "unsigned short" | type = "unsigned char" | type = "signed char" then return .CppValue~new(type, 0)
    when type = "double" | type = "float" then return .CppValue~new(type, 0)
    when type = "bool" then return .CppValue~new("bool", 0)
    when type = "string" then return .CppValue~new("string", "")
    when type = "char" then return .CppValue~new("char", "00"x)
    when left(type, 7) = "vector<" | left(type, 15) = "inplace_vector<" | left(type, 5) = "hive<" | left(type, 5) = "simd<" then return .CppValue~new(type, .array~new)
    when left(type, 4) = "map<" | left(type, 14) = "unordered_map<" | left(type, 9) = "flat_map<" then return .CppValue~new(type, .directory~new)
    when left(type, 6) = "deque<" | left(type, 5) = "list<" then return .CppValue~new(type, .array~new)
    when left(type, 9) = "function<" then return .CppValue~new(type, .nil)
    when left(type, 8) = "variant<" then return .CppValue~new(type, .nil)
    when type = "any" then return .CppValue~new("any", .nil)
    when left(type, 15) = "priority_queue<" | left(type, 6) = "stack<" | left(type, 6) = "queue<" then return .CppValue~new(type, .array~new)
    when left(type, 7) = "bitset<" then return .CppValue~new(type, 0)
    when left(type, 8) = "complex<" then return .CppValue~new(type, .array~of(.CppValue~new("double", 0), .CppValue~new("double", 0)))
    when left(type, 7) = "future<" then return .CppValue~new(type, .nil)
    when type = "regex" then return .CppValue~new("regex", "")
    when left(type, 4) = "set<" then return .CppValue~new(type, .directory~new)
    when left(type, 11) = "unique_ptr<" | left(type, 11) = "shared_ptr<" then return .CppValue~new(type, .nil)
    when type = "mutex" then return .CppValue~new("mutex", .CppDir~of("locked", 0, "owner", ""))
    when type = "stringstream" | type = "ostringstream" | type = "istringstream" then return .CppValue~new("stringstream", "")
    when type = "thread" then return .CppValue~new("thread", .nil)
    when left(type, 14) = "unordered_set<" | left(type, 4) = "set<" | left(type, 4) = "map<" then return .CppValue~new(type, .directory~new)
    when left(type, 9) = "optional<" then return .CppValue~new(type, .nil)
    when left(type, 7) = "atomic<" then return .CppValue~new(type, 0)
    when left(type, 5) = "pair<" | left(type, 6) = "tuple<" then return .CppValue~new(type, .array~new)
    when type = "functionptr[]" then do
      slots = .array~new
      do i = 1 to 8
        slots~append(.CppValue~new("functionptr", .nil))
      end
      return .CppValue~new(type, slots)
    end
    when right(type, 2) = "[]" then return .CppValue~new(type, .array~new)
    when right(type, 1) = "*" then return .CppValue~new(type, .nil)
    when classes~hasIndex(type) then return self~construct(type, .array~new)
    otherwise return .CppValue~new(type, 0)
  end
::method construct
  expose classes
  use strict arg className, args, bare = 0       /* bare: the members, and no constructor yet */
  decl = classes[className]
  if decl = .nil, pos("<", className) > 0 then do
    baseName = left(className, pos("<", className) - 1)
    decl = classes[baseName]
    if decl \= .nil then do
      /* instantiate: substitute template param types in fields */
      inst = .CppDir~of("node", "class", "kind", decl["kind"], "name", className, "members", decl["members"], "base", decl["base"])
      classes[className] = inst
      decl = inst
    end
  end
  if decl = .nil then raise syntax 93.900 additional ("unknown class" className)
  object = .CppObject~new(className)
  if pos("<", className) > 0 then object~typeBindings = self~classBindings(className)
  if decl["base"] \= "", classes~hasIndex(decl["base"]) then do
    baseValue = self~construct(decl["base"], .array~new, 1)
    do fieldName over baseValue~value~fields
      object~fields[fieldName] = baseValue~value~fields[fieldName]
    end
  end
  do m over decl["members"]
    if m["node"] = "field", \(m~hasIndex("static") & m["static"]) then do
      if decl["kind"] = "union" then do
        if object~fields~items = 0 then do
          shared = .CppValue~new("int", 0)
          shared~initialized = 0
          object~fields[m["name"]] = shared
        end
        else do
          do existingName over object~fields
            object~fields[m["name"]] = object~fields[existingName]
            leave
          end
        end
      end
      else if right(m["type"], 2) = "[]" then do
        elemType = left(m["type"], length(m["type"]) - 2)
        size = 0
        if m["type"] = "functionptr[]" then size = 8
        if m~hasIndex("arraySize"), m["arraySize"] \= .nil then do
          if m["arraySize"]~hasIndex("value"), datatype(m["arraySize"]["value"], "N") then size = m["arraySize"]["value"]
          else if m["arraySize"]["node"] = "name" then size = self~globals~lookup(m["arraySize"]["name"])~value
        end
        cells = .array~new
        do ci = 1 to size
          if right(elemType, 2) = "[]", m~hasIndex("arraySize2"), m["arraySize2"] \= .nil then do
            row = .array~new
            do rj = 1 to m["arraySize2"]["value"]
              cell = self~defaultValue(left(elemType, length(elemType) - 2))
              cell~initialized = 0
              row~append(cell)
            end
            cells~append(.CppValue~new(elemType, row))
          end
          else do
            cell = self~defaultValue(elemType)
            cell~initialized = 0
            cells~append(cell)
          end
        end
        object~fields[m["name"]] = .CppValue~new(m["type"], cells)
      end
      else do
        if classes~hasIndex(m["type"]) then value = self~construct(m["type"], .array~new, 1)   /* its constructor comes with ours */
        else value = self~defaultValue(m["type"])
        if wordpos(m["type"], "int long double float bool char") > 0 then value~initialized = 0
        object~fields[m["name"]] = value
      end
    end
  end
  do m over decl["members"]
    if m["node"] = "field", m["init"] \= .nil then do
      scope = .CppScope~new(self~globals)
      if m["init"]~hasIndex("braced"), m["init"]["node"] = "initlist" then object~fields[m["name"]] = self~bracedMember(m, scope, object)
      else object~fields[m["name"]] = self~convert(self~eval(m["init"], scope, object), m["type"])
    end
  end
  if bare then return .CppValue~new(className, object)
  if args~items = 1, args[1]~value~isA(.CppObject) then do
    do fieldName over args[1]~value~fields
      if object~fields~hasIndex(fieldName) then object~fields[fieldName] = args[1]~value~fields[fieldName]~copy
    end
  end
  self~initialise(className, args, object)
  return .CppValue~new(className, object)
::method fitness                           /* how well do these parameters take these arguments? */
  use strict arg params, args
  score = 0
  do ai = 1 to min(args~items, params~items)
    pType = strip(strip(params[ai]["type"], "T", "&")); aType = args[ai]~type
    isObject = args[ai]~value~isA(.CppObject) & \pos("pair", aType) = 1
    whole = "|bool|char|signed char|unsigned char|short|unsigned short|int|unsigned|long|unsigned long|long long|size_t|"
    select
      when aType = "string" & args[ai]~isLiteral then do
        if pType = "char*" then score += 4; else if pType = "string" | pType = "string_view" then score += 2; else if pType = "auto" then score += 1; else score -= 20
      end
      when pType = aType then score += 4
      when isObject \= self~classes~hasIndex(pType) then score -= 9
      when (pType = "string") \= (aType = "string" | aType = "char*") then score -= 9
      when pos("|"pType"|", whole) > 0 & pos("|"aType"|", whole) > 0 then do
        if pType = "int", self~promotedType(aType) = "int" then score += 3; else score += 1
      end
      when pType = "double" & aType = "float" then score += 3
      when pType = "double" | pType = "float" then score += 1
      otherwise nop
    end
  end
  return score
::method hasConstructor
  use strict arg className
  if \self~classes~hasIndex(className) then return 0
  do m over self~classes[className]["members"]; if m["node"] = "ctor" then return 1; end
  return 0
::method initialise                        /* the constructor of this class, and those above it, on this object */
  use strict arg className, args, object
  if \self~classes~hasIndex(className) then return
  decl = self~classes[className]; chosen = .nil; best = -1
  do m over decl["members"]
    if m["node"] \= "ctor" then iterate
    if m["params"]~items < args~items then iterate
    fits = 1
    do pi = args~items + 1 to m["params"]~items; if m["params"][pi]["default"] = .nil then fits = 0; end
    if \fits then iterate
    score = self~fitness(m["params"], args)
    if score > best | chosen = .nil then do; best = score; chosen = m; end
  end
  if chosen = .nil then do
    if decl["base"] \= "" then self~initialise(decl["base"], args, object)      /* its own does nothing, or is inherited */
    do m over decl["members"]
      if m["node"] = "field", m["init"] = .nil, self~classes~hasIndex(m["type"]), \(m~hasIndex("static") & m["static"]) then self~initialise(m["type"], .array~new, object~fields[m["name"]]~value)
    end
    return
  end
  self~invoke(chosen, args, object)
::method memberValue                       /* a value as a member of that type takes it */
  use strict arg value, type
  if right(type, 1) = "&" then return value
  if right(type, 1) = "]" | type = "auto" then return value~copy
  return self~convert(value, type)~copy
::method bitsOf                            /* the width of a member that is a bit field, or 0 */
  use strict arg node, scope, thisObject
  object = self~eval(node["object"], scope, thisObject)
  if right(object~type, 1) = "*" then object = object~value["holder"][object~value["key"]]
  if \object~value~isA(.CppObject) then return 0
  if \self~classes~hasIndex(object~value~className) then return 0
  do m over self~classes[object~value~className]["members"]
    if m["node"] = "field", m["name"] = node["member"], m~hasIndex("bits") then return m["bits"]
  end
  return 0
::method fieldType                         /* of a member, here or above */
  use strict arg className, name
  do while className \= ""
    if \self~classes~hasIndex(className) then return ""
    do m over self~classes[className]["members"]; if m["node"] = "field", m["name"] = name then return m["type"]; end
    className = self~classes[className]["base"]
  end
  return ""
::method flatArgs                          /* what stands between the ( and ) of an initialiser */
  use strict arg node
  list = .array~new
  if node = .nil then return list
  if node["node"] = "comma" then do; list~appendAll(self~flatArgs(node["left"])); list~append(node["right"]); return list; end
  list~append(node); return list
::method logValue
  use strict arg x
  numeric digits 40
  if x <= 0 then return 0
  k = 0
  do while x > 1.5
    x = x / 2
    k += 1
  end
  do while x < 0.75
    x = x * 2
    k -= 1
  end
  y = (x - 1) / (x + 1)
  total = 0
  term = y
  do i = 1 to 60 by 2
    total += term / i
    term = term * y * y
  end
  return 2 * total + k * 0.693147180559945309417232121458
::method expValue
  use strict arg x
  numeric digits 40
  total = 1
  term = 1
  do i = 1 to 60
    term = term * x / i
    total += term
  end
  return total
::method sqrtValue
  numeric digits 40
  use arg x, bits
  if arg(2, "O") then bits = 53
  if x = 0 then return 0
  guess = x / 2
  if guess = 0 then guess = 1
  do 60
    guess = (guess + x / guess) / 2
  end
  return guess
::method bitsToFloat
  numeric digits 40
  use strict arg bits
  if bits < 0 then bits += 4294967296
  sign = 1
  if bits >= 2147483648 then do
    sign = -1
    bits -= 2147483648
  end
  exponent = trunc(bits / 8388608)
  mantissa = bits - exponent * 8388608
  if exponent = 0 then return sign * (mantissa / 8388608) / (2 ** 126)
  return sign * (1 + mantissa / 8388608) * (2 ** (exponent - 127))
::method floatToBits
  numeric digits 40
  use arg x, bits
  if arg(2, "O") then bits = 53
  if x = 0 then return 0
  sign = 0
  if x < 0 then do
    sign = 2147483648
    x = -x
  end
  exponent = 127
  do while x >= 2
    x = x / 2
    exponent += 1
  end
  do while x < 1
    x = x * 2
    exponent -= 1
  end
  mantissa = trunc((x - 1) * 8388608 + 0.5)
  return sign + exponent * 8388608 + mantissa
::method roundBinary
  numeric digits 40
  use arg x, bits
  if arg(2, "O") then bits = 53
  if x = 0 then return 0
  sign = 1
  if x < 0 then do
    sign = -1
    x = -x
  end
  exponent = 0
  do while x >= 2
    x = x / 2
    exponent += 1
  end
  do while x < 1
    x = x * 2
    exponent -= 1
  end
  scale = 2 ** (bits - 1)
  mantissa = trunc(x * scale + 0.5)
  if mantissa >= scale * 2 then do
    mantissa = trunc(mantissa / 2)
    exponent += 1
  end
  result = mantissa / scale
  if exponent > 0 then result = result * (2 ** exponent)
  if exponent < 0 then result = result / (2 ** (-exponent))
  return sign * result
::method convert
  expose classes
  use strict arg value, type
  numeric digits 40
  type = self~boundType(type)
  if right(type, 1) = "*", value~type = "string" then do
    charCells = .array~new
    do ci = 1 to length(value~value)
      charCells~append(.CppValue~new("char", c2d(substr(value~value, ci, 1))))
    end
    charCells~append(.CppValue~new("char", 0))
    return .CppValue~new(type, .CppDir~of("holder", charCells, "key", 1))
  end
  if right(type, 1) = "*", right(value~type, 2) = "[]", value~value~isA(.Array) then ,
    return .CppValue~new(type, .CppDir~of("holder", value~value, "key", 1))
  if left(type, 7) = "vector<", (value~type = "pair" | value~type = "initlist") then do
    if value~value~isA(.CppObject) then given = .array~of(value~value~fields["first"], value~value~fields["second"]); else given = value~value
    made = .array~new; do item over given; made~append(self~convert(item~copy, self~elementType(type))); end
    return .CppValue~new(type, made)
  end
  if classes~hasIndex(type), value~type = "pair", self~hasConstructor(type) then return self~construct(type, .array~of(value~value~fields["first"], value~value~fields["second"]))
  if classes~hasIndex(type), value~type = "pair" then do
    aggObject = self~construct(type, .array~new)
    pairValues = .array~of(value~value~fields["first"], value~value~fields["second"])
    fieldIndex = 1
    do m over classes[type]["members"]
      if m["node"] = "field", fieldIndex <= pairValues~items then do
        aggObject~value~fields[m["name"]] = pairValues[fieldIndex]~copy
        aggObject~value~fields[m["name"]]~initialized = 1
        fieldIndex += 1
      end
    end
    return aggObject
  end
  if classes~hasIndex(type), value~type = "initlist" then do
    if self~hasConstructor(type) then return self~construct(type, value~value)
    aggObject = self~construct(type, .array~new)
    fieldIndex = 1
    do m over classes[type]["members"]
      if m["node"] = "field", fieldIndex <= value~value~items then do
        aggObject~value~fields[m["name"]] = self~memberValue(value~value[fieldIndex], m["type"])
        aggObject~value~fields[m["name"]]~initialized = 1
        fieldIndex += 1
      end
    end
    return aggObject
  end
  if classes~hasIndex(type), value~value~isA(.CppObject) then do
    do m over classes[type]["members"]
      if m["node"] = "ctor", m["params"]~items = 1, pos(type, m["params"][1]["type"]) > 0 then return self~construct(type, .array~of(value))
    end
    copied = .CppObject~new(type)
    do m over classes[type]["members"]
      if m["node"] = "field", value~value~fields~hasIndex(m["name"]) then do
        copied~fields[m["name"]] = value~value~fields[m["name"]]~copy
        copied~fields[m["name"]]~initialized = 1
      end
    end
    return .CppValue~new(type, copied)
  end
  if value = .nil then return self~defaultValue(type)
  if right(type, 1) = "*", value~type = "nullptr" then return .CppValue~new(type, .nil)
  if right(type, 1) = "*", datatype(value~value, "N"), value~value = 0 then return .CppValue~new(type, .nil)
  if left(type, 7) = "atomic<" then return .CppValue~new(type, trunc(value~value))
  if left(type, 9) = "function<" then return .CppValue~new(type, value)
  if left(type, 11) = "functionptr", value~type = "lambda" then return value
  if left(type, 11) = "functionptr", right(type, 1) \= "*" then do
    if pos(":", type) > 0, value~type = "functionptr" then do
      expectedSig = substr(type, pos(":", type) + 1)
      fnValueName = value~value
      if fnValueName~isA(.Directory) then fnValueName = fnValueName["name"]
      do key over self~functions
        parse var key fnName "/" .
        if fnName = fnValueName then do
          fnDecl = self~functions[key][1]
          if fnDecl["params"]~items >= 1, fnDecl["params"][1]["type"] \= expectedSig then ,
            return .CppValue~new("functionptr", .CppDir~of("name", fnValueName, "sigMismatch", expectedSig))
        end
      end
    end
    if value~value~isA(.Directory) then return .CppValue~new("functionptr", value~value["name"])
    return value
  end
  if left(type, 8) = "variant<" then return .CppValue~new(type, value~copy)
  if type = "any" then return .CppValue~new("any", value~copy)
  if left(type, 5) = "span<" then return .CppValue~new(type, value~value)
  if left(type, 9) = "weak_ptr<" then return .CppValue~new(type, value~value)
  if left(type, 9) = "expected<" then return .CppValue~new(type, value~copy)
  if left(type, 9) = "optional<" then do
    if value~value = .nil then return .CppValue~new(type, .nil)
    return .CppValue~new(type, value~copy)
  end
  if type = "auto" | type = value~type then return value~copy
  if right(type, 1) = "*", value~value~isA(.Directory) then do
    baseType = left(type, length(type) - 1)
    if classes~hasIndex(baseType), value~type = "void*" then do
      fake = .CppDir~of("node", "sizeof", "type", baseType)
      structSize = self~eval(fake, self~globals, .nil)~value
      count = max(1, trunc(value~value["holder"]~items / structSize))
      cells = .array~new
      do ci = 1 to count
        cells~append(self~construct(baseType, .array~new))
      end
      return .CppValue~new(type, .CppDir~of("holder", cells, "key", 1, "heapId", value~value["heapId"]))
    end
    if baseType = "unsigned char" | baseType = "char" then do
      ref = .CppDir~of("holder", value~value["holder"], "key", value~value["key"], "bytePointer", 1)
      if value~value~hasIndex("allocBytes") then ref["allocBytes"] = value~value["allocBytes"]
      if value~value~hasIndex("effective") then ref["effective"] = value~value["effective"]
      return .CppValue~new(type, ref)
    end
    if value~value~hasIndex("allocBytes"), datatype(value~value["key"], "N") then do
      byteOffset = value~value["key"] - 1
      elemSize = 8
      if baseType = "int" | baseType = "unsigned" | baseType = "float" then elemSize = 4
      if baseType = "short" then elemSize = 2
      if byteOffset // elemSize \= 0 then ,
        raise syntax 93.900 additional ("misaligned" type "pointer - UB refused")
    end
    ref = .CppDir~of("holder", value~value["holder"], "key", value~value["key"], "effective", baseType)
    if value~value~hasIndex("effective") then ref["effective"] = value~value["effective"]
    else if \value~value["holder"]~isA(.Array) then ref["effective"] = value~value["holder"][value~value["key"]]~type
    if value~value~hasIndex("allocBytes") then ref["allocBytes"] = value~value["allocBytes"]
    if value~value~hasIndex("heapId") then ref["heapId"] = value~value["heapId"]
    return .CppValue~new(type, ref)
  end
  if value~value~isA(.CppObject) then return value
  if value~value~isA(.Directory) then return value
  if type = "char" | type = "unsigned char" then do
    numeric digits 40
    wrapped = trunc(value~value) - trunc(trunc(value~value) / 256) * 256
    if wrapped < 0 then wrapped += 256
    if type = "char", wrapped >= 128 then wrapped -= 256
    return .CppValue~new(type, wrapped)
  end
  if type = "unsigned short" then do
    numeric digits 40
    wrapped = trunc(value~value) - trunc(trunc(value~value) / 65536) * 65536
    if wrapped < 0 then wrapped += 65536
    return .CppValue~new("unsigned short", wrapped)
  end
  if type = "signed char" then do
    numeric digits 40
    wrapped = trunc(value~value) - trunc(trunc(value~value) / 256) * 256
    if wrapped < 0 then wrapped += 256
    if wrapped >= 128 then wrapped -= 256
    return .CppValue~new("signed char", wrapped)
  end
  if type = "short" then do
    numeric digits 40
    wrapped = trunc(value~value) - trunc(trunc(value~value) / 65536) * 65536
    if wrapped < 0 then wrapped += 65536
    if wrapped >= 32768 then wrapped -= 65536
    return .CppValue~new("short", wrapped)
  end
  if type = "unsigned" then do
    numeric digits 40
    wrapped = trunc(value~value) - trunc(trunc(value~value) / 4294967296) * 4294967296
    if wrapped < 0 then wrapped += 4294967296
    return .CppValue~new("unsigned", wrapped)
  end
  if type = "unsigned long" | type = "size_t" then do
    numeric digits 40
    raw = value~value
    if value~type = "char", \datatype(raw, "N") then raw = c2d(raw)
    wrapped = trunc(raw) - trunc(trunc(raw) / 18446744073709551616) * 18446744073709551616
    if wrapped < 0 then wrapped += 18446744073709551616
    return .CppValue~new("unsigned long", wrapped)
  end
  if type = "int" | type = "long" | type = "long long" then do
    numeric digits 40
    raw = value~value
    if value~type = "char", \datatype(raw, "N") then raw = c2d(raw)
    if type = "int" then do
      wrapped = trunc(raw) - trunc(trunc(raw) / 4294967296) * 4294967296
      if wrapped >= 2147483648 then wrapped -= 4294967296
      if wrapped < -2147483648 then wrapped += 4294967296
      return .CppValue~new("int", wrapped)
    end
    wrapped = trunc(raw) - trunc(trunc(raw) / 18446744073709551616) * 18446744073709551616
    if wrapped >= 9223372036854775808 then wrapped -= 18446744073709551616
    if wrapped < -9223372036854775808 then wrapped += 18446744073709551616
    return .CppValue~new(type, wrapped)
  end
  if type = "double" | type = "float" then do
    if type = "float" then return .CppValue~new("float", self~roundBinary(value~value + 0, 24))
    return .CppValue~new("double", self~roundBinary(value~value + 0, 53))
  end
  if type = "bool" then return .CppValue~new("bool", value~truthy)
  if type = "string" | type = "string_view" then return .CppValue~new(type, value~toString)
  if type = "char" | type = "signed char" | type = "unsigned char" then do
    numeric digits 40
    if datatype(value~value, "N") then code = trunc(value~value)
    else code = c2d(left(value~value, 1))
    code = code // 256
    if code < 0 then code += 256
    if type \= "unsigned char", code >= 128 then code -= 256
    return .CppValue~new(type, code)
  end
  return value
::method rangeItems
  use strict arg first, last
  if first~type = "iterator" then do
    items = .array~new
    do ri = first~value["key"] to last~value["key"] - 1
      items~append(first~value["holder"][ri])
    end
    return items
  end
  return first~value
::method callFunction
  expose functions dummyApi sinks
  use strict arg name, args, thisObject
  key = name || "/" || args~items
  if sinks~hasIndex(name) then do
    sink = sinks[name]
    if args~items >= sink["arg"], args[sink["arg"]]~tainted then ,
      raise syntax 93.900 additional ("tainted input reached" sink["kind"] "sink" name "- injection refused")
  end
  if dummyApi~hasIndex(key) then do
    dummy = dummyApi[key]
    if dummy = "FAIL" then raise syntax 93.900 additional ("dummy API failure injected:" name)
    return dummy
  end
  if functions~hasIndex(key) then do
    decl = functions[key][1]
    bestScore = -999
    do candidate over functions[key]
      score = self~fitness(candidate["params"], args)
      if score > bestScore then do
        bestScore = score
        decl = candidate
      end
    end
    if decl~hasIndex("templateParams") then do
      bindings = .directory~new
      if self~pendingTemplateArgs \= .nil then do ti = 1 to decl["templateParams"]~items
        if ti <= self~pendingTemplateArgs~items then do
          if datatype(self~pendingTemplateArgs[ti], "N") then ,
            self~globals~define(decl["templateParams"][ti], .CppValue~new("int", self~pendingTemplateArgs[ti] + 0))
          else bindings[decl["templateParams"][ti]] = self~pendingTemplateArgs[ti]
        end
      end
      self~pendingTemplateArgs = .nil
      do ai = 1 to min(args~items, decl["params"]~items)
        wantedName = strip(decl["params"][ai]["type"], "T", "&")
        do templateName over decl["templateParams"]
          if templateName = wantedName, \bindings~hasIndex(templateName) then do
            deduced = args[ai]~type
            if args[ai]~value~isA(.CppObject) then deduced = args[ai]~value~className
            if wordpos(deduced, "bool char short int unsigned long size_t float double string") > 0 | self~classes~hasIndex(deduced) then bindings[templateName] = deduced
          end
        end
      end
      if bindings~items > 0 then self~pendingBindings = bindings
    end
    return self~invoke(decl, args, thisObject)
  end
  do fnKey over functions
    do candidate over functions[fnKey]
      if candidate["name"] = name, candidate["params"]~items >= args~items then do
        defaultsOk = 1
        do pi = args~items + 1 to candidate["params"]~items
          if candidate["params"][pi]["default"] = .nil then defaultsOk = 0
        end
        if defaultsOk then return self~invoke(candidate, args, thisObject)
      end
    end
  end
  /* try std:: prefix variants */
  key2 = "std::" || key
  if functions~hasIndex(key2) then return self~invoke(functions[key2][1], args, thisObject)
  do fkey over functions
    parse var fkey fnName "/" .
    if fnName = name then do
      decl = functions[fkey][1]
      do p over decl["params"]
        if p["type"] = "pack" then return self~invoke(decl, args, thisObject)
      end
    end
  end
  if pos("iota", name) > 0 then do
    iotaItems = .array~new
    iotaEnd = args[1]~value + 100
    if args~items > 1 then iotaEnd = args[2]~value
    do iv = args[1]~value to iotaEnd - 1
      iotaItems~append(.CppValue~new("int", iv))
    end
    return .CppValue~new("vector<int>", iotaItems)
  end
  raise syntax 93.900 additional ("undefined function" name "with" args~items "args - linker error, but readable")
::method invoke
  expose globals methodStack callDepth
  use strict arg decl, args, thisObject
  callDepth += 1
  if callDepth > 500 then raise syntax 93.900 additional ("stack overflow - recursion depth refused")
  bindingsNow = self~pendingBindings
  if bindingsNow = .nil, thisObject \= .nil then do
    if thisObject~isA(.CppObject) then bindingsNow = thisObject~typeBindings
  end
  self~bindingStack[callDepth] = bindingsNow
  self~pendingBindings = .nil
  methodStack~append(decl["name"])
  scope = .CppScope~new(globals)
  self~frameScopes~append(.CppDir~of("function", decl["name"], "scope", scope))
  params = decl["params"]
  do i = 1 to params~items
    p = params[i]
    if i <= args~items then value = args[i]
    else if p["default"] \= .nil then value = self~eval(p["default"], scope, thisObject)
    else value = self~defaultValue(p["type"])
    if p["type"] = "explicitthis" then value = .CppValue~new("object", thisObject)
    else if p["type"] = "pack" then do
      pack = .array~new
      do ai = i to args~items
        pack~append(args[ai]~copy)
      end
      value = .CppValue~new("pack", pack)
    end
    else if right(p["type"], 1) = "*" then value = self~convert(value, p["type"])
    else if right(p["type"], 1) \= "&" then value = self~convert(value~copy, p["type"])
    if p["name"] \= "" then scope~define(p["name"], value)
    if p["name"] \= "", right(p["type"], 1) = "&" then scope~refs[p["name"]] = strip(strip(p["type"], "T", "&"))
  end
  if decl["node"] = "ctor", thisObject \= .nil then do
    own = decl["name"]; baseName = ""
    if self~classes~hasIndex(own) then baseName = self~classes[own]["base"]
    delegated = 0; baseItem = .nil
    if decl~hasIndex("initList") then do initItem over decl["initList"]
      if initItem["field"] = own then delegated = 1
      if initItem["field"] = baseName then baseItem = initItem
    end
    if baseItem \= .nil, \self~classes~hasIndex(baseName) then do                       /* std::runtime_error("..") keeps its text */
      told = self~evalArgs(self~flatArgs(baseItem["expr"]), scope, thisObject)
      if told~items > 0 then thisObject~fields["message"] = .CppValue~new("string", told[1]~toString)
    end
    if baseItem \= .nil, self~classes~hasIndex(baseName) then self~initialise(baseName, self~evalArgs(self~flatArgs(baseItem["expr"]), scope, thisObject), thisObject)
    else if \delegated, baseName \= "" then self~initialise(baseName, .array~new, thisObject)
    itemFor = .directory~new
    if decl~hasIndex("initList") then do initItem over decl["initList"]; itemFor[initItem["field"]] = initItem; end
    order = .array~new
    if delegated then order~append(own)
    else if self~classes~hasIndex(own) then do m over self~classes[own]["members"]
      if m["node"] = "field", \(m~hasIndex("static") & m["static"]) then order~append(m["name"])
    end
    do field over order
      self~modifiedNames = .directory~new             /* each is a full expression */
      if \itemFor~hasIndex(field) then do
        type = self~fieldType(own, field); plain = 1
        do m over self~classes[own]["members"]; if m["node"] = "field", m["name"] = field, m["init"] \= .nil then plain = 0; end
        if plain, self~classes~hasIndex(type) then self~initialise(type, .array~new, thisObject~fields[field]~value)
        iterate
      end
      initItem = itemFor[field]
      itemArgs = self~evalArgs(self~flatArgs(initItem["expr"]), scope, thisObject)
      if field = own then do; self~initialise(own, itemArgs, thisObject); iterate; end
      type = self~fieldType(own, field)
      select
        when self~classes~hasIndex(type) then do
          if itemArgs~items = 1, itemArgs[1]~type = type, \self~hasConstructor(type) then made = itemArgs[1]~copy
          else made = self~construct(type, itemArgs)
        end
        when left(type, 7) = "vector<" & (itemArgs~items \= 1 | \itemArgs[1]~value~isA(.Array)) then made = self~buildVector(type, itemArgs)
        when itemArgs~items = 0 then made = self~defaultValue(type)
        when itemArgs~items > 1 then do
          made = .CppValue~new(type, .array~new); elem = left(type, max(1, length(type) - 2))
          do itemArg over itemArgs; if right(type, 2) = "[]" then made~value~append(self~convert(itemArg~copy, elem)); else made~value~append(itemArg~copy); end
        end
        when type = "" then made = itemArgs[1]~copy
        otherwise made = self~memberValue(itemArgs[1], type)
      end
      thisObject~fields[field] = made
      made~initialized = 1
    end
  end
  if decl~hasIndex("initList") then self~modifiedNames = .directory~new
  savedGenerator = self~generatorValues
  self~generatorValues = .array~new
  savedNamespace = self~currentNamespace
  savedDtorClass = self~currentDtorClass
  if decl~hasIndex("namespace") then self~currentNamespace = decl["namespace"]
  savedPhase = self~phaseObject
  if (decl["node"] = "dtor" | decl["node"] = "ctor"), decl~hasIndex("name") then do; self~currentDtorClass = decl["name"]; self~phaseObject = thisObject; end
  else if \(thisObject == self~phaseObject) then do; self~currentDtorClass = .nil; self~phaseObject = .nil; end
  savedPreserve = self~preserveReturn
  self~preserveReturn = decl~hasIndex("type") & right(decl["type"], 1) = "&"
  signal = self~execBlock(decl["body"], scope, thisObject)
  self~currentNamespace = savedNamespace
  self~currentDtorClass = savedDtorClass
  self~phaseObject = savedPhase
  self~preserveReturn = savedPreserve
  yielded = self~generatorValues
  self~generatorValues = savedGenerator
  if pos("generator<", decl["type"]) > 0 then return .CppValue~new(decl["type"], yielded)
  self~frameScopes~delete(self~frameScopes~items)
  if signal["kind"] = "throw" then do
    /* propagate as Rexx condition carrying value in message for main,
       but try/catch inside functions already handled it; rethrow via
       a directory signal stored on engine for caller frames */
    self~pendingThrow = signal["value"]
    methodStack~delete(methodStack~items)
    callDepth -= 1
    raise syntax 93.900 additional ("CPP_THROW")
  end
  do pi = params~items to 1 by -1
    p = params[pi]
    if p["name"] \= "", right(p["type"], 1) \= "&", self~classes~hasIndex(p["type"]) then do
      paramCell = scope~lookup(p["name"])
      if paramCell \= .nil, paramCell~value~isA(.CppObject) then do
        self~destroyObject(paramCell~value)
      end
    end
  end
  methodStack~delete(methodStack~items)
  callDepth -= 1
  if signal["kind"] = "return" then do
    if decl~hasIndex("type"), right(decl["type"], 1) = "&", signal["value"] \= .nil, signal["value"]~dangling then ,
      raise syntax 93.900 additional ("dangling reference return - UB refused")
    if decl~hasIndex("type"), signal["value"] \= .nil, signal["value"]~type = "initlist", self~classes~hasIndex(decl["type"]) then do
      retObject = self~construct(decl["type"], .array~new)
      fieldIndex = 1
      do m over self~classes[decl["type"]]["members"]
        if m["node"] = "field", fieldIndex <= signal["value"]~value~items then do
          retObject~value~fields[m["name"]] = self~memberValue(signal["value"]~value[fieldIndex], m["type"])
          retObject~value~fields[m["name"]]~initialized = 1
          fieldIndex += 1
        end
      end
      return retObject
    end
    if decl~hasIndex("type"), right(decl["type"], 1) = "&", signal["value"] \= .nil then return signal["value"]
    if decl~hasIndex("type"), signal["value"] \= .nil then return self~convert(signal["value"], decl["type"])
    if signal["value"] = .nil then return self~defaultValue(decl["type"])
    return signal["value"]
  end
  if decl~hasIndex("type"), decl["type"] \= "void", decl["type"] \= "auto", decl["name"] \= "main" then ,
    raise syntax 93.900 additional ("missing return in" decl["name"] "- undefined behaviour refused")
  if decl~hasIndex("type") then return self~defaultValue(decl["type"])
  return .CppValue~new("void", 0)
::method execTry
  use strict arg stmt, scope, thisObject
  depthAtTry = self~callDepth
  methodsAtTry = self~methodStack~items
  framesAtTry = self~frameScopes~items
  signal on syntax name cppThrowCaught
  signal = self~execBlock(stmt["body"], scope, thisObject)
  signal off syntax
  if signal["kind"] = "throw" then return self~dispatchCatch(stmt, signal, scope, thisObject)
  return signal
  cppThrowCaught:
  if pos("CPP_THROW", condition("O")~message) = 0 then raise propagate
  self~callDepth = depthAtTry
  do while self~methodStack~items > methodsAtTry
    self~methodStack~delete(self~methodStack~items)
  end
  do while self~frameScopes~items > framesAtTry
    self~frameScopes~delete(self~frameScopes~items)
  end
  signal = .CppDir~of("kind", "throw", "value", self~pendingThrow)
  return self~dispatchCatch(stmt, signal, scope, thisObject)
::method catches                           /* does this catch take that value? */
  use strict arg wanted, value
  if wanted = "..." then return 1
  kind = value~type; if left(wanted, 6) = "const " then wanted = substr(wanted, 7)
  if kind = "string", left(value~value, 5) = "std::" then kind = value~value            /* thrown by the interpreter */
  if left(wanted, 5) = "std::" then wanted = substr(wanted, 6)
  if kind = "string", pos("injected fault", value~value) > 0 then return wordpos(wanted, "exception string") > 0
  do forever
    if left(kind, 5) = "std::" then kind = substr(kind, 6)
    if kind = wanted then return 1
    if self~classes~hasIndex(kind) then kind = self~classes[kind]["base"]
    else select
      when wordpos(kind, "out_of_range invalid_argument length_error domain_error future_error") > 0 then kind = "logic_error"
      when wordpos(kind, "range_error overflow_error underflow_error system_error") > 0 then kind = "runtime_error"
      when wordpos(kind, "logic_error runtime_error bad_alloc bad_cast bad_optional_access bad_variant_access bad_function_call bad_any_cast bad_typeid") > 0 then kind = "exception"
      otherwise return 0
    end
    if kind = "" then return 0
  end
::method dispatchCatch
  use strict arg stmt, signal, scope, thisObject
  do c over stmt["catches"]
    catchTypeClean = space(translate(c["type"], "", "&*"), 0)
    matched = self~catches(catchTypeClean, signal["value"])
    if matched then do
      self~currentException = signal["value"]
      child = .CppScope~new(scope)
      if c["name"] \= "" then child~define(c["name"], signal["value"])
      return self~execBlock(c["body"], child, thisObject)
    end
  end
  return signal
::method isReference                       /* does it name something that lives elsewhere? */
  use strict arg node
  if node = .nil then return 0
  if wordpos(node["node"], "name member index unary assign") > 0 then return 1
  if node["node"] \= "call" then return 0
  if node["callee"]["node"] = "member" then return 1
  if node["callee"]["node"] \= "name" then return 0
  key = node["callee"]["name"] || "/" || node["args"]~items
  if self~functions~hasIndex(key) then return right(self~functions[key][1]["type"], 1) = "&"
  return 0
::method elementType                       /* vector<pair<int,int>> has pair<int,int> */
  use strict arg type
  if pos("<", type) = 0 then return "int"
  type = substr(type, pos("<", type) + 1)
  return strip(left(type, lastpos(">", type) - 1))
::method buildVector                       /* n items, n of one kind, a range, or a copy */
  use strict arg type, args
  items = .array~new; elem = self~elementType(type)
  if args~items = 0 then return .CppValue~new(type, items)
  first = args[1]
  if first~value~isA(.Array) then do; do item over first~value; items~append(item~copy); end; return .CppValue~new(type, items); end
  if first~value~isA(.Directory), args~items > 1 then do
    if args[2]~value~isA(.Directory) then do i = first~value["key"] to args[2]~value["key"] - 1; items~append(first~value["holder"][i]~copy); end
    return .CppValue~new(type, items)
  end
  do first~value
    if args~items > 1 then items~append(self~convert(args[2]~copy, elem)); else items~append(self~defaultValue(elem))
  end
  if args~items > 1, left(args[2]~type, 11) = "shared_ptr<", args[2]~value~isA(.Directory) then args[2]~value["refcount"][1] += first~value
  return .CppValue~new(type, items)
::method mapPairs                          /* a map as pairs, in the order of its keys; second is the value itself */
  use strict arg object
  keyType = substr(object~type, pos("<", object~type) + 1); if pos(",", keyType) > 0 then keyType = left(keyType, pos(",", keyType) - 1); else keyType = "int"
  keys = object~value~allIndexes; words = wordpos(keyType, "string char string_view") > 0
  do i = 2 to keys~items
    k = keys[i]; j = i - 1
    do while j >= 1
      if words then after = keys[j] >> k
      else if datatype(k, "N"), datatype(keys[j], "N") then after = keys[j] > k
      else after = keys[j] >> k
      if \after then leave
      keys[j + 1] = keys[j]; j -= 1
    end
    keys[j + 1] = k
  end
  pairs = .array~new
  do k over keys
    p = .CppObject~new("pair"); p~fields["second"] = object~value[k]
    if words | \datatype(k, "N") then p~fields["first"] = .CppValue~new("string", k); else p~fields["first"] = .CppValue~new(keyType, k)
    if keyType = "char" then p~fields["first"] = .CppValue~new("char", c2d(k))
    pairs~append(.CppValue~new("pair", p))
  end
  return pairs
::method locks                             /* w.lock() gives an owner more */
  use strict arg node
  if node["node"] \= "call" then return 0
  if node["callee"]["node"] \= "member" then return 0
  return node["callee"]["member"] = "lock"
::method classStatic                       /* C::v and F<N-1>::v, given their value inside the class */
  use strict arg name, node, scope
  cut = lastpos("::", name); className = left(name, cut - 1); member = substr(name, cut + 2)
  if \self~classes~hasIndex(className) then return .nil
  if \node~hasIndex("templateArgs"), self~globals~vars~hasIndex(name) then return .nil      /* defined outside: that one */
  inner = .CppScope~new(self~globals); values = .array~new
  if node~hasIndex("templateArgs") then do argText over node["templateArgs"]
    if \datatype(argText, "N"), pos("-", argText) > 0 then do; parse var argText argVar "-" less; cell = scope~lookup(argVar); if cell \= .nil then argText = cell~value - less; end
    else if \datatype(argText, "N") then do; cell = scope~lookup(argText); if cell \= .nil then argText = cell~value; end
    values~append(argText)
  end
  if values~items > 0 then do
    special = className"<"values~toString("L", ",")">"
    if self~classes~hasIndex(special) then className = special
    else if self~classes[className]~hasIndex("templateParams") then do ti = 1 to min(values~items, self~classes[className]["templateParams"]~items)
      if datatype(values[ti], "N") then inner~define(self~classes[className]["templateParams"][ti], .CppValue~new("int", values[ti]))
    end
  end
  do m over self~classes[className]["members"]
    if m["node"] = "field", m["name"] = member, m["init"] \= .nil, (m~hasIndex("static") & m["static"]) then do
      self~staticDepth += 1
      if self~staticDepth > 300 then raise syntax 93.900 additional ("template recursion without an end - refused")
      made = self~convert(self~eval(m["init"], inner, .nil), m["type"]); self~staticDepth -= 1
      return made
    end
  end
  return .nil
::method destroyObject                     /* its destructor, its members backwards, then the base */
  use strict arg object
  dtorClass = object~className
  do while dtorClass \= ""
    if \self~classes~hasIndex(dtorClass) then leave
    decl = self~classes[dtorClass]
    do m over decl["members"]
      if m["node"] = "dtor" then self~invoke(m, .array~new, object)
    end
    do mi = decl["members"]~items to 1 by -1
      m = decl["members"][mi]
      if m["node"] = "field", right(m["type"], 1) \= "&", \(m~hasIndex("static") & m["static"]), decl["kind"] \= "union" then ,
        if object~fields~hasIndex(m["name"]) then self~endValue(object~fields[m["name"]])
    end
    dtorClass = decl["base"]
  end
::method endValue                          /* a variable, member or element goes */
  use strict arg cell
  if \cell~isA(.CppValue) then return
  if left(cell~type, 9) = "weak_ptr<" then return
  if cell~value~isA(.CppObject) then do; self~destroyObject(cell~value); return; end
  if left(cell~type, 11) = "shared_ptr<" | left(cell~type, 11) = "unique_ptr<" then do; self~releaseSmart(cell); return; end
  if cell~value~isA(.Array) then do
    if left(cell~type, 5) = "span<" | cell~value~items = 0 then return
    first = cell~value[1]; if \first~isA(.CppValue) then return
    if \(first~value~isA(.CppObject) | first~value~isA(.Array) | first~value~isA(.Directory)) then return
    if left(cell~type, 7) = "vector<" | left(cell~type, 6) = "deque<" | left(cell~type, 5) = "list<" then do i = 1 to cell~value~items; self~endValue(cell~value[i]); end
    else do i = cell~value~items to 1 by -1; self~endValue(cell~value[i]); end
  end
::method vectorRoom                        /* room for so many: when they do not fit, it moves */
  use strict arg object, wanted, exact = 0
  if left(object~type, 7) \= "vector<" then return
  have = max(object~capacity, object~value~items)
  if wanted <= have then do; object~capacity = have; return; end
  self~vectorMove(object)
  if exact then object~capacity = wanted; else object~capacity = max(wanted, 2 * object~value~items)
::method vectorMove                        /* new cells; the old array keeps the old ones, expired, for all who still point there */
  use strict arg object
  old = object~value; new = .array~new
  own = 0; elemType = self~elementType(object~type)               /* a copy constructor of its own is run */
  if self~classes~hasIndex(elemType) then do m over self~classes[elemType]["members"]
    if m["node"] = "ctor", m["params"]~items > 0, strip(strip(m["params"][1]["type"], "T", "&")) = elemType then own = 1
  end
  do cell over old; if own then new~append(self~construct(elemType, .array~of(cell))); else new~append(cell~copy); end
  do cell over old; if own then self~endValue(cell); else self~echoDestroy(cell); cell~expired = 1; end
  object~value = new
::method echoDestroy                       /* the destructor of a copy that goes, where what it owns lives on */
  use strict arg cell
  if \cell~value~isA(.CppObject) then return
  gone = cell~copy
  do name over gone~value~fields
    f = gone~value~fields[name]
    if f~isA(.CppValue), pos("_ptr<", f~type) > 0 then f~value = .nil
  end
  self~destroyObject(gone~value)
::method releaseSmart                      /* a smart pointer lets go; the last one destroys */
  use strict arg cell
  if left(cell~type, 11) \= "shared_ptr<" & left(cell~type, 11) \= "unique_ptr<" then return
  if \cell~value~isA(.Directory) then return
  if \cell~value~hasIndex("holder") then return
  if \cell~value["holder"]~isA(.Array) then return
  if cell~value~hasIndex("refcount"), cell~value["refcount"]~isA(.Array) then do
    cell~value["refcount"][1] -= 1
    if cell~value["refcount"][1] > 0 then return
  end
  key = cell~value["key"]
  if \datatype(key, "W") then return
  if key < 1 | key > cell~value["holder"]~items then return
  target = cell~value["holder"][key]
  if target~value~isA(.CppObject) then self~destroyObject(target~value)
::method movedFrom                         /* std::move(x), or nothing */
  use strict arg node
  if node["node"] \= "call" then return .nil
  if node["callee"]["node"] \= "name" then return .nil
  if wordpos(node["callee"]["name"], "move std::move") = 0 | node["args"]~items \= 1 then return .nil
  return node["args"][1]
::method execBlock
  use strict arg block, scope, thisObject
  child = .CppScope~new(scope)
  fnNow = "main"
  if self~methodStack~items > 0 then fnNow = self~methodStack[self~methodStack~items]
  self~activeScopes~append(.CppDir~of("function", fnNow, "scope", child, "depth", self~frameScopes~items))
  signal = .CppDir~of("kind", "normal")
  signal on syntax name blockThrow
  pc = 1
  do while pc <= block["stmts"]~items
    stmt = block["stmts"][pc]
    signal = self~exec(stmt, child, thisObject)
    if signal["kind"] = "goto" then do
      found = 0
      do i = 1 to block["stmts"]~items
        if block["stmts"][i]["node"] = "label", block["stmts"][i]["label"] = signal["label"] then do
          pc = i + 1
          found = 1
          leave
        end
      end
      if \found then return signal
      signal = .CppDir~of("kind", "normal")
      iterate
    end
    if signal["kind"] \= "normal" then leave
    pc += 1
  end
  if signal["kind"] = "return" then do
    returned = signal["value"]                          /* what is returned is moved out, and does not end here */
    returnIsLocal = 0
    do localName over child~vars
      localCell = child~vars[localName]
      if localCell~isA(.CppValue), localCell == signal["value"], \localCell~isStatic then returnIsLocal = 1
    end
    if self~preserveReturn then nop
    else if \signal["value"]~value~isA(.CppObject) then signal["value"] = signal["value"]~copy
    else if returnIsLocal then signal["value"] = signal["value"]~copy
    if returnIsLocal then signal["value"]~dangling = 1
  end
  if signal["kind"] \= "return" then returned = .nil
  orderedNames = child~order
  do oi = orderedNames~items to 1 by -1
    name = orderedNames[oi]
    if child~refs~hasIndex(name) then iterate
    cell = child~vars[name]
    if cell~isA(.CppValue) then do
      if right(cell~type, 2) = "[]", \cell~isStatic then do
        do elem over cell~value
          elem~expired = 1
          if elem~value~isA(.Array) then do
            do subElem over elem~value
              subElem~expired = 1
            end
          end
          if elem~value~isA(.CppObject) then do
            do fieldName over elem~value~fields
              elem~value~fields[fieldName]~expired = 1
            end
          end
        end
      end
      if cell~value~isA(.CppObject) then do
        do fieldName over cell~value~fields
          cell~value~fields[fieldName]~expired = 1
        end
        if right(cell~type, 2) = "[]" then do
          do elem over cell~value
            elem~expired = 1
          end
        end
        self~destroyObject(cell~value)
      end
      if \cell~value~isA(.CppObject), \cell~isStatic, \(signal["kind"] = "return" & cell == returned) then self~endValue(cell)
      aliasElsewhere = 0
      parentScope = scope
      do while parentScope \= .nil
        do parentName over parentScope~vars
          if parentScope~vars[parentName] == cell then aliasElsewhere = 1
        end
        parentScope = parentScope~parent
      end
      if \cell~isStatic, \aliasElsewhere then cell~expired = 1
    end
  end
  self~activeScopes~delete(self~activeScopes~items)
  return signal
  blockThrow:
    self~activeScopes~delete(self~activeScopes~items)
    throwMessage = condition("O")~message
    if pos("CPP_THROW", throwMessage) = 0 then raise propagate
    do li = child~order~items to 1 by -1
      localName = child~order[li]
      if child~refs~hasIndex(localName) then iterate
      localCell = child~vars[localName]
      if localCell~isA(.CppValue), \localCell~isStatic then self~releaseSmart(localCell)
      if localCell~isA(.CppValue), localCell~value~isA(.CppObject), \localCell~isStatic then do
        self~destroyObject(localCell~value)
        localCell~expired = 1
      end
    end
    raise syntax 93.900 additional ("CPP_THROW")
::method exec
  expose steps stepLimit trace traceEnabled faultAtStep faultKind output currentLine
  use strict arg stmt, scope, thisObject
  steps += 1
  if stmt~hasIndex("line") then currentLine = stmt["line"]
  if self~recording then do
    writerNow = "main"
    if self~methodStack~items > 0 then writerNow = self~methodStack[self~methodStack~items]
    self~snapshots~append(.CppDir~of("step", steps, "node", stmt["node"], "line", currentLine, -
      "function", writerNow, "variables", self~snapshotVariables(scope, writerNow), -
      "frames", self~snapshotFrames, "outputLength", length(output)))
    do overrideKey over self~overrides
      parse var overrideKey overrideStep ":" restKey
      overrideFunction = ""
      overrideName = restKey
      if pos(":", restKey) > 0 then parse var restKey overrideFunction ":" overrideName
      if overrideStep = steps then do
        if overrideFunction \= "", overrideFunction \= writerNow then ,
          raise syntax 93.900 additional ("override refused: function" overrideFunction "not live at step" steps)
        existingCell = scope~lookup(overrideName)
        if existingCell = .nil then ,
          raise syntax 93.900 additional ("override refused: variable" overrideName "not live at step" steps)
        overrideValue = self~overrides[overrideKey]
        if wordpos(existingCell~type, "int long short unsigned double float") > 0, \datatype(overrideValue, "N") then ,
          raise syntax 93.900 additional ("override refused: value" overrideValue "does not fit" existingCell~type overrideName)
        if existingCell~type = "int", datatype(overrideValue, "N"), (overrideValue > 2147483647 | overrideValue < -2147483648) then ,
          raise syntax 93.900 additional ("override refused: value" overrideValue "does not fit int" overrideName)
        if existingCell~type = "short", datatype(overrideValue, "N"), (overrideValue > 32767 | overrideValue < -32768) then ,
          raise syntax 93.900 additional ("override refused: value" overrideValue "does not fit short" overrideName)
        if existingCell~type = "unsigned", datatype(overrideValue, "N"), (overrideValue < 0 | overrideValue > 4294967295) then ,
          raise syntax 93.900 additional ("override refused: value" overrideValue "does not fit unsigned" overrideName)
        oldText = existingCell~toString
        existingCell~value = overrideValue
        existingCell~initialized = 1
        self~recordWrite(overrideName, oldText, existingCell)
        self~writeLedger[self~writeLedger~items]["category"] = "EXTERNAL"
        self~writeLedger[self~writeLedger~items]["writer"] = "outside"
      end
    end
  end
  if self~stopAt = steps then raise syntax 93.900 additional ("CPP_STOP")
  self~modifiedNames = .directory~new
  if traceEnabled then trace~append(.CppDir~of("step", steps, "node", stmt["node"], "outputLength", length(output)))
  if faultAtStep = steps then do
    if faultKind = "throw" then return .CppDir~of("kind", "throw", "value", .CppValue~new("string", "injected fault at step" steps))
    if faultKind = "fail" then raise syntax 93.900 additional ("injected fault at step" steps)
  end
  if steps > stepLimit then raise syntax 93.900 additional ("step limit - infinite loop refused, not hung")
  select
    when stmt["node"] = "block" then do
      if stmt~hasIndex("sameScope"), stmt["sameScope"] then do
        signal = .CppDir~of("kind", "normal")
        do subStmt over stmt["stmts"]
          signal = self~exec(subStmt, scope, thisObject)
          if signal["kind"] \= "normal" then leave
        end
        return signal
      end
      return self~execBlock(stmt, scope, thisObject)
    end
    when stmt["node"] = "decl" then do
      value= .nil
      if stmt["ctorArgs"] \= .nil then do
        args = self~evalArgs(stmt["ctorArgs"], scope, thisObject)
        if stmt["type"] = "thread" then do
          self~threadCount += 1
          value = .CppValue~new("thread", .CppDir~of("callable", args[1], "id", self~threadCount))
          self~writeLedger~append(.CppDir~of("id", 0, "step", self~steps, "writer", "main", "where", "thread:" || self~threadCount, "old", "", "new", "", "tainted", 0, "previousWriter", "", "category", "CREATE", "line", self~currentLine))
        end
        else if left(stmt["type"], 7) = "bitset<" then value = .CppValue~new(stmt["type"], args[1]~value)
        else if left(stmt["type"], 8) = "complex<" then value = .CppValue~new(stmt["type"], args)
        else if left(stmt["type"], 7) = "mdspan<" then do
          mdData = args[1]
          mdCells = .nil
          if mdData~value~isA(.Directory) then mdCells = mdData~value["holder"]
          value = .CppValue~new(stmt["type"], .CppDir~of("cells", mdCells, "rows", args[2]~value, "cols", args[3]~value))
        end
        else if left(stmt["type"], 15) = "inplace_vector<" then do
          value = .CppValue~new(stmt["type"], .array~new)
        end
        else if stmt["type"] = "regex" then value = .CppValue~new("regex", args[1]~toString)
        else if stmt["type"] = "stringstream" | stmt["type"] = "ostringstream" | stmt["type"] = "istringstream" then value = .CppValue~new("stringstream", args[1]~toString)
        else if stmt["type"] = "string" then do
          if args~items >= 2 then value = .CppValue~new("string", copies(d2c(args[2]~value // 256, 1), args[1]~value))
          else value = .CppValue~new("string", args[1]~toString)
        end
        else if stmt["type"] = "ofstream" | stmt["type"] = "ifstream" | stmt["type"] = "fstream" then do
          value = .CppValue~new(stmt["type"], args[1]~toString)
          if stmt["type"] = "ofstream" then self~dummyFiles[args[1]~toString] = ""
        end
        else if left(stmt["type"], 11) = "unique_ptr<" | left(stmt["type"], 11) = "shared_ptr<" then ,
          value = .CppValue~new(stmt["type"], args[1]~value)
        else if left(stmt["type"], 7) = "vector<" | left(stmt["type"], 6) = "deque<" then do
          value = self~buildVector(stmt["type"], args)
        end
        else value = self~construct(stmt["type"], args)
      end
      else if pos("<", stmt["type"]) > 0, self~classes~hasIndex(left(stmt["type"], pos("<", stmt["type"]) - 1)) then do
        baseClass = left(stmt["type"], pos("<", stmt["type"]) - 1)
        templateArgText = substr(stmt["type"], pos("<", stmt["type"]) + 1)
        templateArgText = left(templateArgText, length(templateArgText) - 1)
        if self~classes[baseClass]~hasIndex("templateParams") then do
          ti = 1
          do while templateArgText \= ""
            parse var templateArgText oneArg "," templateArgText
            if ti <= self~classes[baseClass]["templateParams"]~items, datatype(oneArg, "N") then ,
              self~globals~define(self~classes[baseClass]["templateParams"][ti], .CppValue~new("int", oneArg + 0))
            ti += 1
          end
        end
        value = self~construct(baseClass, .array~new)
        value~type = stmt["type"]
        value~value~typeBindings = self~classBindings(stmt["type"])
      end
      else if stmt["init"] \= .nil then do
        if left(stmt["type"], 11) = "functionptr" then do
          expectedSig = .nil
          if pos(":", stmt["type"]) > 0 then expectedSig = substr(stmt["type"], pos(":", stmt["type"]) + 1)
          initNode = stmt["init"]
          if initNode["node"] = "cast" then expectedSig = .nil
          if expectedSig \= .nil, initNode["node"] = "name" then do
            do key over self~functions
              parse var key fnName "/" .
              if fnName = initNode["name"] then do
                fnDecl = self~functions[key][1]
                if fnDecl["params"]~items >= 1, fnDecl["params"][1]["type"] \= expectedSig then ,
                  raise syntax 93.900 additional ("incompatible function pointer signature: expected" expectedSig "got" fnDecl["params"][1]["type"] "- refused")
              end
            end
          end
        end
        if stmt["init"]["node"] = "initlist", (left(stmt["type"], 7) = "vector<" | left(stmt["type"], 15) = "inplace_vector<" | left(stmt["type"], 5) = "simd<" | left(stmt["type"], 6) = "deque<" | left(stmt["type"], 6) = "array<") then do
          items = .array~new
          do itemNode over stmt["init"]["items"]
            elemValue = self~eval(itemNode, scope, thisObject)~copy
            innerElem = substr(stmt["type"], pos("<", stmt["type"]) + 1)
            innerElem = left(innerElem, length(innerElem) - 1)
            if wordpos(innerElem, "char int long double float bool unsigned short") > 0 then elemValue = self~convert(elemValue, innerElem)
            if elemValue~type = "pair", self~classes~hasIndex(innerElem) then elemValue = self~convert(elemValue, innerElem)
            else if elemValue~type = "pair", pos("vector<pair", stmt["type"]) = 0, pos("vector<", stmt["type"]) > 0 then ,
              elemValue = .CppValue~new("vector<int>", .array~of(elemValue~value~fields["first"], elemValue~value~fields["second"]))
            if elemValue~type = "initlist" then do
              innerType = substr(stmt["type"], pos("<", stmt["type"]) + 1)
              innerType = left(innerType, length(innerType) - 1)
              if self~classes~hasIndex(innerType) then do
                elemObject = self~construct(innerType, .array~new)
                fieldIndex = 1
                do m over self~classes[innerType]["members"]
                  if m["node"] = "field", fieldIndex <= elemValue~value~items then do
                    elemObject~value~fields[m["name"]] = self~memberValue(elemValue~value[fieldIndex], m["type"])
                    elemObject~value~fields[m["name"]]~initialized = 1
                    fieldIndex += 1
                  end
                end
                elemValue = elemObject
              end
              else elemValue = .CppValue~new("vector<int>", elemValue~value)
            end
            items~append(elemValue)
          end
          if left(stmt["type"], 6) = "array<" then do
            parse value stmt["type"] with "array<" . "," arrayCount ">"
            do while items~items < arrayCount
              items~append(.CppValue~new("int", 0))
            end
          end
          value = .CppValue~new(stmt["type"], items)
        end
        else if stmt["init"]["node"] = "initlist" then do
          if self~hasConstructor(stmt["type"]) then do
            itemArgs = .array~new; do item over stmt["init"]["items"]; itemArgs~append(self~eval(item, scope, thisObject)); end
            value = self~construct(stmt["type"], itemArgs)
          end
          else if self~classes~hasIndex(stmt["type"]) then do
            value = self~construct(stmt["type"], .array~new)
            fieldIndex = 1
            decl = self~classes[stmt["type"]]
            fieldNames = .array~new
            do m over decl["members"]
              if m["node"] = "field" then fieldNames~append(m["name"])
            end
            do fieldName over fieldNames
              value~value~fields[fieldName]~initialized = 1
            end
            do item over stmt["init"]["items"]
              if item["node"] = "designated" then do
                value~value~fields[item["field"]] = self~memberValue(self~eval(item["expr"], scope, thisObject), self~fieldType(stmt["type"], item["field"]))
                value~value~fields[item["field"]]~initialized = 1
              end
              else do
                value~value~fields[fieldNames[fieldIndex]] = self~memberValue(self~eval(item, scope, thisObject), self~fieldType(stmt["type"], fieldNames[fieldIndex]))
                value~value~fields[fieldNames[fieldIndex]]~initialized = 1
                fieldIndex += 1
              end
            end
          end
          else do
            items = .array~new
            do item over stmt["init"]["items"]
              items~append(self~eval(item, scope, thisObject))
            end
            if left(stmt["type"], 7) = "atomic<" then ,
              value = .CppValue~new(stmt["type"], items[1])
            else if left(stmt["type"], 7) = "bitset<" then ,
              value = .CppValue~new(stmt["type"], items[1]~value)
            else if left(stmt["type"], 4) = "map<" | left(stmt["type"], 14) = "unordered_map<" then do
              mapDir = .directory~new
              do mapItem over items
                if mapItem~value~isA(.CppObject) then mapDir[mapItem~value~fields["first"]~toString] = mapItem~value~fields["second"]
              end
              value = .CppValue~new(stmt["type"], mapDir)
            end
            else if left(stmt["type"], 14) = "unordered_set<" | left(stmt["type"], 4) = "set<" then do
              setDir = .directory~new
              do setItem over items
                setDir[setItem~toString] = setItem
              end
              value = .CppValue~new(stmt["type"], setDir)
            end
            else if items~items = 0 then value = self~defaultValue(stmt["type"])
            else if items~items = 1, wordpos(stmt["type"], "int long double float bool char unsigned short") > 0 then value = self~convert(items[1], stmt["type"])
            else value = .CppValue~new(stmt["type"], items)
          end
        end
        else if stmt["init"]["node"] = "arraysize" | stmt["init"]["node"] = "arrayinit" | stmt["init"]["node"] = "arraysize2" then do
          elemType = left(stmt["type"], length(stmt["type"]) - 2)
          if stmt["init"]["size"] \= .nil then size = self~eval(stmt["init"]["size"], scope, thisObject)~value
          else size = stmt["init"]["items"]~items
          items = .array~new
          do i = 1 to size
            if stmt["init"]["node"] = "arrayinit", i <= stmt["init"]["items"]~items then do
              itemNode = stmt["init"]["items"][i]
              if itemNode["node"] = "arrayinit" then do
                sub = .array~new
                do subNode over itemNode["items"]
                  sub~append(self~convert(self~eval(subNode, scope, thisObject), left(elemType, length(elemType) - 2)))
                end
                if stmt["init"]~hasIndex("size2"), stmt["init"]["size2"] \= .nil then do
                  rowSize = self~eval(stmt["init"]["size2"], scope, thisObject)~value
                  do while sub~items < rowSize
                    sub~append(self~defaultValue(left(elemType, length(elemType) - 2)))
                  end
                end
                items~append(.CppValue~new(elemType, sub))
              end
              else items~append(self~convert(self~eval(itemNode, scope, thisObject), elemType))
            end
            else if stmt["init"]["node"] = "arrayinit" then do
              if right(elemType, 2) = "[]", stmt["init"]~hasIndex("size2"), stmt["init"]["size2"] \= .nil then do
                rowSize = self~eval(stmt["init"]["size2"], scope, thisObject)~value
                sub = .array~new
                do rj = 1 to rowSize
                  sub~append(self~defaultValue(left(elemType, length(elemType) - 2)))
                end
                items~append(.CppValue~new(elemType, sub))
              end
              else items~append(self~defaultValue(elemType))
            end
            else do
              if right(elemType, 2) = "[]", stmt["init"]~hasIndex("size2") then do
                rowSize = self~eval(stmt["init"]["size2"], scope, thisObject)~value
                sub = .array~new
                do rj = 1 to rowSize
                  subElem = self~defaultValue(left(elemType, length(elemType) - 2))
                  subElem~initialized = 0
                  sub~append(subElem)
                end
                items~append(.CppValue~new(elemType, sub))
              end
              else do
                elem = self~defaultValue(elemType)
                if wordpos(elemType, "int long double float bool char") > 0 then elem~initialized = 0
                items~append(elem)
              end
            end
          end
          value = .CppValue~new(stmt["type"], items)
        end
        else do
          initValue = self~eval(stmt["init"], scope, thisObject)
          hasCopyCtor = 0
          if self~classes~hasIndex(stmt["type"]), initValue~value~isA(.CppObject) then do
            do cm over self~classes[stmt["type"]]["members"]
              if cm["node"] = "ctor", cm["params"]~items = 1, pos(stmt["type"], cm["params"][1]["type"]) > 0 then hasCopyCtor = 1
            end
          end
          if hasCopyCtor then value = self~construct(stmt["type"], .array~of(initValue))
          else if right(stmt["type"], 1) = "&" then value = initValue
          else value = self~convert(initValue, stmt["type"])
          if stmt["init"]["node"] = "call", pos("move", stmt["init"]["callee"]["name"]) > 0, stmt["init"]["args"]~items = 1, stmt["init"]["args"][1]["node"] = "name" then do
            movedCell = scope~lookup(stmt["init"]["args"][1]["name"])
            if movedCell \= .nil, movedCell~value~isA(.Array) then movedCell~value = .array~new
            if movedCell \= .nil, (left(movedCell~type, 11) = "unique_ptr<" | left(movedCell~type, 11) = "shared_ptr<") then movedCell~value = .nil
          end
        end
      end
      else do
        value = self~defaultValue(stmt["type"])
        if wordpos(stmt["type"], "int long double float bool char size_t unsigned") > 0 then value~initialized = 0
      end
      if stmt~hasIndex("static"), stmt["static"] then do
        writer = "main"
        if self~methodStack~items > 0 then writer = self~methodStack[self~methodStack~items]
        staticKey = writer || ":" || stmt["name"]
        value~isStatic = 1
        value~initialized = 1
        if value~value~isA(.Array) then do
          do elem over value~value
            elem~initialized = 1
            elem~isStatic = 1
          end
        end
        if self~statics~hasIndex(staticKey) then value = self~statics[staticKey]
        else self~statics[staticKey] = value
      end
      if stmt~hasIndex("const") then value~isConst = stmt["const"]
      if left(stmt["type"], 9) \= "weak_ptr<", left(value~type, 11) = "shared_ptr<", value~value~isA(.Directory), value~value~hasIndex("refcount"), stmt~hasIndex("init"), stmt["init"] \= .nil, (stmt["init"]["node"] = "name" | self~locks(stmt["init"])) then value~value["refcount"][1] += 1
      scope~define(stmt["name"], value)
      if right(stmt["type"], 1) = "&", self~isReference(stmt["init"]) then scope~refs[stmt["name"]] = strip(strip(left(stmt["type"], length(stmt["type"]) - 1), "T", "&"))
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "enumdecl" then do
      do entry over stmt["values"]
        self~globals~define(entry["name"], .CppValue~new(stmt["name"], entry["value"]))
        self~globals~define(stmt["name"] || "::" || entry["name"], .CppValue~new(stmt["name"], entry["value"]))
      end
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "structured" then do
      value = self~eval(stmt["init"], scope, thisObject)
      do i = 1 to stmt["names"]~items
        if value~value~isA(.CppObject) then do
          if i = 1 then scope~define(stmt["names"][i], value~value~fields["first"]~copy)
          else scope~define(stmt["names"][i], value~value~fields["second"]~copy)
        end
        else scope~define(stmt["names"][i], value~value[i]~copy)
      end
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "goto" then return .CppDir~of("kind", "goto", "label", stmt["label"])
    when stmt["node"] = "label" then return .CppDir~of("kind", "normal")
    when stmt["node"] = "expr" then do
      self~eval(stmt["expr"], scope, thisObject)
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "if" then do
      ifScope = scope
      if stmt~hasIndex("init"), stmt["init"] \= .nil then do
        ifScope = .CppScope~new(scope)
        self~exec(stmt["init"], ifScope, thisObject)
      end
      if self~eval(stmt["cond"], ifScope, thisObject)~truthy then return self~exec(stmt["then"], ifScope, thisObject)
      if stmt["else"] \= .nil then return self~exec(stmt["else"], ifScope, thisObject)
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "while" then do
      do while self~evalFresh(stmt["cond"], scope, thisObject)~truthy
        signal = self~exec(stmt["body"], scope, thisObject)
        if signal["kind"] = "break" then leave
        if signal["kind"] \= "normal" & signal["kind"] \= "continue" then return signal
        steps += 1
        if steps > stepLimit then raise syntax 93.900 additional ("step limit in while")
      end
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "dowhile" then do
      do forever
        signal = self~exec(stmt["body"], scope, thisObject)
        if signal["kind"] = "break" then leave
        if signal["kind"] = "return" then return signal
        if \self~evalFresh(stmt["cond"], scope, thisObject)~truthy then leave
      end
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "for" then do
      child = .CppScope~new(scope)
      if stmt["init"] \= .nil then do
        if stmt["init"]["node"] = "block" then do
          do initStmt over stmt["init"]["stmts"]
            self~exec(initStmt, child, thisObject)
          end
        end
        else self~exec(stmt["init"], child, thisObject)
      end
      do forever
        if stmt["cond"] \= .nil & \self~evalFresh(stmt["cond"], child, thisObject)~truthy then leave
        signal = self~exec(stmt["body"], child, thisObject)
        if signal["kind"] = "break" then leave
        if signal["kind"] = "return" then return signal
        if stmt["step"] \= .nil then self~evalFresh(stmt["step"], child, thisObject)
        steps += 1
        if steps > stepLimit then raise syntax 93.900 additional ("step limit in for")
      end
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "rangefor" then do
      range = self~eval(stmt["range"], scope, thisObject)
      items = range~value
      if left(range~type, 4) = "map<" | left(range~type, 14) = "unordered_map<" then do
        items = self~mapPairs(range)
      end
      if left(range~type, 4) = "set<" | left(range~type, 14) = "unordered_set<" then do
        items = .array~new
        keys = .array~new
        do setKey over range~value
          keys~append(setKey)
        end
        do si = 1 to keys~items
          do sj = si + 1 to keys~items
            if datatype(keys[si], "N"), datatype(keys[sj], "N"), keys[sj] < keys[si] then do
              tmpKey = keys[si]; keys[si] = keys[sj]; keys[sj] = tmpKey
            end
            else if \datatype(keys[si], "N"), keys[sj] < keys[si] then do
              tmpKey = keys[si]; keys[si] = keys[sj]; keys[sj] = tmpKey
            end
          end
        end
        do setKey over keys
          if datatype(setKey, "N") then items~append(.CppValue~new("int", setKey))
          else items~append(.CppValue~new("string", setKey))
        end
      end
      if range~type = "string" then do
        items = .array~new
        do i = 1 to length(range~value)
          items~append(.CppValue~new("char", c2d(substr(range~value, i, 1))))
        end
      end
      do item over items
        child = .CppScope~new(scope)
        rangeItem = item
        if stmt~hasIndex("bindNames") then do
          child~define(stmt["bindNames"][1], item~value~fields["first"])
          if stmt["bindNames"]~items > 1 then child~define(stmt["bindNames"][2], item~value~fields["second"])
        end
        else if right(stmt["type"], 1) = "&" then do; child~define(stmt["name"], item); child~refs[stmt["name"]] = "auto"; end
        else if item~value~isA(.Array) | item~value~isA(.CppObject) then child~define(stmt["name"], item~copy)
        else child~define(stmt["name"], item)
        signal = self~exec(stmt["body"], child, thisObject)
        if signal["kind"] = "break" then leave
        if signal["kind"] = "return" then return signal
      end
      if range~type = "string", stmt["range"]["node"] = "name" then do
        rebuilt = ""
        do item over items
          if datatype(item~value, "N") then rebuilt ||= d2c(item~value // 256, 1)
          else rebuilt ||= item~value
        end
        rangeCell = scope~lookup(stmt["range"]["name"])
        if rangeCell \= .nil then rangeCell~value = rebuilt
      end
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "throw" then do
      value = self~currentException
      if value = .nil then value = .CppValue~new("string", "throw")
      if stmt["expr"] \= .nil then do
        value = self~eval(stmt["expr"], scope, thisObject)
        if wordpos(stmt["expr"]["node"], "name member index") > 0 then do
          thrownLiteral = value~isLiteral
          value = value~copy
          value~isLiteral = thrownLiteral
        end
      end
      return .CppDir~of("kind", "throw", "value", value)
    end
    when stmt["node"] = "try" then return self~execTry(stmt, scope, thisObject)
    when stmt["node"] = "coyield" then do
      self~generatorValues~append(self~eval(stmt["expr"], scope, thisObject)~copy)
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "return" then do
      value = .CppValue~new("void", 0)
      if stmt["expr"] \= .nil then value = self~eval(stmt["expr"], scope, thisObject)
      return .CppDir~of("kind", "return", "value", value)
    end
    when stmt["node"] = "break" then return .CppDir~of("kind", "break")
    when stmt["node"] = "continue" then return .CppDir~of("kind", "continue")
    when stmt["node"] = "switch" then do
      value = self~eval(stmt["expr"], scope, thisObject)
      matched = 0
      do case over stmt["cases"]
        if \matched then do
          if case["value"] = .nil then matched = 1
          else if self~eval(case["value"], scope, thisObject)~value = value~value then matched = 1
        end
        if matched then do
          do s over case["stmts"]
            signal = self~exec(s, scope, thisObject)
            if signal["kind"] = "break" then return .CppDir~of("kind", "normal")
            if signal["kind"] \= "normal" then return signal
          end
        end
      end
      return .CppDir~of("kind", "normal")
    end
    otherwise raise syntax 93.900 additional ("cannot execute" stmt["node"])
  end
::method evalArgs
  use strict arg argNodes, scope, thisObject
  args = .array~new
  do node over argNodes
    args~append(self~eval(node, scope, thisObject))
  end
  return args
::method lvalue
  /* returns directory with get/set via holder object + key */
  use strict arg node, scope, thisObject
  select
    when node["node"] = "name" then do
      name = node["name"]
      value = scope~lookup(name)
      if value = .nil, self~spaceName(name) \= name then value = self~globals~vars[self~spaceName(name)]
      if value = .nil, thisObject \= .nil, thisObject~fields~hasIndex(name) then ,
        return .CppDir~of("holder", thisObject~fields, "key", name)
      if value = .nil, thisObject \= .nil then do
        staticKey = thisObject~className || "::" || name
        if self~globals~vars~hasIndex(staticKey) then ,
          return .CppDir~of("holder", self~globals~vars, "key", staticKey)
      end
      if value = .nil then do
        do key over self~functions
          parse var key fnName "/" .
          if fnName = name then return .CppValue~new("functionptr", name)
        end
        raise syntax 93.900 additional ("undeclared identifier" name)
      end
      /* find defining scope */
      s = scope
      do while s \= .nil
        if s == self~globals then do
          inSpace = self~spaceName(name); if s~vars~hasIndex(inSpace) then return .CppDir~of("holder", s~vars, "key", inSpace)
        end
        if s~vars~hasIndex(name) then return .CppDir~of("holder", s~vars, "key", name)
        s = s~parent
      end
    end
    when node["node"] = "member" then do
      object = self~eval(node["object"], scope, thisObject)
      if object~type = "object" then object = .CppValue~new(object~value~className, object~value)
      if right(object~type, 1) = "*" then do
        if object~value = .nil then raise syntax 93.900 additional ("null pointer member - UB refused")
        object = object~value["holder"][object~value["key"]]
      end
      if object~type = "iterator" then do
        object = object~value["holder"][object~value["key"]]
        if object = .nil then raise syntax 93.900 additional ("end iterator dereference - UB refused")
      end
      if object~value~isA(.Array) then do
        if node["member"] = "first" then return .CppDir~of("holder", object~value, "key", 1)
        if node["member"] = "second" then return .CppDir~of("holder", object~value, "key", 2)
      end
      return .CppDir~of("holder", object~value~fields, "key", node["member"])
    end
    when node["node"] = "index" then do
      object = self~eval(node["object"], scope, thisObject)
      indexValue = self~eval(node["index"], scope, thisObject)
      if object~value~isA(.CppObject) then do
        m = self~findMethod(object~value~className, "operator[]", 1)
        if m = .nil then raise syntax 93.900 additional ("no operator[] in" object~type)
        return .CppDir~of("holder", .array~of(self~invoke(m, .array~of(indexValue), object~value)), "key", 1)
      end
      if right(object~type, 1) = "*" then do
        if object~value = .nil then raise syntax 93.900 additional ("null pointer index - UB refused")
        key = object~value["key"] + indexValue~value
        if object~value~hasIndex("allocBytes") then do
          elemType = left(object~type, length(object~type) - 1)
          elemSize = 1
          if elemType = "int" | elemType = "unsigned" | elemType = "float" then elemSize = 4
          if elemType = "long" | elemType = "double" | right(elemType, 1) = "*" then elemSize = 8
          if elemType = "short" then elemSize = 2
          if (indexValue~value + 1) * elemSize > object~value["allocBytes"] then ,
            raise syntax 93.900 additional ("typed index out of bounds for allocation - UB refused")
        end
        if key < 1 | key > object~value["holder"]~items then raise syntax 93.900 additional ("index out of bounds - UB refused")
        return .CppDir~of("holder", object~value["holder"], "key", key)
      end
      if left(object~type, 4) = "map<" | left(object~type, 14) = "unordered_map<" | left(object~type, 9) = "flat_map<" then do
        key = indexValue~toString
        if \object~value~hasIndex(key) then do
          mapValueType = "int"
          if pos(",", object~type) > 0 then do
            mapValueType = substr(object~type, pos(",", object~type) + 1)
            mapValueType = left(mapValueType, length(mapValueType) - 1)
          end
          object~value[key] = self~defaultValue(mapValueType)
        end
        return .CppDir~of("holder", object~value, "key", key)
      end
      index = indexValue~value
      if index < 0 | index >= object~value~items then ,
        raise syntax 93.900 additional ("index" index "out of bounds, size" object~value~items "- UB refused")
      return .CppDir~of("holder", object~value, "key", index + 1)
    end
    when node["node"] = "unary" & node["op"] = "*" then do
      pointer = self~eval(node["operand"], scope, thisObject)
      if pointer~value = .nil then raise syntax 93.900 additional ("null pointer dereference - UB refused")
      return pointer~value
    end
    when node["node"] = "assign" then return .CppDir~of("holder", .array~of(self~eval(node, scope, thisObject)), "key", 1)
    when node["node"] = "ternary" then do
      if self~eval(node["cond"], scope, thisObject)~truthy then return self~lvalue(node["then"], scope, thisObject)
      return self~lvalue(node["else"], scope, thisObject)
    end
    when node["node"] = "call" then do
      cell = self~evalCall(node, scope, thisObject)
      return .CppDir~of("holder", .array~of(cell), "key", 1, "cell", cell)
    end
    otherwise raise syntax 93.900 additional ("not an lvalue:" node["node"])
  end
::method evalFresh
  use strict arg node, scope, thisObject
  self~modifiedNames = .directory~new
  return self~eval(node, scope, thisObject)
::method spaceName                         /* the name as the namespace, or one around it, has it */
  use strict arg name
  space = self~currentNamespace
  if space = .nil | pos("::", name) > 0 then return name
  do while space \= ""
    if self~globals~vars~hasIndex(space || name) then return space || name
    space = left(space, length(space) - 2); cut = lastpos("::", space)
    if cut = 0 then space = ""; else space = left(space, cut + 1)
  end
  return name
::method noteModification
  use strict arg name
  if self~modifiedNames~hasIndex(name) then ,
    raise syntax 93.900 additional ("unsequenced modification of" name "- UB refused")
  self~modifiedNames[name] = 1
::method eval
  expose output input inputPos classes
  numeric digits 40
  use strict arg node, scope, thisObject
  select
    when node["node"] = "literal" then do
      if node["type"] = "int" | node["type"] = "unsigned" | node["type"] = "long" | node["type"] = "unsigned long" then return .CppValue~new(node["type"], node["value"] + 0)
      if node["type"] = "double" then return .CppValue~new("double", node["value"] + 0)
      if node["type"] = "char" then return .CppValue~new("char", node["value"] + 0)
      made = .CppValue~new(node["type"], node["value"]); if node["type"] = "string" then made~isLiteral = 1
      return made
    end
    when node["node"] = "aggregate" then do
      aggValues = .array~new
      do aggItem over node["args"]
        aggValues~append(self~eval(aggItem, scope, thisObject))
      end
      if self~classes~hasIndex(node["type"]) then do
        aggObject = self~construct(node["type"], .array~new)
        fieldIndex = 1
        do m over self~classes[node["type"]]["members"]
          if m["node"] = "field", fieldIndex <= aggValues~items then do
            aggObject~value~fields[m["name"]] = self~memberValue(aggValues[fieldIndex], m["type"])
            aggObject~value~fields[m["name"]]~initialized = 1
            fieldIndex += 1
          end
        end
        return aggObject
      end
      if left(node["type"], 4) = "map<" | pos("map<", node["type"]) > 0 then do
        mapDir = .directory~new
        do mapItem over aggValues
          if mapItem~value~isA(.CppObject) then mapDir[mapItem~value~fields["first"]~toString] = mapItem~value~fields["second"]
          else if mapItem~value~isA(.Array) then mapDir[mapItem~value[1]~toString] = mapItem~value[2]
        end
        return .CppValue~new("map<int,int>", mapDir)
      end
      return .CppValue~new(node["type"], aggValues)
    end
    when node["node"] = "initlist" then do
      initValues = .array~new
      do initItem over node["items"]
        initValues~append(self~eval(initItem, scope, thisObject))
      end
      if initValues~items = 2 then do
        pairObject = .CppObject~new("pair")
        pairObject~fields["first"] = initValues[1]
        pairObject~fields["second"] = initValues[2]
        return .CppValue~new("pair", pairObject)
      end
      return .CppValue~new("initlist", initValues)
    end
    when node["node"] = "typeidtype" then return .CppValue~new("type_info", node["type"])
    when node["node"] = "typeid" then do
      value = self~eval(node["operand"], scope, thisObject)
      if right(value~type, 1) = "*", value~value \= .nil then do
        target = value~value["holder"][value~value["key"]]
        if target~value~isA(.CppObject) then return .CppValue~new("type_info", target~value~className)
      end
      if value~value~isA(.CppObject) then return .CppValue~new("type_info", value~value~className)
      return .CppValue~new("type_info", value~type)
    end
    when node["node"] = "newarray" then do
      holder = .array~new
      do argNode over node["args"]
        holder~append(self~convert(self~eval(argNode, scope, thisObject), node["type"]))
      end
      if node["size"] \= .nil then do
        size = self~eval(node["size"], scope, thisObject)~value
        do while holder~items < size
          fresh = self~defaultValue(node["type"])
          if node["args"]~items = 0, \fresh~value~isA(.CppObject), \fresh~value~isA(.Array), fresh~type \= "string" then fresh~initialized = 0
          holder~append(fresh)
        end
      end
      return .CppValue~new(node["type"] || "*", .CppDir~of("holder", holder, "key", 1))
    end
    when node["node"] = "new" then do
      args = self~evalArgs(node["args"], scope, thisObject)
      self~allocCount += 1
      if self~failAllocAt = self~allocCount then do
        self~pendingThrow = .CppValue~new("string", "std::bad_alloc")
        raise syntax 93.900 additional ("CPP_THROW")
      end
      if self~classes~hasIndex(node["type"]) then do
        object = self~construct(node["type"], args)
        holder = .array~of(object)
        return .CppValue~new(node["type"] || "*", .CppDir~of("holder", holder, "key", 1))
      end
      cell = self~defaultValue(node["type"])
      if args~items > 0 then cell = self~convert(args[1], node["type"])
      holder = .array~of(cell)
      return .CppValue~new(node["type"] || "*", .CppDir~of("holder", holder, "key", 1))
    end
    when node["node"] = "delete" then do
      pointer = self~eval(node["operand"], scope, thisObject)
      if pointer~value \= .nil then do
        targetCell = pointer~value["holder"][pointer~value["key"]]
        if targetCell~expired then ,
          raise syntax 93.900 additional ("double delete - refused")
        if node["whole"], pointer~value["holder"]~isA(.Array) then do di = pointer~value["holder"]~items to 1 by -1
          item = pointer~value["holder"][di]
          if item~value~isA(.CppObject) then self~destroyObject(item~value)
          item~expired = 1
        end
        else if targetCell~value~isA(.CppObject) then self~destroyObject(targetCell~value)
        targetCell~expired = 1
      end
      return .CppValue~new("void", 0)
    end
    when node["node"] = "this" then return .CppValue~new(thisObject~className || "*", .CppDir~of("holder", .CppDir~of("self", .CppValue~new(thisObject~className, thisObject)), "key", "self"))
    when node["node"] = "name" then do
      name = node["name"]
      if left(name, 2) = "::" then do
        globalCell = self~globals~lookup(substr(name, 3))
        if globalCell \= .nil then return globalCell
      end
      if name = "cout" | name = "std::cout" then return .CppValue~new("ostream", "cout")
      if name = "cin" | name = "std::cin" then return .CppValue~new("istream", "cin")
      if name = "endl" | name = "std::endl" then return .CppValue~new("string", "0a"x)
      if name = "nullopt" | name = "std::nullopt" then return .CppValue~new("optional<int>", .nil)
      if pos("npos", name) > 0 then return .CppValue~new("size_t", 18446744073709551615)
      if name = "scientific" | name = "std::scientific" | name = "defaultfloat" | name = "std::defaultfloat" then return .CppValue~new("manipulator", name)
      if name = "fixed" | name = "std::fixed" then do
        self~formatFixed = 1
        return .CppValue~new("manipulator", "fixed")
      end
      if node~hasIndex("templateArgs"), pos("is_", name) > 0 then do
        traitType = node["templateArgs"][1]
        traitResult = 0
        if pos("is_integral", name) > 0 then traitResult = wordpos(traitType, "int long short char bool unsigned size_t") > 0
        if pos("is_floating_point", name) > 0 then traitResult = wordpos(traitType, "double float") > 0
        if pos("is_pointer", name) > 0 then traitResult = right(traitType, 1) = "*"
        if pos("is_same", name) > 0 then traitResult = node["templateArgs"][1] = node["templateArgs"][2]
        if pos("is_void", name) > 0 then traitResult = traitType = "void"
        if pos("is_class", name) > 0 then traitResult = self~classes~hasIndex(traitType)
        return .CppValue~new("bool", traitResult)
      end
      if pos("boolalpha", name) > 0 then return .CppValue~new("manipulator", name)
      if name = "left" | name = "std::left" | name = "right" | name = "std::right" then return .CppValue~new("manipulator", name)
      if name = "uppercase" | name = "std::uppercase" | name = "nouppercase" | name = "std::nouppercase" then return .CppValue~new("manipulator", name)
      if name = "hex" | name = "std::hex" | name = "dec" | name = "std::dec" | name = "oct" | name = "std::oct" then do
        if pos("hex", name) > 0 then self~formatBase = 16
        else if pos("oct", name) > 0 then self~formatBase = 8
        else self~formatBase = 10
        return .CppValue~new("manipulator", name)
      end
      if pos("::", name) > 0 then do
        inClass = self~classStatic(name, node, scope); if inClass \= .nil then return inClass
      end
      value = scope~lookup(name)
      if self~currentNamespace \= .nil, self~currentNamespace \= "", pos("::", name) = 0 then do
        localScope = scope
        isLocal = 0
        do while localScope \= .nil, localScope \= self~globals
          if localScope~vars~hasIndex(name) then isLocal = 1
          localScope = localScope~parent
        end
        if \isLocal then do
          inSpace = self~spaceName(name); if inSpace \= name then value = self~globals~vars[inSpace]
        end
      end
      if value \= .nil then do
        if self~modifiedNames~hasIndex(name) then ,
          raise syntax 93.900 additional ("unsequenced read of modified" name "- UB refused")
        if value~partial then raise syntax 93.900 additional ("partially initialized read of" name "- UB refused")
        if value~expired then raise syntax 93.900 additional ("expired cell read - UB refused")
        if \value~initialized then raise syntax 93.900 additional ("uninitialized read of" name "- UB refused")
        if self~recording then do
          readLine = self~currentLine
          if node~hasIndex("line") then readLine = node["line"]
          self~readLedger~append(.CppDir~of("step", self~steps, "where", name, "line", readLine, "value", value~toString))
        end
        return value
      end
      if thisObject \= .nil, thisObject~fields~hasIndex(name) then return thisObject~fields[name]
      if thisObject \= .nil then do
        staticValue = self~globals~lookup(thisObject~className || "::" || name)
        if staticValue \= .nil then return staticValue
      end
      do key over self~functions
        parse var key fnName "/" .
        if fnName = name then return .CppValue~new("functionptr", name)
      end
      raise syntax 93.900 additional ("undeclared identifier" name)
    end
    when node["node"] = "fold" then do
      pack = scope~lookup(node["name"])
      total = 0
      if node["op"] = "*" then total = 1
      if node["init"] \= .nil then total = self~eval(node["init"], scope, thisObject)~value
      do item over pack~value
        if node["op"] = "+" then total += item~value
        else total *= item~value
      end
      return .CppValue~new("int", total)
    end
    when node["node"] = "comma" then do
      self~eval(node["left"], scope, thisObject)
      self~modifiedNames = .directory~new
      return self~eval(node["right"], scope, thisObject)
    end
    when node["node"] = "binary" then return self~evalBinary(node, scope, thisObject)
    when node["node"] = "unary" then do
      op = node["op"]
      if op = "&" then do
        if node["operand"]["node"] = "name" then do
          do key over self~functions
            parse var key fnName "/" .
            if fnName = node["operand"]["name"] then return .CppValue~new("functionptr", fnName)
          end
        end
        if node["operand"]["node"] = "index" then do
          object = self~eval(node["operand"]["object"], scope, thisObject)
          indexValue = self~eval(node["operand"]["index"], scope, thisObject)
          if right(object~type, 2) = "[]" then do
            if indexValue~value < 0 | indexValue~value > object~value~items then ,
              raise syntax 93.900 additional ("address out of bounds - UB refused")
            return .CppValue~new("int*", .CppDir~of("holder", object~value, "key", indexValue~value + 1))
          end
        end
        ref = self~lvalue(node["operand"], scope, thisObject)
        target = ref["holder"][ref["key"]]
        return .CppValue~new(target~type || "*", ref)
      end
      if op = "*" then do
        pointerValue = self~eval(node["operand"], scope, thisObject)
        if pointerValue~type = "functionptr" then return pointerValue
        if pointerValue~value~isA(.Directory), pointerValue~value~hasIndex("effective") then do
          baseType = left(pointerValue~type, length(pointerValue~type) - 1)
          eff = pointerValue~value["effective"]
          if eff \= baseType, eff \= "void", \((eff = "int" & baseType = "unsigned") | (eff = "unsigned" & baseType = "int")) then ,
            raise syntax 93.900 additional ("effective type violation: allocation holds" eff "not" baseType "- UB refused")
        end
        if pointerValue~value~isA(.Directory), pointerValue~value~hasIndex("offset"), pointerValue~value["offset"] \= 0 then ,
          raise syntax 93.900 additional ("one-past-end dereference - UB refused")
        if pointerValue~value = .nil then raise syntax 93.900 additional ("null pointer dereference - UB refused")
        if pointerValue~value~isA(.Directory), pointerValue~value~hasIndex("expired"), pointerValue~value["expired"][1] then ,
          raise syntax 93.900 additional ("iterator invalidated by reallocation - UB refused")
        ref = pointerValue~value
        if ref["holder"]~isA(.Array), ref["key"] > ref["holder"]~items then ,
          raise syntax 93.900 additional ("one-past-end dereference - UB refused")
        target = ref["holder"][ref["key"]]
        if target~partial then raise syntax 93.900 additional ("partially initialized read - UB refused")
        if target~expired then raise syntax 93.900 additional ("dangling pointer dereference - UB refused")
        if \target~initialized then raise syntax 93.900 additional ("uninitialized read through pointer - UB refused")
        return target
      end
      if op = "++" | op = "--" then do
        if node["operand"]["node"] = "name" then self~noteModification(node["operand"]["name"])
        savedModified = self~modifiedNames
        self~modifiedNames = .directory~new
        operandValue = self~eval(node["operand"], scope, thisObject)
        self~modifiedNames = savedModified
        if operandValue~value~isA(.CppObject) then do
          m = self~findMethod(operandValue~value~className, "operator" || op, 0)
          if m \= .nil then return self~invoke(m, .array~new, operandValue~value)
        end
        ref = self~lvalue(node["operand"], scope, thisObject)
        current = ref["holder"][ref["key"]]
        delta = 1
        if op = "--" then delta = -1
        if current~value~isA(.Directory), current~value~hasIndex("key") then do
          current~value = .CppDir~of("holder", current~value["holder"], "key", current~value["key"] + delta)
          return current
        end
        updated = self~convert(.CppValue~new("double", current~value + delta), current~type)
        current~value = updated~value
        updated = current
        ref["holder"][ref["key"]] = updated
        return updated
      end
      operand = self~eval(node["operand"], scope, thisObject)
      select
        when operand~value~isA(.CppObject), wordpos(op, "- + ! ~") > 0 then do
          m = self~findMethod(operand~value~className, "operator" || op, 0)
          if m \= .nil then return self~invoke(m, .array~new, operand~value)
          raise syntax 93.900 additional ("no operator" op "in" operand~type)
        end
        when op = "-" then do
          promoted = operand~type
          if pos("|" || promoted || "|", "|char|signed char|unsigned char|short|unsigned short|bool|") > 0 then promoted = "int"
          if promoted = "int", operand~value = -2147483648 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
          return self~convert(.CppValue~new("double", -operand~value), promoted)
        end
        when op = "+" then do
          if pos("|" || operand~type || "|", "|char|signed char|unsigned char|short|unsigned short|bool|") > 0 then return .CppValue~new("int", operand~value)
          return operand
        end
        when op = "!" then return .CppValue~new("bool", \operand~truthy)
        when op = "~" then do
          promoted = operand~type
          if pos("|" || promoted || "|", "|char|signed char|unsigned char|short|unsigned short|bool|") > 0 then promoted = "int"
          return self~convert(.CppValue~new("double", -operand~value - 1), promoted)
        end
        otherwise raise syntax 93.900 additional ("bad unary" op)
      end
    end
    when node["node"] = "postfix" then do
      if node["operand"]["node"] = "name" then self~noteModification(node["operand"]["name"])
      savedModified = self~modifiedNames
      self~modifiedNames = .directory~new
      operandValue = self~eval(node["operand"], scope, thisObject)
      self~modifiedNames = savedModified
      if operandValue~value~isA(.CppObject) then do
        m = self~findMethod(operandValue~value~className, "operator" || node["op"], 1)
        if m \= .nil then return self~invoke(m, .array~of(.CppValue~new("int", 0)), operandValue~value)
        m = self~findMethod(operandValue~value~className, "operator" || node["op"], 0)
        if m \= .nil then do
          oldObject = operandValue~copy
          self~invoke(m, .array~new, operandValue~value)
          return oldObject
        end
      end
      ref = self~lvalue(node["operand"], scope, thisObject)
      current = ref["holder"][ref["key"]]
      if current~isConst then raise syntax 93.900 additional ("increment of const - refused")
      delta = 1
      if node["op"] = "--" then delta = -1
      old = current~copy
      if right(current~type, 1) = "*", current~value~isA(.Directory) then do
        oldRef = .CppDir~of("holder", current~value["holder"], "key", current~value["key"])
        old = .CppValue~new(current~type, oldRef)
        current~value = .CppDir~of("holder", current~value["holder"], "key", current~value["key"] + delta)
        ref["holder"][ref["key"]] = current
        return old
      end
      converted = self~convert(.CppValue~new("double", current~value + delta), current~type)
      current~value = converted~value
      ref["holder"][ref["key"]] = current
      return old
    end
    when node["node"] = "assign" then do
      if node["left"]["node"] = "index" then do
        object = self~eval(node["left"]["object"], scope, thisObject)
        if object~type = "string" then do
          strIndex = self~eval(node["left"]["index"], scope, thisObject)~value
          right = self~eval(node["right"], scope, thisObject)
          ref = self~lvalue(node["left"]["object"], scope, thisObject)
          cell = ref["holder"][ref["key"]]
          ch = right~toString
          if datatype(right~value, "N") then ch = d2c(right~value // 256)
          cell~value = left(cell~value, strIndex) || ch || substr(cell~value, strIndex + 2)
          return right
        end
        if object~value~isA(.Directory), object~value~hasIndex("bytePointer") then do
          index = self~eval(node["left"]["index"], scope, thisObject)~value
          if object~value~hasIndex("allocBytes"), index >= object~value["allocBytes"] then ,
            raise syntax 93.900 additional ("byte index out of bounds - UB refused")
          right = self~eval(node["right"], scope, thisObject)
          cell = object~value["holder"][object~value["key"]]
          if cell~expired then raise syntax 93.900 additional ("use after free - UB refused")
          if cell~value~isA(.Directory) then do
            if index > 0, right~value \= 0 then ,
              raise syntax 93.900 additional ("pointer representation corruption - UB refused")
            return right
          end
          if cell~value~isA(.CppObject) then do
            fake = .CppDir~of("node", "sizeof", "type", cell~value~className)
            structSize = self~eval(fake, scope, thisObject)~value
            if index >= structSize then raise syntax 93.900 additional ("byte index out of bounds - UB refused")
            decl = self~classes[cell~value~className]
            offset = 0
            handled = 0
            do m over decl["members"]
              if m["node"] = "field" then do
                fieldSize = 8
                if m["type"] = "char" | m["type"] = "bool" then fieldSize = 1
                if m["type"] = "int" | m["type"] = "unsigned" | m["type"] = "float" then fieldSize = 4
                if m["type"] = "short" then fieldSize = 2
                alignment = fieldSize
                if alignment > 8 then alignment = 8
                if offset // alignment \= 0 then offset += alignment - (offset // alignment)
                if index >= offset, index < offset + fieldSize then do
                  fieldCell = cell~value~fields[m["name"]]
                  byteIndex = index - offset
                  oldByte = trunc(fieldCell~value / (256 ** byteIndex)) // 256
                  if oldByte < 0 then oldByte += 256
                  fieldCell~value = fieldCell~value - oldByte * (256 ** byteIndex) + (right~value // 256) * (256 ** byteIndex)
                  fieldCell~initialized = 1
                  handled = 1
                  leave
                end
                offset += fieldSize
              end
            end
            if \handled then cell~value~fields["__pad" || index] = .CppValue~new("unsigned char", right~value // 256)
            return right
          end
          if cell~type = "int" | cell~type = "unsigned" | cell~type = "float" then do
            if index >= 4 then raise syntax 93.900 additional ("byte index out of bounds - UB refused")
          end
          numeric digits 40
          oldByte = trunc(cell~value / (256 ** index)) // 256
          if oldByte < 0 then oldByte += 256
          cell~value = cell~value - oldByte * (256 ** index) + (right~value // 256) * (256 ** index)
          if \cell~initialized then cell~partial = 1
          cell~initialized = 1
          self~recordWrite("byte", "", cell)
          return right
        end
      end
      ref = self~lvalue(node["left"], scope, thisObject)
      right = self~eval(node["right"], scope, thisObject)
      if node["left"]["node"] = "name" then do
        /* C++17: in every assignment the right side is done before the left */
        self~modifiedNames~remove(node["left"]["name"])
        self~noteModification(node["left"]["name"])
      end
      if node["op"] \= "=" then do
        current = ref["holder"][ref["key"]]
        if current~value~isA(.CppObject) then do
          compoundMethod = self~findMethod(current~value~className, "operator" || node["op"], 1)
          if compoundMethod \= .nil then do
            compoundRight = self~eval(node["right"], scope, thisObject)
            return self~invoke(compoundMethod, .array~of(compoundRight), current~value)
          end
        end
        binaryOp = left(node["op"], length(node["op"]) - 1)
        fake = .CppDir~of("node", "binary", "op", binaryOp, -
          "left", .CppDir~of("node", "literal", "type", current~type, "value", current~value), -
          "right", .CppDir~of("node", "literal", "type", right~type, "value", right~value))
        right = self~evalBinary(fake, scope, thisObject)
      end
      existing = ref["holder"][ref["key"]]
      if existing~isConst then raise syntax 93.900 additional ("assignment to const - refused")
      targetType = existing~type
      if node["left"]["node"] = "unary" then do
        pointerValue = self~eval(node["left"]["operand"], scope, thisObject)
        if right(pointerValue~type, 1) = "*" then targetType = left(pointerValue~type, length(pointerValue~type) - 1)
      end
      if node["left"]["node"] = "index" then do
        objectValue = self~eval(node["left"]["object"], scope, thisObject)
        if right(objectValue~type, 1) = "*" then targetType = left(objectValue~type, length(objectValue~type) - 1)
      end
      if node["op"] = "=", existing~value~isA(.CppObject) then do
        assignMethod = self~findMethod(existing~value~className, "operator=", 1)
        if assignMethod \= .nil then return self~invoke(assignMethod, .array~of(right), existing~value)
      end
      if node["op"] = "=", (left(targetType, 11) = "shared_ptr<" | left(targetType, 11) = "unique_ptr<") then do
        if existing == right then return existing
        old = .CppValue~new(existing~type, existing~value)
        if right~value~isA(.Directory) then existing~value = right~value; else existing~value = .nil
        source = self~movedFrom(node["right"])
        if source \= .nil then do; sourceRef = self~lvalue(source, scope, thisObject); sourceRef["holder"][sourceRef["key"]]~value = .nil; end
        else if (wordpos(node["right"]["node"], "name member index") > 0 | self~locks(node["right"])), existing~value \= .nil, existing~value~hasIndex("refcount") then existing~value["refcount"][1] += 1
        existing~initialized = 1
        self~releaseSmart(old)
        self~recordWrite(ref["key"], "", existing)
        return existing
      end
      converted = self~convert(right, targetType)
      if node["left"]["node"] = "member" then do                                /* a bit field keeps its bits */
        bits = self~bitsOf(node["left"], scope, thisObject)
        if bits > 0, datatype(converted~value, "W") then do
          kept = converted~value // 2 ** bits; if kept < 0 then kept += 2 ** bits
          if pos("unsigned", targetType) = 0, kept >= 2 ** (bits - 1) then kept -= 2 ** bits
          converted = .CppValue~new(targetType, kept)
        end
      end
      if node["left"]["node"] = "unary" then do
        pointerValue = self~eval(node["left"]["operand"], scope, thisObject)
        if pointerValue~value~isA(.Directory) then pointerValue~value["effective"] = targetType
      end
      /* mutate in place so references (shared CppValue) see the write */
      oldText = existing~toString
      existing~value = converted~value
      existing~type = converted~type
      existing~tainted = converted~tainted
      existing~initialized = 1
      ref["holder"][ref["key"]] = existing
      self~recordWrite(ref["key"], oldText, existing)
      return existing
    end
    when node["node"] = "ternary" then do
      condValue = self~eval(node["cond"], scope, thisObject)
      self~modifiedNames = .directory~new
      if condValue~truthy then selected = self~eval(node["then"], scope, thisObject)
      else selected = self~eval(node["else"], scope, thisObject)
      thenType = self~inferType(node["then"], scope, thisObject)
      elseType = self~inferType(node["else"], scope, thisObject)
      common = self~commonType(thenType, elseType)
      if common \= "" then return self~convert(selected, common)
      return selected
    end
    when node["node"] = "cast" then do
      if right(node["type"], 1) = "*", node["operand"]["node"] = "unary", node["operand"]["op"] = "&", node["operand"]["operand"]["node"] = "name" then do
        constCell = scope~lookup(node["operand"]["operand"]["name"])
        if constCell \= .nil, constCell~isConst then raise syntax 93.900 additional ("cast away const - refused")
      end
      return self~convert(self~eval(node["operand"], scope, thisObject), node["type"])
    end
    when node["node"] = "sizeof" then do
      sizes = .CppDir~of("char", 1, "bool", 1, "short", 2, "int", 4, "float", 4, "long", 8, "double", 8, "size_t", 8, "unsigned", 4, "unsigned long", 8, "long long", 8)
      size = 8
      if pos("[", node["type"]) > 0 then do
        baseType = left(node["type"], pos("[", node["type"]) - 1)
        size = 4
        if sizes~hasIndex(baseType) then size = sizes[baseType]
        rest = substr(node["type"], pos("[", node["type"]))
        do while pos("[", rest) > 0
          parse var rest "[" dim "]" rest
          if datatype(dim, "W") then size = size * dim
        end
        return .CppValue~new("size_t", size)
      end
      if sizes~hasIndex(node["type"]) then size = sizes[node["type"]]
      if right(node["type"], 1) = "*" then size = 8
      if self~classes~hasIndex(node["type"]) then do
        decl = self~classes[node["type"]]
        offset = 0
        alignment = 1; bitsLeft = 0; widest = 0
        do m over decl["members"]
          if m["node"] = "field", \(m~hasIndex("static") & m["static"]) then do
            if m~hasIndex("bits"), m["bits"] > 0, m["bits"] <= bitsLeft then do; bitsLeft -= m["bits"]; iterate; end
            bitsLeft = 0; if m~hasIndex("bits"), m["bits"] > 0, sizes~hasIndex(m["type"]) then bitsLeft = sizes[m["type"]] * 8 - m["bits"]
            fieldSize = 8
            if sizes~hasIndex(m["type"]) then fieldSize = sizes[m["type"]]
            if right(m["type"], 1) = "*" then fieldSize = 8
            if right(m["type"], 2) = "[]" then do
              elemType = left(m["type"], length(m["type"]) - 2)
              fieldSize = 4
              if sizes~hasIndex(elemType) then fieldSize = sizes[elemType]
              if m~hasIndex("arraySize"), m["arraySize"] \= .nil then fieldSize = fieldSize * m["arraySize"]["value"]
            end
            fieldAlignment = fieldSize
            if right(m["type"], 2) = "[]" then do
              elemType2 = left(m["type"], length(m["type"]) - 2)
              fieldAlignment = 4
              if sizes~hasIndex(elemType2) then fieldAlignment = sizes[elemType2]
            end
            if fieldAlignment > alignment then alignment = fieldAlignment
            remainder = offset // fieldAlignment
            if remainder > 0 then offset += fieldAlignment - remainder
            offset += fieldSize
            if decl["kind"] = "union" then do; widest = max(widest, fieldSize); offset = widest; end
          end
        end
        remainder = offset // alignment
        if remainder > 0 then offset += alignment - remainder
        size = offset
      end
      return .CppValue~new("size_t", size)
    end
    when node["node"] = "sizeofexpr" then do
      exprNode = node["expr"]
      if exprNode["node"] = "literal", exprNode["type"] = "string" then ,
        return .CppValue~new("size_t", length(exprNode["value"]) + 1)
      if exprNode["node"] = "assign" then do
        operandType = self~inferType(exprNode["left"], scope, thisObject)
        if operandType \= "" then do
          fake = .CppDir~of("node", "sizeof", "type", operandType)
          return self~eval(fake, scope, thisObject)
        end
      end
      if exprNode["node"] = "postfix" | exprNode["node"] = "unary" then do
        operandType = self~inferType(exprNode["operand"], scope, thisObject)
        if exprNode["node"] = "unary", exprNode["op"] = "*" then do
          if right(operandType, 1) = "*" then operandType = left(operandType, length(operandType) - 1)
        end
        if operandType \= "" then do
          fake = .CppDir~of("node", "sizeof", "type", operandType)
          return self~eval(fake, scope, thisObject)
        end
      end
      if exprNode["node"] = "index" then do
        objectType = self~inferType(exprNode["object"], scope, thisObject)
        if right(objectType, 2) = "[]" then do
          rowCell = scope~lookup(exprNode["object"]["name"])
          if rowCell \= .nil, rowCell~value~isA(.Array), rowCell~value~items > 0 then do
            row = rowCell~value[1]
            if row~value~isA(.Array) then return .CppValue~new("size_t", 4 * row~value~items)
          end
        end
      end
      if node["expr"]["node"] = "name" then do
        found = scope~lookup(node["expr"]["name"])
        if found \= .nil then value = found
        else value = self~eval(node["expr"], scope, thisObject)
      end
      else value = self~eval(node["expr"], scope, thisObject)
      if right(value~type, 2) = "[]" then do
        elemType = left(value~type, length(value~type) - 2)
        if right(elemType, 2) = "[]", value~value~items > 0 then do
          row = value~value[1]
          fakeExpr = .CppDir~of("node", "sizeofexpr", "expr", .CppDir~of("node", "literal", "type", elemType, "value", row~value))
          return .CppValue~new("size_t", self~eval(fakeExpr, scope, thisObject)~value * value~value~items)
        end
        fake = .CppDir~of("node", "sizeof", "type", elemType)
        return .CppValue~new("size_t", self~eval(fake, scope, thisObject)~value * value~value~items)
      end
      fake = .CppDir~of("node", "sizeof", "type", value~type)
      return self~eval(fake, scope, thisObject)
    end
    when node["node"] = "index" then do
      object = self~eval(node["object"], scope, thisObject)
      if left(object~type, 11) = "unique_ptr<" | left(object~type, 11) = "shared_ptr<" | left(object~type, 9) = "weak_ptr<" then do
        ptrIndex = self~eval(node["index"], scope, thisObject)~value
        return object~value["holder"][object~value["key"] + ptrIndex]
      end
      if object~type = "string" | object~type = "string_view" then do
        strIndex = self~eval(node["index"], scope, thisObject)~value
        if strIndex < 0 | strIndex >= length(object~value) then ,
          raise syntax 93.900 additional ("string index out of bounds - UB refused")
        return .CppValue~new("char", c2d(substr(object~value, strIndex + 1, 1)))
      end
      if left(object~type, 7) = "mdspan<" then do
        indexNode = node["index"]
        row = self~eval(indexNode["left"], scope, thisObject)~value
        col = self~eval(indexNode["right"], scope, thisObject)~value
        if row < 0 | row >= object~value["rows"] | col < 0 | col >= object~value["cols"] then ,
          raise syntax 93.900 additional ("mdspan index out of bounds - UB refused")
        return object~value["cells"][row * object~value["cols"] + col + 1]
      end
      if object~value~isA(.Directory), object~value~hasIndex("bytePointer") then do
        index = self~eval(node["index"], scope, thisObject)~value
        if object~value~hasIndex("allocBytes"), index >= object~value["allocBytes"] then ,
          raise syntax 93.900 additional ("byte index out of bounds - UB refused")
        cell = object~value["holder"][object~value["key"]]
        if cell~expired then raise syntax 93.900 additional ("use after free - UB refused")
        if cell~value~isA(.Directory) then return .CppValue~new("unsigned char", 0)
        if cell~value~isA(.CppObject) then do
          fake = .CppDir~of("node", "sizeof", "type", cell~value~className)
          structSize = self~eval(fake, scope, thisObject)~value
          if index >= structSize then raise syntax 93.900 additional ("byte index out of bounds - UB refused")
          if cell~value~fields~hasIndex("__pad" || index) then return cell~value~fields["__pad" || index]
          decl = self~classes[cell~value~className]
          offset = 0
          do m over decl["members"]
            if m["node"] = "field" then do
              fieldSize = 8
              if m["type"] = "char" | m["type"] = "bool" then fieldSize = 1
              if m["type"] = "int" | m["type"] = "unsigned" | m["type"] = "float" then fieldSize = 4
              if m["type"] = "short" then fieldSize = 2
              alignment = fieldSize
              if alignment > 8 then alignment = 8
              if offset // alignment \= 0 then offset += alignment - (offset // alignment)
              if index >= offset, index < offset + fieldSize then do
                fieldCell = cell~value~fields[m["name"]]
                byteIndex = index - offset
                byte = trunc(fieldCell~value / (256 ** byteIndex)) // 256
                if byte < 0 then byte += 256
                return .CppValue~new("unsigned char", byte)
              end
              offset += fieldSize
            end
          end
          raise syntax 93.900 additional ("indeterminate padding byte read - refused")
        end
        if cell~type = "int" | cell~type = "unsigned" | cell~type = "float" then do
          if index >= 4 then raise syntax 93.900 additional ("byte index out of bounds - UB refused")
        end
        if \cell~initialized then raise syntax 93.900 additional ("uninitialized byte read - UB refused")
        numeric digits 40
        byte = trunc(cell~value / (256 ** index)) // 256
        if byte < 0 then byte += 256
        return .CppValue~new("unsigned char", byte)
      end
      if object~value~isA(.CppObject) then do
        m = self~findMethod(object~value~className, "operator[]", 1)
        if m \= .nil then return self~invoke(m, .array~of(self~eval(node["index"], scope, thisObject)), object~value)
      end
      ref = self~lvalue(node, scope, thisObject)
      cell = ref["holder"][ref["key"]]
      if cell~expired then raise syntax 93.900 additional ("dangling array access - UB refused")
      if \cell~initialized then raise syntax 93.900 additional ("uninitialized array read - UB refused")
      return cell
    end
    when node["node"] = "member" then do
      object = self~eval(node["object"], scope, thisObject)
      if object~type = "object" then object = .CppValue~new(object~value~className, object~value)
      if right(object~type, 1) = "*" | left(object~type, 11) = "unique_ptr<" | left(object~type, 11) = "shared_ptr<" | left(object~type, 9) = "weak_ptr<" then ,
        object = object~value["holder"][object~value["key"]]
      if object~type = "iterator" then do
        object = object~value["holder"][object~value["key"]]
        if object = .nil then raise syntax 93.900 additional ("end iterator dereference - UB refused")
      end
      if left(object~type, 5) = "pair<" | left(object~type, 6) = "tuple<" then do
        if node["member"] = "first" then return object~value[1]
        if node["member"] = "second" then return object~value[2]
      end
      if object~value~isA(.CppObject) then do
        if object~value~fields~hasIndex(node["member"]) then do
          cell = object~value~fields[node["member"]]
          decl0 = self~classes[object~value~className]
          if decl0 \= .nil, decl0["kind"] = "union" then do
            do m0 over decl0["members"]
              if m0["node"] = "field", m0["name"] = node["member"], right(m0["type"], 2) = "[]" then do
                byteCells = .array~new
                unionValue = cell~value
                do bi = 1 to 4
                  byteCells~append(.CppValue~new("unsigned char", unionValue // 256))
                  unionValue = trunc(unionValue / 256)
                end
                return .CppValue~new(m0["type"], byteCells)
              end
            end
          end
          if cell~expired then raise syntax 93.900 additional ("dangling struct member - UB refused")
          if \cell~initialized then raise syntax 93.900 additional ("uninitialized struct member read - UB refused")
          decl = self~classes[object~value~className]
          if decl \= .nil, decl["kind"] = "union" then do
            do m over decl["members"]
              if m["node"] = "field", m["name"] = node["member"], m["type"] \= cell~type then do
                if m["type"] = "float" | m["type"] = "double" then ,
                  return .CppValue~new("double", self~bitsToFloat(cell~value))
                if m["type"] = "int" then return .CppValue~new("int", self~floatToBits(cell~value))
              end
            end
          end
          return cell
        end
        raise syntax 93.900 additional ("no member" node["member"] "in" object~type)
      end
      raise syntax 93.900 additional ("member access on non-object" object~type)
    end
    when node["node"] = "lambda" then do
      captures = .directory~new
      do cap over node["captures"]
        if cap~hasIndex("init") then do
          captures[cap["name"]] = self~eval(cap["init"], scope, thisObject)~copy
          iterate
        end
        captured = scope~lookup(cap["name"])
        if cap["byRef"] then captures[cap["name"]] = captured
        else captures[cap["name"]] = captured~copy
      end
      if node["captureAll"] = "&" then do
        s2 = scope
        do while s2 \= .nil
          do varName over s2~vars
            if \captures~hasIndex(varName) then captures[varName] = s2~vars[varName]
          end
          s2 = s2~parent
        end
      end
      if node["captureAll"] = "=" then do
        s2 = scope
        do while s2 \= .nil
          do varName over s2~vars
            if \captures~hasIndex(varName) then captures[varName] = s2~vars[varName]~copy
          end
          s2 = s2~parent
        end
      end
      lambda = .CppDir~of("params", node["params"], "body", node["body"], "captures", captures, "scopeVars", scope~vars, "type", "lambda")
      return .CppValue~new("lambda", lambda)
    end
    when node["node"] = "call" then return self~evalCall(node, scope, thisObject)
    otherwise raise syntax 93.900 additional ("cannot evaluate" node["node"])
  end
::method commonType
  use strict arg a, b
  if a = "" | b = "" then return ""
  if a = b then return a
  if a = "double" | b = "double" then return "double"
  if a = "float" | b = "float" then return "float"
  ranks = .CppDir~of("bool", 1, "char", 2, "signed char", 2, "unsigned char", 2, "short", 3, "unsigned short", 3, "int", 4, "unsigned", 5, "long", 6, "unsigned long", 7, "long long", 6, "size_t", 7)
  if \ranks~hasIndex(a) | \ranks~hasIndex(b) then return ""
  if ranks[a] < 4, ranks[b] < 4 then return "int"
  if ranks[a] >= ranks[b] then return a
  return b
::method promotedType                      /* what arithmetic makes of a small type */
  use strict arg type
  if pos("|" || type || "|", "|bool|char|signed char|unsigned char|short|unsigned short|") > 0 then return "int"
  return type
::method inferType
  use strict arg node, scope, thisObject
  select
    when node["node"] = "literal" then do
      if node~hasIndex("litType") then return node["litType"]
      return node["type"]
    end
    when node["node"] = "name" then do
      cell = scope~lookup(node["name"])
      if cell \= .nil then return cell~type
      do key over self~functions
        parse var key fnName "/" .
        if fnName = node["name"] then return "functionptr"
      end
      return ""
    end
    when node["node"] = "unary" then do
      if node["op"] = "!" then return "bool"
      operandType = self~inferType(node["operand"], scope, thisObject)
      if wordpos(node["op"], "- + ~") > 0 then return self~promotedType(operandType)
      return operandType
    end
    when node["node"] = "ternary" then return self~commonType(self~inferType(node["then"], scope, thisObject), self~inferType(node["else"], scope, thisObject))
    when node["node"] = "cast" then return node["type"]
    when node["node"] = "call" then do
      if node["callee"]["node"] = "name" then do
        key = node["callee"]["name"] || "/" || node["args"]~items
        if self~functions~hasIndex(key) then return self~functions[key][1]["type"]
      end
      return ""
    end
    when node["node"] = "binary" then do
      if wordpos(node["op"], "== != < > <= >= && ||") > 0 then return "bool"
      leftType = self~promotedType(self~inferType(node["left"], scope, thisObject))
      if node["op"] = "<<" | node["op"] = ">>" then return leftType
      return self~commonType(leftType, self~promotedType(self~inferType(node["right"], scope, thisObject)))
    end
    otherwise return ""
  end
::method evalBinary
  expose output input inputPos
  numeric digits 40
  use strict arg node, scope, thisObject
  op = node["op"]
  if op = "&&" then do
    left = self~eval(node["left"], scope, thisObject)
    if \left~truthy then return .CppValue~new("bool", 0)
    self~modifiedNames = .directory~new
    return .CppValue~new("bool", self~eval(node["right"], scope, thisObject)~truthy)
  end
  if op = "||" then do
    left = self~eval(node["left"], scope, thisObject)
    if left~truthy then return .CppValue~new("bool", 1)
    self~modifiedNames = .directory~new
    return .CppValue~new("bool", self~eval(node["right"], scope, thisObject)~truthy)
  end
  left = self~eval(node["left"], scope, thisObject)
  if left~type = "iterator" then do
    rightIter = self~eval(node["right"], scope, thisObject)
    if rightIter~type = "iterator" then do
      if op = "-" then return .CppValue~new("long", left~value["key"] - rightIter~value["key"])
      if op = "==" then return .CppValue~new("bool", left~value["key"] = rightIter~value["key"])
      if op = "!=" then return .CppValue~new("bool", left~value["key"] \= rightIter~value["key"])
    end
    if op = "+" then return .CppValue~new("iterator", .CppDir~of("holder", left~value["holder"], "key", left~value["key"] + rightIter~value))
    if op = "-" then return .CppValue~new("iterator", .CppDir~of("holder", left~value["holder"], "key", left~value["key"] - rightIter~value))
  end
  if op = "|" then do
    rightNode = node["right"]
    if rightNode["node"] = "name", pos("enumerate", rightNode["name"]) > 0 then do
      resultItems = .array~new
      itemIndex = 0
      do item over left~value
        pairObject = .CppObject~new("pair")
        pairObject~fields["first"] = .CppValue~new("int", itemIndex)
        pairObject~fields["second"] = item~copy
        resultItems~append(.CppValue~new("pair", pairObject))
        itemIndex += 1
      end
      return .CppValue~new("vector<pair>", resultItems)
    end
    if rightNode["node"] = "name", pos("reverse", rightNode["name"]) > 0 then do
      resultItems = .array~new
      do ri = left~value~items to 1 by -1
        resultItems~append(left~value[ri]~copy)
      end
      return .CppValue~new("vector<int>", resultItems)
    end
    if rightNode["node"] = "call" then do
      calleeName = ""
      if rightNode["callee"]["node"] = "name" then calleeName = rightNode["callee"]["name"]
      if pos("take", calleeName) > 0 | pos("drop", calleeName) > 0 then do
        countWanted = self~eval(rightNode["args"][1], scope, thisObject)~value
        resultItems = .array~new
        itemIndex = 0
        do item over left~value
          itemIndex += 1
          if pos("take", calleeName) > 0, itemIndex <= countWanted then resultItems~append(item~copy)
          if pos("drop", calleeName) > 0, itemIndex > countWanted then resultItems~append(item~copy)
        end
        return .CppValue~new("vector<int>", resultItems)
      end
      if pos("enumerate", calleeName) > 0 then do
        resultItems = .array~new
        itemIndex = 0
        do item over left~value
          pairObject = .CppObject~new("pair")
          pairObject~fields["first"] = .CppValue~new("int", itemIndex)
          pairObject~fields["second"] = item~copy
          resultItems~append(.CppValue~new("pair", pairObject))
          itemIndex += 1
        end
        return .CppValue~new("vector<pair>", resultItems)
      end
      if pos("filter", calleeName) > 0 | pos("transform", calleeName) > 0 then do
        lambdaValue = self~eval(rightNode["args"][1], scope, thisObject)
        resultItems = .array~new
        do item over left~value
          if pos("filter", calleeName) > 0 then do
            if self~callLambda(lambdaValue, .array~of(item), thisObject)~truthy then resultItems~append(item~copy)
          end
          else resultItems~append(self~callLambda(lambdaValue, .array~of(item), thisObject)~copy)
        end
        return .CppValue~new("vector<int>", resultItems)
      end
    end
  end
  if left(left~type, 5) = "simd<" then do
    right = self~eval(node["right"], scope, thisObject)
    simdItems = .array~new
    do si = 1 to left~value~items
      lv = left~value[si]~value
      rv = right~value[si]~value
      select
        when op = "+" then simdItems~append(.CppValue~new("int", lv + rv))
        when op = "-" then simdItems~append(.CppValue~new("int", lv - rv))
        when op = "*" then simdItems~append(.CppValue~new("int", lv * rv))
        otherwise simdItems~append(.CppValue~new("int", lv))
      end
    end
    return .CppValue~new(left~type, simdItems)
  end
  if op = "<=>" then do
    right = self~eval(node["right"], scope, thisObject)
    cmp = 0
    if left~value < right~value then cmp = -1
    if left~value > right~value then cmp = 1
    return .CppValue~new("int", cmp)
  end
  if op = ">>" & (left~type = "istream" | left~type = "stringstream") then right = .CppValue~new("void", 0)
  else do
    if op = "<<" | op = ">>" then self~modifiedNames = .directory~new
    right = self~eval(node["right"], scope, thisObject)
  end
  if (op = "&" | op = "|" | op = "^") & datatype(left~value, "N") & datatype(right~value, "N") then do
    numeric digits 40
    lv = trunc(left~value); rv = trunc(right~value)
    if lv < 0 then lv += 18446744073709551616
    if rv < 0 then rv += 18446744073709551616
    result = 0; bit = 1
    do 64
      lb = lv // 2; rb = rv // 2
      select
        when op = "&" then outBit = lb & rb
        when op = "|" then outBit = lb | rb
        otherwise outBit = lb \= rb
      end
      if outBit then result += bit
      lv = trunc(lv / 2); rv = trunc(rv / 2); bit = bit * 2
    end
    common = self~commonType(left~type, right~type)
    if common = "" then common = "int"
    if pos("|" || common || "|", "|char|signed char|unsigned char|short|unsigned short|bool|") > 0 then common = "int"
    return self~convert(.CppValue~new("double", result), common)
  end
  if (op = "<<" | op = ">>") & left~type \= "ostream" & left~type \= "stringstream" & left~type \= "istream" & left~type \= "ifstream" & left~type \= "ofstream" then do
    numeric digits 40
    width = 32; if left~type = "size_t" | pos("long", left~type) > 0 then width = 64
    if right~value < 0 | right~value >= width then raise syntax 93.900 additional ("shift out of range - UB refused")
    promoted = left~type
    if pos("|" || promoted || "|", "|char|signed char|unsigned char|short|unsigned short|bool|") > 0 then promoted = "int"
    if op = "<<" then do
      return self~convert(.CppValue~new("double", trunc(left~value * (2 ** right~value))), promoted)
    end
    if left~value >= 0 then return self~convert(.CppValue~new("double", trunc(left~value / (2 ** right~value))), promoted)
    return self~convert(.CppValue~new("double", -trunc((-left~value + (2 ** right~value) - 1) / (2 ** right~value))), promoted)
  end
  if op = "<<" & left~type = "ofstream" then do
    self~dummyFiles[left~value] ||= right~toString
    self~recordWrite(left~value, "", right)
    return left
  end
  if op = ">>" & left~type = "ifstream" then do
    ref = self~lvalue(node["right"], scope, thisObject)
    content = ""
    if self~dummyFiles~hasIndex(left~value) then content = self~dummyFiles[left~value]
    parse var content token .
    cell = .CppValue~new("string", token)
    ref["holder"][ref["key"]] = cell
    return left
  end
  if op = "<<" & left~type = "stringstream" then do
    if node["left"]["node"] = "name" then do
      ref = self~lvalue(node["left"], scope, thisObject)
      cell = ref["holder"][ref["key"]]
      cell~value ||= right~toString
      return cell
    end
    left~value ||= right~toString
    return left
  end
  if op = "<<" & left~type = "ostream" then do
    if right~value~isA(.CppObject), self~functions~hasIndex("operator<</2") then do
      self~callFunction("operator<<", .array~of(left, right), thisObject)
      return left
    end
    if right~type = "manipulator" then do
      if right~value = "left" | right~value = "std::left" then self~formatAlign = "left"
      if right~value = "right" | right~value = "std::right" then self~formatAlign = "right"
      if pos("nouppercase", right~value) > 0 then self~formatUpper = 0
      else if pos("uppercase", right~value) > 0 then self~formatUpper = 1
      if pos("scientific", right~value) > 0 then self~formatFixed = 2
      if pos("defaultfloat", right~value) > 0 then self~formatFixed = 0
      if pos("noboolalpha", right~value) > 0 then self~formatBool = 0
      else if pos("boolalpha", right~value) > 0 then self~formatBool = 1
      return left
    end
    if left(right~type, 7) = "bitset<" then text = self~bitsetString(right)
    else if (right~type = "double" | right~type = "float"), datatype(right~value, "N"), (self~formatFixed \= 0 | self~formatPrecision \= 6) then do
      if self~formatFixed = 2 then text = cppScientific(right~value, self~formatPrecision)
      else if self~formatFixed = 1 then text = cppFixed(right~value, self~formatPrecision)
      else text = cppGeneral(right~value, self~formatPrecision)
    end
    else text = right~toString
    if self~formatBool, right~type = "bool" then do
      if right~truthy then text = "true"
      else text = "false"
    end
    if right(right~type, 2) = "[]", right~value~isA(.Array) then do
      text = ""
      do charCell over right~value
        if charCell~value = 0 then leave
        text ||= d2c(charCell~value)
      end
    end
    if self~formatBase = 16, datatype(right~value, "N") then do
      text = lower(d2x(right~value))
      if self~formatUpper then text = upper(text)
    end
    if self~formatBase = 8, datatype(right~value, "N") then do
      octValue = right~value
      text = ""
      if octValue = 0 then text = "0"
      do while octValue > 0
        text = (octValue // 8) || text
        octValue = trunc(octValue / 8)
      end
    end
    if self~formatWidth > length(text) then do
      if self~formatAlign = "left" then text = left(text, self~formatWidth, self~formatFill)
      else text = right(text, self~formatWidth, self~formatFill)
    end
    self~formatWidth = 0
    output ||= text
    return left
  end
  if op = ">>" & left~type = "stringstream" then do
    ref = self~lvalue(node["right"], scope, thisObject)
    existing = ref["holder"][ref["key"]]
    streamText = strip(translate(left~value, "    ", "090a0b0d"x), "L")
    if streamText = "" then do; left~value = ""; left~failed = 1; return left; end
    if existing~type = "char" then do; token = left(streamText, 1); restText = substr(streamText, 2); end
    else if existing~type = "string" then parse var streamText token restText
    else do
      parse var streamText word .
      numberEnd = verify(word, "0123456789", "N", 1 + (pos(left(word, 1), "+-") > 0))
      if existing~type = "double" | existing~type = "float" then do numberEnd = length(word) + 1 to 1 by -1; if datatype(left(word, numberEnd - 1), "N") then leave; end
      if numberEnd = 0 then numberEnd = length(word) + 1
      token = left(word, numberEnd - 1); restText = substr(streamText, numberEnd)
      if \datatype(token, "N") then do; existing~value = 0; existing~initialized = 1; left~failed = 1; return left; end
    end
    left~value = restText
    if existing~type = "char" then do; existing~value = c2d(token); existing~initialized = 1; return left; end
    converted = self~convert(.CppValue~new("string", token), existing~type)
    if existing~type \= "string" then ,
      converted = self~convert(.CppValue~new("double", token + 0), existing~type)
    existing~value = converted~value
    existing~initialized = 1
    return left
  end
  if op = ">>" & left~type = "istream" then do
    ref = self~lvalue(node["right"], scope, thisObject)
    do while inputPos <= length(input) & wordpos(substr(input, inputPos, 1), " 09 0a") > 0
      inputPos += 1
    end
    start = inputPos
    do while inputPos <= length(input) & wordpos(substr(input, inputPos, 1), " 09 0a") = 0
      inputPos += 1
    end
    token = substr(input, start, inputPos - start)
    existing = ref["holder"][ref["key"]]
    if existing~type = "string" then do
      taintedValue = .CppValue~new("string", token)
      taintedValue~tainted = 1
      ref["holder"][ref["key"]] = taintedValue
      self~recordWrite(ref["key"], "", taintedValue)
    end
    else ref["holder"][ref["key"]] = self~convert(.CppValue~new("double", token + 0), existing~type)
    ref["holder"][ref["key"]]~initialized = 1
    return left
  end
  if left~type = "iterator", op = "+" | op = "-" then do
    delta = right~value
    if op = "-" then delta = -delta
    return .CppValue~new("iterator", .CppDir~of("holder", left~value["holder"], "key", left~value["key"] + delta))
  end
  /* pointer arithmetic and equality */
  leftPtr = right(left~type, 1) = "*" | left(left~type, 11) = "unique_ptr<" | left(left~type, 11) = "shared_ptr<"
  rightPtr = right(right~type, 1) = "*" | left(right~type, 11) = "unique_ptr<" | left(right~type, 11) = "shared_ptr<"
  leftArray = right(left~type, 2) = "[]"
  rightArray = right(right~type, 2) = "[]"
  if (leftPtr | leftArray) & (op = "+" | op = "-") & datatype(right~value, "N") then do
    if leftArray then ref = .CppDir~of("holder", left~value, "key", 1)
    else ref = left~value
    if ref = .nil then raise syntax 93.900 additional ("null pointer arithmetic - UB refused")
    delta = right~value
    if op = "-" then delta = -delta
    if \datatype(ref["key"], "N") then do
      offset = 0
      if ref~hasIndex("offset") then offset = ref["offset"]
      newOffset = offset + delta
      if newOffset < 0 | newOffset > 1 then raise syntax 93.900 additional ("pointer out of bounds - UB refused")
      return .CppValue~new(left~type, .CppDir~of("holder", ref["holder"], "key", ref["key"], "offset", newOffset))
    end
    newKey = ref["key"] + delta
    holderSize = 0
    if ref["holder"]~isA(.Array) then holderSize = ref["holder"]~items
    if newKey < 1 | newKey > holderSize + 1 then raise syntax 93.900 additional ("pointer out of bounds - UB refused")
    newRef = .CppDir~of("holder", ref["holder"], "key", newKey)
    if ref~hasIndex("allocBytes") then newRef["allocBytes"] = ref["allocBytes"]
    if ref~hasIndex("effective") then newRef["effective"] = ref["effective"]
    if ref~hasIndex("heapId") then newRef["heapId"] = ref["heapId"]
    ptrType = left~type
    if leftArray then ptrType = left(left~type, length(left~type) - 2) || "*"
    return .CppValue~new(ptrType, newRef)
  end
  if (leftPtr | leftArray) & (rightPtr | rightArray) & op = "-" then do
    if leftArray then lref = .CppDir~of("holder", left~value, "key", 1)
    else lref = left~value
    if rightArray then rref = .CppDir~of("holder", right~value, "key", 1)
    else rref = right~value
    if \datatype(lref["key"], "N") then do
        if lref["key"] \= rref["key"] then ,
          raise syntax 93.900 additional ("pointer difference between unrelated objects - UB refused")
        lo = 0; ro = 0
        if lref~hasIndex("offset") then lo = lref["offset"]
        if rref~hasIndex("offset") then ro = rref["offset"]
        return .CppValue~new("long", lo - ro)
      end
      return .CppValue~new("long", lref["key"] - rref["key"])
  end
  if (leftPtr | leftArray) & (rightPtr | rightArray) & (op = "==" | op = "!=") then do
    if leftArray then lref2 = .CppDir~of("holder", left~value, "key", 1)
    else lref2 = left~value
    if rightArray then rref2 = .CppDir~of("holder", right~value, "key", 1)
    else rref2 = right~value
    equal = 0
    if lref2 = .nil & rref2 = .nil then equal = 1
    else if lref2 \= .nil & rref2 \= .nil then ,
      equal = lref2["holder"] == rref2["holder"] & lref2["key"] = rref2["key"]
    if op = "!=" then equal = \equal
    return .CppValue~new("bool", equal)
  end
  if leftPtr & rightPtr & wordpos(op, "< > <= >=") > 0 then do
    if left~value = .nil | right~value = .nil then return .CppValue~new("bool", 0)
    lk = left~value["key"]; rk = right~value["key"]
    select
      when op = "<" then return .CppValue~new("bool", lk < rk)
      when op = ">" then return .CppValue~new("bool", lk > rk)
      when op = "<=" then return .CppValue~new("bool", lk <= rk)
      otherwise return .CppValue~new("bool", lk >= rk)
    end
  end
  if (leftPtr | rightPtr) & (op = "==" | op = "!=") then do
    equal = 0
    if leftPtr & (right~type = "nullptr" | (datatype(right~value, "N") & right~value = 0)) then equal = left~value = .nil
    else if rightPtr & (left~type = "nullptr" | (datatype(left~value, "N") & left~value = 0)) then equal = right~value = .nil
    else if leftPtr & rightPtr then do
      if left~value = .nil & right~value = .nil then equal = 1
      else if left~value \= .nil & right~value \= .nil then ,
        equal = left~value["holder"] == right~value["holder"] & left~value["key"] = right~value["key"]
    end
    if op = "!=" then equal = \equal
    return .CppValue~new("bool", equal)
  end
  if left~type = "functionptr" | right~type = "functionptr" then do
    equal = left~value = right~value
    if op = "!=" then equal = \equal
    return .CppValue~new("bool", equal)
  end
  if left(left~type, 4) = "pair", left(right~type, 4) = "pair", wordpos(op, "< > <= >= == !=") > 0 then do
    if left~value~isA(.Array) then do; lf = left~value[1]~value; ls = left~value[2]~value; end
    else do; lf = left~value~fields["first"]~value; ls = left~value~fields["second"]~value; end
    if right~value~isA(.Array) then do; rf = right~value[1]~value; rs = right~value[2]~value; end
    else do; rf = right~value~fields["first"]~value; rs = right~value~fields["second"]~value; end
    select
      when op = "<" then return .CppValue~new("bool", lf < rf | (lf = rf & ls < rs))
      when op = ">" then return .CppValue~new("bool", lf > rf | (lf = rf & ls > rs))
      when op = "<=" then return .CppValue~new("bool", lf < rf | (lf = rf & ls <= rs))
      when op = ">=" then return .CppValue~new("bool", lf > rf | (lf = rf & ls >= rs))
      when op = "==" then return .CppValue~new("bool", lf = rf & ls = rs)
      otherwise return .CppValue~new("bool", \(lf = rf & ls = rs))
    end
  end
  if left~value~isA(.CppObject) then do
    m = self~findMethod(left~value~className, "operator" || op, 1)
    if m \= .nil then return self~invoke(m, .array~of(right), left~value)
  end
  if (left~value~isA(.CppObject) | right~value~isA(.CppObject)), self~functions~hasIndex("operator" || op || "/2") then ,
    return self~callFunction("operator" || op, .array~of(left, right), thisObject)
  if left~type = "string" | right~type = "string" then do
    select
      when op = "+" then do
        joined = .CppValue~new("string", left~toString || right~toString)
        joined~tainted = left~tainted | right~tainted
        return joined
      end
      when op = "==" then return .CppValue~new("bool", left~toString = right~toString)
      when op = "!=" then return .CppValue~new("bool", left~toString \= right~toString)
      when op = "<" then return .CppValue~new("bool", left~toString < right~toString)
      when op = ">" then return .CppValue~new("bool", left~toString > right~toString)
      otherwise raise syntax 93.900 additional ("bad string op" op)
    end
  end
  lv = left~value
  rv = right~value
  if left~type = "char", \datatype(lv, "N") then lv = c2d(lv)
  if right~type = "char", \datatype(rv, "N") then rv = c2d(rv)
  isDouble = left~type = "double" | right~type = "double" | left~type = "float" | right~type = "float"
  resultType = "int"
  if isDouble then resultType = "double"
  if \isDouble then do
    numeric digits 40
    if left~type = "size_t" | right~type = "size_t" | (pos("unsigned", left~type) > 0 & pos("long", left~type) > 0) | ,
       (pos("unsigned", right~type) > 0 & pos("long", right~type) > 0) then do
      resultType = "unsigned long"
      lv = lv // 18446744073709551616
      if lv < 0 then lv += 18446744073709551616
      rv = rv // 18446744073709551616
      if rv < 0 then rv += 18446744073709551616
    end
    else if pos("long", left~type) > 0 | pos("long", right~type) > 0 then resultType = "long"
    else if (left~type = "unsigned" | right~type = "unsigned") then do
      resultType = "unsigned"
      lv = lv // 4294967296
      if lv < 0 then lv += 4294967296
      rv = rv // 4294967296
      if rv < 0 then rv += 4294967296
    end
    numeric digits 40
  end
  if \isDouble, wordpos(op, "+ - *") > 0 then do
    select
      when op = "+" then r = lv + rv
      when op = "-" then r = lv - rv
      otherwise r = lv * rv
    end
    if resultType = "int", r > 2147483647 | r < -2147483648 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
    if resultType = "long", r > 9223372036854775807 | r < -9223372036854775808 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
    if resultType = "unsigned" then return self~convert(.CppValue~new("double", r), "unsigned")
    if resultType = "unsigned long" then return self~convert(.CppValue~new("double", r), "unsigned long")
    return .CppValue~new(resultType, r)
  end
  select
    when op = "+" then do
      if resultType = "unsigned" then return self~convert(.CppValue~new("double", lv + rv), "unsigned")
      if resultType = "double" then return .CppValue~new("double", self~roundBinary(lv + rv))
      return .CppValue~new(resultType, lv + rv)
    end
    when op = "-" then return .CppValue~new(resultType, lv - rv)
    when op = "*" then return .CppValue~new(resultType, lv * rv)
    when op = "/" then do
      if rv = 0 then do
        if isDouble then do
          if lv = 0 then return .CppValue~new("double", "nan")
          if lv > 0 then return .CppValue~new("double", "inf")
          return .CppValue~new("double", "-inf")
        end
        raise syntax 93.900 additional ("division by zero - UB refused")
      end
      if isDouble then return .CppValue~new("double", self~roundBinary(lv / rv))
      if resultType = "int" & lv = -2147483648 & rv = -1 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
      if lv = -9223372036854775808 & rv = -1 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
      return .CppValue~new(resultType, trunc(lv / rv))
    end
    when op = "%" then do
      if rv = 0 then raise syntax 93.900 additional ("modulo by zero - UB refused")
      if resultType = "int" & lv = -2147483648 & rv = -1 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
      return self~convert(.CppValue~new("double", lv // rv), resultType)
    end
    when op = "==" then do
      if lv = "nan" | rv = "nan" then return .CppValue~new("bool", 0)
      return .CppValue~new("bool", lv = rv)
    end
    when op = "!=" then return .CppValue~new("bool", lv \= rv)
    when op = "<" then return .CppValue~new("bool", lv < rv)
    when op = ">" then return .CppValue~new("bool", lv > rv)
    when op = "<=" then return .CppValue~new("bool", lv <= rv)
    when op = ">=" then return .CppValue~new("bool", lv >= rv)
    when op = "<<" then do
      if lv < 0 then raise syntax 93.900 additional ("left shift of negative value - UB refused")
      if rv < 0 | rv >= 32 then raise syntax 93.900 additional ("shift out of range - UB refused")
      return .CppValue~new("int", lv * (2 ** rv))
    end
    when op = ">>" then do
      if rv < 0 | rv >= 32 then raise syntax 93.900 additional ("shift out of range - UB refused")
      if lv >= 0 then return .CppValue~new("int", trunc(lv / (2 ** rv)))
      return .CppValue~new("int", -trunc((-lv + (2 ** rv) - 1) / (2 ** rv)))
    end
    when op = "&" then return self~convert(.CppValue~new("long", self~bitwise(lv, rv, "and")), resultType)
    when op = "|" then return self~convert(.CppValue~new("long", self~bitwise(lv, rv, "or")), resultType)
    when op = "^" then return self~convert(.CppValue~new("long", self~bitwise(lv, rv, "xor")), resultType)
    otherwise raise syntax 93.900 additional ("bad binary op" op)
  end
::method bitwise
  use strict arg a, b, mode
  numeric digits 40
  if a < 0 then a += 18446744073709551616
  if b < 0 then b += 18446744073709551616
  result = 0
  bit = 1
  do 64
    abit = a // 2
    bbit = b // 2
    select
      when mode = "and" & abit = 1 & bbit = 1 then result += bit
      when mode = "or" & (abit = 1 | bbit = 1) then result += bit
      when mode = "xor" & abit \= bbit then result += bit
      otherwise nop
    end
    a = trunc(a / 2)
    b = trunc(b / 2)
    bit *= 2
  end
  return result
::method isVirtual                         /* here or in any class above */
  expose classes
  use strict arg className, member
  current = className
  do while current \= ""
    if \classes~hasIndex(current) then return 0
    do m over classes[current]["members"]
      if m["node"] = "method", m["name"] = member, m~hasIndex("virtual"), m["virtual"] then return 1
    end
    current = classes[current]["base"]
  end
  return 0
::method findMethod
  expose classes
  use strict arg className, member, arity
  current = className
  do while current \= ""
    decl = classes[current]
    if decl = .nil then return .nil
    do m over decl["members"]
      if m["node"] = "method", m["name"] = member then do
        effectiveArity = m["params"]~items
        do p over m["params"]
          if p["type"] = "explicitthis" then effectiveArity -= 1
        end
        requiredArity = effectiveArity
        do p over m["params"]
          if p~hasIndex("default"), p["default"] \= .nil then requiredArity -= 1
        end
        if arity >= requiredArity, arity <= effectiveArity then return m
      end
    end
    current = decl["base"]
  end
  return .nil
::method bitsetString
  use strict arg object
  size = 8
  parse value object~type with "bitset<" size ">"
  out = ""
  n = object~value
  do i = 1 to size
    out = (n // 2) || out
    n = trunc(n / 2)
  end
  return out
::method callLambda
  use strict arg lambdaValue, args, thisObject
  lambdaScope = .CppScope~new(self~globals)
  do capName over lambdaValue~value["captures"]
    lambdaScope~define(capName, lambdaValue~value["captures"][capName])
  end
  if lambdaValue~value~hasIndex("scopeVars") then do
    do varName over lambdaValue~value["scopeVars"]
      if \lambdaScope~vars~hasIndex(varName) then lambdaScope~define(varName, lambdaValue~value["scopeVars"][varName])
    end
  end
  decl = .CppDir~of("node", "function", "type", "auto", "name", "lambda", "params", lambdaValue~value["params"], "body", lambdaValue~value["body"])
  savedGlobals = self~globals
  self~globals = lambdaScope
  lambdaResult = self~invoke(decl, args, thisObject)
  self~globals = savedGlobals
  return lambdaResult
::method formatPrintf
  numeric digits 40
  use strict arg format, args
  out = ""
  argIndex = 2
  i = 1
  do while i <= length(format)
    ch = substr(format, i, 1)
    if ch \= "%" then do
      out ||= ch
      i += 1
      iterate
    end
    if substr(format, i + 1, 1) = "%" then do
      out ||= "%"
      i += 2
      iterate
    end
    j = i + 1
    flags = ""
    do while pos(substr(format, j, 1), "-+ #0") > 0
      flags ||= substr(format, j, 1)
      j += 1
    end
    width = ""
    do while datatype(substr(format, j, 1), "W")
      width ||= substr(format, j, 1)
      j += 1
    end
    precision = ""
    if substr(format, j, 1) = "." then do
      j += 1
      do while datatype(substr(format, j, 1), "W")
        precision ||= substr(format, j, 1)
        j += 1
      end
    end
    do while pos(substr(format, j, 1), "hlzjtL") > 0
      j += 1
    end
    spec = substr(format, j, 1)
    value = args[argIndex]
    argIndex += 1
    select
      when pos(spec, "diu") > 0 then text = trunc(value~value)
      when spec = "x" then text = lower(d2x(trunc(value~value)))
      when spec = "X" then text = d2x(trunc(value~value))
      when spec = "o" then text = trunc(value~value)
      when spec = "c" then do
        if datatype(value~value, "N") then text = d2c(trunc(value~value))
        else text = left(value~toString, 1)
      end
      when spec = "s" then text = value~toString
      when pos(spec, "fFeEgGaA") > 0 then do
        numericValue = value~value + 0
        if precision = "" then precision = 6
        if pos(spec, "fF") > 0 then text = format(numericValue, , precision)
        else do
          numeric digits precision
          text = numericValue + 0
          numeric digits 40
          if pos("E", text) > 0 then parse var text mantissa "E" exponent
          else mantissa = text
          if pos(".", mantissa) > 0 then do
            parse var mantissa whole "." fraction
            fraction = left(fraction, precision)
            do while length(fraction) > 0, right(fraction, 1) = "0"
              fraction = left(fraction, length(fraction) - 1)
            end
            if fraction = "" then text = whole
            else text = whole || "." || fraction
          end
        end
        if spec = "E" | spec = "G" then text = translate(text)
      end
      when spec = "p" then text = "0x" || d2x(value~value)
      otherwise text = "%" || spec
    end
    if width \= "", length(text) < width then do
      if pos("-", flags) > 0 then text = left(text, width)
      else if pos("0", flags) > 0, pos(spec, "diuxXfFgGeE") > 0 then text = right(text, width, "0")
      else text = right(text, width)
    end
    out ||= text
    i = j + 1
  end
  return out
::method evalCall
  expose classes
  use strict arg node, scope, thisObject
  callee = node["callee"]
  args = self~evalArgs(node["args"], scope, thisObject)
  if callee["node"] = "member" then do
    object = self~eval(callee["object"], scope, thisObject)
    staticClass = ""
    if right(object~type, 1) = "*" then do
      staticClass = left(object~type, length(object~type) - 1)
      object = object~value["holder"][object~value["key"]]
    end
    if staticClass = "", callee["object"]["node"] = "name" then do
      s = scope
      do while s \= .nil
        if s~refs~hasIndex(callee["object"]["name"]) then do; staticClass = s~refs[callee["object"]["name"]]; leave; end
        if s~vars~hasIndex(callee["object"]["name"]) then leave
        s = s~parent
      end
    end
    member = callee["member"]
    if callee~hasIndex("arrow"), callee["arrow"], (left(object~type, 11) = "unique_ptr<" | left(object~type, 11) = "shared_ptr<") then do
      if \object~value~isA(.Directory) then raise syntax 93.900 additional ("null smart pointer dereference - UB refused")
      staticClass = self~elementType(object~type)
      object = object~value["holder"][object~value["key"]]
    end
    if member = "index", left(object~type, 8) = "variant<" then return .CppValue~new("size_t", 0)
    if member = "what", object~value~isA(.CppObject), object~value~fields~hasIndex("message") then ,
      return object~value~fields["message"]
    if object~value~isA(.CppObject), object~value~fields~hasIndex(member) then do
      fieldValue = object~value~fields[member]
      if fieldValue~type = "functionptr" then return self~callFunction(fieldValue~value, args, thisObject)
      if args~items = 0 then return fieldValue
    end
    if object~type = "string" | object~type = "string_view" then do
      select
        when member = "length" | member = "size" then return .CppValue~new("size_t", length(object~value))
        when member = "compare" then do
          if object~value < args[1]~toString then return .CppValue~new("int", -1)
          if object~value > args[1]~toString then return .CppValue~new("int", 1)
          return .CppValue~new("int", 0)
        end
        when member = "front" then return .CppValue~new("char", c2d(left(object~value, 1)))
        when member = "back" then return .CppValue~new("char", c2d(right(object~value, 1)))
        when member = "at" then do
          if args[1]~value < 0 | args[1]~value >= length(object~value) then do
            self~pendingThrow = .CppValue~new("string", "std::out_of_range")
            raise syntax 93.900 additional ("CPP_THROW")
          end
          return .CppValue~new("char", c2d(substr(object~value, args[1]~value + 1, 1)))
        end
        when member = "empty" then return .CppValue~new("bool", object~value = "")
        when member = "replace" then do
          ref = self~lvalue(node["callee"]["object"], scope, thisObject)
          cell = ref["holder"][ref["key"]]
          cell~value = left(cell~value, args[1]~value) || args[3]~toString || substr(cell~value, args[1]~value + args[2]~value + 1)
          return cell
        end
        when member = "substr" then do
          start = args[1]~value + 1
          rest = length(object~value) - start + 1                    /* no blanks beyond the end, as Rexx would add */
          if start < 1 | rest < 0 then do
            self~pendingThrow = .CppValue~new("string", "std::out_of_range")
            raise syntax 93.900 additional ("CPP_THROW")
          end
          if args~items > 1, args[2]~value >= 0, args[2]~value < rest then rest = args[2]~value
          return .CppValue~new("string", substr(object~value, start, rest))
        end
        when member = "find" then do
          startAt = 1
          if args~items > 1 then startAt = args[2]~value + 1
          foundAt = pos(args[1]~toString, object~value, startAt)
          if foundAt = 0 then return .CppValue~new("size_t", -1)
          return .CppValue~new("size_t", foundAt - 1)
        end
        when member = "rfind" then do
          foundAt = lastpos(args[1]~toString, object~value)
          if foundAt = 0 then return .CppValue~new("size_t", -1)
          return .CppValue~new("size_t", foundAt - 1)
        end
        when member = "contains" then return .CppValue~new("bool", pos(args[1]~toString, object~value) > 0)
        when member = "starts_with" then return .CppValue~new("bool", left(object~value, length(args[1]~toString)) = args[1]~toString)
        when member = "ends_with" then return .CppValue~new("bool", right(object~value, length(args[1]~toString)) = args[1]~toString)
        when member = "append" then do
          ref = self~lvalue(node["callee"]["object"], scope, thisObject)
          ref["holder"][ref["key"]]~value ||= args[1]~toString
          return ref["holder"][ref["key"]]
        end
        when member = "insert" then do
          ref = self~lvalue(node["callee"]["object"], scope, thisObject)
          cell = ref["holder"][ref["key"]]
          cell~value = left(cell~value, args[1]~value) || args[2]~toString || substr(cell~value, args[1]~value + 1)
          return cell
        end
        when member = "erase" then do
          ref = self~lvalue(node["callee"]["object"], scope, thisObject)
          cell = ref["holder"][ref["key"]]
          eraseCount = length(cell~value)
          if args~items > 1 then eraseCount = args[2]~value
          cell~value = left(cell~value, args[1]~value) || substr(cell~value, args[1]~value + eraseCount + 1)
          return cell
        end
        when member = "push_back" then do
          ref = self~lvalue(node["callee"]["object"], scope, thisObject)
          if datatype(args[1]~value, "N") then ref["holder"][ref["key"]]~value ||= d2c(args[1]~value)
          else ref["holder"][ref["key"]]~value ||= args[1]~toString
          return .CppValue~new("void", 0)
        end
        when member = "pop_back" then do
          ref = self~lvalue(node["callee"]["object"], scope, thisObject)
          cell = ref["holder"][ref["key"]]
          cell~value = left(cell~value, length(cell~value) - 1)
          return .CppValue~new("void", 0)
        end
        when member = "clear" then do
          ref = self~lvalue(node["callee"]["object"], scope, thisObject)
          ref["holder"][ref["key"]]~value = ""
          return .CppValue~new("void", 0)
        end
        when member = "begin" then do
          charItems = .array~new
          do ci = 1 to length(object~value)
            charItems~append(.CppValue~new("char", c2d(substr(object~value, ci, 1))))
          end
          return .CppValue~new("iterator", .CppDir~of("holder", charItems, "key", 1, "stringRef", node["callee"]["object"]["name"]))
        end
        when member = "end" then do
          charItems = .array~new
          do ci = 1 to length(object~value)
            charItems~append(.CppValue~new("char", c2d(substr(object~value, ci, 1))))
          end
          return .CppValue~new("iterator", .CppDir~of("holder", charItems, "key", charItems~items + 1, "stringRef", node["callee"]["object"]["name"]))
        end
        otherwise raise syntax 93.900 additional ("string has no method" member)
      end
    end
    if left(object~type, 15) = "priority_queue<" then do
      select
        when member = "push" then do
          object~value~append(args[1]~copy)
          return .CppValue~new("void", 0)
        end
        when member = "top" then do
          best = object~value[1]
          do elem over object~value
            if elem~value > best~value then best = elem
          end
          return best
        end
        when member = "pop" then do
          bestIndex = 1
          do i = 1 to object~value~items
            if object~value[i]~value > object~value[bestIndex]~value then bestIndex = i
          end
          object~value~delete(bestIndex)
          return .CppValue~new("void", 0)
        end
        when member = "size" then return .CppValue~new("size_t", object~value~items)
        when member = "empty" then return .CppValue~new("bool", object~value~items = 0)
        otherwise raise syntax 93.900 additional ("priority_queue has no method" member)
      end
    end
    if left(object~type, 6) = "stack<" | left(object~type, 6) = "queue<" then do
      select
        when member = "push" then do
          object~value~append(args[1]~copy)
          return .CppValue~new("void", 0)
        end
        when member = "top" | member = "front" then do
          if left(object~type, 6) = "stack<" then return object~value[object~value~items]
          return object~value[1]
        end
        when member = "pop" then do
          if left(object~type, 6) = "stack<" then object~value~delete(object~value~items)
          else object~value~delete(1)
          return .CppValue~new("void", 0)
        end
        when member = "size" then return .CppValue~new("size_t", object~value~items)
        when member = "empty" then return .CppValue~new("bool", object~value~items = 0)
        otherwise raise syntax 93.900 additional ("stack/queue has no method" member)
      end
    end
    if left(object~type, 7) = "bitset<" then do
      if member = "count" then do
        n = object~value; found = 0
        do while n > 0
          found += n // 2
          n = trunc(n / 2)
        end
        return .CppValue~new("size_t", found)
      end
      if member = "to_string" then return .CppValue~new("string", self~bitsetString(object))
      if member = "set" | member = "reset" | member = "flip" | member = "test" then do
        bitIndex = args[1]~value
        bitValue = trunc(object~value / (2 ** bitIndex)) // 2
        if member = "test" then return .CppValue~new("bool", bitValue)
        ref = self~lvalue(node["callee"]["object"], scope, thisObject)
        cell = ref["holder"][ref["key"]]
        if member = "set", bitValue = 0 then cell~value += 2 ** bitIndex
        if member = "reset", bitValue = 1 then cell~value -= 2 ** bitIndex
        if member = "flip" then cell~value += (1 - 2 * bitValue) * (2 ** bitIndex)
        return cell
      end
      raise syntax 93.900 additional ("bitset has no method" member)
    end
    if left(object~type, 7) = "future<" then do
      if member = "get" then return object~value
      raise syntax 93.900 additional ("future has no method" member)
    end
    if left(object~type, 11) = "unique_ptr<" | left(object~type, 11) = "shared_ptr<" | left(object~type, 9) = "weak_ptr<" then do
      select
        when member = "get" then return object
        when member = "expired" then do
          if \object~value~isA(.Directory) then return .CppValue~new("bool", 1)
          return .CppValue~new("bool", object~value["refcount"][1] <= 0)
        end
        when member = "lock" then do
          kind = "shared_ptr<" || self~elementType(object~type) || ">"
          if \object~value~isA(.Directory) then return .CppValue~new(kind, .nil)
          if object~value["refcount"][1] <= 0 then return .CppValue~new(kind, .nil)
          return .CppValue~new(kind, object~value)
        end
        when member = "use_count" then do
          if object~value = .nil then return .CppValue~new("long", 0)
          if object~value~hasIndex("refcount") then return .CppValue~new("long", object~value["refcount"][1])
          return .CppValue~new("long", 1)
        end
        when member = "reset" then do
          ref = self~lvalue(node["callee"]["object"], scope, thisObject)
          cell = ref["holder"][ref["key"]]
          if cell~value \= .nil, cell~value~isA(.Directory), cell~value~hasIndex("refcount") then do
            cell~value["refcount"][1] -= 1
            if cell~value["refcount"][1] = 0 then do
              targetCell = .nil
          if datatype(cell~value["key"], "N"), cell~value["key"] >= 1, cell~value["key"] <= cell~value["holder"]~items then targetCell = cell~value["holder"][cell~value["key"]]
              if targetCell~value~isA(.CppObject) then do
                self~destroyObject(targetCell~value)
              end
            end
          end
          if args~items > 0 then cell~value = args[1]~value
          else cell~value = .nil
          return .CppValue~new("void", 0)
        end
        when member = "release" then do
          ref = self~lvalue(node["callee"]["object"], scope, thisObject)
          cell = ref["holder"][ref["key"]]
          released = .CppValue~new(object~type, cell~value)
          cell~value = .nil
          return released
        end
        otherwise raise syntax 93.900 additional ("smart pointer has no method" member)
      end
    end
    if object~type = "ofstream" | object~type = "ifstream" then do
      if member = "close" then return .CppValue~new("void", 0)
      if member = "is_open" then return .CppValue~new("bool", 1)
      raise syntax 93.900 additional ("stream has no method" member)
    end
    if left(object~type, 9) = "expected<" then do
      select
        when member = "has_value" then return .CppValue~new("bool", object~value \= .nil)
        when member = "value" then do
          if object~value = .nil then raise syntax 93.900 additional ("bad_expected_access - empty expected refused")
          return object~value
        end
        when member = "and_then" then do
          if object~value = .nil then return object
          return self~callLambda(args[1], .array~of(object~value), thisObject)
        end
        when member = "transform" then do
          if object~value = .nil then return object
          mapped = self~callLambda(args[1], .array~of(object~value), thisObject)
          return .CppValue~new(object~type, mapped)
        end
        otherwise raise syntax 93.900 additional ("expected has no method" member)
      end
    end
    if left(object~type, 9) = "optional<" then do
      select
        when member = "has_value" then return .CppValue~new("bool", object~value \= .nil)
        when member = "value" then do
          if object~value = .nil then raise syntax 93.900 additional ("bad_optional_access - empty optional refused")
          return object~value
        end
        when member = "value_or" then do
          if object~value = .nil then return args[1]
          return object~value
        end
        when member = "transform" then do
          if object~value = .nil then return .CppValue~new(object~type, .nil)
          mapped = self~callLambda(args[1], .array~of(object~value), thisObject)
          return .CppValue~new(object~type, mapped)
        end
        when member = "and_then" then do
          if object~value = .nil then return .CppValue~new(object~type, .nil)
          return self~callLambda(args[1], .array~of(object~value), thisObject)
        end
        when member = "or_else" then do
          if object~value \= .nil then return object
          return self~callLambda(args[1], .array~new, thisObject)
        end
        otherwise raise syntax 93.900 additional ("optional has no method" member)
      end
    end
    if object~type = "thread" then do
      if member = "join" then do
        callable = object~value["callable"]
        threadId = object~value["id"]
        if callable~type = "lambda" then do
          lambdaScope = .CppScope~new(self~globals)
          do capName over callable~value["captures"]
            lambdaScope~define(capName, callable~value["captures"][capName])
          end
          decl = .CppDir~of("node", "function", "type", "void", "name", "thread:" || threadId, "params", callable~value["params"], "body", callable~value["body"])
          savedGlobals = self~globals
          self~globals = lambdaScope
          self~invoke(decl, args, thisObject)
          self~globals = savedGlobals
          self~writeLedger~append(.CppDir~of("id", 0, "step", self~steps, "writer", "main", "where", "thread:" || threadId, "old", "", "new", "", "tainted", 0, "previousWriter", "", "category", "JOIN", "line", self~currentLine))
        end
        return .CppValue~new("void", 0)
      end
      raise syntax 93.900 additional ("thread has no method" member)
    end
    if object~type = "mutex" then do
      select
        when member = "lock" then do
          if object~value["locked"] then raise syntax 93.900 additional ("mutex already locked - deadlock refused, deterministically")
          object~value["locked"] = 1
          return .CppValue~new("void", 0)
        end
        when member = "unlock" then do
          object~value["locked"] = 0
          return .CppValue~new("void", 0)
        end
        when member = "try_lock" then do
          if object~value["locked"] then return .CppValue~new("bool", 0)
          object~value["locked"] = 1
          return .CppValue~new("bool", 1)
        end
        otherwise raise syntax 93.900 additional ("mutex has no method" member)
      end
    end
    if object~type = "stringstream" then do
      if member = "str" then return .CppValue~new("string", object~value)
      raise syntax 93.900 additional ("stringstream has no method" member)
    end
    if left(object~type, 4) = "map<" | left(object~type, 14) = "unordered_map<" | left(object~type, 9) = "flat_map<" then do
      select
        when member = "size" then return .CppValue~new("size_t", object~value~items)
        when wordpos(member, "begin end cbegin cend") > 0 then do
          mapItems = self~mapPairs(object); at = 1; if right(member, 3) = "end" then at = mapItems~items + 1
          return .CppValue~new("iterator", .CppDir~of("holder", mapItems, "key", at))
        end
        when member = "count" then return .CppValue~new("size_t", object~value~hasIndex(args[1]~toString))
        when member = "contains" then return .CppValue~new("bool", object~value~hasIndex(args[1]~toString))
        when member = "find" then do
          mapItems = self~mapPairs(object); at = mapItems~items + 1
          if object~value~hasIndex(args[1]~toString) then do at = 1 to mapItems~items; if mapItems[at]~value~fields["second"] == object~value[args[1]~toString] then leave; end
          return .CppValue~new("iterator", .CppDir~of("holder", mapItems, "key", at))
        end
        when member = "at" then do
          if \object~value~hasIndex(args[1]~toString) then raise syntax 93.900 additional ("map::at key not found - out_of_range")
          return object~value[args[1]~toString]
        end
        when member = "insert" then do
          inserted = 0                             /* a key that is there keeps its value */
          if args[1]~value~isA(.CppObject) then do; newKey = args[1]~value~fields["first"]~toString; newItem = args[1]~value~fields["second"]; end
          else do; newKey = args[1]~value[1]~toString; newItem = args[1]~value[2]; end
          if \object~value~hasIndex(newKey) then do; object~value[newKey] = newItem~copy; inserted = 1; end
          pairObject = .CppObject~new("pair")
          pairObject~fields["first"] = .CppValue~new("iterator", .CppDir~of("holder", .array~of(object~value[newKey]), "key", 1))
          pairObject~fields["second"] = .CppValue~new("bool", inserted)
          return .CppValue~new("pair", pairObject)
        end
        when member = "erase" then do
          if args[1]~type = "iterator" then do
            gone = args[1]~value["holder"][args[1]~value["key"]]; if gone = .nil then raise syntax 93.900 additional ("erase of end() - UB refused")
            object~value~remove(gone~value~fields["first"]~toString); return args[1]
          end
          had = object~value~hasIndex(args[1]~toString)
          object~value~remove(args[1]~toString)
          return .CppValue~new("size_t", had)
        end
        otherwise raise syntax 93.900 additional ("map has no method" member)
      end
    end
    if left(object~type, 4) = "set<" | left(object~type, 14) = "unordered_set<" then do
      select
        when member = "insert" then do
          object~value[args[1]~toString] = args[1]
          return .CppValue~new("void", 0)
        end
        when member = "size" then return .CppValue~new("size_t", object~value~items)
        when member = "begin" | member = "end" | member = "rbegin" | member = "rend" then do
          setItems = .array~new
          setKeys = .array~new
          do setKey over object~value
            setKeys~append(setKey)
          end
          do si = 1 to setKeys~items
            do sj = si + 1 to setKeys~items
              if datatype(setKeys[si], "N"), datatype(setKeys[sj], "N"), setKeys[sj] < setKeys[si] then do
                tmpKey = setKeys[si]; setKeys[si] = setKeys[sj]; setKeys[sj] = tmpKey
              end
            end
          end
          do setKey over setKeys
            setItems~append(object~value[setKey])
          end
          if member = "begin" then return .CppValue~new("iterator", .CppDir~of("holder", setItems, "key", 1))
          if member = "rbegin" then return .CppValue~new("iterator", .CppDir~of("holder", setItems, "key", setItems~items))
          return .CppValue~new("iterator", .CppDir~of("holder", setItems, "key", setItems~items + 1))
        end
        when member = "count" then return .CppValue~new("size_t", object~value~hasIndex(args[1]~toString))
        when member = "contains" then return .CppValue~new("bool", object~value~hasIndex(args[1]~toString))
        when member = "find" then do
          if object~value~hasIndex(args[1]~toString) then return .CppValue~new("iterator", .CppDir~of("holder", .array~of(args[1]), "key", 1))
          return .CppValue~new("iterator", .CppDir~of("holder", .array~new, "key", object~value~items + 1))
        end
        when member = "erase" then do
          object~value~remove(args[1]~toString)
          return .CppValue~new("size_t", 1)
        end
        otherwise raise syntax 93.900 additional ("set has no method" member)
      end
    end
    if left(object~type, 7) = "vector<" | left(object~type, 5) = "list<" | left(object~type, 13) = "forward_list<" | left(object~type, 15) = "inplace_vector<" | left(object~type, 5) = "hive<" | left(object~type, 5) = "simd<" | left(object~type, 6) = "deque<" | left(object~type, 5) = "span<" | left(object~type, 6) = "array<" then do
      select
        when member = "reserve" then do; self~vectorRoom(object, args[1]~value, 1); return .CppValue~new("void", 0); end
        when member = "capacity" then return .CppValue~new("size_t", max(object~capacity, object~value~items))
        when member = "shrink_to_fit" then do
          if object~capacity > object~value~items then do; self~vectorMove(object); object~capacity = object~value~items; end
          return .CppValue~new("void", 0)
        end
        when member = "emplace_back" then do
          elemType = self~elementType(object~type)
          if self~classes~hasIndex(elemType) then made = self~construct(elemType, args)
          else if args~items = 0 then made = self~defaultValue(elemType)
          else if args~items = 1 then made = self~convert(args[1], elemType)~copy
          else raise syntax 93.900 additional ("emplace_back of a" elemType "from" args~items "values - not supported")
          self~vectorRoom(object, object~value~items + 1)
          object~value~append(made)
          return made
        end
        when member = "push_back" then do
          if left(object~type, 15) = "inplace_vector<" then do
            parse value object~type with "inplace_vector<" . "," capacityText ">"
            if object~value~items >= capacityText then ,
              raise syntax 93.900 additional ("inplace_vector capacity exceeded - refused")
          end
          made = self~convert(args[1], self~elementType(object~type))~copy
          self~vectorRoom(object, object~value~items + 1)
          object~value~append(made)
          given = node["args"][1]
          if left(args[1]~type, 11) = "shared_ptr<", args[1]~value~isA(.Directory), wordpos(given["node"], "name member index") > 0 then args[1]~value["refcount"][1] += 1
          source = self~movedFrom(given)
          if source \= .nil, (left(args[1]~type, 11) = "shared_ptr<" | left(args[1]~type, 11) = "unique_ptr<") then do; sourceRef = self~lvalue(source, scope, thisObject); sourceRef["holder"][sourceRef["key"]]~value = .nil; end
          if given["node"] = "call", given["callee"]["node"] = "name", self~classes~hasIndex(given["callee"]["name"]) then self~echoDestroy(args[1])
          return .CppValue~new("void", 0)
        end
        when member = "size" then return .CppValue~new("size_t", object~value~items)
        when member = "insert" then do
          if args~items = 1 then do                                   /* a hive finds its own place */
            if left(object~type, 5) \= "hive<" then raise syntax 93.900 additional ("insert without a place - not supported")
            object~value~append(self~convert(args[1], self~elementType(object~type))~copy)
            return .CppValue~new("void", 0)
          end
          if args[1]~type \= "iterator" then raise syntax 93.900 additional ("insert without a place - not supported")
          at = args[1]~value["key"]; new = .array~new; elemType = self~elementType(object~type)
          if at < 1 | at > object~value~items + 1 then raise syntax 93.900 additional ("insert outside the vector - UB refused")
          if args~items = 2 then new~append(self~convert(args[2], elemType)~copy)
          else if args[2]~type = "iterator" then do k = args[2]~value["key"] to args[3]~value["key"] - 1; new~append(self~convert(args[2]~value["holder"][k], elemType)~copy); end
          else do args[2]~value; new~append(self~convert(args[3], elemType)~copy); end
          self~vectorRoom(object, object~value~items + new~items)
          do k = 1 to new~items; if at + k = 2 then object~value~insert(new[k], .nil); else object~value~insert(new[k], at + k - 2); end
          return .CppValue~new("iterator", .CppDir~of("holder", object~value, "key", at))
        end
        when member = "erase" then do
          if args[1]~type = "iterator" then do
            eraseFrom = args[1]~value["key"]; eraseTo = eraseFrom
            if args~items > 1 then eraseTo = args[2]~value["key"] - 1
            if eraseFrom < 1 | eraseTo > object~value~items then raise syntax 93.900 additional ("erase outside the vector - UB refused")
            object~capacity = max(object~capacity, object~value~items)
            do ei = object~value~items - (eraseTo - eraseFrom) to object~value~items; self~echoDestroy(object~value[ei]); end
            do ei = eraseTo to eraseFrom by -1; self~releaseSmart(object~value[ei]); object~value~delete(ei); end
            return .CppValue~new("iterator", .CppDir~of("holder", object~value, "key", eraseFrom))
          end
          return .CppValue~new("void", 0)
        end
        when member = "fill" then do
          do ii = 1 to object~value~items
            object~value[ii] = args[1]~copy
          end
          return .CppValue~new("void", 0)
        end
        when member = "clear" then do
          object~capacity = max(object~capacity, object~value~items)
          do gone over object~value; self~endValue(gone); gone~expired = 1; end
          object~value = .array~new
          return .CppValue~new("void", 0)
        end
        when member = "resize" then do
          wanted = args[1]~value; elemType = self~elementType(object~type)
          object~capacity = max(object~capacity, object~value~items)
          if wanted > object~value~items then self~vectorRoom(object, wanted)
          do while object~value~items < wanted
            if args~items > 1 then object~value~append(self~convert(args[2], elemType)~copy)
            else object~value~append(self~defaultValue(elemType))
          end
          do gi = wanted + 1 to object~value~items; self~endValue(object~value[gi]); object~value[gi]~expired = 1; end
          do while object~value~items > wanted; object~value~delete(object~value~items); end
          return .CppValue~new("void", 0)
        end
        when member = "data" then return .CppValue~new("int*", .CppDir~of("holder", object~value, "key", 1, "baseType", "int"))
        when member = "empty" then return .CppValue~new("bool", object~value~items = 0)
        when member = "at" then do
          index = args[1]~value
          if index < 0 | index >= object~value~items then do
            self~pendingThrow = .CppValue~new("string", "std::out_of_range")
            raise syntax 93.900 additional ("CPP_THROW")
          end
          return object~value[index + 1]
        end
        when member = "begin" then return .CppValue~new("iterator", .CppDir~of("holder", object~value, "key", 1))
        when member = "end" then return .CppValue~new("iterator", .CppDir~of("holder", object~value, "key", object~value~items + 1))
        when member = "rbegin" then return .CppValue~new("iterator", .CppDir~of("holder", object~value, "key", object~value~items, "reverse", 1))
        when member = "rend" then return .CppValue~new("iterator", .CppDir~of("holder", object~value, "key", 0, "reverse", 1))
        when member = "push_front" then do
          newItems = .array~of(args[1]~copy)
          do existingItem over object~value
            newItems~append(existingItem)
          end
          object~value = newItems
          return .CppValue~new("void", 0)
        end
        when member = "front" then return object~value[1]
        when member = "back" then return object~value[object~value~items]
        when member = "pop_front" then do
          object~value~delete(1)
          return .CppValue~new("void", 0)
        end
        when member = "pop_back" then do
          if object~value~items = 0 then raise syntax 93.900 additional ("pop_back of an empty vector - UB refused")
          object~capacity = max(object~capacity, object~value~items)
          gone = object~value[object~value~items]; self~endValue(gone); gone~expired = 1
          object~value~delete(object~value~items)
          return .CppValue~new("void", 0)
        end
        otherwise raise syntax 93.900 additional ("vector has no method" member)
      end
    end
    if left(object~type, 9) = "expected<" then do
      if member = "value" then return object~value
      if member = "has_value" then return .CppValue~new("bool", 1)
    end
    if left(object~type, 7) = "atomic<" then do
      ref = self~lvalue(node["callee"]["object"], scope, thisObject)
      cell = ref["holder"][ref["key"]]
      select
        when member = "load" then return .CppValue~new("int", cell~value~value)
        when member = "store" then do
          cell~value = args[1]~copy
          return .CppValue~new("void", 0)
        end
        when member = "fetch_add" then do
          oldAtomic = cell~value~value
          cell~value~value += args[1]~value
          return .CppValue~new("int", oldAtomic)
        end
        when member = "exchange" then do
          oldAtomic = cell~value~value
          cell~value = args[1]~copy
          return .CppValue~new("int", oldAtomic)
        end
        otherwise raise syntax 93.900 additional ("atomic has no method" member)
      end
    end
    if left(object~type, 8) = "complex<" then do
      if member = "real" then return object~value[1]
      if member = "imag" then return object~value[2]
      raise syntax 93.900 additional ("complex has no method" member)
    end
    if object~value~isA(.CppObject) then do
      m = self~findMethod(object~value~className, member, args~items)
      if staticClass \= "", staticClass \= object~value~className, self~classes~hasIndex(staticClass) then do
        staticMethod = self~findMethod(staticClass, member, args~items)
        if staticMethod \= .nil, \self~isVirtual(staticClass, member) then m = staticMethod
      end
      if m \= .nil then return self~invoke(m, args, object~value)
      raise syntax 93.900 additional ("no method" member "in" object~type)
    end
  end
  if callee["node"] = "index" | callee["node"] = "call" | callee["node"] = "unary" | callee["node"] = "ternary" | callee["node"] = "member" then do
    calleeValue = self~eval(callee, scope, thisObject)
    if calleeValue~type = "functionptr" then return self~callFunction(calleeValue~value, args, thisObject)
    if calleeValue~type = "lambda" then return self~callLambda(calleeValue, args, thisObject)
  end
  if callee["node"] = "name" then do
    name = callee["name"]
    if callee~hasIndex("templateArgs") then self~pendingTemplateArgs = callee["templateArgs"]
    if callee["node"] \= "name" then do
      calleeValue = self~eval(callee, scope, thisObject)
      if calleeValue~type = "functionptr" then return self~callFunction(calleeValue~value, args, thisObject)
      if calleeValue~type = "lambda" then return self~callLambda(calleeValue, args, thisObject)
    end
    maybeLambda = scope~lookup(name)
    if maybeLambda \= .nil, maybeLambda~type \= "functionptr", maybeLambda~type \= "lambda", \maybeLambda~value~isA(.CppObject), left(maybeLambda~type, 9) \= "function<" then ,
      raise syntax 93.900 additional ("calling non-function" name "of type" maybeLambda~type "- refused")
    if maybeLambda \= .nil, maybeLambda~type = "functionptr" then do
      if maybeLambda~value~isA(.Directory) then ,
        raise syntax 93.900 additional ("calling through mismatched function pointer signature - UB refused")
      return self~callFunction(maybeLambda~value, args, thisObject)
    end
    if maybeLambda \= .nil, maybeLambda~value~isA(.CppObject) then do
      m = self~findMethod(maybeLambda~value~className, "operator()", args~items)
      if m \= .nil then return self~invoke(m, args, maybeLambda~value)
    end
    if maybeLambda \= .nil, left(maybeLambda~type, 9) = "function<" then do
      maybeLambda = maybeLambda~value
      if maybeLambda~type = "functionptr" then return self~callFunction(maybeLambda~value, args, thisObject)
    end
    if maybeLambda \= .nil, maybeLambda~type = "lambda" then do
      return self~callLambda(maybeLambda, args, thisObject)
    end
    if 0 then do
      lambdaScope = .CppScope~new(self~globals)
      do capName over maybeLambda~value["captures"]
        lambdaScope~define(capName, maybeLambda~value["captures"][capName])
      end
      decl = .CppDir~of("node", "function", "type", "auto", "name", name, "params", maybeLambda~value["params"], "body", maybeLambda~value["body"])
      /* invoke with captures as parent scope via temporary globals swap */
      savedGlobals = self~globals
      self~globals = lambdaScope
      lambdaResult = self~invoke(decl, args, thisObject)
      self~globals = savedGlobals
      return lambdaResult
    end
    if left(name, 7) = "vector<" | name = "std::vector" then do
      vecType = name
      if callee~hasIndex("templateArgs") then vecType = "vector<" || callee["templateArgs"][1] || ">"
      return self~buildVector(vecType, args)
    end
    if classes~hasIndex(name) then return self~construct(name, args)
    if wordpos(name, "int double float bool char string long std::string") > 0 then do
      if name = "std::string" then name = "string"
      if args~items = 0 then return self~defaultValue(name)
      if name = "string", args~items >= 2 then return .CppValue~new("string", copies(d2c(args[2]~value // 256, 1), args[1]~value))
      return self~convert(args[1], name)
    end
    select
      when name = "min" | name = "std::min" then do
        if args~items = 1, args[1]~value~isA(.Array) then do
          best = args[1]~value[1]
          do cand over args[1]~value
            if cand~value < best~value then best = cand
          end
          return best
        end
        if args[1]~value <= args[2]~value then return args[1]
        return args[2]
      end
      when name = "max" | name = "std::max" then do
        if args~items = 1, args[1]~value~isA(.Array) then do
          best = args[1]~value[1]
          do cand over args[1]~value
            if cand~value > best~value then best = cand
          end
          return best
        end
        if args[1]~value >= args[2]~value then return args[1]
        return args[2]
      end
      when name = "log10" | name = "std::log10" then return .CppValue~new("double", self~logValue(args[1]~value) / self~logValue(10))
      when name = "log" | name = "std::log" then return .CppValue~new("double", self~logValue(args[1]~value))
      when name = "exp" | name = "std::exp" then return .CppValue~new("double", self~expValue(args[1]~value))
      when name = "sqrt" | name = "std::sqrt" then do
        if args[1]~value < 0 then return .CppValue~new("double", "nan")
        return .CppValue~new("double", self~roundBinary(self~sqrtValue(args[1]~value)))
      end
      when name = "max_element" | name = "std::max_element" | name = "min_element" | name = "std::min_element" then do
        items = self~rangeItems(args[1], args[2])
        best = items[1]
        do cand over items
          if pos("max", name) > 0, cand~value > best~value then best = cand
          if pos("min", name) > 0, cand~value < best~value then best = cand
        end
        holder = .array~of(best)
        return .CppValue~new("iterator", .CppDir~of("holder", holder, "key", 1))
      end
      when name = "partial_sort" | name = "std::partial_sort" then do
        holder = args[1]~value["holder"]
        lo = args[1]~value["key"]; mid = args[2]~value["key"]; hi = args[3]~value["key"] - 1
        do pi = lo to hi
          do pj = pi + 1 to hi
            if holder[pj]~value < holder[pi]~value then do
              tmpCell = holder[pi]; holder[pi] = holder[pj]; holder[pj] = tmpCell
            end
          end
        end
        return .CppValue~new("void", 0)
      end
      when name = "ceil" | name = "std::ceil" then return .CppValue~new("double", trunc(args[1]~value) + (args[1]~value > trunc(args[1]~value)))
      when name = "floor" | name = "std::floor" then return .CppValue~new("double", trunc(args[1]~value) - (args[1]~value < trunc(args[1]~value)))
      when name = "round" | name = "std::round" then return .CppValue~new("double", trunc(args[1]~value + 0.5))
      when name = "fabs" | name = "std::fabs" then return .CppValue~new("double", abs(args[1]~value))
      when name = "isalpha" | name = "std::isalpha" then return .CppValue~new("int", (args[1]~value >= 65 & args[1]~value <= 90) | (args[1]~value >= 97 & args[1]~value <= 122))
      when name = "isdigit" | name = "std::isdigit" then return .CppValue~new("int", args[1]~value >= 48 & args[1]~value <= 57)
      when name = "toupper" | name = "std::toupper" then return .CppValue~new("int", args[1]~value - 32 * (args[1]~value >= 97 & args[1]~value <= 122))
      when name = "tolower" | name = "std::tolower" then return .CppValue~new("int", args[1]~value + 32 * (args[1]~value >= 65 & args[1]~value <= 90))
      when name = "hypot" | name = "std::hypot" then return .CppValue~new("double", self~sqrtValue(args[1]~value * args[1]~value + args[2]~value * args[2]~value))
      when name = "rotate" | name = "std::rotate" then do
        holder = args[1]~value["holder"]
        lo = args[1]~value["key"]; mid = args[2]~value["key"]; hi = args[3]~value["key"] - 1
        segment = .array~new
        do ri = mid to hi
          segment~append(holder[ri])
        end
        do ri = lo to mid - 1
          segment~append(holder[ri])
        end
        do ri = lo to hi
          holder[ri] = segment[ri - lo + 1]
        end
        return .CppValue~new("void", 0)
      end
      when name = "reverse" | name = "std::reverse" then do
        holder = args[1]~value["holder"]
        lo = args[1]~value["key"]
        hi = args[2]~value["key"] - 1
        do while lo < hi
          tmpItem = holder[lo]; holder[lo] = holder[hi]; holder[hi] = tmpItem
          lo += 1; hi -= 1
        end
        if args[1]~value~hasIndex("stringRef") then do
          rebuilt = ""
          do charItem over holder
            rebuilt ||= d2c(charItem~value)
          end
          stringCell = scope~lookup(args[1]~value["stringRef"])
          if stringCell \= .nil then stringCell~value = rebuilt
        end
        return .CppValue~new("void", 0)
      end
      when name = "count_if" | name = "std::count_if" then do
        found = 0
        do elem over self~rangeItems(args[1], args[2])
          if self~callLambda(args[3], .array~of(elem), thisObject)~truthy then found += 1
        end
        return .CppValue~new("size_t", found)
      end
      when name = "snprintf" | name = "std::snprintf" then do
        formatted = self~formatPrintf(args[3]~toString, args~section(3))
        bufferCell = scope~lookup(node["args"][1]["name"])
        if bufferCell \= .nil then do
          bufferCell~value = .array~new
          do ci = 1 to length(formatted)
            bufferCell~value~append(.CppValue~new("char", c2d(substr(formatted, ci, 1))))
          end
          bufferCell~type = "char[]"
          bufferCell~initialized = 1
        end
        return .CppValue~new("int", length(formatted))
      end
      when name = "pow" | name = "std::pow" then return .CppValue~new("double", args[1]~value ** args[2]~value)
      when name = "gcd" | name = "std::gcd" | name = "lcm" | name = "std::lcm" then do
        ga = abs(args[1]~value); gb = abs(args[2]~value)
        do while gb \= 0
          gt = ga // gb; ga = gb; gb = gt
        end
        if pos("lcm", name) > 0 then return .CppValue~new("int", abs(args[1]~value * args[2]~value) % ga)
        return .CppValue~new("int", ga)
      end
      when name = "clamp" | name = "std::clamp" then do
        if args[1]~value < args[2]~value then return args[2]
        if args[1]~value > args[3]~value then return args[3]
        return args[1]
      end
      when name = "midpoint" | name = "std::midpoint" then return .CppValue~new("int", trunc((args[1]~value + args[2]~value) / 2))
      when name = "unique" | name = "std::unique" then do
        items = args[1]~value["holder"]
        writePos = args[1]~value["key"]
        prevValue = .nil
        do ri = args[1]~value["key"] to args[2]~value["key"] - 1
          if prevValue = .nil | items[ri]~value \= prevValue then do
            items[writePos] = items[ri]
            prevValue = items[ri]~value
            writePos += 1
          end
        end
        return .CppValue~new("iterator", .CppDir~of("holder", items, "key", writePos))
      end
      when name = "remove" | name = "std::remove" then do
        items = args[1]~value["holder"]
        writePos = args[1]~value["key"]
        do ri = args[1]~value["key"] to args[2]~value["key"] - 1
          if items[ri]~value \= args[3]~value then do
            items[writePos] = items[ri]
            writePos += 1
          end
        end
        return .CppValue~new("iterator", .CppDir~of("holder", items, "key", writePos))
      end
      when name = "find" | name = "std::find" then do
        holder = args[1]~value["holder"]
        do fi = args[1]~value["key"] to args[2]~value["key"] - 1
          if holder[fi]~value = args[3]~value then ,
            return .CppValue~new("iterator", .CppDir~of("holder", holder, "key", fi))
        end
        return args[2]
      end
      when pos("holds_alternative", name) > 0 then do
        wanted = ""
        if self~pendingTemplateArgs \= .nil then wanted = self~pendingTemplateArgs[1]
        self~pendingTemplateArgs = .nil
        return .CppValue~new("bool", args[1]~value~type = wanted)
      end
      when name = "erase" | name = "std::erase" then do
        kept = .array~new
        removedCount = 0
        do elem over args[1]~value
          if elem~value = args[2]~value then removedCount += 1
          else kept~append(elem)
        end
        args[1]~value = kept
        return .CppValue~new("size_t", removedCount)
      end
      when name = "to_string" | name = "std::to_string" then do
        if args[1]~type = "double" | args[1]~type = "float" then return .CppValue~new("string", format(args[1]~value, , 6))
        return .CppValue~new("string", args[1]~toString)
      end
      when name = "string" | name = "std::string" then do
        if args~items >= 2 then return .CppValue~new("string", copies(d2c(args[2]~value // 256, 1), args[1]~value))
        if args~items = 1 then return .CppValue~new("string", args[1]~toString)
        return .CppValue~new("string", "")
      end
      when name = "getline" | name = "std::getline" then do
        if args[1]~type = "stringstream" then do
          streamRef = self~lvalue(node["args"][1], scope, thisObject)
          streamCell = streamRef["holder"][streamRef["key"]]
          delim = "0a"x
          if args~items >= 3 then delim = d2c(args[3]~value // 256)
          if streamCell~value = "" then return .CppValue~new("bool", 0)
          streamText = streamCell~value
          parse var streamText firstPart (delim) restPart
          streamCell~value = restPart
          ref = self~lvalue(node["args"][2], scope, thisObject)
          cell = ref["holder"][ref["key"]]
          cell~value = firstPart
          cell~type = "string"
          cell~initialized = 1
          return .CppValue~new("bool", 1)
        end
        lineText = self~input
        parse var lineText firstLine "0a"x .
        ref = self~lvalue(node["args"][2], scope, thisObject)
        cell = ref["holder"][ref["key"]]
        cell~value = firstLine
        cell~type = "string"
        cell~initialized = 1
        return args[1]
      end
      when pos("numeric_limits", name) > 0 then return .CppValue~new("int", 2147483647)
      when pos("greater", name) > 0 then return .CppValue~new("comparator", "greater")
      when pos("less<", name) > 0 | name = "less" | name = "std::less" then return .CppValue~new("comparator", "less")
      when (name = "swap" | name = "std::swap"), \self~functions~hasIndex("swap/2") then do
        refA = self~lvalue(node["args"][1], scope, thisObject)
        refB = self~lvalue(node["args"][2], scope, thisObject)
        cellA = refA["holder"][refA["key"]]
        cellB = refB["holder"][refB["key"]]
        tmpValue = cellA~value
        cellA~value = cellB~value
        cellB~value = tmpValue
        return .CppValue~new("void", 0)
      end
      when pos("::", name) > 0, self~classes~hasIndex(left(name, pos("::", name) - 1)) then do
        qualifiedClass = left(name, pos("::", name) - 1)
        qualifiedMethod = substr(name, pos("::", name) + 2)
        if callee~hasIndex("templateArgs") then do
          specClass = qualifiedClass || "<" || callee["templateArgs"][1] || ">"
          if self~classes~hasIndex(specClass) then qualifiedClass = specClass
          else if self~classes[qualifiedClass]~hasIndex("templateParams") then do
            do ti = 1 to self~classes[qualifiedClass]["templateParams"]~items
              if ti <= callee["templateArgs"]~items then do
                argText = callee["templateArgs"][ti]
                if datatype(argText, "N") then argValue = argText + 0
                else if pos("-", argText) > 0 then do
                  parse var argText argVar "-" argSub
                  argCell = scope~lookup(argVar); if argCell = .nil then argCell = self~globals~lookup(argVar); argValue = argCell~value - argSub
                end
                else argValue = 0
                paramName = self~classes[qualifiedClass]["templateParams"][ti]
                specClass2 = qualifiedClass || "<" || argValue || ">"
                if self~classes~hasIndex(specClass2) then qualifiedClass = specClass2
                self~globals~define(paramName, .CppValue~new("int", argValue))
              end
            end
          end
        end
        qm = self~findMethod(qualifiedClass, qualifiedMethod, args~items)
        if qm \= .nil then do
          savedTemplateValue = .nil
          paramName2 = ""
          if callee~hasIndex("templateArgs"), self~classes~hasIndex(left(name, pos("::", name) - 1)), self~classes[left(name, pos("::", name) - 1)]~hasIndex("templateParams") then do
            paramName2 = self~classes[left(name, pos("::", name) - 1)]["templateParams"][1]
            savedTemplateValue = self~globals~lookup(paramName2)~copy
          end
          if thisObject = .nil then qualifiedResult = self~invoke(qm, args, .CppObject~new(qualifiedClass))
          else qualifiedResult = self~invoke(qm, args, thisObject)
          if savedTemplateValue \= .nil then self~globals~define(paramName2, savedTemplateValue)
          return qualifiedResult
        end
        return self~callFunction(name, args, scope, thisObject)
      end
      when name = "stoi" | name = "std::stoi" then return .CppValue~new("int", trunc(args[1]~value + 0))
      when name = "stod" | name = "std::stod" | name = "stof" | name = "std::stof" then return .CppValue~new("double", args[1]~value + 0)
      when name = "stol" | name = "std::stol" | name = "stoll" | name = "std::stoll" then return .CppValue~new("long", trunc(args[1]~value + 0))
      when pos("runtime_error", name) > 0 | pos("logic_error", name) > 0 | pos("out_of_range", name) > 0 | pos("invalid_argument", name) > 0 | pos("bad_alloc", name) > 0 then do
        excObject = .CppObject~new("exception")
        excObject~fields["message"] = .CppValue~new("string", args[1]~toString)
        excType = name
        if pos("::", excType) > 0 then excType = substr(excType, pos("::", excType) + 2)
        return .CppValue~new(excType, excObject)
      end
      when name = "printf" | name = "sprintf" | name = "fprintf" then do
        format = args[1]
        if format~tainted then raise syntax 93.900 additional ("tainted format string - format-string attack refused")
        if pos("%n", format~toString) > 0 then raise syntax 93.900 additional ("%n write primitive - format-string attack refused")
        formatted = self~formatPrintf(format~toString, args)
        self~output = self~output || formatted
        return .CppValue~new("int", length(formatted))
      end
      when name = "strcat" then do
        dest = args[1]
        srcText = args[2]~toString
        if right(dest~type, 2) = "[]", dest~value~isA(.Array) then do
          capacity = dest~value~items
          current = ""
          do cell over dest~value
            if cell~value = 0 then leave
            if datatype(cell~value, "N") then current ||= d2c(cell~value)
            else current ||= cell~value
          end
          resultText = srcText
          if name = "strcat" then resultText = current || srcText
          if length(resultText) + 1 > capacity then ,
            raise syntax 93.900 additional (name "would overflow destination buffer - refused")
          do i = 1 to length(resultText)
            dest~value[i]~value = c2d(substr(resultText, i, 1))
            dest~value[i]~initialized = 1
          end
          dest~value[length(resultText) + 1]~value = 0
          dest~value[length(resultText) + 1]~initialized = 1
          self~recordWrite(name, "", dest)
          return dest
        end
        raise syntax 93.900 additional ("unbounded" name "- buffer overflow primitive refused, use bounded form")
      end
      when name = "strcpy" | name = "gets" | name = "scanf" then ,
        raise syntax 93.900 additional ("unbounded" name "- buffer overflow primitive refused, use bounded form")
      when name = "system" | name = "popen" then do
        if args[1]~tainted then raise syntax 93.900 additional ("tainted input reached command sink" name "- command injection refused")
        raise syntax 93.900 additional ("command execution" name "requires dummy API registration")
      end
      when name = "malloc" then do
        self~allocCount += 1
        if self~failAllocAt = self~allocCount then return .CppValue~new("void*", .nil)
        size = args[1]~value
        if size < 0 then raise syntax 93.900 additional ("negative allocation size - refused")
        cells = .array~new
        do i = 1 to max(1, size)
          cell = .CppValue~new("int", 0)
          cell~initialized = 0
          cells~append(cell)
        end
        id = self~heap~items + 1
        self~heap[id] = cells
        return .CppValue~new("void*", .CppDir~of("holder", cells, "key", 1, "heapId", id, "allocBytes", size))
      end
      when name = "calloc" then do
        size = args[1]~value * args[2]~value
        cells = .array~new
        do i = 1 to max(1, size)
          cells~append(.CppValue~new("int", 0))
        end
        id = self~heap~items + 1
        self~heap[id] = cells
        return .CppValue~new("void*", .CppDir~of("holder", cells, "key", 1, "heapId", id))
      end
      when name = "realloc" then do
        oldRef = args[1]~value
        size = args[2]~value
        cells = .array~new
        do i = 1 to max(1, size)
          if oldRef \= .nil, i <= oldRef["holder"]~items then cells~append(oldRef["holder"][i]~copy)
          else do
            cell = .CppValue~new("int", 0)
            cell~initialized = 0
            cells~append(cell)
          end
        end
        if oldRef \= .nil then do
          do cell over oldRef["holder"]
            cell~expired = 1
          end
        end
        id = self~heap~items + 1
        self~heap[id] = cells
        return .CppValue~new("void*", .CppDir~of("holder", cells, "key", 1, "heapId", id))
      end
      when name = "memset" | name = "memcpy" | name = "memmove" then do
        dest = args[1]
        if right(dest~type, 2) = "[]", dest~value~isA(.Array) then destRef = .CppDir~of("holder", dest~value, "key", 1)
        else destRef = dest~value
        count = args[3]~value
        if destRef["holder"]~isA(.Array), (count > destRef["holder"]~items | right(dest~type, 1) = "*") then do
          elemType = left(dest~type, length(dest~type) - 2)
          if right(dest~type, 1) = "*" then elemType = left(dest~type, length(dest~type) - 1)
          fake = .CppDir~of("node", "sizeof", "type", elemType)
          elemSize = self~eval(fake, scope, thisObject)~value
          if elemSize > 1 then count = trunc(count / elemSize)
        end
        if destRef~hasIndex("holder"), \destRef["holder"]~isA(.Array) then do
          cell = destRef["holder"][destRef["key"]]
          if name = "memcpy", cell~value~isA(.CppObject) then do
            srcCheck = args[2]~value
            if srcCheck~isA(.Directory), srcCheck["holder"] == cell~value~fields then ,
              raise syntax 93.900 additional ("memcpy overlapping ranges - UB refused, use memmove")
          end
          if name = "memset" then do
            byte = args[2]~value // 256
            if cell~value~isA(.CppObject) then do
              do fieldName over cell~value~fields
                fieldCell = cell~value~fields[fieldName]
                if fieldCell~value~isA(.Array) then do
                  do elem over fieldCell~value
                    if elem~value~isA(.Array) then do
                      do subElem over elem~value
                        subElem~value = byte
                        subElem~initialized = 1
                      end
                    end
                    else do
                      elem~value = byte
                      elem~initialized = 1
                    end
                  end
                end
                else do
                  fieldCell~value = byte
                  fieldCell~initialized = 1
                end
              end
            end
            else do
              cell~value = byte * 16843009
              if count < 4 then cell~value = byte * ((256 ** count) - 1) / 255
            end
          end
          else do
            src = args[2]
            srcRef = src~value
            if right(src~type, 2) = "[]", src~value~isA(.Array) then srcRef = .CppDir~of("holder", src~value, "key", 1)
            srcCell = srcRef["holder"][srcRef["key"]]
            if srcCell~value~isA(.CppObject), cell~value~isA(.CppObject) then do
              copiedObject = .CppObject~new(srcCell~value~className)
              do fieldName over srcCell~value~fields
                copiedObject~fields[fieldName] = srcCell~value~fields[fieldName]~copy
              end
              cell~value = copiedObject
              cell~type = srcCell~type
            end
            else if srcCell~value~isA(.CppObject) then do
              do fieldName over srcCell~value~fields
                cell~value = srcCell~value~fields[fieldName]~value
                leave
              end
            end
            else do
              cell~value = srcCell~value
              cell~type = srcCell~type
            end
          end
          if name = "memset" then cell~initialized = 1
          else cell~initialized = srcCell~initialized
          self~recordWrite(name, "", cell)
          return dest
        end
        if name = "memset" then do
          do i = 0 to count - 1
            cell = destRef["holder"][destRef["key"] + i]
            cell~value = args[2]~value
            cell~initialized = 1
            self~recordWrite("memset", "", cell)
          end
        end
        else do
          src = args[2]
          if right(src~type, 2) = "[]", src~value~isA(.Array) then srcRef = .CppDir~of("holder", src~value, "key", 1)
          else srcRef = src~value
          if name = "memcpy", destRef["holder"] == srcRef["holder"] then do
            if destRef["key"] < srcRef["key"] + count & srcRef["key"] < destRef["key"] + count then ,
              raise syntax 93.900 additional ("memcpy overlapping ranges - UB refused, use memmove")
          end
          copied = .array~new
          if \srcRef["holder"]~isA(.Array) then copied~append(srcRef["holder"][srcRef["key"]]~copy)
          else do i = 0 to count - 1
            copied~append(srcRef["holder"][srcRef["key"] + i]~copy)
          end
          do i = 0 to count - 1
            cell = destRef["holder"][destRef["key"] + i]
            cell~value = copied[i + 1]~value
            cell~type = copied[i + 1]~type
            cell~initialized = 1
            self~recordWrite(name, "", cell)
          end
        end
        return dest
      end
      when name = "free" then do
        ref = args[1]~value
        if ref = .nil then return .CppValue~new("void", 0)
        if ref["key"] \= 1 then raise syntax 93.900 additional ("free of interior pointer - UB refused")
        if ref["holder"][1]~expired then raise syntax 93.900 additional ("double free - refused")
        do cell over ref["holder"]
          cell~expired = 1
          if cell~value~isA(.CppObject) then do
            do fieldName over cell~value~fields
              fieldCell = cell~value~fields[fieldName]
              fieldCell~expired = 1
              if fieldCell~value~isA(.Array) then do
                do elem over fieldCell~value
                  elem~expired = 1
                end
              end
            end
          end
        end
        return .CppValue~new("void", 0)
      end
      when name = "expected" | name = "std::expected" | name = "optional" | name = "std::optional" then do
        return .CppValue~new(name || "<int>", args[1])
      end
      when name = "source_location::current" | name = "std::source_location::current" then do
        locObject = .CppObject~new("source_location")
        locLine = 1
        if node["callee"]~hasIndex("line") then locLine = node["callee"]["line"]
        locObject~fields["line"] = .CppValue~new("int", locLine)
        fnName = "main"
        if self~methodStack~items > 0 then fnName = self~methodStack[self~methodStack~items]
        locObject~fields["function_name"] = .CppValue~new("string", fnName)
        locObject~fields["file_name"] = .CppValue~new("string", "main.cpp")
        return .CppValue~new("source_location", locObject)
      end
      when name = "stacktrace::current" | name = "std::stacktrace::current" then do
        frames = ""
        do frameName over self~methodStack
          frames ||= frameName || ";"
        end
        return .CppValue~new("string", frames)
      end
      when name = "ranges::sort" | name = "std::ranges::sort" then do
        items = args[1]~value
        do i = 1 to items~items
          do j = i + 1 to items~items
            if items[j]~value < items[i]~value then do
              tmp = items[i]; items[i] = items[j]; items[j] = tmp
            end
          end
        end
        return .CppValue~new("void", 0)
      end
      when name = "print" | name = "std::print" | name = "println" | name = "std::println" then do
        text = args[1]~toString
        do ai = 2 to args~items
          parse var text before "{}" after
          text = before || args[ai]~toString || after
        end
        self~output = self~output || text
        if pos("println", name) > 0 then self~output = self~output || "0a"x
        return .CppValue~new("void", 0)
      end
      when name = "format" | name = "std::format" then do
        text = args[1]~toString
        do ai = 2 to args~items
          bracePos = pos("{", text)
          if bracePos = 0 then leave
          closePos = pos("}", text, bracePos)
          spec = substr(text, bracePos + 1, closePos - bracePos - 1)
          piece = args[ai]~toString
          if left(spec, 2) = ":>" then piece = right(piece, substr(spec, 3))
          else if left(spec, 2) = ":<" then piece = left(piece, substr(spec, 3))
          else if left(spec, 3) = ":0" then piece = right(piece, substr(spec, 3), "0")
          else if left(spec, 2) = ":." then piece = format(args[ai]~value, , substr(spec, 3, length(spec) - 3))
          text = left(text, bracePos - 1) || piece || substr(text, closePos + 1)
        end
        return .CppValue~new("string", text)
      end
      when name = "setfill" | name = "std::setfill" then do
        if datatype(args[1]~value, "N") then self~formatFill = d2c(args[1]~value)
        else self~formatFill = left(args[1]~toString, 1)
        return .CppValue~new("manipulator", "setfill")
      end
      when pos("span", name) > 0 then do
        spanItems = .array~new
        if args~items >= 2, args[1]~value~isA(.Array) then do
          do si = 1 to args[2]~value
            spanItems~append(args[1]~value[si])
          end
        end
        return .CppValue~new("span<int>", spanItems)
      end
      when name = "move" | name = "std::move" | name = "forward" | name = "std::forward" then return args[1]
      when name = "make_pair" | name = "std::make_pair" then return .CppValue~new("pair<int,int>", args)
      when name = "make_tuple" | name = "std::make_tuple" then return .CppValue~new("tuple<int>", args)
      when name = "std::get" | (name = "get" & callee~hasIndex("templateArgs")) then do
        if callee~hasIndex("templateArgs") then do
          if datatype(callee["templateArgs"][1], "N") then do
            index = callee["templateArgs"][1] + 1
            return args[1]~value[index]
          end
          return args[1]~value
        end
        raise syntax 93.900 additional ("get needs template index")
      end
      when name = "sort" | name = "std::sort" then do
        sortOffset = 0
        if args[1]~type = "iterator" then do
          items = args[1]~value["holder"]
          sortOffset = args[1]~value["key"] - 1
          sortCount = args[2]~value["key"] - args[1]~value["key"]
          if args[1]~value~hasIndex("reverse") then do
            sortOffset = 0
            sortCount = items~items
          end
        end
        else do
          items = args[1]~value
          sortCount = items~items
        end
        do i = 1 + sortOffset to sortCount + sortOffset
          do j = i + 1 to sortCount + sortOffset
            if items[j]~value~isA(.CppObject) then do
              cmpMethod = self~findMethod(items[j]~value~className, "operator<", 1)
              if cmpMethod \= .nil then swapNeeded = self~invoke(cmpMethod, .array~of(items[i]), items[j]~value)~truthy
              else if items[j]~value~fields~hasIndex("first") then do
                swapNeeded = items[j]~value~fields["first"]~value < items[i]~value~fields["first"]~value
                if items[j]~value~fields["first"]~value = items[i]~value~fields["first"]~value then ,
                  swapNeeded = items[j]~value~fields["second"]~value < items[i]~value~fields["second"]~value
              end
              else swapNeeded = 0
            end
            else swapNeeded = items[j]~value < items[i]~value
            if args~items >= 3, args[3]~type = "lambda" then do
              cmp = self~callLambda(args[3], .array~of(items[j], items[i]), thisObject)
              swapNeeded = cmp~truthy
            end
            if args~items >= 3, args[3]~type = "comparator", args[3]~value = "greater" then ,
              swapNeeded = items[j]~value > items[i]~value
            if args[1]~type = "iterator", args[1]~value~hasIndex("reverse") then ,
              swapNeeded = items[j]~value > items[i]~value
            if swapNeeded then do
              tmp = items[i]; items[i] = items[j]; items[j] = tmp
            end
          end
        end
        return .CppValue~new("void", 0)
      end
      when name = "setw" | name = "std::setw" then do
        self~formatWidth = args[1]~value
        return .CppValue~new("manipulator", "setw")
      end
      when name = "setprecision" | name = "std::setprecision" then do
        self~formatPrecision = args[1]~value
        return .CppValue~new("manipulator", "setprecision")
      end
      when name = "async" | name = "std::async" then do
        result = self~callLambda(args[1], .array~new, thisObject)
        return .CppValue~new("future<int>", result)
      end
      when name = "regex_match" | name = "std::regex_match" then do
        text = args[1]~toString
        pattern = args[2]~value
        matched = 0
        if pattern = "[0-9]+" then matched = datatype(text, "W")
        else if pattern = "[a-z]+" then matched = verify(text, "abcdefghijklmnopqrstuvwxyz") = 0 & text \= ""
        else if pattern = ".*" then matched = 1
        else matched = text = pattern
        return .CppValue~new("bool", matched)
      end
      when name = "abs" | name = "std::abs" then do
        if left(args[1]~type, 8) = "complex<" then do
          re = args[1]~value[1]~value; im = args[1]~value[2]~value
          return .CppValue~new("double", self~sqrtValue(re * re + im * im))
        end
        return .CppValue~new("double", abs(args[1]~value))
      end
      when name = "back_inserter" | name = "std::back_inserter" then return args[1]
      when name = "transform" | name = "std::transform" then do
        if args[3]~type = "iterator" then do
          outHolder = args[3]~value["holder"]
          outKey = args[3]~value["key"]
          do elem over self~rangeItems(args[1], args[2])
            mapped = self~callLambda(args[4], .array~of(elem), thisObject)
            outHolder[outKey] = mapped~copy
            outKey += 1
          end
          if args[3]~value~hasIndex("stringRef") then do
            rebuilt = ""
            do charItem over outHolder
              rebuilt ||= d2c(charItem~value // 256, 1)
            end
            stringCell = scope~lookup(args[3]~value["stringRef"])
            if stringCell \= .nil then stringCell~value = rebuilt
          end
          return args[3]
        end
        do elem over self~rangeItems(args[1], args[2])
          mapped = self~callLambda(args[4], .array~of(elem), thisObject)
          args[3]~value~append(mapped~copy)
        end
        return args[3]
      end
      when name = "find_if" | name = "std::find_if" then do
        do elem over self~rangeItems(args[1], args[2])
          if self~callLambda(args[3], .array~of(elem), thisObject)~truthy then ,
            return .CppValue~new("int*", .CppDir~of("holder", .array~of(elem), "key", 1))
        end
        return .CppValue~new("int*", .nil)
      end
      when name = "std::filesystem::exists" | name = "filesystem::exists" then ,
        return .CppValue~new("bool", self~dummyFiles~hasIndex(args[1]~toString))
      when name = "std::chrono::steady_clock::now" | name = "chrono::steady_clock::now" then do
        self~steps += 0
        return .CppValue~new("time_point", self~steps)
      end
      when name = "accumulate" | name = "std::accumulate" then do
        total = args[3]~value
        do elem over self~rangeItems(args[1], args[2])
          total += elem~value
        end
        return .CppValue~new("int", total)
      end
      when name = "count" | name = "std::count" then do
        found = 0
        do elem over self~rangeItems(args[1], args[2])
          if elem~value = args[3]~value then found += 1
        end
        return .CppValue~new("size_t", found)
      end
      when name = "any_cast" | name = "std::any_cast" then return args[1]~value
      when name = "dynamic_cast" then do
        targetType = callee["templateArgs"][1]
        if right(targetType, 1) = "*" then targetType = left(targetType, length(targetType) - 1)
        pointer = args[1]
        if pointer~value = .nil then return .CppValue~new(targetType || "*", .nil)
        target = pointer~value["holder"][pointer~value["key"]]
        current = target~value~className
        do while current \= ""
          if current = targetType then return .CppValue~new(targetType || "*", pointer~value)
          decl = self~classes[current]
          if decl = .nil then leave
          current = decl["base"]
        end
        return .CppValue~new(targetType || "*", .nil)
      end
      when name = "static_cast" | name = "reinterpret_cast" | name = "const_cast" then do
        targetType = callee["templateArgs"][1]
        return self~convert(args[1], targetType)
      end
      when name = "assert" then do
        if \args[1]~truthy then raise syntax 93.900 additional ("assertion failed")
        return .CppValue~new("void", 0)
      end
      when name = "make_unique" | name = "std::make_unique" | name = "make_shared" | name = "std::make_shared" then do
        if callee~hasIndex("templateArgs") then do
          targetType = callee["templateArgs"][1]
          ptrKind = "unique_ptr<"
          if pos("shared", name) > 0 then ptrKind = "shared_ptr<"
          if self~classes~hasIndex(targetType) then do
            object = self~construct(targetType, args)
            return .CppValue~new(ptrKind || targetType || ">", .CppDir~of("holder", .array~of(object), "key", 1, "refcount", .array~of(1)))
          end
          cell = self~defaultValue(targetType)
          if args~items > 0 then cell = self~convert(args[1], targetType)
          return .CppValue~new(ptrKind || targetType || ">", .CppDir~of("holder", .array~of(cell), "key", 1, "refcount", .array~of(1)))
        end
        raise syntax 93.900 additional ("make_unique needs template argument")
      end
      otherwise nop
    end
    if thisObject \= .nil then do
      dispatchClass = thisObject~className
      if self~currentDtorClass \= .nil, self~classes~hasIndex(self~currentDtorClass) then dispatchClass = self~currentDtorClass
      m = self~findMethod(dispatchClass, name, args~items)
      if m \= .nil then return self~invoke(m, args, thisObject)
    end
    return self~callFunction(name, args, thisObject)
  end
  raise syntax 93.900 additional ("cannot call" callee["node"])

/* ---- v32.0, Claude (Fable 5.2) ---- */
/* inside a call of a function template, T is the type it was called with */
::method boundType
  use strict arg type
  depth = self~callDepth
  if depth < 1 then return type
  bindings = self~bindingStack[depth]
  if bindings = .nil then return type
  if bindings~hasIndex(type) then return bindings[type]
  if right(type, 1) = "&" then do
    bare = left(type, length(type) - 1)
    if bindings~hasIndex(bare) then return bindings[bare] || "&"
  end
  return type
/* Stack<int>: inside its member functions T is int */
::method classBindings
  expose classes
  use strict arg typeText
  cut = pos("<", typeText)
  if cut < 2 then return .nil
  decl = classes[left(typeText, cut - 1)]
  if decl = .nil then return .nil
  if \decl~hasIndex("templateParams") then return .nil
  inner = substr(typeText, cut + 1, length(typeText) - cut - 1)
  bindings = .directory~new
  depth = 0
  piece = ""
  at = 1
  do ci = 1 to length(inner) + 1
    ch = substr(inner, ci, 1)
    if ch = "<" then depth += 1
    if ch = ">" then depth -= 1
    if ci > length(inner) | (ch = "," & depth = 0) then do
      piece = strip(piece)
      if at <= decl["templateParams"]~items, piece \= "", \datatype(piece, "N") then bindings[decl["templateParams"][at]] = piece
      at += 1
      piece = ""
    end
    else piece ||= ch
  end
  if bindings~items = 0 then return .nil
  return bindings
/* a member written with braces: P p{2,6}; int x{5}; int y{}; */
::method bracedMember
  expose classes
  use strict arg m, scope, object
  values = .array~new
  do itemNode over m["init"]["items"]
    values~append(self~eval(itemNode, scope, object))
  end
  if classes~hasIndex(m["type"]) then do
    if self~hasConstructor(m["type"]) then return self~construct(m["type"], values)
    made = self~construct(m["type"], .array~new)
    at = 1
    do cm over classes[m["type"]]["members"]
      if cm["node"] \= "field" then iterate
      if cm["static"] = 1 then iterate
      if at <= values~items then made~value~fields[cm["name"]] = self~convert(values[at]~copy, cm["type"])
      made~value~fields[cm["name"]]~initialized = 1
      at += 1
    end
    return made
  end
  if values~items = 0 then made = self~defaultValue(m["type"])
  else if values~items = 1 then made = self~convert(values[1]~copy, m["type"])
  else made = self~convert(self~eval(m["init"], scope, object), m["type"])
  made~initialized = 1
  return made

::method sha256Hex
  use strict arg text
  if self~digester \= .nil then do
    if self~digester = "none" then return "none"
    digest = self~digester~hash(text)
  end
  else do
    self~ensureCryptoProvider
    digest = .SHA256~new(text)~digest
  end
  if digest~length \= 64 | digest~verify("0123456789abcdef") \= 0 then ,
    raise syntax 93.900 additional ("invalid SHA-256 digest from crypto class")
  return digest
::method digestProviderReport
  report = .CppDir~of("engine", "oorexx_crypto_v0.8.7 SHA256", -
    "foreignRuntimeAccelerator", .CryptoLibraryBuild~referenceSwitch \= .nil)
  self~ensureCryptoProvider
  report["foreignRuntimeAccelerator"] = .CryptoLibraryBuild~referenceSwitch \= .nil
  probe = .SHA256~new("")
  report["streamProviderId"] = probe~streamProviderId
  report["falloverReason"] = self~cryptoFallover
  return report
/* v32: the estate rule is that crypto runs through the Foreign Runtime
   wherever crypto supports it; the pure ooRexx classes are the fallover.
   The provider is installed once per process, on the first digest. When
   it cannot be installed the reason is kept and the fallover is used. */
::method ensureCryptoProvider
  if .CryptoLibraryBuild~referenceSwitch \== .nil then return
  if .local~hasEntry("REXXMAS.CPP.CRYPTO.FALLOVER") then return
  signal on syntax name providerFailed
  package = .context~package
  package~loadPackage("CryptoForeignRuntimeProvider.cls")
  installer = package~findClass("CryptoForeignRuntimeInstaller")
  if installer == .nil then do
    .local~setEntry("REXXMAS.CPP.CRYPTO.FALLOVER", "CryptoForeignRuntimeInstaller not found")
    return
  end
  installer~install
  return
  providerFailed:
  reason = condition("O")~message
  if \reason~isA(.String) then reason = condition("O")~errortext
  .local~setEntry("REXXMAS.CPP.CRYPTO.FALLOVER", reason)
  return
::method cryptoFallover
  if .CryptoLibraryBuild~referenceSwitch \== .nil then return ""
  if .local~hasEntry("REXXMAS.CPP.CRYPTO.FALLOVER") then return .local~entry("REXXMAS.CPP.CRYPTO.FALLOVER")
  return "not tried yet"
::requires "crypto.cls"

/* ---- how C prints a double: the binary number, exactly, half to even ---- */
::routine cppBinary                       /* the double nearest to x, all its digits */
  use strict arg x
  numeric digits 80
  if x = 0 then return 0
  sign = 1; if x < 0 then do; sign = -1; x = -x; end
  e = 0; do while x >= 2 ** (e + 64); e += 64; end; do while x < 2 ** (e - 64); e -= 64; end
  do while x >= 2 ** (e + 1); e += 1; end; do while x < 2 ** e; e -= 1; end
  unit = 2 ** (e - 52); n = x / unit; m = n % 1; rest = n - m
  if rest > 0.5 | (rest = 0.5 & m // 2 = 1) then m += 1
  if e < 52 then return sign * m / 2 ** (52 - e)
  return sign * m * unit
::routine cppDecimals                     /* x with n places */
  use strict arg x, n
  numeric digits 400
  a = abs(x) * 10 ** n; w = a % 1; rest = a - w
  if rest > 0.5 | (rest = 0.5 & w // 2 = 1) then w += 1
  t = w; if n > 0 then do; t = right(w, max(n + 1, length(w)), "0"); t = left(t, length(t) - n) || "." || right(t, n); end
  if x < 0 then t = "-" || t
  return t
::routine cppFixed
  use strict arg x, n
  return cppDecimals(cppBinary(x), n)
::routine cppPower                        /* the ten's power of x, after it is rounded to n places */
  use strict arg x, n
  numeric digits 80
  if x = 0 then return 0
  x = abs(x); e = 0; do while x >= 10; x = x / 10; e += 1; end; do while x < 1; x = x * 10; e -= 1; end
  if cppDecimals(x, n) >= 10 then e += 1
  return e
::routine cppScientific
  use strict arg x, n
  numeric digits 80
  x = cppBinary(x); e = cppPower(x, n); sign = "+"; if e < 0 then sign = "-"
  if e < 0 then m = x * 10 ** (-e); else m = x / 10 ** e
  return cppDecimals(m, n) || "e" || sign || right(abs(e), max(2, length(abs(e))), "0")
::routine cppGeneral                      /* as %g does */
  use strict arg x, precision
  if \datatype(x, "N") then return x
  p = max(1, precision); b = cppBinary(x); e = cppPower(b, p - 1)
  if e < -4 | e >= p then do
    parse value cppScientific(x, p - 1) with m "e" tail
    if pos(".", m) > 0 then m = strip(strip(m, "T", "0"), "T", ".")
    return m || "e" || tail
  end
  t = cppDecimals(b, p - 1 - e)
  if pos(".", t) > 0 then t = strip(strip(t, "T", "0"), "T", ".")
  return t
