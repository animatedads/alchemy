/* Rexxmas - JavaScript parser, entirely in ooRexx.
   Architecture/invitation: Tom Dyer. Code: Muse (Meta Muse).
   Recursive descent for statements, Pratt precedence climbing for
   expressions. AST nodes are ooRexx directories with a "kind" key. */

::class JSParser public
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  /* later: read the bodies of functions only when they are called first
     (functionBlock). line: where the source stands in a larger one */
  expose tokens pos noIn ctxAsync ctxGen ctxStrict moduleMode atTop later whole shared withs
  withs = 0
  use arg source, moduleMode = 0, later = 0, line = 1, shared = (.stringTable~new)
  whole = source
  tokens = .JSLexer~new(source, line)~tokenize
  pos = 1
  noIn = 0
  ctxAsync = 0
  ctxGen = 0
  ctxStrict = 0
  atTop = 0
  if moduleMode then do
    /* modules are strict, and top-level await is allowed */
    ctxStrict = 1
    ctxAsync = 1
  end

/* Switch to module goal after construction (import/export
   declarations, strict mode, top-level await). */
::method setModuleMode unguarded
  expose moduleMode ctxStrict ctxAsync
  use arg flag = 1
  moduleMode = flag
  if flag then do
    ctxStrict = 1
    ctxAsync = 1
  end
  return self

::method isModuleMode unguarded
  expose moduleMode
  return moduleMode

/* Inherit async/generator/strict/module context (template
   literal interpolations are sub-parsed). */
::method setContext unguarded
  expose ctxAsync ctxGen ctxStrict moduleMode
  use strict arg asyncFlag, genFlag, strictFlag, moduleFlag
  ctxAsync = asyncFlag
  ctxGen = genFlag
  ctxStrict = strictFlag
  moduleMode = moduleFlag
  return self

::method parseProgram unguarded
  expose ctxStrict moduleMode atTop
  if self~peekType = "str" then do
    if self~peekValue == "use strict" then ctxStrict = 1
  end
  body = .array~new
  do while \self~atEof
    atTop = 1
    body~append(self~parseStatement)
  end
  atTop = 0
  node = self~makeNode("program", 1)
  node["body"] = body
  node["strict"] = ctxStrict
  node["module"] = moduleMode
  return node

::method parseExpressionOnly unguarded
  expr = self~parseExpression
  if \self~atEof then self~error("unexpected token '"self~peekValue"'")
  return expr

/* ---- token helpers ---- */

::method peek unguarded
  expose tokens pos
  use arg offset = 0
  if offset = 0 then return tokens[pos]      /* pos never goes past the last */
  return tokens[min(pos + offset, tokens~items)]

::method peekType unguarded
  expose tokens pos
  return tokens[pos][1]

::method peekValue unguarded
  expose tokens pos
  return tokens[pos][2]

::method atEof unguarded
  expose tokens pos
  return tokens[pos][1] == "eof"

::method next unguarded
  expose tokens pos
  tok = tokens[pos]
  if pos < tokens~items then pos = pos + 1
  return tok

::method isPunct unguarded
  expose tokens pos
  use strict arg value
  tok = tokens[pos]
  if tok[2] \== value then return 0
  return tok[1] == "punct"

::method isName unguarded
  expose tokens pos
  use strict arg value
  tok = tokens[pos]
  if tok[2] \== value then return 0
  return tok[1] == "name"

::method matchPunct unguarded
  expose tokens pos
  use strict arg value
  tok = tokens[pos]
  if tok[2] \== value then return 0
  if tok[1] \== "punct" then return 0
  pos = pos + 1
  return 1

::method expectPunct unguarded
  use strict arg value
  if \self~matchPunct(value) then do
    self~error("expected '"value"' but found '"self~peekValue"'")
  end
  return self

::method expectName unguarded
  if self~peekType \= "name" then do
    self~error("expected identifier but found '"self~peekValue"'")
  end
  return self~next[2]

::method error unguarded
  use strict arg msg
  raised = .array~of("SyntaxError: "msg" at line "self~peek[3])
  raise syntax 93.900 additional (raised)

/* A name, a number, a text, this: about half of all nodes, 1 KB each, and the
   same ones again and again. A program has one node for each; nobody writes
   into them. Their line is the first one's: messages take the statement's. */
::method constant unguarded
  expose shared
  use arg type, maker, value = "", line
  key = type value
  if length(value) < 60 then if shared~hasIndex(key) then return shared[key]
  if type == "ident" then do
    node = self~makeNode("ident", line)
    node["name"] = value
  end
  else if type == "this" then node = self~makeNode("this", line)
  else do
    node = self~makeNode("literal", line)
    if wordpos(type, "num bigint str") > 0 then node["value"] = maker~new(value)
    else node["value"] = maker
  end
  if length(value) < 60 then shared[key] = node
  return node

::method makeNode unguarded
  use strict arg kind, line
  node = .directory~new
  node["kind"] = kind
  node["line"] = line
  return node

::method optionalSemi unguarded
  self~matchPunct(";")
  return self

/* ---- statements ---- */

::method parseStatement unguarded
  expose atTop moduleMode ctxStrict
  isTop = atTop
  atTop = 0
  line = self~peek[3]
  if self~isPunct("{") then return self~parseBlock
  if self~isPunct(";") then do
    self~next
    return self~makeNode("empty", line)
  end
  if self~peekType = "name" then do
    kw = self~peekValue
    select
      when kw = "var" then return self~parseVarStatement
      when kw = "let" then do
        /* let as identifier in sloppy code: let = 5 / let.x */
        nxt = self~peek(1)
        if nxt[1] = "name" then return self~parseVarStatement
        if nxt[2] = "[" then return self~parseVarStatement
        if nxt[2] = "{" then return self~parseVarStatement
      end
      when kw = "const" then return self~parseVarStatement
      when kw = "using" then do
        nxt = self~peek(1)
        if nxt[1] = "name" then return self~parseUsingStatement(0)
      end
      when kw = "function" then return self~parseFunctionDecl
      when kw = "async" then do
        nxt = self~peek(1)
        if nxt[2] = "function" then do
          if \nxt[4] then return self~parseFunctionDecl
        end
      end
      when kw = "await" then do
        nxt = self~peek(1)
        if nxt[2] = "using" then do
          nxt2 = self~peek(2)
          if nxt2[1] = "name" then return self~parseUsingStatement(1)
        end
      end
      when kw = "class" then return self~parseClassDecl
      when kw = "if" then return self~parseIf
      when kw = "while" then return self~parseWhile
      when kw = "do" then return self~parseDo
      when kw = "for" then return self~parseFor
      when kw = "return" then return self~parseReturn
      when kw = "break" then return self~parseBreakContinue("break", line)
      when kw = "continue" then return self~parseBreakContinue("continue", line)
      when kw = "with" then do
        if ctxStrict then self~error("with is not allowed in strict mode")
        self~next
        node = self~makeNode("with", line)
        self~expectPunct("(")
        node["object"] = self~parseExpression
        self~expectPunct(")")
        self~withIn(1)
        node["body"] = self~parseStatement
        self~withIn(-1)
        return node
      end
      when kw = "throw" then do
        self~next
        /* [no LineTerminator here] after throw */
        if self~peek[4] then do
          self~error("illegal newline after throw")
        end
        node = self~makeNode("throw", line)
        node["value"] = self~parseExpression
        self~optionalSemi
        return node
      end
      when kw = "try" then return self~parseTry
      when kw = "switch" then return self~parseSwitch
      when kw = "import" then do
        nxt = self~peek(1)
        /* import(...) and import.meta are expressions */
        if nxt[2] \= "(" then do
          if nxt[2] \= "." then do
            if moduleMode then do
              if isTop then return self~parseImportDecl(line)
            end
            self~error("import declarations may only appear at the top level of a module")
          end
        end
      end
      when kw = "export" then do
        nxt = self~peek(1)
        isDecl = 0
        if nxt[2] = "{" then isDecl = 1
        if nxt[2] = "*" then isDecl = 1
        if nxt[1] = "name" then do
          if wordpos(nxt[2], "var let const function class default async") > 0 then isDecl = 1
        end
        if isDecl then do
          if moduleMode then do
            if isTop then return self~parseExportDecl(line)
          end
          self~error("export declarations may only appear at the top level of a module")
        end
      end
      otherwise nop
    end
  end
  if self~peekType = "name" then do
    nxt = self~peek(1)
    if nxt[1] = "punct" then do
      if nxt[2] = ":" then do
        label = self~next[2]
        self~next
        node = self~makeNode("labeled", line)
        node["label"] = label
        node["body"] = self~parseStatement
        return node
      end
    end
  end
  node = self~makeNode("exprStmt", line)
  node["expr"] = self~parseExpression
  self~optionalSemi
  return node

