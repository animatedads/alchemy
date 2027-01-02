/* Rexxmas - JavaScript evaluator, entirely in ooRexx.
   Architecture/invitation: Tom Dyer. Code: Muse (Meta Muse).

   Binary operations are dispatched as operator messages on the
   left operand object (left + right is left~"+"(right) in ooRexx), so JS coercion semantics live in the value classes, not in a
   switch here. &&, || and ?? are evaluated here because they
   short-circuit and return an operand, not a coerced result.

   JS throw is carried by ooRexx raise syntax 93.900 with the thrown
   JS value as ADDITIONAL. break/continue/return are completion
   directories returned by statement execution. */

::class JSInterpreter public
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::attribute round7Installed unguarded
::method init unguarded
  expose globalEnv globalObject protos outputSink hostWrappers microtasks timers nextTimerId virtualNow loopMode liveContinuations allPromises privateCounter scriptEnv moduleRegistry moduleCache moduleResolver scriptUrl moduleCounter securityManager
  self~round7Installed = 0
  self~makePlainNormal
  microtasks = .array~new
  timers = .array~new
  nextTimerId = 0
  virtualNow = 0
  loopMode = "virtual"
  liveContinuations = .array~new
  allPromises = .array~new
  privateCounter = 0
  hostWrappers = .table~new
  protos = .directory~new
  objectProto = .JSObject~new(.JSNull~instance, "Object")
  protos["Object"] = objectProto
  protos["Function"] = .JSObject~new(objectProto, "Function")
  do kind over .array~of("AsyncFunction", "GeneratorFunction", "AsyncGeneratorFunction")
    protos[kind] = .JSObject~new(protos["Function"], kind)
  end
  protos["Array"] = .JSObject~new(objectProto, "Array")
  protos["String"] = .JSObject~new(objectProto, "String")
  protos["Number"] = .JSObject~new(objectProto, "Number")
  protos["Boolean"] = .JSObject~new(objectProto, "Boolean")
  protos["Error"] = .JSObject~new(objectProto, "Error")
  protos["TypeError"] = .JSObject~new(protos["Error"], "Error")
  protos["ReferenceError"] = .JSObject~new(protos["Error"], "Error")
  protos["SyntaxError"] = .JSObject~new(protos["Error"], "Error")
  protos["RangeError"] = .JSObject~new(protos["Error"], "Error")
  protos["EvalError"] = .JSObject~new(protos["Error"], "Error")
  protos["URIError"] = .JSObject~new(protos["Error"], "Error")
  protos["SuppressedError"] = .JSObject~new(protos["Error"], "Error")
  protos["AggregateError"] = .JSObject~new(protos["Error"], "Error")
  protos["RegExp"] = .JSObject~new(objectProto, "RegExp")
  protos["Symbol"] = .JSObject~new(objectProto, "Symbol")
  protos["Promise"] = .JSObject~new(objectProto, "Promise")
  protos["Map"] = .JSObject~new(objectProto, "Map")
  protos["Set"] = .JSObject~new(objectProto, "Set")
  protos["WeakMap"] = .JSObject~new(objectProto, "WeakMap")
  protos["WeakSet"] = .JSObject~new(objectProto, "WeakSet")
  protos["Date"] = .JSObject~new(objectProto, "Date")
  protos["Generator"] = .JSObject~new(objectProto, "Generator")
  protos["AsyncGenerator"] = .JSObject~new(objectProto, "AsyncGenerator")
  moduleRegistry = .table~new
  moduleCache = .table~new
  moduleResolver = .nil
  moduleCounter = 0
  scriptUrl = ""
  securityManager = .nil
  globalObject = .JSGlobalObject~new(objectProto, "global")
  globalEnv = .JSEnv~new
  globalObject~setNames(globalEnv)
  globalEnv~setThis(globalObject)
  scriptEnv = .JSEnv~new(globalEnv, globalEnv)
  scriptEnv~setThis(globalObject)
  outputSink = .nil
  .JSMethodDispatch~setInterpreter(self)
  .JSBuiltins~install(self)
  self~installAsyncGeneratorProto

::method globalEnv unguarded
  expose globalEnv
  return globalEnv

::method globalObject unguarded
  expose globalObject
  return globalObject

/* Security manager (Tom Dyer's design): policy object examined
   on every invocation flow -- callMethod, callFunction (captured
   references included) and, via JSMethodDispatch, UNKNOWN.
   .nil (default) = no examination. See JSSecurityManager. */
::method setSecurityManager unguarded
  expose securityManager
  use arg manager = .nil
  securityManager = manager
  return self

::method securityManager unguarded
  expose securityManager
  return securityManager

/* Examine an invocation; raises a JS TypeError on deny, returns
   the decision directory (action allow/stub) otherwise, or .nil
   when no manager is installed. */
::method securityExamine unguarded
  expose securityManager
  use arg func, thisVal, via, record = .nil
  if securityManager~identityHash == .nil~identityHash then return .nil
  decision = securityManager~examine(func, thisVal, via, record)
  if decision["action"] = "deny" then do
    self~throwTypeError("SecurityManager denied "decision["name"]": "decision["reason"])
  end
  return decision

::method securityLoopTick unguarded
  expose securityManager
  use strict arg kind
  if securityManager~identityHash == .nil~identityHash then return self
  decision = securityManager~loopTick(kind)
  if decision["action"] = "deny" then do
    self~throwRangeError("SecurityManager: "decision["reason"])
  end
  return self

::method proto unguarded
  expose protos
  use strict arg name
  return protos[name]

::method addProto unguarded
  expose protos
  use strict arg name, protoObj
  protos[name] = protoObj
  return protoObj

::method nextPrivateId unguarded
  expose privateCounter
  privateCounter = privateCounter + 1
  return "priv"privateCounter

::method setOutput unguarded
  expose outputSink
  use strict arg sink
  outputSink = sink
  return self

::method printLine unguarded
  expose outputSink
  use strict arg text
  if outputSink~identityHash == .nil~identityHash then say text
  else outputSink~append(text)
  return self

/* AsyncGenerator prototype: next/throw/return return Promises;
   the native ids are handled in callNative below (not JSBuiltins),
   like the module.* natives. */
::method installAsyncGeneratorProto unguarded
  expose protos
  proto = protos["AsyncGenerator"]
  do nm over .array~of("next", "throw", "return")
    fn = self~makeNative(nm, "asyncgen."nm, 1)
    dummy = proto~defineData(nm, fn, 1, 0, 1)
  end
  iterFn = self~makeNative("[Symbol.asyncIterator]", "asyncgen.iterator")
  dummy = proto~defineData(.JSSymbol~wellKnown("asyncIterator"), iterFn, 1, 0, 1)
  dummy = proto~defineData(.JSSymbol~wellKnown("toStringTag"), .JSString~new("AsyncGenerator"), 0, 0, 1)
  return self

/* ---- module system API (parent exposes these on the facade) ---- */

/* Register an in-memory module: import "spec" (from anywhere)
   resolves to this source, checked before the resolver and the
   filesystem. The spec itself is the module url/cache key, so a
   module already evaluated under that spec is not re-evaluated. */
::method defineModule unguarded
  expose moduleRegistry
  use strict arg spec, source
  moduleRegistry[spec] = source
  return self

/* Host resolver seam: hostObj is a plain ooRexx object with a
   method resolve(spec, referrer) returning a directory
   {source, url} (url optional, defaults to spec) or .nil to
   fall through to the filesystem default. Pass .nil to clear. */
::attribute lastMatch unguarded          /* text and match that a regular expression found last: RegExp.$1 and the like */
::attribute pageAddress unguarded        /* what an address of a Request is relative to, or not set */
::method setModuleResolver unguarded
  expose moduleResolver
  use strict arg hostObj
  moduleResolver = hostObj
  return self

::method moduleResolver unguarded
  expose moduleResolver
  return moduleResolver

/* Base url/path for dynamic import() from script code. */
::method setScriptUrl unguarded
  expose scriptUrl
  use strict arg url
  scriptUrl = url
  return self

::method declareGlobal unguarded
  expose globalEnv globalObject
  use strict arg name, value, enumerable = 0
  globalEnv~declare(name, value, "globalObject")
  if enumerable then globalObject~jsSet(name, value)
  else globalObject~defineHidden(name, value)
  return value

/* A var/function declaration at top level creates a
   non-configurable property of the global object. */
::method declareGlobalVar unguarded
  expose globalEnv globalObject
  use strict arg name, value, kind = "var"
  globalEnv~declare(name, value, kind)
  globalObject~jsSet(name, value)
  globalObject~markNonConfigurable(name)
  return value

/* Host seam: register a plain ooRexx object (wrapped in
   JSHostObject) or a JSObject into the JS global scope. This is
   where a future DOM will be passed in. */
/* Boundary helper: convert a plain ooRexx value to a JS value so
   operator messages get JS semantics. See README asymmetry note. */
::method value unguarded
  use strict arg o
  return .JSConvert~ensureValue(o)

/* Wrap a host ooRexx object, identity-cached: the same host
   object always yields the same wrapper, so it is === in JS
   however it arrives (registered, returned from a host method,
   read through jsHostGet). Optional protoArg sets the wrapper
   prototype (for host class hierarchies / instanceof). */
::method wrapHost unguarded
  expose protos hostWrappers
  use arg hostObj, protoArg = .nil
  if hostObj~isA(.JSObject) then return hostObj
  /* a host object that keeps its own wrapper has only that one */
  if hostObj~hasMethod("JSWRAPPER") then do
    wrapped = hostObj~jsWrapper
    if protoArg~identityHash \== .nil~identityHash then dummy = wrapped~setProto(protoArg)
    return wrapped
  end
  cacheKey = hostObj~identityHash
  if hostWrappers~hasIndex(cacheKey) then do
    wrapped = hostWrappers[cacheKey]
    if protoArg~identityHash \== .nil~identityHash then dummy = wrapped~setProto(protoArg)
    return wrapped
  end
  if protoArg~identityHash == .nil~identityHash then protoArg = protos["Object"]
  wrapped = .JSHostObject~new(hostObj, protoArg)
  hostWrappers[cacheKey] = wrapped
  return wrapped

::method registerHost unguarded
  use arg name, hostObj, protoArg = .nil
  wrapped = self~wrapHost(hostObj, protoArg)
  self~declareGlobal(name, wrapped, 1)
  return wrapped

/* Invoke a JS function from ooRexx (event dispatch, callbacks).
   func is a JSFunction/Proxy obtained from JS or passed to a
   host method; thisArg may be a JS value, a host object (wrapped
   identity-cached) or .nil for undefined; args is a Rexx array
   of Rexx/JS values, converted. Returns a Rexx-converted value.
   callJSRaw takes JS-value args and returns the JS value. */
::method callJS unguarded
  use arg func, thisArg = .nil, args = .nil
  if thisArg~identityHash == .nil~identityHash then jsThis = .JSUndefined~instance
  else jsThis = .JSConvert~fromRexx(thisArg)
  jsArgs = .array~new
  if args~identityHash \== .nil~identityHash then do
    do a over args
      jsArgs~append(.JSConvert~fromRexx(a))
    end
  end
  return .JSConvert~toRexx(self~callFunction(func, jsThis, jsArgs))

::method callJSRaw unguarded
  use arg func, thisArg, args
  return self~callFunction(func, thisArg, args)

::method makeObject unguarded
  expose protos
  use arg protoArg = .nil
  if protoArg~identityHash == .nil~identityHash then protoArg = protos["Object"]
  return .JSObject~new(protoArg, "Object")

::method makeArray unguarded
  expose protos
  use arg elems = .nil
  arr = .JSArray~new(protos["Array"])
  if elems~identityHash \== .nil~identityHash then do
    do e over elems
      arr~jsPushRaw(e)
    end
  end
  return arr

::method makeNative unguarded
  expose protos
  use strict arg name, nativeId, arity = 0, constructable = 0
  cfg = .directory~new
  cfg["name"] = name
  cfg["native"] = nativeId
  cfg["proto"] = protos["Function"]
  cfg["objectProto"] = protos["Object"]
  cfg["constructable"] = constructable
  params = .array~new
  do i = 1 to arity
    params~append("arg"i)
  end
  cfg["params"] = params
  return .JSFunction~new(cfg)

::method makeError unguarded
  expose protos
  use strict arg typeName, message
  protoArg = protos[typeName]
  if protoArg~identityHash == .nil~identityHash then protoArg = protos["Error"]
  err = .JSObject~new(protoArg, "Error")
  err~defineHidden("message", .JSString~new(message))
  err~defineHidden("name", .JSString~new(typeName))
  err~defineHidden("stack", .JSString~new(typeName": "message))
  return err

/* What is raised is made before the RAISE, in all of these files: ooRexx before r13920 (Autobuild has r13762) forgets the
   error's number when the garbage collector runs while RAISE works out its ADDITIONAL, and ends with 98.941. */
::method throwError unguarded
  use strict arg typeName, message
  raised = .array~of(self~makeError(typeName, message))
  raise syntax 93.900 additional (raised)

::method throwTypeError unguarded
  use strict arg message
  self~throwError("TypeError", message)

::method throwRangeError unguarded
  use strict arg message
  self~throwError("RangeError", message)

::method throwReferenceError unguarded
  use strict arg message
  self~throwError("ReferenceError", message)

/* ---- running programs ---- */

::method run unguarded
  use strict arg source
  out = self~runSafe(source)
  if out["status"] = "ok" then return out["value"]
  if out["status"] = "throw" then do
    raised = .array~of("Uncaught "self~errorToString(out["error"]))
    raise syntax 93.900 additional (raised)
  end
  raised = .array~of(out["error"])
  raise syntax 93.900 additional (raised)

/* AST cache for large repeated sources (the Round 7 / Extra
   bootstraps run at every engine creation). ASTs are treated as
   immutable by the evaluator. */
/* Parsed programs, kept for the next page that has the same script. At most
   8 million characters of source: pages are not trusted to stop by themselves.
   A module that imports or exports is not kept, because linking writes into
   its tree. */
/* Reading a script is not running it: the time it takes is given back to the
   time budget, up to three times the budget. */
::method parsedProgram unguarded
  expose securityManager
  use strict arg source, module = 0
  if securityManager~identityHash == .nil~identityHash then return .JSInterpreter~cachedProgram(source, module)
  numeric digits 17
  began = securityManager~nowSeconds
  program = .JSInterpreter~cachedProgram(source, module)
  securityManager~giveBack(securityManager~nowSeconds - began)
  return program
::method cachedProgram class unguarded
  use strict arg source, module = 0
  /* also a page's small blocks: a site has the same ones on every page */
  if length(source) >= 200 then do
    program = self~keptProgram(module || source)
    if program~identityHash \== .nil~identityHash then return program
  end
  /* a large script: bodies of functions are read when they are called first */
  began = .DateTime~new
  program = .JSParser~new(source, module, length(source) >= 5000)~parseProgram
  .JSInterpreter~readingTook(began)
  if length(source) < 200 then return program
  if module then do stmt over program["body"]
    if stmt["kind"]~isA(.String) then if wordpos(left(stmt["kind"], 6), "import export") > 0 then return program
  end
  self~keepProgram(module || source, program)
  return program
/* a program inside a µMI has no environment to set: this instead */
::method keptMost class unguarded
  expose keptMost
  if arg() = 1 then keptMost = arg(1)
  if \var("keptMost") then keptMost = 8000000
  return keptMost
::method keptProgram class
  expose programCache
  use strict arg key
  if \var("programCache") then return .nil
  return programCache[key]
::method keepProgram class
  expose programCache programCacheSize
  use strict arg key, program
  if \var("programCache") | \var("programCacheSize") then programCacheSize = 8000001
  most = value("REXXMAS_KEPT_PROGRAMS", , "ENVIRONMENT")       /* characters of source; 0 keeps none */
  if \most~datatype("W") then most = .JSInterpreter~keptMost
  if length(key) > most then return
  if programCacheSize + length(key) > most then do
    programCache = .table~new
    programCacheSize = 0
  end
  programCache[key] = program
  programCacheSize = programCacheSize + length(key)

::method runSafe unguarded
  use strict arg source
  return self~runSafeInner(source)

::method runSafeInner unguarded
  expose globalEnv scriptEnv scriptUrl
  use strict arg source
  signal on syntax name caught
  program = self~parsedProgram(source)
  scriptEnv~setThis(self~globalThisValue)
  scriptEnv~setStrict(program["strict"])
  scriptEnv~declare("[[ModuleUrl]]", .JSString~new(scriptUrl))
  self~hoistFunctionScope(program["body"], scriptEnv)
  completion = self~execStatements(program["body"], scriptEnv)
  out = .directory~new
  out["status"] = "ok"
  if completion["value"]~identityHash == .nil~identityHash then out["value"] = .JSUndefined~instance
  else out["value"] = completion["value"]
  self~afterScript
  out["unhandledRejections"] = self~unhandledRejections
  return out
  caught:
  cond = condition('O')
  out = self~caughtDirectory(cond)
  if self~scriptsStopped then self~clearTimers
  signal on syntax name drainCaught
  self~afterScript
  signal off syntax
  out["unhandledRejections"] = self~unhandledRejections
  return out
  drainCaught:
  if self~scriptsStopped then self~clearTimers
  return out

/* After a script of a page only the microtasks run: the next script comes before the
   timers and messages of this one. The host drains them when the page is read.
   Without a host that says so, all that waits runs, as before. */
::method afterScript private unguarded
  expose tasksWait
  if \var("tasksWait") then tasksWait = 0
  if tasksWait then self~runMicrotasks
  else self~drainEventLoop
::method "tasksWait=" unguarded
  expose tasksWait
  use strict arg tasksWait
::method evalExpression unguarded
  expose globalEnv
  use strict arg source
  node = .JSParser~new(source)~parseExpressionOnly
  return self~evalExpr(node, globalEnv)

::method caughtDirectory unguarded
  use strict arg cond
  out = .directory~new
  additional = cond["ADDITIONAL"]
  if additional~identityHash \== .nil~identityHash then do
    if additional~isA(.Array) then do
      if additional~items = 1 then do
        if additional[1]~isA(.JSValue) then do
          out["status"] = "throw"
          out["error"] = additional[1]
          return out
        end
      end
    end
    if cond["CODE"] = "93.900" then do
      out["status"] = "error"
      if additional~isA(.Array) then out["error"] = additional[1]
      else out["error"] = additional
      return out
    end
  end
  out["status"] = "internal"
  out["error"] = "Rexxmas internal error "cond["CODE"]": "cond["MESSAGE"] " at "cond["PROGRAM"]":"cond["POSITION"]
  return out

::method errorToString unguarded
  use strict arg v
  if v~isA(.JSValue) then return .JSConvert~inspect(v)
  return v~string

/* ---- hoisting ---- */

/* new Function("a", "b", "return a + b"): a function of the global scope,
   read like any script and under the same limits. */
::method templateTexts unguarded
  expose textsOf
  use strict arg node
  if \var("textsOf") then textsOf = .identityTable~new
  if textsOf~hasIndex(node) then return textsOf[node]      /* the same array each time */
  cooked = .array~new
  raw = .array~new
  do t over node["cooked"]
    cooked~append(.JSString~new(t))
  end
  do t over node["raw"]
    raw~append(.JSString~new(t))
  end
  out = self~makeArray(cooked)
  out~defineHidden("raw", self~makeArray(raw))
  textsOf[node] = out
  return out
/* eval(text): always in the global scope, as (0, eval)(text) is; it does not
   see the variables of the function that calls it. */
::method evalText unguarded
  expose globalEnv
  use strict arg text
  signal on syntax name notRead
  program = self~parsedProgram(text)
  signal off syntax
  self~hoistFunctionScope(program["body"], globalEnv)
  done = self~execStatements(program["body"], globalEnv)
  if done["value"]~identityHash == .nil~identityHash then return .JSUndefined~instance
  return done["value"]
  notRead:
  parse value condition("O")["ADDITIONAL"][1]~string with . "SyntaxError: " why
  self~throwError("SyntaxError", why)
/* eval(text) by that name: the text sees the names of the place where it stands. Its let, const and
   class stay with it; its var and function go to the function around it, or stay with it in strict code. */
::method evalHere private unguarded
  expose globalEnv securityManager
  use strict arg func, args, env
  if env~identityHash == globalEnv~identityHash then return self~callFunction(func, .JSUndefined~instance, args)
  if securityManager~identityHash \== .nil~identityHash then do
    decision = self~securityExamine(func, .JSUndefined~instance, "callFunction")
    if decision["action"] = "stub" then return securityManager~stubValueOrUndefined
  end
  if args~items = 0 then return .JSUndefined~instance
  if \args[1]~isA(.JSString) then return args[1]
  text = args[1]~string
  strict = env~isStrict
  if strict then text = '"use strict";' || text
  signal on syntax name notRead
  program = self~parsedProgram(text)
  signal off syntax
  body = program["body"]
  if \strict then if body~items > 0 then if body[1]["kind"] == "exprStmt" then if body[1]["expr"]["kind"] == "literal" then ,
    strict = text~strip("L", " " || "090a0d"x)~substr(2, 10) == "use strict"
  if strict then do
    own = .JSEnv~new(env)
    own~setStrict(1)
  end
  else own = .JSEnv~new(env, env~functionEnv)
  self~hoistFunctionScope(body, own)
  if \strict then do stmt over body
    if stmt["kind"] == "funcDecl" then env~functionEnv~declare(stmt["name"], own~getOwn(stmt["name"]), "function")
  end
  done = self~execStatements(body, own)
  if done["value"]~identityHash == .nil~identityHash then return .JSUndefined~instance
  return done["value"]
  notRead:
  parse value condition("O")["ADDITIONAL"][1]~string with . "SyntaxError: " why
  self~throwError("SyntaxError", why)
::method functionFromText unguarded
  expose globalEnv
  use strict arg args, how = "function"
  body = ""
  params = ""
  do i = 1 to args~items
    t = .JSConvert~toStringJS(args[i])~string
    if i = args~items then body = t
    else if params == "" then params = t
    else params = params || "," || t
  end
  signal on syntax name notRead
  program = self~parsedProgram("(" || how "anonymous(" || params || "0a"x || ") {" || "0a"x || body || "0a"x || "})")
  signal off syntax
  if program["body"]~items \= 1 then self~throwError("SyntaxError", "Function: the text is more than one function")
  return self~evalExpr(program["body"][1]["expr"], globalEnv)
  notRead:
  text = condition("O")["ADDITIONAL"][1]~string
  parse var text . "SyntaxError: " why
  if why == "" then why = text
  self~throwError("SyntaxError", why)

::method hoistFunctionScope unguarded
  use strict arg stmts, env, body = .nil
  /* a function's body is walked once, for the list of what it declares */
  if body~identityHash \== .nil~identityHash then if env~functionEnv~identityHash \== self~globalEnv~identityHash then do
    list = body["hoisted"]
    if list~identityHash == .nil~identityHash then do
      note = .JSHoistNote~new(env)
      do stmt over stmts
        self~hoistWalk(stmt, note)
      end
      list = note~list
      body["hoisted"] = list
    end
    do x over list
      if x~isA(.Directory) then env~declare(x["name"], self~makeFunction(x, env), "function")
      else env~declareVar(x)
    end
    return self
  end
  do stmt over stmts
    self~hoistWalk(stmt, env)
  end
  return self

