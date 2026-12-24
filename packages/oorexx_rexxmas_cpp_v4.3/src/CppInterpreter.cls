/* CppInterpreter.cls - a C++ interpreter, entirely in ooRexx.
   Rexxmas project, architecture Tom Dyer, code Muse, 24 Dec 2026.
   "Have you ever thought, what would a c++ interpreter look like?"
   Answer: ooRexx objects executing it, naturally.
   Subset v0.1: types, functions/overloads, classes, constructors,
   references, pointers (boxed), templates (function, deduction),
   namespaces, cout/cin, control flow, strings, vectors-lite.
   UB is not undefined here: it raises, with a line number. Testing
   C++ stops being a nightmare when the interpreter refuses to lie. */

::class CppDir public
::method of class
  use arg a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14, a15, a16, -
    a17, a18, a19, a20, a21, a22, a23, a24, a25, a26, a27, a28, a29, a30, a31, a32
  args = .array~new
  args~append(a1); args~append(a2); args~append(a3); args~append(a4)
  args~append(a5); args~append(a6); args~append(a7); args~append(a8)
  args~append(a9); args~append(a10); args~append(a11); args~append(a12)
  args~append(a13); args~append(a14); args~append(a15); args~append(a16)
  args~append(a17); args~append(a18); args~append(a19); args~append(a20)
  args~append(a21); args~append(a22); args~append(a23); args~append(a24)
  args~append(a25); args~append(a26); args~append(a27); args~append(a28)
  args~append(a29); args~append(a30); args~append(a31); args~append(a32)
  d = .directory~new
  do i = 1 to args~items by 2
    if args[i] = .nil then leave
    d[args[i]] = args[i + 1]
  end
  return d

::class CppValue public
::attribute type
::attribute value
::attribute initialized
::attribute expired
::attribute tainted
::attribute lastWriter
::attribute isStatic
::attribute partial
::method init
  expose type value initialized expired tainted lastWriter isStatic partial
  use strict arg type = "int", value = 0
  initialized = 1
  expired = 0
  tainted = 0
  lastWriter = ""
  isStatic = 0
  partial = 0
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
    do k over value~fields
      copiedValue~fields[k] = value~fields[k]~copy
    end
  end
  c = .CppValue~new(type, copiedValue)
  c~initialized = initialized
  c~expired = 0
  c~tainted = tainted
  c~lastWriter = lastWriter
  return c
::method toString
  expose type value
  numeric digits 30
  if type = "bool" then do
    if value then return "1"
    return "0"
  end
  if type = "double" | type = "float" then do
    if value = trunc(value), abs(value) >= 1000000 then do
      exponent = length(trunc(abs(value))) - 1
      mantissa = value / (10 ** exponent)
      return format(mantissa, , 0) || "e+" || right(exponent, 2, "0")
    end
    s = format(value, , 6)
    if pos(".", s) > 0 then s = strip(s, "T", "0")
    if right(s, 1) = "." then s = left(s, length(s) - 1)
    return s
  end
  if datatype(value, "N") then return format(value, , 0)
  return value
::method truthy
  expose value
  return value \= 0 & value \= ""

::class CppObject public
::attribute className
::attribute fields
::method init
  expose className fields
  use strict arg className
  fields = .directory~new
  return self

::class CppLexer public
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
      do while i <= n & datatype(substr(source, i, 1), "N")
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
      text = substr(source, start, suffixStart - start)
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
::attribute tokens
::attribute pos
::attribute macros
::attribute knownTypes
::attribute typeAliases
::method init
  expose tokens pos macros knownTypes typeAliases
  knownTypes = .directory~new
  do kt over .array~of("array", "string_view", "span", "initializer_list", "optional", "variant", "any", "function", "unique_ptr", "shared_ptr", "vector", "map", "set", "deque", "unordered_map", "priority_queue", "stack", "queue", "bitset", "complex", "future", "regex", "expected", "generator", "source_location", "mdspan", "extents", "inplace_vector", "flat_map", "flat_set", "hive", "simd", "thread", "mutex", "atomic", "pair", "tuple", "stringstream", "ofstream", "ifstream", "fstream")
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
  use strict arg text
  t = self~peek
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
  if wordpos(t["text"], "static int long short char bool double float void string auto unsigned signed size_t vector std map set pair unique_ptr shared_ptr thread mutex stringstream struct enum") > 0 then return 1
  return self~knownTypes~hasIndex(t["text"])
::method typeSuffix
  suffix = ""
  do while self~atOp("*") | self~atOp("&") | self~atId("const")
    token = self~next["text"]
    if token \= "const" then suffix ||= token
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
    if self~atId("int") | self~atId("short") then self~next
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
  do while self~atOp("*") | self~atOp("&") | self~atOp("const")
    suffix = self~next["text"]
    if suffix \= "const" then type ||= suffix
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
      params~append(self~expectId)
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
      if self~atOp("{") | self~atOp(":") | self~atOp(";") then do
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
  self~knownTypes[name] = 1
  base = ""
  if self~atOp(":") then do
    self~next
    do while self~atId("public") | self~atId("private") | self~atId("protected") | self~atId("virtual")
      self~next
    end
    base = self~expectId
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
          self~expectOp("(")
          fieldExpr = self~parseExpression
          self~expectOp(")")
          initList~append(.CppDir~of("field", fieldName, "expr", fieldExpr))
          if self~atOp(",") then self~next
        end
      end
      body = self~parseBlock
      members~append(.CppDir~of("node", "ctor", "name", name, "params", params, "body", body, "initList", initList))
      iterate
      end
    end
    isVirtualMember = 0
    if self~atId("virtual") then do
      saveVirtual = self~pos
      self~next
      if self~atOp("~") then isVirtualMember = 1
      else self~pos = saveVirtual
    end
    if self~atOp("~") then do
      self~next
      self~expectId
      params = self~parseParams
      body = self~parseBlock
      members~append(.CppDir~of("node", "dtor", "params", params, "body", body, "virtual", isVirtualMember))
      iterate
    end
    isStaticMember = self~atId("static")
    if self~atId("virtual") then isVirtualMember = 1
    type = self~parseType
    if self~atOp("(") then do
      saveFn = self~pos
      self~next
      if self~atOp("*") then do
        self~next
        memberName = self~expectId
        self~expectOp(")")
        innerParams = self~parseParams
        self~expectOp(";")
        members~append(.CppDir~of("node", "field", "type", "functionptr", "name", memberName, "init", .nil, "static", 0))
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
        if self~atOp("=") then do
          self~next
          init = self~parseExpression
        end
        members~append(.CppDir~of("node", "field", "type", fieldType, "name", memberName, "init", init, "static", isStaticMember))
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
      self~expectOp(")")
      innerParams = self~parseParams
      type = "functionptr"
    end
    else if self~peek["kind"] = "id" then name = self~next["text"]
    default= .nil
    if self~atOp("=") then do
      self~next
      default = self~parseExpression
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
    stmts~append(self~parseStatement)
  end
  self~expectOp("}")
  return .CppDir~of("node", "block", "stmts", stmts)
::method parseStatement
  startLine = self~peek["line"]
  stmt = self~parseStatementInner
  if stmt~isA(.Directory), \stmt~hasIndex("line") then stmt["line"] = startLine
  return stmt
::method parseStatementInner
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
  if self~atId("for") then do
    self~next
    self~expectOp("(")
    /* range-for: type name : expr */
    save = self~pos
    if self~isTypeStart then do
      type = self~parseType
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
    if \self~atOp(";") then expr = self~parseExpression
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
    type = self~parseType
    baseDeclType = type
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
        if self~atOp("=") then do
          self~next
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
      decl = .CppDir~of("node", "decl", "type", type, "name", name, "init", init, "ctorArgs", ctorArgs, "static", isStatic)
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
          decls~append(.CppDir~of("node", "decl", "type", extraType, "name", extraName, "init", extraInit, "ctorArgs", .nil))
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
::method parsePrimary
  t = self~next
  select
    when t["kind"] = "int" then do
        litType = "int"
        if t~hasIndex("litType") then litType = t["litType"]
        return .CppDir~of("node", "literal", "type", litType, "value", t["text"])
      end
    when t["kind"] = "double" then return .CppDir~of("node", "literal", "type", "double", "value", t["text"])
    when t["kind"] = "string" then return .CppDir~of("node", "literal", "type", "string", "value", t["text"])
    when t["kind"] = "char" then return .CppDir~of("node", "literal", "type", "int", "value", c2d(t["text"]))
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
        if self~atOp("[") then do
          self~next
          self~expectOp("]")
        end
        operand = self~parseUnary
        return .CppDir~of("node", "delete", "operand", operand)
      end
      name = t["text"]
      do while self~atOp("::")
        self~next
        name ||= "::" || self~expectId
      end
      if self~atOp("<"), (pos("make_", name) > 0 | pos("get", name) > 0 | pos("any_cast", name) > 0 | pos("_cast", name) > 0 | self~knownTypes~hasIndex(name)) then do
        /* template args in call: name<T>(...) - try, backtrack */
        save = self~pos
        self~next
        ok = 1
        args = .array~new
        do while \self~atOp(">")
          if self~peek["kind"] = "int" then args~append(self~next["text"])
          else if self~isTypeStart | self~peek["kind"] = "id" then args~append(self~parseType)
          else do
            ok = 0
            leave
          end
          if self~atOp(",") then self~next
        end
        if ok & self~atOp(">") then do
          self~next
          if self~atOp("(") then return .CppDir~of("node", "name", "name", name, "line", t["line"], "templateArgs", args)
        end
        self~pos = save
      end
      return .CppDir~of("node", "name", "name", name, "line", t["line"])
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
        else captures~append(.CppDir~of("name", self~expectId, "byRef", 0))
        if self~atOp(",") then self~next
      end
      self~expectOp("]")
      params = .array~new
      if self~atOp("(") then params = self~parseParams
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
            self~expectOp(")")
            return .CppDir~of("node", "fold", "name", packName, "op", foldOp)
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
::attribute vars
::attribute parent
::method init
  expose vars parent
  use arg parent
  vars = .directory~new
  return self