/* ---- modules: import / export declarations ----
   Node kinds: importDecl {spec, defaultName, nsName, entries
   [{imported, local}]}, exportDecl {decl}, exportList {entries
   [{local, exported}], spec-or-nil}, exportAll {spec, nsName},
   exportDefault {decl-or-nil, expr-or-nil}. */

::method parseModuleSpecifier unguarded
  if self~peekType \= "str" then do
    self~error("expected module specifier string but found '"self~peekValue"'")
  end
  return self~next[2]

/* using / await using declarations (explicit resource
   management): using name = expr [, name = expr];  Names only,
   initializer required. Node {kind:usingDecl, decls, awaitFlag}. */
::method parseUsingStatement unguarded
  use strict arg awaitFlag
  line = self~peek[3]
  if awaitFlag then self~next
  self~next
  decls = .array~new
  do forever
    d = .directory~new
    pat = self~makeNode("patternIdent", line)
    pat["name"] = self~expectName
    d["pattern"] = pat
    d["name"] = pat["name"]
    if \self~matchPunct("=") then self~error("using declaration requires an initializer")
    d["init"] = self~parseAssignment
    decls~append(d)
    if \self~matchPunct(",") then leave
  end
  node = self~makeNode("usingDecl", line)
  node["decls"] = decls
  node["awaitFlag"] = awaitFlag
  self~optionalSemi
  return node

/* Import attributes: with { type: "json" } (legacy assert too).
   Returns a directory of string->string, or .nil. */
::method parseImportAttributes unguarded
  if self~isName("with") | self~isName("assert") then do
    self~next
    attrs = .directory~new
    self~expectPunct("{")
    do while \self~isPunct("}")
      if self~peekType = "str" then key = self~next[2]
      else key = self~expectName
      self~expectPunct(":")
      if self~peekType \= "str" then self~error("import attribute values must be strings")
      val = self~next[2]
      if attrs~hasIndex(key) then self~error("duplicate import attribute '"key"'")
      attrs[key] = val
      if \self~matchPunct(",") then leave
      if self~isPunct("}") then leave
    end
    self~expectPunct("}")
    return attrs
  end
  return .nil

::method parseImportDecl unguarded
  use strict arg line
  self~next
  node = self~makeNode("importDecl", line)
  node["defaultName"] = .nil
  node["nsName"] = .nil
  node["entries"] = .array~new
  if self~peekType = "str" then do
    /* side-effect import: import "spec" */
    node["spec"] = self~next[2]
    node["attributes"] = self~parseImportAttributes
    self~optionalSemi
    return node
  end
  if self~peekType = "name" then do
    node["defaultName"] = self~next[2]
    self~matchPunct(",")
  end
  if self~matchPunct("*") then do
    if \self~isName("as") then self~error("expected 'as' in namespace import")
    self~next
    node["nsName"] = self~expectName
  end
  else if self~matchPunct("{") then do
    do while \self~isPunct("}")
      entry = .directory~new
      if self~peekType = "str" then entry["imported"] = self~next[2]
      else entry["imported"] = self~expectName
      entry["local"] = entry["imported"]
      if self~isName("as") then do
        self~next
        entry["local"] = self~expectName
      end
      node["entries"]~append(entry)
      if \self~matchPunct(",") then leave
      if self~isPunct("}") then leave
    end
    self~expectPunct("}")
  end
  if \self~isName("from") then self~error("expected 'from' in import declaration")
  self~next
  node["spec"] = self~parseModuleSpecifier
  node["attributes"] = self~parseImportAttributes
  self~optionalSemi
  return node

::method parseExportDecl unguarded
  use strict arg line
  self~next
  if self~matchPunct("*") then do
    node = self~makeNode("exportAll", line)
    node["nsName"] = .nil
    if self~isName("as") then do
      self~next
      if self~peekType = "str" then node["nsName"] = self~next[2]
      else node["nsName"] = self~expectName
    end
    if \self~isName("from") then self~error("expected 'from' in export * declaration")
    self~next
    node["spec"] = self~parseModuleSpecifier
    node["attributes"] = self~parseImportAttributes
    self~optionalSemi
    return node
  end
  if self~matchPunct("{") then do
    node = self~makeNode("exportList", line)
    entries = .array~new
    do while \self~isPunct("}")
      entry = .directory~new
      if self~peekType = "str" then entry["local"] = self~next[2]
      else entry["local"] = self~expectName
      entry["exported"] = entry["local"]
      if self~isName("as") then do
        self~next
        if self~peekType = "str" then entry["exported"] = self~next[2]
        else entry["exported"] = self~expectName
      end
      entries~append(entry)
      if \self~matchPunct(",") then leave
      if self~isPunct("}") then leave
    end
    self~expectPunct("}")
    node["entries"] = entries
    node["spec"] = .nil
    node["attributes"] = .nil
    if self~isName("from") then do
      self~next
      node["spec"] = self~parseModuleSpecifier
      node["attributes"] = self~parseImportAttributes
    end
    self~optionalSemi
    return node
  end
  if self~isName("default") then do
    self~next
    node = self~makeNode("exportDefault", line)
    node["decl"] = .nil
    node["expr"] = .nil
    isFunc = 0
    if self~isName("function") then isFunc = 1
    if self~isName("async") then do
      nxt = self~peek(1)
      if nxt[2] = "function" then do
        if \nxt[4] then isFunc = 1
      end
    end
    if isFunc then do
      fLine = self~peek[3]
      isAsync = 0
      if self~isName("async") then do
        self~next
        isAsync = 1
      end
      self~next
      isGen = self~matchPunct("*")
      fname = "*default*"
      if self~peekType = "name" then fname = self~next[2]
      decl = self~parseFunctionRest(fLine, fname, isAsync, isGen)
      decl["kind"] = "funcDecl"
      node["decl"] = decl
      return node
    end
    if self~isName("class") then do
      decl = self~parseClassDecl
      if decl["name"]~identityHash == .nil~identityHash then decl["name"] = "*default*"
      node["decl"] = decl
      return node
    end
    node["expr"] = self~parseAssignment
    self~optionalSemi
    return node
  end
  /* export <declaration> */
  node = self~makeNode("exportDecl", line)
  if self~isName("var") then node["decl"] = self~parseVarStatement
  else if self~isName("let") then node["decl"] = self~parseVarStatement
  else if self~isName("const") then node["decl"] = self~parseVarStatement
  else if self~isName("function") then node["decl"] = self~parseFunctionDecl
  else if self~isName("async") then node["decl"] = self~parseFunctionDecl
  else if self~isName("class") then node["decl"] = self~parseClassDecl
  else self~error("expected declaration after export")
  return node