::method hoistWalk unguarded
  use strict arg node, env, nested = 0
  if node~identityHash == .nil~identityHash then return self
  kind = node["kind"]
  select
    when kind == "varDecl" then do
      if node["declKind"] = "var" then do
        do d over node["decls"]
          do nm over self~patternNamesOf(d["pattern"])
            env~declareVar(nm)
            if env~functionEnv~identityHash == self~globalEnv~identityHash then do
              if \self~globalObject~jsHasOwn(nm) then do
                self~declareGlobalVar(nm, .JSUndefined~instance, "var")
              end
            end
          end
        end
      end
    end
    /* in the body of a function nobody asks what a statement's value was */
    when kind == "exprStmt" then if env~isA(.JSHoistNote) then node["quiet"] = 1
    /* a function in a block belongs to the block; loose code also sees its
       name outside, with no value until the declaration has been reached */
    when kind == "funcDecl" & nested then do
      if node["strict"] == 1 then return self
      env~declareVar(node["name"])
      if env~functionEnv~identityHash == self~globalEnv~identityHash then do
        if \self~globalObject~jsHasOwn(node["name"]) then self~declareGlobalVar(node["name"], .JSUndefined~instance, "var")
      end
    end
    when kind == "funcDecl" then do
      if env~isA(.JSHoistNote) then do
        env~addFunction(node)
        return self
      end
      fn = self~makeFunction(node, env)
      if env~functionEnv~identityHash == self~globalEnv~identityHash then do
        self~declareGlobalVar(node["name"], fn, "function")
        env~declare(node["name"], fn, "function")
      end
      else env~declare(node["name"], fn, "function")
    end
    when kind == "exportDecl" then self~hoistWalk(node["decl"], env, nested)
    when kind == "exportDefault" then do
      if node["decl"]~identityHash \== .nil~identityHash then do
        self~hoistWalk(node["decl"], env, nested)
      end
    end
    when kind == "labeled" then self~hoistWalk(node["body"], env, nested)
    when kind == "block" then do
      do stmt over node["body"]
        self~hoistWalk(stmt, env, 1)
      end
    end
    when kind == "if" then do
      self~hoistWalk(node["consequent"], env, 1)
      self~hoistWalk(node["alternate"], env, 1)
    end
    when kind == "while" | kind == "with" then self~hoistWalk(node["body"], env, 1)
    when kind == "doWhile" then self~hoistWalk(node["body"], env, 1)
    when kind == "for" then do
      if node["init"]~identityHash \== .nil~identityHash then do
        if node["init"]["kind"] == "varDecl" then self~hoistWalk(node["init"], env, 1)
      end
      self~hoistWalk(node["body"], env, 1)
    end
    when kind == "forOf" then do
      if node["init"]~identityHash \== .nil~identityHash then do
        if node["init"]["kind"] == "varDecl" then self~hoistWalk(node["init"], env, 1)
      end
      self~hoistWalk(node["body"], env, 1)
    end
    when kind == "forIn" then do
      if node["init"]~identityHash \== .nil~identityHash then do
        if node["init"]["kind"] == "varDecl" then self~hoistWalk(node["init"], env, 1)
      end
      self~hoistWalk(node["body"], env, 1)
    end
    when kind == "try" then do
      self~hoistWalk(node["block"], env, 1)
      self~hoistWalk(node["catchBlock"], env, 1)
      self~hoistWalk(node["finallyBlock"], env, 1)
    end
    when kind == "switch" then do
      do c over node["cases"]
        do stmt over c["body"]
          self~hoistWalk(stmt, env, 1)
        end
      end
    end
    otherwise nop
  end
  return self

::method predeclareBlock unguarded
  use strict arg stmts, env, functions = 1      /* a function's own body has made them already */
  do stmt over stmts
    if stmt["kind"] == "exportDecl" then stmt = stmt["decl"]
    else if stmt["kind"] == "exportDefault" then do
      if stmt["decl"]~identityHash \== .nil~identityHash then stmt = stmt["decl"]
    end
    kind = stmt["kind"]
    if kind == "varDecl" then do
      if stmt["declKind"] \= "var" then do
        do d over stmt["decls"]
          do nm over self~patternNamesOf(d["pattern"])
            if \env~hasOwn(nm) then env~declare(nm, .JSUndefined~instance, stmt["declKind"])
          end
        end
      end
    end
    if kind == "classDecl" then do
      if stmt["name"]~identityHash \== .nil~identityHash then do
        if \env~hasOwn(stmt["name"]) then env~declare(stmt["name"], .JSUndefined~instance, "class")
      end
    end
    if functions then if kind == "funcDecl" then do
      env~declare(stmt["name"], self~makeFunction(stmt, env), "function")
    end
  end
  return self

/* ---- completions ---- */

/* how long the reading of scripts has taken in this process (their running is the rest) */
::method readingTook class unguarded
  expose readMicros
  use strict arg began
  if \var("readMicros") then readMicros = 0
  readMicros = readMicros + (.DateTime~new - began)~totalSeconds * 1000000 % 1
::method readMillis class unguarded
  expose readMicros
  if \var("readMicros") then return 0
  return readMicros % 1000
::method makePlainNormal private unguarded
  expose plainNormal
  plainNormal = .directory~new            /* one for all: nobody changes it */
  plainNormal["type"] = "normal"
  plainNormal["value"] = .nil
  plainNormal["label"] = .nil
::method completion unguarded
  expose plainNormal
  use arg type, value = .nil, label = .nil
  if type == "normal" then if value~identityHash == .nil~identityHash then do
    if \var("plainNormal") then self~makePlainNormal
    return plainNormal
  end
  c = .directory~new
  c["type"] = type
  c["value"] = value
  c["label"] = label
  return c

/* Does a break/continue completion target this loop/switch?
   Unlabelled targets the innermost; labelled targets a loop
   carrying that label. */
::method completionTargets unguarded
  use strict arg comp, labels
  if comp["label"]~identityHash == .nil~identityHash then return 1
  do lab over labels
    if lab == comp["label"] then return 1
  end
  return 0

/* Statement list = disposal scope for using/await using.
   Resources registered by usingDecl in this env list are disposed
   in reverse order on every exit path (normal, return, break,
   continue, throw). Dispose errors chain via SuppressedError. */
::method execStatements unguarded
  use strict arg stmts, env
  prevDisposables = env~getOwn("[[Disposables]]")
  /* the list is made by the first "using" in these statements */
  if prevDisposables~identityHash \== .nil~identityHash then env~removeBinding("[[Disposables]]")
  signal on syntax name stmtThrew
  lastValue = .nil
  comp = .nil
  do stmt over stmts
    c = self~execStmt(stmt, env)
    if c["type"] \= "normal" then do
      comp = c
      leave
    end
    if c["value"]~identityHash \== .nil~identityHash then lastValue = c["value"]
  end
  if comp~identityHash == .nil~identityHash then comp = self~completion("normal", lastValue)
  signal off syntax
  disposables = env~getOwn("[[Disposables]]")
  if disposables~identityHash == .nil~identityHash then do
    if prevDisposables~identityHash \== .nil~identityHash then env~declare("[[Disposables]]", prevDisposables)
    return comp
  end
  disposeError = self~disposeResources(disposables, env, .nil)
  self~restoreDisposables(env, prevDisposables)
  if disposeError~identityHash \== .nil~identityHash then do
    raised = .array~of(disposeError)
    raise syntax 93.900 additional (raised)
  end
  return comp
  stmtThrew:
  disposables = env~getOwn("[[Disposables]]")
  if disposables~identityHash == .nil~identityHash then do
    if prevDisposables~identityHash \== .nil~identityHash then env~declare("[[Disposables]]", prevDisposables)
    raise propagate
  end
  cond = condition('O')
  thrown = self~extractThrown(cond)
  disposeError = self~disposeResources(disposables, env, thrown)
  self~restoreDisposables(env, prevDisposables)
  raised = .array~of(disposeError)
  raise syntax 93.900 additional (raised)

::method restoreDisposables unguarded
  use strict arg env, prev
  if prev~identityHash == .nil~identityHash then env~removeBinding("[[Disposables]]")
  else env~declare("[[Disposables]]", prev)
  return self

/* Dispose in reverse; pending is a thrown value or .nil.
   Returns the value to throw, or .nil for no error. */
::method disposeResources unguarded
  use strict arg disposables, env, pending
  current = pending
  do i = disposables~items to 1 by -1
    out = self~disposeOne(disposables[i], env)
    if out["status"] = "throw" then do
      if current~identityHash == .nil~identityHash then current = out["error"]
      else current = self~makeSuppressedError(out["error"], current)
    end
  end
  return current

::method disposeOne unguarded
  use strict arg entry, env
  signal on syntax name disposeThrew
  result = self~callFunction(entry["method"], entry["value"], .array~new)
  if entry["awaitFlag"] then do
    state = env~get("[[AsyncState]]")
    if state~identityHash \== .nil~identityHash then do
      dummy = self~awaitValue(state, result)
    end
  end
  out = .directory~new
  out["status"] = "ok"
  out["error"] = .nil
  return out
  disposeThrew:
  cond = condition('O')
  out = .directory~new
  out["status"] = "throw"
  out["error"] = self~extractThrown(cond)
  return out

::method makeSuppressedError unguarded
  use strict arg errVal, suppressed
  err = self~makeError("SuppressedError", "An error was suppressed during disposal")
  err~defineHidden("error", errVal)
  err~defineHidden("suppressed", suppressed)
  return err

::method execUsingDecl unguarded
  use strict arg node, env
  if node["awaitFlag"] then do
    state = env~get("[[AsyncState]]")
    if state~identityHash == .nil~identityHash then do
      self~throwError("SyntaxError", "await using is only allowed in async functions and modules")
    end
  end
  do d over node["decls"]
    v = self~evalExpr(d["init"], env)
    env~declare(d["name"], v, "const")
    if v~isA(.JSNull) then iterate
    if v~isA(.JSUndefined) then iterate
    if \v~isObject then do
      self~throwTypeError("using declaration value is not an object")
    end
    method = .nil
    if node["awaitFlag"] then do
      method = self~memberGet(v, .JSSymbol~wellKnown("asyncDispose"))
      if method~isA(.JSUndefined) then method = self~memberGet(v, .JSSymbol~wellKnown("dispose"))
    end
    else method = self~memberGet(v, .JSSymbol~wellKnown("dispose"))
    if \method~isA(.JSFunction) then do
      self~throwTypeError("using declaration value has no Symbol.dispose method")
    end
    entry = .directory~new
    entry["value"] = v
    entry["method"] = method
    entry["awaitFlag"] = node["awaitFlag"]
    disposables = env~getOwn("[[Disposables]]")
    if disposables~identityHash == .nil~identityHash then do
      disposables = .array~new
      env~declare("[[Disposables]]", disposables)
    end
    disposables~append(entry)
  end
  return self~completion("normal")

::method execBlock unguarded
  use strict arg node, env, newScope = 1
  /* what a block declares is in its text: looked for once, kept in the node */
  own = node["declares"]
  if own~identityHash == .nil~identityHash then do
    own = self~declaresNames(node["body"], newScope)
    node["declares"] = own
  end
  if \own then return self~execStatements(node["body"], env)
  if newScope then blockEnv = .JSEnv~new(env, env~functionEnv)
  else blockEnv = env
  self~predeclareBlock(node["body"], blockEnv, newScope)
  return self~execStatements(node["body"], blockEnv)
/* Do these statements declare a name of their own (let, const, class, using,
   a function when it counts)? A kind that is not known here counts as yes. */
::method declaresNames private unguarded
  use strict arg stmts, functions
  do stmt over stmts
    k = stmt["kind"]
    if k == "varDecl" then do
      if stmt["declKind"] \== "var" then return 1
    end
    else if k == "funcDecl" then do
      if functions then return 1
    end
    else if wordpos(k, "exprStmt if for forIn forOf while doWhile return break continue throw try switch block empty") = 0 then return 1
  end
  return 0
/* Is there a function, a class or a word eval anywhere below this node? */
::method hasFunction private unguarded
  use strict arg node
  known = node["hasFunction"]
  if known~identityHash \== .nil~identityHash then return known
  found = self~seekFunction(node)
  node["hasFunction"] = found
  return found
::method seekFunction private unguarded
  use strict arg v
  if v~isA(.Directory) then do
    if v~hasIndex("kind") then do
      k = v["kind"]
      if k~isA(.String) then do
        if wordpos(k, "funcExpr funcDecl classExpr classDecl get set method usingDecl") > 0 then return 1
        if k == "ident" then return v["name"] == "eval"
      end
    end
    if v~hasIndex("arrow") | v~hasIndex("later") then return 1
    do x over v~allItems
      if x~isA(.Directory) | x~isA(.Array) then if self~seekFunction(x) then return 1
    end
    return 0
  end
  do x over v
    if x~isA(.Directory) | x~isA(.Array) then if self~seekFunction(x) then return 1
  end
  return 0

/* ---- statements ---- */

::method execStmt unguarded
  expose plainNormal
  use strict arg node, env
  kind = node["kind"]
  if kind == "exprStmt" then do
    v = self~evalExpr(node["expr"], env)
    if node["quiet"] == 1 then return plainNormal
    return self~completion("normal", v)
  end
  select
    when kind == "empty" then return self~completion("normal")
    when kind == "block" then return self~execBlock(node, env)
    when kind == "with" then do
      v = self~evalExpr(node["object"], env)
      if v~isA(.JSUndefined) | v~isA(.JSNull) then self~throwTypeError("Cannot convert undefined or null to object")
      if \v~isObject then v = .JSBuiltins~wrapPrimitive(self, v)
      return self~execStmt(node["body"], .JSWithEnv~new(env, v))
    end
    when kind == "exprStmt" then do
      v = self~evalExpr(node["expr"], env)
      return self~completion("normal", v)
    end
    when kind == "varDecl" then do
      self~execVarDecl(node, env)
      return self~completion("normal")
    end
    when kind == "usingDecl" then return self~execUsingDecl(node, env)
    when kind == "funcDecl" then do
      /* made when its scope was entered: making it again here would put a
         second function under a name whose first one is already in use */
      outer = env~functionEnv
      if outer~identityHash == env~identityHash then return self~completion("normal")
      name = node["name"]
      if env~hasOwn(name) then fn = env~getOwn(name)
      else do
        fn = self~makeFunction(node, env)
        env~declare(name, fn, "function")
      end
      if node["strict"] == 1 then return self~completion("normal")
      if outer~identityHash == self~globalEnv~identityHash then self~declareGlobalVar(name, fn, "function")
      outer~declare(name, fn, "function")
      return self~completion("normal")
    end
    when kind == "classDecl" then do
      ctor = self~evalClass(node, env)
      if node["name"]~identityHash \== .nil~identityHash then env~declare(node["name"], ctor, "class")
      return self~completion("normal")
    end
    when kind == "labeled" then return self~execLabeled(node, env)
    when kind == "if" then do
      if .JSConvert~truthy(self~evalExpr(node["test"], env)) then do
        return self~execStmt(node["consequent"], env)
      end
      if node["alternate"]~identityHash \== .nil~identityHash then return self~execStmt(node["alternate"], env)
      return self~completion("normal")
    end
    when kind == "while" then return self~execWhile(node, env)
    when kind == "doWhile" then return self~execDoWhile(node, env)
    when kind == "for" then return self~execFor(node, env)
    when kind == "forOf" then return self~execForOf(node, env)
    when kind == "forIn" then return self~execForIn(node, env)
    when kind == "return" then do
      if node["value"]~identityHash == .nil~identityHash then return self~completion("return", .JSUndefined~instance)
      return self~completion("return", self~evalExpr(node["value"], env))
    end
    when kind == "break" then return self~completion("break", .nil, node["label"])
    when kind == "continue" then return self~completion("continue", .nil, node["label"])
    when kind == "throw" then do
      raise syntax 93.900 additional (.array~of(self~evalExpr(node["value"], env)))
    end
    when kind == "try" then return self~execTry(node, env)
    when kind == "switch" then return self~execSwitch(node, env)
    when kind == "importDecl" then return self~completion("normal")
    when kind == "exportList" then return self~completion("normal")
    when kind == "exportAll" then return self~completion("normal")
    when kind == "exportDecl" then return self~execStmt(node["decl"], env)
    when kind == "exportDefault" then do
      if node["decl"]~identityHash \== .nil~identityHash then do
        return self~execStmt(node["decl"], env)
      end
      v = self~evalExpr(node["expr"], env)
      env~declare("*default*", v, "const")
      return self~completion("normal")
    end
    otherwise do
      raise syntax 93.900 additional ("Rexxmas: unknown statement kind "kind)
    end
  end

::method execLabeled unguarded
  use strict arg node, env
  labels = .array~of(node["label"])
  body = node["body"]
  do while body["kind"] = "labeled"
    labels~append(body["label"])
    body = body["body"]
  end
  kind = body["kind"]
  if kind == "while" then return self~execWhile(body, env, labels)
  if kind == "doWhile" then return self~execDoWhile(body, env, labels)
  if kind == "for" then return self~execFor(body, env, labels)
  if kind == "forOf" then return self~execForOf(body, env, labels)
  if kind == "forIn" then return self~execForIn(body, env, labels)
  if kind == "switch" then return self~execSwitch(body, env, labels)
  c = self~execStmt(body, env)
  if c["type"] = "break" then do
    if self~completionTargets(c, labels) then return self~completion("normal", c["value"])
  end
  return c

::method patternNamesOf unguarded
  use strict arg pat
  out = .array~new
  if pat~identityHash == .nil~identityHash then return out
  if pat["kind"] == "patternIdent" then do
    out~append(pat["name"])
    return out
  end
  if pat["kind"] == "patternArray" then do
    do e over pat["elems"]
      if e~identityHash \== .nil~identityHash then do
        do nm over self~patternNamesOf(e["target"])
          out~append(nm)
        end
      end
    end
    return out
  end
  if pat["kind"] == "patternObject" then do
    do pr over pat["props"]
      do nm over self~patternNamesOf(pr["target"])
        out~append(nm)
      end
    end
    return out
  end
  return out

/* Bind a destructuring pattern. mode "declare": declare in env
   with kind; mode "assign": assign to existing bindings/members.
   Defaults are evaluated in env when the value is undefined. */
::method bindPattern unguarded
  use strict arg pat, value, env, mode, kind
  select
    when pat["kind"] == "patternIdent" then do
      if mode = "declare" then env~declare(pat["name"], value, kind)
      else self~assignName(env, pat["name"], value)
      return value
    end
    when pat["kind"] == "patternMember" then do
      memberNode = pat["member"]
      obj = self~evalExpr(memberNode["object"], env)
      key = self~memberKey(memberNode, env)
      return self~memberSet(obj, key, value, env~isStrict)
    end
    when pat["kind"] == "patternArray" then do
      items = self~patternItems(value, pat["elems"])
      idx = 0
      do e over pat["elems"]
        idx = idx + 1
        if e~identityHash == .nil~identityHash then iterate
        if e["rest"] then do
          restElems = .array~new
          do j = idx to items~items
            restElems~append(items[j])
          end
          self~bindPattern(e["target"], self~makeArray(restElems), env, mode, kind)
          leave
        end
        if idx <= items~items then itemVal = items[idx]
        else itemVal = .JSUndefined~instance
        if itemVal~isA(.JSUndefined) then do
          if e["default"]~identityHash \== .nil~identityHash then do
            itemVal = self~evalExpr(e["default"], env)
          end
        end
        self~bindPattern(e["target"], itemVal, env, mode, kind)
      end
      return value
    end
    when pat["kind"] == "patternObject" then do
      if value~isA(.JSNull) then self~throwTypeError("Cannot destructure null")
      if value~isA(.JSUndefined) then self~throwTypeError("Cannot destructure undefined")
      picked = .table~new
      do pr over pat["props"]
        if pr["rest"] then do
          restObj = self~makeObject
          if value~isObject then do
            do k over value~jsKeys
              if \picked~hasIndex(k) then restObj~jsSet(k, value~jsGet(k))
            end
            do k over value~jsSymbolKeys(1)
              skey = .JSConvert~storageKey(k)
              if \picked~hasIndex(skey) then restObj~jsSet(k, value~jsGet(k))
            end
          end
          else if value~isA(.JSString) then do
            do i = 0 to length(value~value) - 1
              if \picked~hasIndex(i) then restObj~jsSet(i, .JSString~new(substr(value~value, i + 1, 1)))
            end
          end
          self~bindPattern(pr["target"], restObj, env, mode, kind)
          iterate
        end
        if pr["keyExpr"]~identityHash \== .nil~identityHash then do
          key = self~propertyKey(self~evalExpr(pr["keyExpr"], env))
        end
        else key = pr["key"]
        picked[.JSConvert~storageKey(key)] = 1
        propVal = self~memberGet(value, key)
        if propVal~isA(.JSUndefined) then do
          if pr["default"]~identityHash \== .nil~identityHash then do
            propVal = self~evalExpr(pr["default"], env)
          end
        end
        self~bindPattern(pr["target"], propVal, env, mode, kind)
      end
      return value
    end
    otherwise self~throwTypeError("invalid destructuring pattern")
  end

::method execVarDecl unguarded
  expose globalEnv globalObject
  use strict arg node, env
  do d over node["decls"]
    if node["declKind"] = "var" then do
      targetEnv = env~functionEnv
      if d["init"]~identityHash \== .nil~identityHash then do
        v = self~evalExpr(d["init"], env)
        if targetEnv~identityHash == globalEnv~identityHash then do
          if d["pattern"]["kind"] == "patternIdent" then do
            self~declareGlobalVar(d["pattern"]["name"], v, "var")
          end
          else do
            self~bindPattern(d["pattern"], v, targetEnv, "declare", "var")
            do nm over self~patternNamesOf(d["pattern"])
              self~declareGlobalVar(nm, targetEnv~getOwn(nm), "var")
            end
          end
        end
        else self~bindPattern(d["pattern"], v, targetEnv, "declare", "var")
      end
      else do
        do nm over self~patternNamesOf(d["pattern"])
          if targetEnv~identityHash == globalEnv~identityHash then do
            if \globalObject~jsHasOwn(nm) then do
              self~declareGlobalVar(nm, .JSUndefined~instance, "var")
            end
          end
          else if \targetEnv~hasOwn(nm) then do
            targetEnv~declare(nm, .JSUndefined~instance, "var")
          end
        end
      end
    end
    else do
      if d["init"]~identityHash \== .nil~identityHash then v = self~evalExpr(d["init"], env)
      else v = .JSUndefined~instance
      self~bindPattern(d["pattern"], v, env, "declare", node["declKind"])
    end
  end
  return self

::method execWhile unguarded
  use arg node, env, labels = .nil
  if labels~identityHash == .nil~identityHash then labels = .array~new
  lastValue = .nil
  do forever
    self~securityLoopTick("while")
    if \.JSConvert~truthy(self~evalExpr(node["test"], env)) then leave
    c = self~execStmt(node["body"], env)
    if c["type"] = "break" then do
      if self~completionTargets(c, labels) then leave
      return c
    end
    if c["type"] = "continue" then do
      if \self~completionTargets(c, labels) then return c
    end
    if c["type"] = "return" then return c
    if c["value"]~identityHash \== .nil~identityHash then lastValue = c["value"]
  end
  return self~completion("normal", lastValue)

::method execDoWhile unguarded
  use arg node, env, labels = .nil
  if labels~identityHash == .nil~identityHash then labels = .array~new
  lastValue = .nil
  do forever
    self~securityLoopTick("doWhile")
    c = self~execStmt(node["body"], env)
    if c["type"] = "break" then do
      if self~completionTargets(c, labels) then leave
      return c
    end
    if c["type"] = "continue" then do
      if \self~completionTargets(c, labels) then return c
    end
    if c["type"] = "return" then return c
    if c["value"]~identityHash \== .nil~identityHash then lastValue = c["value"]
    if \.JSConvert~truthy(self~evalExpr(node["test"], env)) then leave
  end
  return self~completion("normal", lastValue)

::method execFor unguarded
  use arg node, env, labels = .nil
  if labels~identityHash == .nil~identityHash then labels = .array~new
  loopEnv = env
  perIteration = 0
  loopNames = .array~new
  if node["init"]~identityHash \== .nil~identityHash then do
    if node["init"]["kind"] == "varDecl" then do
      if node["init"]["declKind"] \== "var" then do
        loopEnv = .JSEnv~new(env, env~functionEnv)
        /* a turn needs names of its own only for a function that keeps them */
        perIteration = self~hasFunction(node)
        do d over node["init"]["decls"]
          do nm over self~patternNamesOf(d["pattern"])
            loopNames~append(nm)
          end
        end
      end
      self~execVarDecl(node["init"], loopEnv)
    end
    else self~evalExpr(node["init"], env)
  end
  lastValue = .nil
  iterEnv = loopEnv
  do forever
    self~securityLoopTick("for")
    if node["test"]~identityHash \== .nil~identityHash then do
      if \.JSConvert~truthy(self~evalExpr(node["test"], iterEnv)) then leave
    end
    c = self~execStmt(node["body"], iterEnv)
    if c["type"] = "break" then do
      if self~completionTargets(c, labels) then leave
      return c
    end
    if c["type"] = "continue" then do
      if \self~completionTargets(c, labels) then return c
    end
    if c["type"] = "return" then return c
    if c["value"]~identityHash \== .nil~identityHash then lastValue = c["value"]
    if perIteration then do
      nextEnv = .JSEnv~new(env, env~functionEnv)
      do name over loopNames
        nextEnv~declare(name, iterEnv~getOwn(name), node["init"]["declKind"])
      end
      iterEnv = nextEnv
    end
    if node["update"]~identityHash \== .nil~identityHash then self~evalExpr(node["update"], iterEnv)
  end
  return self~completion("normal", lastValue)