::method lookup
  expose vars parent
  use strict arg name
  if vars~hasIndex(name) then return vars[name]
  if parent \= .nil then return parent~lookup(name)
  return .nil
::method define
  expose vars
  use strict arg name, value
  vars[name] = value
  return value

::class CppEngine public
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
::attribute frameStack
::attribute currentLine
::attribute stopAtStep
::attribute stopped
::attribute snapshot
::attribute allocFailAt
::attribute allocCount
::attribute pendingChanges
::attribute lastRefusal
::method init
  expose functions classes globals output input inputPos steps stepLimit trace traceEnabled dummyApi faultAtStep faultKind pendingThrow writeLedger methodStack sinks callDepth heap threadCount lastWriterByWhere eventId statics dummyFiles formatWidth formatPrecision formatFixed modifiedNames generatorValues frameStack currentLine stopAtStep stopped snapshot allocFailAt allocCount pendingChanges lastRefusal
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
  frameStack = .array~new
  currentLine = 0
  stopAtStep = 0
  stopped = 0
  snapshot = .nil
  allocFailAt = 0
  allocCount = 0
  pendingChanges = .array~new
  lastRefusal = .nil
  return self
::method raceReport
  /* data races from the write ledger: same location written by
     two different threads. Atomic locations are excluded by type
     recorded at write time in the where key suffix. */
  expose writeLedger
  writersByWhere = .directory~new
  races = .array~new
  do entry over writeLedger
    if left(entry["writer"], 7) = "thread:" then do
      where = entry["where"]
      if right(where, 7) = ":atomic" then iterate
      if \writersByWhere~hasIndex(where) then writersByWhere[where] = .directory~new
      writersByWhere[where][entry["writer"]] = 1
    end
  end
  do where over writersByWhere
    if writersByWhere[where]~items > 1 then ,
      races~append(.CppDir~of("where", where, "writers", writersByWhere[where]~items))
  end
  return races
::method registerSink
  /* pen-test sink: dummy api name/arg index/kind command|sql|path|format|html */
  expose sinks
  use strict arg name, argIndex, kind
  sinks[name] = .CppDir~of("arg", argIndex, "kind", kind)
  return self
::method recordWrite
  expose writeLedger methodStack steps lastWriterByWhere eventId statics dummyFiles formatWidth formatPrecision formatFixed modifiedNames generatorValues currentLine
  use arg where, oldValue, newValue, origin = "program"
  writer = "main"
  if methodStack~items > 0 then writer = methodStack[methodStack~items]
  if left(newValue~type, 7) = "atomic<" then where ||= ":atomic"
  eventId += 1
  previousWriter = ""
  if lastWriterByWhere~hasIndex(where) then previousWriter = lastWriterByWhere[where]
  writeLedger~append(.CppDir~of("id", eventId, "step", steps, "line", currentLine, "writer", writer, "where", where, -
    "old", oldValue, "new", newValue~toString, "tainted", newValue~tainted, -
    "previousWriter", previousWriter, "category", "WRITE", "origin", origin))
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
  expose faultAtStep faultKind pendingThrow writeLedger methodStack sinks callDepth heap threadCount lastWriterByWhere eventId statics dummyFiles formatWidth formatPrecision formatFixed modifiedNames generatorValues
  use strict arg step, kind = "throw"
  faultAtStep = step
  faultKind = kind
  return self

::method injectAllocFailure
  /* Bench: the nth allocation (new/malloc/calloc/realloc, counted
     from 1) fails: new throws std::bad_alloc, malloc family
     returns a null pointer. 0 disables. */
  expose allocFailAt
  use strict arg n
  allocFailAt = n
  return self
::method injectValueChange
  /* Bench: before step n, variable X of live function F gets
     value V (a CppValue or a plain Rexx value converted to the
     variable type). Refused by name at that step if X is not
     live in F or V does not fit the type. Recorded in the write
     ledger with origin "outside". */
  expose pendingChanges
  use strict arg step, functionName, variableName, value
  pendingChanges~append(.CppDir~of("step", step, "function", functionName, -
    "variable", variableName, "value", value, "done", 0))
  return self