/* break/continue: [no LineTerminator here] before the label, so
   a label on the next line is a separate labelled statement. */
::method parseBreakContinue unguarded
  use strict arg kind, line
  self~next
  node = self~makeNode(kind, line)
  node["label"] = .nil
  if self~peekType = "name" then do
    if \self~peek[4] then node["label"] = self~next[2]
  end
  self~optionalSemi
  return node

::method parseBlock unguarded
  line = self~peek[3]
  self~expectPunct("{")
  body = .array~new
  do while \self~isPunct("}")
    if self~atEof then self~error("unterminated block")
    body~append(self~parseStatement)
  end
  self~expectPunct("}")
  node = self~makeNode("block", line)
  node["body"] = body
  return node

/* The body of a function. Of the scripts of real pages about 30% of the tree is
   ever used (eight pages, 24 Dec 2026). With later on, a body of 40 tokens or
   more is stepped over and only its text is kept; finish reads it when the
   function is called for the first time. (Keeping its tokens saved nothing:
   garbage collection took what the parser gained.) A function that is called
   where it stands is read at once. A mistake in the grammar of a body then
   comes at the call, as a SyntaxError; the lexer has seen its brackets. */
::method setWiths unguarded
  expose withs
  use strict arg withs
  return self
::method functionBlock unguarded
  expose tokens pos ctxAsync ctxGen ctxStrict moduleMode later whole shared withs
  if \later then return self~parseBlock
  open = tokens[pos]
  if \open~hasIndex(12) then return self~parseBlock
  close = open[12]
  if close - pos < 40 | close >= tokens~items then return self~parseBlock
  if tokens[close + 1][2] == "(" then return self~parseBlock
  if tokens[close + 1][2] == ")" then if close + 2 <= tokens~items then if tokens[close + 2][2] == "(" then return self~parseBlock
  node = self~makeNode("block", open[3])
  node["later"] = .array~of(substr(whole, open[11], open[13] - open[11] + 1), open[3], ctxAsync, ctxGen, ctxStrict, moduleMode, shared, withs)
  pos = close + 1
  return node
::method finish class unguarded
  /* the body first, then the mark away: two activities may both do this */
  use strict arg node
  l = node["later"]
  if l~identityHash == .nil~identityHash then return node
  node["body"] = .JSParser~new(l[1], 0, 1, l[2], l[7])~setContext(l[3], l[4], l[5], l[6])~setWiths(l[8])~parseBlock["body"]
  node~remove("later")
  return node

::method parseVarStatement unguarded
  node = self~parseVarDecl
  self~optionalSemi
  return node

::method parseVarDecl unguarded
  expose noIn
  use arg allowNoInit
  if allowNoInit~identityHash == .nil~identityHash then allowNoInit = 0
  line = self~peek[3]
  declKind = self~next[2]
  decls = .array~new
  do forever
    d = .directory~new
    if self~isPunct("[") then d["pattern"] = self~parsePattern
    else if self~isPunct("{") then d["pattern"] = self~parsePattern
    else do
      pat = self~makeNode("patternIdent", line)
      pat["name"] = self~expectName
      d["pattern"] = pat
    end
    names = self~patternNames(d["pattern"])
    if names~items > 0 then d["name"] = names[1]
    else d["name"] = .nil
    d["init"] = .nil
    if self~matchPunct("=") then do
      savedNoIn = noIn
      d["init"] = self~parseAssignment
      if d["pattern"]["kind"] == "patternIdent" then self~giveName(d["init"], d["pattern"]["name"])
      noIn = savedNoIn
    end
    else do
      if d["pattern"]["kind"] \= "patternIdent" then do
        if \allowNoInit then self~error("destructuring declaration requires an initializer")
      end
    end
    decls~append(d)
    if \self~matchPunct(",") then leave
  end
  node = self~makeNode("varDecl", line)
  node["declKind"] = declKind
  node["decls"] = decls
  return node

::method parseFunctionDecl unguarded
  line = self~peek[3]
  isAsync = 0
  if self~isName("async") then do
    self~next
    isAsync = 1
  end
  self~next
  isGen = self~matchPunct("*")
  name = self~expectName
  node = self~parseFunctionRest(line, name, isAsync, isGen)
  node["kind"] = "funcDecl"
  return node

/* let f = () => 1; { f: function () { } }; the function is called f */
::method giveName private unguarded
  use strict arg node, name
  if \name~isA(.String) then return
  if wordpos(node["kind"], "funcExpr classExpr") = 0 then return
  own = node["name"]
  if own~isA(.String) then if own \== "" then return
  node["given"] = name

/* Parses (params) { body } after the function name (or none).
   Sets async/generator/strict context for params and body;
   "use strict" directive is pre-scanned so strict-only syntax
   rules (delete name, octal) apply inside the body. */
::method parseFunctionRest unguarded
  expose ctxAsync ctxGen ctxStrict tokens pos
  use arg line, name, isAsync = 0, isGen = 0, takesParams = 1
  savedAsync = ctxAsync
  savedGen = ctxGen
  savedStrict = ctxStrict
  if self~scanDirectiveStrict then ctxStrict = 1
  ctxAsync = isAsync
  ctxGen = isGen
  before = tokens[pos][7]
  if takesParams then params = self~parseParams
  else params = .directory~new~~put(.array~new, "params")~~put(.array~new, "defaults")
  body = self~functionBlock
  after = tokens[pos - 1][7]
  nodeStrict = ctxStrict
  ctxAsync = savedAsync
  ctxGen = savedGen
  ctxStrict = savedStrict
  node = self~makeNode("funcExpr", line)
  node["name"] = name
  node["params"] = params["params"]
  node["defaults"] = params["defaults"]
  node["rest"] = params["rest"]
  node["body"] = body
  node["arrow"] = 0
  node["exprBody"] = 0
  node["async"] = isAsync
  node["generator"] = isGen
  node["strict"] = nodeStrict
  /* the object "arguments" is only made for a function that names it */
  body["arguments"] = before \== after | before~identityHash == .nil~identityHash
  return node

/* Look ahead from the parameter list: ( ... ) { "use strict" */
::method scanDirectiveStrict unguarded
  expose tokens pos
  idx = pos
  if tokens[idx][2] \= "(" then return 0
  depth = 0
  do while idx <= tokens~items
    v = tokens[idx][2]
    if v = "(" then depth = depth + 1
    else if v = ")" then do
      depth = depth - 1
      if depth = 0 then do
        idx = idx + 1
        leave
      end
    end
    idx = idx + 1
  end
  if idx > tokens~items then return 0
  if tokens[idx][2] \= "{" then return 0
  if idx + 1 > tokens~items then return 0
  if tokens[idx + 1][1] \= "str" then return 0
  return tokens[idx + 1][2] == "use strict"

::method parseParams unguarded
  self~expectPunct("(")
  params = .array~new
  defaults = .array~new
  rest = .nil
  if \self~isPunct(")") then do
    do forever
      if self~matchPunct("...") then do
        rest = self~parsePatternOrName
        leave
      end
      params~append(self~parsePatternOrName)
      if self~matchPunct("=") then do
        value = self~parseAssignment
        if params[params~items]~hasIndex("name") then self~giveName(value, params[params~items]["name"])
        defaults~append(value)
      end
      else defaults~append(.nil)
      if \self~matchPunct(",") then leave
      if self~isPunct(")") then leave
    end
  end
  self~expectPunct(")")
  out = .directory~new
  out["params"] = params
  out["defaults"] = defaults
  out["rest"] = rest
  return out

