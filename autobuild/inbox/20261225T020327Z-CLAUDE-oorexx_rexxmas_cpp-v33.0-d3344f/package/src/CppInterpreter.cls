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
   Claude (Fable 5.2), holding lane rexxmas-c-cpp for Muse.
   v33.0, 25 Dec 2026 (one rule each for how a value becomes an object, for
   order and equality, for floating point, for what a name means, for the
   arguments of a template, for a closure's this; common algorithms):
   Claude (Opus 5.6), holding the same lane for Muse. */

::class CppDir public
::constant module_version "33.0"
::constant module_lastChanged "2026-12-25"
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
::constant module_version "33.0"
::constant module_lastChanged "2026-12-25"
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
::attribute keyCells                        /* of a map whose keys are not one word: the keys themselves */
::attribute capacity                        /* of a vector: how many fit before it moves */
::attribute isLiteral                       /* "text" as written: a const char*, not a std::string */
::attribute category                        /* 0 has a name; 1 a fresh value, may be taken as it is; 2 std::move(x) */
::attribute temporary                       /* on the engine's list of temporaries: ends with the full expression */
::attribute source                          /* of std::move(x): the cell of x */
::method init
  expose type value initialized expired tainted lastWriter isStatic partial dangling isConst failed isLiteral capacity category temporary source keyCells
  failed = 0
  category = 0
  temporary = 0
  source = .nil
  keyCells = .nil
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
  c~keyCells = self~keyCells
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
    return cppGeneral(value, 6)
  end
  if datatype(value, "N") then return format(value, , 0)
  if value~isA(.Directory), value~hasIndex("holder") then do
    target = value["holder"][value["key"]]
    if target = .nil then return "null"
    if target~isA(.CppValue) then if target~value~isA(.CppObject) then return "&" || target~value~className"@"target~value~identityHash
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

::class CppCharCell public subclass CppValue    /* one character of a string: read and written in the string itself */
::method init
  expose owner at
  use strict arg owner, at
  self~init:super("char", 0)
::method value
  expose owner at
  text = owner~value
  if at > length(text) then raise syntax 93.900 additional ("a character that the string no longer has - UB refused")
  code = c2d(substr(text, at, 1)); if code > 127 then code -= 256
  return code
::method "value="
  expose owner at
  use strict arg given
  if at > length(owner~value) then raise syntax 93.900 additional ("a character that the string no longer has - UB refused")
  if datatype(given, "N") then given = d2c((given // 256 + 256) // 256, 1)
  owner~value = overlay(given, owner~value, at)
::method copy
  return .CppValue~new("char", self~value)
::method toString
  return d2c((self~value + 256) // 256, 1)
::method truthy
  return self~value \= 0

::class CppObject public
::constant module_version "33.0"
::constant module_lastChanged "2026-12-25"
::attribute className
::attribute fields
::attribute typeBindings                    /* of an object of a class template: T is int */
::attribute ended                           /* its destructor is done: every later use is refused */
::attribute built                           /* while its constructor runs: the base, then each member that is ready */
::method init
  expose className fields typeBindings built ended
  use strict arg className
  ended = 0
  built = .array~new
  fields = .directory~new
  typeBindings = .nil
  return self

::class CppLexer public
::constant module_version "33.0"
::constant module_lastChanged "2026-12-25"
::method tokenize class
  numeric digits 40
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
        hexSuffix = ""
        do while i <= n & pos(substr(source, i, 1), "uUlL") > 0
          hexSuffix ||= upper(substr(source, i, 1))
          i += 1
        end
        value = 0
        do hi = 1 to length(hexText)
          value = value * 16 + pos(upper(substr(hexText, hi, 1)), "0123456789ABCDEF") - 1
        end
        select
          when value > 9223372036854775807 | (pos("U", hexSuffix) > 0 & pos("L", hexSuffix) > 0) then hexType = "unsigned long"
          when pos("L", hexSuffix) > 0 then hexType = "long"
          when value > 4294967295 then do; hexType = "long"; if pos("U", hexSuffix) > 0 then hexType = "unsigned long"; end
          when value > 2147483647 | pos("U", hexSuffix) > 0 then hexType = "unsigned"
          otherwise hexType = "int"
        end
        tokens~append(.CppDir~of("kind", "int", "text", value, "line", line, "litType", hexType))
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
      if i <= n & substr(source, i, 1) = "." & \datatype(substr(source, i + 1, 1), "W") & (pos(substr(source, i + 1, 1), "._") = 0 & \datatype(substr(source, i + 1, 1), "M") | (pos(lower(substr(source, i + 1, 1)), "f") = 1 & \datatype(substr(source, i + 2, 1), "M"))) then do
        isDouble = 1; i += 1                                                      /* 1. and 1.f */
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
      if isDouble, pos("L", upper(substr(source, suffixStart, i - suffixStart))) > 0 then raise syntax 93.900 additional ("long double - not supported yet")
      suffix = upper(substr(source, suffixStart, i - suffixStart))
      litType = "int"
      if pos("U", suffix) > 0 & pos("L", suffix) > 0 then litType = "unsigned long"
      else if pos("U", suffix) > 0 then litType = "unsigned"
      else if pos("L", suffix) > 0 then litType = "long"
      if \isDouble, datatype(text, "W") then do
        if litType = "int", text > 2147483647 then litType = "long"
        if litType = "unsigned", text > 4294967295 then litType = "unsigned long"
      end
      if isDouble then do
        litType = "double"; bits = 53
        if pos("F", suffix) > 0 then do; litType = "float"; bits = 24; end
        text = cppNearest(text, bits)
      end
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
          parse value cppEscape(source, i) with code i
          text ||= d2c(code)
        end
        else text ||= ch
        i += 1
      end
      i += 1
      if tokens~items > 0, tokens[tokens~items]["kind"] = "string" then tokens[tokens~items]["text"] ||= text       /* "a" "b" */
      else tokens~append(.CppDir~of("kind", "string", "text", text, "line", line))
      iterate
    end
    if c = "'" then do
      i += 1
      text = ""
      do while i <= n & substr(source, i, 1) \= "'"
        ch = substr(source, i, 1)
        if ch = "\" then do
          i += 1
          parse value cppEscape(source, i) with code i
          text ||= d2c(code)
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
::constant module_version "33.0"
::constant module_lastChanged "2026-12-25"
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
  self~knownTypes["int8_t"] = 1; self~typeAliases["int8_t"] = "signed char"
  self~knownTypes["uint8_t"] = 1; self~typeAliases["uint8_t"] = "unsigned char"
  self~knownTypes["int16_t"] = 1; self~typeAliases["int16_t"] = "short"
  self~knownTypes["uint16_t"] = 1; self~typeAliases["uint16_t"] = "unsigned short"
  self~knownTypes["int32_t"] = 1; self~typeAliases["int32_t"] = "int"
  self~knownTypes["uint32_t"] = 1; self~typeAliases["uint32_t"] = "unsigned"
  self~knownTypes["int64_t"] = 1; self~typeAliases["int64_t"] = "long"
  self~knownTypes["uint64_t"] = 1; self~typeAliases["uint64_t"] = "unsigned long"
  self~knownTypes["ptrdiff_t"] = 1; self~typeAliases["ptrdiff_t"] = "long"
  self~knownTypes["intptr_t"] = 1; self~typeAliases["intptr_t"] = "long"
  self~knownTypes["uintptr_t"] = 1; self~typeAliases["uintptr_t"] = "unsigned long"
  use arg tokens, macros
  if macros = .nil then macros = .directory~new
  pos = 1
  return self
::method peek
  expose tokens pos
  return tokens[pos]
::method next
  expose tokens pos endReads
  if \endReads~datatype("W") then endReads = 0
  t = tokens[pos]
  if pos < tokens~items then pos += 1
  else do
    endReads += 1
    if endReads > 40 then raise syntax 93.900 additional ("C++ parse error line" t["line"]": the file ends too early")
  end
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
  do while self~atOp("*") | self~atOp("&") | self~atOp("&&") | self~atId("const") | self~atOp("[")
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
  do while self~atId("const") | self~atId("static") | self~atId("virtual") | self~atId("inline") | self~atId("constexpr") | self~atId("signed") | self~atId("mutable") | self~atId("typename")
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
  if self~atOp("::"), self~tokens[self~pos + 1]["kind"] = "id" then do      /* Outer::Inner */
    qualified = base || "::" || self~tokens[self~pos + 1]["text"]
    if self~typeAliases~hasIndex(qualified) then do; self~next; self~next; base = qualified; type = base; end
  end
  if self~typeAliases~hasIndex(base) then type = self~typeAliases[base]
  if self~atOp("<") then do
    self~next
    if self~atOp(">") | self~atOp(">>") then do                     /* std::greater<> */
      if self~atOp(">>") then self~peek["text"] = ">"
      else self~next
      return type || "<>" || self~typeSuffix
    end
    if base = "function" then do
      depth = 1
      inner = ""
      do while depth > 0
        token = self~next
        if token["text"] = "<" then depth += 1
        if token["text"] = ">>" then do                      /* two closings in one token */
          if depth = 1 then do; token["text"] = ">"; self~pos -= 1; depth = 0; end
          else do; depth -= 2; if depth = 0 then inner ||= ">"; end
        end
        if token["text"] = ">", depth > 0 then depth -= 1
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
    if self~atOp("::"), wordpos(self~tokens[self~pos + 1]["text"], "iterator const_iterator reverse_iterator size_type value_type") > 0 then do
      self~next; inside = self~next["text"]
      if base = "list" then self~fail("std::list::" || inside "- not supported yet")
      if inside = "size_type" then type = "size_t"
      else if inside = "value_type" then type = inner
      else type = "iterator"
    end
  end
  do while self~atOp("*") | self~atOp("&") | self~atOp("&&") | self~atOp("const") | self~atOp("[")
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
::method variableAhead                     /* T a(1); not the function T a(int); */
  if \self~atOp("(") then return 1
  first = self~tokens[self~pos + 1]
  if first["text"] = ")" then return 0
  if first["kind"] \= "id" then return 1
  save = self~pos; self~next; ofType = self~isTypeStart | self~atId("std") & \self~callAhead; self~pos = save
  return \ofType
::method callAhead                         /* std::string("x") is a value */
  do ti = self~pos to self~tokens~items
    if self~tokens[ti]["kind"] = "id" | self~tokens[ti]["text"] = "::" then iterate
    return self~tokens[ti]["text"] = "(" | self~tokens[ti]["text"] = "{"
  end
  return 0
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
    defaults = .directory~new
    params = self~parseTemplateParams(defaults)
    inner = self~parseDeclaration
    inner["templateParams"] = params; inner["templateDefaults"] = defaults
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
      if self~atOp("{") | self~atOp(":") | self~atOp(";") | self~atOp("<") | self~atId("final") then do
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
    scoped = self~atId("class") | self~atId("struct"); if scoped then self~next
    if self~atOp("{") | self~atOp(":") then name = "int"
    else do; name = self~expectId; self~knownTypes[name] = 1; end
    under = "int"; if self~atOp(":") then do; self~next; under = self~parseType; end
    if self~atOp(";") then do; self~next; return .CppDir~of("node", "empty"); end
    self~expectOp("{")
    values = self~parseEnumerators
    self~expectOp("}")
    if self~peek["kind"] = "id" then do                /* read on as:  Kind kind; */
      self~pos -= 1
      self~tokens[self~pos] = .CppDir~of("kind", "id", "text", name, "line", self~peek["line"])
    end
    else self~expectOp(";")
    return .CppDir~of("node", "enum", "name", name, "values", values, "scoped", scoped, "under", under)
  end
  if self~peek["kind"] = "id", self~knownTypes~hasIndex(self~peek["text"]), self~tokens[self~pos + 1]["text"] = "::" then do
    third = self~tokens[self~pos + 2]["text"]
    if third = self~peek["text"] | third = "~" then do
      outer = self~next["text"]; self~next
      if third = "~" then self~next
      self~next
      return self~parseOutside(outer, third)
    end
  end
  declStart = self~pos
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
    if memberName = "operator" then do
      memberName ||= self~next["text"]
      if right(memberName, 1) = "[" then do; self~expectOp("]"); memberName ||= "]"; end
      if right(memberName, 1) = "(" then do; self~expectOp(")"); memberName ||= ")"; end
    end
    if self~atOp("(") then do
      params = self~parseParams
      isConstMember = 0
      do while self~atId("const") | self~atId("noexcept"); if self~atId("const") then isConstMember = 1; self~next; end
      return .CppDir~of("node", "outside", "class", name, "member", .CppDir~of("node", "method", "type", type, "name", memberName, "params", params, "body", self~parseBlock, "virtual", 0, "const", isConstMember))
    end
    init = .nil
    if self~atOp("=") then do
      self~next
      init = self~parseAssign
    end
    self~expectOp(";")
    return .CppDir~of("node", "staticmember", "class", name, "member", memberName, "type", type, "init", init)
  end
  if name \= "", pos("operator", name) = 0, self~variableAhead then do
    self~pos = declStart
    return .CppDir~of("node", "lasting", "stmt", self~parseSimpleStatement(1))
  end
  if self~atOp("(") then do
    params = self~parseParams
    if self~atId("noexcept") then self~next
    if self~atOp("->") then do; self~next; type = self~parseReturnType; end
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
::method parseOutside                      /* the rest of A::A(..) or A::~A() */
  use strict arg outer, third
  params = self~parseParams
  if self~atId("noexcept") then self~next
  if third = "~" then return .CppDir~of("node", "outside", "class", outer, "member", .CppDir~of("node", "dtor", "name", outer, "params", params, "body", self~parseBlock))
  initList = .array~new
  if self~atOp(":") then do
    self~next
    do while \self~atOp("{")
      fieldName = self~expectId
      do while self~atOp("::"); self~next; fieldName ||= "::" || self~expectId; end
      closing = ")"; if self~atOp("{") then closing = "}"
      self~next
      fieldExpr = .nil
      if \self~atOp(closing) then fieldExpr = self~parseExpression
      self~expectOp(closing)
      initList~append(.CppDir~of("field", fieldName, "expr", fieldExpr))
      if self~atOp(",") then self~next
    end
  end
  return .CppDir~of("node", "outside", "class", outer, "member", .CppDir~of("node", "ctor", "name", outer, "params", params, "body", self~parseBlock, "initList", initList, "noexcept", 0, "defaulted", 0))
::method parseClass
  kind = self~next["text"]
  name = self~expectId
  if self~atId("final") then self~next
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
  if self~atOp(";") then do; self~next; return .CppDir~of("node", "empty"); end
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
      if self~atOp(",") then self~fail("more than one base class - not supported yet")
      if self~atOp("<") then do; do while \self~atOp(">") & self~peek["kind"] \= "eof"; self~next; end; end
      self~next
    end
  end
  self~expectOp("{")
  members = .array~new; memberTemplate = .nil; templateAt = 0
  do while \self~atOp("}")
    if memberTemplate \= .nil, members~items >= templateAt then do
      members[templateAt]["templateParams"] = memberTemplate; members[templateAt]["templateDefaults"] = memberDefaults; memberTemplate = .nil
      if members[templateAt]["node"] = "friend" then members[templateAt]["decl"]["templateParams"] = members[templateAt]["templateParams"]
    end
    if self~atId("template") then do
      self~next; memberDefaults = .directory~new; memberTemplate = self~parseTemplateParams(memberDefaults); templateAt = members~items + 1
    end
    if self~atOp(";") then do; self~next; iterate; end
    if self~atId("struct") | self~atId("class") | self~atId("union") | self~atId("enum") then do          /* a type inside a type */
      saveNested = self~pos
      nestedKind = self~next["text"]
      if nestedKind = "enum", self~atId("class") | self~atId("struct") then self~next
      if self~peek["kind"] = "id" | (nestedKind = "enum" & (self~atOp("{") | self~atOp(":"))) then do
        if self~peek["kind"] = "id" then nestedName = self~next["text"]; else nestedName = "int"
        if self~atOp("{") | self~atOp(":") then do
          self~pos = saveNested
          nestedDecl = self~parseDeclaration
          if nestedName \= "int" then self~typeAliases[name || "::" || nestedName] = nestedName
          members~append(.CppDir~of("node", "nested", "decl", nestedDecl, "name", nestedName))
          iterate
        end
      end
      self~pos = saveNested
    end
    if self~atId("public") | self~atId("private") | self~atId("protected") then do
      self~next
      self~expectOp(":")
      iterate
    end
    do while self~atId("explicit") | self~atId("constexpr") & (self~tokens[self~pos + 1]["text"] = name | self~tokens[self~pos + 1]["text"] = "explicit"); self~next; end
    if self~atId(name) then do
      save = self~pos
      self~next
      if \self~atOp("(") then self~pos = save
      else do
      params = self~parseParams
      initList = .array~new
      ctorNoexcept = 0; ctorDefaulted = 0
      if self~atId("noexcept") then do; self~next; ctorNoexcept = 1; end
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
      if self~atOp(";") then do                                 /* its body stands outside the class */
        self~next
        members~append(.CppDir~of("node", "declared", "name", name, "params", params, "virtual", 0, "static", 0))
        iterate
      end
      if self~atOp("=") then do
        self~next; ctorHow = self~next["text"]; self~expectOp(";")
        if ctorHow = "delete" then do; members~append(.CppDir~of("node", "deletedctor", "params", params)); iterate; end
        ctorDefaulted = 1
        body = .CppDir~of("node", "block", "stmts", .array~new)
      end
      else body = self~parseBlock
      members~append(.CppDir~of("node", "ctor", "name", name, "params", params, "body", body, "initList", initList, "noexcept", ctorNoexcept, "defaulted", ctorDefaulted))
      iterate
      end
    end
    if self~atId("virtual") then do
      saveVirtual = self~pos
      self~next
      if \self~atOp("~") then self~pos = saveVirtual
    end
    if self~atOp("~") then do
      virtualEnd = self~tokens[self~pos - 1]["text"] = "virtual"
      self~next
      self~expectId
      params = self~parseParams
      do while self~atId("override") | self~atId("final") | self~atId("noexcept"); self~next; end
      body = .CppDir~of("node", "block", "stmts", .array~new)
      if self~atOp("=") then do
        self~next; self~next
        self~expectOp(";")
      end
      else if self~atOp(";") then do
        self~next
        members~append(.CppDir~of("node", "declared", "name", "~" || name, "params", params, "virtual", 1, "static", 0))
        iterate
      end
      else body = self~parseBlock
      members~append(.CppDir~of("node", "dtor", "name", name, "params", params, "body", body, "virtual", virtualEnd))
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
      self~next
      hasBody = 0
      do ahead = self~pos to self~tokens~items
        if self~tokens[ahead]["kind"] \= "op" then iterate
        if self~tokens[ahead]["text"] = "{" then do; hasBody = 1; leave; end
        if self~tokens[ahead]["text"] = ";" then leave
      end
      if hasBody then do
        members~append(.CppDir~of("node", "friend", "decl", self~parseDeclaration))
        iterate
      end
      do while \self~atOp(";")
        self~next
      end
      self~expectOp(";")
      iterate
    end
    if self~atId("operator") then do                            /* operator bool() const */
      self~next
      convertsTo = self~parseType
      params = self~parseParams
      do while self~atId("const") | self~atId("noexcept"); self~next; end
      body = self~parseBlock
      members~append(.CppDir~of("node", "method", "type", convertsTo, "name", "operator" convertsTo, "params", params, "body", body, "virtual", 0))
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
      isConstMember = 0
      do while self~atId("const") | self~atId("override") | self~atId("final") | self~atId("noexcept") | self~atOp("&") | self~atOp("&&")
        if self~atId("const") then isConstMember = 1
        self~next
      end
      if self~atOp("->") then do; self~next; type = self~parseReturnType; end
      if self~atOp(";") then do
        self~next
        members~append(.CppDir~of("node", "declared", "name", memberName, "params", params, "virtual", isVirtualMember, "static", isStaticMember, "const", isConstMember))
        iterate
      end
      if self~atOp("=") then do
        self~next
        methodHow = self~next["text"]
        self~expectOp(";")
        if methodHow = 0 then members~append(.CppDir~of("node", "declared", "name", memberName, "params", params, "virtual", 1, "static", 0, "pure", 1))
        iterate
      end
      body = self~parseBlock
      members~append(.CppDir~of("node", "method", "type", type, "name", memberName, "params", params, "body", body, "virtual", isVirtualMember, "const", isConstMember))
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
        init = .nil
        if self~atOp("=") then do; self~next; init = self~parseAssign; end
        else if self~atOp("{") then init = self~parsePrimary
        members~append(.CppDir~of("node", "field", "type", fieldType, "name", memberName, "init", init, "static", isStaticMember, "arraySize", arraySize, "arraySize2", arraySize2))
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
          init = self~parseAssign
        end
        else if self~atOp("{") then do
          init = self~parsePrimary
          init["braced"] = 1
        end
        members~append(.CppDir~of("node", "field", "type", fieldType, "name", memberName, "init", init, "static", isStaticMember, "bits", bits))
      end
      do while self~atOp(",")
        self~next
        extraType = strip(type, "T", "*")                          /* int *p, q[2], n = 3; */
        do while self~atOp("*"); self~next; extraType ||= "*"; end
        extraName = self~expectId
        extraInit = .nil; extraBits = 0
        if self~atOp("[") then do
          self~next; extraSize = self~parseExpression; self~expectOp("]")
          if self~atOp("[") then self~fail("a second dimension in a list of members - not supported yet")
          members~append(.CppDir~of("node", "field", "type", extraType || "[]", "name", extraName, "init", .nil, "static", isStaticMember, "arraySize", extraSize, "arraySize2", .nil))
          iterate
        end
        if self~atOp(":") then do; self~next; bitNode = self~parsePrimary; if datatype(bitNode["value"], "W") then extraBits = bitNode["value"]; end
        if self~atOp("=") then do; self~next; extraInit = self~parseAssign; end
        else if self~atOp("{") then do; extraInit = self~parsePrimary; extraInit["braced"] = 1; end
        members~append(.CppDir~of("node", "field", "type", extraType, "name", extraName, "init", extraInit, "static", isStaticMember, "bits", extraBits))
      end
      self~expectOp(";")
    end
  end
  self~expectOp("}")
  if \self~atOp(";") then self~fail("variables declared with their class - not supported yet, got" self~peek["text"])
  self~expectOp(";")
  if memberTemplate \= .nil, members~items >= templateAt then do; members[templateAt]["templateParams"] = memberTemplate; members[templateAt]["templateDefaults"] = memberDefaults; end
  return .CppDir~of("node", "class", "kind", kind, "name", name, "members", members, "base", base)
::method memberArguments                   /* the texts between < and > where a call follows, or .nil */
  depth = 0; texts = .array~new; piece = ""
  do ti = self~pos to self~tokens~items
    text = self~tokens[ti]["text"]; kind = self~tokens[ti]["kind"]
    if text = "<" then do; depth += 1; if depth = 1 then iterate; end
    else if text = ">" then do; depth -= 1; if depth = 0 then leave; end
    else if text = "," & depth = 1 then do; texts~append(piece); piece = ""; iterate; end
    else if kind \= "id", kind \= "int", wordpos(text, ":: , * &") = 0 then return .nil
    piece ||= text
  end
  if depth \= 0 | self~tokens[ti + 1]["text"] \= "(" then return .nil
  texts~append(piece); self~pos = ti + 1
  return texts
::method parseReturnType                   /* after ->; what decltype says is what the body returns */
  if \self~atId("decltype") then return self~parseType
  self~next; depth = 0
  do until depth = 0
    if self~atOp("(") then depth += 1
    if self~atOp(")") then depth -= 1
    self~next
  end
  do while self~atOp("&") | self~atOp("&&"); self~fail("a reference to decltype - not supported yet"); end
  return "auto"
::method parseTemplateParams
  use strict arg defaults
  self~expectOp("<")
  params = .array~new
  do while \self~atOp(">"), \self~atOp(">>")
    if self~peek["kind"] \= "id" then self~fail("a template parameter like this - not supported yet")
    ofType = self~atId("typename") | self~atId("class")
    if ofType then self~next
    else do                                                           /* int N, std::size_t N, or a concept */
      ti = self~pos
      do while self~tokens[ti + 1]["text"] = "::", self~tokens[ti]["kind"] = "id"; ti += 2; end
      do while self~tokens[ti + 1]["kind"] = "id"; ti += 1; end
      ofType = self~knownTypes~hasIndex(self~tokens[self~pos]["text"])
      self~pos = ti
    end
    if self~atOp("...") then self~next
    paramName = self~expectId
    params~append(paramName); self~knownTypes[paramName] = 1
    if self~atOp("=") then do
      self~next
      if self~peek["kind"] = "int" then defaults[paramName] = self~next["text"]
      else if self~atId("true") | self~atId("false") then defaults[paramName] = (self~next["text"] = "true")
      else defaults[paramName] = self~parseType
    end
    if self~atOp(",") then self~next
  end
  if self~atOp(">>") then self~peek["text"] = ">"
  else self~expectOp(">")
  return params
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
    wasConst = self~atId("const")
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
    params~append(.CppDir~of("type", type, "name", name, "default", default, "const", wasConst & right(type, 1) \= "*", "pointsConst", wasConst & right(type, 1) = "*"))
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
    if self~atId("constexpr") then self~next
    self~expectOp("(")
    save = self~pos
    initStmt = .nil; declared = .nil
    if self~isTypeStart then do
      candidate = self~parseSimpleStatement(0)
      if self~atOp(";") then do
        self~next
        initStmt = candidate
        save = self~pos
        if self~isTypeStart then candidate = self~parseSimpleStatement(0)
      end
      if \self~atOp(")") | candidate["node"] \= "decl" then self~pos = save
      else declared = candidate
    end
    if declared \= .nil then cond = .CppDir~of("node", "name", "name", declared["name"], "line", self~peek["line"])
    else cond = self~parseExpression
    self~expectOp(")")
    thenBranch = self~parseStatement
    elseBranch= .nil
    if self~atId("else") then do
      self~next
      elseBranch = self~parseStatement
    end
    if initStmt = .nil, declared = .nil then return .CppDir~of("node", "if", "cond", cond, "then", thenBranch, "else", elseBranch, "init", .nil)
    whole = .array~new                                         /* a block of its own, so that what it declares ends */
    if initStmt \= .nil then whole~append(initStmt)
    if declared \= .nil then whole~append(declared)
    whole~append(.CppDir~of("node", "if", "cond", cond, "then", thenBranch, "else", elseBranch, "init", .nil))
    return .CppDir~of("node", "block", "stmts", whole)
  end
  if self~atId("while") then do
    self~next
    self~expectOp("(")
    save = self~pos; declared = .nil
    if self~isTypeStart then do
      candidate = self~parseSimpleStatement(0)
      if self~atOp(")"), candidate["node"] = "decl" then declared = candidate
      else self~pos = save
    end
    if declared \= .nil then do
      self~expectOp(")")
      body = self~parseStatement
      test = .CppDir~of("node", "if", "cond", .CppDir~of("node", "name", "name", declared["name"], "line", self~peek["line"]), "then", body, "else", .CppDir~of("node", "break"), "init", .nil)
      return .CppDir~of("node", "while", "cond", .CppDir~of("node", "literal", "type", "int", "value", 1), "body", .CppDir~of("node", "block", "stmts", .array~of(declared, test)))
    end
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
    if self~atOp("{") then enumName = "int"; else enumName = self~expectId
    under = "int"; if self~atOp(":") then do; self~next; under = self~parseType; end
    if \self~atOp("{") then self~pos = saveEnum
    else do
    if enumName \= "int" then self~knownTypes[enumName] = 1
    self~expectOp("{")
    enumValues = self~parseEnumerators
    self~expectOp("}")
    self~expectOp(";")
    return .CppDir~of("node", "enumdecl", "name", enumName, "values", enumValues, "scoped", self~tokens[saveEnum + 1]["text"] = "class", "under", under)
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
    if init \= .nil, init["node"] = "decl" then do
      if self~knownTypes[init["type"]] = 1 | pos("<", init["type"]) > 0 then ,     /* an object: a block of its own, so that it ends */
        return .CppDir~of("node", "block", "stmts", .array~of(init, .CppDir~of("node", "for", "init", .nil, "cond", cond, "step", step, "body", body)))
    end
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
    pointsConst = isConstDecl & right(type, 1) = "*"
    if right(type, 1) = "*" then isConstDecl = 0
    if self~atId("const") then do
      self~next
      isConstDecl = 1
    end
    baseDeclType = type
    if self~atOp("(") then do
      saveFn = self~pos
      self~next
      if self~atOp("*"), self~tokens[self~pos + 1]["kind"] = "id", self~tokens[self~pos + 2]["text"] = "[" | (self~tokens[self~pos + 2]["text"] = ")" & self~tokens[self~pos + 3]["text"] = "(") then do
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
        size = .nil; size2 = .nil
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
      decl = .CppDir~of("node", "decl", "type", type, "name", name, "init", init, "ctorArgs", ctorArgs, "static", isStatic, "const", isConstDecl, "pointsConst", pointsConst)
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
    argument = self~parseAssign
    if self~atOp("...") then do; self~next; argument = .CppDir~of("node", "expand", "expr", argument); end
    args~append(argument)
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
    if self~atOp("...") then do
      self~next; self~expectOp("("); packName = self~expectId; self~expectOp(")")
      return .CppDir~of("node", "sizeofpack", "name", packName)
    end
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
      if self~atOp("<") then do                                        /* a.by<4>(2) */
        given = self~memberArguments; if given \= .nil then expr["templateArgs"] = given
      end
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
    when t["kind"] = "double" then return .CppDir~of("node", "literal", "type", t["litType"], "value", t["text"])
    when t["kind"] = "string" then return .CppDir~of("node", "literal", "type", "string", "value", t["text"])
    when t["kind"] = "char" then return .CppDir~of("node", "literal", "type", "char", "value", c2d(t["text"]) - 256 * (c2d(t["text"]) > 127))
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
        else if self~atOp("{") then do                              /* new Box{v, 1} */
          self~next
          do while \self~atOp("}")
            newArgs~append(self~parseAssign)
            if self~atOp(",") then self~next
          end
          self~expectOp("}")
          return .CppDir~of("node", "new", "type", newType, "args", newArgs, "braces", 1)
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
      if self~atOp("("), wordpos(name, "size_t unsigned short") > 0 | self~typeAliases~hasIndex(name) then do      /* size_t(2), uint8_t(x) */
        castType = name; if self~typeAliases~hasIndex(name) then castType = self~typeAliases[name]
        if \self~knownTypes~hasIndex(castType), pos("<", castType) = 0 then do
          castArgs = self~parseArgs
          if castArgs~items = 1 then return .CppDir~of("node", "cast", "type", castType, "operand", castArgs[1])
          return .CppDir~of("node", "literal", "type", castType, "value", 0)
        end
      end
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
            return .CppDir~of("node", "aggregate", "type", name || "<" || args~toString("L", ",") || ">", "args", aggArgs)
          end
        end
        self~pos = save
      end
      if self~atOp("{"), self~knownTypes~hasIndex(name) | wordpos(name, "int double float bool char long short unsigned size_t string std::string std::size_t") > 0 then do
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
          else if capName \= "this" then captures~append(.CppDir~of("name", capName, "byRef", 0))
        end
        if self~atOp(",") then self~next
      end
      self~expectOp("]")
      params = .array~new
      if self~atOp("(") then params = self~parseParams
      if self~atId("mutable") then self~next
      if self~atId("noexcept") then self~next
      returns = "auto"
      if self~atOp("->") then do
        self~next
        returns = self~parseReturnType
      end
      body = self~parseBlock
      return .CppDir~of("node", "lambda", "captures", captures, "captureAll", captureAll, "params", params, "body", body, "returns", returns)
    end
    when t["kind"] = "op" & t["text"] = "(" then do
      folded = self~foldAhead; if folded \= .nil then return folded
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
        if self~atOp("("), self~tokens[self~pos + 1]["text"] = "*" then do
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

::method parseEnumerators
  values = .array~new
  do while \self~atOp("}")
    valueName = self~expectId; expr = .nil
    if self~atOp("=") then do; self~next; expr = self~parseAssign; end
    values~append(.CppDir~of("name", valueName, "expr", expr))
    if self~atOp(",") then self~next
  end
  return values
::method foldAhead                         /* after a ( : a fold, or .nil */
  depth = 0; dots = 0
  do ti = self~pos to self~tokens~items
    if self~tokens[ti]["kind"] \= "op" then iterate
    text = self~tokens[ti]["text"]
    if pos(text, "([{") > 0 then depth += 1
    if pos(text, ")]}") > 0 then do; if depth = 0 then leave; depth -= 1; end
    if text = "...", depth = 0 then do; dots = 1; leave; end
    if text = ";" then leave
  end
  if \dots then return .nil
  left = .nil; right = .nil; style = "right"
  if self~atOp("...") then do; self~next; style = "left"; op = self~foldOperator; right = self~parseUnary; end
  else do
    left = self~parseUnary; op = self~foldOperator
    self~expectOp("...")
    if \self~atOp(")") then do; self~foldOperator; right = self~parseUnary; style = "both"; end
  end
  self~expectOp(")")
  return .CppDir~of("node", "fold", "op", op, "left", left, "right", right, "style", style)
::method foldOperator
  op = self~next["text"]
  if op = ">", self~atOp(">") then do; self~next; op = ">>"; end
  if wordpos(op, "+ - * / % ^ & | << >> && || , == != < > <= >=") = 0 then self~fail("a fold with" op "- not supported yet")
  return op

::class CppScope public
::constant module_version "33.0"
::constant module_lastChanged "2026-12-25"
::attribute vars
::attribute parent
::attribute order
::attribute refs                           /* names that are references */
::attribute consts                         /* names of const objects; *name where a pointer points to one */
::method init
  expose vars parent order refs consts
  refs = .directory~new; consts = .directory~new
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
  if value~isA(.CppValue) then value~category = 0       /* what has a name is an lvalue */
  vars[name] = value
  return value

::class CppEngine public
::constant module_version "33.0"
::constant module_lastChanged "2026-12-25"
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
::attribute objectConst                   /* of the object whose method is looked for next */
::attribute thisConst                     /* inside f() const */
::attribute lasting                       /* what lives until main is done, in the order it was made */
::attribute registerPass
::attribute enumTypes                     /* each enum and the type it is kept in */
::attribute givenBindings                 /* for the object that is made next */
::attribute wholeStd                      /* using namespace std */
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
::attribute temps                           /* cells that end with the full expression */
::attribute returnType                      /* of the function that runs */
::attribute returnName                      /* the one local variable it returns, built in place, or "" */
::attribute phaseObject                    /* the object being made or destroyed */
::attribute preserveReturn
::method init
  expose givenBindings functions classes globals output input inputPos steps stepLimit trace traceEnabled dummyApi faultAtStep faultKind pendingThrow writeLedger methodStack sinks callDepth heap threadCount lastWriterByWhere eventId statics dummyFiles formatWidth formatPrecision formatFixed modifiedNames generatorValues pendingTemplateArgs recording snapshots readLedger overrides currentLine stopAt allocCount failAllocAt formatBase formatFill frameScopes activeScopes digester formatBool formatAlign formatUpper currentException currentNamespace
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
  self~objectConst = 0; self~thisConst = 0; self~lasting = .array~new; self~registerPass = 0
  pendingTemplateArgs = .nil; givenBindings = .nil
  wholeStd = 0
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
  self~temps = .array~new
  self~returnType = ""
  self~returnName = ""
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
  steps = 0; self~enumTypes = .directory~new; self~staticDepth = 0; self~temps = .array~new; self~returnType = ""; self~returnName = ""
  self~input = inputText; self~wholeStd = pos("using namespace std", source) > 0
  source = self~preprocess(source)
  tokens = .CppLexer~tokenize(source)
  parser = .CppParser~new(tokens)
  decls = parser~parseProgram
  self~lasting = .array~new; self~registerPass = 1                          /* the functions first: a global may call one that stands below it */
  do d over decls
    self~registerDecl(d, "")
  end
  self~registerPass = 2
  do d over decls
    self~registerDecl(d, "")
  end
  self~registerPass = 0
  exitValue = self~callFunction("main", .array~new, .nil)
  do li = self~lasting~items to 1 by -1; self~endValue(self~lasting[li]); end
  return exitValue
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
  if self~registerPass = 1, wordpos(decl["node"], "function namespace") = 0 then return
  if self~registerPass = 2, decl["node"] = "function" then return
  select
    when decl["node"] = "function" then do
      decl["namespace"] = prefix
      key = prefix || decl["name"] || "/" || decl["params"]~items
      if \functions~hasIndex(key) then functions[key] = .array~new
      functions[key]~append(decl)
    end
    when decl["node"] = "class" then do
      classes[decl["name"]] = decl
      do m over decl["members"]
        if m["node"] = "friend" then do; kept = self~registerPass; self~registerPass = 0; self~registerDecl(m["decl"], prefix); self~registerPass = kept; end
        if m["node"] = "nested" then do
          if m["decl"]["node"] = "class", classes~hasIndex(m["name"]) then raise syntax 93.900 additional ("two types with the name" m["name"] "inside classes - not supported yet")
          if m["decl"]["node"] = "enum" then self~defineEnum(m["decl"], globals, decl["name"] || "::", globals)
          else self~registerDecl(m["decl"], prefix)
        end
      end
    end
    when decl["node"] = "outside" then do
      if \classes~hasIndex(decl["class"]) then raise syntax 93.900 additional ("a member of the unknown class" decl["class"])
      given = decl["member"]; members = classes[decl["class"]]["members"]
      wanted = given["name"]; if given["node"] = "dtor" then wanted = "~" || wanted
      do m over members                                          /* defaults, virtual and static are said inside the class */
        if m["node"] \= "declared" then iterate
        if m["name"] \= wanted | m["params"]~items \= given["params"]~items then iterate
        if given["node"] = "method", m["const"] \== given["const"] then iterate
        if given["node"] = "method" then do; given["virtual"] = m["virtual"]; given["static"] = m["static"]; end
        do pi = 1 to given["params"]~items; if given["params"][pi]["default"] = .nil then given["params"][pi]["default"] = m["params"][pi]["default"]; end
      end
      members~append(given)
    end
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
    when decl["node"] = "lasting" then do
      own = .CppScope~new(globals); stmt = decl["stmt"]
      if stmt["node"] = "block" then list = stmt["stmts"]; else list = .array~of(stmt)
      savedSpace = self~currentNamespace; self~currentNamespace = prefix
      do one over list
        if one["node"] \= "decl" then raise syntax 93.900 additional ("a statement outside every function - does not compile")
        if one["static"] = 1 then one["static"] = 0
        mark = self~temps~items; self~modifiedNames = .directory~new
        signal = self~exec(one, own, .nil)
        if signal["kind"] = "throw" then do; self~pendingThrow = signal["value"]; raise syntax 93.900 additional ("CPP_THROW"); end
        self~endTemporaries(mark)
        cell = own~vars[one["name"]]
        if \own~refs~hasIndex(one["name"]) then do; self~zeroed(cell); self~lasting~append(cell); end
        globals~define(prefix || one["name"], cell); own~vars~remove(one["name"])
        if one["const"] = 1 then globals~consts[prefix || one["name"]] = 1
      end
      self~currentNamespace = savedSpace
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
      self~defineEnum(decl, globals, prefix, globals)
    end
    otherwise nop
  end
::method defaultValue
  expose classes
  use strict arg type
  type = self~boundType(type)
  bare = type; if left(bare, 5) = "std::" then bare = substr(bare, 6)
  if pos("<", bare) > 0, wordpos(left(bare, pos("<", bare) - 1), self~FUNCTORS) > 0, \self~classes~hasIndex(left(bare, pos("<", bare) - 1)) then return .CppValue~new("comparator", left(bare, pos("<", bare) - 1))
  if pos("?", type) > 0 then raise syntax 93.900 additional ("the template argument" substr(type, pos("?", type) + 1) "is not known here - not supported yet")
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
    when left(type, 6) = "array<" & right(type, 1) = ">" then do
      cut = lastpos(",", type); cells = .array~new
      if cut > 0, datatype(strip(substr(type, cut + 1, length(type) - cut - 1)), "W") then do strip(substr(type, cut + 1, length(type) - cut - 1))
        cells~append(self~defaultValue(strip(substr(type, 7, cut - 7))))
      end
      return .CppValue~new(type, cells)
    end
    when left(type, 4) = "set<" then return .CppValue~new(type, .directory~new)
    when left(type, 11) = "unique_ptr<" | left(type, 11) = "shared_ptr<" then return .CppValue~new(type, .nil)
    when type = "mutex" then return .CppValue~new("mutex", .CppDir~of("locked", 0, "owner", ""))
    when type = "stringstream" | type = "ostringstream" | type = "istringstream" then return .CppValue~new("stringstream", "")
    when type = "thread" then return .CppValue~new("thread", .nil)
    when left(type, 14) = "unordered_set<" | left(type, 4) = "set<" | left(type, 4) = "map<" then return .CppValue~new(type, .directory~new)
    when left(type, 9) = "optional<" then return .CppValue~new(type, .nil)
    when left(type, 7) = "atomic<" then return .CppValue~new(type, 0)
    when left(type, 5) = "pair<" then do
      parts = self~typeParts(type); both = .CppObject~new("pair")
      both~fields["first"] = self~defaultValue(parts[1]); both~fields["second"] = self~defaultValue(parts[2])
      return .CppValue~new("pair", both)
    end
    when left(type, 6) = "tuple<" then do
      made = .array~new; do part over self~typeParts(type); made~append(self~defaultValue(part)); end
      return .CppValue~new(type, made)
    end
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
  use strict arg className, args, bare = 0       /* bare: the members, and no constructor yet */
  if pos("<", className) > 0, \self~classes~hasIndex(left(className, pos("<", className) - 1)) then do      /* of the library, with ( ) */
    head = left(className, pos("<", className) - 1)
    if args~items = 0, wordpos(head, "pair tuple map set unordered_map unordered_set") > 0 then return self~defaultValue(className)
    if wordpos(head, "pair tuple") > 0 then do
      if args~items = 1 then return self~elementFrom(args[1], className)
      return self~elementFrom(.CppValue~new("initlist", args), className)
    end
    if wordpos(head, "map set unordered_map unordered_set") > 0 then do
      if args~items = 1, left(args[1]~type, length(head) + 1) = head"<" then return self~place(args[1], "auto")
      if args~items = 2 then do
        from = self~asIterator(args[1]); to = self~asIterator(args[2])
        if from~type = "iterator", to~type = "iterator" then return self~containerFrom(self~rangeItems(from, to), className)
      end
      raise syntax 93.900 additional ("a" head "made like this - not supported yet")
    end
  end
  around = .nil; if self~callDepth > 0 then around = self~bindingStack[self~callDepth]
  own = around                                   /* a class inside Tree<K,V> knows K and V; Mat inside Mat<2,3> is Mat<2,3> */
  if pos("<", className) > 0 then own = self~classBindings(className)
  else if self~givenBindings \= .nil then do; own = self~givenBindings; self~givenBindings = .nil; end
  if own = .nil then return self~constructBody(className, args, bare, .nil)
  self~callDepth += 1; self~bindingStack[self~callDepth] = own
  made = self~constructBody(className, args, bare, own)
  self~callDepth -= 1
  return made
::method constructBody
  expose classes
  use strict arg className, args, bare, ownBindings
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
  object~typeBindings = ownBindings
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
          size = self~eval(m["arraySize"], self~globals, object)~value
          if \datatype(size, "W") then raise syntax 93.900 additional ("the size of the array" m["name"] "is not a whole constant - refused")
          if m~hasIndex("arraySize2"), m["arraySize2"] \= .nil then size2 = self~eval(m["arraySize2"], self~globals, object)~value
        end
        cells = .array~new
        do ci = 1 to size
          if right(elemType, 2) = "[]", m~hasIndex("arraySize2"), m["arraySize2"] \= .nil then do
            row = .array~new
            do rj = 1 to size2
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
        object~fields[m["name"]] = .CppValue~new(self~boundType(m["type"]), cells)
      end
      else do
        if classes~hasIndex(m["type"]) then value = self~construct(m["type"], .array~new, 1)   /* its constructor comes with ours */
        else value = self~defaultValue(m["type"])
        if wordpos(m["type"], "int long double float bool char") > 0 then value~initialized = 0
        object~fields[m["name"]] = value
      end
    end
  end
  if \bare, args~items = 1 then do                       /* a copy or a move: no member initialiser runs */
    if args[1]~value~isA(.CppObject), self~classIsA(args[1]~value~className, className) then do
      self~initialise(className, args, object)
      return .CppValue~new(className, object)
    end
  end
  do m over decl["members"]
    if m["node"] = "field", m["init"] \= .nil then do
      scope = .CppScope~new(self~globals)
      if right(m["type"], 2) = "[]", \m["type"]~caselessPos("functionptr") then self~fillArray(object~fields[m["name"]], m["init"], scope, object)
      else if m["init"]~hasIndex("braced"), m["init"]["node"] = "initlist" then object~fields[m["name"]] = self~bracedMember(m, scope, object)
      else object~fields[m["name"]] = self~convert(self~eval(m["init"], scope, object), m["type"])
    end
  end
  if bare then return .CppValue~new(className, object)
  self~initialise(className, args, object)
  return .CppValue~new(className, object)
::method fitness                           /* how well do these parameters take these arguments? */
  use strict arg params, args
  score = 0
  do ai = 1 to min(args~items, params~items)
    pType = strip(strip(params[ai]["type"], "T", "&")); aType = args[ai]~type
    if right(params[ai]["type"], 2) = "&&", params[ai]["forwarding"] \= 1 then do
      if self~categoryOf(args, ai) > 0 then score += 1; else score -= 500
    end
    isObject = args[ai]~value~isA(.CppObject) & \pos("pair", aType) = 1
    whole = "|bool|char|signed char|unsigned char|short|unsigned short|int|unsigned|long|unsigned long|long long|size_t|"
    select
      when aType = "string" & args[ai]~isLiteral then do
        if pType = "char*" then score += 4; else if pType = "string" | pType = "string_view" then score += 2; else if pType = "auto" then score += 1; else score -= 20
      end
      when left(pType, 16) = "initializer_list" | left(pType, 21) = "std::initializer_list" then do; if aType = "initlist" then score += 6; else score -= 100; end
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
  if args~items = 1, args[1]~value~isA(.CppObject) then do
    if self~classIsA(args[1]~value~className, className) then do
      chosen = self~copyConstructor(className, self~categoryOf(args, 1))
      if chosen \= .nil then self~invokeConstructor(chosen, args, object, className)
      else self~memberwise(className, args[1], object, self~categoryOf(args, 1) > 0 & self~movesByMember(className))
      return
    end
  end
  do m over decl["members"]
    if m["node"] \= "ctor" then iterate
    if m["params"]~items < args~items then iterate
    fits = 1
    do pi = args~items + 1 to m["params"]~items; if m["params"][pi]["default"] = .nil then fits = 0; end
    if \fits then iterate
    score = self~fitness(m["params"], args)
    if score > best | chosen = .nil then do; best = score; chosen = m; end
  end
  if chosen = .nil, args~items > 0 then do
    if self~hasConstructor(className) then raise syntax 93.900 additional ("no constructor of" className "takes" args~items "values like these - does not compile")
    if decl["base"] = "" then do                                                 /* P(1, 2) of an aggregate, C++20 */
      at = 1
      do m over decl["members"]
        if m["node"] \= "field" then iterate
        if m["static"] = 1 then iterate
        if at <= args~items then do; object~fields[m["name"]] = self~memberValue(args[at], m["type"]); object~fields[m["name"]]~initialized = 1; end
        at += 1
      end
      if at <= args~items then raise syntax 93.900 additional ("too many values for" className "- does not compile")
      return
    end
  end
  if chosen = .nil then do
    if decl["base"] \= "" then self~initialise(decl["base"], args, object)      /* its own does nothing, or is inherited */
    do m over decl["members"]
      if m["node"] = "field", m["init"] = .nil, self~classes~hasIndex(m["type"]), \(m~hasIndex("static") & m["static"]) then self~initialise(m["type"], .array~new, object~fields[m["name"]]~value)
    end
    return
  end
  self~invokeConstructor(chosen, args, object, className)
::method memberValue                       /* a value as a member of that type takes it */
  use strict arg value, type
  if right(type, 1) = "&" then return self~bound(value)
  if right(type, 1) = "]" | type = "auto" then return value~copy
  return self~place(value, type)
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
    do m over self~classes[className]["members"]; if m["node"] = "field", m["name"] = name then return self~boundType(m["type"]); end
    className = self~classes[className]["base"]
  end
  return ""
::method flatArgs                          /* what stands between the ( and ) of an initialiser */
  use strict arg node
  list = .array~new
  if node = .nil then return list
  if node["node"] = "comma" then do; list~appendAll(self~flatArgs(node["left"])); list~append(node["right"]); return list; end
  list~append(node); return list
::method sqrtValue
  use strict arg x
  return cppSqrt(x)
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
::method sameWant
  use strict arg want, value
  if want = "auto" | want = value~type then return 1
  if value~value~isA(.CppObject) then return want = value~value~className
  return 0
::method signedByte
  use strict arg ch
  code = c2d(ch); if code > 127 then code -= 256
  return code
::method stepped                           /* ++ and -- */
  use strict arg cell, delta
  if cell~type = "double" then return .CppValue~new("double", cppFloat("+", cell~value, delta, 53))
  if cell~type = "float" then return .CppValue~new("float", cppFloat("+", cell~value, delta, 24))
  stepped = cell~value + delta
  if cell~type = "int", stepped > 2147483647 | stepped < -2147483648 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
  if (cell~type = "long" | cell~type = "long long"), stepped > 9223372036854775807 | stepped < -9223372036854775808 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
  return .CppValue~new("raw", stepped)
::method fitsWhole                         /* a double without its fraction, in this type */
  use strict arg x, type
  if \datatype(x, "N") then return 0
  x = trunc(x)
  select
    when type = "char" | type = "signed char" then return x >= -128 & x <= 127
    when type = "unsigned char" then return x >= 0 & x <= 255
    when type = "short" then return x >= -32768 & x <= 32767
    when type = "unsigned short" then return x >= 0 & x <= 65535
    when type = "int" then return x >= -2147483648 & x <= 2147483647
    when type = "unsigned" then return x >= 0 & x <= 4294967295
    when type = "long" | type = "long long" then return x >= -9223372036854775808 & x <= 9223372036854775807
    otherwise return x >= 0 & x <= 18446744073709551615
  end
::method isMaths
  use strict arg name, args
  bare = name; if left(name, 5) = "std::" then bare = substr(name, 6)
  if wordpos(bare, "sqrt cbrt exp exp2 expm1 log log2 log10 log1p sin cos tan asin acos atan sinh cosh tanh ceil floor round trunc rint nearbyint fabs lround llround lrint isnan isinf isfinite signbit") > 0 then return args~items = 1
  return wordpos(bare, "pow atan2 fmod hypot fmax fmin fdim copysign ldexp") > 0 & args~items = 2
::method maths                             /* <cmath>: worked out to 60 places, then the nearest binary number */
  use strict arg name, args
  bare = name; if left(name, 5) = "std::" then bare = substr(name, 6)
  kind = "float"; bits = 24
  do arg over args
    if arg~value~isA(.CppObject) | arg~value~isA(.Directory) | arg~value~isA(.Array) | arg~value = .nil then raise syntax 93.900 additional (name "of a" arg~type "- does not compile")
    if arg~type \= "float" then do; kind = "double"; bits = 53; end
  end
  if bare == name, \self~wholeStd then do; kind = "double"; bits = 53; end        /* the one of C */
  if bare = "ldexp" then do; kind = args[1]~type; if kind \= "float" then kind = "double"; if kind = "float" then bits = 24; end
  x = cppNearest(args[1]~value, bits); y = 0; if args~items > 1 then y = cppNearest(args[2]~value, bits)
  select
    when bare = "isnan" then return .CppValue~new("bool", x == "nan")
    when bare = "isinf" then return .CppValue~new("bool", x == "inf" | x == "-inf")
    when bare = "isfinite" then return .CppValue~new("bool", datatype(x, "N"))
    when bare = "signbit" then do
      if x == "nan" then raise syntax 93.900 additional ("the sign of a NaN is not given by the standard - refused")
      return .CppValue~new("bool", left(x, 1) == "-")
    end
    when wordpos(bare, "lround llround lrint") > 0 then do
      if bare = "lrint" then bare = "rint"; else bare = "round"
      whole = cppMaths(bare, x, y)
      if \self~fitsWhole(whole, "long") then raise syntax 93.900 additional (name "does not fit long - UB refused")
      return .CppValue~new("long", trunc(whole))
    end
    otherwise return .CppValue~new(kind, cppNearest(cppMaths(bare, x, y), bits))
  end
::method placeOf                           /* where a name lives, or .nil */
  use strict arg name, scope, thisObject
  whole = self~globals; s = scope
  do while s \= .nil, s \== whole
    if s~vars~hasIndex(name) then return .CppDir~of("holder", s~vars, "key", name)
    s = s~parent
  end
  if left(name, 2) = "::" then do
    name = substr(name, 3)
    if whole~vars~hasIndex(name) then return .CppDir~of("holder", whole~vars, "key", name)
    return .nil
  end
  if thisObject~isA(.CppObject) then do
    if thisObject~fields~hasIndex(name) then return .CppDir~of("holder", thisObject~fields, "key", name, "field", 1)
    if thisObject~className \= .nil then do
      key = self~staticOwner(thisObject~className, name) || "::" || name
      if whole~vars~hasIndex(key) then return .CppDir~of("holder", whole~vars, "key", key)
    end
  end
  bindings = .nil; if self~callDepth > 0 then bindings = self~bindingStack[self~callDepth]
  if bindings \= .nil, bindings~hasIndex(name), datatype(bindings[name], "W") then return .CppDir~of("holder", .array~of(.CppValue~new("int", bindings[name])), "key", 1)
  if thisObject~isA(.CppObject), thisObject~typeBindings \= .nil, thisObject~typeBindings~hasIndex(name), datatype(thisObject~typeBindings[name], "W") then return .CppDir~of("holder", .array~of(.CppValue~new("int", thisObject~typeBindings[name])), "key", 1)
  key = self~spaceName(name)
  if whole~vars~hasIndex(key) then return .CppDir~of("holder", whole~vars, "key", key)
  if thisObject~isA(.CppObject), pos("::", name) = 0 then do                      /* static constexpr int K = .. inside the class */
    current = thisObject~className
    do while current \== "", current \= .nil, self~classes~hasIndex(current)
      cell = self~classStatic(current || "::" || name, .CppDir~of("node", "name", "name", current || "::" || name), scope)
      if cell \= .nil then return .CppDir~of("holder", .array~of(cell), "key", 1)
      current = self~classes[current]["base"]
    end
  end
  return .nil
::method boundParts                        /* what [a, b] names */
  use strict arg cell, count
  parts = .array~new
  if cell~value~isA(.Array) then parts = cell~value
  else if cell~type = "pair" | left(cell~type, 5) = "pair<" then do; parts~append(cell~value~fields["first"]); parts~append(cell~value~fields["second"]); end
  else if cell~value~isA(.CppObject) then do name over self~memberNames(cell~value~className); parts~append(cell~value~fields[name]); end
  if parts~items \= count then raise syntax 93.900 additional (count "names for" parts~items "parts - does not compile")
  return parts
::method fillArray                         /* the rest of the elements are zero */
  use strict arg cell, node, scope, object
  given = .array~new
  if node["node"] = "initlist" then given = node["items"]
  else if node["node"] = "literal", node["type"] = "string" then do ci = 1 to length(node["value"])
    given~append(.CppDir~of("node", "literal", "type", "char", "value", self~signedByte(substr(node["value"], ci, 1))))
  end
  else raise syntax 93.900 additional ("an array member from" node["node"] "- not supported yet")
  if given~items > cell~value~items then raise syntax 93.900 additional ("too many values for an array of" cell~value~items "- does not compile")
  elem = left(cell~type, length(cell~type) - 2)
  do at = 1 to cell~value~items
    item = cell~value[at]
    if right(elem, 2) = "[]" then do
      if at <= given~items, given[at]["node"] \= "initlist" then raise syntax 93.900 additional ("an array of arrays without inner braces - not supported yet")
      if at <= given~items then self~fillArray(item, given[at], scope, object); else self~fillArray(item, .CppDir~of("node", "initlist", "items", .array~new), scope, object)
      iterate
    end
    if at <= given~items then item~value = self~convert(self~eval(given[at], scope, object), elem)~value
    else if wordpos(elem, "bool char short int unsigned long size_t float double") > 0 then item~value = 0
    item~initialized = 1
  end
  cell~initialized = 1
::method textFrom                          /* std::string(3, 'x'), std::string("abc", 2), std::string(s, 1, 2) */
  use strict arg args
  if \self~isText(args[1]) then do
    if args[1]~value < 0 then raise syntax 93.900 additional ("a string of negative length - refused")
    return .CppValue~new("string", copies(d2c((args[2]~value // 256 + 256) // 256, 1), args[1]~value))
  end
  text = args[1]~toString; from = 1; many = args[2]~value
  if args~items > 2 | (args[1]~type \= "char*" & \args[1]~isLiteral) then do
    from = args[2]~value + 1; many = length(text); if args~items > 2 then many = args[3]~value
    if from - 1 > length(text) then raise syntax 93.900 additional ("std::string from beyond the end - not supported yet")
    return .CppValue~new("string", substr(text, from, min(many, length(text) - from + 1)))
  end
  if many > length(text) + 1 then raise syntax 93.900 additional ("std::string from beyond the end of an array - UB refused")
  return .CppValue~new("string", left(text, many, "00"x))
::method mirror
  use strict arg cells, original, member
  holder = .array~new; do ci = cells~items to 1 by -1; holder~append(cells[ci]); end
  place = .CppDir~of("holder", holder, "key", 1, "mirrored", 1)
  if original \= .nil then place["mirrorOf"] = original
  if right(member, 3) = "end" then place["key"] = holder~items + 1
  return .CppValue~new("iterator", place)
::method reorders
  use strict arg name, args
  if args[1]~type \= "iterator" then return 0
  if \args[1]~value~hasIndex("mirrored") then return 0
  bare = name; if left(name, 5) = "std::" then bare = substr(name, 6)
  return wordpos(bare, "reverse rotate shuffle partition stable_partition nth_element partial_sort next_permutation prev_permutation inplace_merge") > 0
::method isAlgorithm
  use strict arg name, args
  bare = name; if left(name, 5) = "std::" then bare = substr(name, 6)
  if wordpos(bare, "strlen strcmp strncmp atoi atof isspace isupper islower isalnum ispunct isxdigit") > 0 then return args~items > 0
  if args~items = 0 then return 0
  if wordpos(bare, "distance next prev advance fill_n copy_n generate_n") > 0 then return args[1]~type = "iterator"
  if wordpos(bare, "copy copy_if for_each fill generate remove remove_if unique equal lower_bound upper_bound binary_search equal_range partial_sum inner_product replace replace_if swap_ranges partition stable_partition is_sorted minmax_element nth_element partial_sort adjacent_find find_if_not merge set_union set_intersection set_difference includes") = 0 then return 0
  return args~items >= 2 & args[1]~type = "iterator"
::method put                               /* *to = from */
  use strict arg to, from
  if to~value~isA(.CppObject) then self~assignCell(to, from, to~type, from~category > 0)
  else to~value = self~convert(from, to~type)~value
  to~initialized = 1
::method iteratorAt
  use strict arg given, key
  return .CppValue~new("iterator", self~shifted(given~value, key - given~value["key"]))
::method emit                              /* *out++ = cell, into a range or through a back_inserter */
  use strict arg out, cell
  if out~type = "iterator" then do
    at = out~value["key"]; holder = out~value["holder"]
    if at > holder~items then raise syntax 93.900 additional ("an algorithm writes beyond the end - UB refused")
    self~put(holder[at], cell); return self~iteratorAt(out, at + 1)
  end
  if left(out~type, 7) = "vector<" | left(out~type, 6) = "deque<" | left(out~type, 5) = "list<" then do; out~value~append(self~place(self~named(cell), self~elementType(out~type))); return out; end
  if out~type = "string" then do; out~value = out~value || self~convert(cell, "char")~toString; return out; end
  raise syntax 93.900 additional ("an algorithm that writes to" out~type "- not supported yet")
::method upToZero                          /* the text at a const char* */
  use strict arg cell
  if cell~type = "string" then do; text = cell~value; cut = pos("00"x, text); if cut > 0 then text = left(text, cut - 1); return text; end
  if right(cell~type, 2) = "[]" then do; cells = cell~value; at = 1; end
  else do; cells = cell~value["holder"]; at = cell~value["key"]; end
  text = ""
  do at = at to cells~items
    if \cells[at]~initialized then raise syntax 93.900 additional ("text that is not set - UB refused")
    if cells[at]~value = 0 then return text
    text ||= d2c((cells[at]~value // 256 + 256) // 256, 1)
  end
  raise syntax 93.900 additional ("text without its zero - UB refused")
::method algorithm
  use strict arg name, args, node, scope, thisObject
  bare = name; if left(name, 5) = "std::" then bare = substr(name, 6)
  yes = .CppValue~new("bool", 1); no = .CppValue~new("bool", 0); count = args~items
  if wordpos(bare, "isspace isupper islower isalnum ispunct isxdigit") > 0 then do
    code = args[1]~value
    if code < -1 | code > 255 then raise syntax 93.900 additional (name "of" code "- UB refused")
    upper = code >= 65 & code <= 90; lower = code >= 97 & code <= 122; digit = code >= 48 & code <= 57
    select
      when bare = "isspace" then made = code = 32 | (code >= 9 & code <= 13)
      when bare = "isupper" then made = upper
      when bare = "islower" then made = lower
      when bare = "isalnum" then made = upper | lower | digit
      when bare = "isxdigit" then made = digit | (code >= 65 & code <= 70) | (code >= 97 & code <= 102)
      otherwise made = code > 32 & code < 127 & \(upper | lower | digit)
    end
    return .CppValue~new("bool", made)
  end
  if wordpos(bare, "strlen strcmp strncmp atoi atof") > 0 then do
    do arg over args; if arg~value = .nil then raise syntax 93.900 additional (name "of a null pointer - UB refused"); end
    text = self~upToZero(args[1])
    if bare = "strlen" then return .CppValue~new("size_t", length(text))
    if bare = "atoi" | bare = "atof" then do
      text = strip(text, "L"); stop = 0
      do n = 1 to length(text); if datatype(left(text, n), "N"), bare = "atof" | datatype(left(text, n), "W") & pos(".", left(text, n)) = 0 & pos("e", lower(left(text, n))) = 0 then stop = n; end
      if stop = 0 then number = 0; else number = left(text, stop) + 0
      if bare = "atof" then return .CppValue~new("double", cppNearest(number))
      if abs(number) > 2147483647 then raise syntax 93.900 additional ("atoi of a number too large - UB refused")
      return .CppValue~new("int", number)
    end
    other = self~upToZero(args[2])
    if bare = "strncmp" then do; text = left(text, min(length(text), args[3]~value)); other = left(other, min(length(other), args[3]~value)); end
    if text == other then return .CppValue~new("int", 0)
    if text << other then return .CppValue~new("int", -1)
    return .CppValue~new("int", 1)
  end
  first = args[1]~value["key"]; holder = args[1]~value["holder"]; end = first
  if count > 1, args[2]~type = "iterator" then end = args[2]~value["key"]
  if end < first then raise syntax 93.900 additional ("a range that ends before it starts - UB refused")
  if args[1]~value~hasIndex("holder"), end - 1 > holder~items then raise syntax 93.900 additional ("a range beyond the end - UB refused")
  compare = .nil
  select
    when bare = "distance" then return .CppValue~new("long", end - first)
    when bare = "next" | bare = "prev" | bare = "advance" then do
      steps = 1; if count > 1 then steps = args[2]~value
      if bare = "prev" then steps = -steps
      if first + steps < 1 | first + steps > holder~items + 1 then raise syntax 93.900 additional (name "goes beyond the range - UB refused")
      if bare \= "advance" then return self~iteratorAt(args[1], first + steps)
      at = self~lvalue(node["args"][1], scope, thisObject); at["holder"][at["key"]]~value = self~shifted(args[1]~value, steps)
      return .CppValue~new("void", 0)
    end
    when bare = "copy" then do; out = args[3]; do at = first to end - 1; out = self~emit(out, holder[at]); end; return out; end
    when bare = "copy_if" then do; out = args[3]; do at = first to end - 1; if self~truthOf(self~callable(args[4], .array~of(holder[at]), thisObject)) then out = self~emit(out, holder[at]); end; return out; end
    when bare = "copy_n" then do; out = args[3]; do at = first to first + args[2]~value - 1; if at > holder~items then raise syntax 93.900 additional ("copy_n beyond the end - UB refused"); out = self~emit(out, holder[at]); end; return out; end
    when bare = "for_each" then do; do at = first to end - 1; self~callable(args[3], .array~of(holder[at]), thisObject); end; return args[3]; end
    when bare = "fill" then do; do at = first to end - 1; self~put(holder[at], args[3]); end; return .CppValue~new("void", 0); end
    when bare = "fill_n" then do; out = args[1]; do args[2]~value; out = self~emit(out, args[3]); end; return out; end
    when bare = "generate" then do; do at = first to end - 1; self~put(holder[at], self~callable(args[3], .array~new, thisObject)); end; return .CppValue~new("void", 0); end
    when bare = "generate_n" then do; out = args[1]; do args[2]~value; out = self~emit(out, self~callable(args[3], .array~new, thisObject)); end; return out; end
    when bare = "remove" | bare = "remove_if" | bare = "unique" then do
      write = first; last = .nil
      do at = first to end - 1
        select
          when bare = "remove" then gone = self~same(holder[at], args[3])
          when bare = "remove_if" then gone = self~truthOf(self~callable(args[3], .array~of(holder[at]), thisObject))
          when last = .nil then gone = 0
          when count > 2 then gone = self~truthOf(self~callable(args[3], .array~of(last, holder[at]), thisObject))
          otherwise gone = self~same(last, holder[at])
        end
        if gone then iterate
        if write \= at then self~put(holder[write], self~movedView(holder[at]))
        last = holder[write]; write += 1
      end
      return self~iteratorAt(args[1], write)
    end
    when bare = "replace" | bare = "replace_if" then do
      do at = first to end - 1
        if bare = "replace" then hit = self~same(holder[at], args[3]); else hit = self~truthOf(self~callable(args[3], .array~of(holder[at]), thisObject))
        if hit then self~put(holder[at], args[4])
      end
      return .CppValue~new("void", 0)
    end
    when bare = "equal" then do
      from = args[3]~value["key"]; others = args[3]~value["holder"]; test = .nil
      if count > 3, args[4]~type = "iterator" then do; if args[4]~value["key"] - from \= end - first then return no; if count > 4 then test = args[5]; end
      else if count > 3 then test = args[4]
      do at = first to end - 1
        other = from + at - first
        if other > others~items then raise syntax 93.900 additional ("equal reads beyond the second range - UB refused")
        if test = .nil then hit = self~same(holder[at], others[other]); else hit = self~truthOf(self~callable(test, .array~of(holder[at], others[other]), thisObject))
        if \hit then return no
      end
      return yes
    end
    when wordpos(bare, "lower_bound upper_bound binary_search equal_range") > 0 then do
      if count > 3 then compare = args[4]
      low = first; do while low < end, self~before(holder[low], args[3], compare, thisObject); low += 1; end
      do at = low to end - 1; if self~before(holder[at], args[3], compare, thisObject) then raise syntax 93.900 additional (name "of a range that is not in order - UB refused"); end
      if bare = "lower_bound" then return self~iteratorAt(args[1], low)
      high = low; do while high < end, \self~before(args[3], holder[high], compare, thisObject); high += 1; end
      if bare = "upper_bound" then return self~iteratorAt(args[1], high)
      if bare = "binary_search" then return .CppValue~new("bool", high > low)
      both = .CppObject~new("pair"); both~fields["first"] = self~iteratorAt(args[1], low); both~fields["second"] = self~iteratorAt(args[1], high)
      return .CppValue~new("pair", both)
    end
    when bare = "is_sorted" then do
      if count > 2 then compare = args[3]
      do at = first + 1 to end - 1; if self~before(holder[at], holder[at - 1], compare, thisObject) then return no; end
      return yes
    end
    when bare = "adjacent_find" then do
      do at = first to end - 2
        if count > 2 then hit = self~truthOf(self~callable(args[3], .array~of(holder[at], holder[at + 1]), thisObject)); else hit = self~same(holder[at], holder[at + 1])
        if hit then return self~iteratorAt(args[1], at)
      end
      return args[2]
    end
    when bare = "find_if_not" then do; do at = first to end - 1; if \self~truthOf(self~callable(args[3], .array~of(holder[at]), thisObject)) then return self~iteratorAt(args[1], at); end; return args[2]; end
    when bare = "minmax_element" then do
      if count > 2 then compare = args[3]
      least = first; most = first
      do at = first + 1 to end - 1; if self~before(holder[at], holder[least], compare, thisObject) then least = at; if \self~before(holder[at], holder[most], compare, thisObject) then most = at; end
      both = .CppObject~new("pair"); both~fields["first"] = self~iteratorAt(args[1], least); both~fields["second"] = self~iteratorAt(args[1], most)
      return .CppValue~new("pair", both)
    end
    when bare = "partial_sum" then do
      out = args[3]; held = .nil
      do at = first to end - 1
        if held = .nil then held = self~place(self~named(holder[at]), "auto")
        else if count > 3 then held = self~convert(self~callable(args[4], .array~of(held, holder[at]), thisObject), held~type)
        else held = self~convert(self~combine("+", held, holder[at], scope, thisObject), held~type)
        out = self~emit(out, held)
      end
      return out
    end
    when bare = "inner_product" then do
      if count > 4 then raise syntax 93.900 additional ("inner_product with operations of its own - not supported yet")
      held = self~place(self~named(args[4]), "auto"); from = args[3]~value["key"]; others = args[3]~value["holder"]
      do at = first to end - 1
        if from + at - first > others~items then raise syntax 93.900 additional ("inner_product reads beyond the second range - UB refused")
        held = self~convert(self~combine("+", held, self~combine("*", holder[at], others[from + at - first], scope, thisObject), scope, thisObject), held~type)
      end
      return held
    end
    when wordpos(bare, "merge set_union set_intersection set_difference includes") > 0 then do
      others = args[3]~value["holder"]; b = args[3]~value["key"]; bEnd = args[4]~value["key"]; a = first; out = .nil
      if bare = "includes" then do; if count > 4 then compare = args[5]; end
      else do; out = args[5]; if count > 5 then compare = args[6]; end
      do while a < end | b < bEnd
        select
          when b >= bEnd then which = -1
          when a >= end then which = 1
          when self~before(holder[a], others[b], compare, thisObject) then which = -1
          when self~before(others[b], holder[a], compare, thisObject) then which = 1
          otherwise which = 0
        end
        if bare = "merge", which = 0 then which = -1
        if bare = "includes", which = 1 then return no
        if which < 0, wordpos(bare, "merge set_union set_difference") > 0 then out = self~emit(out, holder[a])
        if which > 0, wordpos(bare, "merge set_union") > 0 then out = self~emit(out, others[b])
        if which = 0, wordpos(bare, "set_union set_intersection") > 0 then out = self~emit(out, holder[a])
        if which <= 0 then a += 1
        if which >= 0 then b += 1
      end
      if bare = "includes" then return yes
      return out
    end
    otherwise raise syntax 93.900 additional (name "- not supported yet")
  end
::method isNumber
  use strict arg cell
  return datatype(cell~value, "N") & (wordpos(cell~type, "bool char short int unsigned long size_t float double") > 0 | wordpos(word(cell~type, 1), "signed unsigned long") > 0)
::method sizeOf                            /* size and alignment, as gcc and clang lay it out for x86-64 */
  use strict arg type
  type = strip(self~boundType(type)); if left(type, 5) = "std::" then type = substr(type, 6)
  if right(type, 1) = "&" then return self~sizeOf(left(type, length(type) - 1))
  if right(type, 1) = "*" | type = "functionptr" | type = "nullptr" then return "8 8"
  if right(type, 1) = "]" then do
    parse var type elem "[" dims; parse value self~sizeOf(elem) with size align .
    do while dims \= ""
      parse var dims dim "]" "[" dims; if \datatype(dim, "W") then raise syntax 93.900 additional ("sizeof" type "- not supported yet"); size = size * dim
    end
    return size align
  end
  at = wordpos(changestr(" ", type, "_"), "bool char signed_char unsigned_char short unsigned_short int unsigned float long unsigned_long long_long double size_t string string_view")
  if at > 0 then return word("1/1 1/1 1/1 1/1 2/2 2/2 4/4 4/4 4/4 8/8 8/8 8/8 8/8 8/8 32/8 16/8", at)~translate(" ", "/")
  if pos("<", type) > 0, \self~classes~hasIndex(left(type, pos("<", type) - 1)) then do
    head = left(type, pos("<", type) - 1); parts = self~typeParts(type)
    at = wordpos(head, "vector deque list map set unordered_map unordered_set unique_ptr shared_ptr weak_ptr function")
    if at > 0 then do
      if head = "unique_ptr", parts~items > 1 then raise syntax 93.900 additional ("sizeof" type "- not supported yet")
      return word("24 80 24 48 48 56 56 8 16 16 32", at) 8
    end
    if head = "pair" then return self~laidOut(.array~of(self~sizeOf(parts[1]), self~sizeOf(parts[2])))
    if head = "optional" then return self~laidOut(.array~of(self~sizeOf(parts[1]), "1 1"))
    if head = "array" then do; parse value self~sizeOf(parts[1]) with size align .; return (size * parts[2]) align; end
    raise syntax 93.900 additional ("sizeof" type "- not supported yet")
  end
  if self~enumTypes~hasIndex(type) then return self~sizeOf(self~enumTypes[type])
  base = left(type, pos("<", type"<") - 1)
  if \self~classes~hasIndex(base) then raise syntax 93.900 additional ("sizeof" type "- not supported yet")
  own = .nil; if pos("<", type) > 0 then own = self~classBindings(type)
  if own \= .nil then do; self~callDepth += 1; self~bindingStack[self~callDepth] = own; end
  made = self~sizeOfClass(base)
  if own \= .nil then self~callDepth -= 1
  return made
::method laidOut                           /* parts one after the other, each at a multiple of its alignment */
  use strict arg parts
  offset = 0; most = 1
  do part over parts
    parse var part size align .
    offset = (offset + align - 1) % align * align + size; most = max(most, align)
  end
  return ((offset + most - 1) % most * most) most
::method sizeOfClass
  use strict arg className
  decl = self~classes[className]; offset = 0; most = 1; bitsLeft = 0; widest = 0; virtual = 0
  do m over decl["members"]
    if m~hasIndex("virtual"), m["virtual"] = 1 then virtual = 1
  end
  if decl["base"] \= "" then do
    if \self~classes~hasIndex(decl["base"]) then raise syntax 93.900 additional ("sizeof of a class made from" decl["base"] "- not supported yet")
    parse value self~sizeOfClass(decl["base"]) with size align used
    if used = 0 then nop
    else do
      if used \= size, \self~isPlainData(decl["base"]) then raise syntax 93.900 additional ("sizeof where a member may lie in the padding of the base - not supported yet")
      offset = size; most = align
    end
    if virtual, \self~hasVirtual(decl["base"]) then raise syntax 93.900 additional ("sizeof of the first virtual class above a base - not supported yet")
  end
  else if virtual then do; offset = 8; most = 8; end
  do m over decl["members"]
    if m["node"] \= "field" then iterate
    if m["static"] = 1 then iterate
    if right(m["type"], 1) = "&" then parse value "8 8" with size align .
    else if right(m["type"], 2) = "[]" then do
      parse value self~sizeOf(left(m["type"], pos("[", m["type"]) - 1)) with size align .
      holder = .CppObject~new(className); if self~callDepth > 0 then holder~typeBindings = self~bindingStack[self~callDepth]
      if m["arraySize"] \= .nil then size = size * self~eval(m["arraySize"], self~globals, holder)~value
      if m~hasIndex("arraySize2"), m["arraySize2"] \= .nil then size = size * self~eval(m["arraySize2"], self~globals, holder)~value
    end
    else parse value self~sizeOf(m["type"]) with size align .
    if m~hasIndex("bits"), m["bits"] > 0 then do
      if m["bits"] <= bitsLeft then do; bitsLeft -= m["bits"]; iterate; end
      bitsLeft = size * 8 - m["bits"]
    end
    else bitsLeft = 0
    most = max(most, align)
    if decl["kind"] = "union" then widest = max(widest, size)
    else offset = (offset + align - 1) % align * align + size
  end
  if decl["kind"] = "union" then offset = widest
  if offset = 0 then return "1 1 0"
  return ((offset + most - 1) % most * most) most offset
::method hasVirtual
  use strict arg className
  do while self~classes~hasIndex(className)
    do m over self~classes[className]["members"]; if m~hasIndex("virtual"), m["virtual"] = 1 then return 1; end
    className = self~classes[className]["base"]
  end
  return 0
::method isPlainData                       /* no constructor, base or virtual: its padding is its own */
  use strict arg className
  decl = self~classes[className]; if decl["base"] \= "" | self~hasVirtual(className) then return 0
  do m over decl["members"]
    if wordpos(m["node"], "ctor dtor deletedctor") > 0 then return 0
    if m["node"] = "field", m["init"] \= .nil then return 0
    if m["node"] = "field", pos("<", m["type"]) > 0 | m["type"] = "string" then return 0
    if m["node"] = "field", self~classes~hasIndex(m["type"]) then do; if \self~isPlainData(m["type"]) then return 0; end
  end
  return 1
::method expireFields
  use strict arg object
  do fieldName over object~fields
    if self~classes~hasIndex(object~className), right(self~fieldType(object~className, fieldName), 1) = "&" then iterate
    object~fields[fieldName]~expired = 1
  end
::method braced                            /* T{a, b, c} of a class with constructors */
  use strict arg type, cells
  if cells~items > 0, self~classes~hasIndex(type) then do m over self~classes[type]["members"]
    if m["node"] \= "ctor" then iterate
    if m["params"]~items = 0 then iterate
    first = strip(m["params"][1]["type"], "T", "&"); if left(first, 5) = "std::" then first = substr(first, 6)
    if left(first, 17) \= "initializer_list<" then iterate
    own = self~classBindings(type); listed = .array~new
    if own \= .nil then do; self~callDepth += 1; self~bindingStack[self~callDepth] = own; end
    do cell over cells; listed~append(self~elementFrom(cell, self~typeParts(first)[1])); end
    if own \= .nil then self~callDepth -= 1
    return self~construct(type, .array~of(.CppValue~new("initlist", listed)))
  end
  return self~construct(type, cells)
::method itemsOf
  use strict arg given
  if given~type = "initlist" then return given~value
  return self~halves(given)
::method containerFrom                     /* a map or a set from its items; the first of equal keys stays */
  use strict arg items, type
  parts = self~typeParts(type); cells = .directory~new; keys = .directory~new
  if pos("map<", type) > 0 then do item over items
    pairCell = self~elementFrom(item, "pair<" || parts[1] || "," || parts[2] || ">")
    keyCell = pairCell~value~fields["first"]; text = keyCell~toString
    if cells~hasIndex(text) then iterate
    cells[text] = pairCell~value~fields["second"]; keys[text] = keyCell
  end
  else do item over items
    item = self~elementFrom(item, parts[1]); if \cells~hasIndex(item~toString) then cells[item~toString] = item
  end
  value = .CppValue~new(type, cells)
  if pos("map<", type) > 0, pos("<", parts[1]) > 0 then value~keyCells = keys
  return value
::method elementFrom                       /* an item of a braced list, as an element of this type */
  use strict arg given, type
  type = strip(self~boundType(type))
  if left(type, 5) = "std::" then type = substr(type, 6)
  listed = given~type = "initlist" | given~type = "pair"
  if pos("<", type) > 0, self~classes~hasIndex(left(type, pos("<", type) - 1)) then do
    if given~value~isA(.CppObject), \listed then return self~store(given, "auto", 1)
    if \self~classes~hasIndex(type) then do                                   /* the class with these arguments */
      plain = self~classes[left(type, pos("<", type) - 1)]
      self~classes[type] = .CppDir~of("node", "class", "kind", plain["kind"], "name", type, "members", plain["members"], "base", plain["base"])
    end
    self~callDepth += 1; self~bindingStack[self~callDepth] = self~classBindings(type)
    if listed then made = self~convert(given, type); else made = self~construct(type, .array~of(given))
    self~callDepth -= 1
    return made
  end
  if left(type, 5) = "pair<" then do
    if given~type \= "initlist", \given~value~isA(.CppObject) then return self~place(given, type)
    parts = self~typeParts(type)
    if given~value~isA(.CppObject), given~category = 1, given~value~fields["first"]~type == self~boundType(parts[1]), given~value~fields["second"]~type == self~boundType(parts[2]) then return given
    if given~value~isA(.CppObject), given~category = 2 then given = .CppValue~new("initlist", .array~of(self~movedView(given~value~fields["first"]), self~movedView(given~value~fields["second"])))
    if given~value~isA(.CppObject), given~category = 0 then given = .CppValue~new("initlist", .array~of(self~named(given~value~fields["first"]), self~named(given~value~fields["second"])))
    if given~type = "initlist" then halves = given~value; else halves = self~halves(given)
    if halves~items \= 2 then raise syntax 93.900 additional ("a pair from" halves~items "values - does not compile")
    made = .CppObject~new("pair")
    made~fields["first"] = self~elementFrom(halves[1], parts[1]); made~fields["second"] = self~elementFrom(halves[2], parts[2])
    return .CppValue~new("pair", made)
  end
  if listed, wordpos(left(type, pos("<", type"<") - 1), "vector deque list array") > 0, pos("<", type) > 0 then do
    if given~type = "initlist" then items = given~value; else items = self~halves(given)
    if left(type, 6) = "array<", items~items = 1, items[1]~type = "initlist" | items[1]~type = "pair" then do
      inside = self~itemsOf(items[1]); elem = self~typeParts(type)[1]
      if inside~items > 0 then if self~isNumber(self~defaultValue(elem)) | inside[1]~type = "initlist" | inside[1]~type = "pair" then items = inside      /* the braces of the array inside */
    end
    made = .array~new; do item over items; made~append(self~elementFrom(item, self~typeParts(type)[1])); end
    if left(type, 6) = "array<" then do while made~items < self~typeParts(type)[2]; made~append(self~defaultValue(self~typeParts(type)[1])); end
    return .CppValue~new(type, made)
  end
  if given~type = "initlist", \self~classes~hasIndex(type) then do
    if left(type, 9) = "optional<" then do
      if given~value~items = 0 then return .CppValue~new(type, .nil)
      return self~convert(self~elementFrom(given~value[1], self~elementType(type)), type)
    end
    if self~isPlainType(type), pos("<", type) = 0 then do
      if given~value~items = 0 then return self~defaultValue(type)
      if given~value~items = 1 then return self~elementFrom(given~value[1], type)
    end
  end
  if left(type, 6) = "tuple<", listed then do
    parts = self~typeParts(type); items = self~itemsOf(given); made = .array~new
    if items~items = 0 then do part over parts; made~append(self~defaultValue(part)); end
    else do
      if items~items \= parts~items then raise syntax 93.900 additional ("a tuple of" parts~items "from" items~items "values - does not compile")
      do ti = 1 to parts~items; made~append(self~elementFrom(items[ti], parts[ti])); end
    end
    return .CppValue~new(type, made)
  end
  if listed, wordpos(left(type, pos("<", type"<") - 1), "map unordered_map set unordered_set") > 0, pos("<", type) > 0 then return self~containerFrom(self~itemsOf(given), type)
  if self~classes~hasIndex(type), listed | \given~value~isA(.CppObject) then return self~convert(given, type)
  if wordpos(type, "bool char short int unsigned long size_t float double string") > 0 | type = "unsigned long" | type = "unsigned char" then return self~convert(given, type)
  return self~store(given, type, 1)
::method zeroed                            /* what lives from the start of the program starts as zero */
  use strict arg cell
  if \cell~isA(.CppValue) then return
  if \cell~initialized then do; cell~initialized = 1; if cell~value == "" & cell~type \= "string" then cell~value = 0; end
  if cell~value~isA(.Array) then do elem over cell~value; self~zeroed(elem); end
  else if cell~value~isA(.CppObject) then do name over cell~value~fields; if self~classes~hasIndex(cell~value~className) then if self~hasConstructor(cell~value~className) then iterate; self~zeroed(cell~value~fields[name]); end
::method cellOf
  use strict arg name, scope, thisObject
  at = self~placeOf(name, scope, thisObject)
  if at = .nil then return .nil
  return at["holder"][at["key"]]
::method readable                          /* the cell of a name, if it may be read now */
  use strict arg value, name, node, field = 0                  /* a member lives as long as its object */
  if self~modifiedNames~hasIndex(name) then raise syntax 93.900 additional ("unsequenced read of modified" name "- UB refused")
  if value~partial then raise syntax 93.900 additional ("partially initialized read of" name "- UB refused")
  if value~expired, \field then raise syntax 93.900 additional ("expired cell read - UB refused")
  if \value~initialized then raise syntax 93.900 additional ("uninitialized read of" name "- UB refused")
  if self~recording then do
    readLine = self~currentLine
    if node~hasIndex("line") then readLine = node["line"]
    self~readLedger~append(.CppDir~of("step", self~steps, "where", name, "line", readLine, "value", value~toString))
  end
  return value
::method arrowed                           /* what x-> means where x has an operator-> */
  use strict arg node, object
  if \node~hasIndex("arrow") then return object
  if \node["arrow"] then return object
  do while object~value~isA(.CppObject), right(object~type, 1) \= "*"
    m = self~findMethod(object~value~className, "operator->", 0)
    if m = .nil then return object
    object = self~invoke(m, .array~new, object~value)
  end
  return object
::method defineEnum
  use strict arg decl, target, prefix, scope
  known = .CppScope~new(scope); last = -1; type = decl["name"]
  if type \= "int" then self~enumTypes[type] = decl["under"]
  do entry over decl["values"]
    if entry["expr"] = .nil then last += 1
    else do
      made = self~eval(entry["expr"], known, .nil)
      if \datatype(made~value, "W") then raise syntax 93.900 additional ("the value of the enumerator" entry["name"] "is not a whole constant - refused")
      last = made~value
    end
    known~define(entry["name"], .CppValue~new(type, last))
    if \decl["scoped"] then target~define(prefix || entry["name"], .CppValue~new(type, last))
    if type \= "int" then do
      target~define(prefix || type || "::" || entry["name"], .CppValue~new(type, last))
      if prefix \= "" then target~define(type || "::" || entry["name"], .CppValue~new(type, last))
    end
  end
::method evalFold
  use strict arg node, scope, thisObject
  names = .directory~new; count = 0
  if self~hasPack(node["left"], scope) then pack = node["left"]; else pack = node["right"]
  self~packNames(pack, scope, names)
  if names~items = 0 then raise syntax 93.900 additional ("... without a pack - refused")
  do packName over names; count = names[packName]~value~items; end
  other = .nil; if node["left"] \= .nil, node["right"] \= .nil then other = node["right"]; if other == pack then other = node["left"]
  op = node["op"]; forward = node["style"] = "left" | (other \= .nil & other == node["left"])
  steps = .array~new                                                             /* the operands, as they are read */
  if other \= .nil, forward then steps~append(0)
  do pi = 1 to count; steps~append(pi); end
  if other \= .nil, \forward then steps~append(0)
  if steps~items = 0 then select
    when op = "&&" then return .CppValue~new("bool", 1)
    when op = "||" then return .CppValue~new("bool", 0)
    when op = "," then return .CppValue~new("void", 0)
    otherwise raise syntax 93.900 additional ("a fold of" op "over nothing - does not compile")
  end
  cells = .array~new
  do which over steps
    self~modifiedNames = .directory~new
    if which = 0 then cell = self~eval(other, scope, thisObject)
    else do
      inner = .CppScope~new(scope)
      do packName over names; inner~vars[packName] = names[packName]~value[which]; inner~refs[packName] = 1; end
      cell = self~eval(pack, inner, thisObject)
    end
    if op = "&&" | op = "||" then do
      truth = self~truthOf(cell)
      if truth = (op = "||") then return .CppValue~new("bool", truth)
      cells = .array~of(.CppValue~new("bool", truth)); iterate
    end
    if forward, op \= ",", cells~items > 0 then cells = .array~of(self~combine(op, cells[1], cell, scope, thisObject))
    else if op = "," then cells = .array~of(cell)
    else cells~append(cell)
  end
  made = cells[cells~items]
  do ci = cells~items - 1 to 1 by -1; made = self~combine(op, cells[ci], made, scope, thisObject); end
  return made
::method hasPack
  use strict arg node, scope
  if node = .nil then return 0
  names = .directory~new; self~packNames(node, scope, names)
  return names~items > 0
::method combine
  use strict arg op, a, b, scope, thisObject
  return self~evalBinary(.CppDir~of("node", "binary", "op", op, "left", .CppDir~of("node", "cell", "cell", a), "right", .CppDir~of("node", "cell", "cell", b)), scope, thisObject)
::method roundBinary
  use strict arg x, bits = 53
  return cppNearest(x, bits)
::method convert
  expose classes
  use strict arg value, type
  numeric digits 40
  type = self~boundType(type)
  if left(type, 5) = "auto*" then type = value~type
  if left(type, 5) = "pair<", value~value~isA(.CppObject) | value~type = "initlist" then return self~elementFrom(value, type)
  if type = "string", value~type = "char*" then do
    if value~value = .nil then raise syntax 93.900 additional ("std::string from a null pointer - UB refused")
    return .CppValue~new("string", value~toString)
  end
  if right(type, 1) = "*", value~type = "string" then do
    charCells = .array~new
    do ci = 1 to length(value~value)
      charCells~append(.CppValue~new("char", self~signedByte(substr(value~value, ci, 1))))
    end
    charCells~append(.CppValue~new("char", 0))
    return .CppValue~new(type, .CppDir~of("holder", charCells, "key", 1))
  end
  if right(type, 1) = "*", right(value~type, 2) = "[]", value~value~isA(.Array) then ,
    return .CppValue~new(type, .CppDir~of("holder", value~value, "key", 1))
  if left(type, 7) = "vector<", (value~type = "pair" | value~type = "initlist") then do
    if value~value~isA(.CppObject) then given = .array~of(value~value~fields["first"], value~value~fields["second"]); else given = value~value
    made = .array~new; do item over given; made~append(self~elementFrom(item, self~elementType(type))); end
    return .CppValue~new(type, made)
  end
  if classes~hasIndex(type), value~type = "pair", self~hasConstructor(type) then return self~braced(type, .array~of(value~value~fields["first"], value~value~fields["second"]))
  if classes~hasIndex(type), value~type = "pair" then do
    aggObject = self~construct(type, .array~new)
    pairValues = .array~of(value~value~fields["first"], value~value~fields["second"])
    fieldIndex = 1
    do m over classes[type]["members"]
      if m["node"] = "field", m["static"] \= 1, fieldIndex <= pairValues~items then do
        aggObject~value~fields[m["name"]] = self~memberValue(pairValues[fieldIndex], m["type"])
        aggObject~value~fields[m["name"]]~initialized = 1
        fieldIndex += 1
      end
    end
    return aggObject
  end
  if classes~hasIndex(type), value~type = "initlist" then do
    if self~hasConstructor(type) then return self~braced(type, value~value)
    aggObject = self~construct(type, .array~new)
    fieldIndex = 1
    do m over classes[type]["members"]
      if m["node"] = "field", m["static"] \= 1, fieldIndex <= value~value~items then do
        aggObject~value~fields[m["name"]] = self~memberValue(value~value[fieldIndex], m["type"])
        aggObject~value~fields[m["name"]]~initialized = 1
        fieldIndex += 1
      end
    end
    return aggObject
  end
  if classes~hasIndex(type), value~value~isA(.CppObject) then do
    if self~classIsA(value~value~className, type) | self~hasConstructor(type) then return self~construct(type, .array~of(value))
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
  if left(type, 8) = "variant<" | type = "any" then return .CppValue~new(type, self~store(value, "auto"))
  if classes~hasIndex(type), \value~value~isA(.CppObject), self~hasConstructor(type) then return self~construct(type, .array~of(value))
  if left(type, 5) = "span<" then return .CppValue~new(type, value~value)
  if self~isSmart(type), \self~isSmart(value~type), left(value~type, 9) \= "weak_ptr<" then do          /* the pointer gets an owner */
    if value~value = .nil | \value~value~isA(.Directory) then return .CppValue~new(type, .nil)
    return .CppValue~new(type, .CppDir~of("holder", value~value["holder"], "key", value~value["key"], "refcount", .array~of(1)))
  end
  if left(type, 9) = "weak_ptr<" then return .CppValue~new(type, value~value)
  if left(type, 9) = "expected<" then return .CppValue~new(type, self~store(value, "auto"))
  if left(type, 9) = "optional<" then do
    if value~value = .nil then return .CppValue~new(type, .nil)
    if self~isBox(value~type), value~type \= "any" then return self~place(value, type)
    return .CppValue~new(type, self~store(value, self~elementType(type)))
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
  if value~value~isA(.CppObject), wordpos(type, "bool int long double float char unsigned string size_t") > 0 then do
    m = self~findMethod(value~value~className, "operator" type, 0)
    if m \= .nil then return self~invoke(m, .array~new, value~value)
    if self~classes~hasIndex(value~value~className) then raise syntax 93.900 additional ("class" value~value~className "has no operator" type "- refused")
  end
  if value~value~isA(.CppObject) then return value
  if value~value~isA(.Directory) then do
    if type = "bool" then return .CppValue~new("bool", 1)
    return value
  end
  if value~type = "double" | value~type = "float", wordpos(type, "char short int long unsigned size_t") > 0 | wordpos(word(type, 1), "signed unsigned long") > 0 then do
    if \self~fitsWhole(value~value, type) then raise syntax 93.900 additional (value~type cppGeneral(value~value, 6) "does not fit" type "- UB refused")
  end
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
    raw = value~value; if value~type = "char", \datatype(raw, "N") then raw = c2d(raw)
    if type = "float" then return .CppValue~new("float", cppNearest(raw, 24))
    return .CppValue~new("double", cppNearest(raw, 53))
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
    self~bindTemplate(decl, args)
    return self~invoke(decl, args, .nil)
  end
  do fnKey over functions
    do candidate over functions[fnKey]
      if candidate["name"] = name, candidate["params"]~items >= args~items then do
        defaultsOk = 1
        do pi = args~items + 1 to candidate["params"]~items
          if candidate["params"][pi]["default"] = .nil then defaultsOk = 0
        end
        if defaultsOk then do; self~bindTemplate(candidate, args); return self~invoke(candidate, args, .nil); end
      end
    end
  end
  /* try std:: prefix variants */
  key2 = "std::" || key
  if functions~hasIndex(key2) then return self~invoke(functions[key2][1], args, .nil)
  do fkey over functions
    parse var fkey fnName "/" .
    if fnName = name then do
      decl = functions[fkey][1]
      do p over decl["params"]
        if p["type"] = "pack", decl["params"]~items - 1 <= args~items then do; self~bindTemplate(decl, args); return self~invoke(decl, args, .nil); end
      end
    end
  end
  if name = "iota" | name = "std::iota", args~items = 3, args[1]~type = "iterator" then do
    nextValue = args[3]~value; holder = args[1]~value["holder"]
    do ii = args[1]~value["key"] to args[2]~value["key"] - 1
      holder[ii]~value = nextValue; holder[ii]~initialized = 1; nextValue += 1
    end
    return .CppValue~new("void", 0)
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
  if decl~hasIndex("templateParams"), decl["node"] \= "function" then do
    kept = self~pendingBindings; self~pendingBindings = .nil
    self~bindTemplate(decl, args)
    if kept \= .nil then do; if self~pendingBindings = .nil then self~pendingBindings = kept; else do key over kept; if \self~pendingBindings~hasIndex(key) then self~pendingBindings[key] = kept[key]; end; end
  end
  bindingsNow = self~pendingBindings
  if bindingsNow \= .nil, thisObject~isA(.CppObject), thisObject~typeBindings \= .nil then do key over thisObject~typeBindings
    if \bindingsNow~hasIndex(key) then bindingsNow[key] = thisObject~typeBindings[key]
  end
  if bindingsNow = .nil, thisObject \= .nil then do
    if thisObject~isA(.CppObject) then bindingsNow = thisObject~typeBindings
  end
  self~bindingStack[callDepth] = bindingsNow
  self~pendingBindings = .nil
  methodStack~append(decl["name"])
  if decl~hasIndex("closure") then scope = .CppScope~new(decl["closure"]); else scope = .CppScope~new(globals)
  self~frameScopes~append(.CppDir~of("function", decl["name"], "scope", scope))
  params = decl["params"]
  savedReturnType = self~returnType; savedReturnName = self~returnName
  self~returnType = "void"; self~returnName = ""
  if decl~hasIndex("type") then self~returnType = self~boundType(decl["type"])
  if decl~hasIndex("type"), right(decl["type"], 1) \= "&" then self~returnName = self~builtInPlace(decl)
  do i = 1 to params~items
    p = params[i]
    if i <= args~items then value = args[i]
    else if p["default"] \= .nil then value = self~eval(p["default"], scope, thisObject)
    else value = self~defaultValue(p["type"])
    if p["type"] = "explicitthis" then value = .CppValue~new("object", thisObject)
    else if p["type"] = "pack" then do
      pack = .array~new
      do ai = i to args~items
        pack~append(self~place(args[ai], "auto"))
      end
      value = .CppValue~new("pack", pack)
    end
    else if right(p["type"], 1) = "*" then value = self~convert(value, p["type"])
    else if right(p["type"], 1) \= "&" then do
      value = self~place(value, p["type"])
      if self~owns(value) then do        /* g++ and clang++ end it with the caller's full expression */
        value~temporary = 1; self~temps~append(value)
      end
    end
    else value = self~boundAs(value, p["type"])
    if p["name"] \= "" then scope~define(p["name"], value)
    if p["name"] \= "" then do; if p["const"] = 1 then scope~consts[p["name"]] = 1; if p["pointsConst"] = 1 then scope~consts["*" || p["name"]] = 1; end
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
    if \delegated then thisObject~built = .array~of(baseName)
    itemFor = .directory~new
    if decl~hasIndex("initList") then do initItem over decl["initList"]; itemFor[initItem["field"]] = initItem; end
    order = .array~new
    if delegated then order~append(own)
    else if self~classes~hasIndex(own) then do m over self~classes[own]["members"]
      if m["node"] = "field", \(m~hasIndex("static") & m["static"]) then order~append(m["name"])
    end
    memberMark = self~temps~items
    do field over order
      self~modifiedNames = .directory~new             /* each is a full expression */
      if \itemFor~hasIndex(field) then do
        type = self~fieldType(own, field); plain = 1
        do m over self~classes[own]["members"]; if m["node"] = "field", m["name"] = field, m["init"] \= .nil then plain = 0; end
        if plain, self~classes~hasIndex(type) then self~initialise(type, .array~new, thisObject~fields[field]~value)
        thisObject~built~append(thisObject~fields[field])
        iterate
      end
      initItem = itemFor[field]
      itemArgs = self~evalArgs(self~flatArgs(initItem["expr"]), scope, thisObject)
      if field = own then do; self~initialise(own, itemArgs, thisObject); iterate; end
      type = self~fieldType(own, field)
      select
        when self~classes~hasIndex(type) then do
          if itemArgs~items = 1, itemArgs[1]~value~isA(.CppObject) then made = self~place(itemArgs[1], type)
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
      thisObject~built~append(made)
      self~endTemporaries(memberMark)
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
  savedConst = self~thisConst; if decl["node"] \= "function" then self~thisConst = (decl["const"] = 1); else if \decl~hasIndex("closure") then self~thisConst = 0
  signal = self~execBlock(decl["body"], scope, thisObject)
  self~thisConst = savedConst
  gives = self~returnType; if \decl~hasIndex("type") then gives = "void"
  self~returnType = savedReturnType; self~returnName = savedReturnName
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
  methodStack~delete(methodStack~items)
  callDepth -= 1
  if signal["kind"] = "return" then do
    if decl~hasIndex("type"), right(decl["type"], 1) = "&", signal["value"] \= .nil, signal["value"]~dangling then ,
      raise syntax 93.900 additional ("dangling reference return - UB refused")
    if decl~hasIndex("type"), signal["value"] \= .nil, signal["value"]~type = "initlist" | (signal["value"]~type = "pair" & (left(gives, 5) = "pair<" | left(gives, 4) \= "pair")), gives \= "auto" then ,
      return self~fresh(self~elementFrom(signal["value"], gives))
    if decl~hasIndex("type"), right(decl["type"], 1) = "&", signal["value"] \= .nil then return signal["value"]
    if decl~hasIndex("type"), signal["value"] \= .nil then do
      given = signal["value"]
      if given~category = 1, self~owns(given) | given~value~isA(.CppObject) then return self~fresh(given)
      given = self~convert(given, gives)
      if self~owns(given) | given~value~isA(.CppObject) then return self~fresh(given)
      return given
    end
    if signal["value"] = .nil then return self~defaultValue(gives)
    return signal["value"]
  end
  if decl~hasIndex("type"), decl["type"] \= "void", decl["type"] \= "auto", decl["name"] \= "main" then ,
    raise syntax 93.900 additional ("missing return in" decl["name"] "- undefined behaviour refused")
  if decl~hasIndex("type") then return self~defaultValue(gives)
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
      thrown = signal["value"]
      byValue = right(strip(c["type"]), 1) \= "&" & thrown~value~isA(.CppObject) & self~classes~hasIndex(catchTypeClean)
      if c["name"] \= "" then do
        if byValue then child~define(c["name"], self~place(thrown, catchTypeClean))
        else child~define(c["name"], thrown)
      end
      signal on syntax name handlerThrows
      signal = self~execBlock(c["body"], child, thisObject)
      signal off syntax
      if byValue, c["name"] \= "" then self~endValue(child~vars[c["name"]])
      if \(signal["kind"] = "throw" & signal["value"] == thrown) then self~endValue(thrown)      /* the exception object ends with its handler */
      return signal
    end
  end
  return signal
  handlerThrows:
    if pos("CPP_THROW", condition("O")~message) = 0 then raise propagate
    if byValue, c["name"] \= "" then self~endValue(child~vars[c["name"]])
    if \(self~pendingThrow == thrown) then self~endValue(thrown)
    raise syntax 93.900 additional ("CPP_THROW")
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
  if args~items = 2, \args[1]~value~isA(.CppValue) then do; if right(args[1]~type, 1) = "*" | right(args[1]~type, 2) = "[]" then do; args[1] = self~asIterator(args[1]); args[2] = self~asIterator(args[2]); end; end
  first = args[1]
  if first~value~isA(.Array) then return self~place(first, type)
  if first~value~isA(.Directory), args~items > 1 then do
    if args[2]~value~isA(.Directory) then do i = first~value["key"] to args[2]~value["key"] - 1; items~append(self~place(first~value["holder"][i], "auto")); end
    return .CppValue~new(type, items)
  end
  do first~value
    if args~items > 1 then items~append(self~place(self~named(args[2]), elem)); else items~append(self~defaultValue(elem))
  end
  return .CppValue~new(type, items)
::method mapPairs                          /* a map as pairs, in the order of its keys; second is the value itself */
  use strict arg object
  keyType = substr(object~type, pos("<", object~type) + 1); if pos(",", keyType) > 0 then keyType = left(keyType, pos(",", keyType) - 1); else keyType = "int"
  if left(object~type, 4) = "map<" | left(object~type, 14) = "unordered_map<" then do
    keyType = self~keyTypeOf(object)
    if self~classes~hasIndex(keyType) | wordpos(keyType, "double float") > 0 then raise syntax 93.900 additional ("the order of a map with a key of type" keyType "- not supported yet")
    if pos("<", keyType) > 0 then return self~pairsByCell(object)
  end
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
  if left(object~type, 4) = "map<" then do
    compare = self~orderOf(object, 3)
    if compare \= .nil then do
      if compare~type \= "comparator" then raise syntax 93.900 additional ("a map with a comparison of its own - not supported yet")
      turned = .array~new; do ki = keys~items to 1 by -1; turned~append(keys[ki]); end; keys = turned
    end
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
  if node~hasIndex("templateArgs") then values = self~templateArgsOf(node["templateArgs"], scope, .nil)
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
  use strict arg object, dtorClass = (object~className)
  whole = (dtorClass = object~className)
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
  if whole then object~ended = 1
::method endValue                          /* a variable, member or element goes */
  use strict arg cell
  if \cell~isA(.CppValue) then return
  if left(cell~type, 9) = "weak_ptr<" then return
  if cell~value~isA(.CppObject) then do
    if cell~value~className = "pair", \self~classes~hasIndex("pair") then do
      do half over .array~of("second", "first"); if cell~value~fields~hasIndex(half) then self~endValue(cell~value~fields[half]); end
      return
    end
    self~destroyObject(cell~value); return
  end
  if cell~value~isA(.CppValue), left(cell~type, 9) = "optional<" | left(cell~type, 8) = "variant<" | cell~type = "any" then do; self~endValue(cell~value); return; end
  if cell~value~isA(.Directory), left(cell~type, 4) = "map<" then do
    pairs = self~mapPairs(cell)                              /* libstdc++ frees its tree from the greatest key down */
    do pi = pairs~items to 1 by -1; self~endValue(pairs[pi]~value~fields["second"]); end
    return
  end
  if cell~value~isA(.CppValue), left(cell~type, 9) = "function<" then do; self~endValue(cell~value); return; end
  if cell~type = "lambda", cell~value~isA(.Directory), cell~value~hasIndex("ownCaptures") then do
    owned = cell~value["ownCaptures"]
    do oi = owned~items to 1 by -1; self~endValue(owned[oi]); end
    return
  end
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
  old = object~value; new = .array~new; elemType = self~elementType(object~type)
  if \self~classes~hasIndex(elemType) then do
    do cell over old; new~append(cell~copy); end
    do cell over old; cell~expired = 1; end
    object~value = new
    return
  end
  /* a move that cannot throw is used, and each old one ends at once; otherwise all are copied first */
  moves = self~movesSafely(elemType, 1); oneByOne = self~movesSafely(elemType, 0)
  do cell over old
    if moves then new~append(self~construct(elemType, .array~of(self~movedView(cell))))
    else new~append(self~construct(elemType, .array~of(cell)))
    if oneByOne then do; self~endValue(cell); cell~expired = 1; end
  end
  if \oneByOne then do cell over old; self~endValue(cell); cell~expired = 1; end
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
  blockMark = self~temps~items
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
    else if returned~category = 1 then returnIsLocal = 0                 /* already an object of its own */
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
    if cell~isA(.CppValue) then if cell~isStatic then iterate
    if returned \= .nil, returned~isA(.CppValue), returned~category = 1, cell == returned then iterate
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
            self~expireFields(elem~value)
          end
        end
      end
      if cell~value~isA(.CppObject) then do
        self~expireFields(cell~value)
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
    self~endTemporaries(blockMark)
    do li = child~order~items to 1 by -1
      localName = child~order[li]
      if child~refs~hasIndex(localName) then iterate
      localCell = child~vars[localName]
      if localCell~isA(.CppValue), \localCell~isStatic then do
        self~endValue(localCell)
        if localCell~value~isA(.CppObject) then localCell~expired = 1
      end
    end
    raise syntax 93.900 additional ("CPP_THROW")
::method exec                              /* temporaries end with the statement that made them */
  use strict arg stmt, scope, thisObject
  mark = self~temps~items
  signal = self~execStatement(stmt, scope, thisObject)
  if self~temps~items > mark then self~endTemporaries(mark)
  return signal
::method condition                         /* the value of a condition; its temporaries end before what follows */
  use strict arg node, scope, thisObject
  mark = self~temps~items
  self~modifiedNames = .directory~new
  truth = self~truthOf(self~eval(node, scope, thisObject))
  if self~temps~items > mark then self~endTemporaries(mark)
  return truth
::method execStatement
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
      if stmt["static"] = 1 then do
        staticKey = stmt~identityHash":"stmt["name"]
        if self~callDepth > 0 then if self~bindingStack[self~callDepth] \= .nil then do key over self~bindingStack[self~callDepth]~allIndexes~sort; staticKey ||= ";" || key"="self~bindingStack[self~callDepth][key]; end
        if self~statics~hasIndex(staticKey) then do
          scope~define(stmt["name"], self~statics[staticKey]); if stmt["const"] = 1 then scope~consts[stmt["name"]] = 1
          return .CppDir~of("kind", "normal")
        end
      end
      ownType = self~boundType(stmt["type"])
      if ownType \== stmt["type"] then do; plain = stmt; stmt = .CppDir~of; do key over plain; stmt[key] = plain[key]; end; stmt["type"] = ownType; end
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
          if args~items >= 2, args[1]~type = "iterator" then value = self~textOf(args[1], args[2])
          else if args~items >= 2 then value = self~textFrom(args)
          else value = self~place(args[1], "string")
        end
        else if stmt["type"] = "ofstream" | stmt["type"] = "ifstream" | stmt["type"] = "fstream" then do
          value = .CppValue~new(stmt["type"], args[1]~toString)
          if stmt["type"] = "ofstream" then self~dummyFiles[args[1]~toString] = ""
        end
        else if left(stmt["type"], 11) = "unique_ptr<" | left(stmt["type"], 11) = "shared_ptr<" then do
          if args~items = 0 then value = self~defaultValue(stmt["type"])
          else if self~isSmart(args[1]~type) then value = self~place(args[1], stmt["type"])
          else value = self~place(args[1], stmt["type"])
        end
        else if left(stmt["type"], 7) = "vector<" | left(stmt["type"], 6) = "deque<" then do
          value = self~buildVector(stmt["type"], args)
        end
        else value = self~construct(stmt["type"], args)
      end
      else if pos("<", stmt["type"]) > 0, pos(right(stmt["type"], 1), "*&]") = 0, self~classes~hasIndex(left(stmt["type"], pos("<", stmt["type"]) - 1)) then do
        baseClass = left(stmt["type"], pos("<", stmt["type"]) - 1)
        if stmt["init"] = .nil then do
          self~givenBindings = self~classBindings(stmt["type"])
          value = self~construct(baseClass, .array~new)
          value~type = stmt["type"]
          value~value~typeBindings = self~classBindings(stmt["type"])
        end
        else do
          given = self~eval(stmt["init"], scope, thisObject)
          if stmt["init"]["node"] = "initlist", stmt["init"]["items"]~items = 0 then value = self~construct(stmt["type"], .array~new)
          else if given~value~isA(.CppObject), given~type \= "pair", left(given~value~className, pos("<", given~value~className"<") - 1) = baseClass then value = self~place(given, "auto")
          else value = self~elementFrom(given, stmt["type"])
        end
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
        if stmt["init"]["node"] = "initlist", wordpos(left(stmt["type"], pos("<", stmt["type"]"<") - 1), "array pair tuple") > 0 then value = self~elementFrom(self~eval(stmt["init"], scope, thisObject), stmt["type"])
        else if stmt["init"]["node"] = "initlist", (left(stmt["type"], 7) = "vector<" | left(stmt["type"], 15) = "inplace_vector<" | left(stmt["type"], 5) = "simd<" | left(stmt["type"], 6) = "deque<" | left(stmt["type"], 6) = "array<") then do
          items = .array~new
          do itemNode over stmt["init"]["items"]
            elemValue = self~elementFrom(self~eval(itemNode, scope, thisObject), self~typeParts(stmt["type"])[1])
            items~append(elemValue)
          end
          if left(stmt["type"], 6) = "array<" then do
            parse value stmt["type"] with "array<" . "," arrayCount ">"
            do while items~items < arrayCount
              items~append(self~defaultValue(self~typeParts(stmt["type"])[1]))
            end
          end
          value = .CppValue~new(stmt["type"], items)
        end
        else if stmt["init"]["node"] = "initlist" then do
          if self~hasConstructor(stmt["type"]) then do
            itemArgs = .array~new; do item over stmt["init"]["items"]; itemArgs~append(self~eval(item, scope, thisObject)); end
            value = self~braced(stmt["type"], itemArgs)
          end
          else if self~classes~hasIndex(stmt["type"]) then do
            value = self~construct(stmt["type"], .array~new)
            fieldIndex = 1
            decl = self~classes[stmt["type"]]
            fieldNames = .array~new
            do m over decl["members"]
              if m["node"] = "field", m["static"] \= 1 then fieldNames~append(m["name"])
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
            if items~items = 0 then value = self~defaultValue(stmt["type"])
            else if left(stmt["type"], 7) = "atomic<" then ,
              value = .CppValue~new(stmt["type"], items[1])
            else if left(stmt["type"], 7) = "bitset<" then ,
              value = .CppValue~new(stmt["type"], items[1]~value)
            else if left(stmt["type"], 4) = "map<" | left(stmt["type"], 14) = "unordered_map<" then do
              value = self~containerFrom(items, stmt["type"])
            end
            else if left(stmt["type"], 14) = "unordered_set<" | left(stmt["type"], 4) = "set<" then do
              value = self~containerFrom(items, stmt["type"])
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
              else items~append(self~place(self~eval(itemNode, scope, thisObject), elemType))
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
          if left(stmt["type"], 9) = "function<", stmt["init"]["node"] = "lambda" then do      /* it may call itself: [&f] */
            ahead = .CppValue~new(stmt["type"], .nil)
            scope~define(stmt["name"], ahead)
            ahead~value = self~place(self~eval(stmt["init"], scope, thisObject), stmt["type"])~value
            return .CppDir~of("kind", "normal")
          end
          initValue = self~eval(stmt["init"], scope, thisObject)
          if right(stmt["type"], 1) = "&" then do
            extended = (initValue~category = 1)                                  /* only a reference to the temporary itself keeps it alive */
            value = self~bound(initValue)
            if extended then value~temporary = 0
            else if value~value~isA(.CppObject) | self~isSmart(value~type) then scope~refs[stmt["name"]] = strip(strip(stmt["type"], "T", "&"))
          end
          else value = self~place(initValue, stmt["type"])
        end
      end
      else do
        value = self~defaultValue(stmt["type"])
        if wordpos(stmt["type"], "int long double float bool char size_t unsigned") > 0 then value~initialized = 0
      end
      if stmt~hasIndex("static"), stmt["static"] then do
        value~isStatic = 1
        value~initialized = 1
        if value~value~isA(.Array) then do
          do elem over value~value
            elem~initialized = 1
            elem~isStatic = 1
          end
        end
        self~statics[staticKey] = value; self~zeroed(value)
        self~lasting~append(value)
      end
      if stmt~hasIndex("const") then value~isConst = stmt["const"]
      scope~define(stmt["name"], value)
      if stmt["const"] = 1 then scope~consts[stmt["name"]] = 1
      if stmt["pointsConst"] = 1 then scope~consts["*" || stmt["name"]] = 1
      if right(stmt["type"], 1) = "&", self~isReference(stmt["init"]) then scope~refs[stmt["name"]] = strip(strip(left(stmt["type"], length(stmt["type"]) - 1), "T", "&"))
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "enumdecl" then do
      self~defineEnum(stmt, scope, "", scope)
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "structured" then do
      value = self~eval(stmt["init"], scope, thisObject)
      do i = 1 to stmt["names"]~items
        if value~value~isA(.CppObject), self~classes~hasIndex(value~value~className) then do
          names = self~memberNames(value~value~className)
          if names~items \= stmt["names"]~items then raise syntax 93.900 additional ("auto [..] needs" names~items "names - does not compile")
          scope~define(stmt["names"][i], self~place(value~value~fields[names[i]], "auto"))
        end
        else if value~value~isA(.CppObject) then do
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
      if self~condition(stmt["cond"], ifScope, thisObject) then return self~exec(stmt["then"], ifScope, thisObject)
      if stmt["else"] \= .nil then return self~exec(stmt["else"], ifScope, thisObject)
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "while" then do
      do while self~condition(stmt["cond"], scope, thisObject)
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
        if signal["kind"] = "return" | signal["kind"] = "throw" | signal["kind"] = "goto" then return signal
        if \self~condition(stmt["cond"], scope, thisObject) then leave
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
        if stmt["cond"] \= .nil then do; if \self~condition(stmt["cond"], child, thisObject) then leave; end
        signal = self~exec(stmt["body"], child, thisObject)
        if signal["kind"] = "break" then leave
        if signal["kind"] = "return" | signal["kind"] = "throw" | signal["kind"] = "goto" then return signal
        if stmt["step"] \= .nil then do
          stepMark = self~temps~items
          self~evalFresh(stmt["step"], child, thisObject)
          self~endTemporaries(stepMark)
        end
        steps += 1
        if steps > stepLimit then raise syntax 93.900 additional ("step limit in for")
      end
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "rangefor" then do
      if stmt["range"]["node"] = "initlist" then do                             /* for (int x : {1, 2}) */
        listed = .array~new
        do itemNode over stmt["range"]["items"]; listed~append(self~eval(itemNode, scope, thisObject)); end
        range = .CppValue~new("initlist", listed)
      end
      else range = self~eval(stmt["range"], scope, thisObject)
      if range~value~isA(.CppObject), self~classes~hasIndex(range~value~className) then return self~rangeOver(stmt, range, scope, thisObject)
      items = range~value
      if left(range~type, 4) = "map<" | left(range~type, 14) = "unordered_map<" then do
        items = self~mapPairs(range)
      end
      if left(range~type, 4) = "set<" | left(range~type, 14) = "unordered_set<" then do
        items = self~setInOrder(range)
      end
      if range~type = "string" then do
        items = self~charsOf(range)
      end
      do item over items
        child = .CppScope~new(scope)
        rangeItem = item
        if item~expired then raise syntax 93.900 additional ("the loop reads an element that is gone - UB refused")
        if stmt~hasIndex("bindNames") then do
          own = right(stmt["type"], 1) \= "&"
          if own then rangeItem = self~place(item, "auto")
          parts = self~boundParts(rangeItem, stmt["bindNames"]~items)
          do bi = 1 to parts~items; child~define(stmt["bindNames"][bi], parts[bi]); if \own then child~refs[stmt["bindNames"][bi]] = "auto"; end
        end
        else if right(stmt["type"], 1) = "&" then do; child~define(stmt["name"], item); child~refs[stmt["name"]] = "auto"; end
        else do
          rangeItem = self~place(item, strip(stmt["type"])); child~define(stmt["name"], rangeItem)
        end
        signal = self~exec(stmt["body"], child, thisObject)
        if \(rangeItem == item) then self~endValue(rangeItem)
        if signal["kind"] = "break" then leave
        if signal["kind"] = "return" | signal["kind"] = "throw" | signal["kind"] = "goto" then return signal
      end
      return .CppDir~of("kind", "normal")
    end
    when stmt["node"] = "throw" then do
      value = self~currentException
      if value = .nil then value = .CppValue~new("string", "throw")
      if stmt["expr"] \= .nil then do
        value = self~eval(stmt["expr"], scope, thisObject)
        thrownLiteral = value~isLiteral
        value = self~place(value, "auto")
        value~isLiteral = thrownLiteral; value~category = 0; value~temporary = 0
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
      if stmt["expr"] \= .nil then do
        if right(self~returnType, 1) = "&", right(self~returnType, 2) \= "&&", wordpos(stmt["expr"]["node"], "index member") > 0 then do    /* a place, that may be written first */
          at = self~lvalue(stmt["expr"], scope, thisObject)
          value = at["holder"][at["key"]]
          if value = .nil then value = self~eval(stmt["expr"], scope, thisObject)
          else if value~expired then raise syntax 93.900 additional ("a reference to what is gone - UB refused")
        end
        else value = self~eval(stmt["expr"], scope, thisObject)
      end
      if stmt["expr"] \= .nil, right(self~returnType, 1) \= "&" then value = self~returned(value, stmt["expr"], scope)
      return .CppDir~of("kind", "return", "value", value)
    end
    when stmt["node"] = "break" then return .CppDir~of("kind", "break")
    when stmt["node"] = "continue" then return .CppDir~of("kind", "continue")
    when stmt["node"] = "switch" then do
      switchMark = self~temps~items
      value = self~eval(stmt["expr"], scope, thisObject)
      self~endTemporaries(switchMark)
      chosen = 0; other = 0
      do ci = 1 to stmt["cases"]~items while chosen = 0
        case = stmt["cases"][ci]
        if case["value"] = .nil then other = ci
        else if self~eval(case["value"], scope, thisObject)~value = value~value then chosen = ci
      end
      if chosen = 0 then chosen = other
      if chosen > 0 then do ci = chosen to stmt["cases"]~items
        case = stmt["cases"][ci]
        do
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
    if node["node"] = "expand" then do
      names = .directory~new; self~packNames(node["expr"], scope, names)
      if names~items = 0 then raise syntax 93.900 additional ("... without a pack - refused")
      count = -1
      do packName over names; if count = -1 | names[packName]~value~items < count then count = names[packName]~value~items; end
      do pi = 1 to count
        inner = .CppScope~new(scope)
        do packName over names
          inner~vars[packName] = names[packName]~value[pi]
          inner~refs[packName] = 1
        end
        value = self~eval(node["expr"], inner, thisObject)
        args~append(value)
      end
      iterate
    end
    value = self~eval(node, scope, thisObject)
    if value~category = 0, self~isRvalue(node, value) then value~category = 1
    args~append(value)
  end
  return args
::method lvalue
  /* returns directory with get/set via holder object + key */
  use strict arg node, scope, thisObject
  select
    when node["node"] = "name" then do
      name = node["name"]
      at = self~placeOf(name, scope, thisObject)
      if at \= .nil then return at
      value = scope~lookup(name)
      if value = .nil, self~spaceName(name) \= name then value = self~globals~vars[self~spaceName(name)]
      if value = .nil, thisObject \= .nil, thisObject~fields~hasIndex(name) then ,
        return .CppDir~of("holder", thisObject~fields, "key", name)
      if value = .nil, thisObject \= .nil then do
        staticKey = self~staticOwner(thisObject~className, name) || "::" || name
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
      object = self~arrowed(node, self~eval(node["object"], scope, thisObject))
      if object~type = "object" then object = .CppValue~new(object~value~className, object~value)
      if left(object~type, 9) = "optional<" then object = self~unboxed(object)
      if self~isSmart(object~type) then do
        if object~value = .nil then raise syntax 93.900 additional ("null pointer member - UB refused")
        object = object~value["holder"][object~value["key"]]
      end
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
      if object~value~isA(.CppObject) then self~alive(object~value)
      return .CppDir~of("holder", object~value~fields, "key", node["member"])
    end
    when node["node"] = "index" then do
      object = self~eval(node["object"], scope, thisObject)
      indexValue = self~eval(node["index"], scope, thisObject)
      if object~value~isA(.CppObject) then do
        self~objectConst = self~constOf(node["object"], scope, thisObject)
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
          mapParts = self~typeParts(object~type); if mapParts~items > 1 then mapValueType = mapParts[2]
          object~value[key] = self~defaultValue(mapValueType)
          self~noteKey(object, key, indexValue)
        end
        return .CppDir~of("holder", object~value, "key", key)
      end
      index = indexValue~value
      if object~type = "string" then do
        if index < 0 | index >= length(object~value) then raise syntax 93.900 additional ("index" index "out of bounds, size" length(object~value) "- UB refused")
        return .CppDir~of("holder", self~charsOf(object), "key", index + 1)
      end
      if index < 0 | index >= object~value~items then ,
        raise syntax 93.900 additional ("index" index "out of bounds, size" object~value~items "- UB refused")
      return .CppDir~of("holder", object~value, "key", index + 1)
    end
    when node["node"] = "unary" & node["op"] = "*" then do
      pointer = self~eval(node["operand"], scope, thisObject)
      if left(pointer~type, 9) = "optional<" then do
        inner = self~unboxed(pointer)
        return .CppDir~of("holder", .array~of(inner), "key", 1, "cell", inner)
      end
      if pointer~value~isA(.CppObject) then do
        m = self~findMethod(pointer~value~className, "operator*", 0)
        if m = .nil then raise syntax 93.900 additional ("class" pointer~value~className "has no operator* - refused")
        inner = self~invoke(m, .array~new, pointer~value)
        return .CppDir~of("holder", .array~of(inner), "key", 1, "cell", inner)
      end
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
      if node["type"] = "double" | node["type"] = "float" then return .CppValue~new(node["type"], node["value"])
      if node["type"] = "char" then return .CppValue~new("char", node["value"] + 0)
      made = .CppValue~new(node["type"], node["value"]); if node["type"] = "string" then made~isLiteral = 1
      return made
    end
    when node["node"] = "aggregate" then do
      aggValues = .array~new
      do aggItem over node["args"]
        aggValues~append(self~eval(aggItem, scope, thisObject))
      end
      made = strip(self~boundType(node["type"])); if left(made, 5) = "std::" then made = substr(made, 6)
      if self~hasConstructor(made) then return self~fresh(self~braced(made, aggValues))
      if self~classes~hasIndex(made) then return self~fresh(self~aggregateOf(made, aggValues))
      head = left(made, pos("<", made"<") - 1)
      if self~classes~hasIndex(head) | wordpos(head, "vector deque list array pair map unordered_map set unordered_set") > 0 then ,
        return self~fresh(self~elementFrom(.CppValue~new("initlist", aggValues), made))
      if aggValues~items = 0 then return self~defaultValue(made)
      if aggValues~items = 1, self~isPlainType(made) then return self~convert(aggValues[1], made)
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
        holder~append(self~place(self~eval(argNode, scope, thisObject), node["type"]))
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
        if node~hasIndex("braces"), \self~hasConstructor(node["type"]) then object = self~aggregateOf(node["type"], args)
        else if node~hasIndex("braces") then object = self~braced(node["type"], args)
        else object = self~construct(node["type"], args)
        holder = .array~of(object)
        return .CppValue~new(node["type"] || "*", .CppDir~of("holder", holder, "key", 1))
      end
      cell = self~defaultValue(node["type"])
      if args~items > 0 then cell = self~store(args[1], node["type"])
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
      if \node~hasIndex("templateArgs") then do
        at = self~placeOf(name, scope, thisObject)
        if at \= .nil then return self~readable(at["holder"][at["key"]], name, node, at~hasIndex("field"))
      end
      if left(name, 2) = "::" then do
        globalCell = self~globals~lookup(substr(name, 3))
        if globalCell \= .nil then return globalCell
      end
      if name = "cout" | name = "std::cout" then return .CppValue~new("ostream", "cout")
      if name = "cin" | name = "std::cin" then return .CppValue~new("istream", "cin")
      if name = "endl" | name = "std::endl" then return .CppValue~new("string", "0a"x)
      if name = "nullopt" | name = "std::nullopt" then return .CppValue~new("optional<int>", .nil)
      if wordpos(name, "INT_MAX INT_MIN UINT_MAX LONG_MAX LONG_MIN LLONG_MAX CHAR_BIT EXIT_SUCCESS EXIT_FAILURE M_PI M_E INFINITY HUGE_VAL NAN DBL_MAX DBL_EPSILON std::numbers::pi std::numbers::e") > 0, scope~lookup(name) = .nil then select
        when name = "M_E" | name = "std::numbers::e" then return .CppValue~new("double", cppNearest(cppExp(1)))
        when name = "std::numbers::pi" then return .CppValue~new("double", cppNearest(cppPi()))
        when name = "INFINITY" then return .CppValue~new("float", "inf")
        when name = "HUGE_VAL" then return .CppValue~new("double", "inf")
        when name = "NAN" then return .CppValue~new("float", "nan")
        when name = "DBL_EPSILON" then return .CppValue~new("double", 2 ** (-52))
        when name = "DBL_MAX" then return .CppValue~new("double", cppNearest((2 - 2 ** (-52)) * 2 ** 1023))
        when name = "INT_MAX" then return .CppValue~new("int", 2147483647)
        when name = "INT_MIN" then return .CppValue~new("int", -2147483648)
        when name = "UINT_MAX" then return .CppValue~new("unsigned", 4294967295)
        when name = "LONG_MAX" | name = "LLONG_MAX" then return .CppValue~new("long", 9223372036854775807)
        when name = "LONG_MIN" then return .CppValue~new("long", -9223372036854775808)
        when name = "CHAR_BIT" then return .CppValue~new("int", 8)
        when name = "M_PI" then return .CppValue~new("double", self~roundBinary(3.14159265358979323846, 53))
        otherwise return .CppValue~new("int", name = "EXIT_FAILURE")
      end
      if pos("npos", name) > 0 then return .CppValue~new("size_t", 18446744073709551615)
      if name = "scientific" | name = "std::scientific" | name = "defaultfloat" | name = "std::defaultfloat" then return .CppValue~new("manipulator", name)
      if name = "fixed" | name = "std::fixed" then do
        self~formatFixed = 1
        return .CppValue~new("manipulator", "fixed")
      end
      if node~hasIndex("templateArgs"), pos("is_", name) > 0 then do
        traitArgs = self~templateArgsOf(node["templateArgs"], scope, thisObject); traitType = traitArgs[1]
        traitResult = 0
        if pos("is_integral", name) > 0 then traitResult = wordpos(traitType, "int long short char bool unsigned size_t") > 0
        if pos("is_floating_point", name) > 0 then traitResult = wordpos(traitType, "double float") > 0
        if pos("is_pointer", name) > 0 then traitResult = right(traitType, 1) = "*"
        if pos("is_same", name) > 0 then traitResult = changestr("std::", traitType, "") == changestr("std::", traitArgs[2], "")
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
        return self~readable(value, name, node)
      end
      if thisObject \= .nil, thisObject~fields~hasIndex(name) then return thisObject~fields[name]
      if thisObject \= .nil then do
        staticValue = self~globals~lookup(self~staticOwner(thisObject~className, name) || "::" || name)
        if staticValue \= .nil then return staticValue
      end
      do key over self~functions
        parse var key fnName "/" .
        if fnName = name then return .CppValue~new("functionptr", name)
      end
      raise syntax 93.900 additional ("undeclared identifier" name)
    end
    when node["node"] = "cell" then return node["cell"]
    when node["node"] = "fold" then return self~evalFold(node, scope, thisObject)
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
            return .CppValue~new(left(object~type, length(object~type) - 2) || "*", .CppDir~of("holder", object~value, "key", indexValue~value + 1))
          end
        end
        ref = self~lvalue(node["operand"], scope, thisObject)
        target = ref["holder"][ref["key"]]
        return .CppValue~new(target~type || "*", ref)
      end
      if op = "*" then do
        pointerValue = self~eval(node["operand"], scope, thisObject)
        if pointerValue~type = "functionptr" then return pointerValue
        if left(pointerValue~type, 9) = "optional<" then return self~unboxed(pointerValue)
        if pointerValue~value~isA(.CppObject) then do
          m = self~findMethod(pointerValue~value~className, "operator*", 0)
          if m = .nil then raise syntax 93.900 additional ("class" pointerValue~value~className "has no operator* - refused")
          return self~invoke(m, .array~new, pointerValue~value)
        end
        if pointerValue~value~isA(.Directory), pointerValue~value~hasIndex("effective") then do
          baseType = self~boundType(left(pointerValue~type, length(pointerValue~type) - 1))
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
          current~value = self~shifted(current~value, delta)
          return current
        end
        updated = self~convert(self~stepped(current, delta), current~type)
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
          if op = "!" then return .CppValue~new("bool", \self~truthOf(operand))
          raise syntax 93.900 additional ("no operator" op "in" operand~type)
        end
        when op = "-" then do
          promoted = operand~type
          if pos("|" || promoted || "|", "|char|signed char|unsigned char|short|unsigned short|bool|") > 0 then promoted = "int"
          if promoted = "int", operand~value = -2147483648 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
          if promoted = "double" | promoted = "float" then return .CppValue~new(promoted, cppNegate(operand~value))
          if (promoted = "long" | promoted = "long long"), operand~value = -9223372036854775808 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
          return self~convert(.CppValue~new("raw", -operand~value), promoted)
        end
        when op = "+" then do
          if pos("|" || operand~type || "|", "|char|signed char|unsigned char|short|unsigned short|bool|") > 0 then return .CppValue~new("int", operand~value)
          return operand
        end
        when op = "!" then return .CppValue~new("bool", \self~truthOf(operand))
        when op = "~" then do
          promoted = operand~type
          if pos("|" || promoted || "|", "|char|signed char|unsigned char|short|unsigned short|bool|") > 0 then promoted = "int"
          return self~convert(.CppValue~new("raw", -operand~value - 1), promoted)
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
      converted = self~convert(self~stepped(current, delta), current~type)
      current~value = converted~value
      ref["holder"][ref["key"]] = current
      return old
    end
    when node["node"] = "assign" then do
      if node["left"]["node"] = "call", node["left"]["callee"]["node"] = "name", wordpos(node["left"]["callee"]["name"], "tie std::tie") > 0 then do
        given = self~eval(node["right"], scope, thisObject)
        parts = self~boundParts(given, node["left"]["args"]~items); held = .array~new
        do part over parts; held~append(self~place(self~named(part), "auto")); end              /* std::tie(a, b) = std::make_pair(b, a) */
        do pi = 1 to held~items
          target = node["left"]["args"][pi]
          if target["node"] = "name", wordpos(target["name"], "ignore std::ignore") > 0 then iterate
          at = self~lvalue(target, scope, thisObject); self~put(at["holder"][at["key"]], held[pi])
        end
        return given
      end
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
      if node["op"] = "=", node["right"]["node"] = "initlist" then do
        into = ref["holder"][ref["key"]]; intoType = into~type
        if into~value~isA(.CppObject), into~type \= "pair" then intoType = into~value~className
        if intoType \= "pair" then right = self~elementFrom(right, intoType)
        else if right~value~isA(.CppObject) then nop
        else raise syntax 93.900 additional ("a pair from this list - not supported yet")
      end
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
            return self~invoke(compoundMethod, .array~of(right), current~value)
          end
        end
        binaryOp = left(node["op"], length(node["op"]) - 1)
        if current~type = "string", self~isNumber(right) then do
          if binaryOp \= "+" then raise syntax 93.900 additional (node["op"] "of a string and a number - does not compile")
          right = self~convert(right, "char")
        end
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
      if node["op"] = "=", existing~value~isA(.CppObject), right~value~isA(.CppObject) then if existing~value~className = "pair", right~value~className = "pair", \self~classes~hasIndex("pair") then do
        self~assignMembers("pair", right, existing~value, right~category > 0)
        return existing
      end
      if node["op"] = "=", existing~value~isA(.CppObject) then do
        assignMethod = self~findMethod(existing~value~className, "operator=", 1, .array~of(right))
        if assignMethod \= .nil then return self~invoke(assignMethod, .array~of(right), existing~value)
        if right~value~isA(.CppObject), self~classIsA(right~value~className, existing~value~className) then do
          self~assignMembers(existing~value~className, right, existing~value, right~category > 0 & self~movesByMember(existing~value~className))
          existing~initialized = 1
          self~recordWrite(ref["key"], "", existing)
          return existing
        end
      end
      if node["op"] = "=", (left(targetType, 11) = "shared_ptr<" | left(targetType, 11) = "unique_ptr<") then do
        if existing == right then return existing
        old = .CppValue~new(existing~type, existing~value)
        if self~isSmart(right~type) then existing~value = self~place(right, targetType)~value
        else if right~value~isA(.Directory) then existing~value = right~value; else existing~value = .nil
        existing~initialized = 1
        self~releaseSmart(old)
        self~recordWrite(ref["key"], "", existing)
        return existing
      end
      if node["op"] = "=", targetType = "string", self~isNumber(right) then right = self~convert(right, "char")
      if node["op"] = "=", right~category = 2, (existing~value~isA(.Array) | existing~type = "string") then converted = self~place(right, targetType)
      else converted = self~convert(right, targetType)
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
        if pointerValue~value~isA(.Directory), right(pointerValue~type, 1) = "*" then pointerValue~value["effective"] = targetType
      end
      /* mutate in place so references (shared CppValue) see the write */
      oldText = existing~toString
      existing~value = converted~value
      existing~type = converted~type
      existing~tainted = converted~tainted
      existing~initialized = 1
      ref["holder"][ref["key"]] = existing
      if ref~hasIndex("stringCell") then self~writeBack(ref)
      self~recordWrite(ref["key"], oldText, existing)
      return existing
    end
    when node["node"] = "ternary" then do
      condValue = self~eval(node["cond"], scope, thisObject)
      self~modifiedNames = .directory~new
      if self~truthOf(condValue) then selected = self~eval(node["then"], scope, thisObject)
      else selected = self~eval(node["else"], scope, thisObject)
      thenType = self~inferType(node["then"], scope, thisObject)
      elseType = self~inferType(node["else"], scope, thisObject)
      common = self~commonType(thenType, elseType)
      if selected~value~isA(.CppObject) then return selected              /* an lvalue stays one */
      if common \= "", self~isPlainType(common), \(thenType = elseType & common = selected~type) then return self~convert(selected, common)
      return selected
    end
    when node["node"] = "cast" then do
      if right(node["type"], 1) = "*", node["operand"]["node"] = "unary", node["operand"]["op"] = "&", node["operand"]["operand"]["node"] = "name" then do
        constCell = scope~lookup(node["operand"]["operand"]["name"])
        if constCell \= .nil, constCell~isConst then raise syntax 93.900 additional ("cast away const - refused")
      end
      return self~convert(self~eval(node["operand"], scope, thisObject), node["type"])
    end
    when node["node"] = "sizeofpack" then return .CppValue~new("size_t", scope~lookup(node["name"])~value~items)
    when node["node"] = "sizeof" then return .CppValue~new("size_t", word(self~sizeOf(node["type"]), 1))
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
          else if right(operandType, 2) = "[]" then operandType = left(operandType, length(operandType) - 2)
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
            if row~value~isA(.Array) then return .CppValue~new("size_t", word(self~sizeOf(left(objectType, pos("[", objectType) - 1)), 1) * row~value~items)
          end
        end
      end
      if node["expr"]["node"] = "name" then do
        found = self~cellOf(node["expr"]["name"], scope, thisObject)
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
        return self~charOf(object, strIndex + 1)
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
        self~objectConst = self~constOf(node["object"], scope, thisObject)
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
      object = self~arrowed(node, self~eval(node["object"], scope, thisObject))
      if object~type = "object" then object = .CppValue~new(object~value~className, object~value)
      if left(object~type, 9) = "optional<" then object = self~unboxed(object)
      if self~isSmart(object~type) then do
        if object~value = .nil then raise syntax 93.900 additional ("null pointer member - UB refused")
        object = object~value["holder"][object~value["key"]]
      end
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
        self~alive(object~value)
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
          captures[cap["name"]] = self~place(self~eval(cap["init"], scope, thisObject), "auto")
          iterate
        end
        captured = scope~lookup(cap["name"])
        if cap["byRef"] then captures[cap["name"]] = captured
        else captures[cap["name"]] = self~place(captured, "auto")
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
      ownCaptures = .array~new
      do cap over node["captures"]; if \(cap~hasIndex("byRef") & cap["byRef"] = 1) then do; if captures[cap["name"]]~value~isA(.CppObject) | self~isSmart(captures[cap["name"]]~type) then ownCaptures~append(captures[cap["name"]]); end; end
      byValue = .array~new
      do cap over node["captures"]; if cap["byRef"] \= 1 then byValue~append(cap["name"]); end
      if node["captureAll"] = "=" then do capturedName over captures; if \byValue~hasItem(capturedName) then byValue~append(capturedName); end
      around = .nil; if self~callDepth > 0 then around = self~bindingStack[self~callDepth]
      lambda = .CppDir~of("returns", node["returns"], "thisObject", thisObject, "bindings", around, "byValue", byValue, "ownCaptures", ownCaptures, "params", node["params"], "body", node["body"], "captures", captures, "scopeVars", scope~vars, "type", "lambda")
      closure = .CppValue~new("lambda", lambda)
      closure~category = 1
      if ownCaptures~items > 0 then return self~fresh(closure)
      return closure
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
      cell = self~cellOf(node["name"], scope, thisObject)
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
    if \self~truthOf(left) then return .CppValue~new("bool", 0)
    self~modifiedNames = .directory~new
    return .CppValue~new("bool", self~truthOf(self~eval(node["right"], scope, thisObject)))
  end
  if op = "||" then do
    left = self~eval(node["left"], scope, thisObject)
    if self~truthOf(left) then return .CppValue~new("bool", 1)
    self~modifiedNames = .directory~new
    return .CppValue~new("bool", self~truthOf(self~eval(node["right"], scope, thisObject)))
  end
  left = self~eval(node["left"], scope, thisObject)
  if left~type = "iterator" then do
    rightIter = self~asIterator(self~eval(node["right"], scope, thisObject))
    if rightIter~type = "iterator" then do
      if op = "-" then return .CppValue~new("long", left~value["key"] - rightIter~value["key"])
      if op = "==" then return .CppValue~new("bool", left~value["key"] = rightIter~value["key"])
      if op = "!=" then return .CppValue~new("bool", left~value["key"] \= rightIter~value["key"])
    end
    if op = "+" then return .CppValue~new("iterator", self~shifted(left~value, rightIter~value))
    if op = "-" then return .CppValue~new("iterator", self~shifted(left~value, -rightIter~value))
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
    return .CppValue~new("int", self~order(left, right))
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
    return self~convert(.CppValue~new("raw", result), common)
  end
  if (op = "<<" | op = ">>") & left~type \= "ostream" & left~type \= "stringstream" & left~type \= "istream" & left~type \= "ifstream" & left~type \= "ofstream" then do
    numeric digits 40
    width = 32; if left~type = "size_t" | pos("long", left~type) > 0 then width = 64
    if right~value < 0 | right~value >= width then raise syntax 93.900 additional ("shift out of range - UB refused")
    promoted = left~type
    if pos("|" || promoted || "|", "|char|signed char|unsigned char|short|unsigned short|bool|") > 0 then promoted = "int"
    if op = "<<" then do
      return self~convert(.CppValue~new("raw", trunc(left~value * (2 ** right~value))), promoted)
    end
    if left~value >= 0 then return self~convert(.CppValue~new("raw", trunc(left~value / (2 ** right~value))), promoted)
    return self~convert(.CppValue~new("raw", -trunc((-left~value + (2 ** right~value) - 1) / (2 ** right~value))), promoted)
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
    else if (right~type = "double" | right~type = "float"), \datatype(right~value, "N") then text = cppGeneral(right~value, 6)
    else if (right~type = "double" | right~type = "float"), (self~formatFixed \= 0 | self~formatPrecision \= 6) then do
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
  if wordpos(op, "< > <= >= == !=") > 0, (left~type = "string" | right~type = "string" | left(left~type, 4) = "pair" | (left~value~isA(.Array) & right~value~isA(.Array))) then do
    if op = "==" | op = "!=" then do
      alike = self~same(left, right)
      if op = "!=" then alike = \alike
      return .CppValue~new("bool", alike)
    end
    which = self~order(left, right)
    select
      when op = "<" then return .CppValue~new("bool", which < 0)
      when op = ">" then return .CppValue~new("bool", which > 0)
      when op = "<=" then return .CppValue~new("bool", which <= 0)
      otherwise return .CppValue~new("bool", which >= 0)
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
        if (self~isNumber(left) & left~type \= "char") | (self~isNumber(right) & right~type \= "char") then raise syntax 93.900 additional ("+ of" left~type "and" right~type "- does not compile")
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
  if isDouble, \left~value~isA(.Directory), \right~value~isA(.Directory) then do
    bits = 53; made = "double"
    if left~type \= "double", right~type \= "double" then do; bits = 24; made = "float"; end
    lv = cppNearest(lv, bits); rv = cppNearest(rv, bits)
    if pos(op, "+-*/") > 0 then return .CppValue~new(made, cppFloat(op, lv, rv, bits))
    which = cppCompare(lv, rv)
    select
      when op = "==" then return .CppValue~new("bool", which == 0)
      when op = "!=" then return .CppValue~new("bool", which \== 0)
      when op = "<" then return .CppValue~new("bool", which == -1)
      when op = ">" then return .CppValue~new("bool", which == 1)
      when op = "<=" then return .CppValue~new("bool", which == 0 | which == -1)
      when op = ">=" then return .CppValue~new("bool", which == 0 | which == 1)
      otherwise raise syntax 93.900 additional (op "of" left~type "and" right~type "- does not compile")
    end
  end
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
    if resultType = "unsigned" then return self~convert(.CppValue~new("raw", r), "unsigned")
    if resultType = "unsigned long" then return self~convert(.CppValue~new("raw", r), "unsigned long")
    return .CppValue~new(resultType, r)
  end
  select
    when op = "/" then do
      if rv = 0 then raise syntax 93.900 additional ("division by zero - UB refused")
      if resultType = "int" & lv = -2147483648 & rv = -1 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
      if lv = -9223372036854775808 & rv = -1 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
      return .CppValue~new(resultType, lv % rv)
    end
    when op = "%" then do
      if rv = 0 then raise syntax 93.900 additional ("modulo by zero - UB refused")
      if resultType = "int" & lv = -2147483648 & rv = -1 then raise syntax 93.900 additional ("signed integer overflow - UB refused")
      return self~convert(.CppValue~new("raw", lv // rv), resultType)
    end
    when op = "==" then do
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
  use strict arg className, member, arity, args = .nil
  if args \= .nil then return self~bestMethod(className, member, args)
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
        if arity >= requiredArity, arity <= effectiveArity then return self~constTwin(decl, m)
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
  returns = "auto"; if lambdaValue~value~hasIndex("returns") then returns = lambdaValue~value["returns"]
  own = thisObject; if lambdaValue~value~hasIndex("thisObject") then own = lambdaValue~value["thisObject"]
  decl = .CppDir~of("node", "function", "type", returns, "name", "lambda", "params", lambdaValue~value["params"], "body", lambdaValue~value["body"], "closure", lambdaScope)
  if lambdaValue~value~hasIndex("bindings"), lambdaValue~value["bindings"] \= .nil then self~pendingBindings = lambdaValue~value["bindings"]~copy
  lambdaResult = self~invoke(decl, args, own)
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
        if value~type \= "double", value~type \= "float" then raise syntax 93.900 additional ("%" || spec "of a" value~type "- UB refused")
        numericValue = value~value
        if precision = "" then precision = 6
        select
          when pos(spec, "fF") > 0 then text = cppFixed(numericValue, precision)
          when pos(spec, "eE") > 0 then text = cppScientific(numericValue, precision)
          when pos(spec, "gG") > 0 then text = cppGeneral(numericValue, precision)
          otherwise raise syntax 93.900 additional ("%a - not supported yet")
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
  if callee~hasIndex("templateArgs"), callee["node"] = "name" then do            /* std::is_same_v<T, int>, get<I>, make_unique<T>: here and now */
    plain = callee; callee = .CppDir~of; do key over plain; callee[key] = plain[key]; end
    callee["templateArgs"] = self~templateArgsOf(plain["templateArgs"], scope, thisObject)
  end
  args = self~evalArgs(node["args"], scope, thisObject)
  if callee["node"] = "member" then do
    object = self~arrowed(callee, self~eval(callee["object"], scope, thisObject))
    if callee~hasIndex("templateArgs") then self~pendingTemplateArgs = self~templateArgsOf(callee["templateArgs"], scope, thisObject)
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
          if args~items > 1 then raise syntax 93.900 additional ("compare of a part of a string - not supported yet")
          return .CppValue~new("int", self~order(object, args[1]))
        end
        when member = "front" | member = "back" then do
          if object~value == "" then raise syntax 93.900 additional (member "of an empty string - UB refused")
          if member = "front" then return self~charOf(object, 1)
          return self~charOf(object, length(object~value))
        end
        when member = "at" then do
          if args[1]~value < 0 | args[1]~value >= length(object~value) then do
            self~pendingThrow = .CppValue~new("string", "std::out_of_range")
            raise syntax 93.900 additional ("CPP_THROW")
          end
          return self~charOf(object, args[1]~value + 1)
        end
        when member = "empty" then return .CppValue~new("bool", object~value == "")
        when member = "replace" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          cell = ref["holder"][ref["key"]]
          if args[1]~type = "iterator" | args~items \= 3 then raise syntax 93.900 additional ("this form of string replace - not supported yet")
          if args[1]~value > length(cell~value) then do; self~pendingThrow = .CppValue~new("string", "std::out_of_range"); raise syntax 93.900 additional ("CPP_THROW"); end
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
          what = args[1]~toString
          if what == "" then do; if startAt - 1 > length(object~value) then return .CppValue~new("size_t", 18446744073709551615); return .CppValue~new("size_t", startAt - 1); end
          foundAt = pos(what, object~value, startAt)
          if foundAt = 0 then return .CppValue~new("size_t", 18446744073709551615)
          return .CppValue~new("size_t", foundAt - 1)
        end
        when wordpos(member, "find_first_of find_first_not_of find_last_of find_last_not_of") > 0 then do
          set = args[1]~toString; text = object~value; hit = 0; wanted = pos("_not_", member) = 0
          if pos("first", member) > 0 then do
            from = 1; if args~items > 1 then from = args[2]~value + 1
            do at = from to length(text) until hit > 0; if (pos(substr(text, at, 1), set) > 0) = wanted then hit = at; end
          end
          else do
            from = length(text); if args~items > 1 then from = min(from, args[2]~value + 1)
            do at = from to 1 by -1 until hit > 0; if (pos(substr(text, at, 1), set) > 0) = wanted then hit = at; end
          end
          if hit = 0 then return .CppValue~new("size_t", 18446744073709551615)
          return .CppValue~new("size_t", hit - 1)
        end
        when member = "rfind" then do
          what = args[1]~toString; from = length(object~value); if args~items > 1 then from = min(from, args[2]~value + length(what))
          if what == "" then raise syntax 93.900 additional ("rfind of nothing - not supported yet")
          foundAt = 0; if from > 0 then foundAt = lastpos(what, object~value, from)
          if foundAt = 0 then return .CppValue~new("size_t", 18446744073709551615)
          return .CppValue~new("size_t", foundAt - 1)
        end
        when member = "contains" then return .CppValue~new("bool", pos(args[1]~toString, object~value) > 0)
        when member = "starts_with" then return .CppValue~new("bool", left(object~value, length(args[1]~toString)) == args[1]~toString)
        when member = "ends_with" then return .CppValue~new("bool", right(object~value, length(args[1]~toString)) == args[1]~toString)
        when member = "append" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          select
            when args~items = 1 then ref["holder"][ref["key"]]~value ||= args[1]~toString
            when args[1]~type = "iterator" then ref["holder"][ref["key"]]~value ||= self~textOf(args[1], args[2])~value
            otherwise ref["holder"][ref["key"]]~value ||= self~textFrom(args)~value
          end
          return ref["holder"][ref["key"]]
        end
        when member = "insert" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          cell = ref["holder"][ref["key"]]
          from = args[1]~value; given = args[args~items]
          if args[1]~type = "iterator" then do
            if args~items \= 2 then raise syntax 93.900 additional ("string insert of a range - not supported yet")
            from = args[1]~value["key"] - 1; given = self~convert(given, "char")
          end
          if from < 0 | from > length(cell~value) then do; self~pendingThrow = .CppValue~new("string", "std::out_of_range"); raise syntax 93.900 additional ("CPP_THROW"); end
          given = given~toString; if args~items = 3 then given = copies(given, args[2]~value)
          cell~value = left(cell~value, from) || given || substr(cell~value, from + 1)
          if args[1]~type = "iterator" then return .CppValue~new("iterator", .CppDir~of("holder", self~charsOf(cell), "key", from + 1, "stringRef", 1, "stringCell", cell))
          return cell
        end
        when member = "erase" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          cell = ref["holder"][ref["key"]]
          eraseCount = length(cell~value)
          from = 0; byPlace = 0; if args~items > 0 then from = args[1]~value
          if args~items > 1 then eraseCount = args[2]~value
          if args~items > 0, args[1]~type = "iterator" then do
            byPlace = 1; from = args[1]~value["key"] - 1; eraseCount = 1
            if args~items > 1 then eraseCount = args[2]~value["key"] - 1 - from
            if eraseCount < 0 | from + eraseCount > length(cell~value) then raise syntax 93.900 additional ("erase beyond the end - UB refused")
          end
          if from < 0 | from > length(cell~value) then do; self~pendingThrow = .CppValue~new("string", "std::out_of_range"); raise syntax 93.900 additional ("CPP_THROW"); end
          cell~value = left(cell~value, from) || substr(cell~value, from + min(eraseCount, length(cell~value)) + 1)
          if byPlace then return .CppValue~new("iterator", .CppDir~of("holder", self~charsOf(cell), "key", from + 1, "stringRef", 1, "stringCell", cell))
          return cell
        end
        when member = "push_back" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          if datatype(args[1]~value, "N") then ref["holder"][ref["key"]]~value ||= d2c(args[1]~value)
          else ref["holder"][ref["key"]]~value ||= args[1]~toString
          return .CppValue~new("void", 0)
        end
        when member = "pop_back" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          cell = ref["holder"][ref["key"]]
          cell~value = left(cell~value, length(cell~value) - 1)
          return .CppValue~new("void", 0)
        end
        when member = "c_str" | member = "data" then return self~convert(object, "char*")
        when member = "clear" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
          ref["holder"][ref["key"]]~value = ""
          return .CppValue~new("void", 0)
        end
        when member = "begin" then do
          charItems = self~charsOf(object)
          return .CppValue~new("iterator", .CppDir~of("holder", charItems, "key", 1, "stringRef", 1, "stringCell", object))
        end
        when member = "end" then do
          charItems = self~charsOf(object)
          return .CppValue~new("iterator", .CppDir~of("holder", charItems, "key", charItems~items + 1, "stringRef", 1, "stringCell", object))
        end
        when member = "rbegin" | member = "rend" then do
          return self~mirror(self~charsOf(object), .nil, member)
        end
        otherwise raise syntax 93.900 additional ("string has no method" member)
      end
    end
    if left(object~type, 15) = "priority_queue<" then do
      select
        when member = "push" | member = "emplace" then do
          if member = "emplace", self~classes~hasIndex(self~keyTypeOf(object)) then object~value~append(self~construct(self~keyTypeOf(object), args))
          else if args~items = 1 then object~value~append(self~store(args[1], self~keyTypeOf(object)))
          else if args~items = 2 then do
            pairObject = .CppObject~new("pair"); pairObject~fields["first"] = self~place(args[1], "auto"); pairObject~fields["second"] = self~place(args[2], "auto")
            object~value~append(.CppValue~new("pair", pairObject))
          end
          return .CppValue~new("void", 0)
        end
        when member = "top" then do
          if object~value~items = 0 then raise syntax 93.900 additional ("top of an empty priority_queue - UB refused")
          return object~value[self~topOf(object)]
        end
        when member = "pop" then do
          if object~value~items = 0 then raise syntax 93.900 additional ("pop of an empty priority_queue - UB refused")
          bestIndex = self~topOf(object)
          self~endValue(object~value[bestIndex])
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
        ref = .CppDir~of("holder", .array~of(object), "key", 1)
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
        when member = "get" then return .CppValue~new(self~elementType(object~type) || "*", object~value)
        when member = "expired" then do
          if \object~value~isA(.Directory) then return .CppValue~new("bool", 1)
          return .CppValue~new("bool", object~value["refcount"][1] <= 0)
        end
        when member = "lock" then do
          kind = "shared_ptr<" || self~elementType(object~type) || ">"
          if \object~value~isA(.Directory) then return .CppValue~new(kind, .nil)
          if object~value["refcount"][1] <= 0 then return .CppValue~new(kind, .nil)
          object~value["refcount"][1] += 1
          return self~fresh(.CppValue~new(kind, object~value))
        end
        when member = "use_count" then do
          if object~value = .nil then return .CppValue~new("long", 0)
          if object~value~hasIndex("refcount") then return .CppValue~new("long", object~value["refcount"][1])
          return .CppValue~new("long", 1)
        end
        when member = "reset" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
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
          if args~items > 0 then cell~value = self~place(args[1], cell~type)~value
          else cell~value = .nil
          return .CppValue~new("void", 0)
        end
        when member = "release" then do
          ref = .CppDir~of("holder", .array~of(object), "key", 1)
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
        when (member = "emplace" | member = "try_emplace" | member = "insert_or_assign"), args~items = 2 then do
          parts = self~typeParts(object~type)
          keyCell = self~elementFrom(args[1], parts[1]); newKey = keyCell~toString; inserted = \object~value~hasIndex(newKey)
          if inserted | member = "insert_or_assign" then do
            made = self~elementFrom(args[2], parts[2])
            if inserted then do; object~value[newKey] = made; self~noteKey(object, newKey, keyCell); end
            else self~put(object~value[newKey], made)
          end
          mapItems = self~mapPairs(object)
          do at = 1 to mapItems~items; if mapItems[at]~value~fields["second"] == object~value[newKey] then leave; end
          pairObject = .CppObject~new("pair")
          pairObject~fields["first"] = .CppValue~new("iterator", .CppDir~of("holder", mapItems, "key", at)); pairObject~fields["second"] = .CppValue~new("bool", inserted)
          return .CppValue~new("pair", pairObject)
        end
        when member = "insert" then do
          inserted = 0                             /* a key that is there keeps its value */
          if args[1]~value~isA(.CppObject) then do; newKey = args[1]~value~fields["first"]~toString; newItem = args[1]~value~fields["second"]; end
          else do; newKey = args[1]~value[1]~toString; newItem = args[1]~value[2]; end
          if \object~value~hasIndex(newKey) then do; object~value[newKey] = self~place(newItem, "auto"); inserted = 1
            if args[1]~value~isA(.CppObject) then self~noteKey(object, newKey, args[1]~value~fields["first"]); else self~noteKey(object, newKey, args[1]~value[1])
          end
          pairObject = .CppObject~new("pair")
          pairObject~fields["first"] = .CppValue~new("iterator", .CppDir~of("holder", .array~of(object~value[newKey]), "key", 1))
          pairObject~fields["second"] = .CppValue~new("bool", inserted)
          return .CppValue~new("pair", pairObject)
        end
        when member = "erase" then do
          if args[1]~type = "iterator" then do
            gone = args[1]~value["holder"][args[1]~value["key"]]; if gone = .nil then raise syntax 93.900 additional ("erase of end() - UB refused")
            goneAt = args[1]~value["key"]; self~endValue(gone~value~fields["second"]); object~value~remove(gone~value~fields["first"]~toString)
            return .CppValue~new("iterator", .CppDir~of("holder", self~mapPairs(object), "key", goneAt))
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
        when member = "insert" | member = "emplace" then do
          if args~items = 2, args[1]~type = "iterator", args[2]~type = "iterator" then do
            do item over self~rangeItems(args[1], args[2])
              item = self~elementFrom(self~named(item), self~keyTypeOf(object)); if \object~value~hasIndex(self~keyText(object, item)) then object~value[self~keyText(object, item)] = item
            end
            return .CppValue~new("void", 0)
          end
          if args~items \= 1 then raise syntax 93.900 additional ("set::" || member "of" args~items "values - not supported yet")
          self~setKeyAllowed(object)
          newKey = self~keyText(object, args[1])
          isNew = \object~value~hasIndex(newKey)
          if isNew then do
            if self~classes~hasIndex(self~keyTypeOf(object)), args[1]~type = "pair" | args[1]~type = "initlist" then object~value[newKey] = self~convert(args[1], self~keyTypeOf(object))
            else object~value[newKey] = self~store(args[1], self~keyTypeOf(object))
          end
          pairObject = .CppObject~new("pair")
          pairObject~fields["first"] = .CppValue~new("iterator", .CppDir~of("holder", .array~of(object~value[newKey]), "key", 1))
          pairObject~fields["second"] = .CppValue~new("bool", isNew)
          return .CppValue~new("pair", pairObject)
        end
        when member = "size" then return .CppValue~new("size_t", object~value~items)
        when member = "begin" | member = "end" | member = "rbegin" | member = "rend" then do
          setItems = self~setInOrder(object)
          if member = "begin" then return .CppValue~new("iterator", .CppDir~of("holder", setItems, "key", 1))
          if member = "rbegin" | member = "rend" then return self~mirror(setItems, .nil, member)
          return .CppValue~new("iterator", .CppDir~of("holder", setItems, "key", setItems~items + 1))
        end
        when member = "count" then return .CppValue~new("size_t", object~value~hasIndex(self~keyText(object, args[1])))
        when member = "contains" then return .CppValue~new("bool", object~value~hasIndex(self~keyText(object, args[1])))
        when member = "find" then do
          setItems = self~setInOrder(object); at = setItems~items + 1
          if object~value~hasIndex(self~keyText(object, args[1])) then do
            wantedCell = object~value[self~keyText(object, args[1])]
            do at = 1 to setItems~items; if setItems[at] == wantedCell then leave; end
          end
          return .CppValue~new("iterator", .CppDir~of("holder", setItems, "key", at))
        end
        when member = "erase" then do
          if args[1]~type = "iterator" then do
            if args~items > 1 then raise syntax 93.900 additional ("set::erase of a range - not supported yet")
            goneCell = args[1]~value["holder"][args[1]~value["key"]]; if goneCell = .nil then raise syntax 93.900 additional ("erase of end() - UB refused")
            goneKey = self~keyText(object, goneCell); self~endValue(object~value[goneKey]); object~value~remove(goneKey)
            return .CppValue~new("iterator", .CppDir~of("holder", self~setInOrder(object), "key", args[1]~value["key"]))
          end
          if args[1]~type = "iterator" then goneKey = self~keyText(object, args[1]~value["holder"][args[1]~value["key"]]); else goneKey = self~keyText(object, args[1])
          was = object~value~hasIndex(goneKey)
          if was then do; self~endValue(object~value[goneKey]); object~value~remove(goneKey); end
          return .CppValue~new("size_t", was)
        end
        when member = "clear" then do; object~value = .directory~new; return .CppValue~new("void", 0); end
        when member = "empty" then return .CppValue~new("bool", object~value~items = 0)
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
          else if left(elemType, 5) = "pair<", args~items = 2 then made = self~elementFrom(.CppValue~new("initlist", args), elemType)
          else if args~items = 0 then made = self~defaultValue(elemType)
          else if args~items = 1 then made = self~store(args[1], elemType)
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
          made = self~store(args[1], self~elementType(object~type))
          self~vectorRoom(object, object~value~items + 1)
          object~value~append(made)
          return .CppValue~new("void", 0)
        end
        when member = "size" then return .CppValue~new("size_t", object~value~items)
        when member = "insert" then do
          if args~items = 1 then do                                   /* a hive finds its own place */
            if left(object~type, 5) \= "hive<" then raise syntax 93.900 additional ("insert without a place - not supported")
            object~value~append(self~store(args[1], self~elementType(object~type)))
            return .CppValue~new("void", 0)
          end
          if args[1]~type \= "iterator" then raise syntax 93.900 additional ("insert without a place - not supported")
          at = args[1]~value["key"]; new = .array~new; elemType = self~elementType(object~type)
          if at < 1 | at > object~value~items + 1 then raise syntax 93.900 additional ("insert outside the vector - UB refused")
          if args~items = 2 then new~append(self~store(args[2], elemType))
          else if args[2]~type = "iterator" then do k = args[2]~value["key"] to args[3]~value["key"] - 1; new~append(self~place(args[2]~value["holder"][k], elemType)); end
          else do args[2]~value; new~append(self~place(self~named(args[3]), elemType)); end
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
        when member = "rbegin" | member = "rend" | member = "crbegin" | member = "crend" then return self~mirror(object~value, object~value, member)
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
      ref = .CppDir~of("holder", .array~of(object), "key", 1)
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
      self~alive(object~value)
      self~objectConst = self~constOf(callee, scope, thisObject)
      if callee["arrow"] \= 1 then self~objectConst = self~constOf(callee["object"], scope, thisObject)
      m = self~findMethod(object~value~className, member, args~items, args)
      if staticClass \= "", staticClass \= object~value~className, self~classes~hasIndex(staticClass) then do
        staticMethod = self~findMethod(staticClass, member, args~items, args)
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
    self~pendingTemplateArgs = .nil
    if callee~hasIndex("templateArgs"), wordpos(substr(name, lastpos(":", name) + 1), "static_cast dynamic_cast const_cast reinterpret_cast make_unique make_shared get") = 0 then self~pendingTemplateArgs = self~templateArgsOf(callee["templateArgs"], scope, thisObject)
    if callee["node"] \= "name" then do
      calleeValue = self~eval(callee, scope, thisObject)
      if calleeValue~type = "functionptr" then return self~callFunction(calleeValue~value, args, thisObject)
      if calleeValue~type = "lambda" then return self~callLambda(calleeValue, args, thisObject)
      if calleeValue~value~isA(.CppObject) | left(calleeValue~type, 9) = "function<" then return self~callable(calleeValue, args, thisObject)
    end
    maybeLambda = scope~lookup(name)
    if thisObject~isA(.CppObject) then do                                       /* a member hides what the program has outside */
      at = self~placeOf(name, scope, thisObject)
      if at \= .nil then maybeLambda = at["holder"][at["key"]]
      if maybeLambda \= .nil, at \= .nil, at["holder"] == self~globals~vars, self~findMethod(thisObject~className, name, args~items) \= .nil then maybeLambda = .nil
    end
    if maybeLambda \= .nil, maybeLambda~type = "comparator" then return self~callable(maybeLambda, args, thisObject)
    if maybeLambda \= .nil, maybeLambda~type \= "functionptr", maybeLambda~type \= "lambda", \maybeLambda~value~isA(.CppObject), left(maybeLambda~type, 9) \= "function<" then ,
      raise syntax 93.900 additional ("calling non-function" name "of type" maybeLambda~type "- refused")
    if maybeLambda \= .nil, maybeLambda~type = "functionptr" then do
      if maybeLambda~value~isA(.Directory) then ,
        raise syntax 93.900 additional ("calling through mismatched function pointer signature - UB refused")
      return self~callFunction(maybeLambda~value, args, thisObject)
    end
    if maybeLambda = .nil, thisObject~isA(.CppObject), thisObject~fields~hasIndex(name) then maybeLambda = thisObject~fields[name]
    if maybeLambda \= .nil, maybeLambda~value~isA(.CppObject) then do
      self~objectConst = self~constOf(callee, scope, thisObject)
      m = self~findMethod(maybeLambda~value~className, "operator()", args~items)
      if m \= .nil then return self~invoke(m, args, maybeLambda~value)
    end
    if maybeLambda \= .nil, left(maybeLambda~type, 9) = "function<" then return self~callable(maybeLambda, args, thisObject)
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
    if callee["node"] = "name", callee~hasIndex("templateArgs"), classes~hasIndex(name) then return self~fresh(self~construct(name || "<" || callee["templateArgs"]~toString("L", ",") || ">", args))
    known = self~boundType(name)
    if known \== name, callee["node"] = "name", args~items = 0, wordpos(changestr("std::", left(known, pos("<", known"<") - 1), ""), self~FUNCTORS) > 0 then return self~defaultValue(known)
    if known \== name, callee["node"] = "name", self~isPlainType(known) then do
      if args~items = 0 then return self~defaultValue(known)
      if \classes~hasIndex(known) then return self~convert(args[1], known)
      name = known
    end
    if classes~hasIndex(name) then do
      if args~items = 1, args[1]~value~isA(.CppObject), self~classIsA(args[1]~value~className, name) then return self~fresh(self~place(args[1], name))
      return self~fresh(self~construct(name, args))
    end
    if wordpos(name, "int double float bool char string long std::string") > 0 then do
      if name = "std::string" then name = "string"
      if args~items = 0 then return self~defaultValue(name)
      if name = "string", args~items >= 2, args[1]~type = "iterator" then return self~textOf(args[1], args[2])
      if name = "string", args~items >= 2 then return self~textFrom(args)
      return self~convert(args[1], name)
    end
    if args~items >= 2, left(name, 5) = "std::" | wordpos(name, self~ALGORITHMS) > 0, wordpos(substr(name, lastpos(":", name) + 1), self~ALGORITHMS) > 0, \self~isUserFunction(name, args~items, thisObject) then do ai = 1 to args~items
      args[ai] = self~asIterator(args[ai])
    end
    select
      when self~isUserFunction(name, args~items, thisObject) then nop      /* the program's own find is not std::find */
      when args~items > 0, self~reorders(name, args) then raise syntax 93.900 additional (name "by reverse iterators - not supported yet")
      when self~isAlgorithm(name, args) then return self~algorithm(name, args, node, scope, thisObject)
      when name = "min" | name = "std::min" then do
        if args~items = 1, args[1]~value~isA(.Array) then do
          best = args[1]~value[1]
          do cand over args[1]~value
            if self~order(cand, best) < 0 then best = cand
          end
          return best
        end
        if args~items > 2 then do; if self~before(args[2], args[1], args[3], thisObject) then return args[2]; return args[1]; end
        if self~order(args[2], args[1]) < 0 then return args[2]
        return args[1]
      end
      when name = "max" | name = "std::max" then do
        if args~items = 1, args[1]~value~isA(.Array) then do
          best = args[1]~value[1]
          do cand over args[1]~value
            if self~order(cand, best) > 0 then best = cand
          end
          return best
        end
        if args~items > 2 then do; if self~before(args[1], args[2], args[3], thisObject) then return args[2]; return args[1]; end
        if self~order(args[1], args[2]) < 0 then return args[2]
        return args[1]
      end
      when wordpos(name, "max_element std::max_element min_element std::min_element") > 0 then do
        holder = args[1]~value["holder"]; bestAt = args[1]~value["key"]; lastAt = args[2]~value["key"]
        compare = .nil; if args~items > 2 then compare = args[3]
        do ci = bestAt + 1 to lastAt - 1
          if pos("max", name) > 0 then better = self~before(holder[bestAt], holder[ci], compare, thisObject)
          else better = self~before(holder[ci], holder[bestAt], compare, thisObject)
          if better then bestAt = ci
        end
        return .CppValue~new("iterator", self~shifted(args[1]~value, bestAt - args[1]~value["key"]))
      end
      when name = "partial_sort" | name = "std::partial_sort" then do
        holder = args[1]~value["holder"]
        lo = args[1]~value["key"]; mid = args[2]~value["key"]; hi = args[3]~value["key"] - 1
        compare = .nil; if args~items > 3 then compare = args[4]
        do pi = lo to hi
          do pj = pi + 1 to hi
            if self~before(holder[pj], holder[pi], compare, thisObject) then do
              tmpCell = holder[pi]; holder[pi] = holder[pj]; holder[pj] = tmpCell
            end
          end
        end
        return .CppValue~new("void", 0)
      end
      when name = "isalpha" | name = "std::isalpha" then return .CppValue~new("int", (args[1]~value >= 65 & args[1]~value <= 90) | (args[1]~value >= 97 & args[1]~value <= 122))
      when name = "isdigit" | name = "std::isdigit" then return .CppValue~new("int", args[1]~value >= 48 & args[1]~value <= 57)
      when name = "toupper" | name = "std::toupper" then return .CppValue~new("int", args[1]~value - 32 * (args[1]~value >= 97 & args[1]~value <= 122))
      when name = "tolower" | name = "std::tolower" then return .CppValue~new("int", args[1]~value + 32 * (args[1]~value >= 65 & args[1]~value <= 90))
      when name = "rotate" | name = "std::rotate" then do
        holder = args[1]~value["holder"]
        lo = args[1]~value["key"]; mid = args[2]~value["key"]; hi = args[3]~value["key"] - 1
        compare = .nil; if args~items > 3 then compare = args[4]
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
      when wordpos(name, "next_permutation prev_permutation std::next_permutation std::prev_permutation") > 0 then do
        holder = args[1]~value["holder"]; first = args[1]~value["key"]; last = args[2]~value["key"] - 1
        compare = .nil; if args~items > 2 then compare = args[3]
        back = pos("prev", name) > 0; found = 0
        do at = last - 1 to first by -1 while \found
          if back then found = self~before(holder[at + 1], holder[at], compare, thisObject); else found = self~before(holder[at], holder[at + 1], compare, thisObject)
          if found then leave
        end
        if found then do
          do with = last by -1
            if back then fits = self~before(holder[with], holder[at], compare, thisObject); else fits = self~before(holder[at], holder[with], compare, thisObject)
            if fits then leave
          end
          held = holder[at]; holder[at] = holder[with]; holder[with] = held
          self~turn(holder, at + 1, last)
        end
        else self~turn(holder, first, last)
        if args[1]~value~hasIndex("stringCell") then self~writeBack(args[1]~value)
        return .CppValue~new("bool", found)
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
          if args[1]~value~hasIndex("stringCell") then self~writeBack(args[1]~value)
        end
        return .CppValue~new("void", 0)
      end
      when wordpos(name, "any_of all_of none_of std::any_of std::all_of std::none_of") > 0 then do
        yes = 0; no = 0
        do elem over self~rangeItems(args[1], args[2])
          if self~truthOf(self~callable(args[3], .array~of(elem), thisObject)) then yes += 1; else no += 1
          if pos("all_of", name) > 0, no > 0 then leave
          if pos("all_of", name) = 0, yes > 0 then leave
        end
        if pos("any_of", name) > 0 then return .CppValue~new("bool", yes > 0)
        if pos("all_of", name) > 0 then return .CppValue~new("bool", no = 0)
        return .CppValue~new("bool", yes = 0)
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
      when name = "gcd" | name = "std::gcd" | name = "lcm" | name = "std::lcm" then do
        ga = abs(args[1]~value); gb = abs(args[2]~value)
        do while gb \= 0
          gt = ga // gb; ga = gb; gb = gt
        end
        kind = self~commonType(args[1]~type, args[2]~type); if kind = "" then kind = "int"
        if ga = 0 then return .CppValue~new(kind, 0)
        if pos("lcm", name) = 0 then return .CppValue~new(kind, ga)
        ga = abs(args[1]~value * args[2]~value) % ga
        if kind = "int", ga > 2147483647 then raise syntax 93.900 additional ("lcm does not fit int - UB refused")
        return .CppValue~new(kind, ga)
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
          if prevValue == .nil then keep = 1
          else if args~items > 2 then keep = \self~truthOf(self~callable(args[3], .array~of(prevValue, items[ri]), thisObject))
          else keep = \self~same(items[ri], prevValue)
          if keep then do
            items[writePos] = items[ri]
            prevValue = items[ri]
            writePos += 1
          end
        end
        return .CppValue~new("iterator", .CppDir~of("holder", items, "key", writePos))
      end
      when name = "remove" | name = "std::remove" then do
        items = args[1]~value["holder"]
        writePos = args[1]~value["key"]
        do ri = args[1]~value["key"] to args[2]~value["key"] - 1
          if \self~same(items[ri], args[3]) then do
            items[writePos] = items[ri]
            writePos += 1
          end
        end
        return .CppValue~new("iterator", .CppDir~of("holder", items, "key", writePos))
      end
      when name = "find" | name = "std::find" then do
        holder = args[1]~value["holder"]
        do fi = args[1]~value["key"] to args[2]~value["key"] - 1
          if self~same(holder[fi], args[3]) then ,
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
          if self~same(elem, args[2]) then removedCount += 1
          else kept~append(elem)
        end
        args[1]~value = kept
        return .CppValue~new("size_t", removedCount)
      end
      when name = "to_string" | name = "std::to_string" then do
        if args[1]~type = "double" | args[1]~type = "float" then return .CppValue~new("string", cppFixed(args[1]~value, 6))
        return .CppValue~new("string", args[1]~toString)
      end
      when name = "string" | name = "std::string" then do
        if args~items >= 2 then return self~textFrom(args)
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
      when pos("numeric_limits", name) > 0 then do
        limited = "int"
        if callee~hasIndex("templateArgs") then limited = self~boundType(callee["templateArgs"][1])
        what = substr(name, lastpos(":", name) + 1)
        if limited = "double" | limited = "float" then do
          bits = 53; top = 1024; if limited = "float" then do; bits = 24; top = 128; end
          select
            when what = "max" then made = cppNearest((2 - 2 ** (1 - bits)) * 2 ** (top - 1), bits)
            when what = "lowest" then made = -cppNearest((2 - 2 ** (1 - bits)) * 2 ** (top - 1), bits)
            when what = "min" then made = cppNearest(2 ** (2 - top), bits)
            when what = "epsilon" then made = 2 ** (1 - bits)
            when what = "infinity" then made = "inf"
            when what = "quiet_NaN" then made = "nan"
            otherwise raise syntax 93.900 additional ("numeric_limits<" || limited || ">::" || what "- not supported yet")
          end
          return .CppValue~new(limited, made)
        end
        limits = "int -2147483648 2147483647 unsigned 0 4294967295 long -9223372036854775808 9223372036854775807 size_t 0 18446744073709551615 short -32768 32767 char -128 127 bool 0 1"
        at = wordpos(limited, limits)
        if at = 0 | wordpos(what, "max min lowest") = 0 then raise syntax 93.900 additional ("numeric_limits<" || limited || ">::" || what "- not supported yet")
        if what = "max" then return .CppValue~new(limited, word(limits, at + 2))
        return .CppValue~new(limited, word(limits, at + 1))
      end
      when args~items = 0, wordpos(changestr("std::", left(name, pos("<", name"<") - 1), ""), self~FUNCTORS) > 0 then return .CppValue~new("comparator", changestr("std::", left(name, pos("<", name"<") - 1), ""))
      when (name = "swap" | name = "std::swap"), \self~functions~hasIndex("swap/2") then do
        refA = self~lvalue(node["args"][1], scope, thisObject)
        refB = self~lvalue(node["args"][2], scope, thisObject)
        cellA = refA["holder"][refA["key"]]
        cellB = refB["holder"][refB["key"]]
        if cellA~value~isA(.CppObject), cellB~value~isA(.CppObject), self~classes~hasIndex(cellA~value~className) then do
          held = self~place(self~movedView(cellA), "auto")                    /* as std::swap: one construction, two assignments */
          self~assignCell(cellA, cellB, cellA~type, 1)
          self~assignCell(cellB, held, cellB~type, 1)
          self~endValue(held)
          return .CppValue~new("void", 0)
        end
        tmpValue = cellA~value
        cellA~value = cellB~value
        cellB~value = tmpValue
        return .CppValue~new("void", 0)
      end
      when pos("::", name) > 0, self~classes~hasIndex(left(name, pos("::", name) - 1)) then do
        qualifiedClass = left(name, pos("::", name) - 1)
        qualifiedMethod = substr(name, pos("::", name) + 2)
        if callee~hasIndex("templateArgs") then do
          specClass = qualifiedClass || "<" || self~templateArgsOf(callee["templateArgs"], scope, thisObject)~toString("L", ",") || ">"
          if self~classes~hasIndex(specClass) then qualifiedClass = specClass
        end
        qm = self~findMethod(qualifiedClass, qualifiedMethod, args~items)
        if qm \= .nil then do
          if callee~hasIndex("templateArgs") then self~pendingBindings = self~classBindings(specClass)
          if thisObject = .nil then return self~invoke(qm, args, .CppObject~new(qualifiedClass))
          return self~invoke(qm, args, thisObject)
        end
        return self~callFunction(name, args, thisObject)
      end
      when wordpos(name, "__builtin_popcount __builtin_popcountll __builtin_popcountl std::popcount") > 0 then do
        bitsLeft = args[1]~value; if bitsLeft < 0 then bitsLeft += 18446744073709551616; ones = 0
        if args[1]~value < 0, args[1]~type = "int" then bitsLeft = args[1]~value + 4294967296
        do while bitsLeft > 0; ones += bitsLeft // 2; bitsLeft = bitsLeft % 2; end
        return .CppValue~new("int", ones)
      end
      when self~isMaths(name, args) then return self~maths(name, args)
      when name = "stoi" | name = "std::stoi" then return .CppValue~new("int", trunc(args[1]~value + 0))
      when name = "stod" | name = "std::stod" then return .CppValue~new("double", cppNearest(args[1]~value + 0, 53))
      when name = "stof" | name = "std::stof" then return .CppValue~new("float", cppNearest(args[1]~value + 0, 24))
      when name = "stol" | name = "std::stol" | name = "stoll" | name = "std::stoll" then return .CppValue~new("long", trunc(args[1]~value + 0))
      when wordpos(substr(name, lastpos(":", name) + 1), "runtime_error logic_error out_of_range invalid_argument bad_alloc length_error domain_error range_error overflow_error underflow_error exception bad_cast") > 0 then do
        excObject = .CppObject~new("exception")
        if args~items = 0 then excObject~fields["message"] = .CppValue~new("string", name)
        else excObject~fields["message"] = .CppValue~new("string", args[1]~toString)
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
        compare = .nil; if args~items > 1 then compare = args[2]
        self~sortCells(items, 1, items~items, compare, thisObject)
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
      when name = "move" | name = "std::move" then do
        if args~items \= 1 then raise syntax 93.900 additional ("std::move of a range - not supported")
        return self~movedView(args[1])
      end
      when name = "forward" | name = "std::forward" then do
        bindings = .nil
        if self~callDepth > 0 then bindings = self~bindingStack[self~callDepth]
        if bindings \= .nil, callee~hasIndex("templateArgs"), bindings["rvalue" node["callee"]["templateArgs"][1]] = 1 then return self~movedView(args[1])
        return args[1]
      end
      when name = "make_pair" | name = "std::make_pair" then do
        if args~items \= 2 then raise syntax 93.900 additional ("make_pair of" args~items "values - does not compile")
        both = .CppObject~new("pair"); both~fields["first"] = self~place(self~named(args[1]), "auto"); both~fields["second"] = self~place(self~named(args[2]), "auto")
        do half over .array~of("first", "second"); if both~fields[half]~isLiteral then both~fields[half] = self~convert(both~fields[half], "string"); end
        return .CppValue~new("pair", both)
      end
      when name = "make_tuple" | name = "std::make_tuple" then do
        held = .array~new; do arg over args; held~append(self~place(self~named(arg), "auto")); end
        return .CppValue~new("tuple<int>", held)
      end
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
      when wordpos(name, "sort std::sort stable_sort std::stable_sort") > 0 then do
        sortOffset = 0
        if args[1]~type = "iterator" then do
          items = args[1]~value["holder"]
          sortOffset = args[1]~value["key"] - 1
          sortCount = args[2]~value["key"] - args[1]~value["key"]
          if args[1]~value~hasIndex("mirrored"), \args[1]~value~hasIndex("mirrorOf") then raise syntax 93.900 additional (name "by reverse iterators of this container - not supported yet")
        end
        else do
          items = args[1]~value
          sortCount = items~items
        end
        compare = .nil; if args~items > 2 then compare = args[3]
        self~sortCells(items, 1 + sortOffset, sortCount + sortOffset, compare, thisObject, 0)
        if args[1]~type = "iterator", args[1]~value~hasIndex("mirrorOf") then do                 /* the container itself, from its other end */
          whole = args[1]~value["mirrorOf"]
          do mi = 1 to items~items; whole[items~items - mi + 1] = items[mi]; end
        end
        if args[1]~type = "iterator", args[1]~value~hasIndex("stringCell") then self~writeBack(args[1]~value)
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
          return .CppValue~new("double", cppNearest(cppSqrt(re * re + im * im)))
        end
        kind = args[1]~type
        if kind = "double" | kind = "float" then do
          if left(args[1]~value, 1) == "-" then return .CppValue~new(kind, cppNegate(args[1]~value))
          return .CppValue~new(kind, args[1]~value)
        end
        if wordpos(kind, "char short bool") > 0 | kind = "signed char" | kind = "unsigned char" | kind = "unsigned short" then kind = "int"
        if (kind = "int" & args[1]~value = -2147483648) | args[1]~value = -9223372036854775808 then raise syntax 93.900 additional ("abs of the smallest" kind "- UB refused")
        return .CppValue~new(kind, abs(args[1]~value))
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
            if args[3]~value~hasIndex("stringCell") then self~writeBack(args[3]~value)
          end
          return args[3]
        end
        do elem over self~rangeItems(args[1], args[2])
          mapped = self~callLambda(args[4], .array~of(elem), thisObject)
          args[3]~value~append(mapped~copy)
        end
        return args[3]
      end
      when (name = "find_if" | name = "std::find_if"), args[1]~type = "iterator" then do
        holder = args[1]~value["holder"]
        do fi = args[1]~value["key"] to args[2]~value["key"] - 1
          if self~callLambda(args[3], .array~of(holder[fi]), thisObject)~truthy then return .CppValue~new("iterator", .CppDir~of("holder", holder, "key", fi))
        end
        return args[2]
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
        total = self~place(args[3], "auto")                          /* the sum has the type of its start */
        do elem over self~rangeItems(args[1], args[2])
          if args~items > 3 then total = self~convert(self~callable(args[4], .array~of(total, elem), thisObject), args[3]~type)
          else total = self~convert(self~evalBinary(.CppDir~of("node", "binary", "op", "+", "left", self~asLiteral(total), "right", self~asLiteral(elem)), scope, thisObject), args[3]~type)
        end
        return total
      end
      when name = "count" | name = "std::count" then do
        found = 0
        do elem over self~rangeItems(args[1], args[2])
          if self~same(elem, args[3]) then found += 1
        end
        return .CppValue~new("size_t", found)
      end
      when name = "any_cast" | name = "std::any_cast" then return args[1]~value
      when wordpos(substr(name, lastpos(":", name) + 1), "dynamic_pointer_cast static_pointer_cast") > 0 then do
        targetType = self~boundType(callee["templateArgs"][1]); given = args[1]
        if left(given~type, 11) \= "shared_ptr<" then raise syntax 93.900 additional (name "of a" given~type "- does not compile")
        if given~value = .nil then return .CppValue~new("shared_ptr<" || targetType || ">", .nil)
        target = given~value["holder"][given~value["key"]]
        if \self~classIsA(target~value~className, targetType) then do
          if pos("static", name) > 0 then raise syntax 93.900 additional ("cast of a" target~value~className "to" targetType || ", which it is not - UB refused")
          return .CppValue~new("shared_ptr<" || targetType || ">", .nil)
        end
        shared = self~place(self~named(given), given~type)
        shared~type = "shared_ptr<" || targetType || ">"
        return self~fresh(shared)
      end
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
        if right(targetType, 2) = "&&" then return self~movedView(args[1])
        if right(targetType, 1) = "&", args[1]~value~isA(.CppObject) then do
          bare = strip(targetType, "T", "&")
          if self~classes~hasIndex(self~boundType(bare)), \self~classIsA(args[1]~value~className, self~boundType(bare)) then ,
            raise syntax 93.900 additional ("cast of a" args[1]~value~className "to" bare || ", which it is not - UB refused")
          return args[1]
        end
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
            return self~fresh(.CppValue~new(ptrKind || targetType || ">", .CppDir~of("holder", .array~of(object), "key", 1, "refcount", .array~of(1))))
          end
          cell = self~defaultValue(targetType)
          if args~items > 0 then cell = self~convert(args[1], targetType)
          return self~fresh(.CppValue~new(ptrKind || targetType || ">", .CppDir~of("holder", .array~of(cell), "key", 1, "refcount", .array~of(1))))
        end
        raise syntax 93.900 additional ("make_unique needs template argument")
      end
      otherwise nop
    end
    if thisObject \= .nil then do
      dispatchClass = thisObject~className
      if self~currentDtorClass \= .nil, self~classes~hasIndex(self~currentDtorClass) then dispatchClass = self~currentDtorClass
      self~objectConst = self~thisConst
      m = self~findMethod(dispatchClass, name, args~items, args)
      if m \= .nil then return self~invoke(m, args, thisObject)
    end
    return self~callFunction(name, args, thisObject)
  end
  called = self~eval(callee, scope, thisObject)                     /* (*self)(n), (p * q)(2), table[i](x) */
  if called~type = "comparator" | called~type = "functionptr" | called~type = "lambda" | called~value~isA(.CppObject) | left(called~type, 9) = "function<" then return self~callable(called, args, thisObject)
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
    bare = strip(type, "T", "&")
    if bindings~hasIndex(bare) then return bindings[bare] || "&"
  end
  if pos("<", type) = 0, right(type, 1) \= "*", right(type, 1) \= "]" then return type
  return self~substitute(type, bindings)
::method substitute                        /* the parameters in a type, each by what it stands for */
  use strict arg type, bindings
  bound = ""; at = 1
  do while at <= length(type)
    stop = verify(type, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789:", "N", at); if stop = 0 then stop = length(type) + 1
    if stop = at then do; bound ||= substr(type, at, 1); at += 1; iterate; end
    word = substr(type, at, stop - at); if bindings~hasIndex(word) then word = bindings[word]
    bound ||= word; at = stop
  end
  return bound
::method isPlainType
  use strict arg type
  if self~classes~hasIndex(type) | self~classes~hasIndex(left(type, max(1, pos("<", type) - 1))) then return 1
  bare = strip(type, "T", "*")
  if pos("<", bare) > 0 then return wordpos(left(bare, pos("<", bare) - 1), "vector deque list array map set unordered_map unordered_set optional unique_ptr shared_ptr pair stack queue priority_queue") > 0
  return wordpos(bare, "bool char short int unsigned long size_t float double string string_view") > 0 | self~classes~hasIndex(bare) | bare = "unsigned long" | bare = "long long" | bare = "unsigned char" | bare = "signed char" | bare = "unsigned short"
::method deduce                            /* vector<T> given vector<int>: T is int */
  use strict arg pattern, given, params, bindings
  pattern = strip(strip(pattern, "T", "&")); given = strip(strip(given, "T", "&"))~changeStr("std::", "")
  if params~hasItem(pattern) then do
    if \bindings~hasIndex(pattern), datatype(given, "W") | self~isPlainType(given) then bindings[pattern] = given
    return
  end
  if right(pattern, 1) = "*", right(given, 1) = "*" then do; self~deduce(left(pattern, length(pattern) - 1), left(given, length(given) - 1), params, bindings); return; end
  if right(pattern, 1) = "*", right(given, 2) = "[]" then do; self~deduce(left(pattern, length(pattern) - 1), left(given, length(given) - 2), params, bindings); return; end
  if pos("<", pattern) = 0 | pos("<", given) = 0 then return
  if left(pattern, pos("<", pattern)) \= left(given, pos("<", given)) then return
  wanted = self~typeParts(pattern); have = self~typeParts(given)
  do pi = 1 to min(wanted~items, have~items); self~deduce(wanted[pi], have[pi], params, bindings); end
::method templateArgsOf
  use strict arg texts, scope, thisObject
  made = .array~new
  do text over texts; made~append(self~templateArg(text, scope, thisObject)); end
  return made
::method templateArg                       /* 3, N, N-1, T or vector<T>, as they are here */
  use strict arg text, scope, thisObject
  if datatype(text, "N") then return text
  if text = "true" then return 1
  if text = "false" then return 0
  bound = self~boundType(text); if bound \== text then return bound
  if self~classes~hasIndex(text) | pos("<", text) > 0 | pos("::", text) > 0 | right(text, 1) = "*" then return text
  if verify(text, "+-*/%(", "M") > 0 then do
    cell = self~eval(.CppParser~new(.CppLexer~tokenize(text || ";"))~parseExpression, scope, thisObject)
    return cell~value
  end
  cell = self~cellOf(text, scope, thisObject)
  if cell \= .nil, datatype(cell~value, "W") then return cell~value
  return text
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
      if at <= decl["templateParams"]~items, piece \= "" then bindings[decl["templateParams"][at]] = piece
      at += 1
      piece = ""
    end
    else piece ||= ch
  end
  if decl~hasIndex("templateDefaults") then do key over decl["templateDefaults"]; if \bindings~hasIndex(key) then bindings[key] = self~substitute(decl["templateDefaults"][key], bindings); end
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
    if self~hasConstructor(m["type"]) then return self~braced(m["type"], values)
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

/* ---- v33.0, Claude (Opus 5.6): one rule for how a value becomes an object ----
   A value has a category: 0 it has a name, 1 it is fresh, 2 std::move(x).
   place   an object of its own from a value: a fresh one is taken as it is
           (C++17 elision), a moved one is moved from, a named one is copied.
   store   the same through a reference parameter, as push_back does: a fresh
           object is moved from, and still ends with its full expression.
   fresh   puts an object on the list of temporaries.
   endTemporaries ends those that nobody took, the last one first.          */
::method isUserFunction                    /* a function or method of the program with this name, that takes so many arguments */
  use strict arg name, count, thisObject
  if pos("::", name) > 0 then return 0
  if self~functions~hasIndex(name || "/" || count) then return 1
  if thisObject~isA(.CppObject) then do
    if self~findMethod(thisObject~className, name, count) \= .nil then return 1
  end
  do key over self~functions
    parse var key fnName "/" fnCount
    if fnName \= name then iterate
    if \datatype(fnCount, "W") then iterate
    if fnCount < count then iterate
    if self~functions[key][1]["params"][count + 1]["default"] \= .nil then return 1
  end
  return 0
::method isSmart
  use strict arg type
  return (left(type, 11) = "shared_ptr<" | left(type, 11) = "unique_ptr<") & right(type, 1) = ">"
::method isBox                             /* holds one other value */
  use strict arg type
  return (left(type, 9) = "optional<" | left(type, 9) = "expected<" | left(type, 8) = "variant<") & right(type, 1) = ">" | type = "any"
::method unboxed                           /* *o, for an optional */
  use strict arg cell
  if cell~value = .nil then raise syntax 93.900 additional ("empty optional read with * or -> - UB refused")
  return cell~value
::method classIsA
  use strict arg className, ancestor
  if className = ancestor then return 1
  do while className \= ""
    if className = ancestor then return 1
    if \self~classes~hasIndex(className) then return left(className, pos("<", className"<") - 1) = left(ancestor, pos("<", ancestor"<") - 1)
    className = self~classes[className]["base"]
  end
  return 0
::method categoryOf
  use strict arg args, at
  return args[at]~category
::method isRvalue                          /* a value without a name; objects say so themselves */
  use strict arg node, value
  if value~value~isA(.CppObject) | self~isSmart(value~type) then return 0
  kind = node["node"]
  if kind = "literal" then return 1
  if kind = "unary" then return pos(node["op"], "-!~+") > 0
  if kind = "binary" then return wordpos(value~type, "int unsigned long short char bool float double string size_t") > 0 & wordpos(node["op"], "<< >>") = 0
  if kind = "call", node["callee"]["node"] = "name" then do
    key = node["callee"]["name"] || "/" || node["args"]~items
    if self~functions~hasIndex(key) then return right(self~functions[key][1]["type"], 1) \= "&"
    return wordpos(node["callee"]["name"], "std::string string std::to_string to_string") > 0
  end
  return 0
::method named                             /* the same value, used more than once: never taken */
  use strict arg value
  value~category = 0
  return value
::method bound                             /* what a reference is bound to */
  use strict arg value
  if value~category = 2, value~source \= .nil then return value~source
  return value
::method movedView                         /* std::move(x): x, that may be moved from */
  use strict arg cell
  if cell~category = 2 then return cell
  if cell~isConst = 1 then return cell
  view = .CppValue~new(cell~type, cell~value)
  view~initialized = cell~initialized
  view~tainted = cell~tainted
  view~capacity = cell~capacity
  view~keyCells = cell~keyCells
  view~category = 2
  view~source = cell
  return view
::method fresh
  use strict arg cell
  cell~category = 1
  if cell~temporary = 1 then return cell
  cell~temporary = 1
  self~temps~append(cell)
  return cell
::method endTemporaries
  use strict arg mark
  temps = self~temps
  do while temps~items > mark
    cell = temps[temps~items]
    temps~delete(temps~items)
    if cell~temporary = 0 then iterate
    cell~temporary = 0
    self~endValue(cell)
    cell~expired = 1
    if cell~value~isA(.CppObject) then self~expireFields(cell~value)
  end
::method place
  expose classes
  use strict arg value, type
  type = self~boundType(type)
  given = value~type
  if value~value~isA(.CppObject), given \= "pair" | classes~hasIndex("pair") then do
    own = value~value~className
    self~alive(value~value)
    if type = "auto" then type = own
    if value~category = 1, own = type | value~type = type then do
      value~category = 0; value~temporary = 0
      return value
    end
    if classes~hasIndex(type) | classes~hasIndex(left(type, pos("<", type"<") - 1)) then do
      if self~classIsA(own, type) then do
        made = self~construct(own~word(1), .array~of(value))
        if own \= type, classes~hasIndex(type) then made = self~construct(type, .array~of(value))
        if made~value~typeBindings = .nil then made~value~typeBindings = value~value~typeBindings
        if pos("<", value~type) > 0 then made~type = value~type
        return made
      end
      return self~convert(value, type)
    end
    if self~isBox(type) then return self~convert(value, type)
    return self~convert(value~copy, type)
  end
  if self~isBox(given), type = "auto" | self~isBox(type) then do
    if value~category = 1 then do; value~category = 0; value~temporary = 0; return value; end
    if type = "auto" then type = given
    if \value~value~isA(.CppValue) then return .CppValue~new(type, value~value)
    inner = value~value
    if value~category = 2 then inner = self~movedView(inner)
    return .CppValue~new(type, self~place(inner, "auto"))
  end
  if value~category = 1, type = "auto" | type = given, value~value~isA(.Array) | value~value~isA(.Directory) | value~value~isA(.CppValue) then do
    value~category = 0; value~temporary = 0                    /* a fresh container or closure is taken as it is */
    return value
  end
  if left(given, 9) = "function<", type = "auto" | left(type, 9) = "function<" then do
    if type = "auto" then type = given
    if \value~value~isA(.CppValue) then return .CppValue~new(type, value~value)
    return .CppValue~new(type, self~place(value~value, "auto"))
  end
  if left(type, 9) = "function<", given = "lambda" | given = "functionptr" then return .CppValue~new(type, self~place(value, "auto"))
  if given = "lambda", type = "auto" then do                    /* a closure has its own copy of what it captured by value */
    if \value~value~hasIndex("byValue") then return value~copy
    copyOf = .CppDir~of
    do key over value~value; copyOf[key] = value~value[key]; end
    copyOf["captures"] = .directory~new; copyOf["ownCaptures"] = .array~new
    do capName over value~value["captures"]
      held = value~value["captures"][capName]
      if value~value["byValue"]~hasItem(capName), held~isA(.CppValue) then do
        if value~category = 2 then held = self~movedView(held)
        held = self~place(held, "auto")
        if self~owns(held) then copyOf["ownCaptures"]~append(held)
      end
      copyOf["captures"][capName] = held
    end
    return .CppValue~new("lambda", copyOf)
  end
  if self~isSmart(given), self~isSmart(type) | type = "auto" then do
    if type = "auto" then type = given
    made = .CppValue~new(type, value~value)
    select
      when value~category = 1 then do; value~temporary = 0; value~value = .nil; end
      when value~category = 2 then do; value~source~value = .nil; value~value = .nil; end
      when left(given, 11) = "unique_ptr<" then do
        if value~value \= .nil then raise syntax 93.900 additional ("copy of a unique_ptr - this does not compile, use std::move")
      end
      otherwise if made~value~isA(.Directory), made~value~hasIndex("refcount") then made~value["refcount"][1] += 1
    end
    return made
  end
  if value~category = 2, value~source \= .nil, value~value~isA(.Array) | given = "string" then do
    if value~value~isA(.Array), pos("[", given) = 0, left(given, 5) \= "pair<", left(given, 6) \= "tuple<", left(given, 6) \= "array<" then do
      made = .CppValue~new(given, value~value)
      made~capacity = value~capacity
      value~source~value = .array~new; value~source~capacity = 0
      if type \= "auto" then made~type = type
      return made
    end
    if given = "string", wordpos(type, "string auto") > 0 then do
      made = .CppValue~new("string", value~value)
      value~source~value = ""
      return made
    end
  end
  if value~value~isA(.Array), value~value~items > 0, pos("[", type) = 0, value~category \= 1 then do
    first = value~value[1]
    if first~isA(.CppValue), first~value~isA(.CppObject) | self~isSmart(first~type), first~type \= "pair" then do
      items = .array~new
      do item over value~value; items~append(self~place(item, "auto")); end
      if type = "auto" then type = given
      return .CppValue~new(type, items)
    end
  end
  if type = "auto" then return value~copy
  made = self~convert(value, type)                    /* a pointer points at the array itself, not at a copy of it */
  if made == value then return value~copy
  if made~value~isA(.Array), made~value == value~value, left(type, 5) \= "span<" then return made~copy
  return made
::method store
  use strict arg value, type, whole = 0
  if value~category = 1, \whole then do
    if value~value~isA(.CppObject), value~type \= "pair" then do
      view = self~movedView(self~named(value))
      return self~place(view, type)
    end
  end
  if whole, value~value~isA(.CppObject), value~type \= "pair", value~category = 1 then do
    made = self~construct(value~value~className, .array~of(self~named(value)))   /* the list is const: its items are copied out */
    return made
  end
  return self~place(value, type)
::method returned                          /* what return gives: a local variable is built in place or moved */
  use strict arg value, node, scope
  want = strip(strip(self~returnType, "T", "&"))
  if \(self~owns(value) | value~value~isA(.CppObject) | self~isBox(value~type) | self~isBox(want) | value~type = "lambda" | left(want, 9) = "function<") then do
    if value~category = 0, \value~value~isA(.Directory), \value~value~isA(.Array), value~value \= .nil then do
      taken = .CppValue~new(value~type, value~value); taken~tainted = value~tainted; taken~initialized = value~initialized
      return taken
    end
    return value
  end
  if value~type = "pair" | value~type = "initlist" then return value
  if self~isBox(want), \self~isBox(value~type) then do
    if value~category = 0, node["node"] = "name", self~isLocalName(node["name"], scope, value) then value = self~movedView(value)
    made = self~convert(value, want)
    made~category = 1
    return made
  end
  if value~category = 1 then do
    if value~value~isA(.CppObject), \self~sameWant(want, value) then return value
    value~temporary = 0
    return value
  end
  if value~category = 0, node["node"] = "name" then do
    if self~isLocalName(node["name"], scope, value) then do
      if node["name"] = self~returnName, self~sameWant(want, value) then do
        value~category = 1
        return value
      end
      value = self~movedView(value)
    end
  end
  if value~value~isA(.CppObject), want \= "auto", self~classes~hasIndex(want) = 0, pos("<", want) > 0 then return value
  made = self~place(value, want)
  made~category = 1
  return made
::method isLocalName
  use strict arg name, scope, value
  s = scope
  do while s \= .nil, s \= self~globals
    if s~vars~hasIndex(name) then return \s~refs~hasIndex(name) & \value~isStatic
    s = s~parent
  end
  return 0
::method builtInPlace                      /* the variable that every return of this function names, or "" */
  use strict arg decl
  if decl~hasIndex("returnsOnly") then return decl["returnsOnly"]
  names = .directory~new
  self~collectReturns(decl["body"], names)
  only = ""
  if names~items = 1 then do nameFound over names; only = nameFound; end
  do p over decl["params"]; if p["name"] = only then only = ""; end
  if only = " " then only = ""
  decl["returnsOnly"] = only
  return only
::method collectReturns private
  use strict arg node, names
  if node~isA(.Array) then do; do item over node; self~collectReturns(item, names); end; return; end
  if \node~isA(.Directory) then return
  if node~hasIndex("node") then do
    if node["node"] = "lambda" | node["node"] = "class" then return
    if node["node"] = "return" then do
      found = " "
      if node["expr"] \= .nil, node["expr"]["node"] = "name" then found = node["expr"]["name"]
      names[found] = 1
      return
    end
  end
  do key over node
    if node[key]~isA(.Array) | node[key]~isA(.Directory) then self~collectReturns(node[key], names)
  end
::method copyConstructor                   /* the user's own copy or move constructor for a value of this category, or .nil */
  use strict arg className, category
  plain = left(className, pos("<", className"<") - 1)
  copies = .nil; moves = .nil; deletedCopy = 0; deletedMove = 0
  do m over self~classes[className]["members"]
    if m["node"] \= "ctor", m["node"] \= "deletedctor" then iterate
    if m["params"]~items = 0 then iterate
    first = m["params"][1]["type"]
    if right(first, 1) \= "&" then iterate
    bare = strip(strip(first, "T", "&"))
    if left(bare, pos("<", bare"<") - 1) \= plain then iterate
    if m["params"]~items > 1, m["params"][2]["default"] = .nil then iterate
    if right(first, 2) = "&&" then do; moves = m; deletedMove = (m["node"] = "deletedctor"); end
    else do; copies = m; deletedCopy = (m["node"] = "deletedctor"); end
  end
  if category > 0, moves \= .nil then do
    if deletedMove then raise syntax 93.900 additional ("move of" className "is deleted - this does not compile")
    if moves["defaulted"] = 1 then return .nil
    return moves
  end
  if copies = .nil, moves \= .nil then raise syntax 93.900 additional ("copy of" className "is deleted: it has a move constructor - this does not compile")
  if copies = .nil then return .nil
  if deletedCopy then raise syntax 93.900 additional ("copy of" className "is deleted - this does not compile")
  if copies["defaulted"] = 1 then return .nil
  return copies
::method movesByMember                     /* has it a move constructor that moves each member? */
  use strict arg className
  if \self~classes~hasIndex(className) then return 1
  plain = left(className, pos("<", className"<") - 1)
  do m over self~classes[className]["members"]
    if m["node"] = "ctor", m["params"]~items > 0 then do
      first = m["params"][1]["type"]; bare = strip(strip(first, "T", "&"))
      if right(first, 1) = "&", left(bare, pos("<", bare"<") - 1) = plain then return right(first, 2) = "&&" & m["defaulted"] = 1
    end
  end
  do m over self~classes[className]["members"]                 /* a destructor or an assignment of its own: no move is made up */
    if m["node"] = "dtor" then return 0
    if m["node"] = "method", m["name"] = "operator=" then return 0
  end
  return 1
::method memberwise                        /* the copy or move constructor that the compiler makes up */
  use strict arg className, from, object, moving
  decl = self~classes[className]; base = decl["base"]
  if base \= "" then do
    if self~classes~hasIndex(base) then do
      if moving then given = self~movedView(self~bound(from)); else given = self~plainView(from)
      self~initialise(base, .array~of(given), object)
    end
    else if from~value~fields~hasIndex("message") then object~fields["message"] = from~value~fields["message"]~copy
  end
  if decl["kind"] = "union" then do
    shared = .nil
    do name over from~value~fields
      if shared = .nil then shared = from~value~fields[name]~copy
      object~fields[name] = shared
    end
    return
  end
  do m over decl["members"]
    if m["node"] \= "field" then iterate
    if m~hasIndex("static"), m["static"] then iterate
    if from~value~fields~hasIndex(m["name"]) then object~fields[m["name"]] = self~memberCopy(from~value~fields[m["name"]], m["type"], moving)
  end
::method plainView                         /* the same object, as something that has a name */
  use strict arg cell
  if cell~category = 0 then return cell
  view = .CppValue~new(cell~type, cell~value)
  view~initialized = cell~initialized
  return view
::method memberCopy
  use strict arg cell, type, moving
  if right(type, 1) = "&" then return cell
  if right(type, 2) = "[]", cell~value~isA(.Array) then do
    items = .array~new
    elem = left(type, length(type) - 2)
    do item over cell~value; items~append(self~memberCopy(item, elem, moving)); end
    made = .CppValue~new(cell~type, items)
  end
  else if cell~value~isA(.CppObject) | cell~value~isA(.Array) | self~isSmart(cell~type) | cell~type = "string" then do
    given = cell
    if moving then given = self~movedView(cell)
    made = self~place(given, "auto")
  end
  else made = cell~copy
  made~initialized = cell~initialized
  return made
::method assignMembers                     /* the assignment that the compiler makes up */
  use strict arg className, from, object, moving
  if from~value == object then return
  decl = self~classes[className]
  if decl = .nil then do
    if className \= "pair" then raise syntax 93.900 additional ("assignment of a" className "- not supported yet")
    do half over .array~of("first", "second")
      given = from~value~fields[half]; if moving then given = self~movedView(given)
      if object~fields[half]~value~isA(.Directory) | object~fields[half]~value~isA(.Array) | object~fields[half]~value = .nil then object~fields[half]~value = self~place(given, "auto")~value
      else self~put(object~fields[half], given)
    end
    return
  end
  if decl["base"] \= "", self~classes~hasIndex(decl["base"]) then do
    baseAssign = self~findMethod(decl["base"], "operator=", 1, .array~of(from))
    if baseAssign \= .nil then self~invoke(baseAssign, .array~of(from), object)
    else self~assignMembers(decl["base"], from, object, moving & self~movesByMember(decl["base"]))
  end
  if from~value~fields~hasIndex("message") then object~fields["message"] = from~value~fields["message"]~copy
  if decl["kind"] = "union" then do
    do name over from~value~fields; object~fields[name]~value = from~value~fields[name]~value; object~fields[name]~type = from~value~fields[name]~type; object~fields[name]~initialized = from~value~fields[name]~initialized; end
    return
  end
  do m over decl["members"]
    if m["node"] \= "field" then iterate
    if m~hasIndex("static"), m["static"] then iterate
    if \from~value~fields~hasIndex(m["name"]) then iterate
    self~assignCell(object~fields[m["name"]], from~value~fields[m["name"]], m["type"], moving)
  end
::method assignCell                        /* existing = given, for a member or an element */
  use strict arg existing, given, type, moving
  if existing~value~isA(.CppObject), given~value~isA(.CppObject), self~classes~hasIndex(existing~value~className) then do
    view = given
    if moving then view = self~movedView(given)
    m = self~findMethod(existing~value~className, "operator=", 1, .array~of(view))
    if m \= .nil then self~invoke(m, .array~of(view), existing~value)
    else self~assignMembers(existing~value~className, view, existing~value, moving & self~movesByMember(existing~value~className))
    existing~initialized = 1
    return
  end
  if right(type, 2) = "[]", existing~value~isA(.Array) then do
    do i = 1 to min(existing~value~items, given~value~items); self~assignCell(existing~value[i], given~value[i], left(type, length(type) - 2), moving); end
    return
  end
  old = .CppValue~new(existing~type, existing~value)
  made = self~memberCopy(given, type, moving)
  existing~value = made~value; existing~initialized = given~initialized; existing~capacity = made~capacity
  self~endValue(old)
::method movesSafely                       /* at growth: may an element be moved, and may it end at once? */
  use strict arg className, asMove
  if \self~classes~hasIndex(className) then return 1
  plain = left(className, pos("<", className"<") - 1)
  copies = .nil; moves = .nil
  do m over self~classes[className]["members"]
    if m["node"] = "ctor", m["params"]~items = 1 then do
      first = m["params"][1]["type"]; bare = strip(strip(first, "T", "&"))
      if right(first, 1) = "&", left(bare, pos("<", bare"<") - 1) = plain then do
        if right(first, 2) = "&&" then moves = m; else copies = m
      end
    end
  end
  if moves \= .nil then do
    if moves["noexcept"] = 1 | moves["defaulted"] = 1 then return 1
    if copies = .nil then do; if asMove then return 1; return 0; end    /* only a move is there: used, but nothing ends early */
    return 0
  end
  if copies \= .nil then do
    if asMove then return 0
    return copies["noexcept"] = 1
  end
  byMember = self~movesByMember(className)
  if asMove, \byMember then return 0
  do m over self~classes[className]["members"]
    if m["node"] \= "field" then iterate
    if self~classes~hasIndex(m["type"]) then do
      if \self~movesSafely(m["type"], 0) then do; if asMove then iterate; return 0; end
    end
    else if \byMember, m["type"] = "string" | left(m["type"], 7) = "vector<" | left(m["type"], 4) = "map<" then return 0
  end
  if asMove then return self~movesSafely(className, 0)
  return 1
::method constTwin                         /* of f() and f() const, the one for this object */
  use strict arg decl, m
  asked = self~objectConst; self~objectConst = 0
  do other over decl["members"]
    if other["node"] \= "method" then iterate
    if other == m | other["name"] \= m["name"] | other["params"]~items \= m["params"]~items then iterate
    if (other["const"] = 1) = (m["const"] = 1) then iterate
    alike = 1; do pi = 1 to m["params"]~items; if other["params"][pi]["type"] \= m["params"][pi]["type"] then alike = 0; end
    if \alike then iterate
    if asked = .nil then raise syntax 93.900 additional (m["name"] "or" m["name"] "const: whether this object is const is not known here - not supported yet")
    if (m["const"] = 1) = asked then return m
    return other
  end
  return m
::method constOf                           /* 1 where the expression names a const object, 0 where not, .nil where that is not known */
  use strict arg node, scope, thisObject
  select
    when node["node"] = "name" then do
      s = scope
      do while s \= .nil
        if s~vars~hasIndex(node["name"]) then return s~consts~hasIndex(node["name"])
        if s~parent == self~globals | s == self~globals then leave
        s = s~parent
      end
      if thisObject~isA(.CppObject) then if thisObject~fields~hasIndex(node["name"]) then return self~thisConst
      return self~globals~consts~hasIndex(node["name"])
    end
    when node["node"] = "this" then return self~thisConst
    when node["node"] = "member" then do
      if node["arrow"] = 1 then return self~pointeeConst(node["object"], scope, thisObject)
      return self~constOf(node["object"], scope, thisObject)
    end
    when node["node"] = "index" then return self~constOf(node["object"], scope, thisObject)
    when node["node"] = "unary" then if node["op"] = "*" then return self~pointeeConst(node["operand"], scope, thisObject); else return 0
    when node["node"] = "call" then return .nil
    when node["node"] = "assign" then return 0
    otherwise return 0
  end
::method pointeeConst
  use strict arg node, scope, thisObject
  if node["node"] = "this" then return self~thisConst
  if node["node"] \= "name" then return .nil
  s = scope
  do while s \= .nil
    if s~vars~hasIndex(node["name"]) then do
      if s~consts~hasIndex("*" || node["name"]) then return 1
      type = s~vars[node["name"]]~type
      if type = "iterator" then return .nil
      return 0
    end
    s = s~parent
  end
  return .nil
::method bestMethod                        /* the overload that fits best, in the nearest class that has the name */
  expose classes
  use strict arg className, member, args
  current = className; arity = args~items
  do while current \= ""
    decl = classes[current]
    if decl = .nil then return .nil
    best = -100000; chosen = .nil
    do m over decl["members"]
      if m["node"] \= "method" then iterate
      if m["name"] \= member then iterate
      plainParams = .array~new; needed = 0
      do p over m["params"]
        if p["type"] = "explicitthis" then iterate
        plainParams~append(p)
        if \p~hasIndex("default") then needed += 1
        else if p["default"] = .nil then needed += 1
      end
      if arity < needed | arity > plainParams~items then iterate
      score = self~fitness(plainParams, args)
      if score > best then do; best = score; chosen = m; end
    end
    if chosen \= .nil then return self~constTwin(decl, chosen)
    current = decl["base"]
  end
  return .nil

::method alive
  use strict arg object
  if object~ended then raise syntax 93.900 additional ("use of an object of" object~className "after its end (dangling, or use after free) - UB refused")
::method shifted                           /* the iterator, so many places on */
  use strict arg place, count
  moved = .CppDir~of
  do key over place; moved[key] = place[key]; end
  moved["key"] = place["key"] + count
  return moved
::method writeBack
  use strict arg place
  text = ""
  do charItem over place["holder"]; text ||= d2c((charItem~value // 256 + 256) // 256, 1); end
  place["stringCell"]~value = text
  fresh = self~charsOf(place["stringCell"])                       /* every cell looks at its own place again */
  do ci = 1 to fresh~items; place["holder"][ci] = fresh[ci]; end
::method charOf
  use strict arg object, at
  if object~type \= "string" then return .CppValue~new("char", self~signedByte(substr(object~value, at, 1)))
  return .CppCharCell~new(object, at)
::method charsOf
  use strict arg object
  chars = .array~new
  do ci = 1 to length(object~value); chars~append(self~charOf(object, ci)); end
  return chars
::method staticOwner                       /* the class, here or above, that has this static member */
  use strict arg className, name
  current = className
  do while current \= ""
    if self~globals~vars~hasIndex(current || "::" || name) then return current
    if \self~classes~hasIndex(current) then return className
    current = self~classes[current]["base"]
  end
  return className
::method memberNames
  use strict arg className
  names = .array~new
  decl = self~classes[className]
  if decl["base"] \= "", self~classes~hasIndex(decl["base"]) then names = self~memberNames(decl["base"])
  do m over decl["members"]; if m["node"] = "field", m["static"] \= 1 then names~append(m["name"]); end
  return names
::method rangeOver                         /* for (x : r) with r.begin(), !=, * and ++ of the program's own */
  use strict arg stmt, range, scope, thisObject
  outer = .CppScope~new(scope)
  outer~vars["__range"] = range
  do which over .array~of("begin", "end")
    self~objectConst = 0; if stmt["range"]~isA(.Directory) then self~objectConst = self~constOf(stmt["range"], scope, thisObject)
    m = self~findMethod(range~value~className, which, 0)
    if m = .nil then raise syntax 93.900 additional ("range for over a" range~value~className || ", which has no" which || "() - does not compile")
    outer~define("__"which, self~place(self~invoke(m, .array~new, range~value), "auto"))
  end
  first = .CppDir~of("node", "name", "name", "__begin"); last = .CppDir~of("node", "name", "name", "__end")
  test = .CppDir~of("node", "binary", "op", "!=", "left", first, "right", last)
  item = .CppDir~of("node", "unary", "op", "*", "operand", first)
  onward = .CppDir~of("node", "unary", "op", "++", "operand", first)
  signal = .CppDir~of("kind", "normal")
  do while self~condition(test, outer, thisObject)
    mark = self~temps~items
    child = .CppScope~new(outer)
    value = self~eval(item, outer, thisObject)
    if right(stmt["type"], 1) = "&" then do; child~define(stmt["name"], self~bound(value)); child~refs[stmt["name"]] = "auto"; own = .nil; end
    else do; own = self~place(value, "auto"); child~define(stmt["name"], own); end
    signal = self~exec(stmt["body"], child, thisObject)
    if own \= .nil then self~endValue(own)
    self~endTemporaries(mark)
    if signal["kind"] = "break" then return .CppDir~of("kind", "normal")
    if signal["kind"] = "return" | signal["kind"] = "throw" | signal["kind"] = "goto" then return signal
    self~evalFresh(onward, outer, thisObject)
    self~endTemporaries(mark)
  end
  return .CppDir~of("kind", "normal")
::constant FUNCTORS "less greater less_equal greater_equal equal_to not_equal_to plus minus multiplies divides modulus logical_and logical_or"
::constant ALGORITHMS "sort stable_sort find find_if count count_if accumulate max_element min_element reverse any_of all_of none_of iota fill copy transform copy_if copy_n fill_n generate remove remove_if unique equal distance next prev advance partial_sum inner_product replace replace_if swap_ranges partition is_sorted minmax_element nth_element partial_sort adjacent_find find_if_not merge set_union set_intersection set_difference includes lexicographical_compare search for_each lower_bound upper_bound binary_search"
::method asIterator
  use strict arg value
  if right(value~type, 2) = "[]", value~value~isA(.Array) then return .CppValue~new("iterator", .CppDir~of("holder", value~value, "key", 1))
  if right(value~type, 1) = "*", value~value~isA(.Directory) then do
    if value~value["holder"]~isA(.Array), datatype(value~value["key"], "W") then return .CppValue~new("iterator", .CppDir~of("holder", value~value["holder"], "key", value~value["key"]))
  end
  return value
::method aggregateOf
  use strict arg type, values
  made = self~construct(type, .array~new); at = 1
  do m over self~classes[type]["members"]
    if m["node"] \= "field" then iterate
    if m["static"] = 1 then iterate
    if at <= values~items then made~value~fields[m["name"]] = self~memberValue(values[at], m["type"])
    made~value~fields[m["name"]]~initialized = 1
    at += 1
  end
  return made
::method invokeConstructor                 /* when it throws, what is already built ends, the last first */
  use strict arg chosen, args, object, className
  signal on syntax name constructorThrows
  self~invoke(chosen, args, object)
  object~built = .array~new
  return
  constructorThrows:
    if pos("CPP_THROW", condition("O")~message) = 0 then raise propagate
    thrown = self~pendingThrow
    ready = object~built
    object~built = .array~new
    do bi = ready~items to 1 by -1
      if ready[bi]~isA(.CppValue) then self~endValue(ready[bi])
      else if ready[bi] \= "", self~classes~hasIndex(ready[bi]) then self~destroyObject(object, ready[bi])
    end
    self~pendingThrow = thrown
    raise syntax 93.900 additional ("CPP_THROW")
::method packNames
  use strict arg node, scope, names
  if node~isA(.Array) then do; do item over node; self~packNames(item, scope, names); end; return; end
  if \node~isA(.Directory) then return
  if node["node"] = "name" then do
    cell = scope~lookup(node["name"])
    if cell \= .nil, cell~type = "pack" then names[node["name"]] = cell
    return
  end
  do key over node; if node[key]~isA(.Array) | node[key]~isA(.Directory) then self~packNames(node[key], scope, names); end
::method truthOf
  use strict arg value
  if value~value~isA(.CppObject) then return self~convert(value, "bool")~value
  return value~truthy
::method numberOf                          /* a zero of this type, if it is a type of numbers */
  use strict arg type
  if wordpos(type, "bool char short int unsigned long size_t float double") > 0 | wordpos(word(type, 1), "signed unsigned long") > 0 then return .CppValue~new(type, 0)
  return .CppValue~new("void", "")
::method callable                          /* call a function, a lambda, a std::function or an object with () */
  use strict arg what, args, thisObject
  if left(what~type, 9) = "function<" then do                                  /* double(int): takes an int, gives a double */
    if what~value = .nil then do
      self~pendingThrow = .CppValue~new("bad_function_call", .CppObject~new("exception"))
      self~pendingThrow~value~fields["message"] = .CppValue~new("string", "bad_function_call")
      raise syntax 93.900 additional ("CPP_THROW")
    end
    inner = self~elementType(what~type); cut = lastpos("(", inner); depth = 0
    do ci = 1 to length(inner); ch = substr(inner, ci, 1); if ch = "<" then depth += 1; if ch = ">" then depth -= 1; if ch = "(", depth = 0 then do; cut = ci; leave; end; end
    if cut = 0 then return self~callable(what~value, args, thisObject)
    gives = strip(left(inner, cut - 1)); takes = self~typeParts("f<" || substr(inner, cut + 1, length(inner) - cut - 1) || ">")
    given = .array~new
    do ai = 1 to args~items
      given~append(args[ai])
      if ai <= takes~items, self~isNumber(args[ai]) then do; want = self~boundType(strip(takes[ai])); if left(want, 6) = "const " then want = substr(want, 7); if right(want, 1) \= "&", want \= args[ai]~type, self~isNumber(self~numberOf(want)) then given[ai] = self~convert(args[ai], want); end
    end
    made = self~callable(what~value, given, thisObject)
    if gives = "void" then return .CppValue~new("void", 0)
    if self~isNumber(made), made~type \= gives, self~isNumber(self~numberOf(gives)) then return self~convert(made, gives)
    return made
  end
  if what~type = "comparator" then do
    if args~items \= 2 then raise syntax 93.900 additional ("std::" || what~value "with" args~items "values - does not compile")
    op = word("< > <= >= == != + - * / % && ||", wordpos(what~value, self~FUNCTORS))
    if op = "<" then return .CppValue~new("bool", self~order(args[1], args[2]) < 0)
    if op = ">" then return .CppValue~new("bool", self~order(args[1], args[2]) > 0)
    return self~combine(op, args[1], args[2], self~globals, .nil)
  end
  if what~type = "functionptr" then return self~callFunction(what~value, args, thisObject)
  if what~value~isA(.CppObject) then do
    m = self~findMethod(what~value~className, "operator()", args~items)
    if m \= .nil then return self~invoke(m, args, what~value)
  end
  return self~callLambda(what, args, thisObject)
::method textOf                            /* the string between two iterators */
  use strict arg firstOne, lastOne
  text = ""
  do ti = firstOne~value["key"] to lastOne~value["key"] - 1; text ||= d2c(firstOne~value["holder"][ti]~value // 256, 1); end
  return .CppValue~new("string", text)
::method owns                              /* does something happen when this value ends? */
  use strict arg cell
  if \cell~isA(.CppValue) then return 0
  value = cell~value
  if value~isA(.CppObject) then do
    if self~classes~hasIndex(value~className) then return 1
    do name over value~fields; if self~owns(value~fields[name]) then return 1; end
    return 0
  end
  if self~isSmart(cell~type) then return 1
  if value~isA(.CppValue) then return self~owns(value)
  if cell~type = "lambda" then do; if value~isA(.Directory), value~hasIndex("ownCaptures") then return value["ownCaptures"]~items > 0; return 0; end
  if value~isA(.Array), value~items > 0, left(cell~type, 5) \= "span<", cell~type \= "pack", cell~type \= "initlist" then return self~owns(value[1])
  if value~isA(.Directory), left(cell~type, 4) = "map<" then do key over value; return self~owns(value[key]); end
  return 0
::method boundAs                           /* const T& and T&& take a value that is not a T: a temporary T is made */
  use strict arg value, type
  value = self~bound(value)
  if value~category = 1, value~temporary = 0, value~type = "string" | value~value~isA(.Array) then self~fresh(value)     /* ends with the full expression */
  want = strip(strip(self~boundType(type), "T", "&"))
  given = value~type
  if want = given | want = "auto" then return value
  if given = "initlist" | (given = "pair" & left(want, 4) \= "pair") then do
    if left(want, 16) = "initializer_list" then return value
    if self~classes~hasIndex(want) | pos("<", want) > 0 then return self~fresh(self~named(self~place(value, want)))
    return value
  end
  if self~classes~hasIndex(want), \value~value~isA(.CppObject) then return self~fresh(self~place(value, want))
  if want = "string", given = "char*" then return self~fresh(self~convert(value, "string"))
  numbers = "bool char short int unsigned long size_t float double"
  if wordpos(want, numbers) > 0, wordpos(given, numbers) > 0 then return self~convert(value~copy, want)
  if left(want, 9) = "function<", left(given, 9) \= "function<" then do
    made = self~place(value, want)
    if self~owns(made) then return self~fresh(made)
    return made
  end
  return value
::method bindTemplate                      /* T is the type of the call */
  use strict arg decl, args
  if decl~hasIndex("templateParams") then do
    bindings = .directory~new
    if self~pendingTemplateArgs \= .nil then do ti = 1 to decl["templateParams"]~items
      if ti <= self~pendingTemplateArgs~items then do
        bindings[decl["templateParams"][ti]] = self~pendingTemplateArgs[ti]
      end
    end
    self~pendingTemplateArgs = .nil
    do ai = 1 to min(args~items, decl["params"]~items)
      wantedName = strip(decl["params"][ai]["type"], "T", "&")
      do templateName over decl["templateParams"]
        if templateName = wantedName, right(decl["params"][ai]["type"], 2) = "&&" then bindings["rvalue" templateName] = (self~categoryOf(args, ai) > 0)
        if templateName = wantedName, \bindings~hasIndex(templateName) then do
          deduced = args[ai]~type
          if args[ai]~value~isA(.CppObject) then deduced = args[ai]~value~className
          if args[ai]~isLiteral then deduced = "char*"
          if self~isPlainType(deduced) then bindings[templateName] = deduced
        end
      end
      if \bindings~hasIndex(wantedName) then self~deduce(wantedName, args[ai]~type, decl["templateParams"], bindings)
    end
    do templateName over decl["templateParams"]
      if bindings~hasIndex(templateName) then iterate
      if decl~hasIndex("templateDefaults"), decl["templateDefaults"]~hasIndex(templateName) then do; bindings[templateName] = self~substitute(decl["templateDefaults"][templateName], bindings); iterate; end
      seen = 0; do p over decl["params"]; if strip(p["type"], "T", "&") = templateName | p["type"] = "pack" then seen = 1; end
      if \seen then bindings[templateName] = "?" || templateName
    end
    if bindings~items > 0 then self~pendingBindings = bindings
  end

/* ---- v33.0: one rule for order and equality ---- */
::method asLiteral
  use strict arg cell
  return .CppDir~of("node", "literal", "type", cell~type, "value", cell~value)
::method isText
  use strict arg cell
  return cell~type = "string" | cell~type = "string_view" | cell~type = "char*"
::method halves
  use strict arg cell
  if cell~value~isA(.Array) then return cell~value
  return .array~of(cell~value~fields["first"], cell~value~fields["second"])
::method same
  use strict arg a, b
  if self~isText(a) | self~isText(b) then return a~toString == b~toString
  if left(a~type, 4) = "pair", left(b~type, 4) = "pair" then do
    x = self~halves(a); y = self~halves(b)
    return self~same(x[1], y[1]) & self~same(x[2], y[2])
  end
  if a~value~isA(.Array), b~value~isA(.Array) then do
    if a~value~items \= b~value~items then return 0
    do i = 1 to a~value~items; if \self~same(a~value[i], b~value[i]) then return 0; end
    return 1
  end
  if a~value~isA(.CppObject) then do
    m = self~findMethod(a~value~className, "operator==", 1, .array~of(b))
    if m \= .nil then return self~truthOf(self~invoke(m, .array~of(b), a~value))
    if self~functions~hasIndex("operator==/2") then return self~truthOf(self~callFunction("operator==", .array~of(a, b), .nil))
    raise syntax 93.900 additional ("class" a~value~className "has no operator== - does not compile")
  end
  numeric digits 40
  if a~value~isA(.Directory) | b~value~isA(.Directory) then do
    if \(a~value~isA(.Directory) & b~value~isA(.Directory)) then return 0
    if \a~value~hasIndex("holder") | \b~value~hasIndex("holder") then raise syntax 93.900 additional ("== of two" a~type "- not supported yet")
    return a~value["holder"] == b~value["holder"] & a~value["key"] = b~value["key"]
  end
  if wordpos(a~type, "double float") > 0 | wordpos(b~type, "double float") > 0 then return cppCompare(a~value, b~value) == 0
  return a~value = b~value
::method order                             /* -1, 0 or 1 */
  use strict arg a, b
  if self~isText(a) | self~isText(b) then do
    x = a~toString; y = b~toString
    if x == y then return 0
    if x << y then return -1
    return 1
  end
  if left(a~type, 4) = "pair", left(b~type, 4) = "pair" then do
    x = self~halves(a); y = self~halves(b)
    first = self~order(x[1], y[1])
    if first \= 0 then return first
    return self~order(x[2], y[2])
  end
  if a~value~isA(.Array), b~value~isA(.Array) then do
    do i = 1 to min(a~value~items, b~value~items)
      which = self~order(a~value[i], b~value[i])
      if which \= 0 then return which
    end
    return sign(a~value~items - b~value~items)
  end
  if a~value~isA(.CppObject) then do
    if self~lessObject(a, b) then return -1
    if self~lessObject(b, a) then return 1
    return 0
  end
  if a~value~isA(.Directory) | b~value~isA(.Directory) | a~value = .nil | b~value = .nil then raise syntax 93.900 additional ("order of" a~type "and" b~type "- not supported")
  if wordpos(a~type, "double float") > 0 | wordpos(b~type, "double float") > 0 then do
    which = cppCompare(a~value, b~value)
    if which == "" then raise syntax 93.900 additional ("the order of a NaN - refused")
    return which
  end
  numeric digits 40
  if a~value < b~value then return -1
  if a~value > b~value then return 1
  return 0
::method lessObject
  use strict arg a, b
  m = self~findMethod(a~value~className, "operator<", 1, .array~of(b))
  if m \= .nil then return self~truthOf(self~invoke(m, .array~of(b), a~value))
  if self~functions~hasIndex("operator</2") then return self~truthOf(self~callFunction("operator<", .array~of(a, b), .nil))
  raise syntax 93.900 additional ("class" a~value~className "has no operator< - does not compile")
::method before                            /* with the program's comparison, std::greater, or < */
  use strict arg a, b, compare, thisObject
  if compare = .nil then return self~order(a, b) < 0
  if compare~type = "comparator" then do
    if compare~value = "greater" then return self~order(a, b) > 0
    return self~order(a, b) < 0
  end
  return self~truthOf(self~callable(compare, .array~of(a, b), thisObject))
::method turn
  use strict arg items, low, high
  do while low < high
    held = items[low]; items[low] = items[high]; items[high] = held
    low += 1; high -= 1
  end
::method sortCells                         /* equal elements keep their order, as with g++ for a few elements */
  use strict arg items, start, last, compare, thisObject, backwards = 0
  if backwards then self~turn(items, start, last)
  do si = start + 1 to last
    held = items[si]; at = si - 1
    do while at >= start
      if \self~before(held, items[at], compare, thisObject) then leave
      items[at + 1] = items[at]; at -= 1
    end
    items[at + 1] = held
  end
  if backwards then self~turn(items, start, last)
::method typeParts                         /* map<pair<int,char>,int> gives pair<int,char> and int */
  use strict arg type
  parts = .array~new
  inner = self~elementType(type); depth = 0; piece = ""
  do ci = 1 to length(inner)
    ch = substr(inner, ci, 1)
    if ch = "<" then depth += 1
    if ch = ">" then depth -= 1
    if ch = ",", depth = 0 then do; parts~append(strip(piece)); piece = ""; end
    else piece ||= ch
  end
  if piece \= "" then parts~append(strip(piece))
  return parts
::method keyTypeOf
  use strict arg object
  if pos("<", object~type) = 0 then return "int"
  parts = self~typeParts(object~type)
  if parts~items = 0 then return "int"
  return parts[1]
::method orderOf                           /* the comparison that a set, a map or a priority_queue names in its type */
  use strict arg object, at
  if pos("<", object~type) = 0 then return .nil
  parts = self~typeParts(object~type)
  if parts~items < at then return .nil
  if left(parts[at], 7) = "greater" then return .CppValue~new("comparator", "greater")
  if left(parts[at], 4) = "less" then return .nil
  if self~classes~hasIndex(parts[at]) then return self~construct(parts[at], .array~new)
  raise syntax 93.900 additional ("a" object~type "with that comparison - not supported yet")
::method setKeyAllowed
  use strict arg object
  kind = self~keyTypeOf(object)
  if kind = "double" | kind = "float" then raise syntax 93.900 additional ("a set of" kind "- not supported yet")
::method keyText                           /* what makes a key one of a kind: for a class, its own < says so */
  use strict arg object, cell
  kind = self~keyTypeOf(object)
  if self~classes~hasIndex(kind) then do
    given = cell
    if \given~value~isA(.CppObject) then given = self~place(cell, kind)
    else if \self~classIsA(given~value~className, kind) then given = self~convert(cell, kind)
    if left(object~type, 4) \= "set<" then raise syntax 93.900 additional ("an unordered_set of" kind "- not supported yet")
    compare = self~orderOf(object, 2)
    do key over object~value
      if \self~before(object~value[key], given, compare, .nil), \self~before(given, object~value[key], compare, .nil) then return key
    end
    return "object" object~value~items + 1 self~steps
  end
  if cell~type = kind | cell~value~isA(.CppObject) | cell~value~isA(.Array) | wordpos(kind, "string string_view") > 0 then return cell~toString
  return self~convert(cell~copy, kind)~toString
::method setInOrder
  use strict arg object
  items = .array~new
  do key over object~value; items~append(object~value[key]); end
  compare = .nil
  if left(object~type, 14) \= "unordered_set<" then compare = self~orderOf(object, 2)
  self~sortCells(items, 1, items~items, compare, .nil)
  return items
::method noteKey
  use strict arg object, key, cell
  if pos("<", self~keyTypeOf(object)) = 0 then return
  if \object~keyCells~isA(.Directory) then object~keyCells = .directory~new
  object~keyCells[key] = self~place(self~named(cell), "auto")
::method pairsByCell                       /* the pairs of a map whose keys are pairs, tuples or vectors */
  use strict arg object
  keys = .array~new; known = object~keyCells
  do key over object~value
    if \known~isA(.Directory) then raise syntax 93.900 additional ("the order of this" object~type "- not supported yet")
    if \known~hasIndex(key) then raise syntax 93.900 additional ("the order of this" object~type "- not supported yet")
    keys~append(known[key])
  end
  compare = .nil; if left(object~type, 4) = "map<" then compare = self~orderOf(object, 3)
  self~sortCells(keys, 1, keys~items, compare, .nil)
  pairs = .array~new
  do cell over keys
    p = .CppObject~new("pair"); p~fields["first"] = cell; p~fields["second"] = object~value[cell~toString]
    pairs~append(.CppValue~new("pair", p))
  end
  return pairs
::method topOf                             /* the place of the greatest in a priority_queue */
  use strict arg object
  compare = self~orderOf(object, 3); best = 1
  do i = 2 to object~value~items
    if self~before(object~value[best], object~value[i], compare, .nil) then best = i
  end
  return best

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
::options digits 40                       /* never nine: abs(1234567890123) */
::requires "crypto.cls"

::routine cppEscape                       /* the code of what follows a backslash, and where it ends */
  use strict arg source, i
  esc = substr(source, i, 1)
  at = pos(esc, 'ntrabfv\"' || "'?")
  if at > 0 then return word("10 9 13 7 8 12 11 92 34 39 63", at) i
  if esc == "x" then do
    stop = verify(source, "0123456789abcdefABCDEF", "N", i + 1)
    code = x2d(substr(source, i + 1, stop - i - 1)); if stop = i + 1 | code > 255 then raise syntax 93.900 additional ("a bad \x - does not compile")
    return code (stop - 1)
  end
  if pos(esc, "01234567") = 0 then raise syntax 93.900 additional ("the escape \" || esc "- not supported yet")
  code = 0
  do n = 0 to 2 while pos(substr(source, i + n, 1), "01234567") > 0; code = code * 8 + substr(source, i + n, 1); end
  if code > 255 then raise syntax 93.900 additional ("a bad octal escape - does not compile")
  return code (i + n - 1)

/* ---- how C prints a double: the binary number, exactly, half to even ---- */
::routine cppBinary                       /* the double nearest to x, all its digits */
  use strict arg x
  numeric digits 80
  if x = 0 then return x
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
  if x < 0 | (x = 0 & left(x, 1) == "-") then t = "-" || t
  return t
::routine cppFixed
  use strict arg x, n
  if \datatype(x, "N") then return cppGeneral(x, 6)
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
  if x == "nan" then raise syntax 93.900 additional ("the text of a NaN: its sign is not given by the standard - refused")
  if \datatype(x, "N") then return x
  if x = 0 then return left("-", left(x, 1) == "-") || "0"
  p = max(1, precision); b = cppBinary(x); e = cppPower(b, p - 1)
  if e < -4 | e >= p then do
    parse value cppScientific(x, p - 1) with m "e" tail
    if pos(".", m) > 0 then m = strip(strip(m, "T", "0"), "T", ".")
    return m || "e" || tail
  end
  t = cppDecimals(b, p - 1 - e)
  if pos(".", t) > 0 then t = strip(strip(t, "T", "0"), "T", ".")
  return t

/* ---- floating point: the nearest binary number, half to even ---- */
::routine cppNearest                      /* to 53 bits for a double, 24 for a float */
  use strict arg x, bits = 53
  if \datatype(x, "N") then return x
  numeric digits 120
  if x = 0 then do; if left(x, 1) == "-" then return "-0"; return 0; end
  sign = ""; if x < 0 then do; sign = "-"; x = -x; end
  if x < 2 ** bits, x = trunc(x) then return sign || trunc(x)
  low = -1022; high = 1023; if bits = 24 then do; low = -126; high = 127; end
  parse value format(x, 1, 6, 6, 0) with lead "E" ten; if ten = "" then ten = 0
  if ten > 400 then return sign || "inf"
  if ten < -400 then return left("-", length(sign)) || 0
  e = trunc(ten * 3.321928094887 + lead / 5)
  do while x >= 2 ** (e + 1); e += 1; end
  do while x < 2 ** e; e -= 1; end
  if e < low then e = low
  scale = e - bits + 1
  if scale < 0 then n = x * 2 ** (-scale); else n = x / 2 ** scale
  m = trunc(n); rest = n - m
  if rest > 0.5 | (rest = 0.5 & m // 2 = 1) then m += 1
  if scale < 0 then n = m / 2 ** (-scale); else n = m * 2 ** scale
  if n >= 2 ** (high + 1) then return sign || "inf"
  return sign || n
::routine cppNegate
  use strict arg x
  if x == "nan" then return x
  if left(x, 1) == "-" then return substr(x, 2)
  return "-" || x
::routine cppCompare                      /* -1, 0, 1, or nothing where one is a NaN */
  use strict arg a, b
  if a == "nan" | b == "nan" then return ""
  if a == b then return 0
  if a == "inf" | b == "-inf" then return 1
  if a == "-inf" | b == "inf" then return -1
  numeric digits 120
  return sign(a - b)
::routine cppFloat                        /* a + b, a - b, a * b, a / b */
  use strict arg op, a, b, bits
  numeric digits 120
  if a == "nan" | b == "nan" then return "nan"
  if op = "-" then do; b = cppNegate(b); op = "+"; end
  minus = (left(a, 1) == "-") \= (left(b, 1) == "-"); sign = copies("-", minus)
  endless = \datatype(a, "N") | \datatype(b, "N")
  select
    when op = "+" then do
      if endless then do
        if \datatype(a, "N"), \datatype(b, "N"), a \== b then return "nan"
        if \datatype(a, "N") then return a
        return b
      end
      sum = a + b
      if sum = 0 then do; if left(a, 1) == "-", left(b, 1) == "-" then return "-0"; return 0; end
      return cppNearest(sum, bits)
    end
    when op = "*" then do
      if endless then do
        if datatype(a, "N"), a = 0 then return "nan"
        if datatype(b, "N"), b = 0 then return "nan"
        return sign || "inf"
      end
      if a = 0 | b = 0 then return sign || 0
      return cppNearest(a * b, bits)
    end
    otherwise
      if \datatype(b, "N") then do; if \datatype(a, "N") then return "nan"; return sign || 0; end
      if \datatype(a, "N") then return sign || "inf"
      if b = 0 then do; if a = 0 then return "nan"; return sign || "inf"; end
      if a = 0 then return sign || 0
      return cppNearest(a / b, bits)
  end
::routine cppPi
  return 3.14159265358979323846264338327950288419716939937510582097494459230781640628620899
::routine cppLn2
  return 0.693147180559945309417232121458176568075500134360255254120680009493393621969694715605863327
::routine cppSqrt
  use strict arg x
  if \datatype(x, "N") then do; if x == "inf" then return x; return "nan"; end
  if x = 0 then return x
  if x < 0 then return "nan"
  numeric digits 60
  parse value format(x, 1, 6, 6, 0) with lead "E" ten; if ten = "" then ten = 0
  guess = 10 ** (ten % 2)
  do 200
    next = (guess + x / guess) / 2
    if abs(next - guess) <= guess * 1E-50 then return next
    guess = next
  end
  return guess
::routine cppExp
  use strict arg x
  if x == "inf" | x == "nan" then return x
  if x == "-inf" then return 0
  if x > 710 then return "inf"
  if x < -746 then return 0
  numeric digits 70
  k = trunc(x / cppLn2() + sign(x) / 2); r = x - k * cppLn2()
  total = 1; term = 1
  do i = 1 to 60; term = term * r / i; total += term; if abs(term) < 1E-65 then leave; end
  return total * 2 ** k
::routine cppLog
  use strict arg x
  if x == "inf" | x == "nan" then return x
  if x == "-inf" then return "nan"
  if x = 0 then return "-inf"
  if x < 0 then return "nan"
  numeric digits 70
  parse value format(x, 1, 6, 6, 0) with lead "E" ten; if ten = "" then ten = 0
  k = trunc(ten * 3.3219); x = x / 2 ** k
  do while x > 1.5; x = x / 2; k += 1; end
  do while x < 0.75; x = x * 2; k -= 1; end
  y = (x - 1) / (x + 1); total = 0; term = y; square = y * y
  do i = 1 by 2 while abs(term) > 1E-65; total += term / i; term = term * square; end
  return 2 * total + k * cppLn2()
::routine cppSine                         /* of x, or of x and a quarter turn */
  use strict arg x, quarter
  if \datatype(x, "N") then return "nan"
  if abs(x) > 1E15 then raise syntax 93.900 additional ("sine of so large a number - not supported yet")
  numeric digits 75
  if abs(x) < 1E-25, \quarter then return x
  half = cppPi() / 2
  k = trunc(x / half + sign(x) / 2); r = x - k * half
  turn = ((k + quarter) // 4 + 4) // 4
  if turn // 2 = 0 then do; term = r; from = 1; end; else do; term = 1; from = 0; end
  total = term
  do i = from + 1 by 2 while abs(term) > 1E-65; term = -term * r * r / (i * (i + 1)); total += term; end
  if turn >= 2 then return -total
  return total
::routine cppArctan
  use strict arg x
  if x == "nan" then return x
  if x == "inf" then return cppPi() / 2
  numeric digits 70
  if x == "-inf" then return -cppPi() / 2
  if abs(x) < 1E-25 then return x
  if x < 0 then return -cppArctan(-x)
  if x > 1 then return cppPi() / 2 - cppArctan(1 / x)
  do 3; x = x / (1 + cppSqrt(1 + x * x)); end
  total = 0; term = x; square = x * x
  do i = 1 by 2 while abs(term) > 1E-65; total += term / i; term = -term * square; end
  return total * 8
::routine cppMaths
  use strict arg name, x, y
  numeric digits 70
  number = datatype(x, "N"); minus = left(x, 1) == "-"
  if wordpos(name, "ceil floor round trunc rint nearbyint") > 0 then do
    if \number then return x
    numeric digits 400
    w = trunc(x); rest = abs(x - w)
    select
      when name = "ceil" then if rest > 0, x > 0 then w += 1; else nop
      when name = "floor" then if rest > 0, x < 0 then w -= 1; else nop
      when name = "round" then if rest >= 0.5 then w += 1 - 2 * minus; else nop
      when name = "trunc" then nop
      otherwise if rest > 0.5 | (rest = 0.5 & w // 2 \= 0) then w += 1 - 2 * minus
    end
    if w = 0, minus then return "-0"
    return w
  end
  select
    when name = "sqrt" then return cppSqrt(x)
    when name = "fabs" then do; if minus then return cppNegate(x); return x; end
    when name = "exp" then return cppExp(x)
    when name = "log" then return cppLog(x)
    when name = "sin" then return cppSine(x, 0)
    when name = "cos" then return cppSine(x, 1)
    when name = "tan" then do; if \number then return "nan"; if abs(x) < 1E-25 then return x; return cppSine(x, 0) / cppSine(x, 1); end
    when name = "atan" then return cppArctan(x)
    when name = "atan2" then do                    /* x is the height, y the width */
      if \number | \datatype(y, "N") then raise syntax 93.900 additional ("atan2 of" x "and" y "- not supported yet")
      if x = 0 then do
        if left(y, 1) \== "-" then return x
        if minus then return -cppPi(); return cppPi()
      end
      if y = 0 then return (1 - 2 * minus) * cppPi() / 2
      angle = cppArctan(x / y)
      if y > 0 then return angle
      if minus then return angle - cppPi()
      return angle + cppPi()
    end
    when name = "pow" then return cppPow(x, y)
    when name = "fmax" | name = "fmin" then do
      if x == "nan" then return y; if y == "nan" then return x
      which = cppCompare(x, y); if name = "fmin" then which = -which
      if which >= 0 then return x
      return y
    end
    when name = "copysign" then do
      if y == "nan" | x == "nan" then raise syntax 93.900 additional ("the sign of a NaN is not given by the standard - refused")
      if minus = (left(y, 1) == "-") then return x
      return cppNegate(x)
    end
    when name = "log1p" then do; if \number then return x; if abs(x) < 1E-25 then return x; if x < -1 then return "nan"; numeric digits 120; return cppLog(1 + x); end
    when \number then do
      if x == "nan" then return x
      if name = "cbrt" | name = "sinh" then return x
      if name = "tanh" then return (1 - 2 * minus)
      if name = "cosh" | name = "hypot" then return "inf"
      if name = "log2" | name = "log10" then return cppLog(x)
      if name = "exp2" | name = "expm1" then do; if \minus then return "inf"; return -(name = "expm1"); end
      if name = "asin" | name = "acos" | name = "fmod" then return "nan"
      raise syntax 93.900 additional (name "of" x "- not supported yet")
    end
    when name = "log2" | name = "log10" then do
      if x <= 0 then return cppLog(x)
      if name = "log10" then do; if x = 10 ** format(cppLog(x) / cppLog(10), , 0) then return format(cppLog(x) / cppLog(10), , 0); return cppLog(x) / cppLog(10); end
      whole = format(cppLog(x) / cppLn2(), , 0); if abs(whole) < 200, x = 2 ** whole then return whole
      return cppLog(x) / cppLn2()
    end
    when wordpos(name, "expm1 sinh tanh asin") > 0 & abs(x) < 1E-25 then return x
    when name = "exp2" then return cppPow(2, x)
    when name = "expm1" then do; if x = 0 then return x; return cppExp(x) - 1; end
    when name = "asin" | name = "acos" then do
      if abs(x) > 1 then return "nan"
      if name = "asin", x = 0 then return x
      if abs(x) = 1 then angle = x * cppPi() / 2; else angle = cppArctan(x / cppSqrt(1 - x * x))
      if name = "acos" then return cppPi() / 2 - angle
      return angle
    end
    when name = "sinh" then do; if x = 0 then return x; if abs(x) > 700 then raise syntax 93.900 additional ("sinh of so large a number - not supported yet"); return (cppExp(x) - cppExp(-x)) / 2; end
    when name = "cosh" then do; if abs(x) > 700 then raise syntax 93.900 additional ("cosh of so large a number - not supported yet"); return (cppExp(x) + cppExp(-x)) / 2; end
    when name = "tanh" then do; if x = 0 then return x; if abs(x) > 50 then return 1 - 2 * minus; return (cppExp(x) - cppExp(-x)) / (cppExp(x) + cppExp(-x)); end
    when name = "cbrt" then do
      if x = 0 then return x
      root = cppExp(cppLog(abs(x)) / 3)
      near = format(root, , 0); if near ** 3 = abs(x) then root = near
      return root * (1 - 2 * minus)
    end
    when name = "hypot" then do; if \datatype(y, "N") then do; if y == "nan" then return y; return "inf"; end; return cppSqrt(x * x + y * y); end
    when name = "ldexp" then return x * 2 ** trunc(y)
    when name = "fdim" then do; if x > y then return x - y; return 0; end
    when name = "fmod" then do
      if y == "nan" then return y; if \datatype(y, "N") then return x; if y = 0 then return "nan"
      numeric digits 700
      left = x // y; if left = 0, minus then return "-0"
      return left
    end
    otherwise raise syntax 93.900 additional (name "- not supported yet")
  end
::routine cppPow
  use strict arg x, y
  if datatype(y, "N"), y = 0 then return 1
  if datatype(x, "N"), x = 1 then return 1
  if \datatype(x, "N") | \datatype(y, "N") then raise syntax 93.900 additional ("pow of" x "and" y "- not supported yet")
  numeric digits 120
  whole = y = trunc(y); odd = 0; if whole then odd = trunc(y) // 2 \= 0
  sign = copies("-", odd & left(x, 1) == "-")
  if x = 0 then do; if y < 0 then return sign || "inf"; return sign || 0; end
  if x < 0, \whole then return "nan"
  if whole, abs(y) <= 1100 then do
    if abs(cppLog(abs(x)) * y) > 750 then do; if (abs(x) > 1) = (y > 0) then return sign || "inf"; return sign || 0; end
    return x ** trunc(y)
  end
  if y = 0.5 then return cppSqrt(x)
  numeric digits 70
  size = cppExp(cppLog(abs(x)) * y); if size == "inf" then return sign || size
  return sign || size