::method loopTargetPattern unguarded
  use strict arg node
  init = node["init"]
  if init~identityHash == .nil~identityHash then return .nil
  if init["kind"] == "varDecl" then return init["decls"][1]["pattern"]
  if init["kind"] == "ident" then do
    pat = .directory~new
    pat["kind"] = "patternIdent"
    pat["name"] = init["name"]
    return pat
  end
  if left(init["kind"], 7) = "pattern" then return init
  if init["kind"] == "member" then do
    pat = .directory~new
    pat["kind"] = "patternMember"
    pat["member"] = init
    return pat
  end
  return .nil

::method execForOf unguarded
  use arg node, env, labels = .nil
  if labels~identityHash == .nil~identityHash then labels = .array~new
  if node["await"]~identityHash \== .nil~identityHash then do
    if node["await"] then return self~execForAwait(node, env, labels)
  end
  right = self~evalExpr(node["right"], env)
  /* an iterator is asked for one value at a time, so it may be endless. A Map, a
     Set and an array are walked as they stand: what the body adds is visited */
  live = self~liveCollection(right)
  if live then iterator = self~getIterator(right)
  else do
    if self~hasIterator(right) then return self~execForOfSteps(node, env, labels, right)
    plain = right~isA(.JSArray)
    if \plain then items = self~iterableItems(right)
  end
  pat = self~loopTargetPattern(node)
  lastValue = .nil
  do n = 1 by 1
    if live then do
      item = .JSCollections~liveNext(self, iterator)
      if item~identityHash == .nil~identityHash then leave
    end
    else do
      if plain then items = right~getElems
      if n > items~items then leave
      item = items[n]
      if item~isA(.JSHole) then item = .JSUndefined~instance
    end
    self~securityLoopTick("forOf")
    if node["declKind"] = "var" then do
      iterEnv = env
      self~bindPattern(pat, item, env~functionEnv, "declare", "var")
    end
    else if node["declKind"]~identityHash == .nil~identityHash then do
      iterEnv = env
      self~bindPattern(pat, item, env, "assign", "")
    end
    else do
      iterEnv = .JSEnv~new(env, env~functionEnv)
      self~bindPattern(pat, item, iterEnv, "declare", node["declKind"])
    end
    c = self~execStmt(node["body"], iterEnv)
    if c["type"] = "break" then do
      if self~completionTargets(c, labels) then leave
      return c
    end
    if c["type"] = "continue" then do
      if \self~completionTargets(c, labels) then return c
    end
    if c["type"] = "return" then return c
    if c["value"]~identityHash \== .nil~identityHash then lastValue = c["value"]
  end
  return self~completion("normal", lastValue)

::method hasIterator private unguarded
  /* does this value bring an iterator of its own? A plain array has the known one */
  use strict arg v
  if \v~isObject then return 0
  if v~isA(.JSArray) then if \v~jsHasOwn(.JSSymbol~wellKnown("iterator")) then return 0
  return self~memberGet(v, .JSSymbol~wellKnown("iterator"))~isA(.JSFunction)

/* for (x of iterator): one step, the body, the next step. A loop that is left
   before the end (break, return, a throw) closes the iterator with its return() */
::method execForOfSteps private unguarded
  use strict arg node, env, labels, right
  iterator = self~getIterator(right)
  nextFn = self~memberGet(iterator, "next")
  pat = self~loopTargetPattern(node)
  lastValue = .nil
  inBody = 0
  signal on syntax name threw
  do forever
    step = self~oneStep(iterator, nextFn)
    if step~identityHash == .nil~identityHash then leave
    item = step[1]
    inBody = 1
    self~securityLoopTick("forOf")
    iterEnv = env
    if node["declKind"]~identityHash == .nil~identityHash then self~bindPattern(pat, item, env, "assign", "")
    else if node["declKind"] = "var" then self~bindPattern(pat, item, env~functionEnv, "declare", "var")
    else do
      iterEnv = .JSEnv~new(env, env~functionEnv)
      self~bindPattern(pat, item, iterEnv, "declare", node["declKind"])
    end
    c = self~execStmt(node["body"], iterEnv)
    inBody = 0
    if c["type"] = "break" then do
      self~closeIterator(iterator)
      if self~completionTargets(c, labels) then leave
      return c
    end
    if c["type"] = "return" then do
      self~closeIterator(iterator)
      return c
    end
    if c["type"] = "continue" then if \self~completionTargets(c, labels) then do
      self~closeIterator(iterator)
      return c
    end
    if c["value"]~identityHash \== .nil~identityHash then lastValue = c["value"]
  end
  return self~completion("normal", lastValue)
  threw:
  if inBody then self~closeAfterThrow(iterator, condition("O"))
  raise propagate

/* the next value in an array of one, .nil at the end */
::method oneStep private unguarded
  use strict arg iterator, nextFn
  if \nextFn~isA(.JSFunction) then self~throwTypeError("iterator.next is not a function")
  step = self~callFunction(nextFn, iterator, .array~new)
  if \step~isObject then self~throwTypeError("iterator result is not an object")
  if .JSConvert~truthy(self~memberGet(step, "done")) then return .nil
  return .array~of(self~memberGet(step, "value"))

::method closeIterator private unguarded
  use strict arg iterator
  returnFn = self~memberGet(iterator, "return")
  if returnFn~isA(.JSUndefined) | returnFn~isA(.JSNull) then return
  if \returnFn~isA(.JSFunction) then self~throwTypeError("iterator.return is not a function")
  if \self~callFunction(returnFn, iterator, .array~new)~isObject then self~throwTypeError("iterator return result is not an object")

/* the loop's own error goes on; what return() throws is dropped. Nothing of the
   page runs when its scripts were stopped or its engine is being closed */
::method closeAfterThrow private unguarded
  use strict arg iterator, cond
  if self~scriptsStopped then return
  thrown = cond["ADDITIONAL"]
  if \thrown~isA(.Array) then return
  if thrown~items \= 1 then return
  if thrown[1]~isA(.JSAbortSignal) then return
  signal on syntax name dropped
  self~closeIterator(iterator)
  dropped:
  return

/* what an array pattern needs of a value: all of it only for ...rest */
::method patternItems private unguarded
  use strict arg value, elems
  if \self~hasIterator(value) then return self~iterableItems(value)
  if elems~items > 0 then if elems[elems~last]~isA(.Directory) then if elems[elems~last]["rest"] then return self~iterableItems(value)
  iterator = self~getIterator(value)
  nextFn = self~memberGet(iterator, "next")
  out = .array~new
  do elems~items
    step = self~oneStep(iterator, nextFn)
    if step~identityHash == .nil~identityHash then return out
    out~append(step[1])
  end
  self~closeIterator(iterator)
  return out

/* GetAsyncIterator: Symbol.asyncIterator if present, else the
   sync iterator wrapped (its values are awaited by the caller).
   Returns a directory {iterator, async}. */
::method getAsyncIteratorRecord unguarded
  use strict arg v
  if v~isObject then do
    asyncFn = self~memberGet(v, .JSSymbol~wellKnown("asyncIterator"))
    if asyncFn~isA(.JSFunction) then do
      iterator = self~callFunction(asyncFn, v, .array~new)
      if \iterator~isObject then do
        self~throwTypeError("Symbol.asyncIterator did not return an object")
      end
      rec = .directory~new
      rec["iterator"] = iterator
      rec["async"] = 1
      return rec
    end
    if \asyncFn~isA(.JSUndefined) then do
      if \asyncFn~isA(.JSNull) then do
        self~throwTypeError("Symbol.asyncIterator is not a function")
      end
    end
  end
  rec = .directory~new
  rec["iterator"] = self~getIterator(v)
  rec["async"] = 0
  return rec

/* AsyncIteratorClose: call return() if present and await it.
   Errors are swallowed when an original error is in flight. */
::method closeAsyncIterator unguarded
  use strict arg rec, state, swallowErrors
  iterator = rec["iterator"]
  signal on syntax name closeThrew
  returnFn = self~memberGet(iterator, "return")
  if returnFn~isA(.JSFunction) then do
    step = self~callFunction(returnFn, iterator, .array~new)
    if \step~isObject then self~throwTypeError("iterator return result is not an object")
    self~awaitValue(state, step)
  end
  signal off syntax
  return self
  closeThrew:
  cond = condition('O')
  if swallowErrors then return self
  raised = cond["ADDITIONAL"]
  raise syntax 93.900 additional (raised)

::method execForAwait unguarded
  use strict arg node, env, labels
  state = env~get("[[AsyncState]]")
  if state~identityHash == .nil~identityHash then do
    self~throwTypeError("for await outside async function or module")
  end
  right = self~evalExpr(node["right"], env)
  rec = self~getAsyncIteratorRecord(right)
  iterator = rec["iterator"]
  pat = self~loopTargetPattern(node)
  lastValue = .nil
  do forever
    nextFn = self~memberGet(iterator, "next")
    if \nextFn~isA(.JSFunction) then self~throwTypeError("iterator.next is not a function")
    step = self~callFunction(nextFn, iterator, .array~new)
    step = self~awaitValue(state, step)
    if \step~isObject then self~throwTypeError("iterator result is not an object")
    if .JSConvert~truthy(self~memberGet(step, "done")) then leave
    item = self~memberGet(step, "value")
    if \rec["async"] then item = self~awaitValue(state, item)
    if node["declKind"] = "var" then do
      iterEnv = env
      self~bindPattern(pat, item, env~functionEnv, "declare", "var")
    end
    else if node["declKind"]~identityHash == .nil~identityHash then do
      iterEnv = env
      self~bindPattern(pat, item, env, "assign", "")
    end
    else do
      iterEnv = .JSEnv~new(env, env~functionEnv)
      self~bindPattern(pat, item, iterEnv, "declare", node["declKind"])
    end
    out = self~runCatching(node["body"], iterEnv)
    if out["status"] \= "ok" then do
      self~closeAsyncIterator(rec, state, 1)
      raised = .array~of(out["error"])
      raise syntax 93.900 additional (raised)
    end
    c = out["completion"]
    if c["type"] = "break" then do
      if self~completionTargets(c, labels) then do
        self~closeAsyncIterator(rec, state, 0)
        leave
      end
      self~closeAsyncIterator(rec, state, 0)
      return c
    end
    if c["type"] = "continue" then do
      if \self~completionTargets(c, labels) then do
        self~closeAsyncIterator(rec, state, 0)
        return c
      end
    end
    if c["type"] = "return" then do
      self~closeAsyncIterator(rec, state, 0)
      return c
    end
    if c["value"]~identityHash \== .nil~identityHash then lastValue = c["value"]
  end
  return self~completion("normal", lastValue)

/* Code-point strings of a UTF-8 byte string. */
::method stringCodePointItems unguarded
  use strict arg str
  items = .array~new
  i = 1
  do while i <= length(str)
    self~securityLoopTick("string")
    b0 = c2d(substr(str, i, 1))
    seqLen = 1
    if b0 >= 240 then seqLen = 4
    else if b0 >= 224 then seqLen = 3
    else if b0 >= 192 then seqLen = 2
    if i + seqLen - 1 > length(str) then seqLen = 1
    else do k = 2 to seqLen
      bx = c2d(substr(str, i + k - 1, 1))
      if bx < 128 | bx >= 192 then seqLen = 1
    end
    items~append(.JSString~new(substr(str, i, seqLen)))
    i = i + seqLen
  end
  return items

::method liveCollection private unguarded
  /* a Map or Set that still iterates the built-in way */
  use strict arg v
  if \v~isObject then return 0
  brand = v~jsGetOwn("[[Brand]]")
  if brand~identityHash == .nil~identityHash then return 0
  if wordpos(brand~value, "Map Set") = 0 then return 0
  fn = self~memberGet(v, .JSSymbol~wellKnown("iterator"))
  if \fn~isA(.JSFunction) then return 0
  proto = self~proto(brand~value)
  return fn~identityHash == proto~jsGet(.JSSymbol~wellKnown("iterator"))~identityHash

::method iterableItems unguarded
  use strict arg v
  /* Symbol.iterator protocol: custom iterables, and any object
     (including an array) with an own Symbol.iterator */
  if v~isObject then do
    useIterator = 1
    if v~isA(.JSArray) then do
      if \v~jsHasOwn(.JSSymbol~wellKnown("iterator")) then useIterator = 0
    end
    if useIterator then do
      iterFn = self~memberGet(v, .JSSymbol~wellKnown("iterator"))
      if iterFn~isA(.JSFunction) then do
        iterator = self~callFunction(iterFn, v, .array~new)
        if \iterator~isObject then self~throwTypeError("Symbol.iterator did not return an object")
        nextFn = self~memberGet(iterator, "next")
        if \nextFn~isA(.JSFunction) then self~throwTypeError("iterator.next is not a function")
        out = .array~new
        do count = 1 to 1000000
          step = self~callFunction(nextFn, iterator, .array~new)
          if \step~isObject then self~throwTypeError("iterator result is not an object")
          if .JSConvert~truthy(self~memberGet(step, "done")) then return out
          out~append(self~memberGet(step, "value"))
        end
        self~throwError("RangeError", "iterator did not terminate")
      end
    end
  end
  if v~isA(.JSArray) then do
    out = .array~new
    do e over v~getElems
      /* iteration yields undefined for holes, though `in` is false */
      if e~isA(.JSHole) then out~append(.JSUndefined~instance)
      else out~append(e)
    end
    return out
  end
  if v~isA(.JSString) then return self~stringCodePointItems(v~value)
  if v~isObject then do
    lenVal = v~jsGet("length")
    if lenVal~isA(.JSNumber) then do
      out = .array~new
      last = .JSArray~checkLength(.JSBuiltins~lengthOf(lenVal)) - 1
      do i = 0 to last
        self~securityLoopTick("arrayLike")
        out~append(v~jsGet(i))
      end
      return out
    end
  end
  self~throwTypeError(.JSConvert~inspect(v)" is not iterable")

::method execForIn unguarded
  use arg node, env, labels = .nil
  if labels~identityHash == .nil~identityHash then labels = .array~new
  right = self~evalExpr(node["right"], env)
  pat = self~loopTargetPattern(node)
  keys = .array~new
  if right~isObject then do
    seen = .table~new
    cur = right
    do while cur~isObject
      do k over cur~jsKeys
        if \seen~hasIndex(k) then do
          seen[k] = 1
          keys~append(k)
        end
      end
      cur = cur~getProto
    end
  end
  else if right~isA(.JSString) then do
    do i = 0 to right~units - 1
      keys~append(i)
    end
  end
  lastValue = .nil
  do k over keys
    self~securityLoopTick("forIn")
    item = .JSString~new(k)
    if node["declKind"] = "var" then do
      iterEnv = env
      self~bindPattern(pat, item, env~functionEnv, "declare", "var")
    end
    else if node["declKind"]~identityHash == .nil~identityHash then do
      iterEnv = env
      self~bindPattern(pat, item, env, "assign", "")
    end
    else do
      iterEnv = .JSEnv~new(env, env~functionEnv)
      self~bindPattern(pat, item, iterEnv, "declare", node["declKind"])
    end
    c = self~execStmt(node["body"], iterEnv)
    if c["type"] = "break" then do
      if self~completionTargets(c, labels) then leave
      return c
    end
    if c["type"] = "continue" then do
      if \self~completionTargets(c, labels) then return c
    end
    if c["type"] = "return" then return c
    if c["value"]~identityHash \== .nil~identityHash then lastValue = c["value"]
  end
  return self~completion("normal", lastValue)

::method execSwitch unguarded
  use arg node, env, labels = .nil
  if labels~identityHash == .nil~identityHash then labels = .array~new
  disc = self~evalExpr(node["discriminant"], env)
  switchEnv = .JSEnv~new(env, env~functionEnv)
  startIdx = 0
  defaultIdx = 0
  idx = 0
  do c over node["cases"]
    idx = idx + 1
    if c["test"]~identityHash == .nil~identityHash then defaultIdx = idx
    else do
      if startIdx = 0 then do
        if .JSConvert~strictEqual(disc, self~evalExpr(c["test"], switchEnv)) then do
          startIdx = idx
        end
      end
    end
  end
  if startIdx = 0 then startIdx = defaultIdx
  if startIdx = 0 then return self~completion("normal")
  lastValue = .nil
  idx = 0
  do c over node["cases"]
    idx = idx + 1
    if idx < startIdx then iterate
    comp = self~execStatements(c["body"], switchEnv)
    if comp["type"] = "break" then do
      if self~completionTargets(comp, labels) then leave
      return comp
    end
    if comp["type"] = "return" then return comp
    if comp["type"] = "continue" then return comp
    if comp["value"]~identityHash \== .nil~identityHash then lastValue = comp["value"]
  end
  return self~completion("normal", lastValue)

::method runCatching unguarded
  use strict arg node, env
  signal on syntax name caught
  comp = self~execStmt(node, env)
  out = .directory~new
  out["status"] = "ok"
  out["completion"] = comp
  return out
  caught:
  cond = condition('O')
  additional = cond["ADDITIONAL"]
  if additional~identityHash \== .nil~identityHash then do
    if additional~isA(.Array) then do
      if additional~items = 1 then do
        if additional[1]~isA(.JSAbortSignal) then do
          out = .directory~new
          out["status"] = "signal"
          out["error"] = additional[1]
          return out
        end
        if additional[1]~isA(.JSGenReturnSignal) then do
          out = .directory~new
          out["status"] = "signal"
          out["error"] = additional[1]
          return out
        end
        if additional[1]~isA(.JSValue) then do
          out = .directory~new
          out["status"] = "throw"
          out["error"] = additional[1]
          return out
        end
      end
    end
  end
  /* not a JS throw: propagate as an internal error with location */
  raised = .array~of("Rexxmas internal error "cond["CODE"]": "cond["MESSAGE"]" at "cond["PROGRAM"]":"cond["POSITION"])
  raise syntax 93.900 additional (raised)

::method execTry unguarded
  use strict arg node, env
  out = self~runCatching(node["block"], env)
  if out["status"] = "throw" then if self~scriptsStopped then ,
    do; raised = .array~of(out["error"]); raise syntax 93.900 additional (raised); end
  pendingThrow = .nil
  comp = .nil
  if out["status"] = "signal" then pendingThrow = out["error"]
  else if out["status"] = "throw" then do
    if node["catchBlock"]~identityHash \== .nil~identityHash then do
      catchEnv = .JSEnv~new(env, env~functionEnv)
      if node["catchParam"]~identityHash \== .nil~identityHash then do
        catchEnv~declare(node["catchParam"], out["error"], "catch")
      end
      if node["catchPattern"]~identityHash \== .nil~identityHash then do
        self~bindPattern(node["catchPattern"], out["error"], catchEnv, "declare", "catch")
      end
      catchOut = self~runCatching(node["catchBlock"], catchEnv)
      if catchOut["status"] = "signal" then pendingThrow = catchOut["error"]
      else if catchOut["status"] = "throw" then pendingThrow = catchOut["error"]
      else comp = catchOut["completion"]
    end
    else pendingThrow = out["error"]
  end
  else comp = out["completion"]
  if node["finallyBlock"]~identityHash \== .nil~identityHash then do
    finOut = self~runCatching(node["finallyBlock"], env)
    if finOut["status"] = "signal" then do
      raised = .array~of(finOut["error"])
      raise syntax 93.900 additional (raised)
    end
    if finOut["status"] = "throw" then do
      raised = .array~of(finOut["error"])
      raise syntax 93.900 additional (raised)
    end
    finComp = finOut["completion"]
    if finComp["type"] \= "normal" then return finComp
  end
  if pendingThrow~identityHash \== .nil~identityHash then do
    raised = .array~of(pendingThrow)
    raise syntax 93.900 additional (raised)
  end
  return comp

::method scriptsStopped unguarded
  expose securityManager
  if securityManager~identityHash == .nil~identityHash then return 0
  return securityManager~stopped

/* A host may name one object whose properties are also global names, as a
   browser's window is: window.foo = 1 makes foo readable. */
::method setGlobalDelegate unguarded
  expose globalDelegate globalEnv scriptEnv globalObject
  use strict arg globalDelegate
  globalDelegate~setTwin(globalObject)
  globalEnv~setThis(globalDelegate)
  scriptEnv~setThis(globalDelegate)
  self~declareGlobal("globalThis", globalDelegate)
  return self
/* What "this" is outside every function. */
::method globalThisValue unguarded
  expose globalDelegate globalObject
  if var("globalDelegate") then return globalDelegate
  return globalObject
::method fromDelegate unguarded
  expose globalDelegate globalObject
  use strict arg name
  if globalObject~jsHas(name) then return globalObject~jsGet(name)
  if \var("globalDelegate") then return .nil
  if \globalDelegate~jsHas(name) then return .nil
  return globalDelegate~jsGet(name)

/* ---- expressions ---- */

::method evalExpr unguarded
  use strict arg node, env
  kind = node["kind"]
  /* Hot kinds first: select below evaluates in order, and these
     dominate every loop body. */
  if kind == "ident" then do
    v = env~get(node["name"])
    if v~identityHash == .nil~identityHash then v = self~fromDelegate(node["name"])
    if v~identityHash == .nil~identityHash then do
      self~throwReferenceError(node["name"]" is not defined")
    end
    if v~isA(.JSTdz) then return self~resolveBindingValue(v, node["name"])
    if v~isA(.JSImportBinding) then return self~resolveBindingValue(v, node["name"])
    return v
  end
  if kind == "literal" then return node["value"]
  if kind == "binary" then return self~evalBinary(node, env)
  if kind == "member" then return self~evalMember(node, env)
  if kind == "call" then return self~evalCall(node, env)
  if kind == "assign" then return self~evalAssign(node, env)
  if kind == "update" then return self~evalUpdate(node, env)
  select
    when kind == "literal" then return node["value"]
    when kind == "ident" then do
      v = env~get(node["name"])
      if v~identityHash == .nil~identityHash then do
        self~throwReferenceError(node["name"]" is not defined")
      end
      return self~resolveBindingValue(v, node["name"])
    end
    when kind == "importCall" then do
      specVal = self~evalExpr(node["spec"], env)
      importType = ""
      if node["options"]~identityHash \== .nil~identityHash then do
        opts = self~evalExpr(node["options"], env)
        if opts~isObject then do
          withVal = self~memberGet(opts, "with")
          if withVal~isA(.JSUndefined) then withVal = self~memberGet(opts, "assert")
          if withVal~isObject then do
            typeVal = self~memberGet(withVal, "type")
            if \typeVal~isA(.JSUndefined) then importType = .JSConvert~toStringJS(typeVal)
          end
        end
      end
      referrer = ""
      refVal = env~get("[[ModuleUrl]]")
      if refVal~identityHash \== .nil~identityHash then referrer = refVal~value
      return self~dynamicImport(.JSConvert~toStringJS(specVal), referrer, importType)
    end
    when kind == "importMeta" then do
      meta = env~get("[[ImportMeta]]")
      if meta~identityHash == .nil~identityHash then do
        self~throwReferenceError("import.meta is not available here")
      end
      return meta
    end
    when kind == "this" then do
      v = env~getThis
      if v~isA(.JSTdz) then self~throwReferenceError("Must call super constructor in derived class before accessing 'this' or returning from derived constructor")
      return v
    end
    when kind == "newTarget" then do
      v = env~thisEnv~getOwn("[[NewTarget]]")
      if v~identityHash == .nil~identityHash then return .JSUndefined~instance
      return v
    end
    when kind == "yield" then do
      state = env~get("[[GenState]]")
      if state~identityHash == .nil~identityHash then do
        self~throwTypeError("yield outside generator")
      end
      if node["value"]~identityHash == .nil~identityHash then yv = .JSUndefined~instance
      else yv = self~evalExpr(node["value"], env)
      return self~yieldValue(state, yv, node["delegate"])
    end
    when kind == "await" then do
      state = env~get("[[AsyncState]]")
      if state~identityHash == .nil~identityHash then do
        self~throwTypeError("await outside async function")
      end
      return self~awaitValue(state, self~evalExpr(node["value"], env))
    end
    when kind == "templateTexts" then return self~templateTexts(node)
    when kind == "template" then do
      out = ""
      do part over node["parts"]
        if part["kind"] == "str" then out = out || part["value"]
        else out = out || .JSConvert~toStringJS(self~evalExpr(part["expr"], env))
      end
      return .JSString~new(out)
    end
    when kind == "arrayLit" then do
      elems = .array~new
      do e over node["elems"]
        if e~identityHash == .nil~identityHash then elems~append(.JSHole~instance)
        else if e["kind"] == "spread" then do
          do item over self~iterableItems(self~evalExpr(e["arg"], env))
            elems~append(item)
          end
        end
        else elems~append(self~evalExpr(e, env))
      end
      return self~makeArray(elems)
    end
    when kind == "regexLit" then return self~makeRegExp(node["pattern"], node["flags"])
    when kind == "objectLit" then return self~evalObjectLiteral(node, env)
    when kind == "funcExpr" then return self~makeFunction(node, env)
    when kind == "classExpr" then return self~evalClass(node, env)
    when kind == "member" then return self~evalMember(node, env)
    when kind == "call" then return self~evalCall(node, env)
    when kind == "newExpr" then do
      callee = self~evalExpr(node["callee"], env)
      args = self~evalArgs(node["args"], env)
      return self~construct(callee, args)
    end
    when kind == "assign" then return self~evalAssign(node, env)
    when kind == "binary" then return self~evalBinary(node, env)
    when kind == "logical" then do
      left = self~evalExpr(node["left"], env)
      if node["op"] = "&&" then do
        if \.JSConvert~truthy(left) then return left
        return self~evalExpr(node["right"], env)
      end
      if node["op"] = "||" then do
        if .JSConvert~truthy(left) then return left
        return self~evalExpr(node["right"], env)
      end
      /* ?? */
      if left~isA(.JSNull) then return self~evalExpr(node["right"], env)
      if left~isA(.JSUndefined) then return self~evalExpr(node["right"], env)
      return left
    end
    when kind == "unary" then return self~evalUnary(node, env)
    when kind == "update" then return self~evalUpdate(node, env)
    when kind == "cond" then do
      if .JSConvert~truthy(self~evalExpr(node["test"], env)) then do
        return self~evalExpr(node["consequent"], env)
      end
      return self~evalExpr(node["alternate"], env)
    end
    when kind == "seq" then do
      v = .JSUndefined~instance
      do e over node["exprs"]
        v = self~evalExpr(e, env)
      end
      return v
    end
    when kind == "spread" then return self~evalExpr(node["arg"], env)
    otherwise do
      raise syntax 93.900 additional ("Rexxmas: unknown expression kind "kind)
    end
  end