::method parsePatternOrName unguarded
  line = self~peek[3]
  if self~isPunct("[") then return self~parsePattern
  if self~isPunct("{") then return self~parsePattern
  pat = self~makeNode("patternIdent", line)
  pat["name"] = self~expectName
  return pat

/* Destructuring pattern: [a, , b = d, ...rest] or
   {a, b: pat, c = d, [expr]: pat, ...rest} */
::method parsePattern unguarded
  line = self~peek[3]
  if self~matchPunct("[") then do
    node = self~makeNode("patternArray", line)
    elems = .array~new
    do while \self~isPunct("]")
      if self~matchPunct(",") then do
        elems~append(.nil)
        iterate
      end
      e = .directory~new
      e["rest"] = 0
      e["default"] = .nil
      if self~matchPunct("...") then do
        e["rest"] = 1
        e["target"] = self~parsePatternOrName
        elems~append(e)
        leave
      end
      e["target"] = self~parsePatternOrName
      if self~matchPunct("=") then e["default"] = self~parseAssignment
      elems~append(e)
      if \self~matchPunct(",") then leave
    end
    self~expectPunct("]")
    node["elems"] = elems
    return node
  end
  self~expectPunct("{")
  node = self~makeNode("patternObject", line)
  props = .array~new
  do while \self~isPunct("}")
    pr = .directory~new
    pr["rest"] = 0
    pr["default"] = .nil
    pr["key"] = .nil
    pr["keyExpr"] = .nil
    if self~matchPunct("...") then do
      pr["rest"] = 1
      pr["target"] = self~parsePatternOrName
      props~append(pr)
      leave
    end
    if self~matchPunct("[") then do
      pr["keyExpr"] = self~parseExpression
      self~expectPunct("]")
      self~expectPunct(":")
      pr["target"] = self~parsePatternOrName
    end
    else do
      if self~peekType = "str" then pr["key"] = self~next[2]
      else if self~peekType = "num" then pr["key"] = .JSConvert~formatNumber(self~next[2])
      else pr["key"] = self~expectName
      if self~matchPunct(":") then pr["target"] = self~parsePatternOrName
      else do
        pat = self~makeNode("patternIdent", line)
        pat["name"] = pr["key"]
        pr["target"] = pat
      end
    end
    if self~matchPunct("=") then pr["default"] = self~parseAssignment
    props~append(pr)
    if \self~matchPunct(",") then leave
    if self~isPunct("}") then leave
  end
  self~expectPunct("}")
  node["props"] = props
  return node

::method patternNames unguarded
  use strict arg pat
  out = .array~new
  if pat~identityHash == .nil~identityHash then return out
  if pat["kind"] = "patternIdent" then do
    out~append(pat["name"])
    return out
  end
  if pat["kind"] = "patternArray" then do
    do e over pat["elems"]
      if e~identityHash \== .nil~identityHash then do
        do nm over self~patternNames(e["target"])
          out~append(nm)
        end
      end
    end
    return out
  end
  if pat["kind"] = "patternObject" then do
    do pr over pat["props"]
      do nm over self~patternNames(pr["target"])
        out~append(nm)
      end
    end
    return out
  end
  return out

/* Convert an array/object literal node (assignment target) or
   identifier/member into a destructuring pattern node. */
::method convertToPattern unguarded
  use strict arg node
  line = node["line"]
  if node["kind"] = "ident" then do
    pat = self~makeNode("patternIdent", line)
    pat["name"] = node["name"]
    return pat
  end
  if node["kind"] = "member" then do
    pat = self~makeNode("patternMember", line)
    pat["member"] = node
    return pat
  end
  if node["kind"] = "arrayLit" then do
    pat = self~makeNode("patternArray", line)
    elems = .array~new
    do e over node["elems"]
      if e~identityHash == .nil~identityHash then do
        elems~append(.nil)
        iterate
      end
      entry = .directory~new
      entry["rest"] = 0
      entry["default"] = .nil
      if e["kind"] = "spread" then do
        entry["rest"] = 1
        entry["target"] = self~convertToPattern(e["arg"])
      end
      else if e["kind"] = "assign" then do
        if e["op"] = "=" then do
          entry["target"] = self~convertToPattern(e["target"])
          entry["default"] = e["value"]
        end
        else self~error("invalid destructuring target")
      end
      else entry["target"] = self~convertToPattern(e)
      elems~append(entry)
    end
    pat["elems"] = elems
    return pat
  end
  if node["kind"] = "objectLit" then do
    pat = self~makeNode("patternObject", line)
    props = .array~new
    do pr over node["props"]
      entry = .directory~new
      entry["rest"] = 0
      entry["default"] = .nil
      entry["key"] = pr["key"]
      entry["keyExpr"] = pr["keyExpr"]
      if pr["kind"] = "spread" then do
        entry["rest"] = 1
        entry["target"] = self~convertToPattern(pr["value"])
      end
      else do
        v = pr["value"]
        if v["kind"] = "assign" then do
          if v["op"] \= "=" then self~error("invalid destructuring target")
          entry["target"] = self~convertToPattern(v["target"])
          entry["default"] = v["value"]
        end
        else entry["target"] = self~convertToPattern(v)
      end
      props~append(entry)
    end
    pat["props"] = props
    return pat
  end
  self~error("invalid destructuring target")

::method parseClassDecl unguarded
  expose ctxStrict ctxAsync ctxGen
  line = self~peek[3]
  self~next
  name = .nil
  if self~peekType = "name" then do
    if \self~isName("extends") then name = self~next[2]
  end
  superExpr = .nil
  if self~isName("extends") then do
    self~next
    superExpr = self~parseAssignment
  end
  self~expectPunct("{")
  methods = .array~new
  savedStrict = ctxStrict
  ctxStrict = 1
  do while \self~isPunct("}")
    if self~atEof then self~error("unterminated class body")
    if self~matchPunct(";") then iterate
    if self~isName("static") then if self~peek(1)[2] == "{" then if self~peek(1)[1] == "punct" then do
      m = .directory~new                              /* static { ... } */
      line2 = self~next[3]
      m["name"] = "static {}"
      m["keyExpr"] = .nil
      m["static"] = 1
      m["private"] = 0
      m["kind"] = "block"
      m["init"] = .nil
      m["func"] = self~parseFunctionRest(line2, "", 0, 0, 0)
      methods~append(m)
      iterate
    end
    isStatic = 0
    if self~isName("static") then do
      nxt = self~peek(1)
      if nxt[2] \= "(" then do
        if nxt[2] \= "=" then do
          if nxt[2] \= ";" & nxt[2] \= "}" then do
            self~next
            isStatic = 1
          end
        end
      end
    end
    mLine = self~peek[3]
    mKind = "method"
    isAsync = 0
    isGen = 0
    if self~isName("async") then do
      nxt = self~peek(1)
      if nxt[2] \= "(" then do
        if nxt[2] \= "=" then do
          if nxt[2] \= ";" then do
            if \nxt[4] then do
              self~next
              isAsync = 1
            end
          end
        end
      end
    end
    if self~matchPunct("*") then isGen = 1
    if isAsync = 0 then do
      if isGen = 0 then do
        if self~isName("get") then do
          nxt = self~peek(1)
          if nxt[2] \= "(" then do
            if nxt[2] \= "=" then do
              if nxt[2] \= ";" & nxt[2] \= "}" then do
                self~next
                mKind = "get"
              end
            end
          end
        end
        else if self~isName("set") then do
          nxt = self~peek(1)
          if nxt[2] \= "(" then do
            if nxt[2] \= "=" then do
              if nxt[2] \= ";" & nxt[2] \= "}" then do
                self~next
                mKind = "set"
              end
            end
          end
        end
      end
    end
    isPrivate = 0
    if self~matchPunct("#") then isPrivate = 1
    mName = .nil
    mKeyExpr = .nil
    if isPrivate then mName = "#"self~expectName
    else if self~matchPunct("[") then do
      mKeyExpr = self~parseExpression
      self~expectPunct("]")
    end
    else if self~peekType = "str" then mName = self~next[2]
    else if self~peekType = "num" then mName = .JSConvert~formatNumber(self~next[2])
    else mName = self~expectName
    m = .directory~new
    m["name"] = mName
    m["keyExpr"] = mKeyExpr
    m["static"] = isStatic
    m["private"] = isPrivate
    m["async"] = isAsync
    m["generator"] = isGen
    if self~isPunct("=") then do
      self~next
      m["kind"] = "field"
      m["init"] = self~parseAssignment
      self~giveName(m["init"], mName)
      m["func"] = .nil
      self~optionalSemi
    end
    else if self~isPunct(";") then do
      self~next
      m["kind"] = "field"
      m["init"] = .nil
      m["func"] = .nil
    end
    else if self~isPunct("}") | self~fieldEnds(mKind, isAsync, isGen) then do
      m["kind"] = "field"
      m["init"] = .nil
      m["func"] = .nil
    end
    else do
      m["kind"] = mKind
      fnName = mName
      if fnName~identityHash == .nil~identityHash then fnName = ""
      if mKind \= "method" then fnName = mKind" "fnName
      m["func"] = self~parseFunctionRest(mLine, fnName, isAsync, isGen)
      if mName \== "constructor" | isStatic then m["func"]["member"] = 1
      m["init"] = .nil
    end
    methods~append(m)
  end
  ctxStrict = savedStrict
  self~expectPunct("}")
  node = self~makeNode("classDecl", line)
  node["name"] = name
  node["super"] = superExpr
  node["methods"] = methods
  return node