::method valueText
  use strict arg cell
  if \cell~initialized then return "<uninitialized>"
  if cell~value = .nil then return "null"
  if cell~type = "char" | cell~type = "unsigned char" then do
    if datatype(cell~value, "N") then return d2c(cell~value // 256) "(" || cell~value || ")"
    return cell~value
  end
  if cell~value~isA(.CppObject) then return cell~value~className "object"
  if cell~value~isA(.Array) then do
    parts = .array~new
    do elem over cell~value
      if elem~isA(.CppValue) then parts~append(self~valueText(elem))
      else parts~append(elem)
    end
    return "[" || parts~toString("L", ",") || "]"
  end
  if cell~value~isA(.Directory) then do
    if cell~value~hasIndex("holder") then return "pointer"
    parts = .array~new
    do k over cell~value
      if cell~value[k]~isA(.CppValue) then parts~append(k "=" || self~valueText(cell~value[k]))
    end
    return "{" || parts~toString("L", ",") || "}"
  end
  return cell~toString
::method describeVar
  use strict arg name, cell
  fields = .array~new
  if cell~value~isA(.CppObject) then do
    do fieldName over cell~value~fields
      fields~append(self~describeVar(fieldName, cell~value~fields[fieldName]))
    end
  end
  return .CppDir~of("name", name, "type", cell~type, "value", self~valueText(cell), -
    "initialized", cell~initialized, "fields", fields)
::method takeSnapshot
  /* Bench snapshot at a stop: step, source line, function, output,
     every live frame with its variables (name/type/value/
     initialized, object fields), globals, and the write ledger
     so far. Deterministic: same step, same snapshot. */
  expose frameStack globals steps currentLine output writeLedger
  frames = .array~new
  do frame over frameStack
    seen = .directory~new
    vars = .array~new
    scope = frame["scope"]
    do while scope \= .nil, scope \= globals
      do name over scope~vars
        if \seen~hasIndex(name) then do
          seen[name] = 1
          vars~append(self~describeVar(name, scope~vars[name]))
        end
      end
      scope = scope~parent
    end
    frames~append(.CppDir~of("function", frame["name"], "variables", vars))
  end
  globalVars = .array~new
  do name over globals~vars
    globalVars~append(self~describeVar(name, globals~vars[name]))
  end
  ledgerCopy = .array~new
  do entry over writeLedger
    ledgerCopy~append(entry)
  end
  return .CppDir~of("step", steps, "line", currentLine, -
    "function", frames[frames~items]["function"], "output", output, -
    "frames", frames, "globals", globalVars, "writeLedger", ledgerCopy)
::method applyPendingChanges
  expose pendingChanges frameStack steps
  do change over pendingChanges
    if change["done"] | steps < change["step"] then iterate
    change["done"] = 1
    targetFrame = .nil
    do frame over frameStack
      if frame["name"] = change["function"] then targetFrame = frame
    end
    if targetFrame = .nil then ,
      raise syntax 93.900 additional ("value change refused: function" change["function"] "is not live at step" steps)
    cell = .nil
    scope = targetFrame["scope"]
    do while scope \= .nil, scope \= self~globals, cell = .nil
      if scope~vars~hasIndex(change["variable"]) then cell = scope~vars[change["variable"]]
      scope = scope~parent
    end
    if cell = .nil then ,
      raise syntax 93.900 additional ("value change refused: variable" change["variable"] "is not live in" change["function"] "at step" steps)
    newValue = change["value"]
    if \newValue~isA(.CppValue) then newValue = .CppValue~new(cell~type, newValue)
    if wordpos(cell~type, "int long long long short char unsigned unsigned long bool") > 0 | cell~type = "unsigned char" then do
      if \datatype(newValue~value, "N") then ,
        raise syntax 93.900 additional ("value change refused:" newValue~toString "does not fit" cell~type "variable" change["variable"])
      lo = ""; hi = ""
      if cell~type = "int" then do; lo = -2147483648; hi = 2147483647; end
      if cell~type = "short" then do; lo = -32768; hi = 32767; end
      if cell~type = "char" then do; lo = -128; hi = 127; end
      if cell~type = "unsigned char" then do; lo = 0; hi = 255; end
      if cell~type = "unsigned" then do; lo = 0; hi = 4294967295; end
      if cell~type = "bool" then do; lo = 0; hi = 1; end
      if lo \= "", (newValue~value < lo | newValue~value > hi) then ,
        raise syntax 93.900 additional ("value change refused:" newValue~value "does not fit" cell~type "variable" change["variable"])
    end
    oldText = cell~toString
    converted = self~convert(newValue, cell~type)
    cell~value = converted~value
    cell~initialized = 1
    self~recordWrite(change["variable"], oldText, cell, "outside")
  end
  return self
::method refusalCode
  use strict arg message
  select
    when pos("division by zero", message) > 0 then return "division-by-zero"
    when pos("out of bounds", message) > 0 | pos("out of range", message) > 0 then return "out-of-bounds"
    when pos("null pointer", message) > 0 then return "null-pointer"
    when pos("overflow", message) > 0 then return "overflow"
    when pos("uninitialized", message) > 0 then return "uninitialized-read"
    when pos("dangling", message) > 0 | pos("expired", message) > 0 then return "dangling"
    when pos("step limit", message) > 0 then return "step-limit"
    when pos("undefined function", message) > 0 then return "undefined-function"
    when pos("unsequenced", message) > 0 then return "unsequenced"
    when pos("format-string", message) > 0 | pos("format string", message) > 0 then return "format-string"
    when pos("unbounded", message) > 0 then return "unbounded"
    when pos("double free", message) > 0 | pos("double delete", message) > 0 then return "double-free"
    when pos("use after free", message) > 0 then return "use-after-free"
    when pos("shift", message) > 0 then return "shift-ub"
    when pos("stack overflow", message) > 0 then return "stack-overflow"
    when pos("missing return", message) > 0 then return "missing-return"
    when pos("deadlock", message) > 0 | pos("already locked", message) > 0 then return "deadlock"
    when pos("tainted", message) > 0 then return "tainted-sink"
    when pos("dummy API failure", message) > 0 then return "dummy-failure"
    when pos("injected fault", message) > 0 then return "injected-fault"
    when pos("value change refused", message) > 0 then return "value-change-refused"
    when pos("parse error", message) > 0 then return "parse-error"
    when pos("undeclared identifier", message) > 0 then return "undeclared-identifier"
    otherwise return "refused"
  end
::method run
  expose output stopped snapshot lastRefusal currentLine
  numeric digits 30
  use strict arg source, inputText = ""
  self~input = inputText
  stopped = 0
  snapshot = .nil
  lastRefusal = .nil
  signal on syntax name runRefused
  source = self~preprocess(source)
  tokens = .CppLexer~tokenize(source)
  parser = .CppParser~new(tokens)
  decls = parser~parseProgram
  do d over decls
    self~registerDecl(d, "")
  end
  result = self~callFunction("main", .array~new, .nil)
  signal off syntax
  return result
  runRefused:
    message = condition("O")~message
    if pos("CPP_STOP", message) > 0 then do
      stopped = 1
      return .CppValue~new("int", 0)
    end
    if pos("CPP_THROW", message) > 0 then message = "uncaught C++ exception:" self~pendingThrow~toString
    lastRefusal = .CppDir~of("code", self~refusalCode(message), "line", currentLine, "message", message)
    raise propagate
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
          globals~define(decl["name"], .CppValue~new(decl["type"] || "[][]", cells))
        end
        else do
          do i = 1 to size
            cells~append(self~defaultValue(decl["type"]))
          end
          globals~define(decl["name"], .CppValue~new(decl["type"] || "[]", cells))
        end
      end
      else if self~classes~hasIndex(decl["type"]) then do
        object = self~construct(decl["type"], .array~new)
        do fieldName over object~value~fields
          object~value~fields[fieldName]~initialized = 1
        end
        globals~define(decl["name"], object)
      end
      else do
        value = self~defaultValue(decl["type"])
        if decl["init"] \= .nil then value = self~eval(decl["init"], globals, .nil)
        globals~define(decl["name"], self~convert(value, decl["type"]))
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
  select
    when type = "int" | type = "long" | type = "size_t" | type = "unsigned" then return .CppValue~new("int", 0)
    when type = "double" | type = "float" then return .CppValue~new("double", 0)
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
    when type = "stringstream" then return .CppValue~new("stringstream", "")
    when type = "thread" then return .CppValue~new("thread", .nil)
    when left(type, 9) = "optional<" then return .CppValue~new(type, .nil)
    when left(type, 7) = "atomic<" then return .CppValue~new(type, 0)
    when left(type, 5) = "pair<" | left(type, 6) = "tuple<" then return .CppValue~new(type, .array~new)
    when right(type, 2) = "[]" then return .CppValue~new(type, .array~new)
    when right(type, 1) = "*" then return .CppValue~new(type, .nil)
    when classes~hasIndex(type) then return self~construct(type, .array~new)
    otherwise return .CppValue~new(type, 0)
  end
::method construct
  expose classes
  use arg className, args, skipCtor = 0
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
  if decl["base"] \= "" then do
    baseValue = self~construct(decl["base"], .array~new)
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
        if m~hasIndex("arraySize"), m["arraySize"] \= .nil then size = m["arraySize"]["value"]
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
        value = self~defaultValue(m["type"])
        if wordpos(m["type"], "int long double float bool char") > 0 then value~initialized = 0
        object~fields[m["name"]] = value
      end
    end
  end
  do m over decl["members"]
    if m["node"] = "field", m["init"] \= .nil then do
      scope = .CppScope~new(self~globals)
      object~fields[m["name"]] = self~convert(self~eval(m["init"], scope, object), m["type"])
    end
  end
  if \skipCtor then do m over decl["members"]
    if m["node"] = "ctor", m["params"]~items = args~items then do
      self~invoke(m, args, object)
      leave
    end
  end
  return .CppValue~new(className, object)
::method sqrtValue
  numeric digits 30
  use strict arg x
  if x = 0 then return 0
  guess = x / 2
  if guess = 0 then guess = 1
  do 60
    guess = (guess + x / guess) / 2
  end
  return guess
::method bitsToFloat
  numeric digits 30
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
  numeric digits 30
  use strict arg x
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
  numeric digits 30
  use strict arg x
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
  mantissa = trunc(x * 4503599627370496 + 0.5)
  if mantissa >= 9007199254740992 then do
    mantissa = trunc(mantissa / 2)
    exponent += 1
  end
  result = mantissa / 4503599627370496
  if exponent > 0 then result = result * (2 ** exponent)
  if exponent < 0 then result = result / (2 ** (-exponent))
  return sign * result
::method convert
  expose classes
  use strict arg value, type
  if right(type, 1) = "*", right(value~type, 2) = "[]", value~value~isA(.Array) then ,
    return .CppValue~new(type, .CppDir~of("holder", value~value, "key", 1))
  if classes~hasIndex(type), value~value~isA(.CppObject) then do
    /* a user copy constructor runs; without one, fields copy */
    decl = classes[type]
    do m over decl["members"]
      if m["node"] = "ctor", m["params"]~items = 1, -
          (m["params"][1]["type"] = type || "&" | m["params"][1]["type"] = type) then do
        fresh = self~construct(type, .array~new, 1)
        self~invoke(m, .array~of(value), fresh~value)
        return fresh
      end
    end
    copied = .CppObject~new(type)
    do fieldName over value~value~fields
      copied~fields[fieldName] = value~value~fields[fieldName]~copy
    end
    return .CppValue~new(type, copied)
  end
  if value = .nil then return self~defaultValue(type)
  if right(type, 1) = "*", value~type = "nullptr" then return .CppValue~new(type, .nil)
  if right(type, 1) = "*", datatype(value~value, "N"), value~value = 0 then return .CppValue~new(type, .nil)
  if left(type, 7) = "atomic<" then return .CppValue~new(type, trunc(value~value))
  if left(type, 9) = "function<" then return .CppValue~new(type, value)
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
    numeric digits 30
    wrapped = trunc(value~value) - trunc(trunc(value~value) / 256) * 256
    if wrapped < 0 then wrapped += 256
    if type = "char", wrapped >= 128 then wrapped -= 256
    return .CppValue~new(type, wrapped)
  end
  if type = "short" then do
    numeric digits 30
    wrapped = trunc(value~value) - trunc(trunc(value~value) / 65536) * 65536
    if wrapped < 0 then wrapped += 65536
    if wrapped >= 32768 then wrapped -= 65536
    return .CppValue~new("short", wrapped)
  end
  if type = "unsigned" | type = "size_t" then do
    numeric digits 30
    wrapped = trunc(value~value) - trunc(trunc(value~value) / 4294967296) * 4294967296
    if wrapped < 0 then wrapped += 4294967296
    return .CppValue~new("unsigned", wrapped)
  end
  if type = "unsigned long" then do
    numeric digits 30
    raw = value~value
    if value~type = "char", \datatype(raw, "N") then raw = c2d(raw)
    wrapped = trunc(raw) - trunc(trunc(raw) / 18446744073709551616) * 18446744073709551616
    if wrapped < 0 then wrapped += 18446744073709551616
    return .CppValue~new("unsigned long", wrapped)
  end
  if type = "int" | type = "long" | type = "long long" then do
    numeric digits 30
    raw = value~value
    if value~type = "char", \datatype(raw, "N") then raw = c2d(raw)
    if type = "int" then do
      wrapped = trunc(raw) - trunc(trunc(raw) / 4294967296) * 4294967296
      if wrapped >= 2147483648 then wrapped -= 4294967296
      if wrapped < -2147483648 then wrapped += 4294967296
      return .CppValue~new("int", wrapped)
    end
    return .CppValue~new(type, trunc(raw))
  end
  if type = "double" | type = "float" then return .CppValue~new("double", self~roundBinary(value~value + 0))
  if type = "bool" then return .CppValue~new("bool", value~truthy)
  if type = "string" | type = "string_view" then return .CppValue~new(type, value~toString)
  if type = "char" then do
    if datatype(value~value, "N") then return .CppValue~new("char", d2c(value~value))
    return .CppValue~new("char", left(value~value, 1))
  end
  return value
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
    return self~invoke(decl, args, thisObject)
  end
  /* try std:: prefix variants */
  key2 = "std::" || key
  if functions~hasIndex(key2) then return self~invoke(functions[key2][1], args, thisObject)
  /* default arguments: fewer args than params, rest defaulted */
  do fkey over functions
    parse var fkey fnName "/" fnArity
    if fnName = name | fnName = "std::" || name then do
      decl = functions[fkey][1]
      if decl["params"]~items > args~items then do
        usable = 1
        do pi = args~items + 1 to decl["params"]~items
          if decl["params"][pi]["default"] = .nil then usable = 0
        end
        if usable then return self~invoke(decl, args, thisObject)
      end
    end
  end
  do fkey over functions
    parse var fkey fnName "/" .
    if fnName = name then do
      decl = functions[fkey][1]
      do p over decl["params"]
        if p["type"] = "pack" then return self~invoke(decl, args, thisObject)
      end
    end
  end
  raise syntax 93.900 additional ("undefined function" name "with" args~items "args - linker error, but readable")
::method invoke
  expose globals methodStack callDepth frameStack
  use strict arg decl, args, thisObject
  callDepth += 1
  if callDepth > 500 then raise syntax 93.900 additional ("stack overflow - recursion depth refused")
  methodStack~append(decl["name"])
  scope = .CppScope~new(globals)
  frameStack~append(.CppDir~of("name", decl["name"], "scope", scope))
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
    else if right(p["type"], 1) \= "&" then value = self~convert(value~copy, p["type"])
    if p["name"] \= "" then scope~define(p["name"], value)
  end
  if decl~hasIndex("initList"), thisObject \= .nil then do
    do initItem over decl["initList"]
      fieldValue = self~eval(initItem["expr"], scope, thisObject)
      thisObject~fields[initItem["field"]] = fieldValue~copy
      thisObject~fields[initItem["field"]]~initialized = 1
    end
  end
  savedGenerator = self~generatorValues
  self~generatorValues = .array~new
  signal = self~execBlock(decl["body"], scope, thisObject)
  yielded = self~generatorValues
  self~generatorValues = savedGenerator
  if pos("generator<", decl["type"]) > 0 then return .CppValue~new(decl["type"], yielded)
  if signal["kind"] = "throw" then do
    /* propagate as Rexx condition carrying value in message for main,
       but try/catch inside functions already handled it; rethrow via
       a directory signal stored on engine for caller frames */
    self~pendingThrow = signal["value"]
    methodStack~delete(methodStack~items)
    frameStack~delete(frameStack~items)
    callDepth -= 1
    raise syntax 93.900 additional ("CPP_THROW")
  end
  methodStack~delete(methodStack~items)
  frameStack~delete(frameStack~items)
  callDepth -= 1
  if signal["kind"] = "return", decl~hasIndex("type"), right(decl["type"], 1) = "&", -
      signal~hasIndex("valueExpired"), signal["valueExpired"] then ,
    raise syntax 93.900 additional ("dangling reference returned from" decl["name"] "- UB refused")
  if signal["kind"] = "return" then do
    if decl~hasIndex("type"), signal["value"] \= .nil then return self~convert(signal["value"], decl["type"])
    if signal["value"] = .nil then return self~defaultValue(decl["type"])
    return signal["value"]
  end
  if decl~hasIndex("type"), decl["type"] \= "void", decl["name"] \= "main" then ,
    raise syntax 93.900 additional ("missing return in" decl["name"] "- undefined behaviour refused")
  if decl~hasIndex("type") then return self~defaultValue(decl["type"])
  return .CppValue~new("void", 0)
::method execTry
  use strict arg stmt, scope, thisObject
  signal on syntax name cppThrowCaught
  signal = self~execBlock(stmt["body"], scope, thisObject)
  signal off syntax
  if signal["kind"] = "throw" then return self~dispatchCatch(stmt, signal, scope, thisObject)
  return signal
  cppThrowCaught:
  if pos("CPP_THROW", condition("O")~message) = 0 then raise propagate
  signal = .CppDir~of("kind", "throw", "value", self~pendingThrow)
  return self~dispatchCatch(stmt, signal, scope, thisObject)
::method dispatchCatch
  use strict arg stmt, signal, scope, thisObject
  do c over stmt["catches"]
    catchType = c["type"]
    if right(catchType, 1) = "&" then catchType = left(catchType, length(catchType) - 1)
    if catchType = "..." | catchType = signal["value"]~type | -
        (catchType = "exception" & wordpos(signal["value"]~type, "string bad_alloc runtime_error logic_error out_of_range") > 0) then do
      child = .CppScope~new(scope)
      if c["name"] \= "" then child~define(c["name"], signal["value"])
      return self~execBlock(c["body"], child, thisObject)
    end
  end
  return signal
::method execBlock
  use strict arg block, scope, thisObject
  child = .CppScope~new(scope)
  signal = .CppDir~of("kind", "normal")
  signal on syntax name blockUnwind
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
  signal off syntax
  if signal["kind"] = "return" then do
    /* a returned reference to a local of this block dangles once
       the block exits; identity, not the expired flag, which the
       cleanup below has not set yet */
    if \signal~hasIndex("valueExpired") then signal["valueExpired"] = 0
    do localName over child~vars
      if child~vars[localName]~identityHash = signal["value"]~identityHash then ,
        signal["valueExpired"] = 1
    end
    signal["value"] = signal["value"]~copy
  end
  orderedNames = .array~new
  do name over child~vars
    orderedNames~append(name)
  end
  do oi = orderedNames~items to 1 by -1
    name = orderedNames[oi]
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
        self~runDestructors(cell~value)
        do fieldName over cell~value~fields
          cell~value~fields[fieldName]~expired = 1
        end
        if right(cell~type, 2) = "[]" then do
          do elem over cell~value
            elem~expired = 1
          end
        end
      end
      if \cell~isStatic then cell~expired = 1
    end
  end
  return signal
  blockUnwind:
    /* a C++ throw (or a Bench stop) unwinds through this block:
       local objects are destroyed, derived then base, before the
       condition continues. Other refusals are interpreter errors
       and do not run program destructors. */
    unwindMessage = condition("O")~message
    if pos("CPP_THROW", unwindMessage) = 0 then raise propagate
    do name over child~vars
      cell = child~vars[name]
      if cell~isA(.CppValue), cell~value~isA(.CppObject), \cell~isStatic then ,
        self~runDestructorsQuiet(cell~value)
      if cell~isA(.CppValue), \cell~isStatic then cell~expired = 1
    end
    raise propagate
::method runDestructorsQuiet
  /* during throw unwinding a destructor that itself throws or is
     refused must not replace the original throw */
  use strict arg object
  signal on syntax name dtorQuietRefused
  self~runDestructors(object)
  signal off syntax
  return self
  dtorQuietRefused:
    return self
::method runDestructors
  /* derived destructor first, then each base class destructor */
  use strict arg object
  className = object~className
  do while className \= ""
    decl = self~classes[className]
    if decl = .nil then leave
    do m over decl["members"]
      if m["node"] = "dtor" then self~invoke(m, .array~new, object)
    end
    className = decl["base"]
  end
  return self
::method exec
  expose steps stepLimit trace traceEnabled faultAtStep faultKind output currentLine frameStack stopAtStep stopped snapshot
  use strict arg stmt, scope, thisObject
  steps += 1
  if stmt~hasIndex("line") then currentLine = stmt["line"]
  if frameStack~items > 0 then frameStack[frameStack~items]["scope"] = scope
  self~applyPendingChanges
  if stopAtStep > 0, steps >= stopAtStep, \stopped then do
    /* Bench clean stop: stop before executing this step and say
       so, with the state, instead of a step-limit refusal. */
    stopped = 1
    snapshot = self~takeSnapshot
    raise syntax 93.900 additional ("CPP_STOP")
  end
  if wordpos(stmt["node"], "expr return decl") > 0 then self~modifiedNames = .directory~new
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
        if stmt["type"] = "thread" then value = .CppValue~new("thread", args[1])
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
        else if stmt["type"] = "ofstream" | stmt["type"] = "ifstream" | stmt["type"] = "fstream" then do
          value = .CppValue~new(stmt["type"], args[1]~toString)
          if stmt["type"] = "ofstream" then self~dummyFiles[args[1]~toString] = ""
        end
        else value = self~construct(stmt["type"], args)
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
            items~append(self~eval(itemNode, scope, thisObject)~copy)
          end
          value = .CppValue~new(stmt["type"], items)
        end
        else if stmt["init"]["node"] = "initlist" then do
          if self~classes~hasIndex(stmt["type"]) then do
            value = self~construct(stmt["type"], .array~new)
            fieldIndex = 1
            decl = self~classes[stmt["type"]]
            fieldNames = .array~new
            do m over decl["members"]
              if m["node"] = "field" then fieldNames~append(m["name"])
            end
            do item over stmt["init"]["items"]
              if item["node"] = "designated" then do
                value~value~fields[item["field"]] = self~eval(item["expr"], scope, thisObject)~copy
                value~value~fields[item["field"]]~initialized = 1
              end
              else do
                value~value~fields[fieldNames[fieldIndex]] = self~eval(item, scope, thisObject)~copy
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
            value = .CppValue~new(stmt["type"], items)
          end
        end
        else if stmt["init"]["node"] = "arraysize" | stmt["init"]["node"] = "arrayinit" then do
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
              elem = self~defaultValue(elemType)
              if wordpos(elemType, "int long double float bool char") > 0 then elem~initialized = 0
              items~append(elem)
            end
          end
          value = .CppValue~new(stmt["type"], items)
        end
        else value = self~convert(self~eval(stmt["init"], scope, thisObject), stmt["type"])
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
      scope~define(stmt["name"], value)
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "structured" then do
      value = self~eval(stmt["init"], scope, thisObject)
      do i = 1 to stmt["names"]~items
        scope~define(stmt["names"][i], value~value[i]~copy)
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
      if range~type = "string" then do
        items = .array~new
        do i = 1 to length(range~value)
          items~append(.CppValue~new("char", substr(range~value, i, 1)))
        end
      end
      do item over items
        child = .CppScope~new(scope)
        child~define(stmt["name"], item)
        signal = self~exec(stmt["body"], child, thisObject)
        if signal["kind"] = "break" then leave
        if signal["kind"] = "return" then return signal
      end
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "throw" then do
      value = .CppValue~new("string", "throw")
      if stmt["expr"] \= .nil then value = self~eval(stmt["expr"], scope, thisObject)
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
      return .CppDir~of("holder", object~value~fields, "key", node["member"])
    end
    when node["node"] = "index" then do
      object = self~eval(node["object"], scope, thisObject)
      indexValue = self~eval(node["index"], scope, thisObject)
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
        if \object~value~hasIndex(key) then object~value[key] = .CppValue~new("int", 0)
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
    otherwise raise syntax 93.900 additional ("not an lvalue:" node["node"])
  end
::method evalFresh
  use strict arg node, scope, thisObject
  self~modifiedNames = .directory~new
  return self~eval(node, scope, thisObject)
::method noteModification
  use strict arg name
  if self~modifiedNames~hasIndex(name) then ,
    raise syntax 93.900 additional ("unsequenced modification of" name "- UB refused")
  self~modifiedNames[name] = 1
::method eval
  expose output input inputPos classes
  numeric digits 30
  use strict arg node, scope, thisObject
  select
    when node["node"] = "literal" then do
      if node["type"] = "int" then return .CppValue~new("int", node["value"] + 0)
      if node["type"] = "double" then return .CppValue~new("double", node["value"] + 0)
      return .CppValue~new(node["type"], node["value"])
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
    when node["node"] = "new" then do
      args = self~evalArgs(node["args"], scope, thisObject)
      self~allocCount += 1
      if self~allocFailAt > 0, self~allocCount = self~allocFailAt then do
        self~pendingThrow = .CppValue~new("bad_alloc", "injected allocation failure" self~allocCount)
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
        if pointer~value["holder"][pointer~value["key"]]~expired then ,
          raise syntax 93.900 additional ("double delete - refused")
        pointer~value["holder"][pointer~value["key"]]~expired = 1
      end
      return .CppValue~new("void", 0)
    end
    when node["node"] = "this" then return .CppValue~new(thisObject~className || "*", .CppDir~of("holder", .CppDir~of("self", .CppValue~new(thisObject~className, thisObject)), "key", "self"))
    when node["node"] = "name" then do
      name = node["name"]
      if name = "cout" | name = "std::cout" then return .CppValue~new("ostream", "cout")
      if name = "cin" | name = "std::cin" then return .CppValue~new("istream", "cin")
      if name = "endl" | name = "std::endl" then return .CppValue~new("string", "0a"x)
      if name = "nullopt" | name = "std::nullopt" then return .CppValue~new("optional<int>", .nil)
      if name = "fixed" | name = "std::fixed" then do
        self~formatFixed = 1
        return .CppValue~new("manipulator", "fixed")
      end
      value = scope~lookup(name)
      if value \= .nil then do
        if self~modifiedNames~hasIndex(name) then ,
          raise syntax 93.900 additional ("unsequenced read of modified" name "- UB refused")
        if value~partial then raise syntax 93.900 additional ("partially initialized read of" name "- UB refused")
        if value~expired then raise syntax 93.900 additional ("expired cell read - UB refused")
        if \value~initialized then raise syntax 93.900 additional ("uninitialized read of" name "- UB refused")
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
        ref = self~lvalue(node, scope, thisObject)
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
        updated = self~convert(.CppValue~new("double", current~value + delta), current~type)
        current~value = updated~value
        updated = current
        ref["holder"][ref["key"]] = updated
        return updated
      end
      operand = self~eval(node["operand"], scope, thisObject)
      select
        when op = "-" then do
          if operand~value = -2147483648 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
          return .CppValue~new(operand~type, -operand~value)
        end
        when op = "+" then return operand
        when op = "!" then return .CppValue~new("bool", \operand~truthy)
        when op = "~" then return .CppValue~new("int", -operand~value - 1)
        otherwise raise syntax 93.900 additional ("bad unary" op)
      end
    end
    when node["node"] = "postfix" then do
      if node["operand"]["node"] = "name" then self~noteModification(node["operand"]["name"])
      ref = self~lvalue(node["operand"], scope, thisObject)
      current = ref["holder"][ref["key"]]
      delta = 1
      if node["op"] = "--" then delta = -1
      old = current~copy
      converted = self~convert(.CppValue~new("double", current~value + delta), current~type)
      current~value = converted~value
      ref["holder"][ref["key"]] = current
      return old
    end
    when node["node"] = "assign" then do
      if node["left"]["node"] = "index" then do
        object = self~eval(node["left"]["object"], scope, thisObject)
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
          numeric digits 30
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
      preModified = 0
      if node["left"]["node"] = "name", self~modifiedNames~hasIndex(node["left"]["name"]) then preModified = 1
      right = self~eval(node["right"], scope, thisObject)
      /* C++17: the assignment is sequenced after the right-hand
         side, so i = i++ + 1 is defined; a modification before
         the right-hand side in the same full expression is not */
      if node["left"]["node"] = "name" then do
        if preModified then ,
          raise syntax 93.900 additional ("unsequenced modification of" node["left"]["name"] "- UB refused")
        self~modifiedNames[node["left"]["name"]] = 1
      end
      if node["op"] \= "=" then do
        current = ref["holder"][ref["key"]]
        binaryOp = left(node["op"], length(node["op"]) - 1)
        fake = .CppDir~of("node", "binary", "op", binaryOp, -
          "left", .CppDir~of("node", "literal", "type", current~type, "value", current~value), -
          "right", .CppDir~of("node", "literal", "type", right~type, "value", right~value))
        right = self~evalBinary(fake, scope, thisObject)
      end
      existing = ref["holder"][ref["key"]]
      if node["op"] = "=", existing~value~isA(.CppObject) then do
        assignMethod = self~findMethod(existing~value~className, "operator=", 1)
        if assignMethod \= .nil then do
          self~invoke(assignMethod, .array~of(right), existing~value)
          existing~initialized = 1
          self~recordWrite(ref["key"], "", existing)
          return existing
        end
      end
      targetType = existing~type
      if node["left"]["node"] = "unary" then do
        pointerValue = self~eval(node["left"]["operand"], scope, thisObject)
        if right(pointerValue~type, 1) = "*" then targetType = left(pointerValue~type, length(pointerValue~type) - 1)
      end
      if node["left"]["node"] = "index" then do
        objectValue = self~eval(node["left"]["object"], scope, thisObject)
        if right(objectValue~type, 1) = "*" then targetType = left(objectValue~type, length(objectValue~type) - 1)
      end
      converted = self~convert(right, targetType)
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
      if self~eval(node["cond"], scope, thisObject)~truthy then return self~eval(node["then"], scope, thisObject)
      return self~eval(node["else"], scope, thisObject)
    end
    when node["node"] = "cast" then do
      return self~convert(self~eval(node["operand"], scope, thisObject), node["type"])
    end
    when node["node"] = "sizeof" then do
      sizes = .CppDir~of("char", 1, "bool", 1, "short", 2, "int", 4, "float", 4, "long", 8, "double", 8, "size_t", 8, "unsigned", 4, "unsigned long", 8, "long long", 8)
      size = 8
      if sizes~hasIndex(node["type"]) then size = sizes[node["type"]]
      if right(node["type"], 1) = "*" then size = 8
      if self~classes~hasIndex(node["type"]) then do
        decl = self~classes[node["type"]]
        offset = 0
        alignment = 1
        do m over decl["members"]
          if m["node"] = "field" then do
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
          end
        end
        remainder = offset // alignment
        if remainder > 0 then offset += alignment - remainder
        size = offset
      end
      return .CppValue~new("size_t", size)
    end
    when node["node"] = "sizeofexpr" then do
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
        numeric digits 30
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
      if right(object~type, 1) = "*" | left(object~type, 11) = "unique_ptr<" | left(object~type, 11) = "shared_ptr<" then ,
        object = object~value["holder"][object~value["key"]]
      if left(object~type, 5) = "pair<" | left(object~type, 6) = "tuple<" then do
        if node["member"] = "first" then return object~value[1]
        if node["member"] = "second" then return object~value[2]
      end
      if object~value~isA(.CppObject) then do
        if object~value~fields~hasIndex(node["member"]) then do
          cell = object~value~fields[node["member"]]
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
      lambda = .CppDir~of("params", node["params"], "body", node["body"], "captures", captures, "type", "lambda")
      return .CppValue~new("lambda", lambda)
    end
    when node["node"] = "call" then return self~evalCall(node, scope, thisObject)
    otherwise raise syntax 93.900 additional ("cannot evaluate" node["node"])
  end
::method evalBinary
  expose output input inputPos
  numeric digits 30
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
  if op = "|" then do
    rightNode = node["right"]
    if rightNode["node"] = "call" then do
      calleeName = ""
      if rightNode["callee"]["node"] = "name" then calleeName = rightNode["callee"]["name"]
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
  if op = ">>" & left~type = "istream" then right = .CppValue~new("void", 0)
  else right = self~eval(node["right"], scope, thisObject)
  if (op = "&" | op = "|" | op = "^") & datatype(left~value, "N") & datatype(right~value, "N") then do
    lv = trunc(left~value); rv = trunc(right~value)
    if lv < 0 then lv += 4294967296
    if rv < 0 then rv += 4294967296
    result = 0; bit = 1
    do 32
      lb = lv // 2; rb = rv // 2
      select
        when op = "&" then outBit = lb & rb
        when op = "|" then outBit = lb | rb
        otherwise outBit = lb \= rb
      end
      if outBit then result += bit
      lv = trunc(lv / 2); rv = trunc(rv / 2); bit = bit * 2
    end
    if result >= 2147483648 then result -= 4294967296
    return .CppValue~new("int", result)
  end
  if (op = "<<" | op = ">>") & left~type \= "ostream" & left~type \= "stringstream" & left~type \= "istream" & left~type \= "ifstream" & left~type \= "ofstream" then do
    if right~value < 0 | right~value >= 32 then raise syntax 93.900 additional ("shift out of range - UB refused")
    if op = "<<" then do
      if left~value < 0 then raise syntax 93.900 additional ("left shift of negative value - UB refused")
      return .CppValue~new(left~type, trunc(left~value * (2 ** right~value)))
    end
    if left~value >= 0 then return .CppValue~new(left~type, trunc(left~value / (2 ** right~value)))
    return .CppValue~new(left~type, -trunc((-left~value + (2 ** right~value) - 1) / (2 ** right~value)))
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
    if right~type = "manipulator" then return left
    if (right~type = "char" | right~type = "unsigned char"), datatype(right~value, "N") then text = d2c(right~value // 256)
    else if left(right~type, 7) = "bitset<" then text = self~bitsetString(right)
    else if self~formatFixed, right~type = "double" then text = format(right~value, , self~formatPrecision)
    else text = right~toString
    if self~formatWidth > length(text) then text = right(text, self~formatWidth)
    self~formatWidth = 0
    output ||= text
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
  /* pointer arithmetic and equality */
  leftPtr = right(left~type, 1) = "*"
  rightPtr = right(right~type, 1) = "*"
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
    return .CppValue~new(left~type, newRef)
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
  if (leftPtr | rightPtr) & (op = "==" | op = "!=") then do
    equal = 0
    if leftPtr & datatype(right~value, "N") & right~value = 0 then equal = left~value = .nil
    else if rightPtr & datatype(left~value, "N") & left~value = 0 then equal = right~value = .nil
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
  if left~value~isA(.CppObject) then do
    m = self~findMethod(left~value~className, "operator" || op, 1)
    if m \= .nil then return self~invoke(m, .array~of(right), left~value)
  end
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
    numeric digits 30
    if (pos("unsigned", left~type) > 0 & pos("long", left~type) > 0) | ,
       (pos("unsigned", right~type) > 0 & pos("long", right~type) > 0) then do
      resultType = "unsigned long"
      lv = lv // 18446744073709551616
      if lv < 0 then lv += 18446744073709551616
      rv = rv // 18446744073709551616
      if rv < 0 then rv += 18446744073709551616
    end
    else if pos("long", left~type) > 0 | pos("long", right~type) > 0 then resultType = "long"
    else if pos("unsigned", left~type) > 0 | pos("unsigned", right~type) > 0 then do
      resultType = "unsigned"
      lv = lv // 4294967296
      if lv < 0 then lv += 4294967296
      rv = rv // 4294967296
      if rv < 0 then rv += 4294967296
    end
    numeric digits 30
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
      if rv = 0 then raise syntax 93.900 additional ("division by zero - UB refused")
      if isDouble then return .CppValue~new("double", lv / rv)
      if lv = -2147483648 & rv = -1 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
      if lv = -9223372036854775808 & rv = -1 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
      return .CppValue~new(resultType, trunc(lv / rv))
    end
    when op = "%" then do
      if rv = 0 then raise syntax 93.900 additional ("modulo by zero - UB refused")
      if lv = -2147483648 & rv = -1 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
      return .CppValue~new("int", lv // rv)
    end
    when op = "==" then return .CppValue~new("bool", lv = rv)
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
    when op = "&" then return .CppValue~new("int", self~bitwise(lv, rv, "and"))
    when op = "|" then return .CppValue~new("int", self~bitwise(lv, rv, "or"))
    when op = "^" then return .CppValue~new("int", self~bitwise(lv, rv, "xor"))
    otherwise raise syntax 93.900 additional ("bad binary op" op)
  end
::method bitwise
  use strict arg a, b, mode
  result = 0
  bit = 1
  do 31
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
        if effectiveArity = arity then return m
        if effectiveArity > arity then do
          usable = 1
          do pi = arity + 1 to m["params"]~items
            if m["params"][pi]["default"] = .nil then usable = 0
          end
          if usable then return m
        end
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
  decl = .CppDir~of("node", "function", "type", "auto", "name", "lambda", "params", lambdaValue~value["params"], "body", lambdaValue~value["body"])
  savedGlobals = self~globals
  self~globals = lambdaScope
  lambdaResult = self~invoke(decl, args, thisObject)
  self~globals = savedGlobals
  return lambdaResult

::method formatPrintf
  /* printf family conversion: %d %i %u %x %X %o %c %s %f %e %g
     %p %% with flags, width, precision and l/ll length. The old
     code wrote the format string itself and converted nothing. */
  use strict arg format, args
  numeric digits 30
  out = ""
  argIndex = 0
  i = 1
  do while i <= length(format)
    c = substr(format, i, 1)
    if c \= "%" then do
      out ||= c
      i += 1
      iterate
    end
    i += 1
    if substr(format, i, 1) = "%" then do
      out ||= "%"
      i += 1
      iterate
    end
    flags = ""
    do while i <= length(format), pos(substr(format, i, 1), "-+ #0") > 0
      flags ||= substr(format, i, 1)
      i += 1
    end
    width = ""
    do while i <= length(format), datatype(substr(format, i, 1), "N")
      width ||= substr(format, i, 1)
      i += 1
    end
    precision = ""
    if substr(format, i, 1) = "." then do
      i += 1
      do while i <= length(format), datatype(substr(format, i, 1), "N")
        precision ||= substr(format, i, 1)
        i += 1
      end
      if precision = "" then precision = 0
    end
    lengthMod = ""
    do while i <= length(format), pos(substr(format, i, 1), "hlzjt") > 0
      lengthMod ||= substr(format, i, 1)
      i += 1
    end
    conv = substr(format, i, 1)
    i += 1
    argIndex += 1
    if argIndex > args~items then ,
      raise syntax 93.900 additional ("printf format needs more arguments than given - refused")
    arg = args[argIndex]
    text = ""
    select
      when conv = "d" | conv = "i" then do
        value = trunc(arg~value)
        if lengthMod = "" then do
          value = value - trunc(value / 4294967296) * 4294967296
          if value >= 2147483648 then value -= 4294967296
          if value < -2147483648 then value += 4294967296
        end
        text = format(value, , 0)
        if value >= 0, pos("+", flags) > 0 then text = "+" || text
        else if value >= 0, pos(" ", flags) > 0 then text = " " || text
      end
      when conv = "u" | conv = "x" | conv = "X" | conv = "o" then do
        value = trunc(arg~value)
        modulus = 4294967296
        if pos("l", lengthMod) > 0 | pos("z", lengthMod) > 0 then modulus = 18446744073709551616
        value = value - trunc(value / modulus) * modulus
        if value < 0 then value += modulus
        if conv = "u" then text = format(value, , 0)
        else do
          base = 16
          if conv = "o" then base = 8
          digitsText = "0123456789abcdef"
          if value = 0 then text = "0"
          else do
            text = ""
            do while value > 0
              text = substr(digitsText, value // base + 1, 1) || text
              value = trunc(value / base)
            end
          end
          if conv = "X" then text = translate(text)
          if pos("#", flags) > 0, conv \= "o" then text = "0x" || text
          if pos("#", flags) > 0, conv = "o", left(text, 1) \= "0" then text = "0" || text
        end
      end
      when conv = "c" then do
        if datatype(arg~value, "N") then text = d2c(arg~value // 256)
        else text = left(arg~value, 1)
      end
      when conv = "s" then do
        if arg~value~isA(.Directory), arg~value~hasIndex("holder") then do
          text = ""
          holder = arg~value["holder"]
          if holder~isA(.Array) then do
            do cell over holder
              if cell~value = 0 then leave
              if datatype(cell~value, "N") then text ||= d2c(cell~value // 256)
              else text ||= cell~value
            end
          end
        end
        else text = arg~toString
        if precision \= "", length(text) > precision then text = left(text, precision)
      end
      when conv = "f" | conv = "F" | conv = "e" | conv = "E" | conv = "g" | conv = "G" then do
        prec = 6
        if precision \= "" then prec = precision
        if conv = "f" | conv = "F" then text = format(arg~value, , prec)
        else if conv = "e" | conv = "E" then do
          if arg~value = 0 then text = format(0, , prec) || "e+00"
          else do
            exponent = trunc(log10(abs(arg~value)))
            if abs(arg~value) < 1 then exponent -= 1
            mantissa = arg~value / (10 ** exponent)
            sign = "+"
            if exponent < 0 then sign = "-"
            text = format(mantissa, , prec) || "e" || sign || right(abs(exponent), 2, "0")
          end
          if conv = "E" then text = translate(text, "E", "e")
        end
        else do
          text = format(arg~value, , prec)
          if pos(".", text) > 0 then text = strip(text, "T", "0")
          if right(text, 1) = "." then text = left(text, length(text) - 1)
        end
        if arg~value >= 0, pos("+", flags) > 0 then text = "+" || text
      end
      when conv = "p" then text = "pointer"
      otherwise raise syntax 93.900 additional ("printf conversion %" || conv "not supported - refused")
    end
    if precision \= "", wordpos(conv, "d i u x X o") > 0 then do
      signPart = ""
      if left(text, 1) = "-" | left(text, 1) = "+" | left(text, 1) = " " then do
        signPart = left(text, 1)
        text = substr(text, 2)
      end
      if length(text) < precision then text = right(text, precision, "0")
      text = signPart || text
    end
    if width \= "", length(text) < width then do
      if pos("-", flags) > 0 then text = left(text, width)
      else if pos("0", flags) > 0, wordpos(conv, "d i u x X o f F e E g G") > 0 then do
        signPart = ""
        if left(text, 1) = "-" | left(text, 1) = "+" | left(text, 1) = " " then do
          signPart = left(text, 1)
          text = substr(text, 2)
        end
        text = signPart || right(text, width - length(signPart), "0")
      end
      else text = right(text, width)
    end
    out ||= text
  end
  return out
::method evalCall
  expose classes
  use strict arg node, scope, thisObject
  callee = node["callee"]
  args = self~evalArgs(node["args"], scope, thisObject)
  if callee["node"] = "member" then do
    object = self~eval(callee["object"], scope, thisObject)
    staticType = object~type
    if right(object~type, 1) = "*" then do
      staticType = left(object~type, length(object~type) - 1)
      object = object~value["holder"][object~value["key"]]
    end
    member = callee["member"]
    if object~value~isA(.CppObject), object~value~fields~hasIndex(member) then do
      fieldValue = object~value~fields[member]
      if fieldValue~type = "functionptr" then return self~callFunction(fieldValue~value, args, thisObject)
      if args~items = 0 then return fieldValue
    end
    if object~type = "string" | object~type = "string_view" then do
      select
        when member = "length" | member = "size" then return .CppValue~new("size_t", length(object~value))
        when member = "empty" then return .CppValue~new("bool", object~value = "")
        when member = "substr" then do
          start = args[1]~value + 1
          if args~items > 1 then return .CppValue~new("string", substr(object~value, start, args[2]~value))
          return .CppValue~new("string", substr(object~value, start))
        end
        when member = "find" then return .CppValue~new("size_t", pos(args[1]~toString, object~value) - 1)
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
      raise syntax 93.900 additional ("bitset has no method" member)
    end
    if left(object~type, 7) = "future<" then do
      if member = "get" then return object~value
      raise syntax 93.900 additional ("future has no method" member)
    end
    if left(object~type, 11) = "unique_ptr<" | left(object~type, 11) = "shared_ptr<" then do
      select
        when member = "get" then return object
        when member = "reset" then do
          ref = self~lvalue(node["callee"]["object"], scope, thisObject)
          cell = ref["holder"][ref["key"]]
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
        callable = object~value
        if callable~type = "lambda" then do
          lambdaScope = .CppScope~new(self~globals)
          do capName over callable~value["captures"]
            lambdaScope~define(capName, callable~value["captures"][capName])
          end
          self~threadCount += 1
          decl = .CppDir~of("node", "function", "type", "void", "name", "thread:" || self~threadCount, "params", callable~value["params"], "body", callable~value["body"])
          savedGlobals = self~globals
          self~globals = lambdaScope
          self~invoke(decl, args, thisObject)
          self~globals = savedGlobals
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
        when member = "count" then return .CppValue~new("size_t", object~value~hasIndex(args[1]~toString))
        when member = "erase" then do
          object~value~remove(args[1]~toString)
          return .CppValue~new("size_t", 1)
        end
        otherwise raise syntax 93.900 additional ("map has no method" member)
      end
    end
    if left(object~type, 4) = "set<" then do
      select
        when member = "insert" then do
          object~value[args[1]~toString] = args[1]
          return .CppValue~new("void", 0)
        end
        when member = "size" then return .CppValue~new("size_t", object~value~items)
        when member = "count" then return .CppValue~new("size_t", object~value~hasIndex(args[1]~toString))
        otherwise raise syntax 93.900 additional ("set has no method" member)
      end
    end
    if left(object~type, 7) = "vector<" | left(object~type, 15) = "inplace_vector<" | left(object~type, 5) = "hive<" | left(object~type, 5) = "simd<" | left(object~type, 6) = "deque<" | left(object~type, 5) = "span<" | left(object~type, 6) = "array<" then do
      select
        when member = "push_back" then do
          if left(object~type, 15) = "inplace_vector<" then do
            parse value object~type with "inplace_vector<" . "," capacityText ">"
            if object~value~items >= capacityText then ,
              raise syntax 93.900 additional ("inplace_vector capacity exceeded - refused")
          end
          /* reallocation: outstanding references/pointers into the
             vector dangle - expire old cells, replace with copies */
          do i = 1 to object~value~items
            oldCell = object~value[i]
            object~value[i] = oldCell~copy
            oldCell~expired = 1
          end
          object~value~append(args[1]~copy)
          return .CppValue~new("void", 0)
        end
        when member = "size" then return .CppValue~new("size_t", object~value~items)
        when member = "insert" then do
          object~value~append(args[1]~copy)
          return .CppValue~new("void", 0)
        end
        when member = "data" then return .CppValue~new("int*", .CppDir~of("holder", object~value, "key", 1, "baseType", "int"))
        when member = "empty" then return .CppValue~new("bool", object~value~items = 0)
        when member = "at" then do
          index = args[1]~value
          if index < 0 | index >= object~value~items then raise syntax 93.900 additional ("vector::at out of range")
          return object~value[index + 1]
        end
        when member = "begin" | member = "end" then return object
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
          object~value~delete(object~value~items)
          return .CppValue~new("void", 0)
        end
        when member = "pop_back" then do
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
    if object~value~isA(.CppObject) then do
      /* non-virtual: the static type decides; virtual: the
         dynamic type decides */
      m = .nil
      if classes~hasIndex(staticType) then do
        staticMethod = self~findMethod(staticType, member, args~items)
        if staticMethod \= .nil, \(staticMethod~hasIndex("virtual") & staticMethod["virtual"]) then m = staticMethod
      end
      if m = .nil then m = self~findMethod(object~value~className, member, args~items)
      if m \= .nil then return self~invoke(m, args, object~value)
      raise syntax 93.900 additional ("no method" member "in" object~type)
    end
  end
  if callee["node"] = "index" | callee["node"] = "call" | callee["node"] = "unary" then do
    calleeValue = self~eval(callee, scope, thisObject)
    if calleeValue~type = "functionptr" then return self~callFunction(calleeValue~value, args, thisObject)
    if calleeValue~type = "lambda" then return self~callLambda(calleeValue, args, thisObject)
  end
  if callee["node"] = "name" then do
    name = callee["name"]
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
    if maybeLambda \= .nil, left(maybeLambda~type, 9) = "function<" then maybeLambda = maybeLambda~value
    if maybeLambda \= .nil, maybeLambda~type = "lambda" then do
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
    if classes~hasIndex(name) then return self~construct(name, args)
    if wordpos(name, "int double float bool char string long std::string") > 0 then do
      if name = "std::string" then name = "string"
      if args~items = 0 then return self~defaultValue(name)
      return self~convert(args[1], name)
    end
    select
      when name = "min" | name = "std::min" then do
        if args[1]~value <= args[2]~value then return args[1]
        return args[2]
      end
      when name = "max" | name = "std::max" then do
        if args[1]~value >= args[2]~value then return args[1]
        return args[2]
      end
      when name = "sqrt" | name = "std::sqrt" then return .CppValue~new("double", args[1]~value ** 0.5)
      when name = "pow" | name = "std::pow" then return .CppValue~new("double", args[1]~value ** args[2]~value)
      when name = "to_string" | name = "std::to_string" then return .CppValue~new("string", args[1]~toString)
      when name = "stoi" | name = "std::stoi" then return .CppValue~new("int", trunc(args[1]~value + 0))
      when name = "printf" | name = "sprintf" | name = "fprintf" | name = "snprintf" then do
        formatIndex = 1
        if name = "sprintf" | name = "fprintf" then formatIndex = 2
        if name = "snprintf" then formatIndex = 3
        format = args[formatIndex]
        if format~tainted then raise syntax 93.900 additional ("tainted format string - format-string attack refused")
        if pos("%n", format~toString) > 0 then raise syntax 93.900 additional ("%n write primitive - format-string attack refused")
        restArgs = .array~new
        do ai = formatIndex + 1 to args~items
          restArgs~append(args[ai])
        end
        text = self~formatPrintf(format~toString, restArgs)
        if name = "sprintf" | name = "snprintf" then do
          dest = args[1]
          if dest~type = "string" then dest~value = text
          else if right(dest~type, 2) = "[]", dest~value~isA(.Array) then do
            if length(text) + 1 > dest~value~items then ,
              raise syntax 93.900 additional ("sprintf would overflow destination buffer - refused")
            do ci = 1 to length(text)
              dest~value[ci]~value = c2d(substr(text, ci, 1))
              dest~value[ci]~initialized = 1
            end
            dest~value[length(text) + 1]~value = 0
            dest~value[length(text) + 1]~initialized = 1
          end
          self~recordWrite(name, "", .CppValue~new("string", text))
        end
        else self~output ||= text
        return .CppValue~new("int", length(text))
      end
      when wordpos(name, "runtime_error bad_alloc logic_error out_of_range std::runtime_error std::bad_alloc std::logic_error std::out_of_range") > 0 then do
        excType = name
        if left(excType, 5) = "std::" then excType = substr(excType, 6)
        message = ""
        if args~items > 0 then message = args[1]~toString
        return .CppValue~new(excType, message)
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
        if self~allocFailAt > 0, self~allocCount = self~allocFailAt then ,
          return .CppValue~new("void*", .nil)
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
        self~allocCount += 1
        if self~allocFailAt > 0, self~allocCount = self~allocFailAt then ,
          return .CppValue~new("void*", .nil)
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
        self~allocCount += 1
        if self~allocFailAt > 0, self~allocCount = self~allocFailAt then ,
          return .CppValue~new("void*", .nil)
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
        locObject = .CppObject~new("source_location", "mdspan", "extents", "inplace_vector", "flat_map", "flat_set", "hive", "simd")
        locLine = 1
        if node["callee"]~hasIndex("line") then locLine = node["callee"]["line"]
        locObject~fields["line"] = .CppValue~new("int", locLine)
        fnName = "main"
        if self~methodStack~items > 0 then fnName = self~methodStack[self~methodStack~items]
        locObject~fields["function_name"] = .CppValue~new("string", fnName)
        locObject~fields["file_name"] = .CppValue~new("string", "main.cpp")
        return .CppValue~new("source_location", "mdspan", "extents", "inplace_vector", "flat_map", "flat_set", "hive", "simd", locObject)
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
          parse var text before "{}" after
          text = before || args[ai]~toString || after
        end
        return .CppValue~new("string", text)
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
        items = args[1]~value
        do i = 1 to items~items
          do j = i + 1 to items~items
            swapNeeded = items[j]~value < items[i]~value
            if args~items >= 3, args[3]~type = "lambda" then do
              cmp = self~callLambda(args[3], .array~of(items[j], items[i]), thisObject)
              swapNeeded = cmp~truthy
            end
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
        do elem over args[1]~value
          mapped = self~callLambda(args[4], .array~of(elem), thisObject)
          args[3]~value~append(mapped~copy)
        end
        return args[3]
      end
      when name = "find_if" | name = "std::find_if" then do
        do elem over args[1]~value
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
        do elem over args[1]~value
          total += elem~value
        end
        return .CppValue~new("int", total)
      end
      when name = "count" | name = "std::count" then do
        found = 0
        do elem over args[1]~value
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
          if self~classes~hasIndex(targetType) then do
            object = self~construct(targetType, args)
            return .CppValue~new("unique_ptr<" || targetType || ">", .CppDir~of("holder", .array~of(object), "key", 1))
          end
          cell = self~defaultValue(targetType)
          if args~items > 0 then cell = self~convert(args[1], targetType)
          return .CppValue~new("unique_ptr<" || targetType || ">", .CppDir~of("holder", .array~of(cell), "key", 1))
        end
        raise syntax 93.900 additional ("make_unique needs template argument")
      end
      otherwise nop
    end
    if thisObject \= .nil then do
      m = self~findMethod(thisObject~className, name, args~items)
      if m \= .nil then return self~invoke(m, args, thisObject)
    end
    return self~callFunction(name, args, thisObject)
  end
  raise syntax 93.900 additional ("cannot call" callee["node"])