/* the pattern as it stands between two slashes */
::method sourceText private unguarded
  use strict arg pattern
  if pattern == "" then return "(?:)"
  if pattern~verify("/" || "0a0d"x, "M") = 0 then return pattern
  out = .MutableBuffer~new
  inClass = 0
  do i = 1 to length(pattern)
    c = substr(pattern, i, 1)
    if c == "\" then if i < length(pattern) then do
      i = i + 1
      c = c || substr(pattern, i, 1)
    end
    select
      when c == "[" then inClass = 1
      when c == "]" then inClass = 0
      when c == "/" then if \inClass then c = "\/"
      when c == "0a"x then c = "\n"
      when c == "\" || "0a"x then c = "\n"
      when c == "0d"x then c = "\r"
      when c == "\" || "0d"x then c = "\r"
      otherwise nop
    end
    out~append(c)
  end
  return out~string
::method makeRegExp unguarded
  expose protos
  use strict arg pattern, flags
  compiled = .JSRegExpEngine~compile(pattern, flags)
  obj = .JSObject~new(protos["RegExp"], "RegExp")
  obj~defineHidden("source", .JSString~new(self~sourceText(pattern)))
  obj~defineHidden("flags", .JSString~new(compiled["flags"]))
  obj~defineHidden("global", .JSConvert~bool(compiled["global"]))
  obj~defineHidden("ignoreCase", .JSConvert~bool(compiled["ignoreCase"]))
  obj~defineHidden("multiline", .JSConvert~bool(compiled["multiline"]))
  obj~defineHidden("dotAll", .JSConvert~bool(compiled["dotAll"]))
  obj~defineHidden("sticky", .JSConvert~bool(compiled["sticky"]))
  obj~defineHidden("unicode", .JSConvert~bool(compiled["unicode"]))
  obj~defineHidden("unicodeSets", .JSConvert~bool(compiled["unicodeSets"]))
  obj~defineHidden("hasIndices", .JSConvert~bool(compiled["hasIndices"]))
  obj~defineHidden("lastIndex", .JSNumber~new(0))
  obj~markNonConfigurable("lastIndex")
  obj~defineHidden("[[RegExp]]", compiled["engine"])
  return obj

::method evalObjectLiteral unguarded
  expose protos
  use strict arg node, env
  obj = .JSObject~new(protos["Object"], "Object")
  do p over node["props"]
    if p["kind"] == "spread" then do
      src = self~evalExpr(p["value"], env)
      if src~isA(.JSString) then src = .JSBuiltins~asObject(self, src)
      if src~isObject then do
        do k over src~jsKeys
          dummy = obj~defineData(k, src~jsGet(k), 1, 1, 1)
        end
        do k over src~jsSymbolKeys(1)
          dummy = obj~defineData(k, src~jsGet(k), 1, 1, 1)
        end
      end
      iterate
    end
    if p["keyExpr"]~identityHash \== .nil~identityHash then do
      key = self~propertyKey(self~evalExpr(p["keyExpr"], env))
    end
    else key = p["key"]
    v = self~evalExpr(p["value"], env)
    if p["kind"] == "method" then dummy = v~setHomeObject(obj)
    if p["kind"] == "get" then do
      dummy = v~setHomeObject(obj)
      dummy = obj~defineAccessor(key, v, .nil, 1, 1)
      iterate
    end
    if p["kind"] == "set" then do
      dummy = v~setHomeObject(obj)
      dummy = obj~defineAccessor(key, .nil, v, 1, 1)
      iterate
    end
    if \key~isA(.JSSymbol) then do
     if key = "__proto__" then do
      if p["kind"] == "init" then do
        if v~isObject then dummy = obj~setProto(v)
        else if v~isA(.JSNull) then dummy = obj~setProto(.JSNull~instance)
        iterate
      end
     end
    end
    dummy = obj~defineData(key, v, 1, 1, 1)
  end
  return obj

/* ToPropertyKey: symbols stay symbols, everything else becomes
   a string (via ToPrimitive with string hint). */
::method propertyKey unguarded
  use strict arg v
  if v~isA(.JSSymbol) then return v
  if v~isA(.JSString) then return v~value
  prim = .JSConvert~toPrimitive(v, "string")
  if prim~isA(.JSSymbol) then return prim
  return .JSConvert~toStringPrimitive(prim)

::method memberKey unguarded
  use strict arg node, env
  if node["computed"] then do
    return self~propertyKey(self~evalExpr(node["property"], env))
  end
  return node["property"]

::method evalMember unguarded
  use strict arg node, env
  if node["object"]["kind"] == "super" then do
    key = self~memberKey(node, env)
    return self~superMemberGet(env, key)
  end
  obj = self~evalExpr(node["object"], env)
  how = node["optional"]
  if how \== 0 then do
    if how > 1 then if obj~isA(.JSSkipped) then return self~skipped(node)
    if how // 2 = 1 then if obj~isA(.JSNull) | obj~isA(.JSUndefined) then return self~skipped(node)
  end
  key = self~memberKey(node, env)
  if \key~isA(.JSSymbol) then do
    if left(key, 1) == "00"x then return self~privateMemberGet(obj, key, env)
  end
  return self~memberGet(obj, key)

/* a?.b.c: when a is null or undefined, nothing after it is done. A part that has more after it gives this mark. */
::method skipped private unguarded
  use strict arg node
  if node["goesOn"] == 1 then return .JSSkipped~instance
  return .JSUndefined~instance
::method superMemberGet unguarded
  use strict arg env, key
  home = env~get("[[HomeObject]]")
  if home~identityHash == .nil~identityHash then do
    self~throwReferenceError("super is not available here")
  end
  protoObj = home~getProto
  if \protoObj~isObject then return .JSUndefined~instance
  return protoObj~jsGet(key, env~getThis)

/* Names with # belong to the class whose text they stand in, or to one around
   it. The scope of the class knows each: a field, or a method or accessor. */
::method privateName unguarded
  use strict arg env, key
  key = key~strip("L", "00"x)
  entry = env~get(key)
  if entry~identityHash == .nil~identityHash then do
    self~throwError("SyntaxError", "Private field '"key"' must be declared in an enclosing class")
  end
  return entry

::method hasPrivate unguarded
  use strict arg obj, key, env
  if \obj~isObject then self~throwTypeError("Cannot use 'in' operator to search for '"key"' in a value that is not an object")
  return obj~jsHasOwn(self~privateName(env, key)["store"])

::method privateMemberGet unguarded
  use strict arg obj, key, env
  entry = self~privateName(env, key)
  known = obj~isObject
  if known then known = obj~jsHasOwn(entry["store"])
  if \known then self~throwTypeError("Cannot read private member "entry["name"]" from an object whose class did not declare it")
  if entry["kind"] == "field" then return obj~jsGetOwn(entry["store"])
  if entry["kind"] == "method" then return entry["method"]
  if \entry~hasIndex("get") then self~throwTypeError("'"entry["name"]"' was defined without a getter")
  return self~callFunction(entry["get"], obj, .array~new)

::method privateMemberSet unguarded
  use strict arg obj, key, value, env
  entry = self~privateName(env, key)
  known = obj~isObject
  if known then known = obj~jsHasOwn(entry["store"])
  if \known then self~throwTypeError("Cannot write private member "entry["name"]" to an object whose class did not declare it")
  select
    when entry["kind"] == "field" then obj~defineHidden(entry["store"], value)
    when entry["kind"] == "method" then self~throwTypeError("Private method '"entry["name"]"' is not writable")
    when \entry~hasIndex("set") then self~throwTypeError("'"entry["name"]"' was defined without a setter")
    otherwise dummy = self~callFunction(entry["set"], obj, .array~of(value))
  end
  return value

::method memberGet unguarded
  expose protos
  use strict arg obj, key
  if obj~isObject then return obj~jsGet(key)
  if obj~isA(.JSUndefined) then do
    self~throwTypeError("Cannot read properties of undefined (reading '"key"')")
  end
  if obj~isA(.JSNull) then do
    self~throwTypeError("Cannot read properties of null (reading '"key"')")
  end
  if obj~isObject then return obj~jsGet(key)
  if obj~isA(.JSString) then do
    if \key~isA(.JSSymbol) then do
      if key = "length" then return .JSNumber~new(obj~units)
    end
    if .JSConvert~isIntegerKey(key) then do
      idx = key + 1
      map = obj~map
      if map~identityHash \== .nil~identityHash then do
        if key < map~units then return .JSString~new(map~part(key, idx))
      end
      else if idx <= length(obj~value) then do
        return .JSString~new(substr(obj~value, idx, 1))
      end
      return .JSUndefined~instance
    end
    return protos["String"]~jsGet(key, obj)
  end
  if obj~isA(.JSNumber) then return protos["Number"]~jsGet(key, obj)
  if obj~isA(.JSBigInt) then do
    if protos["BigInt"]~identityHash == .nil~identityHash then return .JSUndefined~instance
    return protos["BigInt"]~jsGet(key, obj)
  end
  if obj~isA(.JSBoolean) then return protos["Boolean"]~jsGet(key, obj)
  if obj~isA(.JSSymbol) then do
    if \key~isA(.JSSymbol) then do
     if key = "description" then do
      desc = obj~description
      if desc~identityHash == .nil~identityHash then return .JSUndefined~instance
      return .JSString~new(desc)
     end
    end
    return protos["Symbol"]~jsGet(key, obj)
  end
  return .JSUndefined~instance

::method memberSet unguarded
  use arg obj, key, value, strict = 0
  if obj~isA(.JSUndefined) then do
    self~throwTypeError("Cannot set properties of undefined (setting '"key"')")
  end
  if obj~isA(.JSNull) then do
    self~throwTypeError("Cannot set properties of null (setting '"key"')")
  end
  if obj~isObject then do
    if strict then do
      found = obj~findDescriptor(key)
      if found~identityHash \== .nil~identityHash then do
        d = found["desc"]
        if d["kind"] == "data" then do
          if \d["writable"] then self~throwTypeError("Cannot assign to read only property '"key"'")
        end
        else if d["set"]~identityHash == .nil~identityHash then do
          self~throwTypeError("Cannot set property "key" of object which has only a getter")
        end
        else if d["set"]~isA(.JSUndefined) then do
          self~throwTypeError("Cannot set property "key" of object which has only a getter")
        end
      end
      else if \obj~isExtensible then do
        self~throwTypeError("Cannot add property "key", object is not extensible")
      end
    end
    obj~jsSet(key, value)
    return value
  end
  /* assigning to a primitive property: no-op sloppy, TypeError strict */
  if strict then self~throwTypeError("Cannot create property '"key"' on "typeof(obj))
  return value

::method memberHas unguarded
  expose protos
  use strict arg obj, key
  if obj~isObject then return obj~jsHas(key)
  if obj~isA(.JSString) then do
    if key = "length" then return 1
    if .JSConvert~isIntegerKey(key) then return key < obj~units
    return protos["String"]~jsHas(key)
  end
  if obj~isA(.JSNumber) then return protos["Number"]~jsHas(key)
  if obj~isA(.JSBigInt) then do
    if protos["BigInt"]~identityHash == .nil~identityHash then return 0
    return protos["BigInt"]~jsHas(key)
  end
  if obj~isA(.JSBoolean) then return protos["Boolean"]~jsHas(key)
  if obj~isA(.JSSymbol) then return protos["Symbol"]~jsHas(key)
  self~throwTypeError("Cannot use 'in' operator to search for '"key"' in " ,
    .JSConvert~inspect(obj))

::method evalArgs unguarded
  use strict arg argNodes, env
  args = .array~new
  do a over argNodes
    if a["kind"] == "spread" then do
      do item over self~iterableItems(self~evalExpr(a["arg"], env))
        args~append(item)
      end
    end
    else args~append(self~evalExpr(a, env))
  end
  return args

::method evalCall unguarded
  expose globalObject
  use strict arg node, env
  calleeNode = node["callee"]
  thisVal = .JSUndefined~instance
  func = .nil
  funcName = "expression"
  if calleeNode["kind"] == "member" then do
    if calleeNode["object"]["kind"] == "super" then do
      key = self~memberKey(calleeNode, env)
      funcName = key
      func = self~superMemberGet(env, key)
      thisVal = env~getThis
      args = self~evalArgs(node["args"], env)
      if \func~isA(.JSFunction) then self~throwTypeError(key" is not a function")
      return self~callFunction(func, thisVal, args)
    end
    thisVal = self~evalExpr(calleeNode["object"], env)
    how = calleeNode["optional"]
    if how \== 0 then do
      if how > 1 then if thisVal~isA(.JSSkipped) then return self~skipped(node)
      if how // 2 = 1 then if thisVal~isA(.JSNull) | thisVal~isA(.JSUndefined) then return self~skipped(node)
    end
    key = self~memberKey(calleeNode, env)
    funcName = key
    if \key~isA(.JSSymbol) then do
      if left(key, 1) == "00"x then func = self~privateMemberGet(thisVal, key, env)
      else func = self~memberGet(thisVal, key)
    end
    else func = self~memberGet(thisVal, key)
  end
  else if calleeNode["kind"] == "super" then return self~callSuper(node, env)
  else do
    func = self~evalExpr(calleeNode, env)
    if calleeNode["kind"] == "ident" then funcName = calleeNode["name"]
  end
  how = node["optional"]
  if how \== 0 then do
    if how >= 4 then do
      thisVal = self~withObject(env, funcName)
      how = how - 4
    end
    if func~isA(.JSSkipped) then return self~skipped(node)
    if how // 2 = 1 then if func~isA(.JSNull) | func~isA(.JSUndefined) then return self~skipped(node)
  end
  args = self~evalArgs(node["args"], env)
  if calleeNode["kind"] == "ident" then if funcName == "eval" then if how \== 1 then if func~isA(.JSFunction) then ,
    if func~nativeName~isA(.String) then if func~nativeName == "eval" then return self~evalHere(func, args, env)
  if \func~isA(.JSFunction) then do
    self~throwTypeError(funcName" is not a function")
  end
  if calleeNode["kind"] == "member" then do
    return self~callMethod(thisVal, funcName, func, args)
  end
  return self~callFunction(func, thisVal, args)

/* the object of the with statement that a name comes from */
::method withObject private unguarded
  use strict arg env, name
  do while env~identityHash \== .nil~identityHash
    if env~hasOwn(name) then do
      if env~isA(.JSWithEnv) then return env~withValue
      leave
    end
    env = env~parentEnv
  end
  return .JSUndefined~instance

/* super(...): the class above makes the object, then the fields of this class
   are set on it, and only now is there a "this". */
::method callSuper private unguarded
  use strict arg node, env
  scope = env~thisEnv
  newTarget = scope~getOwn("[[NewTarget]]")
  if newTarget~identityHash == .nil~identityHash then self~throwError("SyntaxError", "'super' keyword unexpected here")
  func = scope~getOwn("[[Active]]")
  above = func~getProto
  args = self~evalArgs(node["args"], env)
  if \self~isConstructor(above) then self~throwTypeError("Super constructor is not a constructor")
  made = self~construct(above, args, newTarget)
  if \scope~getThis~isA(.JSTdz) then self~throwReferenceError("Super constructor may only be called once")
  scope~setThis(made)
  self~initClassFields(func, made)
  return made

::method isConstructor unguarded
  use strict arg func
  if \func~isA(.JSFunction) then return 0
  if func~isA(.JSProxy) then return 1
  return func~constructable

/* Method invocation dispatches by sending the generated-id
   message to the receiver object, where UNKNOWN routes it through
   JSMethodDispatch. Falls back to a direct call when no dispatch
   entry applies (e.g. a function value that was never assigned as
   a property of the receiver or its prototypes). */
::method callMethod unguarded
  expose securityManager
  use strict arg receiver, key, func, args
  /* the record is for a rule about functions: with none, nothing is looked up */
  if securityManager~identityHash == .nil~identityHash then return self~callFunction(func, receiver, args)
  if \securityManager~hasRules then return self~callFunction(func, receiver, args)
  id = self~dispatchIdForReceiver(receiver, key)
  record = .nil
  if id~identityHash \== .nil~identityHash then do
    found = .JSMethodDispatch~lookup(id)
    if found~identityHash \== .nil~identityHash then do
      if found["function"]~identityHash == func~identityHash then record = found
    end
  end
  if securityManager~identityHash \== .nil~identityHash then do
    decision = self~securityExamine(func, receiver, "callMethod", record)
    if decision["action"] = "stub" then return securityManager~stubValueOrUndefined
    return self~callFunction(func, receiver, args, 1)
  end
  /* Registry-verified dispatch: the generated id resolves to
     exactly this function for this receiver, so call it directly
     instead of round-tripping through UNKNOWN. Rexx-side sends
     still go through unknown/dispatchById. */
  return self~callFunction(func, receiver, args)

::method dispatchIdForReceiver unguarded
  expose protos
  use strict arg receiver, key
  if receiver~isObject then return receiver~jsDispatchId(key)
  if receiver~isA(.JSString) then return protos["String"]~jsDispatchId(key)
  if receiver~isA(.JSNumber) then return protos["Number"]~jsDispatchId(key)
  if receiver~isA(.JSBigInt) then do
    if protos["BigInt"]~identityHash == .nil~identityHash then return .nil
    return protos["BigInt"]~jsDispatchId(key)
  end
  if receiver~isA(.JSBoolean) then return protos["Boolean"]~jsDispatchId(key)
  return .nil

/* Binary operations dispatch as operator messages on the left
   operand object. In ooRexx, left + right IS left~"+"(right). */
::method evalBinary unguarded
  use strict arg node, env
  op = node["op"]
  if op == "in" then do
    if node["left"]["kind"] == "privateName" then do
      right = self~evalExpr(node["right"], env)
      if \right~isObject then self~throwTypeError("Cannot use 'in' operator to search for '"node["left"]["name"]"' in a value that is not an object")
      return .JSConvert~bool(self~hasPrivate(right, node["left"]["name"], env))
      /* methods are kept once for the class, with a mark on each object */
      return .JSConvert~bool(right~jsHasOwn("[[PrivateBrand:"env~get("[[PrivateId]]")~value"]]"))
    end
    left = self~evalExpr(node["left"], env)
    right = self~evalExpr(node["right"], env)
    if \right~isObject then self~throwTypeError("Cannot use 'in' operator to search for a name in a value that is not an object")
    key = self~propertyKey(left)
    return .JSConvert~bool(self~memberHas(right, key))
  end
  if op == "instanceof" then do
    left = self~evalExpr(node["left"], env)
    right = self~evalExpr(node["right"], env)
    return .JSConvert~bool(self~instanceOf(left, right))
  end
  left = self~evalExpr(node["left"], env)
  right = self~evalExpr(node["right"], env)
  if left~isA(.JSNumber) then if right~isA(.JSNumber) then do
    v = self~plainMath(op, left, right)
    if v~identityHash \== .nil~identityHash then return v
  end
  select
    when op == "+" then return left + right
    when op == "-" then return left - right
    when op == "*" then return left * right
    when op == "/" then return left / right
    when op == "%" then return left % right
    when op == "**" then return left ** right
    when op == "==" then return left = right
    when op == "!=" then return left \= right
    when op == "===" then return left == right
    when op == "!==" then return left \== right
    when op == "<" then return left < right
    when op == ">" then return left > right
    when op == "<=" then return left <= right
    when op == ">=" then return left >= right
    when op == "&" then return self~bitwise(op, left, right)
    when op == "|" then return self~bitwise(op, left, right)
    when op == "^" then return self~bitwise(op, left, right)
    when op == "<<" then return self~bitwise(op, left, right)
    when op == ">>" then return self~bitwise(op, left, right)
    when op == ">>>" then return self~bitwise(op, left, right)
    otherwise do
      raised = .array~of("Rexxmas: unknown operator "op)
      raise syntax 93.900 additional (raised)
    end
  end

::method instanceOf unguarded
  use strict arg left, right
  if \right~isObject then self~throwTypeError("Right-hand side of 'instanceof' is not an object")
  hasInstance = self~memberGet(right, .JSSymbol~wellKnown("hasInstance"))
  if hasInstance~isA(.JSFunction) then do
    return .JSConvert~truthy(self~callFunction(hasInstance, right, .array~of(left)))
  end
  if \right~isA(.JSFunction) then self~throwTypeError("Right-hand side of 'instanceof' is not callable")
  return self~ordinaryInstanceOf(left, right)

::method ordinaryInstanceOf unguarded
  use strict arg left, right
  if \right~isA(.JSFunction) then return 0
  target = right~jsGetOwn("[[BoundTarget]]")                 /* a bound function stands for the function that it is of */
  if target~identityHash \== .nil~identityHash then return self~instanceOf(left, target)
  if \left~isObject then return 0
  target = right~jsGet("prototype")
  if \target~isObject then do
    self~throwTypeError("Function has non-object prototype in instanceof check")
  end
  cur = left~getProto
  do while cur~isObject
    if cur~identityHash == target~identityHash then return 1
    cur = cur~getProto
  end
  return 0

::method toInt32 unguarded
  use strict arg v
  x = .JSConvert~toNumber(v)
  if x = "NaN" then return 0
  if x = "Infinity" then return 0
  if x = "-Infinity" then return 0
  numeric digits 17
  n = .JSConvert~low32(x)
  if n < 0 then n = n + 4294967296
  if n >= 2147483648 then n = n - 4294967296
  return n