/* a field without a value may end with its line */
::method fieldEnds private unguarded
  use strict arg kind, isAsync, isGen
  if kind \== "method" | isAsync | isGen then return 0
  if self~isPunct("(") then return 0
  return self~peek[4]
::method parseIf unguarded
  line = self~peek[3]
  self~next
  self~expectPunct("(")
  test = self~parseExpression
  self~expectPunct(")")
  node = self~makeNode("if", line)
  node["test"] = test
  node["consequent"] = self~parseStatement
  node["alternate"] = .nil
  if self~isName("else") then do
    self~next
    node["alternate"] = self~parseStatement
  end
  return node

::method parseWhile unguarded
  line = self~peek[3]
  self~next
  self~expectPunct("(")
  test = self~parseExpression
  self~expectPunct(")")
  node = self~makeNode("while", line)
  node["test"] = test
  node["body"] = self~parseStatement
  return node

::method parseDo unguarded
  line = self~peek[3]
  self~next
  body = self~parseStatement
  if \self~isName("while") then self~error("expected 'while' after do body")
  self~next
  self~expectPunct("(")
  test = self~parseExpression
  self~expectPunct(")")
  self~optionalSemi
  node = self~makeNode("doWhile", line)
  node["test"] = test
  node["body"] = body
  return node

::method parseFor unguarded
  expose noIn ctxAsync tokens pos
  line = self~peek[3]
  self~next
  isAwait = 0
  if ctxAsync then do
    if self~isName("await") then do
      nxt = self~peek(1)
      if nxt[2] = "(" then do
        self~next
        isAwait = 1
      end
    end
  end
  /* an "in" at the depth of the head belongs to the for; one inside brackets
     or a function there is the operator */
  headDepth = tokens[pos][8]
  self~expectPunct("(")
  init = .nil
  declKind = .nil
  if \self~isPunct(";") then do
    if self~isName("var") then do
      declKind = "var"
      savedNoIn = noIn
      noIn = headDepth
      init = self~parseVarDecl(1)
      noIn = savedNoIn
    end
    else if self~isName("let") then do
      declKind = "let"
      savedNoIn = noIn
      noIn = headDepth
      init = self~parseVarDecl(1)
      noIn = savedNoIn
    end
    else if self~isName("const") then do
      declKind = "const"
      savedNoIn = noIn
      noIn = headDepth
      init = self~parseVarDecl(1)
      noIn = savedNoIn
    end
    else do
      savedNoIn = noIn
      noIn = headDepth
      init = self~parseExpression
      noIn = savedNoIn
    end
  end
  if self~isName("of") then do
    self~next
    node = self~makeNode("forOf", line)
    if declKind~identityHash == .nil~identityHash then do
      if init~identityHash \== .nil~identityHash then do
        if init["kind"] = "arrayLit" then init = self~convertToPattern(init)
        else if init["kind"] = "objectLit" then init = self~convertToPattern(init)
      end
    end
    node["init"] = init
    node["declKind"] = declKind
    node["await"] = isAwait
    node["right"] = self~parseAssignment
    self~expectPunct(")")
    node["body"] = self~parseStatement
    return node
  end
  if isAwait then self~error("for await requires an 'of' clause")
  if self~isName("in") then do
    self~next
    node = self~makeNode("forIn", line)
    if declKind~identityHash == .nil~identityHash then do
      if init~identityHash \== .nil~identityHash then do
        if init["kind"] = "arrayLit" then init = self~convertToPattern(init)
        else if init["kind"] = "objectLit" then init = self~convertToPattern(init)
      end
    end
    node["init"] = init
    node["declKind"] = declKind
    node["right"] = self~parseExpression
    self~expectPunct(")")
    node["body"] = self~parseStatement
    return node
  end
  self~expectPunct(";")
  test = .nil
  if \self~isPunct(";") then test = self~parseExpression
  self~expectPunct(";")
  update = .nil
  if \self~isPunct(")") then update = self~parseExpression
  self~expectPunct(")")
  node = self~makeNode("for", line)
  node["init"] = init
  node["declKind"] = declKind
  node["test"] = test
  node["update"] = update
  node["body"] = self~parseStatement
  return node

::method parseReturn unguarded
  line = self~peek[3]
  self~next
  node = self~makeNode("return", line)
  node["value"] = .nil
  if self~isPunct(";") then do
    self~next
    return node
  end
  if self~isPunct("}") then return node
  if self~atEof then return node
  /* ASI: [no LineTerminator here] after return */
  if self~peek[4] then return node
  node["value"] = self~parseExpression
  self~optionalSemi
  return node

::method parseTry unguarded
  line = self~peek[3]
  self~next
  node = self~makeNode("try", line)
  node["block"] = self~parseBlock
  node["catchParam"] = .nil
  node["catchPattern"] = .nil
  node["catchBlock"] = .nil
  node["finallyBlock"] = .nil
  if self~isName("catch") then do
    self~next
    if self~matchPunct("(") then do
      if self~isPunct("[") then node["catchPattern"] = self~parsePattern
      else if self~isPunct("{") then node["catchPattern"] = self~parsePattern
      else node["catchParam"] = self~expectName
      self~expectPunct(")")
    end
    node["catchBlock"] = self~parseBlock
  end
  if self~isName("finally") then do
    self~next
    node["finallyBlock"] = self~parseBlock
  end
  if node["catchBlock"]~identityHash == .nil~identityHash then do
    if node["finallyBlock"]~identityHash == .nil~identityHash then do
      self~error("try requires catch or finally")
    end
  end
  return node

::method parseSwitch unguarded
  line = self~peek[3]
  self~next
  self~expectPunct("(")
  disc = self~parseExpression
  self~expectPunct(")")
  self~expectPunct("{")
  cases = .array~new
  do while \self~isPunct("}")
    if self~atEof then self~error("unterminated switch")
    c = .directory~new
    if self~isName("case") then do
      self~next
      c["test"] = self~parseExpression
    end
    else if self~isName("default") then do
      self~next
      c["test"] = .nil
    end
    else self~error("expected case or default in switch")
    self~expectPunct(":")
    stmts = .array~new
    do forever
      if self~isPunct("}") then leave
      if self~isName("case") then leave
      if self~isName("default") then leave
      stmts~append(self~parseStatement)
    end
    c["body"] = stmts
    cases~append(c)
  end
  self~expectPunct("}")
  node = self~makeNode("switch", line)
  node["discriminant"] = disc
  node["cases"] = cases
  return node

/* ---- expressions ---- */

::method parseExpression unguarded
  expose tokens pos
  line = tokens[pos][3]
  expr = self~parseAssignment
  if self~isPunct(",") then do
    exprs = .array~new
    exprs~append(expr)
    do while self~matchPunct(",")
      exprs~append(self~parseAssignment)
    end
    node = self~makeNode("seq", line)
    node["exprs"] = exprs
    return node
  end
  return expr

::method parseAssignment unguarded
  expose ctxGen ctxAsync tokens pos
  tok = tokens[pos]
  line = tok[3]
  type = tok[1]
  /* one word or value and then the end of the expression: most of a program */
  if type \== "punct" then if type \== "eof" then do
    after = tokens[pos + 1]
    if after[1] == "punct" then if pos(after[2], ",);]}:") > 0 then ,
      if type \== "name" then return self~parsePrimary
      else if wordpos(tok[2], "yield await new typeof void delete") = 0 then return self~parsePrimary
  end
  /* yield expression (generator context) */
  if ctxGen then do
    if self~isName("yield") then do
      self~next
      node = self~makeNode("yield", line)
      node["delegate"] = self~matchPunct("*")
      node["value"] = .nil
      if \node["delegate"] then do
        if self~peek[4] then return node
        if self~isPunct(";") then return node
        if self~isPunct(",") then return node
        if self~isPunct(")") then return node
        if self~isPunct("]") then return node
        if self~isPunct("}") then return node
        if self~isPunct(":") then return node
        if self~atEof then return node
      end
      node["value"] = self~parseAssignment
      return node
    end
  end
  /* async arrow: async name => ... / async (params) => ... */
  if tok[2] == "async" then if type == "name" then do
    nxt = self~peek(1)
    if nxt[1] = "name" then do
      nxt2 = self~peek(2)
      if nxt2[2] = "=>" then do
        if \nxt[4] then do
          self~next
          pat = self~makeNode("patternIdent", line)
          pat["name"] = self~next[2]
          self~next
          return self~parseArrowBody(line, .array~of(pat), .array~of(.nil), .nil, 1)
        end
      end
    end
    if nxt[2] = "(" then do
      if \nxt[4] then do
        savedPos = self~peekPos
        self~next
        if self~lookaheadArrow then do
          params = self~parseParams
          if self~peek[4] then self~error("illegal newline before =>")
          self~expectPunct("=>")
          return self~parseArrowBody(line, params["params"], params["defaults"], params["rest"], 1)
        end
        self~setPos(savedPos)
      end
    end
  end
  /* arrow: name => ... */
  if type == "name" then do
    nxt = tokens[pos + 1]
    if nxt[2] = "=>" then do
      if nxt[4] then self~error("illegal newline before =>")
      pat = self~makeNode("patternIdent", line)
      pat["name"] = self~next[2]
      self~next
      return self~parseArrowBody(line, .array~of(pat), .array~of(.nil), .nil, 0)
    end
  end
  /* arrow: (params) => ... */
  if self~isPunct("(") then do
    if tok~hasIndex(6) then do
      params = self~parseParams
      if self~peek[4] then self~error("illegal newline before =>")
      self~expectPunct("=>")
      return self~parseArrowBody(line, params["params"], params["defaults"], params["rest"], 0)
    end
  end
  left = self~parseConditional
  tok = tokens[pos]
  if tok[1] == "punct" then do
    op = tok[2]
    if right(op, 1) == "=" then if wordpos(op, "= += -= *= /= %= **= &= |= ^= <<= >>= >>>= &&= ||= ??=") > 0 then do
      self~next
      node = self~makeNode("assign", line)
      node["op"] = op
      if op = "=" then do
        if left["kind"] = "arrayLit" then left = self~convertToPattern(left)
        else if left["kind"] = "objectLit" then left = self~convertToPattern(left)
      end
      node["target"] = left
      node["value"] = self~parseAssignment
      if left["kind"] == "ident" then if wordpos(op, "= &&= ||= ??=") > 0 then self~giveName(node["value"], left["name"])
      return node
    end
  end
  return left

::method peekPos unguarded
  expose pos
  return pos

::method setPos unguarded
  expose pos
  use strict arg newPos
  pos = newPos
  return self

::method lookaheadArrow unguarded
  /* the lexer has matched the brackets and saw the => behind them */
  expose tokens pos
  return tokens[pos]~hasIndex(6)

::method parseArrowBody unguarded
  expose ctxAsync ctxGen ctxStrict
  use arg line, params, defaults, rest, isAsync = 0
  savedAsync = ctxAsync
  savedGen = ctxGen
  savedStrict = ctxStrict
  ctxAsync = isAsync
  ctxGen = 0
  node = self~makeNode("funcExpr", line)
  node["name"] = ""
  node["params"] = params
  node["defaults"] = defaults
  node["rest"] = rest
  node["arrow"] = 1
  node["async"] = isAsync
  node["generator"] = 0
  if self~isPunct("{") then do
    if self~peek(1)[1] = "str" then do
      if self~peek(1)[2] == "use strict" then ctxStrict = 1
    end
    node["body"] = self~functionBlock
    node["exprBody"] = 0
  end
  else do
    node["body"] = self~parseAssignment
    node["exprBody"] = 1
  end
  node["strict"] = ctxStrict
  ctxAsync = savedAsync
  ctxGen = savedGen
  ctxStrict = savedStrict
  return node

::method parseConditional unguarded
  expose tokens pos
  line = tokens[pos][3]
  expr = self~parseBinary(1)
  if tokens[pos][2] == "?" then if tokens[pos][1] == "punct" then do
    self~next
    node = self~makeNode("cond", line)
    node["test"] = expr
    node["consequent"] = self~parseAssignment
    self~expectPunct(":")
    node["alternate"] = self~parseAssignment
    return node
  end
  return expr

::method binaryPrecedence unguarded
  expose noIn
  use strict arg tok
  if tok~hasIndex(5) then return tok[5]
  if tok[1] \== "name" then return 0
  if tok[2] == "instanceof" then return 10
  if tok[2] == "in" then if noIn = 0 | tok[8] > noIn then return 10
  return 0

::method parseBinary unguarded
  expose tokens pos
  use strict arg minPrec
  line = tokens[pos][3]
  left = self~parseUnary
  do forever
    tok = tokens[pos]
    if tok~hasIndex(5) then prec = tok[5]
    else if tok[1] \== "name" then leave
    else prec = self~binaryPrecedence(tok)
    if prec < minPrec then leave
    if prec = 0 then leave
    op = tok[2]
    pos = pos + 1
    if op = "**" then right = self~parseBinary(prec)
    else right = self~parseBinary(prec + 1)
    if op = "&&" then kind = "logical"
    else if op = "||" then kind = "logical"
    else if op = "??" then kind = "logical"
    else kind = "binary"
    node = self~makeNode(kind, line)
    node["op"] = op
    node["left"] = left
    node["right"] = right
    left = node
  end
  return left