::method toUint32 unguarded
  use strict arg v
  x = .JSConvert~toNumber(v)
  if x = "NaN" then return 0
  if x = "Infinity" then return 0
  if x = "-Infinity" then return 0
  numeric digits 17
  n = .JSConvert~low32(x)
  if n < 0 then n = n + 4294967296
  return n

::method bitwise unguarded
  use strict arg op, left, right
  /* BigInt bitwise (incl. >>> TypeError) lives in JSConvert */
  bigResult = .JSConvert~bigIntBitwise(op, left, right)
  if bigResult~identityHash \== .nil~identityHash then return bigResult
  numeric digits 17
  if op == ">>>" then do
    a = self~toUint32(left)
    shift = self~toUint32(right) // 32
    return .JSNumber~new(trunc(a / (2 ** shift)))
  end
  if op == "<<" then do
    /* Reduce before multiplying: a * 2**shift at digits 17 loses
       low bits for large shifts (found via SHA-256 rotr). */
    a = self~toUint32(left)
    shift = self~toUint32(right) // 32
    n = (a // (2 ** (32 - shift))) * (2 ** shift)
    if n >= 2147483648 then n = n - 4294967296
    return .JSNumber~new(n)
  end
  if op == ">>" then do
    a = self~toInt32(left)
    shift = self~toUint32(right) // 32
    d = 2 ** shift
    q = trunc(a / d)
    if a < 0 then do
      if q * d \= a then q = q - 1
    end
    return .JSNumber~new(q)
  end
  a = self~toUint32(left)
  b = self~toUint32(right)
  aBytes = d2c(a, 4)
  bBytes = d2c(b, 4)
  if op == "&" then n = c2d(bitand(aBytes, bBytes))
  else if op == "|" then n = c2d(bitor(aBytes, bBytes))
  else n = c2d(bitxor(aBytes, bBytes))
  if n >= 2147483648 then n = n - 4294967296
  return .JSNumber~new(n)

::method evalUnary unguarded
  use strict arg node, env
  op = node["op"]
  if op == "typeof" then do
    if node["arg"]["kind"] == "ident" then do
      v = env~get(node["arg"]["name"])
      if v~identityHash == .nil~identityHash then v = self~fromDelegate(node["arg"]["name"])
      if v~identityHash == .nil~identityHash then return .JSString~new("undefined")
      v = self~resolveBindingValue(v, node["arg"]["name"])
      return .JSString~new(.JSConvert~typeOf(v))
    end
    v = self~evalExpr(node["arg"], env)
    return .JSString~new(.JSConvert~typeOf(v))
  end
  if op == "delete" then do
    target = node["arg"]
    if target["kind"] == "member" then do
      obj = self~evalExpr(target["object"], env)
      if target["optional"] \== 0 then if obj~isA(.JSSkipped) | obj~isA(.JSUndefined) | obj~isA(.JSNull) then return .JSBoolean~true
      key = self~memberKey(target, env)
      if obj~isObject then do
        deleted = obj~jsDelete(key)
        if \deleted then do
          if env~isStrict then self~throwTypeError("Cannot delete property '"key"'")
        end
        return .JSConvert~bool(deleted)
      end
      return .JSBoolean~true
    end
    if target["kind"] == "ident" then do
      return .JSConvert~bool(self~deleteBinding(env, target["name"]))
    end
    return .JSBoolean~true
  end
  v = self~evalExpr(node["arg"], env)
  select
    when op == "-" then return -v
    when op == "+" then return +v
    when op == "!" then return \v
    when op == "~" then do
      if v~isA(.JSBigInt) then return .JSConvert~bigIntNot(v)
      /* digits: default 9 would round 10-digit int32 results */
      numeric digits 17
      intVal = self~toInt32(v)
      return .JSNumber~new(-intVal - 1)
    end
    when op == "void" then return .JSUndefined~instance
    otherwise do
      raised = .array~of("Rexxmas: unknown unary operator "op)
      raise syntax 93.900 additional (raised)
    end
  end

/* delete name: declarative bindings (let/const/class/param/local
   var/function) refuse; var/function globals are non-configurable
   properties of the global object and refuse; bare-assignment and
   configurable builtin globals delete for real; an unresolvable
   name deletes vacuously. */
::method deleteBinding unguarded
  expose globalEnv globalObject
  use strict arg env, name
  owner = env~ownerOf(name)
  if owner~identityHash == .nil~identityHash then do
    if globalObject~jsHasOwn(name) then return globalObject~jsDelete(name)
    return 1
  end
  if owner~identityHash \= globalEnv~identityHash then return 0
  kind = owner~kindOf(name)
  if kind == "let" then return 0
  if kind == "const" then return 0
  if kind == "class" then return 0
  if globalObject~jsHasOwn(name) then do
    if \globalObject~jsDelete(name) then return 0
    owner~removeBinding(name)
    return 1
  end
  return 0

::method assignName unguarded
  expose globalEnv globalObject
  use strict arg env, name, value
  if env~assignPlainly(name, value) then return value
  owner = env~ownerOf(name)
  if owner~identityHash \== .nil~identityHash then do
    if owner~kindOf(name) = "const" then do
      self~throwTypeError("Assignment to constant variable.")
    end
    if owner~kindOf(name) = "import" then do
      self~throwTypeError("Assignment to constant variable.")
    end
    if owner~getOwn(name)~isA(.JSTdz) then do
      self~throwReferenceError("Cannot access '"name"' before initialization")
    end
    owner~declare(name, value)
    /* keep the global object in sync for object-record bindings */
    if owner~identityHash == globalEnv~identityHash then do
      kind = owner~kindOf(name)
      if kind \== "let" then do
        if kind \== "const" then do
          if kind \== "class" then do
            if globalObject~jsHasOwn(name) then globalObject~jsSet(name, value)
          end
        end
      end
    end
    return value
  end
  if env~isStrict then self~throwReferenceError(name" is not defined")
  /* sloppy mode: assignment to undeclared name creates a
     configurable property of the global object */
  globalEnv~declare(name, value, "bare")
  globalObject~jsSet(name, value)
  return value

::method evalAssign unguarded
  use strict arg node, env
  op = node["op"]
  target = node["target"]
  /* the object and the key of a member come first and once, then the right
     side: (t = o).a = t.b sees the new t, and a[i++] += 1 moves i by one */
  member = 0
  if target["kind"] == "member" then if target["object"]["kind"] \== "super" then do
    member = 1
    obj = self~evalExpr(target["object"], env)
    key = self~memberKey(target, env)
  end
  if op == "=" then do
    value = self~evalExpr(node["value"], env)
    if left(target["kind"], 7) = "pattern" then do
      self~bindPattern(target, value, env, "assign", "")
      return value
    end
  end
  else if op == "&&=" then do
    if member then current = self~memberValue(obj, key, env)
    else current = self~evalExpr(target, env)
    if \.JSConvert~truthy(current) then return current
    value = self~evalExpr(node["value"], env)
  end
  else if op == "||=" then do
    if member then current = self~memberValue(obj, key, env)
    else current = self~evalExpr(target, env)
    if .JSConvert~truthy(current) then return current
    value = self~evalExpr(node["value"], env)
  end
  else if op == "??=" then do
    if member then current = self~memberValue(obj, key, env)
    else current = self~evalExpr(target, env)
    if \current~isA(.JSNull) then do
      if \current~isA(.JSUndefined) then return current
    end
    value = self~evalExpr(node["value"], env)
  end
  else do
    if member then current = self~memberValue(obj, key, env)
    else current = self~evalExpr(target, env)
    right = self~evalExpr(node["value"], env)
    baseOp = left(op, length(op) - 1)
    value = self~applyBinary(baseOp, current, right)
  end
  if target["kind"] == "ident" then do
    return self~assignName(env, target["name"], value)
  end
  if target["kind"] == "member" then do
    if target["object"]["kind"] == "super" then do
      key = self~memberKey(target, env)
      home = env~get("[[HomeObject]]")
      if home~identityHash == .nil~identityHash then self~throwReferenceError("super is not available here")
      protoObj = home~getProto
      if protoObj~isObject then protoObj~jsSet(key, value, env~getThis)
      return value
    end
    if \key~isA(.JSSymbol) then do
      if left(key, 1) == "00"x then return self~privateMemberSet(obj, key, value, env)
    end
    return self~memberSet(obj, key, value, env~isStrict)
  end
  self~throwReferenceError("Invalid left-hand side in assignment")

::method memberValue unguarded
  use strict arg obj, key, env
  if \key~isA(.JSSymbol) then ,
    if left(key, 1) == "00"x then return self~privateMemberGet(obj, key, env)
  return self~memberGet(obj, key)

/* Two numbers, neither NaN nor infinite, and no question about the sign of a
   zero: most of the arithmetic of a page. .nil: the general way decides. */
::method plainMath unguarded
  expose yes no
  use strict arg op, left, right
  x = left~value
  y = right~value
  if \datatype(x, "N") | \datatype(y, "N") then return .nil
  numeric digits 17
  select case op
    when "+" then do
      if x = 0 then do
        if y = 0 then return .nil
        return right
      end
      if y = 0 then return left
      r = x + y
      if length(r) > 15 then return .JSNumber~of(.JSConvert~large(op, x, y))
      return .JSNumber~of(r)
    end
    when "-" then do
      if y = 0 then do
        if x = 0 then return .nil
        return left
      end
      r = x - y
      if length(r) > 15 then return .JSNumber~of(.JSConvert~large(op, x, y))
      return .JSNumber~of(r)
    end
    when "===", "==" then t = x = y
    when "!==", "!=" then t = x \= y
    when "<" then t = x < y
    when ">" then t = x > y
    when "<=" then t = x <= y
    when ">=" then t = x >= y
    when "*" then do
      if x = 0 | y = 0 then return .nil
      r = x * y
      if abs(r) > 9007199254740992 then return .JSNumber~new(.JSConvert~large(op, x, y))
      return .JSNumber~of(r)
    end
    when "/" then do
      if x = 0 | y = 0 then return .nil
      r = x / y
      if abs(r) > 9007199254740992 then return .JSNumber~new(.JSConvert~large(op, x, y))
      return .JSNumber~of(r)
    end
    when "%" then do
      if x <= 0 | y <= 0 then return .nil
      if x > 9007199254740992 | length(trunc(x / y)) > 15 then return .JSNumber~of(.JSConvert~remainder(x, y))
      return .JSNumber~of(x - trunc(x / y) * y)
    end
    otherwise return .nil
  end
  if \var("yes") then do
    yes = .JSBoolean~true
    no = .JSBoolean~false
  end
  if t then return yes
  return no

::method applyBinary unguarded
  use strict arg op, left, right
  if left~isA(.JSNumber) then if right~isA(.JSNumber) then do
    v = self~plainMath(op, left, right)
    if v~identityHash \== .nil~identityHash then return v
  end
  select
    when op == "+" then return left + right
    when op == "-" then return left - right
    when op == "*" then return left * right
    when op == "/" then return left / right
    when op == "%" then return left % right
    when op == "**" then return left ** right
    when op == "&" then return self~bitwise(op, left, right)
    when op == "|" then return self~bitwise(op, left, right)
    when op == "^" then return self~bitwise(op, left, right)
    when op == "<<" then return self~bitwise(op, left, right)
    when op == ">>" then return self~bitwise(op, left, right)
    when op == ">>>" then return self~bitwise(op, left, right)
    otherwise do
      raised = .array~of("Rexxmas: unknown compound operator "op)
      raise syntax 93.900 additional (raised)
    end
  end

::method evalUpdate unguarded
  use strict arg node, env
  target = node["target"]
  member = 0                       /* its object and key once: a[i++]++ */
  if target["kind"] == "member" then if target["object"]["kind"] \== "super" then do
    member = 1
    obj = self~evalExpr(target["object"], env)
    key = self~memberKey(target, env)
    current = self~memberValue(obj, key, env)
  end
  else current = self~evalExpr(target, env)
  else current = self~evalExpr(target, env)
  if target["kind"] == "ident" then if current~isA(.JSNumber) then do
    x = current~value                  /* i++ */
    if length(x) < 16 then if datatype(x, "W") then do
      if node["op"] == "++" then newVal = .JSNumber~of(x + 1)
      else newVal = .JSNumber~of(x - 1)
      if length(newVal~value) < 16 then do
        self~assignName(env, target["name"], newVal)
        if node["prefix"] then return newVal
        return current
      end
    end
  end
  if current~isA(.JSBigInt) then do
    if node["op"] = "++" then newVal = .JSBigInt~new(.JSConvert~bigIntOp("+", current~value, "1"))
    else newVal = .JSBigInt~new(.JSConvert~bigIntOp("-", current~value, "1"))
    oldVal = current
  end
  else do
    oldNum = .JSConvert~toNumber(current)
    if node["op"] = "++" then newVal = .JSNumber~new(.JSConvert~numericAdd(oldNum, 1))
    else newVal = .JSNumber~new(.JSConvert~numericAdd(oldNum, -1))
    if current~isA(.JSNumber) then oldVal = current
    else oldVal = .JSNumber~new(oldNum)
  end
  if target["kind"] == "ident" then self~assignName(env, target["name"], newVal)
  else if target["kind"] == "member" then do
    if \member then do
      obj = self~evalExpr(target["object"], env)
      key = self~memberKey(target, env)
    end
    if \key~isA(.JSSymbol) then do
      if left(key, 1) == "00"x then self~privateMemberSet(obj, key, newVal, env)
      else self~memberSet(obj, key, newVal, env~isStrict)
    end
    else self~memberSet(obj, key, newVal, env~isStrict)
  end
  else self~throwReferenceError("Invalid left-hand side in update")
  if node["prefix"] then return newVal
  return oldVal

/* ---- functions and construction ---- */

/* Functions of the program with one of these names are not made: value
   stands for them wherever they are written. standInUses answers a table:
   name, how often. For a host that puts parts of a program out of action. */
::method setStandIns unguarded
  expose standIns standInUses
  use strict arg names, value
  standIns = .directory~new
  standInUses = .directory~new
  do n over names
    standIns[n] = value
    standInUses[n] = 0
  end
  if names~items = 0 then standIns = .nil
::method standInUses unguarded
  expose standInUses
  if \var("standInUses") then return .directory~new
  return standInUses
/* the names of the program and what it put on the global object */
::method globalNames unguarded
  expose globalEnv globalObject
  out = .set~new
  do n over globalObject~jsKeys
    out~put(n~string)
  end
  do n over globalEnv~ownNames
    out~put(n)
  end
  return out

::method makeFunction unguarded
  expose protos poison standIns standInUses
  use strict arg node, env
  if \var("standIns") then standIns = .nil
  if standIns~identityHash \== .nil~identityHash then if node["name"]~isA(.String) then if standIns~hasIndex(node["name"]) then do
    standInUses[node["name"]] = standInUses[node["name"]] + 1
    return standIns[node["name"]]
  end
  name = node["name"]
  if node["given"]~isA(.String) then name = node["given"]
  home = .nil
  if node["arrow"] then home = env~get("[[HomeObject]]")
  bane = .nil
  if node["strict"] == 1 then do
    if \var("poison") then poison = self~makeNative("poison", "poison", 0)
    bane = poison
  end
  above = protos["Function"]
  if node["async"] == 1 then do
    if node["generator"] == 1 then above = protos["AsyncGeneratorFunction"]
    else above = protos["AsyncFunction"]
  end
  else if node["generator"] == 1 then above = protos["GeneratorFunction"]
  fn = .JSFunction~new(.array~of(node, env, name, home, above, protos["Object"], bane))
  if node["generator"] then do
    if node["async"] then do
      genProto = .JSObject~new(protos["AsyncGenerator"], "AsyncGenerator")
    end
    else genProto = .JSObject~new(protos["Generator"], "Generator")
    dummy = fn~defineData("prototype", genProto, 1, 0, 1)
  end
  return fn

::method evalClass unguarded
  expose protos
  use strict arg node, outer
  /* the text of a class has a scope of its own, for its name and the # names */
  env = .JSEnv~new(outer, outer~functionEnv)
  env~setStrict(1)
  className = node["name"]
  named = className~isA(.String)
  if named then named = className \== ""
  if named then env~declare(className, .JSTdz~new, "const")
  else if node["given"]~isA(.String) then className = node["given"]
  else className = ""
  hasSuper = node["super"]~identityHash \== .nil~identityHash
  superCtor = .nil
  superProto = .nil
  if hasSuper then do
    superCtor = self~evalExpr(node["super"], env)
    if superCtor~isA(.JSNull) then superCtor = .nil
    else do
      if \self~isConstructor(superCtor) then self~throwTypeError("Class extends value is not a constructor")
      superProto = superCtor~jsGet("prototype")
    end
  end
  ctorNode = .nil
  privateId = self~nextPrivateId
  instanceBrands = .array~new
  do m over node["methods"]
    if m["name"] == "constructor" then if m["kind"] == "method" then if \m["static"] then if m["keyExpr"]~identityHash == .nil~identityHash then ctorNode = m["func"]
    if \m["private"] then iterate
    entry = env~getOwn(m["name"])
    if entry~identityHash == .nil~identityHash then do
      entry = .directory~new
      entry["name"] = m["name"]
      entry["store"] = "[[Private:"privateId":"m["name"]"]]"
      entry["kind"] = m["kind"]
      env~declare(m["name"], entry)
      if m["kind"] \== "field" then if \m["static"] then instanceBrands~append(entry["store"])
    end
  end
  if ctorNode~identityHash \== .nil~identityHash then do
    ctorNode["given"] = className
    ctor = self~makeFunction(ctorNode, env)
  end
  else ctor = self~makeNative(className, "class.ctor", 0, 1)
  ctor~setInClass
  home = ctor~jsGet("prototype")
  instanceFields = .array~new
  ctor~defineHidden("[[ClassFields]]", instanceFields)
  ctor~defineHidden("[[ClassBrands]]", instanceBrands)
  ctor~defineHidden("[[Derived]]", hasSuper)
  if hasSuper then do
    if superCtor~identityHash \== .nil~identityHash then ctor~setProto(superCtor)
    if superProto~identityHash == .nil~identityHash then home~setProto(.nil)
    else if superProto~isObject then home~setProto(superProto)
  end
  dummy = ctor~setHomeObject(home)
  later = .array~new                         /* static fields and blocks, in their order */
  do m over node["methods"]
    if m["func"]~identityHash \== .nil~identityHash then if m["func"]~identityHash == ctorNode~identityHash then iterate
    if m["keyExpr"]~identityHash \== .nil~identityHash then do
      mKey = self~propertyKey(self~evalExpr(m["keyExpr"], env))
    end
    else mKey = m["name"]
    if m["static"] then target = ctor
    else target = home
    if m["kind"] == "field" then do
      field = .directory~new
      field["name"] = mKey
      field["private"] = m["private"]
      if m["private"] then field["store"] = env~getOwn(mKey)["store"]
      field["init"] = m["init"]
      field["env"] = env
      field["home"] = target
      if m["static"] then later~append(field)
      else instanceFields~append(field)
      iterate
    end
    fn = self~makeFunction(m["func"], env)
    dummy = fn~setHomeObject(target)
    if m["kind"] == "block" then do
      later~append(fn)
      iterate
    end
    if m["private"] then do
      entry = env~getOwn(mKey)
      entry[m["kind"]] = fn
      if m["static"] then ctor~defineHidden(entry["store"], .JSBoolean~true)
      iterate
    end
    if m["keyExpr"]~identityHash \== .nil~identityHash then if \mKey~isA(.JSSymbol) then dummy = fn~defineData("name", .JSString~new(mKey), 0, 0, 1)
    if m["kind"] == "get" then dummy = target~defineAccessor(mKey, fn, .nil, 0, 1)
    else if m["kind"] == "set" then dummy = target~defineAccessor(mKey, .nil, fn, 0, 1)
    else dummy = target~defineData(mKey, fn, 1, 0, 1)
  end
  if named then env~declare(className, ctor, "const")
  do item over later
    if item~isA(.JSFunction) then dummy = self~callFunction(item, ctor, .array~new)
    else self~initField(item, ctor)
  end
  return ctor

::method callFunction unguarded
  expose securityManager
  use arg func, thisVal, args, securityChecked = 0
  if \func~isA(.JSFunction) then self~throwTypeError("value is not a function")
  if \securityChecked then do
    if securityManager~identityHash \== .nil~identityHash then do
      decision = self~securityExamine(func, thisVal, "callFunction")
      if decision["action"] = "stub" then return securityManager~stubValueOrUndefined
    end
  end
  plan = func~plan
  if \plan[1] then return self~executeFunctionBody(func, thisVal, args, .nil, .nil, plan)
  if func~isA(.JSProxy) then return func~proxyApply(self, thisVal, args)
  if func~nativeName~identityHash \== .nil~identityHash then do
    return self~callNative(func, thisVal, args, 0)
  end
  if func~isGenerator then do
    if func~isAsync then return self~createAsyncGenerator(func, thisVal, args)
    return self~createGenerator(func, thisVal, args)
  end
  if func~isAsync then return self~startAsync(func, thisVal, args)
  if func~inClass then self~throwTypeError("Class constructor "func~fname" cannot be invoked without 'new'")
  return self~executeFunctionBody(func, thisVal, args, .nil)

/* The depth of JS calls, held to the security manager's depthLimit. */
::method executeFunctionBody unguarded
  expose securityManager callDepth
  use arg func, thisVal, args, state = .nil, newTarget = .nil, plan = .nil
  if plan~identityHash == .nil~identityHash then plan = func~plan
  limit = 0
  if securityManager~identityHash \== .nil~identityHash then limit = securityManager~depthLimit
  if limit = 0 then return self~executeFunctionBodyInner(func, thisVal, args, state, newTarget, plan)
  if \var("callDepth") then callDepth = 0
  savedDepth = callDepth
  if savedDepth >= limit then self~throwRangeError("Maximum call stack size exceeded")
  callDepth = savedDepth + 1
  signal on syntax name unwinding
  out = self~executeFunctionBodyInner(func, thisVal, args, state, newTarget, plan)
  callDepth = savedDepth
  return out
  unwinding:
  callDepth = savedDepth
  raise propagate

::method executeFunctionBodyInner unguarded
  expose globalObject
  use arg func, thisVal, args, state = .nil, newTarget = .nil, plan = .nil
  if plan~identityHash == .nil~identityHash then plan = func~plan
  callEnv = .JSEnv~new(plan[2])
  /* an arrow has no "this" of its own: it is looked up around it, when asked */
  if \plan[3] then do
    if \plan[4] then do
      if thisVal~isA(.JSUndefined) then thisVal = self~globalThisValue
      else if thisVal~isA(.JSNull) then thisVal = self~globalThisValue
      if \thisVal~isObject then if \thisVal~isA(.JSTdz) then thisVal = .JSBuiltins~wrapPrimitive(self, thisVal)
    end
    callEnv~setThis(thisVal)
  end
  if plan[4] then callEnv~setStrict(1)
  if plan[5]~identityHash \== .nil~identityHash then callEnv~declare(plan[5], func, "function")
  if plan[6]~identityHash \== .nil~identityHash then callEnv~declare("[[HomeObject]]", plan[6])
  building = newTarget~identityHash \== .nil~identityHash
  if building then do
    callEnv~declare("[[NewTarget]]", newTarget)
    callEnv~declare("[[Active]]", func)
  end
  if state~identityHash \== .nil~identityHash then do
    if state["kind"] == "generator" then callEnv~declare("[[GenState]]", state)
    else if state["kind"] == "asyncgen" then do
      callEnv~declare("[[GenState]]", state)
      callEnv~declare("[[AsyncState]]", state)
    end
    else callEnv~declare("[[AsyncState]]", state)
  end
  params = plan[7]
  if plan[12]~identityHash \== .nil~identityHash then callEnv~bindParams(params, args, plan[12])
  else do
    defaults = plan[8]
    do i = 1 to params~items
      if i <= args~items then argVal = args[i]
      else argVal = .JSUndefined~instance
      if argVal~isA(.JSUndefined) then do
        if defaults~identityHash \== .nil~identityHash then do
          if defaults[i]~identityHash \== .nil~identityHash then argVal = self~evalExpr(defaults[i], callEnv)
        end
      end
      pat = params[i]
      if pat~isA(.Directory) then self~bindPattern(pat, argVal, callEnv, "declare", "param")
      else callEnv~declare(pat, argVal, "param")
    end
    restName = plan[9]
    if restName~identityHash \== .nil~identityHash then do
      restElems = .array~new
      do i = params~items + 1 to args~items
        restElems~append(args[i])
      end
      restVal = self~makeArray(restElems)
      if restName~isA(.Directory) then self~bindPattern(restName, restVal, callEnv, "declare", "param")
      else callEnv~declare(restName, restVal, "param")
    end
  end
  body = plan[10]
  if plan[11] then do
    if \plan[3] then if body["arguments"] \== 0 then callEnv~declare("arguments", self~makeArray(args), "var")
    return self~evalExpr(body, callEnv)
  end
  if body~hasIndex("later") then self~finishBody(body)
  if \plan[3] then if body["arguments"] \== 0 then callEnv~declare("arguments", self~makeArray(args), "var")
  self~hoistFunctionScope(body["body"], callEnv, body)
  comp = self~execBlock(body, callEnv, 0)
  if \building then do
    if comp["type"] == "return" then return comp["value"]
    return .JSUndefined~instance
  end
  if comp["type"] == "return" then if comp["value"]~isObject then return comp["value"]
  made = callEnv~getThis                     /* what super() made, in a class with one above it */
  if made~isA(.JSTdz) then self~throwReferenceError("Must call super constructor in derived class before accessing 'this' or returning from derived constructor")
  return made

::method finishBody private unguarded
  expose securityManager
  use strict arg body
  numeric digits 17
  watched = securityManager~identityHash \== .nil~identityHash
  if watched then began = securityManager~nowSeconds
  signal on syntax name wrong
  startedAt = .DateTime~new
  dummy = .JSParser~finish(body)
  .JSInterpreter~readingTook(startedAt)
  if watched then securityManager~giveBack(securityManager~nowSeconds - began)
  return
  wrong:
  text = condition("O")["MESSAGE"]
  if text~pos("SyntaxError: ") > 0 then text = text~substr(text~pos("SyntaxError: ") + 13)
  self~throwError("SyntaxError", text)

/* new func(args). newTarget is what stood after "new": its prototype is that of
   the object, also when a class far above it makes the object. */
::method construct unguarded
  expose protos
  use strict arg func, args, newTarget = .nil
  if \func~isA(.JSFunction) then self~throwTypeError("value is not a constructor")
  if newTarget~identityHash == .nil~identityHash then newTarget = func
  if func~isA(.JSProxy) then return func~proxyConstruct(self, args, newTarget)
  if \func~constructable then do
    self~throwTypeError(func~fname" is not a constructor")
  end
  native = func~nativeName
  isNative = native~identityHash \== .nil~identityHash
  if isNative then if native \== "class.ctor" then do
    if newTarget~identityHash == func~identityHash then return self~callNative(func, .JSUndefined~instance, args, 1)
    if native == "Object" then made = .JSObject~new(protos["Object"], "Object")
    else made = self~callNative(func, .JSUndefined~instance, args, 1)
    protoObj = newTarget~jsGet("prototype")
    if protoObj~isObject then if made~isObject then made~setProto(protoObj)
    return made
  end
  derived = 0
  if func~inClass then derived = func~jsGetOwn("[[Derived]]")
  if derived then do
    if \isNative then return self~executeFunctionBody(func, .JSTdz~new, args, .nil, newTarget)
    above = func~getProto                    /* constructor(...args) { super(...args); } */
    if \self~isConstructor(above) then self~throwTypeError("Super constructor is not a constructor")
    made = self~construct(above, args, newTarget)
    self~initClassFields(func, made)
    return made
  end
  protoObj = newTarget~jsGet("prototype")
  if \protoObj~isObject then protoObj = protos["Object"]
  made = .JSObject~new(protoObj, "Object")
  if func~inClass then self~initClassFields(func, made)
  if isNative then return made
  return self~executeFunctionBody(func, made, args, .nil, newTarget)

::method initClassFields unguarded
  use strict arg func, obj
  fields = func~jsGetOwn("[[ClassFields]]")
  if fields~identityHash == .nil~identityHash then return self
  do brand over func~jsGetOwn("[[ClassBrands]]")
    obj~defineHidden(brand, .JSBoolean~true)
  end
  do field over fields
    self~initField(field, obj)
  end
  return self

::method initField private unguarded
  use strict arg field, obj
  value = .JSUndefined~instance
  if field["init"]~identityHash \== .nil~identityHash then do
    fieldEnv = .JSEnv~new(field["env"])      /* here "this" is the object */
    fieldEnv~setThis(obj)
    fieldEnv~declare("[[HomeObject]]", field["home"])
    value = self~evalExpr(field["init"], fieldEnv)
  end
  if field["private"] then obj~defineHidden(field["store"], value)
  else dummy = obj~defineData(field["name"], value, 1, 1, 1)

/* Letters beyond ASCII take several bytes, and the functions that know about
   them are written in JavaScript. Almost all text of a script is plain ASCII,
   and there one byte is one letter: ooRexx does that at once. */
::method quickenText unguarded
  expose protos slowText
  slowText = .directory~new
  proto = protos["String"]
  do name over .array~of("toLowerCase", "toUpperCase", "slice", "at", "codePointAt", "padStart", "padEnd", "normalize", "isWellFormed", "toWellFormed")
    slow = proto~jsGet(name)
    if \slow~isA(.JSFunction) then iterate
    slowText[name] = slow
    proto~defineHidden(name, self~makeNative(name, "text."name, slow~jsGet("length")~value))
  end
  return self

::method textMethod unguarded
  expose slowText
  use strict arg name, thisVal, args
  plain = 0
  if thisVal~isA(.JSString) then plain = verify(thisVal~value, xrange("00"x, "7f"x)) = 0
  if plain then if args~items > 1 then if args[2]~isA(.JSString) then plain = verify(args[2]~value, xrange("00"x, "7f"x)) = 0
  if \plain then return self~callFunction(slowText[name], thisVal, args, 1)
  if wordpos(name, "normalize toWellFormed") > 0 & args~items = 0 then return thisVal
  if name == "isWellFormed" then return .JSBoolean~true
  if name == "normalize" then return self~callFunction(slowText[name], thisVal, args, 1)      /* a bad form is an error */
  if name == "codePointAt" then do
    code = .JSBuiltins~stringMethod("String.prototype.charCodeAt", self, thisVal, args)
    if code~value == "NaN" then return .JSUndefined~instance
    return code
  end
  return .JSBuiltins~stringMethod("String.prototype."name, self, thisVal, args)

::method callNative unguarded
  use strict arg func, thisVal, args, isNew
  if func~nativeName = "host.call" then do
    wrapper = func~jsGetOwn("[[host]]")
    key = func~jsGetOwn("[[hostKey]]")~value
    /* a page can write these two properties: check them again at the call */
    if \wrapper~isA(.JSHostObject) then self~throwTypeError("Illegal invocation")
    if \key~isA(.String) then self~throwTypeError("Illegal invocation")
    if \wrapper~hostMethodVisible(key) then self~throwTypeError("Illegal invocation")
    /* f.call(other): the function belongs to every object that has it */
    if thisVal~isA(.JSHostObject) then if thisVal~identityHash \== wrapper~identityHash then if thisVal~hostMethodVisible(key) then wrapper = thisVal
    host = wrapper~hostObject
    rexxArgs = .array~new
    do a over args
      rexxArgs~append(.JSConvert~toRexx(a))
    end
    out = host~sendWith(key, rexxArgs)
    if out~identityHash == .nil~identityHash then return .JSUndefined~instance
    return wrapper~hostValue(key, out)
  end
  if left(func~nativeName, 5) == "text." then return self~textMethod(substr(func~nativeName, 6), thisVal, args)
  if func~nativeName == "class.ctor" then self~throwTypeError("Class constructor "func~fname" cannot be invoked without 'new'")
  if left(func~nativeName, 7) = "module." then do
    return self~moduleNative(func~nativeName, thisVal, args, func)
  end
  if left(func~nativeName, 9) = "asyncgen." then do
    return self~asyncGenNative(func~nativeName, thisVal, args, func)
  end
  return .JSBuiltins~callNative(func~nativeName, self, thisVal, args, isNew, func)

/* ---- ToPrimitive with JS valueOf/toString ---- */

::method toPrimitive unguarded
  use strict arg v, hint
  if \v~isObject then return v
  exotic = v~jsGet(.JSSymbol~wellKnown("toPrimitive"))
  if exotic~isA(.JSFunction) then do
    out = self~callFunction(exotic, v, .array~of(.JSString~new(hint)))
    if out~isObject then self~throwTypeError("Cannot convert object to primitive value")
    return out
  end
  if \exotic~isA(.JSUndefined) then do
    if \exotic~isA(.JSNull) then self~throwTypeError("Symbol.toPrimitive is not callable")
  end
  prim = v~jsGetOwn("[[PrimitiveValue]]")
  if prim~identityHash \== .nil~identityHash then return prim
  if hint = "string" then order = .array~of("toString", "valueOf")
  else order = .array~of("valueOf", "toString")
  do methodName over order
    fn = v~jsGet(methodName)
    if fn~isA(.JSFunction) then do
      out = self~callMethod(v, methodName, fn, .array~new)
      if \out~isObject then return out
    end
  end
  self~throwTypeError("Cannot convert object to primitive value")


/* ---- event loop, microtasks, timers ----
   One JS thread of control runs at a time. Promise reactions and
   queueMicrotask callbacks are microtasks, drained after the
   script and between timer callbacks. Timers run on a virtual
   clock by default (deterministic; auto-advances to the next due
   timer when draining), in manual mode only via advanceTime, or
   in real time for the runner. */

::method setLoopMode unguarded
  expose loopMode
  use strict arg mode
  loopMode = mode
  return self

::method loopMode unguarded
  expose loopMode
  return loopMode

/* How many milliseconds of work are one millisecond of performance.now(). 1: the
   real clock, and timers do not move it. A script that works in slices of 5 ms and
   then hands over (React does) is made for an engine that does much in 5 ms. */
::method pageClockRate unguarded
  expose pageClockRate
  if \var("pageClockRate") then return 1
  return pageClockRate
::method "pageClockRate=" unguarded
  expose pageClockRate
  use strict arg rate
  if \datatype(rate, "N") then do; raised = .array~of("the page clock's rate is a number from 1"); raise syntax 93.900 additional (raised); end
  if rate < 1 then do; raised = .array~of("the page clock's rate is a number from 1"); raise syntax 93.900 additional (raised); end
  pageClockRate = rate
::method virtualNow unguarded
  expose virtualNow
  return virtualNow

::method queueMicrotaskJob unguarded
  expose microtasks
  use strict arg job
  microtasks~append(job)
  return self

::method queueCallback unguarded
  use strict arg fn, thisVal, args
  job = .directory~new
  job["kind"] = "callback"
  job["fn"] = fn
  job["this"] = thisVal
  job["args"] = args
  return self~queueMicrotaskJob(job)

::method runMicrotasks unguarded
  expose microtasks
  guardCount = 0
  do while microtasks~items > 0
    guardCount = guardCount + 1
    if guardCount > 100000 then do
      raised = .array~of("RangeError: microtask queue did not drain")
      raise syntax 93.900 additional (raised)
    end
    job = microtasks[1]
    microtasks~delete(1)
    self~runJob(job)
  end
  return self

/* One task of a page: a timer or a microtask. With a host that wants to know of it
   (taskFailed), one that fails does not stop the others, as in a browser. A limit of the
   security manager stops all of them as before. */
::method "failedTasks=" unguarded
  expose failedTasks
  use strict arg failedTasks
::method failedTasks unguarded
  expose failedTasks
  if \var("failedTasks") then return .nil
  return failedTasks
::method runTask unguarded
  use strict arg fn, thisValue, args
  host = self~failedTasks
  if host~identityHash == .nil~identityHash then do
    self~callFunction(fn, thisValue, args)
    return
  end
  signal on syntax name failed
  self~callFunction(fn, thisValue, args)
  return
  failed:
  cond = condition("O")
  if self~scriptsStopped then raise propagate
  host~taskFailed(cond)
/* Promises rejected since the last time with nobody to hear it: array of promise and reason.
   Those that are settled are not kept any longer. */
::method freshRejections unguarded
  expose allPromises
  out = .array~new
  kept = .array~new
  do p over allPromises
    state = p~jsGetOwn("[[PromiseState]]")~value
    if state == "pending" then kept~append(p)
    else if state == "rejected" then if \p~jsGetOwn("[[PromiseHandled]]")~value then out~append(.array~of(p, p~jsGetOwn("[[PromiseResult]]")))
  end
  allPromises = kept
  return out
::method runJob unguarded
  use strict arg job
  if job["kind"] == "callback" then do
    self~runTask(job["fn"], job["this"], job["args"])
    return self
  end
  if job["kind"] == "reaction" then do
    self~runReaction(job["promise"], job["reaction"])
    return self
  end
  if job["kind"] == "thenable" then do
    self~assimilateThenable(job["promise"], job["thenable"], job["thenFn"])
    return self
  end
  if job["kind"] == "moduleImport" then do
    self~runDynamicImportJob(job)
    return self
  end
  return self

::method scheduleTimer unguarded
  expose timers nextTimerId virtualNow loopMode
  use strict arg callback, delayMs, args, isInterval
  nextTimerId = nextTimerId + 1
  t = .directory~new
  t["id"] = nextTimerId
  if loopMode = "real" then t["due"] = self~realNowMs + delayMs
  else t["due"] = virtualNow + delayMs
  t["interval"] = 0
  if isInterval then t["interval"] = max(delayMs, 1)
  t["callback"] = callback
  t["args"] = args
  t["cleared"] = 0
  timers~append(t)
  return nextTimerId

::method clearTimer unguarded
  expose timers
  use strict arg id
  do t over timers
    if t["id"] = id then t["cleared"] = 1
  end
  return self

::method realNowMs unguarded
  numeric digits 17
  parse value date("B") with days
  t = time("L")
  parse var t hh ":" mm ":" ss "." frac
  return ((days * 24 + hh) * 60 + mm) * 60000 + ss * 1000 + left(frac"000", 3)

::method pendingTimerCount unguarded
  expose timers
  n = 0
  do t over timers
    if \t["cleared"] then n = n + 1
  end
  return n

::method clearTimers unguarded
  expose timers
  timers = .array~new
  return self

::method timeUsed unguarded
  expose securityManager
  use strict arg seconds
  if seconds = 0 then return 0
  if securityManager~identityHash == .nil~identityHash then return 0
  return securityManager~windowSeconds >= seconds

::method fireDueTimers unguarded
  expose timers virtualNow loopMode
  use strict arg seconds = 0              /* no new task after that many, 0: no such limit */
  if loopMode = "real" then nowMs = self~realNowMs
  else nowMs = virtualNow
  due = .array~new
  do t over timers
    if \t["cleared"] then do
      if t["due"] <= nowMs then due~append(t)
    end
  end
  /* insertion order by due then id: simple selection passes */
  fired = 0
  do while due~items > 0
    if self~timeUsed(seconds) then leave
    bestIdx = 1
    do i = 2 to due~items
      if due[i]["due"] < due[bestIdx]["due"] then bestIdx = i
      else if due[i]["due"] = due[bestIdx]["due"] then do
        if due[i]["id"] < due[bestIdx]["id"] then bestIdx = i
      end
    end
    t = due[bestIdx]
    due~delete(bestIdx)
    if t["cleared"] then iterate
    if t["interval"] > 0 then t["due"] = t["due"] + t["interval"]
    else t["cleared"] = 1
    fired = fired + 1
    self~runTask(t["callback"], self~globalThisValue, t["args"])
    self~runMicrotasks
  end
  /* prune cleared one-shots */
  kept = .array~new
  do t over timers
    if \t["cleared"] then kept~append(t)
  end
  timers = kept
  return fired

::method advanceTime unguarded
  expose virtualNow
  use strict arg ms
  virtualNow = virtualNow + ms
  self~runMicrotasks
  self~fireDueTimers
  self~runMicrotasks
  return virtualNow

::method drainEventLoop unguarded
  expose timers virtualNow loopMode
  /* pageTime: timers that are due after that many milliseconds of the page's time wait
     for the next drain. Without it a script that polls has thousands of turns at once */
  use strict arg seconds = 0, pageTime = 0
  self~runMicrotasks
  firings = 0
  until = virtualNow + pageTime
  do forever
    if self~pendingTimerCount = 0 then leave
    if loopMode = "manual" then leave
    if firings > 10000 then leave
    if self~timeUsed(seconds) then leave
    if self~scriptsStopped then do
      timers = .array~new              /* what was stopped does not start again */
      leave
    end
    nextDue = .nil
    do t over timers
      if \t["cleared"] then do
        if nextDue~identityHash == .nil~identityHash then nextDue = t["due"]
        else if t["due"] < nextDue then nextDue = t["due"]
      end
    end
    if loopMode = "real" then do
      waitMs = nextDue - self~realNowMs
      if waitMs > 0 then call syssleep waitMs / 1000
    end
    else do
      if pageTime > 0 & nextDue > until then do
        virtualNow = until
        leave
      end
      if nextDue > virtualNow then virtualNow = nextDue
    end
    firings = firings + self~fireDueTimers(seconds)
    self~runMicrotasks
  end
  return self

::method unhandledRejections unguarded
  expose allPromises
  out = .array~new
  do p over allPromises
    if p~jsGetOwn("[[PromiseState]]")~value = "rejected" then do
      if \p~jsGetOwn("[[PromiseHandled]]")~value then do
        out~append(p~jsGetOwn("[[PromiseResult]]"))
      end
    end
  end
  return out

/* ---- Promise machinery ---- */

::method makePromise unguarded
  expose protos allPromises
  p = .JSObject~new(protos["Promise"], "Promise")
  p~defineHidden("[[PromiseState]]", .JSString~new("pending"))
  p~defineHidden("[[PromiseResult]]", .JSUndefined~instance)
  p~defineHidden("[[PromiseReactions]]", .array~new)
  p~defineHidden("[[PromiseHandled]]", .JSBoolean~false)
  allPromises~append(p)
  return p

::method isPromise unguarded
  use strict arg v
  if \v~isObject then return 0
  return v~jsGetOwn("[[PromiseState]]")~identityHash \== .nil~identityHash

::method promiseState unguarded
  use strict arg p
  return p~jsGetOwn("[[PromiseState]]")~value

::method settlePromise unguarded
  use strict arg p, state, value
  if self~promiseState(p) \= "pending" then return self
  p~defineHidden("[[PromiseState]]", .JSString~new(state))
  p~defineHidden("[[PromiseResult]]", value)
  reactions = p~jsGetOwn("[[PromiseReactions]]")
  p~defineHidden("[[PromiseReactions]]", .array~new)
  do reaction over reactions
    job = .directory~new
    job["kind"] = "reaction"
    job["promise"] = p
    job["reaction"] = reaction
    self~queueMicrotaskJob(job)
  end
  return self

::method resolvePromise unguarded
  use strict arg p, value
  if self~promiseState(p) \= "pending" then return self
  if value~identityHash == p~identityHash then do
    self~settlePromise(p, "rejected", self~makeError("TypeError", "Chaining cycle detected for promise"))
    return self
  end
  if self~isPromise(value) then do
    /* adopt state via a reaction */
    reaction = .directory~new
    reaction["onFulfilled"] = .nil
    reaction["onRejected"] = .nil
    reaction["derived"] = p
    value~defineHidden("[[PromiseHandled]]", .JSBoolean~true)
    self~attachReaction(value, reaction)
    return self
  end
  if value~isObject then do
    thenFn = .nil
    signal on syntax name thenThrew
    thenFn = self~memberGet(value, "then")
    signal off syntax
    if thenFn~isA(.JSFunction) then do
      job = .directory~new
      job["kind"] = "thenable"
      job["promise"] = p
      job["thenable"] = value
      job["thenFn"] = thenFn
      self~queueMicrotaskJob(job)
      return self
    end
  end
  self~settlePromise(p, "fulfilled", value)
  return self
  thenThrew:
  cond = condition('O')
  errVal = self~extractThrown(cond)
  self~settlePromise(p, "rejected", errVal)
  return self

::method extractThrown unguarded
  use strict arg cond
  additional = cond["ADDITIONAL"]
  if additional~identityHash \== .nil~identityHash then do
    if additional~isA(.Array) then do
      if additional~items = 1 then do
        if additional[1]~isA(.JSValue) then return additional[1]
      end
    end
  end
  return self~makeError("Error", cond["MESSAGE"])

::method rejectPromise unguarded
  use strict arg p, reason
  self~settlePromise(p, "rejected", reason)
  return self

::method attachReaction unguarded
  use strict arg p, reaction
  if self~promiseState(p) = "pending" then do
    reactions = p~jsGetOwn("[[PromiseReactions]]")
    reactions~append(reaction)
  end
  else do
    job = .directory~new
    job["kind"] = "reaction"
    job["promise"] = p
    job["reaction"] = reaction
    self~queueMicrotaskJob(job)
  end
  return self

::method runReaction unguarded
  use strict arg p, reaction
  state = self~promiseState(p)
  value = p~jsGetOwn("[[PromiseResult]]")
  derived = reaction["derived"]
  handler = .nil
  if state = "fulfilled" then handler = reaction["onFulfilled"]
  else handler = reaction["onRejected"]
  if handler~identityHash == .nil~identityHash then do
    if state = "fulfilled" then self~resolvePromise(derived, value)
    else self~rejectPromise(derived, value)
    return self
  end
  signal on syntax name handlerThrew
  out = self~callFunction(handler, .JSUndefined~instance, .array~of(value))
  signal off syntax
  self~resolvePromise(derived, out)
  return self
  handlerThrew:
  cond = condition('O')
  if cond["ADDITIONAL"]~isA(.Array) then do
    if cond["ADDITIONAL"]~items = 1 then do
      if cond["ADDITIONAL"][1]~isA(.JSAbortSignal) then do
        raised = cond["ADDITIONAL"]
        raise syntax 93.900 additional (raised)
      end
    end
  end
  self~rejectPromise(derived, self~extractThrown(cond))
  return self

::method assimilateThenable unguarded
  use strict arg p, thenable, thenFn
  resolveFn = self~makePromiseSettler(p, "resolve")
  rejectFn = self~makePromiseSettler(p, "reject")
  signal on syntax name thenCallThrew
  self~callFunction(thenFn, thenable, .array~of(resolveFn, rejectFn))
  signal off syntax
  return self
  thenCallThrew:
  cond = condition('O')
  self~rejectPromise(p, self~extractThrown(cond))
  return self

::method makePromiseSettler unguarded
  use strict arg p, which
  fn = self~makeNative(which, "promise."which, 1)
  fn~defineHidden("[[Promise]]", p)
  fn~defineHidden("[[AlreadyResolved]]", .JSBoolean~false)
  return fn

::method promiseThen unguarded
  use strict arg p, onFulfilled, onRejected
  derived = self~makePromise
  reaction = .directory~new
  if onFulfilled~isA(.JSFunction) then reaction["onFulfilled"] = onFulfilled
  else reaction["onFulfilled"] = .nil
  if onRejected~isA(.JSFunction) then reaction["onRejected"] = onRejected
  else reaction["onRejected"] = .nil
  reaction["derived"] = derived
  p~defineHidden("[[PromiseHandled]]", .JSBoolean~true)
  self~attachReaction(p, reaction)
  return derived

::method promiseResolveValue unguarded
  use strict arg value
  if self~isPromise(value) then return value
  p = self~makePromise
  self~resolvePromise(p, value)
  return p

/* ---- continuations: generators and async functions ----
   A generator/async body runs on its own ooRexx thread and
   blocks on an EventSemaphore at yield/await; the calling
   thread blocks waiting for the yield/completion handshake.
   Exactly one thread executes JS at a time (cooperative), and
   all engine methods are unguarded so a suspended thread holds
   no ooRexx object locks. dispose() aborts suspended threads
   so the process can exit. */

::method trackContinuation unguarded
  expose liveContinuations
  use strict arg state
  liveContinuations~append(state)
  return self

::method untrackContinuation unguarded
  expose liveContinuations
  use strict arg state
  kept = .array~new
  do st over liveContinuations
    if st~identityHash \== state~identityHash then kept~append(st)
  end
  liveContinuations = kept
  return self

::method dispose unguarded
  expose liveContinuations
  states = liveContinuations
  liveContinuations = .array~new
  do state over states
    if \state["done"] then do
      state["mode"] = "abort"
      state["toMain"]~reset
      state["toThread"]~post
      state["toMain"]~wait
    end
  end
  .JSMethodDispatch~forgetEngine(self)
  do name over .array~of("JSPLATFORM", "JSCOLLECTIONS")
    if .environment~hasIndex(name) then .environment[name]~forgetEngine(self)
  end
  return self

::method newContinuationState unguarded
  use strict arg kind
  state = .directory~new
  state["kind"] = kind
  state["toThread"] = .EventSemaphore~new
  state["toMain"] = .EventSemaphore~new
  state["mode"] = "next"
  state["sendValue"] = .JSUndefined~instance
  state["yieldValue"] = .JSUndefined~instance
  state["outcome"] = .nil
  state["outcomeValue"] = .JSUndefined~instance
  state["done"] = 0
  state["started"] = 0
  return state

::method startContinuationThread unguarded
  use strict arg func, thisVal, args, state
  runner = .JSContinuationThread~new(self, func, thisVal, args, state)
  msg = .Message~new(runner, "run")
  msg~start
  self~trackContinuation(state)
  return state

::method createGenerator unguarded
  expose protos
  use strict arg func, thisVal, args
  gen = .JSObject~new(protos["Generator"], "Generator")
  state = self~newContinuationState("generator")
  state["generator"] = gen
  gen~defineHidden("[[GenState]]", state)
  self~startContinuationThread(func, thisVal, args, state)
  return gen

::method generatorResume unguarded
  use strict arg gen, mode, value
  state = gen~jsGetOwn("[[GenState]]")
  if state~identityHash == .nil~identityHash then do
    self~throwTypeError("Generator method called on incompatible receiver")
  end
  if state["done"] then do
    if mode = "throw" then do
      raised = .array~of(value)
      raise syntax 93.900 additional (raised)
    end
    resObj = self~makeObject
    resObj~jsSet("value", state["outcomeValue"])
    resObj~jsSet("done", .JSBoolean~true)
    return resObj
  end
  state["mode"] = mode
  state["sendValue"] = value
  state["toMain"]~reset
  state["toThread"]~post
  state["toMain"]~wait
  if state["outcome"] = "yield" then do
    resObj = self~makeObject
    resObj~jsSet("value", state["yieldValue"])
    resObj~jsSet("done", .JSBoolean~false)
    return resObj
  end
  /* completed */
  self~untrackContinuation(state)
  if state["outcome"] = "throw" then do
    raised = .array~of(state["outcomeValue"])
    raise syntax 93.900 additional (raised)
  end
  resObj = self~makeObject
  resObj~jsSet("value", state["outcomeValue"])
  resObj~jsSet("done", .JSBoolean~true)
  return resObj

::method yieldValue unguarded
  use strict arg state, value, delegate
  if delegate then do
    if state["kind"] == "asyncgen" then return self~asyncYieldDelegate(state, value)
    return self~yieldDelegate(state, value)
  end
  state["yieldValue"] = value
  state["outcome"] = "yield"
  state["toThread"]~reset
  state["toMain"]~post
  state["toThread"]~wait
  if state["mode"] = "abort" then do
    raised = .array~of(.JSAbortSignal~new)
    raise syntax 93.900 additional (raised)
  end
  if state["mode"] = "throw" then do
    raised = .array~of(state["sendValue"])
    raise syntax 93.900 additional (raised)
  end
  if state["mode"] = "return" then do
    raised = .array~of(.JSGenReturnSignal~new(state["sendValue"]))
    raise syntax 93.900 additional (raised)
  end
  return state["sendValue"]

::method yieldCatching unguarded
  use strict arg state, value
  signal on syntax name caughtYield
  out = .directory~new
  out["status"] = "ok"
  out["value"] = self~yieldValue(state, value, 0)
  return out
  caughtYield:
  cond = condition('O')
  out = .directory~new
  out["status"] = "signal"
  out["error"] = self~extractThrown(cond)
  out["additional"] = cond["ADDITIONAL"]
  return out

::method yieldDelegate unguarded
  use strict arg state, iterable
  iterator = self~getIterator(iterable)
  sendVal = .JSUndefined~instance
  do forever
    step = self~iteratorNext(iterator, sendVal)
    if .JSConvert~truthy(self~memberGet(step, "done")) then do
      return self~memberGet(step, "value")
    end
    res = self~yieldCatching(state, self~memberGet(step, "value"))
    if res["status"] = "ok" then do
      sendVal = res["value"]
      iterate
    end
    thrown = res["error"]
    if thrown~isA(.JSGenReturnSignal) then do
      returnFn = self~memberGet(iterator, "return")
      if returnFn~isA(.JSFunction) then do
        step2 = self~callFunction(returnFn, iterator, .array~of(thrown~signalValue))
        if step2~isObject then do
          if .JSConvert~truthy(self~memberGet(step2, "done")) then do
            raised = .array~of(.JSGenReturnSignal~new(self~memberGet(step2, "value")))
            raise syntax 93.900 additional (raised)
          end
        end
      end
      raised = .array~of(thrown)
      raise syntax 93.900 additional (raised)
    end
    if thrown~isA(.JSAbortSignal) then do
      raised = .array~of(thrown)
      raise syntax 93.900 additional (raised)
    end
    throwFn = self~memberGet(iterator, "throw")
    if throwFn~isA(.JSFunction) then do
      step2 = self~callFunction(throwFn, iterator, .array~of(thrown))
      if step2~isObject then do
        if .JSConvert~truthy(self~memberGet(step2, "done")) then return self~memberGet(step2, "value")
        res2 = self~yieldCatching(state, self~memberGet(step2, "value"))
        if res2["status"] = "ok" then do
          sendVal = res2["value"]
          iterate
        end
        raised = .array~of(res2["error"])
        raise syntax 93.900 additional (raised)
      end
    end
    raised = .array~of(thrown)
    raise syntax 93.900 additional (raised)
  end

::method getIterator unguarded
  use strict arg v
  if v~isObject then do
    iterFn = self~memberGet(v, .JSSymbol~wellKnown("iterator"))
    if iterFn~isA(.JSFunction) then do
      iterator = self~callFunction(iterFn, v, .array~new)
      if iterator~isObject then return iterator
    end
  end
  if v~isA(.JSString) then do
    return .JSBuiltins~makeIterator(self, self~stringCodePointItems(v~value))
  end
  self~throwTypeError(.JSConvert~inspect(v)" is not iterable")

::method iteratorNext unguarded
  use strict arg iterator, sendVal
  nextFn = self~memberGet(iterator, "next")
  if \nextFn~isA(.JSFunction) then self~throwTypeError("iterator.next is not a function")
  step = self~callFunction(nextFn, iterator, .array~of(sendVal))
  if \step~isObject then self~throwTypeError("iterator result is not an object")
  return step

::method startAsync unguarded
  use strict arg func, thisVal, args
  promise = self~makePromise
  state = self~newContinuationState("async")
  state["promise"] = promise
  state["toMain"]~reset
  self~startContinuationThread(func, thisVal, args, state)
  /* run until first await or completion */
  state["toMain"]~wait
  self~finishAsyncStep(state)
  return promise

::method finishAsyncStep unguarded
  use strict arg state
  if state["kind"] == "asyncgen" then do
    self~asyncGenHandleOutcome(state)
    return self
  end
  if state["done"] then do
    self~untrackContinuation(state)
    if state["kind"] == "module" then do
      record = state["moduleRecord"]
      record["env"]~removeBinding("[[AsyncState]]")
      if state["outcome"] = "return" then do
        record["state"] = "evaluated"
        self~resolvePromise(record["promise"], record["namespace"])
      end
      else if state["outcome"] = "throw" then do
        record["state"] = "error"
        record["error"] = state["outcomeValue"]
        self~rejectPromise(record["promise"], state["outcomeValue"])
      end
      else if state["outcome"] = "abort" then do
        record["state"] = "error"
      end
      return self
    end
    if state["outcome"] = "return" then self~resolvePromise(state["promise"], state["outcomeValue"])
    else if state["outcome"] = "throw" then self~rejectPromise(state["promise"], state["outcomeValue"])
  end
  return self

::method awaitValue unguarded
  use strict arg state, value
  promise = self~promiseResolveValue(value)
  reaction = .directory~new
  resumeFn = self~makeNative("resume", "async.resume", 1)
  resumeFn~defineHidden("[[AsyncState]]", state)
  resumeFn~defineHidden("[[ResumeMode]]", .JSString~new("next"))
  throwFn = self~makeNative("resumeThrow", "async.resume", 1)
  throwFn~defineHidden("[[AsyncState]]", state)
  throwFn~defineHidden("[[ResumeMode]]", .JSString~new("throw"))
  reaction["onFulfilled"] = resumeFn
  reaction["onRejected"] = throwFn
  reaction["derived"] = self~makePromise
  promise~defineHidden("[[PromiseHandled]]", .JSBoolean~true)
  self~attachReaction(promise, reaction)
  /* suspend: hand control back to whoever resumed us */
  state["outcome"] = "await"
  state["toThread"]~reset
  state["toMain"]~post
  state["toThread"]~wait
  if state["mode"] = "abort" then do
    raised = .array~of(.JSAbortSignal~new)
    raise syntax 93.900 additional (raised)
  end
  if state["mode"] = "throw" then do
    raised = .array~of(state["sendValue"])
    raise syntax 93.900 additional (raised)
  end
  return state["sendValue"]

::method resumeAsync unguarded
  use strict arg state, mode, value
  if state["done"] then return self
  state["mode"] = mode
  state["sendValue"] = value
  state["toMain"]~reset
  state["toThread"]~post
  state["toMain"]~wait
  self~finishAsyncStep(state)
  return self



/* ---- modules ----
   A module record is a directory {url, source, env, namespace,
   program, state, promise, exports, starExports, deps, imports,
   depBySpec, error}. State: linked -> evaluating -> evaluated,
   or error. Instantiation (parse, collect exports, hoist,
   predeclare TDZ, instantiate dependencies depth-first, bind
   imports) completes for the whole graph before any body runs,
   so circular imports see hoisted function exports and live
   bindings. Imported names are JSImportBinding sentinels in the
   importing env, resolved against the exporting env at read
   time: that is the live-binding mechanism, and namespace
   properties are accessor getters (native "module.get", routed
   in callNative above) doing the same resolution. Evaluation is
   depth-first post-order; a dependency already on the evaluation
   stack (a cycle) is skipped and runs as the ancestor. Module
   bodies run as async continuations, so top-level await works
   and loadModule/runModule/dynamic import() all hand back a
   Promise for the namespace. */

::method resolveBindingValue unguarded
  use strict arg v, name
  if v~isA(.JSTdz) then do
    self~throwReferenceError("Cannot access '"name"' before initialization")
  end
  if v~isA(.JSImportBinding) then do
    return self~exportValue(v~moduleRecord, v~importedName)
  end
  return v

::method exportValue unguarded
  use strict arg record, name
  res = self~resolveExport(record, name, .table~new)
  if res~identityHash == .nil~identityHash then do
    self~throwReferenceError("The requested module '"record["url"]"' does not provide an export named '"name"'")
  end
  if res["ambiguous"] then do
    self~throwReferenceError("The requested module '"record["url"]"' provides an ambiguous export named '"name"'")
  end
  if res["namespace"]~identityHash \== .nil~identityHash then return res["namespace"]
  v = res["env"]~getOwn(res["local"])
  if v~identityHash == .nil~identityHash then do
    self~throwReferenceError("Cannot access '"name"' before initialization")
  end
  return self~resolveBindingValue(v, name)

/* Resolve an export name to {env, local} / {namespace} /
   {ambiguous:1} / .nil. Explicit exports win over export *. */
::method resolveExport unguarded
  use strict arg record, name, seen
  key = record["url"]" "name
  if seen~hasIndex(key) then return .nil
  seen[key] = 1
  exports = record["exports"]
  if exports~hasIndex(name) then do
    entry = exports[name]
    if entry["kind"] == "local" then do
      out = .directory~new
      out["env"] = record["env"]
      out["local"] = entry["local"]
      out["namespace"] = .nil
      out["ambiguous"] = 0
      return out
    end
    if entry["kind"] == "namespace" then do
      out = .directory~new
      out["env"] = .nil
      out["local"] = .nil
      out["namespace"] = entry["target"]["namespace"]
      out["ambiguous"] = 0
      return out
    end
    /* reexport */
    return self~resolveExport(entry["target"], entry["imported"], seen)
  end
  if name = "default" then return .nil
  found = .nil
  do star over record["starExports"]
    res = self~resolveExport(star["target"], name, seen)
    if res~identityHash \== .nil~identityHash then do
      if res["ambiguous"] then return res
      if found~identityHash == .nil~identityHash then found = res
      else do
        same = 0
        if found["namespace"]~identityHash \== .nil~identityHash then do
          if res["namespace"]~identityHash \== .nil~identityHash then do
            if found["namespace"]~identityHash == res["namespace"]~identityHash then same = 1
          end
        end
        else if res["namespace"]~identityHash == .nil~identityHash then do
          if found["env"]~identityHash == res["env"]~identityHash then do
            if found["local"] == res["local"] then same = 1
          end
        end
        if \same then do
          out = .directory~new
          out["env"] = .nil
          out["local"] = .nil
          out["namespace"] = .nil
          out["ambiguous"] = 1
          return out
        end
      end
    end
  end
  return found

::method moduleExportNames unguarded
  use strict arg record, seen
  if seen~hasIndex(record["url"]) then return .array~new
  seen[record["url"]] = 1
  names = .array~new
  have = .table~new
  do name over record["exports"]
    names~append(name)
    have[name] = 1
  end
  do star over record["starExports"]
    do name over self~moduleExportNames(star["target"], seen)
      if name = "default" then iterate
      if have~hasIndex(name) then iterate
      res = self~resolveExport(record, name, .table~new)
      if res~identityHash == .nil~identityHash then iterate
      if res["ambiguous"] then iterate
      names~append(name)
      have[name] = 1
    end
  end
  names~sort
  return names

::method addModuleExport unguarded
  use strict arg record, exported, entry
  if record["exports"]~hasIndex(exported) then do
    self~throwError("SyntaxError", "Duplicate export of '"exported"' in module '"record["url"]"'")
  end
  record["exports"][exported] = entry
  return self

::method localExportEntry unguarded
  use strict arg localName
  entry = .directory~new
  entry["kind"] = "local"
  entry["local"] = localName
  entry["spec"] = .nil
  entry["imported"] = .nil
  entry["target"] = .nil
  return entry

/* Load (instantiate if needed) and evaluate a module by
   specifier. Returns a Promise for its namespace; resolution,
   parse and link failures reject rather than throw. Evaluation
   starts immediately (synchronously until a top-level await);
   dynamic import() defers to a microtask instead. */
::method loadModule unguarded
  use arg spec, referrer = ""
  signal on syntax name loadFailed
  record = self~getOrInstantiateModule(spec, referrer)
  self~startModuleEvaluation(record, .array~new)
  return self~promiseThen(record["promise"], .nil, .nil)
  loadFailed:
  cond = condition('O')
  p = self~makePromise
  self~rejectPromise(p, self~extractThrown(cond))
  return p

/* Evaluate module source under a url (cache key). A url already
   in the cache returns the existing module, unevaluated again.
   Returns a Promise for the namespace. */
::method runModule unguarded
  expose moduleCache moduleCounter
  use arg source, url = ""
  signal on syntax name runFailed
  if url == "" then do
    moduleCounter = moduleCounter + 1
    url = "anonymous-module:"moduleCounter
  end
  if moduleCache~hasIndex(url) then do
    record = moduleCache[url]
  end
  else record = self~createModuleRecord(source, url)
  self~startModuleEvaluation(record, .array~new)
  return self~promiseThen(record["promise"], .nil, .nil)
  runFailed:
  cond = condition('O')
  p = self~makePromise
  self~rejectPromise(p, self~extractThrown(cond))
  return p

::method dynamicImport unguarded
  use arg spec, referrer, importType = ""
  p = self~makePromise
  job = .directory~new
  job["kind"] = "moduleImport"
  job["spec"] = spec
  job["referrer"] = referrer
  job["importType"] = importType
  job["promise"] = p
  self~queueMicrotaskJob(job)
  return p

::method runDynamicImportJob unguarded
  use strict arg job
  signal on syntax name importFailed
  record = self~getOrInstantiateModule(job["spec"], job["referrer"], job["importType"])
  self~startModuleEvaluation(record, .array~new)
  doneFn = self~makeNative("importDone", "module.importDone", 1)
  doneFn~defineHidden("[[OuterPromise]]", job["promise"])
  failFn = self~makeNative("importFailed", "module.importFailed", 1)
  failFn~defineHidden("[[OuterPromise]]", job["promise"])
  self~promiseThen(record["promise"], doneFn, failFn)
  return self
  importFailed:
  cond = condition('O')
  self~rejectPromise(job["promise"], self~extractThrown(cond))
  return self

::method getOrInstantiateModule unguarded
  expose moduleCache
  use arg spec, referrer, importType = ""
  resolved = self~resolveSpecifier(spec, referrer)
  url = resolved["url"]
  cacheKey = url
  if importType \== "" then cacheKey = url"00"x"with:type="importType
  if moduleCache~hasIndex(cacheKey) then return moduleCache[cacheKey]
  return self~createModuleRecord(resolved["source"], url, importType)

::method createModuleRecord unguarded
  expose moduleCache globalEnv
  use arg source, url, importType = ""
  record = .directory~new
  record["url"] = url
  record["importType"] = importType
  record["source"] = source
  record["state"] = "instantiating"
  record["exports"] = .table~new
  record["starExports"] = .array~new
  record["deps"] = .array~new
  record["depBySpec"] = .table~new
  record["imports"] = .array~new
  record["depSpecs"] = .array~new
  record["error"] = .nil
  record["promise"] = self~makePromise
  env = .JSEnv~new(globalEnv)
  env~setThis(.JSUndefined~instance)
  env~setStrict(1)
  env~declare("[[ModuleUrl]]", .JSString~new(url))
  record["env"] = env
  namespace = .JSObject~new(.JSNull~instance, "Module")
  dummy = namespace~defineData(.JSSymbol~wellKnown("toStringTag"), .JSString~new("Module"), 0, 0, 0)
  record["namespace"] = namespace
  meta = .JSObject~new(.JSNull~instance, "Object")
  parse var url shown "#inline-"             /* a module in the text of a page: the page's address */
  dummy = meta~defineData("url", .JSString~new(shown), 1, 1, 1)
  resolveFn = self~makeNative("resolve", "module.metaResolve", 1)
  resolveFn~defineHidden("[[Module]]", record)
  dummy = meta~defineData("resolve", resolveFn, 1, 0, 1)
  record["meta"] = meta
  env~declare("[[ImportMeta]]", meta)
  /* in the cache before dependencies instantiate: cycles */
  cacheKey = url
  if importType \== "" then cacheKey = url"00"x"with:type="importType
  moduleCache[cacheKey] = record
  signal on syntax name instantiateFailed
  if importType = "json" then do
    /* JSON module: default export only, value deep-frozen */
    jsonVal = .JSBuiltins~jsonParse(self, source)
    self~deepFreeze(jsonVal, .table~new)
    env~declare("*default*", jsonVal, "const")
    emptyProg = .directory~new
    emptyProg["body"] = .array~new
    record["program"] = emptyProg
    self~addModuleExport(record, "default", self~localExportEntry("*default*"))
    self~linkModule(record)
    record["state"] = "linked"
    signal off syntax
    return record
  end
  if importType \== "" then do
    self~throwTypeError("Unsupported import attribute type '"importType"' for module '"url"'")
  end
  program = self~parsedProgram(source, 1)
  record["program"] = program
  self~collectModuleInfo(record)
  self~hoistFunctionScope(program["body"], env)
  self~predeclareModule(record)
  /* instantiate dependencies depth-first */
  do depInfo over record["depSpecs"]
    if record["depBySpec"]~hasIndex(depInfo["key"]) then iterate
    dep = self~getOrInstantiateModule(depInfo["spec"], url, depInfo["type"])
    record["depBySpec"][depInfo["key"]] = dep
    seenDep = 0
    do existing over record["deps"]
      if existing~identityHash == dep~identityHash then seenDep = 1
    end
    if \seenDep then record["deps"]~append(dep)
  end
  self~linkModule(record)
  record["state"] = "linked"
  signal off syntax
  return record
  instantiateFailed:
  cond = condition('O')
  errVal = self~extractThrown(cond)
  record["state"] = "error"
  record["error"] = errVal
  record["promise"]~defineHidden("[[PromiseHandled]]", .JSBoolean~true)
  self~rejectPromise(record["promise"], errVal)
  raised = .array~of(errVal)
  raise syntax 93.900 additional (raised)

::method deepFreeze unguarded
  use strict arg v, seen
  if \v~isObject then return v
  if seen~hasIndex(v~identityHash) then return v
  seen[v~identityHash] = 1
  do key over v~jsOwnKeysReflect
    if key~isA(.JSSymbol) then iterate
    child = v~jsGet(key)
    if child~identityHash \== .nil~identityHash then self~deepFreeze(child, seen)
  end
  v~freezeObject
  return v

::method collectModuleInfo unguarded
  use strict arg record
  do stmt over record["program"]["body"]
    select
      when stmt["kind"] == "importDecl" then do
        record["imports"]~append(stmt)
        stmt["depKey"] = self~noteModuleDep(record, stmt["spec"], stmt["attributes"])
      end
      when stmt["kind"] == "exportDecl" then do
        decl = stmt["decl"]
        if decl["kind"] == "varDecl" then do
          do d over decl["decls"]
            do nm over self~patternNamesOf(d["pattern"])
              self~addModuleExport(record, nm, self~localExportEntry(nm))
            end
          end
        end
        else if decl["kind"] == "funcDecl" then do
          self~addModuleExport(record, decl["name"], self~localExportEntry(decl["name"]))
        end
        else if decl["kind"] == "classDecl" then do
          self~addModuleExport(record, decl["name"], self~localExportEntry(decl["name"]))
        end
      end
      when stmt["kind"] == "exportList" then do
        if stmt["spec"]~identityHash == .nil~identityHash then do
          do e over stmt["entries"]
            self~addModuleExport(record, e["exported"], self~localExportEntry(e["local"]))
          end
        end
        else do
          depKey = self~noteModuleDep(record, stmt["spec"], stmt["attributes"])
          do e over stmt["entries"]
            entry = .directory~new
            entry["kind"] = "reexport"
            entry["local"] = .nil
            entry["spec"] = depKey
            entry["imported"] = e["local"]
            entry["target"] = .nil
            self~addModuleExport(record, e["exported"], entry)
          end
        end
      end
      when stmt["kind"] == "exportAll" then do
        depKey = self~noteModuleDep(record, stmt["spec"], stmt["attributes"])
        if stmt["nsName"]~identityHash \== .nil~identityHash then do
          entry = .directory~new
          entry["kind"] = "namespace"
          entry["local"] = .nil
          entry["spec"] = depKey
          entry["imported"] = .nil
          entry["target"] = .nil
          self~addModuleExport(record, stmt["nsName"], entry)
        end
        else do
          star = .directory~new
          star["spec"] = depKey
          star["target"] = .nil
          record["starExports"]~append(star)
        end
      end
      when stmt["kind"] == "exportDefault" then do
        if stmt["decl"]~identityHash \== .nil~identityHash then do
          declName = stmt["decl"]["name"]
          self~addModuleExport(record, "default", self~localExportEntry(declName))
        end
        else self~addModuleExport(record, "default", self~localExportEntry("*default*"))
      end
      otherwise nop
    end
  end
  return self

/* Returns dep key: spec, or spec NUL type for attributed imports.
   depSpecs holds directories {spec, type, key}. */
::method noteModuleDep unguarded
  use arg record, spec, attributes = .nil
  importType = ""
  if attributes~identityHash \== .nil~identityHash then do
    do k over attributes
      if k \= "type" then do
        self~throwTypeError("Unsupported import attribute '"k"'")
      end
    end
    if attributes~hasIndex("type") then importType = attributes["type"]
  end
  key = spec
  if importType \== "" then key = spec"00"x"with:type="importType
  do existing over record["depSpecs"]
    if existing["key"] == key then return key
  end
  dep = .directory~new
  dep["spec"] = spec
  dep["type"] = importType
  dep["key"] = key
  record["depSpecs"]~append(dep)
  return key

/* let/const/class (and export default expression) bindings start
   in the temporal dead zone; var/function were hoisted. */
::method predeclareModule unguarded
  use strict arg record
  env = record["env"]
  do stmt over record["program"]["body"]
    decl = stmt
    if stmt["kind"] == "exportDecl" then decl = stmt["decl"]
    else if stmt["kind"] == "exportDefault" then do
      if stmt["decl"]~identityHash \== .nil~identityHash then decl = stmt["decl"]
      else do
        if \env~hasOwn("*default*") then env~declare("*default*", .JSTdz~new, "const")
        iterate
      end
    end
    if decl["kind"] == "varDecl" then do
      if decl["declKind"] \= "var" then do
        do d over decl["decls"]
          do nm over self~patternNamesOf(d["pattern"])
            if \env~hasOwn(nm) then env~declare(nm, .JSTdz~new, decl["declKind"])
          end
        end
      end
    end
    else if decl["kind"] == "classDecl" then do
      if decl["name"]~identityHash \== .nil~identityHash then do
        if \env~hasOwn(decl["name"]) then env~declare(decl["name"], .JSTdz~new, "class")
      end
    end
  end
  return self

/* Fill re-export targets, bind imports (validating the named
   exports exist), and define namespace getters. */
::method linkModule unguarded
  use strict arg record
  env = record["env"]
  do name over record["exports"]
    entry = record["exports"][name]
    if entry["spec"]~identityHash \== .nil~identityHash then do
      entry["target"] = record["depBySpec"][entry["spec"]]
    end
  end
  do star over record["starExports"]
    star["target"] = record["depBySpec"][star["spec"]]
  end
  do stmt over record["imports"]
    dep = record["depBySpec"][stmt["depKey"]]
    if stmt["nsName"]~identityHash \== .nil~identityHash then do
      self~declareImportBinding(record, stmt["nsName"], dep["namespace"], "const")
    end
    if stmt["defaultName"]~identityHash \== .nil~identityHash then do
      self~checkModuleExport(dep, "default", record)
      binding = .JSImportBinding~new(dep, "default")
      self~declareImportBinding(record, stmt["defaultName"], binding, "import")
    end
    do e over stmt["entries"]
      self~checkModuleExport(dep, e["imported"], record)
      binding = .JSImportBinding~new(dep, e["imported"])
      self~declareImportBinding(record, e["local"], binding, "import")
    end
  end
  namespace = record["namespace"]
  do name over self~moduleExportNames(record, .table~new)
    if namespace~jsHasOwn(name) then iterate
    getter = self~makeNative("get "name, "module.get", 0)
    getter~defineHidden("[[Module]]", record)
    getter~defineHidden("[[ExportName]]", .JSString~new(name))
    dummy = namespace~defineAccessor(name, getter, .nil, 1, 0)
  end
  namespace~preventExtensions
  return self

::method declareImportBinding unguarded
  use strict arg record, name, value, kind
  env = record["env"]
  if env~hasOwn(name) then do
    self~throwError("SyntaxError", "Identifier '"name"' has already been declared in module '"record["url"]"'")
  end
  env~declare(name, value, kind)
  return self

::method checkModuleExport unguarded
  use strict arg dep, name, record
  res = self~resolveExport(dep, name, .table~new)
  if res~identityHash == .nil~identityHash then do
    self~throwError("SyntaxError", "The requested module '"dep["url"]"' does not provide an export named '"name"' (imported by '"record["url"]"')")
  end
  if res["ambiguous"] then do
    self~throwError("SyntaxError", "The requested module '"dep["url"]"' provides an ambiguous export named '"name"' (imported by '"record["url"]"')")
  end
  return self

::method startModuleEvaluation unguarded
  use strict arg record, stack
  if record["state"] = "evaluated" then return record["promise"]
  if record["state"] = "error" then return record["promise"]
  if record["state"] = "evaluating" then return record["promise"]
  record["state"] = "evaluating"
  stack2 = .array~new
  do item over stack
    stack2~append(item)
  end
  stack2~append(record)
  pending = .array~new
  do dep over record["deps"]
    if dep["state"] = "evaluated" then iterate
    if dep["state"] = "evaluating" then do
      inStack = 0
      do item over stack
        if item~identityHash == dep~identityHash then inStack = 1
      end
      if inStack then iterate
      pending~append(dep)
      iterate
    end
    if dep["state"] = "error" then do
      pending~append(dep)
      iterate
    end
    self~startModuleEvaluation(dep, stack2)
    if dep["state"] \= "evaluated" then pending~append(dep)
  end
  if pending~items = 0 then do
    self~runModuleBody(record)
    return record["promise"]
  end
  wait = .directory~new
  wait["record"] = record
  wait["remaining"] = pending~items
  do dep over pending
    doneFn = self~makeNative("depDone", "module.depDone", 1)
    doneFn~defineHidden("[[EvalWait]]", wait)
    failFn = self~makeNative("depFailed", "module.depFailed", 1)
    failFn~defineHidden("[[EvalWait]]", wait)
    self~promiseThen(dep["promise"], doneFn, failFn)
  end
  return record["promise"]

::method runModuleBody unguarded
  use strict arg record
  state = self~newContinuationState("module")
  state["moduleRecord"] = record
  state["promise"] = record["promise"]
  state["toMain"]~reset
  self~startContinuationThread(.nil, .JSUndefined~instance, .array~new, state)
  state["toMain"]~wait
  self~finishAsyncStep(state)
  return self

::method executeModuleBody unguarded
  use strict arg record, state
  env = record["env"]
  env~declare("[[AsyncState]]", state)
  self~execStatements(record["program"]["body"], env)
  return .JSUndefined~instance

::method moduleNative unguarded
  use strict arg id, thisVal, args, func
  select
    when id = "module.get" then do
      record = func~jsGetOwn("[[Module]]")
      name = func~jsGetOwn("[[ExportName]]")~value
      return self~exportValue(record, name)
    end
    when id = "module.metaResolve" then do
      record = func~jsGetOwn("[[Module]]")
      spec = ""
      if args~items >= 1 then spec = .JSConvert~toStringJS(args[1])
      resolved = self~resolveSpecifier(spec, record["url"])
      return .JSString~new(resolved["url"])
    end
    when id = "module.depDone" then do
      wait = func~jsGetOwn("[[EvalWait]]")
      wait["remaining"] = wait["remaining"] - 1
      record = wait["record"]
      if wait["remaining"] = 0 then do
        if record["state"] = "evaluating" then self~runModuleBody(record)
      end
      return .JSUndefined~instance
    end
    when id = "module.depFailed" then do
      wait = func~jsGetOwn("[[EvalWait]]")
      record = wait["record"]
      if record["state"] = "evaluating" then do
        reason = .JSUndefined~instance
        if args~items >= 1 then reason = args[1]
        record["state"] = "error"
        record["error"] = reason
        self~rejectPromise(record["promise"], reason)
      end
      return .JSUndefined~instance
    end
    when id = "module.importDone" then do
      outer = func~jsGetOwn("[[OuterPromise]]")
      value = .JSUndefined~instance
      if args~items >= 1 then value = args[1]
      self~resolvePromise(outer, value)
      return .JSUndefined~instance
    end
    when id = "module.importFailed" then do
      outer = func~jsGetOwn("[[OuterPromise]]")
      reason = .JSUndefined~instance
      if args~items >= 1 then reason = args[1]
      self~rejectPromise(outer, reason)
      return .JSUndefined~instance
    end
    otherwise do
      raised = .array~of("Rexxmas: unknown native function "id)
      raise syntax 93.900 additional (raised)
    end
  end

/* ---- module resolution ---- */

::method resolveSpecifier unguarded
  expose moduleRegistry moduleResolver
  use strict arg spec, referrer
  if moduleRegistry~hasIndex(spec) then do
    out = .directory~new
    out["source"] = moduleRegistry[spec]
    out["url"] = spec
    return out
  end
  /* relative specifier against a registered/URL referrer */
  if left(spec, 2) = "./" then do
    joined = self~joinSpecifierPath(spec, referrer)
    found = self~registryLookup(joined)
    if found~identityHash \== .nil~identityHash then return found
  end
  if left(spec, 3) = "../" then do
    joined = self~joinSpecifierPath(spec, referrer)
    found = self~registryLookup(joined)
    if found~identityHash \== .nil~identityHash then return found
  end
  if moduleResolver~identityHash \== .nil~identityHash then do
    signal on syntax name resolverThrew
    resolved = moduleResolver~resolve(spec, referrer)
    signal off syntax
    if resolved~identityHash \== .nil~identityHash then do
      out = .directory~new
      srcVal = resolved["source"]
      if srcVal~isA(.JSString) then srcVal = srcVal~value
      out["source"] = srcVal
      urlVal = resolved["url"]
      if urlVal~identityHash == .nil~identityHash then urlVal = spec
      if urlVal~isA(.JSString) then urlVal = urlVal~value
      out["url"] = urlVal
      return out
    end
  end
  found = self~resolveFilesystemModule(spec, referrer)
  if found~identityHash \== .nil~identityHash then return found
  if referrer == "" then self~throwTypeError("Cannot find module '"spec"'")
  self~throwTypeError("Cannot find module '"spec"' imported from '"referrer"'")
  resolverThrew:
  cond = condition('O')
  self~throwTypeError("Module resolver failed for '"spec"': "cond["MESSAGE"])

::method registryLookup unguarded
  expose moduleRegistry
  use strict arg joined
  do candidate over .array~of(joined, joined".js", joined".mjs", joined"/index.js", joined"/index.mjs")
    if moduleRegistry~hasIndex(candidate) then do
      out = .directory~new
      out["source"] = moduleRegistry[candidate]
      out["url"] = candidate
      return out
    end
  end
  return .nil

::method joinSpecifierPath unguarded
  use strict arg spec, referrer
  base = self~dirNameOf(referrer)
  if base == "" then return self~normalizePath(spec)
  return self~normalizePath(base"/"spec)

::method dirNameOf unguarded
  use strict arg path
  idx = lastpos("/", path)
  if idx = 0 then return ""
  if idx = 1 then return "/"
  return substr(path, 1, idx - 1)

::method normalizePath unguarded
  use strict arg path
  isAbs = 0
  if left(path, 1) = "/" then isAbs = 1
  parts = .array~new
  rest = path
  do while rest \== ""
    parse var rest segment "/" rest
    if segment == "" then iterate
    if segment == "." then iterate
    if segment == ".." then do
      if parts~items > 0 then do
        if parts[parts~items] \== ".." then do
          parts~delete(parts~items)
          iterate
        end
      end
      if \isAbs then parts~append("..")
      iterate
    end
    parts~append(segment)
  end
  out = ""
  do part over parts
    if out == "" then out = part
    else out = out"/"part
  end
  if isAbs then out = "/"out
  if out == "" then do
    if isAbs then out = "/"
    else out = "."
  end
  return out

/* A page may not import local files: the browser turns this off. */
::method setFilesystemModules unguarded
  expose filesystemModules
  use strict arg filesystemModules
  return self

::method resolveFilesystemModule unguarded
  expose filesystemModules
  use strict arg spec, referrer
  if var("filesystemModules") then if \filesystemModules then return .nil
  path = spec
  if pos("://", path) > 0 then do
    if left(path, 7) = "file://" then path = substr(path, 8)
    else return .nil
  end
  refPath = referrer
  if pos("://", refPath) > 0 then do
    if left(refPath, 7) = "file://" then refPath = substr(refPath, 8)
    else return .nil
  end
  bases = .array~new
  if left(path, 1) = "/" then bases~append(path)
  else do
    refDir = self~dirNameOf(refPath)
    if refDir \== "" then bases~append(refDir"/"path)
    bases~append(directory()"/"path)
  end
  do base over bases
    absBase = base
    if left(absBase, 1) \= "/" then absBase = directory()"/"absBase
    absBase = self~normalizePath(absBase)
    do candidate over .array~of(absBase, absBase".js", absBase".mjs", absBase"/index.js", absBase"/index.mjs")
      if SysIsFile(candidate) then do
        source = self~readModuleFile(candidate)
        if source~identityHash \== .nil~identityHash then do
          out = .directory~new
          out["source"] = source
          out["url"] = candidate
          return out
        end
      end
    end
  end
  return .nil

::method readModuleFile unguarded
  use strict arg path
  stream = .stream~new(path)
  if stream~open("READ") \= "READY:" then return .nil
  source = stream~charin(, stream~chars)
  stream~close
  return source

/* ---- async generators ----
   Same continuation-thread vehicle as generators/async, with a
   request queue: each next/throw/return enqueues a request and
   hands back a Promise. One request runs at a time; yield
   suspends the thread and the yielded value is awaited before
   the request resolves {value, done:false} (a rejection is
   thrown back in at the yield point). Await inside the body
   suspends via the ordinary async machinery, leaving the
   current request pending. Completion awaits the return value. */

::method createAsyncGenerator unguarded
  expose protos
  use strict arg func, thisVal, args
  protoObj = func~jsGet("prototype")
  if \protoObj~isObject then protoObj = protos["AsyncGenerator"]
  gen = .JSObject~new(protoObj, "AsyncGenerator")
  state = self~newContinuationState("asyncgen")
  state["generator"] = gen
  state["queue"] = .array~new
  state["running"] = 0
  state["current"] = .nil
  gen~defineHidden("[[AsyncGenState]]", state)
  self~startContinuationThread(func, thisVal, args, state)
  return gen

::method asyncGenNative unguarded
  use strict arg id, thisVal, args, func
  if id = "asyncgen.iterator" then return thisVal
  if left(id, 14) = "asyncgen.yield" then do
    state = func~jsGetOwn("[[AsyncGenState]]")
    value = .JSUndefined~instance
    if args~items >= 1 then value = args[1]
    if id = "asyncgen.yieldFulfilled" then do
      self~asyncGenSettleRequest(state, value, 0, 0)
      return .JSUndefined~instance
    end
    /* yield value rejected: throw in at the yield point */
    self~asyncGenResumeThread(state, "throw", value)
    return .JSUndefined~instance
  end
  if id = "asyncgen.returnFulfilled" then do
    state = func~jsGetOwn("[[AsyncGenState]]")
    value = .JSUndefined~instance
    if args~items >= 1 then value = args[1]
    self~asyncGenSettleRequest(state, value, 1, 0)
    return .JSUndefined~instance
  end
  if id = "asyncgen.returnRejected" then do
    state = func~jsGetOwn("[[AsyncGenState]]")
    value = .JSUndefined~instance
    if args~items >= 1 then value = args[1]
    self~asyncGenSettleRequest(state, value, 1, 1)
    return .JSUndefined~instance
  end
  mode = substr(id, 10)
  state = .nil
  if thisVal~isObject then state = thisVal~jsGetOwn("[[AsyncGenState]]")
  if state~identityHash == .nil~identityHash then do
    p = self~makePromise
    self~rejectPromise(p, self~makeError("TypeError", "AsyncGenerator method called on incompatible receiver"))
    return p
  end
  value = .JSUndefined~instance
  if args~items >= 1 then value = args[1]
  return self~asyncGenEnqueue(state, mode, value)

::method asyncGenEnqueue unguarded
  use strict arg state, mode, value
  p = self~makePromise
  req = .directory~new
  req["mode"] = mode
  req["value"] = value
  req["promise"] = p
  state["queue"]~append(req)
  self~asyncGenProcessQueue(state)
  return p

::method asyncGenResult unguarded
  use strict arg value, done
  resObj = self~makeObject
  resObj~jsSet("value", value)
  resObj~jsSet("done", .JSConvert~bool(done))
  return resObj

::method asyncGenProcessQueue unguarded
  use strict arg state
  do while \state["running"]
    if state["queue"]~items = 0 then leave
    req = state["queue"][1]
    state["queue"]~delete(1)
    state["current"] = req
    state["running"] = 1
    if state["done"] then do
      if req["mode"] = "next" then do
        state["running"] = 0
        state["current"] = .nil
        self~resolvePromise(req["promise"], self~asyncGenResult(.JSUndefined~instance, 1))
        iterate
      end
      if req["mode"] = "throw" then do
        state["running"] = 0
        state["current"] = .nil
        self~rejectPromise(req["promise"], req["value"])
        iterate
      end
      /* return(v) after completion: {value: await v, done:true} */
      self~asyncGenAwaitSettlement(state, req["value"], "return")
      leave
    end
    self~asyncGenResumeThread(state, req["mode"], req["value"])
    leave
  end
  return self

::method asyncGenResumeThread unguarded
  use strict arg state, mode, value
  state["mode"] = mode
  state["sendValue"] = value
  state["toMain"]~reset
  state["toThread"]~post
  state["toMain"]~wait
  self~asyncGenHandleOutcome(state)
  return self

::method asyncGenHandleOutcome unguarded
  use strict arg state
  outcome = state["outcome"]
  if outcome = "await" then return self
  if outcome = "yield" then do
    self~asyncGenAwaitSettlement(state, state["yieldValue"], "yield")
    return self
  end
  if outcome = "return" then do
    self~untrackContinuation(state)
    self~asyncGenAwaitSettlement(state, state["outcomeValue"], "return")
    return self
  end
  if outcome = "throw" then do
    self~untrackContinuation(state)
    req = state["current"]
    state["running"] = 0
    state["current"] = .nil
    if req~identityHash \== .nil~identityHash then do
      self~rejectPromise(req["promise"], state["outcomeValue"])
    end
    self~asyncGenProcessQueue(state)
    return self
  end
  /* abort */
  state["running"] = 0
  state["current"] = .nil
  return self

::method asyncGenAwaitSettlement unguarded
  use strict arg state, value, which
  doneFn = self~makeNative(which"Fulfilled", "asyncgen."which"Fulfilled", 1)
  doneFn~defineHidden("[[AsyncGenState]]", state)
  failFn = self~makeNative(which"Rejected", "asyncgen."which"Rejected", 1)
  failFn~defineHidden("[[AsyncGenState]]", state)
  self~promiseThen(self~promiseResolveValue(value), doneFn, failFn)
  return self

::method asyncGenSettleRequest unguarded
  use strict arg state, value, done, isReject
  req = state["current"]
  state["running"] = 0
  state["current"] = .nil
  if req~identityHash \== .nil~identityHash then do
    if isReject then self~rejectPromise(req["promise"], value)
    else self~resolvePromise(req["promise"], self~asyncGenResult(value, done))
  end
  self~asyncGenProcessQueue(state)
  return self

/* yield* inside an async generator: delegate to an async
   iterator, or a sync iterator whose values are awaited.
   next/throw/return from the consumer are forwarded. */
::method asyncYieldDelegate unguarded
  use strict arg state, iterable
  rec = self~getAsyncIteratorRecord(iterable)
  iterator = rec["iterator"]
  action = "next"
  sendVal = .JSUndefined~instance
  do forever
    if action = "next" then do
      nextFn = self~memberGet(iterator, "next")
      if \nextFn~isA(.JSFunction) then self~throwTypeError("iterator.next is not a function")
      step = self~callFunction(nextFn, iterator, .array~of(sendVal))
    end
    else if action = "throw" then do
      throwFn = self~memberGet(iterator, "throw")
      if \throwFn~isA(.JSFunction) then do
        returnFn = self~memberGet(iterator, "return")
        if returnFn~isA(.JSFunction) then do
          closeStep = self~callFunction(returnFn, iterator, .array~new)
          self~awaitValue(state, closeStep)
        end
        raised = .array~of(sendVal)
        raise syntax 93.900 additional (raised)
      end
      step = self~callFunction(throwFn, iterator, .array~of(sendVal))
    end
    else do
      returnFn = self~memberGet(iterator, "return")
      if \returnFn~isA(.JSFunction) then do
        raised = .array~of(.JSGenReturnSignal~new(sendVal))
        raise syntax 93.900 additional (raised)
      end
      step = self~callFunction(returnFn, iterator, .array~of(sendVal))
    end
    step = self~awaitValue(state, step)
    if \step~isObject then self~throwTypeError("iterator result is not an object")
    if .JSConvert~truthy(self~memberGet(step, "done")) then do
      finalValue = self~awaitValue(state, self~memberGet(step, "value"))
      if action = "return" then do
        raised = .array~of(.JSGenReturnSignal~new(finalValue))
        raise syntax 93.900 additional (raised)
      end
      return finalValue
    end
    value = self~memberGet(step, "value")
    if \rec["async"] then value = self~awaitValue(state, value)
    res = self~yieldCatching(state, value)
    if res["status"] = "ok" then do
      sendVal = res["value"]
      action = "next"
      iterate
    end
    thrown = res["error"]
    if thrown~isA(.JSGenReturnSignal) then do
      sendVal = thrown~signalValue
      action = "return"
      iterate
    end
    if thrown~isA(.JSAbortSignal) then do
      raised = .array~of(thrown)
      raise syntax 93.900 additional (raised)
    end
    sendVal = thrown
    action = "throw"
  end


/* Thread body for generator/async continuations. */
::class JSContinuationThread public
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose interp func thisVal args state
  use strict arg interp, func, thisVal, args, state
::method run unguarded
  expose interp func thisVal args state
  if state["kind"] == "generator" then do
    self~waitFirstResume
    if state["done"] then return self
  end
  if state["kind"] == "asyncgen" then do
    self~waitFirstResume
    if state["done"] then return self
  end
  state["started"] = 1
  signal on syntax name bodyThrew
  if state["kind"] == "module" then out = interp~executeModuleBody(state["moduleRecord"], state)
  else out = interp~executeFunctionBody(func, thisVal, args, state)
  signal off syntax
  state["done"] = 1
  state["outcome"] = "return"
  state["outcomeValue"] = out
  state["toMain"]~post
  return self
  bodyThrew:
  cond = condition('O')
  additional = cond["ADDITIONAL"]
  state["done"] = 1
  if additional~isA(.Array) then do
    if additional~items = 1 then do
      if additional[1]~isA(.JSAbortSignal) then do
        state["outcome"] = "abort"
        state["toMain"]~post
        return self
      end
      if additional[1]~isA(.JSGenReturnSignal) then do
        state["outcome"] = "return"
        state["outcomeValue"] = additional[1]~signalValue
        state["toMain"]~post
        return self
      end
    end
  end
  state["outcome"] = "throw"
  state["outcomeValue"] = interp~extractThrown(cond)
  state["toMain"]~post
  return self

/* Generators/async generators do not run their body until the
   first next/throw/return resume. */
::method waitFirstResume unguarded
  expose state
  state["toThread"]~wait
  if state["mode"] = "abort" then do
    state["done"] = 1
    state["outcome"] = "abort"
    state["toMain"]~post
    return self
  end
  if state["mode"] = "throw" then do
    state["done"] = 1
    state["outcome"] = "throw"
    state["outcomeValue"] = state["sendValue"]
    state["toMain"]~post
    return self
  end
  if state["mode"] = "return" then do
    state["done"] = 1
    state["outcome"] = "return"
    state["outcomeValue"] = state["sendValue"]
    state["toMain"]~post
    return self
  end
  return self


/* Imported-name sentinel stored in a module env; reads resolve
   live against the exporting module (see resolveBindingValue). */
::class JSHoistNote
/* stands for a scope while a function's body is walked: writes the names down */
::method init
  expose list seen
  use strict arg env
  list = .array~new
  seen = .stringTable~new
::method list
  expose list
  return list
::method functionEnv
  return self
::method declareVar
  expose list seen
  use strict arg name
  if seen~hasIndex(name) then return
  seen[name] = 1
  list~append(name)
::method addFunction
  expose list
  use strict arg node
  list~append(node)

::class JSImportBinding public
::constant module_version "0.9-dev29"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose moduleRecord importedName
  use strict arg moduleRecord, importedName
::method moduleRecord unguarded
  expose moduleRecord
  return moduleRecord
::method importedName unguarded
  expose importedName
  return importedName

/* Temporal-dead-zone marker for module let/const/class bindings. */
::requires "JSValues.cls"
::requires "JSObject.cls"
::requires "JSParser.cls"
::requires "JSRegExp.cls"
::requires "JSBuiltins.cls"