::method parseUnary unguarded
  expose ctxAsync ctxStrict tokens pos
  tok = tokens[pos]
  line = tok[3]
  type = tok[1]
  if ctxAsync then do
    if self~isName("await") then do
      self~next
      node = self~makeNode("await", line)
      node["value"] = self~parseUnary
      return node
    end
  end
  if type == "punct" then if pos(tok[2], "++ -- ! ~") > 0 then do
    op = tok[2]
    if wordpos(op, "++ --") > 0 then do
      self~next
      node = self~makeNode("update", line)
      node["op"] = op
      node["prefix"] = 1
      node["target"] = self~parseUnary
      return node
    end
    if wordpos(op, "+ - ! ~") > 0 then do
      self~next
      node = self~makeNode("unary", line)
      node["op"] = op
      node["arg"] = self~parseUnary
      return node
    end
  end
  if type == "name" then do
    kw = tok[2]
    if wordpos(kw, "typeof void delete") > 0 then do
      self~next
      node = self~makeNode("unary", line)
      node["op"] = kw
      node["arg"] = self~parseUnary
      if kw = "delete" then do
        if ctxStrict then do
          if node["arg"]["kind"] = "ident" then do
            self~error("delete of an unqualified identifier in strict mode")
          end
        end
      end
      return node
    end
    if kw = "new" then return self~parseNew
  end
  return self~parsePostfix

::method parseNew unguarded
  line = self~peek[3]
  self~next
  if self~isPunct(".") then do
    self~next
    if \self~isName("target") then self~error("expected 'target' after new.")
    self~next
    return self~parseCallChain(self~makeNode("newTarget", line))
  end
  callee = self~parseMemberOnly
  args = .array~new
  if self~isPunct("(") then args = self~parseArgs
  node = self~makeNode("newExpr", line)
  node["callee"] = callee
  node["args"] = args
  return self~parseCallChain(node)

/* Primary plus member accesses, but no calls (for new callee). */
/* tag`a${b}c` calls tag(texts, b); texts.raw has them as they are written */
::method taggedTemplate unguarded
  use strict arg tag, line
  template = self~parsePrimary
  texts = self~makeNode("templateTexts", line)
  cooked = .array~of("")
  raw = .array~of("")
  args = .array~of(texts)
  do part over template["parts"]
    if part["kind"] == "str" then do
      cooked[cooked~items] = part["value"]
      raw[raw~items] = part["raw"]
    end
    else do
      args~append(part["expr"])
      cooked~append("")
      raw~append("")
    end
  end
  texts["cooked"] = cooked
  texts["raw"] = raw
  node = self~makeNode("call", line)
  node["callee"] = tag
  node["args"] = args
  node["optional"] = 0
  return node

::method parseMemberOnly unguarded
  expose tokens pos
  expr = self~parsePrimary
  do forever
    tok = tokens[pos]
    if tok[1] == "template" then do
      expr = self~taggedTemplate(expr, tok[3])
      iterate
    end
    if tok[1] \== "punct" then leave
    if pos(tok[2], "?.[(") = 0 then leave
    line = tok[3]
    if self~matchPunct(".") then do
      node = self~makeNode("member", line)
      node["object"] = expr
      /* a.#b is marked, so that a["#b"] stays an ordinary property */
      if self~matchPunct("#") then node["property"] = "00"x"#"self~expectName
      else node["property"] = self~expectName
      node["computed"] = 0
      node["optional"] = 0
      expr = node
      iterate
    end
    if self~matchPunct("[") then do
      node = self~makeNode("member", line)
      node["object"] = expr
      node["property"] = self~parseExpression
      node["computed"] = 1
      node["optional"] = 0
      self~expectPunct("]")
      expr = node
      iterate
    end
    leave
  end
  return expr

::method parsePostfix unguarded
  expose tokens pos
  line = tokens[pos][3]
  expr = self~parseCallChain(self~parsePrimary)
  tok = tokens[pos]
  op = tok[2]
  if op == "++" | op == "--" then if tok[1] == "punct" then do
    /* [no LineTerminator here] before postfix ++/-- */
    if self~peek[4] then return expr
    if wordpos(op, "++ --") > 0 then do
      self~next
      node = self~makeNode("update", line)
      node["op"] = op
      node["prefix"] = 0
      node["target"] = expr
      return node
    end
  end
  return expr

/* f() inside with (o): f may be one of o, and o is then its "this" */
::method isInWith private unguarded
  expose withs
  use strict arg expr
  if withs = 0 then return 0
  return expr["kind"] == "ident"
::method withIn private unguarded
  expose withs
  use strict arg more
  withs = withs + more
::method parseCallChain unguarded
  expose tokens pos
  use strict arg expr
  chain = 0
  do forever
    tok = tokens[pos]
    if tok[1] == "template" then do
      expr = self~taggedTemplate(expr, tok[3])
      iterate
    end
    if tok[1] \== "punct" then leave
    if pos(tok[2], "?.[(") = 0 then leave
    line = tok[3]
    if self~matchPunct(".") then do
      node = self~makeNode("member", line)
      node["object"] = expr
      if self~matchPunct("#") then node["property"] = "00"x"#"self~expectName
      else node["property"] = self~expectName
      node["computed"] = 0
      node["optional"] = self~linkChain(expr, chain, 0)
      expr = node
      iterate
    end
    if self~matchPunct("?.") then do
      if self~isPunct("(") then do
        node = self~makeNode("call", line)
        node["callee"] = expr
        node["args"] = self~parseArgs
        node["optional"] = self~linkChain(expr, chain, 1) + 4 * self~isInWith(expr)
        chain = 1
        expr = node
        iterate
      end
      if self~matchPunct("[") then do
        node = self~makeNode("member", line)
        node["object"] = expr
        node["property"] = self~parseExpression
        node["computed"] = 1
        node["optional"] = self~linkChain(expr, chain, 1)
        chain = 1
        self~expectPunct("]")
        expr = node
        iterate
      end
      node = self~makeNode("member", line)
      node["object"] = expr
      if self~matchPunct("#") then node["property"] = "00"x"#"self~expectName
      else node["property"] = self~expectName
      node["computed"] = 0
      node["optional"] = self~linkChain(expr, chain, 1)
      chain = 1
      expr = node
      iterate
    end
    if self~matchPunct("[") then do
      node = self~makeNode("member", line)
      node["object"] = expr
      node["property"] = self~parseExpression
      node["computed"] = 1
      node["optional"] = self~linkChain(expr, chain, 0)
      self~expectPunct("]")
      expr = node
      iterate
    end
    if self~isPunct("(") then do
      node = self~makeNode("call", line)
      node["callee"] = expr
      node["args"] = self~parseArgs
      node["optional"] = self~linkChain(expr, chain, 0) + 4 * self~isInWith(expr)
      expr = node
      iterate
    end
    leave
  end
  return expr

::method linkChain private unguarded
  use strict arg before, chain, optional
  if \chain then return optional
  before["goesOn"] = 1
  return optional + 2

::method parseArgs unguarded
  self~expectPunct("(")
  args = .array~new
  if \self~isPunct(")") then do
    do forever
      if self~matchPunct("...") then do
        node = self~makeNode("spread", self~peek[3])
        node["arg"] = self~parseAssignment
        args~append(node)
      end
      else args~append(self~parseAssignment)
      if \self~matchPunct(",") then leave
      if self~isPunct(")") then leave
    end
  end
  self~expectPunct(")")
  return args

::method parsePrimary unguarded
  expose ctxStrict ctxAsync ctxGen moduleMode tokens pos
  tok = tokens[pos]
  line = tok[3]
  if tok[1] == "punct" then if tok[2] == "#" then do        /* #name in object */
    self~next
    node = self~makeNode("privateName", line)
    node["name"] = "#"self~expectName
    if tokens[pos][2] \== "in" then self~error("a private name on its own is not an expression")
    return node
  end
  select
    when tok[1] = "num" then do
      if ctxStrict then do
        if tok~hasIndex(14) then self~error("octal literals are not allowed in strict mode")
      end
      self~next
      return self~constant("num", .JSNumber, tok[2], line)
    end
    when tok[1] = "bigint" then do
      self~next
      return self~constant("bigint", .JSBigInt, tok[2], line)
    end
    when tok[1] = "str" then do
      self~next
      return self~constant("str", .JSString, tok[2], line)
    end
    when tok[1] = "regex" then do
      self~next
      node = self~makeNode("regexLit", line)
      node["pattern"] = tok[2]["pattern"]
      node["flags"] = tok[2]["flags"]
      return node
    end
    when tok[1] = "template" then do
      self~next
      node = self~makeNode("template", line)
      parts = .array~new
      do part over tok[2]
        p = .directory~new
        p["kind"] = part["kind"]
        if part["kind"] = "expr" then do
          sub = .JSParser~new(part["value"])
          sub~setContext(ctxAsync, ctxGen, ctxStrict, moduleMode)
          p["expr"] = sub~parseExpressionOnly
        end
        else do
          p["value"] = part["value"]
          p["raw"] = part["raw"]
        end
        parts~append(p)
      end
      node["parts"] = parts
      return node
    end
    when tok[1] = "name" then do
      kw = tok[2]
      if wordpos(kw, "true false null this super function async class import") = 0 then do
        pos = pos + 1
        node = .directory~new
        node["kind"] = "ident"
        node["line"] = line
        node["name"] = kw
        return node
      end
      select
        when kw = "true" then do
          self~next
          return self~constant("true", .JSBoolean~true, , line)
        end
        when kw = "false" then do
          self~next
          return self~constant("false", .JSBoolean~false, , line)
        end
        when kw = "null" then do
          self~next
          return self~constant("null", .JSNull~instance, , line)
        end
        when kw = "this" then do
          self~next
          return self~constant("this", .nil, , line)
        end
        when kw = "super" then do
          self~next
          return self~makeNode("super", line)
        end
        when kw = "function" then do
          self~next
          isGen = self~matchPunct("*")
          name = ""
          if self~peekType = "name" then name = self~next[2]
          return self~parseFunctionRest(line, name, 0, isGen)~~put(name \== "", "self")
        end
        when kw = "async" then do
          nxt = self~peek(1)
          if nxt[2] = "function" then do
            if \nxt[4] then do
              self~next
              self~next
              isGen = self~matchPunct("*")
              name = ""
              if self~peekType = "name" then name = self~next[2]
              return self~parseFunctionRest(line, name, 1, isGen)~~put(name \== "", "self")
            end
          end
          self~next
          return self~constant("ident", .nil, kw, line)
        end
        when kw = "class" then do
          node = self~parseClassDecl
          node["kind"] = "classExpr"
          return node
        end
        when kw = "import" then do
          nxt = self~peek(1)
          if nxt[2] = "(" then do
            self~next
            self~next
            node = self~makeNode("importCall", line)
            node["spec"] = self~parseAssignment
            node["options"] = .nil
            if self~matchPunct(",") then do
              if \self~isPunct(")") then node["options"] = self~parseAssignment
            end
            self~expectPunct(")")
            return node
          end
          if nxt[2] = "." then do
            if \moduleMode then do
              self~error("import.meta may only appear in a module")
            end
            self~next
            self~next
            if \self~isName("meta") then self~error("expected 'meta' after import.")
            self~next
            return self~makeNode("importMeta", line)
          end
          self~error("import declarations may only appear at the top level of a module")
        end
        otherwise do
          self~next
          return self~constant("ident", .nil, kw, line)
        end
      end
    end
    when self~isPunct("(") then do
      self~next
      expr = self~parseExpression
      self~expectPunct(")")
      return expr
    end
    when self~isPunct("[") then return self~parseArrayLiteral
    when self~isPunct("{") then return self~parseObjectLiteral
    otherwise self~error("unexpected token '"tok[2]"'")
  end

::method parseArrayLiteral unguarded
  line = self~peek[3]
  self~expectPunct("[")
  elems = .array~new
  do while \self~isPunct("]")
    if self~matchPunct(",") then do
      elems~append(.nil)
      iterate
    end
    if self~matchPunct("...") then do
      node = self~makeNode("spread", line)
      node["arg"] = self~parseAssignment
      elems~append(node)
    end
    else elems~append(self~parseAssignment)
    if \self~matchPunct(",") then leave
  end
  self~expectPunct("]")
  node = self~makeNode("arrayLit", line)
  node["elems"] = elems
  return node

::method parseObjectLiteral unguarded
  line = self~peek[3]
  self~expectPunct("{")
  props = .array~new
  do while \self~isPunct("}")
    if self~matchPunct("...") then do
      p = .directory~new
      p["kind"] = "spread"
      p["value"] = self~parseAssignment
      props~append(p)
    end
    else do
      p = .directory~new
      p["kind"] = "init"
      p["key"] = .nil
      p["keyExpr"] = .nil
      accessorKind = .nil
      isAsync = 0
      isGen = 0
      if self~isName("async") then do
        nxt = self~peek(1)
        if nxt[2] \= "(" then do
          if nxt[2] \= ":" then do
            if nxt[2] \= "," then do
              if nxt[2] \= "}" then do
                if \nxt[4] then do
                  self~next
                  isAsync = 1
                end
              end
            end
          end
        end
      end
      if self~matchPunct("*") then isGen = 1
      if isAsync = 0 then do
       if isGen = 0 then do
      if self~peekType = "name" then do
        if wordpos(self~peekValue, "get set") > 0 then do
          nxt = self~peek(1)
          if nxt[1] = "name" then accessorKind = self~peekValue
          else if nxt[1] = "str" then accessorKind = self~peekValue
          else if nxt[1] = "num" then accessorKind = self~peekValue
          else if nxt[2] = "[" then accessorKind = self~peekValue
          if accessorKind~identityHash \== .nil~identityHash then self~next
        end
      end
       end
      end
      if self~matchPunct("[") then do
        p["keyExpr"] = self~parseExpression
        self~expectPunct("]")
      end
      else if self~peekType = "str" then p["key"] = self~next[2]
      else if self~peekType = "num" then p["key"] = .JSConvert~formatNumber(self~next[2])
      else p["key"] = self~expectName
      if accessorKind~identityHash \== .nil~identityHash then do
        p["kind"] = accessorKind
        fnName = p["key"]
        if fnName~identityHash == .nil~identityHash then fnName = ""
        p["value"] = self~parseFunctionRest(line, accessorKind" "fnName, 0, 0)
        p["value"]["member"] = 1
      end
      else if self~matchPunct(":") then do
        p["value"] = self~parseAssignment
        self~giveName(p["value"], p["key"])
      end
      else if self~isPunct("(") then do
        /* shorthand method, possibly computed */
        p["kind"] = "method"
        fnName = p["key"]
        if fnName~identityHash == .nil~identityHash then fnName = ""
        p["value"] = self~parseFunctionRest(line, fnName, isAsync, isGen)
        p["value"]["member"] = 1
      end
      else do
        /* shorthand {x} */
        if p["key"]~identityHash == .nil~identityHash then self~error("invalid shorthand property")
        p["value"] = self~constant("ident", .nil, p["key"], line)
      end
      props~append(p)
    end
    if \self~matchPunct(",") then leave
  end
  self~expectPunct("}")
  node = self~makeNode("objectLit", line)
  node["props"] = props
  return node

::requires "JSLexer.cls"
::requires "JSValues.cls"
