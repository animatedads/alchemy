/* PyInterp.cls -- Decision Python SLAM, part 3: evaluate the nodes.
 *
 *  Architecture: Tom Dyer (the Python sector evaluates code itself: no
 *                file, network, import or process access exists to misuse)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-21
 *
 *  PyEnv     a scope: names to values, its enclosing scope, and the names
 *            declared global or nonlocal in it.
 *  PyInterp  run(code, inputText): define the code's functions, then call
 *            f(inputText) and answer the value. Python exceptions are raised
 *            as SYNTAX 98.900 "PYEXC ..." with the exception object kept in
 *            ~pending, so try/except can catch them; "PyUnsupported ..." is
 *            never caught by Python code and reaches the caller, who says
 *            HANG_ON OUTSIDE. A step limit stops runaway loops the same way.
 */

::class PyEnv public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"
::attribute vars get
::attribute parent get
::attribute globals
::attribute declared get     -- name -> "global" or "nonlocal"
::method init
  expose vars parent declared globals
  use strict arg parent = .nil
  vars = .directory~new
  declared = .directory~new
  if parent == .nil then globals = self
  else globals = parent~globals
::method lookup
  expose vars parent declared globals
  use strict arg name
  if declared~hasIndex(name) then do
    if declared[name] = "global" then return globals~vars[name]
  end
  e = self
  do while e \== .nil
    if e~vars~hasIndex(name) then return e~vars[name]
    e = e~parent
  end
  return .nil
::method assign
  expose vars declared globals parent
  use strict arg name, value
  if declared~hasIndex(name) then do
    if declared[name] = "global" then do; globals~vars[name] = value; return; end
    e = parent
    do while e \== .nil
      if e~vars~hasIndex(name) then do; e~vars[name] = value; return; end
      e = e~parent
    end
  end
  vars[name] = value
::method unassign
  expose vars
  use strict arg name
  if \vars~hasIndex(name) then return .false
  vars~remove(name)
  return .true


::class PyInterp public inherit PyBuiltins
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"
::attribute pending          -- the Python exception being raised
::attribute steps get
::attribute maxSteps
::attribute retval
::attribute handling         -- exception being handled (for bare raise)
::attribute depth

::method init
  expose builtins steps maxSteps pending depth handling
  steps = 0; maxSteps = 2000000; pending = .nil; depth = 0; handling = .nil
  builtins = .directory~new
  do n over "len range list str dict max min enumerate sorted isinstance reversed type filter map sum all any int abs bool zip tuple set float ord chr repr round divmod pow print hex bin oct iter next frozenset callable hash"~makeArray(" ")
    builtins[n] = .PyV~new("builtin", n)
  end
  do n over "int float str bool list tuple dict set frozenset object"~makeArray(" ")
    builtins[n] = .PyOps~type(n)
  end
  do n over self~exceptionNames~makeArray(" ")
    builtins[n] = .PyOps~type(n)
  end

::method exceptionNames
  return "BaseException Exception ValueError KeyError IndexError TypeError ZeroDivisionError ArithmeticError LookupError AttributeError StopIteration RuntimeError AssertionError NameError NotImplementedError OverflowError RecursionError UnboundLocalError"

::method parentOf
  use strict arg name
  select
    when name = "BaseException" then return ""
    when name = "Exception" then return "BaseException"
    when name = "KeyError" | name = "IndexError" then return "LookupError"
    when name = "ZeroDivisionError" | name = "OverflowError" then return "ArithmeticError"
    when name = "RecursionError" | name = "NotImplementedError" then return "RuntimeError"
    when name = "UnboundLocalError" then return "NameError"
    otherwise return "Exception"
  end

::method isSubclass
  use strict arg name, of
  do while name \= ""
    if name = of then return .true
    if name = "bool" & of = "int" then return .true
    if self~exceptionNames~wordPos(name) = 0 then return of = "object"
    name = self~parentOf(name)
  end
  return of = "object"

/* ---------- entry ---------- */
::method run
  expose globals
  use strict arg code, inputText
  globals = .PyEnv~new
  self~exec(.PyParser~parseSource(code), globals)
  call = .PyParser~parseExpression("f(" || inputText || ")")
  return self~eval(call, globals)

::method pyRaise
  expose pending
  use strict arg type, msg = ""
  args = .array~new
  if msg~isA(.PyV) then do
    args~append(msg)
    msg = .PyOps~repr(msg)
  end
  else if msg \== "" then args~append(.PyOps~str(msg))
  pending = .PyV~new("exception", .array~of(type, args))
  raise syntax 98.900 array("PYEXC" type msg)

::method unsupported
  use strict arg what
  raise syntax 98.900 array("PyUnsupported:" what)

::method tick
  expose steps maxSteps
  steps = steps + 1
  if steps > maxSteps then self~unsupported("step limit reached")

/* ---------- statements ---------- */
::method exec
  use strict arg body, env
  do s over body
    sig = self~execOne(s, env)
    if sig \== "" then return sig
  end
  return ""

::method execOne
  expose retval
  use strict arg s, env
  self~tick
  k = s[1]
  select
    when k = "expr" then do; self~eval(s[2], env); return ""; end
    when k = "assign" then do
      v = self~eval(s[3], env)
      do t over s[2]
        self~assignTarget(t, v, env)
      end
      return ""
    end
    when k = "aug" then do; self~augAssign(s, env); return ""; end
    when k = "return" then do
      if s[2] == .nil then retval = .PyOps~None
      else retval = self~eval(s[2], env)
      return "return"
    end
    when k = "if" then do
      do arm over s[2]
        if .PyOps~truthy(self~eval(arm[1], env)) then return self~exec(arm[2], env)
      end
      if s[3] \== .nil then return self~exec(s[3], env)
      return ""
    end
    when k = "while" then do
      broke = .false
      do forever
        self~tick
        if \.PyOps~truthy(self~eval(s[2], env)) then leave
        sig = self~exec(s[3], env)
        if sig = "break" then do; broke = .true; leave; end
        if sig = "return" then return sig
      end
      if \broke & s[4] \== .nil then return self~exec(s[4], env)
      return ""
    end
    when k = "for" then do
      it = self~iterOf(self~eval(s[3], env))
      broke = .false
      do forever
        x = it~next(self)
        if x == .nil then leave
        self~tick
        self~assignTarget(s[2], x, env)
        sig = self~exec(s[4], env)
        if sig = "break" then do; broke = .true; leave; end
        if sig = "return" then return sig
      end
      if \broke & s[5] \== .nil then return self~exec(s[5], env)
      return ""
    end
    when k = "def" then do
      env~assign(s[2], self~makeFunction(s[2], s[3], s[4], env, .false))
      return ""
    end
    when k = "pass" then return ""
    when k = "break" then return "break"
    when k = "continue" then return "continue"
    when k = "del" then do; self~delTarget(s[2], env); return ""; end
    when k = "try" then return self~tryStmt(s, env)
    when k = "raise" then do
      if s[2] == .nil then do
        if self~handling == .nil then self~unsupported("bare raise outside a handler")
        self~pending = self~handling
        raise syntax 98.900 array("PYEXC reraise")
      end
      e = self~eval(s[2], env)
      if e~t = "type" then e = .PyV~new("exception", .array~of(e~v, .array~new))
      if e~t \= "exception" then self~pyRaise("TypeError", "exceptions must derive from BaseException")
      self~pending = e
      raise syntax 98.900 array("PYEXC" e~v[1])
    end
    when k = "assert" then do
      if \.PyOps~truthy(self~eval(s[2], env)) then do
        msg = ""
        if s[3] \== .nil then msg = .PyOps~toStr(self~eval(s[3], env))
        self~pyRaise("AssertionError", msg)
      end
      return ""
    end
    when k = "global" | k = "nonlocal" then do
      do n over s[2]
        env~declared[n] = k
      end
      return ""
    end
    otherwise self~unsupported("statement" k)
  end

::method makeFunction
  use strict arg name, params, body, env, isLambda
  ps = .array~new
  do p over params
    d = .nil
    if p[2] \== .nil then d = self~eval(p[2], env)
    ps~append(.array~of(p[1], d, p[3]))
  end
  return .PyV~new("function", .array~of(name, ps, body, env, isLambda))

::method tryStmt
  use strict arg s, env
  sig = self~guarded(s[2], env)
  if sig \= "EXC" then do
    if sig = "" & s[4] \== .nil then sig = self~exec(s[4], env)
    if s[5] \== .nil then do
      fsig = self~exec(s[5], env)
      if fsig \== "" then return fsig
    end
    return sig
  end
  exc = self~pending
  self~pending = .nil
  do h over s[3]
    if h[1] \== .nil then do
      want = self~eval(h[1], env)
      ok = .false
      if want~t = "tuple" then do w over want~v
        if self~isSubclass(exc~v[1], w~v) then ok = .true
      end
      else ok = self~isSubclass(exc~v[1], want~v)
      if \ok then iterate
    end
    if h[2] \= "" then env~assign(h[2], exc)
    was = self~handling
    self~handling = exc
    sig = self~exec(h[3], env)
    self~handling = was
    if s[5] \== .nil then do
      fsig = self~exec(s[5], env)
      if fsig \== "" then return fsig
    end
    return sig
  end
  /* no handler: run finally, raise again */
  if s[5] \== .nil then self~exec(s[5], env)
  self~pending = exc
  raise syntax 98.900 array("PYEXC" exc~v[1])

/* run a block; answers its signal, or "EXC" with the Python exception in
   ~pending. A PyUnsupported or an engine fault is passed on. */
::method guarded
  use strict arg body, env
  signal on syntax name trapped
  return self~exec(body, env)
trapped:
  co = condition("O")
  msg = ""
  if co~hasIndex("ADDITIONAL") then if co["ADDITIONAL"]~isA(.Array) then if co["ADDITIONAL"]~items > 0 then msg = co["ADDITIONAL"][1]
  if msg~left(5) == "PYEXC" & self~pending \== .nil then return "EXC"
  if msg~left(6) == "PYTYPE" then do
    self~pending = .PyV~new("exception", .array~of("TypeError", .array~of(.PyOps~str(msg~substr(8)))))
    return "EXC"
  end
  raise propagate

::method assignTarget
  use strict arg t, v, env
  k = t[1]
  select
    when k = "name" then env~assign(t[2], v)
    when k = "paren" then self~assignTarget(t[2], v, env)
    when k = "tuple" | k = "list" then do
      items = self~iterate(v)
      star = 0
      do i = 1 to t[2]~items
        if t[2][i][1] = "star" then star = i
      end
      n = t[2]~items
      if star = 0 then do
        if items~items \= n then self~pyRaise("ValueError", "unpack count mismatch")
        do i = 1 to n
          self~assignTarget(t[2][i], items[i], env)
        end
        return
      end
      if items~items < n - 1 then self~pyRaise("ValueError", "not enough values to unpack")
      do i = 1 to star - 1
        self~assignTarget(t[2][i], items[i], env)
      end
      after = n - star
      mid = .array~new
      do i = star to items~items - after
        mid~append(items[i])
      end
      self~assignTarget(t[2][star][2], .PyOps~list(mid), env)
      do j = 1 to after
        self~assignTarget(t[2][star + j], items[items~items - after + j], env)
      end
    end
    when k = "sub" then do
      c = self~eval(t[2], env)
      if t[3][1] = "slice" then self~setSlice(c, t[3], v, env)
      else self~setItem(c, self~eval(t[3], env), v)
    end
    when k = "attr" then self~unsupported("attribute assignment")
    otherwise self~unsupported("assignment to" k)
  end

::method augAssign
  use strict arg s, env
  t = s[2]; op = s[3]
  val = self~eval(s[4], env)
  if t[1] = "name" then do
    cur = self~eval(t, env)
    env~assign(t[2], self~inplace(op, cur, val))
    return
  end
  if t[1] = "sub" then do
    c = self~eval(t[2], env)
    if t[3][1] = "slice" then self~unsupported("augmented slice assignment")
    idx = self~eval(t[3], env)
    self~setItem(c, idx, self~inplace(op, self~getItem(c, idx), val))
    return
  end
  self~unsupported("augmented assignment to" t[1])

::method inplace
  use strict arg op, cur, val
  if cur~t = "list" & op = "+" then do
    do x over self~iterate(val); cur~v~append(x); end
    return cur
  end
  if cur~t = "list" & op = "*" then do
    n = self~asInt(val)
    copy = cur~v~copy
    cur~v~empty
    do n
      do x over copy; cur~v~append(x); end
    end
    return cur
  end
  if cur~t = "set" & "| & - ^"~wordPos(op) > 0 then do
    r = self~binop(op, cur, val)
    cur~v~clear
    do k over r~v~keys; cur~v~put(k, k); end
    return cur
  end
  if cur~t = "dict" & op = "|" then do
    do i = 1 to val~v~items; cur~v~put(val~v~keys[i], val~v~vals[i]); end
    return cur
  end
  return self~binop(op, cur, val)

::method delTarget
  use strict arg t, env
  select
    when t[1] = "name" then do
      if \env~unassign(t[2]) then self~pyRaise("NameError", t[2])
    end
    when t[1] = "tuple" | t[1] = "list" then do x over t[2]
      self~delTarget(x, env)
    end
    when t[1] = "sub" then do
      c = self~eval(t[2], env)
      if t[3][1] = "slice" then do
        if c~t \= "list" then self~pyRaise("TypeError", "slice deletion")
        idx = self~sliceIndices(c~v~items, t[3], env)
        keep = .array~new; gone = .directory~new
        do i over idx; gone[i] = 1; end
        do i = 0 to c~v~items - 1
          if \gone~hasIndex(i) then keep~append(c~v[i + 1])
        end
        c~v~empty
        do x over keep; c~v~append(x); end
        return
      end
      k = self~eval(t[3], env)
      if c~t = "dict" then do
        if c~v~remove(k) == .nil then self~pyRaise("KeyError", k)
      end
      else if c~t = "list" then do
        i = self~normIndex(c~v~items, k)
        c~v~delete(i + 1)
      end
      else self~pyRaise("TypeError", c~t "does not support item deletion")
    end
    otherwise self~unsupported("del of" t[1])
  end

/* ---------- expressions ---------- */
::method eval
  expose builtins
  use strict arg e, env
  k = e[1]
  select
    when k = "const" then return e[2]
    when k = "name" then do
      v = env~lookup(e[2])
      if v \== .nil then return v
      if builtins~hasIndex(e[2]) then return builtins[e[2]]
      self~pyRaise("NameError", "name '" || e[2] || "' is not defined")
    end
    when k = "paren" then return self~eval(e[2], env)
    when k = "bin" then return self~binop(e[2], self~eval(e[3], env), self~eval(e[4], env))
    when k = "unary" then return self~unary(e[2], self~eval(e[3], env))
    when k = "bool" then do
      a = self~eval(e[3], env)
      if e[2] = "and" then do
        if \.PyOps~truthy(a) then return a
        return self~eval(e[4], env)
      end
      if .PyOps~truthy(a) then return a
      return self~eval(e[4], env)
    end
    when k = "not" then return .PyOps~bool(\.PyOps~truthy(self~eval(e[2], env)))
    when k = "cmp" then do
      left = self~eval(e[3][1], env)
      do i = 1 to e[2]~items
        right = self~eval(e[3][i + 1], env)
        if \self~compare(e[2][i], left, right) then return .PyOps~False
        left = right
      end
      return .PyOps~True
    end
    when k = "ifexp" then do
      if .PyOps~truthy(self~eval(e[2], env)) then return self~eval(e[3], env)
      return self~eval(e[4], env)
    end
    when k = "call" then do
      args = .array~new; kw = .PyKw~new
      do a over e[3]
        select
          when a[1] = "" then args~append(self~eval(a[2], env))
          when a[1] = "*" then do x over self~iterate(self~eval(a[2], env)); args~append(x); end
          when a[1] = "kw" then kw[a[3]] = self~eval(a[2], env)
          when a[1] = "**" then do
            d = self~eval(a[2], env)
            do i = 1 to d~v~items; kw[d~v~keys[i]~v] = d~v~vals[i]; end
          end
        end
      end
      if e[2][1] = "attr" then do
        obj = self~eval(e[2][2], env)
        return self~callMethod(obj, e[2][3], args, kw)
      end
      return self~callValue(self~eval(e[2], env), args, kw)
    end
    when k = "attr" then do
      obj = self~eval(e[2], env)
      if obj~t = "exception" & e[3] == "args" then return .PyOps~tuple(obj~v[2]~copy)
      if obj~t = "type" & e[3] == "__name__" then return .PyOps~str(obj~v)
      return .PyV~new("method", .array~of(obj, e[3]))
    end
    when k = "sub" then do
      c = self~eval(e[2], env)
      if e[3][1] = "slice" then return self~getSlice(c, e[3], env)
      return self~getItem(c, self~eval(e[3], env))
    end
    when k = "tuple" then return .PyOps~tuple(self~display(e[2], env))
    when k = "list" then return .PyOps~list(self~display(e[2], env))
    when k = "set" then do
      st = .PyStore~new
      do x over self~display(e[2], env); st~put(x, x); end
      return .PyOps~set(st)
    end
    when k = "dict" then do
      st = .PyStore~new
      do p over e[2]
        if p[1] = "**" then do
          d = self~eval(p[2], env)
          do i = 1 to d~v~items; st~put(d~v~keys[i], d~v~vals[i]); end
        end
        else do
          kk = self~eval(p[1], env)
          st~put(kk, self~eval(p[2], env))
        end
      end
      return .PyOps~dict(st)
    end
    when k = "comp" then return self~comprehension(e, env)
    when k = "lambda" then return self~makeFunction("<lambda>", e[2], e[3], env, .true)
    when k = "fstr" then do
      out = ""
      do p over e[2]
        if p~isA(.String) then out = out || p
        else do
          v = self~eval(p[1], env)
          if p[2] = "r" then v = .PyOps~str(.PyOps~repr(v))
          else if p[2] = "s" then v = .PyOps~str(.PyOps~toStr(v))
          spec = ""
          do sp over p[3]
            if sp~isA(.String) then spec = spec || sp
            else spec = spec || .PyOps~toStr(self~eval(sp[1], env))
          end
          out = out || self~formatValue(v, spec)
        end
      end
      return .PyOps~str(out)
    end
    when k = "walrus" then do
      v = self~eval(e[3], env)
      env~assign(e[2], v)
      return v
    end
    when k = "star" then self~unsupported("starred expression here")
    when k = "slice" then self~unsupported("slice outside a subscript")
    otherwise self~unsupported("expression" k)
  end

::method display
  use strict arg items, env
  out = .array~new
  do x over items
    if x[1] = "star" then do y over self~iterate(self~eval(x[2], env)); out~append(y); end
    else out~append(self~eval(x, env))
  end
  return out

::method comprehension
  use strict arg e, env
  scope = .PyEnv~new(env)
  out = .array~new
  self~compLoop(e, 1, scope, out)
  select
    when e[2] = "list" then return .PyOps~list(out)
    when e[2] = "gen" then return .PyV~new("gen", out)
    when e[2] = "set" then do
      st = .PyStore~new
      do x over out; st~put(x, x); end
      return .PyOps~set(st)
    end
    otherwise do
      st = .PyStore~new
      do p over out; st~put(p[1], p[2]); end
      return .PyOps~dict(st)
    end
  end

::method compLoop
  use strict arg e, level, scope, out
  g = e[4][level]
  /* the first iterable is evaluated in the enclosing scope */
  if level = 1 then it = self~iterOf(self~eval(g[2], scope~parent))
  else it = self~iterOf(self~eval(g[2], scope))
  do forever
    x = it~next(self)
    if x == .nil then leave
    self~tick
    self~assignTarget(g[1], x, scope)
    ok = .true
    do c over g[3]
      if \.PyOps~truthy(self~eval(c, scope)) then do; ok = .false; leave; end
    end
    if \ok then iterate
    if level < e[4]~items then self~compLoop(e, level + 1, scope, out)
    else if e[2] = "dict" then out~append(.array~of(self~eval(e[3][1], scope), self~eval(e[3][2], scope)))
    else out~append(self~eval(e[3], scope))
  end

/* ---------- calling ---------- */
::method callValue
  expose retval depth
  use strict arg f, args, kw
  select
    when f~t = "function" then do
      parse value "" with name ps body closure isLambda
      name = f~v[1]; ps = f~v[2]; body = f~v[3]; closure = f~v[4]; isLambda = f~v[5]
      env = .PyEnv~new(closure)
      self~bind(name, ps, args, kw, env)
      depth = depth + 1
      if depth > 400 then self~unsupported("recursion deeper than 400")
      if isLambda then do
        r = self~eval(body, env)
        depth = depth - 1
        return r
      end
      sig = self~exec(body, env)
      depth = depth - 1
      if sig = "return" then do
        r = retval
        retval = .nil
        return r
      end
      return .PyOps~None
    end
    when f~t = "builtin" then return self~builtin(f~v, args, kw)
    when f~t = "type" then return self~construct(f~v, args, kw)
    when f~t = "method" then return self~callMethod(f~v[1], f~v[2], args, kw)
    otherwise self~pyRaise("TypeError", "'" || f~t || "' object is not callable")
  end

::method bind
  use strict arg name, ps, args, kw, env
  ai = 1
  used = .directory~new
  starName = ""; kwName = ""
  do p over ps
    if p[3] = "*" then do
      rest = .array~new
      do while ai <= args~items; rest~append(args[ai]); ai = ai + 1; end
      env~vars[p[1]] = .PyOps~tuple(rest)
      starName = p[1]
      iterate
    end
    if p[3] = "**" then do; kwName = p[1]; iterate; end
    if ai <= args~items & starName = "" then do
      env~vars[p[1]] = args[ai]; ai = ai + 1
      if kw~hasIndex(p[1]) then self~pyRaise("TypeError", name "got multiple values for" p[1])
      iterate
    end
    if kw~hasIndex(p[1]) then do
      env~vars[p[1]] = kw[p[1]]; used[p[1]] = 1
      iterate
    end
    if p[2] \== .nil then do; env~vars[p[1]] = p[2]; iterate; end
    self~pyRaise("TypeError", name "missing argument" p[1])
  end
  if ai <= args~items then self~pyRaise("TypeError", name "takes fewer positional arguments")
  extra = .PyStore~new
  do k over kw~allIndexes
    if used~hasIndex(k) then iterate
    if kwName = "" then self~pyRaise("TypeError", name "got an unexpected keyword argument" k)
    extra~put(.PyOps~str(k), kw[k])
  end
  if kwName \= "" then env~vars[kwName] = .PyOps~dict(extra)

/* ---------- operators ---------- */
::method unary
  use strict arg op, x
  numeric digits 100
  if op = "+" then do
    if x~t = "bool" then return .PyOps~int(x~v)
    if .PyOps~isNumber(x) then return x
  end
  if op = "-" then do
    if x~t = "float" then do
      if x~v = 0 then do
        if x~v~left(1) = "-" then return .PyOps~float("0")
        return .PyOps~float("-0")
      end
      return .PyOps~float(-x~v)
    end
    if x~t = "int" | x~t = "bool" then return .PyOps~int(-x~v)
  end
  if op = "~" & (x~t = "int" | x~t = "bool") then return .PyOps~int(-x~v - 1)
  self~pyRaise("TypeError", "bad operand type for unary" op || ":" x~t)

::method asNum
  use strict arg x
  return x~v

::method numResult
  use strict arg a, b, n
  if a~t = "float" | b~t = "float" then return .PyOps~float(n)
  return .PyOps~int(n)

::method binop
  use strict arg op, a, b
  numeric digits 1000
  num = .PyOps~isNumber(a) & .PyOps~isNumber(b)
  select
    when op = "+" then do
      if num then return self~numResult(a, b, a~v + b~v)
      if a~t = "str" & b~t = "str" then return .PyOps~str(a~v || b~v)
      if (a~t = "list" & b~t = "list") | (a~t = "tuple" & b~t = "tuple") then do
        r = a~v~copy
        do x over b~v; r~append(x); end
        return .PyV~new(a~t, r)
      end
    end
    when op = "-" then do
      if num then return self~numResult(a, b, a~v - b~v)
      if a~t = "set" & b~t = "set" then do
        st = .PyStore~new
        do k over a~v~keys; if \b~v~has(k) then st~put(k, k); end
        return .PyOps~set(st)
      end
    end
    when op = "*" then do
      if num then return self~numResult(a, b, a~v * b~v)
      if (a~t = "int" | a~t = "bool") & "str list tuple"~wordPos(b~t) > 0 then return self~repeat(b, a~v)
      if (b~t = "int" | b~t = "bool") & "str list tuple"~wordPos(a~t) > 0 then return self~repeat(a, b~v)
    end
    when op = "/" then do
      if num then do
        if b~v = 0 then self~pyRaise("ZeroDivisionError", "division by zero")
        return .PyOps~float(a~v / b~v)
      end
    end
    when op = "//" then do
      if num then do
        if b~v = 0 then self~pyRaise("ZeroDivisionError", "integer division or modulo by zero")
        q = self~floorDiv(a~v, b~v)
        return self~numResult(a, b, q)
      end
    end
    when op = "%" then do
      if a~t = "str" then return .PyOps~str(self~percentFormat(a~v, b))
      if num then do
        if b~v = 0 then self~pyRaise("ZeroDivisionError", "integer division or modulo by zero")
        q = self~floorDiv(a~v, b~v)
        if a~t = "float" | b~t = "float" then return .PyOps~float(a~v - b~v * q)
        return .PyOps~int(a~v - b~v * q)
      end
    end
    when op = "**" then do
      if num then do
        if (a~t = "int" | a~t = "bool") & (b~t = "int" | b~t = "bool") & b~v >= 0 then return .PyOps~int(a~v ** b~v)
        if b~v~datatype("W") then do
          if a~v = 0 & b~v < 0 then self~pyRaise("ZeroDivisionError", "0.0 cannot be raised to a negative power")
          return .PyOps~float(a~v ** b~v)
        end
        if a~v < 0 then self~unsupported("fractional power of a negative number")
        return .PyOps~float(rxPow(a~v, b~v))
      end
    end
    when op = "&" | op = "|" | op = "^" then do
      if (a~t = "int" | a~t = "bool") & (b~t = "int" | b~t = "bool") then do
        r = self~bitwise(op, a~v, b~v)
        if a~t = "bool" & b~t = "bool" then return .PyOps~bool(r)
        return .PyOps~int(r)
      end
      if a~t = "set" & b~t = "set" then do
        st = .PyStore~new
        select
          when op = "&" then do k over a~v~keys; if b~v~has(k) then st~put(k, k); end
          when op = "|" then do
            do k over a~v~keys; st~put(k, k); end
            do k over b~v~keys; if \st~has(k) then st~put(k, k); end
          end
          otherwise do
            do k over a~v~keys; if \b~v~has(k) then st~put(k, k); end
            do k over b~v~keys; if \a~v~has(k) then st~put(k, k); end
          end
        end
        return .PyOps~set(st)
      end
      if a~t = "dict" & b~t = "dict" & op = "|" then do
        st = a~v~copy
        do i = 1 to b~v~items; st~put(b~v~keys[i], b~v~vals[i]); end
        return .PyOps~dict(st)
      end
    end
    when op = "<<" then if (a~t = "int" | a~t = "bool") & (b~t = "int" | b~t = "bool") then return .PyOps~int(a~v * 2 ** b~v)
    when op = ">>" then if (a~t = "int" | a~t = "bool") & (b~t = "int" | b~t = "bool") then return .PyOps~int(self~floorDiv(a~v, 2 ** b~v))
    otherwise nop
  end
  self~pyRaise("TypeError", "unsupported operand type(s) for" op || ":" a~t "and" b~t)

::method floorDiv
  use strict arg a, b
  numeric digits 1000
  q = a % b
  if q * b \= a & (a < 0) \= (b < 0) then q = q - 1
  return q

::method bitwise
  use strict arg op, a, b
  numeric digits 100
  w = 2 ** 128
  if a < 0 then a = a + w
  if b < 0 then b = b + w
  ca = a~d2c(16); cb = b~d2c(16)
  select
    when op = "&" then r = ca~bitAnd(cb)
    when op = "|" then r = ca~bitOr(cb)
    otherwise r = ca~bitXor(cb)
  end
  r = r~c2d
  if r >= w / 2 then r = r - w
  return r

::method repeat
  use strict arg x, n
  if n <= 0 then do
    if x~t = "str" then return .PyOps~str("")
    return .PyV~new(x~t, .array~new)
  end
  if x~t = "str" then return .PyOps~str(x~v~copies(n))
  r = .array~new
  do n
    do y over x~v; r~append(y); end
  end
  return .PyV~new(x~t, r)

::method compare
  use strict arg op, a, b
  select
    when op = "==" then return .PyOps~eq(a, b)
    when op = "!=" then return \.PyOps~eq(a, b)
    when op = "in" then return self~contains(b, a)
    when op = "not in" then return \self~contains(b, a)
    when op = "is" then return self~same(a, b)
    when op = "is not" then return \self~same(a, b)
    otherwise nop
  end
  if op = "<" then r = .PyOps~lt(a, b)
  else if op = ">" then r = .PyOps~lt(b, a)
  else if op = "<=" then do
    r = .PyOps~lt(b, a)
    if r \== .nil then r = \r
    if a~t = "set" & b~t = "set" then r = .PyOps~lt(a, b) | .PyOps~eq(a, b)
  end
  else do
    r = .PyOps~lt(a, b)
    if r \== .nil then r = \r
    if a~t = "set" & b~t = "set" then r = .PyOps~lt(b, a) | .PyOps~eq(a, b)
  end
  if r == .nil then self~pyRaise("TypeError", "'" || op || "' not supported between" a~t "and" b~t)
  return r

::method same
  use strict arg a, b
  if a == b then return .true
  /* small ints and interned short strings are the same object in CPython */
  if a~t = "int" & b~t = "int" then return a~v = b~v & a~v >= -5 & a~v <= 256
  if a~t = "str" & b~t = "str" then return a~v == b~v & a~v~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0
  if a~t = "tuple" & b~t = "tuple" then return a~v~items = 0 & b~v~items = 0
  return .false

::method contains
  use strict arg c, x
  numeric digits 100
  select
    when c~t = "str" then do
      if x~t \= "str" then self~pyRaise("TypeError", "'in <string>' requires string as left operand")
      if x~v == "" then return .true
      return c~v~pos(x~v) > 0
    end
    when c~t = "list" | c~t = "tuple" | c~t = "gen" then do y over c~v
      if .PyOps~eq(y, x) then return .true
    end
    when c~t = "dict" | c~t = "set" then return c~v~has(x)
    when c~t = "range" then do y over .PyOps~rangeItems(c)
      if .PyOps~eq(y, x) then return .true
    end
    when c~t = "iter" then do forever
      y = c~v~next(self)
      if y == .nil then leave
      if .PyOps~eq(y, x) then return .true
    end
    otherwise self~pyRaise("TypeError", "argument of type '" || c~t || "' is not iterable")
  end
  return .false

/* an iterator over x: lists are read live, as CPython's list iterator does */
::method iterOf
  use strict arg x
  select
    when x~t = "iter" then return x~v
    when x~t = "list" | x~t = "tuple" | x~t = "gen" then return .PyIter~new("seq", x~v)
    when x~t = "str" then return .PyIter~new("seq", self~iterateSnapshot(x))
    when x~t = "dict" then return .PyIter~new("seq", x~v~keys~copy)
    when x~t = "set" then return .PyIter~new("seq", .PyOps~setOrder(x~v))
    when x~t = "range" then return .PyIter~new("seq", .PyOps~rangeItems(x))
    otherwise self~pyRaise("TypeError", "'" || x~t || "' object is not iterable")
  end

/* the items of an iterable, as an Array */
::method iterate
  use strict arg x
  if x~t = "iter" then do
    out = .array~new
    do forever
      y = x~v~next(self)
      if y == .nil then leave
      out~append(y)
    end
    return out
  end
  return self~iterateSnapshot(x)

::method iterateSnapshot
  use strict arg x
  select
    when x~t = "list" | x~t = "tuple" | x~t = "gen" then return x~v~copy
    when x~t = "str" then do
      out = .array~new
      if .PyOps~isAscii(x~v) then do i = 1 to x~v~length
        out~append(.PyOps~str(x~v~subchar(i)))
      end
      else do c over .PyOps~chars(x~v)
        out~append(.PyOps~str(c))
      end
      return out
    end
    when x~t = "dict" then return x~v~keys~copy
    when x~t = "set" then return .PyOps~setOrder(x~v)
    when x~t = "range" then return .PyOps~rangeItems(x)
    otherwise self~pyRaise("TypeError", "'" || x~t || "' object is not iterable")
  end

::method asInt
  use strict arg x
  if x~t = "int" | x~t = "bool" then return x~v
  self~pyRaise("TypeError", "integer expected, got" x~t)

::method normIndex
  use strict arg n, k
  i = self~asInt(k)
  if i < 0 then i = i + n
  if i < 0 | i >= n then self~pyRaise("IndexError", "index out of range")
  return i

::method getItem
  use strict arg c, k
  select
    when c~t = "list" | c~t = "tuple" then return c~v[self~normIndex(c~v~items, k) + 1]
    when c~t = "str" then do
      if .PyOps~isAscii(c~v) then return .PyOps~str(c~v~subchar(self~normIndex(c~v~length, k) + 1))
      cs = .PyOps~chars(c~v)
      return .PyOps~str(cs[self~normIndex(cs~items, k) + 1])
    end
    when c~t = "dict" then do
      v = c~v~get(k)
      if v == .nil then self~pyRaise("KeyError", k)
      return v
    end
    when c~t = "range" then return .PyOps~rangeItems(c)[self~normIndex(.PyOps~rangeLen(c), k) + 1]
    otherwise self~pyRaise("TypeError", "'" || c~t || "' object is not subscriptable")
  end

::method setItem
  use strict arg c, k, v
  select
    when c~t = "list" then c~v[self~normIndex(c~v~items, k) + 1] = v
    when c~t = "dict" then c~v~put(k, v)
    otherwise self~pyRaise("TypeError", "'" || c~t || "' object does not support item assignment")
  end

/* the 0-based indices a slice selects from a sequence of n */
::method sliceIndices
  use strict arg n, sl, env
  numeric digits 100
  st = 1
  if sl[4] \== .nil then do
    sv = self~eval(sl[4], env)
    if sv~t \= "NoneType" then st = self~asInt(sv)
  end
  if st = 0 then self~pyRaise("ValueError", "slice step cannot be zero")
  lo = .nil; hi = .nil
  if sl[2] \== .nil then do
    lv = self~eval(sl[2], env)
    if lv~t \= "NoneType" then lo = self~asInt(lv)
  end
  if sl[3] \== .nil then do
    hv = self~eval(sl[3], env)
    if hv~t \= "NoneType" then hi = self~asInt(hv)
  end
  if st > 0 then do
    if lo == .nil then lo = 0
    else do
      if lo < 0 then lo = max(0, lo + n)
      lo = min(lo, n)
    end
    if hi == .nil then hi = n
    else do
      if hi < 0 then hi = max(0, hi + n)
      hi = min(hi, n)
    end
  end
  else do
    if lo == .nil then lo = n - 1
    else do
      if lo < 0 then lo = max(-1, lo + n)
      lo = min(lo, n - 1)
    end
    if hi == .nil then hi = -1
    else do
      if hi < 0 then hi = max(-1, hi + n)
      hi = min(hi, n - 1)
    end
  end
  out = .array~new
  if st > 0 then do i = lo by st while i < hi; out~append(i); end
  else do i = lo by st while i > hi; out~append(i); end
  return out

::method getSlice
  use strict arg c, sl, env
  select
    when c~t = "str" then do
      if .PyOps~isAscii(c~v) then do
        idx = self~sliceIndices(c~v~length, sl, env)
        out = ""
        do i over idx; out = out || c~v~subchar(i + 1); end
        return .PyOps~str(out)
      end
      cs = .PyOps~chars(c~v)
      idx = self~sliceIndices(cs~items, sl, env)
      out = ""
      do i over idx; out = out || cs[i + 1]; end
      return .PyOps~str(out)
    end
    when c~t = "list" | c~t = "tuple" then do
      idx = self~sliceIndices(c~v~items, sl, env)
      out = .array~new
      do i over idx; out~append(c~v[i + 1]); end
      return .PyV~new(c~t, out)
    end
    when c~t = "range" then do
      items = .PyOps~rangeItems(c)
      idx = self~sliceIndices(items~items, sl, env)
      out = .array~new
      do i over idx; out~append(items[i + 1]); end
      return .PyOps~list(out)
    end
    otherwise self~pyRaise("TypeError", "'" || c~t || "' object is not subscriptable")
  end

::method setSlice
  use strict arg c, sl, v, env
  if c~t \= "list" then self~pyRaise("TypeError", "slice assignment to" c~t)
  new = self~iterate(v)
  st = 1
  if sl[4] \== .nil then st = self~asInt(self~eval(sl[4], env))
  idx = self~sliceIndices(c~v~items, sl, env)
  if st \= 1 then do
    if idx~items \= new~items then self~pyRaise("ValueError", "extended slice size mismatch")
    do j = 1 to idx~items; c~v[idx[j] + 1] = new[j]; end
    return
  end
  /* simple slice: replace lo..hi */
  n = c~v~items
  lo = 0
  if sl[2] \== .nil then do
    lv = self~eval(sl[2], env)
    if lv~t \= "NoneType" then do
      lo = self~asInt(lv)
      if lo < 0 then lo = max(0, lo + n)
      lo = min(lo, n)
    end
  end
  hi = lo
  if idx~items > 0 then hi = idx[idx~items] + 1
  out = .array~new
  do i = 1 to lo; out~append(c~v[i]); end
  do x over new; out~append(x); end
  do i = hi + 1 to n; out~append(c~v[i]); end
  c~v~empty
  do x over out; c~v~append(x); end

/* ---------- formatting ---------- */
::method formatValue
  use strict arg v, spec
  numeric digits 100
  if spec == "" then return .PyOps~toStr(v)
  fill = " "; align = ""; sign = "-"; alt = .false; zero = .false; width = 0; group = ""; prec = ""; type = ""
  p = 1
  if spec~length >= 2 & "<>=^"~pos(spec~subchar(2)) > 0 then do
    fill = spec~subchar(1); align = spec~subchar(2); p = 3
  end
  else if "<>=^"~pos(spec~subchar(1)) > 0 then do; align = spec~subchar(1); p = 2; end
  if "+- "~pos(spec~subchar(p)) > 0 & spec~subchar(p) \== "" then do; sign = spec~subchar(p); p = p + 1; end
  if spec~subchar(p) == "#" then do; alt = .true; p = p + 1; end
  if spec~subchar(p) == "0" then do; zero = .true; p = p + 1; end
  w = ""
  do while spec~subchar(p)~datatype("W"); w = w || spec~subchar(p); p = p + 1; end
  if w \= "" then width = w
  if spec~subchar(p) == "," | spec~subchar(p) == "_" then do; group = spec~subchar(p); p = p + 1; end
  if spec~subchar(p) == "." then do
    p = p + 1; pr = ""
    do while spec~subchar(p)~datatype("W"); pr = pr || spec~subchar(p); p = p + 1; end
    prec = pr
  end
  type = spec~substr(p)
  if type~length > 1 then self~pyRaise("ValueError", "Invalid format specifier")
  if zero & align = "" then do; fill = "0"; align = "="; end
  isNum = .PyOps~isNumber(v)
  if \isNum & v~t \= "str" then do
    body = .PyOps~toStr(v)
    isNum = .false
  end
  else if v~t = "str" then do
    if type \= "" & type \= "s" then self~pyRaise("ValueError", "Unknown format code '" || type || "' for str")
    body = v~v
    if prec \= "" then body = body~left(min(prec, body~length))
  end
  else do
    x = v~v
    neg = x < 0
    if neg then x = -x
    select
      when type = "d" | (type = "" & (v~t = "int" | v~t = "bool") & prec = "") then do
        if v~t = "float" then self~pyRaise("ValueError", "Unknown format code 'd' for float")
        body = x
      end
      when type = "f" | type = "F" | (type = "" & prec \= "" & v~t \= "float") then do
        if prec = "" then prec = 6
        body = self~fixed(x, prec)
      end
      when type = "%" then do
        if prec = "" then prec = 6
        body = self~fixed(x * 100, prec) || "%"
      end
      when type = "x" | type = "X" then do
        body = x~d2x~strip("L", "0")
        if body = "" then body = "0"
        if type = "x" then body = body~lower
        if alt then body = "0" || type || body
      end
      when type = "o" then do
        body = self~toBase(x, 8)
        if alt then body = "0o" || body
      end
      when type = "b" then do
        body = self~toBase(x, 2)
        if alt then body = "0b" || body
      end
      when type = "c" then body = .PyLexer~utf8(x)
      when type = "e" | type = "E" then do
        if prec = "" then prec = 6
        body = self~sci(x, prec)
        if type = "E" then body = body~upper
      end
      when type = "g" | type = "G" | type = "" then do
        if prec = "" & type = "" then body = .PyOps~floatRepr(x)
        else do
          if prec = "" then prec = 6
          if prec = 0 then prec = 1
          numeric digits (prec)
          y = x + 0
          numeric digits 100
          body = y
          if body~pos("E") > 0 then body = self~sci(x, prec - 1)
          if type = "" & body~pos(".") = 0 & body~pos("e") = 0 then body = body || ".0"
        end
      end
      otherwise self~pyRaise("ValueError", "Unknown format code" type)
    end
    if group \= "" then do
      parse var body ip "." fp
      out = ""
      do while ip~length > 3
        out = group || ip~right(3) || out
        ip = ip~left(ip~length - 3)
      end
      body = ip || out
      if fp \== "" then body = body || "." || fp
    end
    s = ""
    if neg then s = "-"
    else if sign = "+" then s = "+"
    else if sign = " " then s = " "
    if align = "=" then do
      pad = width - s~length - body~length
      if pad > 0 then body = fill~copies(pad) || body
      return s || body
    end
    body = s || body
  end
  if align = "" then do
    if isNum then align = ">"
    else align = "<"
  end
  pad = width - body~length
  if pad <= 0 then return body
  select
    when align = "<" then return body || fill~copies(pad)
    when align = ">" then return fill~copies(pad) || body
    when align = "^" then return fill~copies(pad % 2) || body || fill~copies(pad - pad % 2)
    otherwise return fill~copies(pad) || body
  end

::method fixed
  use strict arg x, prec
  numeric digits 100
  /* round half to even, as CPython does for the exact decimal value */
  scale = 10 ** prec
  y = x * scale
  f = y % 1
  r = y - f
  if r > 0.5 | (r = 0.5 & f // 2 = 1) then f = f + 1
  if prec = 0 then return f
  s = f / scale
  return s~format(, prec)

::method sci
  use strict arg x, prec
  numeric digits 100
  if x = 0 then return "0" || "."~left(prec > 0) || "0"~copies(prec) || "e+00"
  e = 0; m = x
  do while m >= 10; m = m / 10; e = e + 1; end
  do while m < 1; m = m * 10; e = e - 1; end
  ms = self~fixed(m, prec)
  if ms >= 10 then do; m = m / 10; e = e + 1; ms = self~fixed(m, prec); end
  es = abs(e)
  if es < 10 then es = "0" || es
  if e < 0 then return ms || "e-" || es
  return ms || "e+" || es

::method toBase
  use strict arg x, b
  numeric digits 100
  if x = 0 then return "0"
  out = ""
  do while x > 0
    out = x // b || out
    x = x % b
  end
  return out

::method percentFormat
  use strict arg fmt, arg
  if arg~t = "tuple" then args = arg~v
  else args = .array~of(arg)
  out = ""; ai = 1; p = 1; n = fmt~length
  do while p <= n
    c = fmt~subchar(p)
    if c \== "%" then do; out = out || c; p = p + 1; iterate; end
    p = p + 1
    if fmt~subchar(p) == "%" then do; out = out || "%"; p = p + 1; iterate; end
    if fmt~subchar(p) == "(" then self~unsupported("%(name) formatting")
    flags = ""
    do while "-+ 0#"~pos(fmt~subchar(p)) > 0 & fmt~subchar(p) \== ""; flags = flags || fmt~subchar(p); p = p + 1; end
    w = ""
    do while fmt~subchar(p)~datatype("W"); w = w || fmt~subchar(p); p = p + 1; end
    pr = ""
    if fmt~subchar(p) == "." then do
      p = p + 1
      do while fmt~subchar(p)~datatype("W"); pr = pr || fmt~subchar(p); p = p + 1; end
      if pr = "" then pr = 0
    end
    t = fmt~subchar(p); p = p + 1
    if ai > args~items then self~pyRaise("TypeError", "not enough arguments for format string")
    v = args[ai]; ai = ai + 1
    select
      when t = "s" then body = .PyOps~toStr(v)
      when t = "r" then body = .PyOps~repr(v)
      when t = "d" | t = "i" | t = "u" then do
        if \.PyOps~isNumber(v) then self~pyRaise("TypeError", "%d format: a number is required")
        body = .PyOps~int(v~v % 1)~v
      end
      when t = "f" | t = "F" then do
        if pr = "" then pr = 6
        body = self~formatValue(v, "." || pr || "f")
      end
      when t = "x" | t = "X" | t = "o" then body = self~formatValue(.PyOps~int(v~v), t)
      when t = "c" then body = .PyOps~toStr(v)
      otherwise self~unsupported("% format" t)
    end
    if (t = "s" | t = "r") & pr \= "" then body = body~left(min(pr, body~length))
    if flags~pos("+") > 0 & body~left(1) \= "-" & "dif"~pos(t) > 0 then body = "+" || body
    if w \= "" then do
      if flags~pos("-") > 0 then body = body~left(max(w, body~length))
      else if flags~pos("0") > 0 & "dif"~pos(t) > 0 then do
        sg = ""
        if body~left(1) = "-" | body~left(1) = "+" then do; sg = body~left(1); body = body~substr(2); end
        body = sg || body~right(max(w - sg~length, body~length), "0")
      end
      else body = body~right(max(w, body~length))
    end
    out = out || body
  end
  if ai <= args~items & arg~t = "tuple" then self~pyRaise("TypeError", "not all arguments converted during string formatting")
  return out

/* str.format */
::method strFormat
  use strict arg fmt, args, kw
  out = ""; auto = 0; p = 1; n = fmt~length
  do while p <= n
    c = fmt~subchar(p)
    if c == "{" & fmt~subchar(p + 1) == "{" then do; out = out || "{"; p = p + 2; iterate; end
    if c == "}" & fmt~subchar(p + 1) == "}" then do; out = out || "}"; p = p + 2; iterate; end
    if c \== "{" then do; out = out || c; p = p + 1; iterate; end
    spec = ""; conv = ""
    /* the field may hold {nested} fields in its spec: take up to the
       matching brace */
    d = 0; q = p
    do while q <= n
      ch = fmt~subchar(q)
      if ch == "{" then d = d + 1
      if ch == "}" then do
        d = d - 1
        if d = 0 then leave
      end
      q = q + 1
    end
    field = fmt~substr(p + 1, q - p - 1)
    p = q + 1
    if field~pos(":") > 0 then do
      parse var field field ":" spec
      if spec~pos("{") > 0 then do
        inner = self~strFormatAuto(spec, args, kw, auto)
        spec = inner[1]; auto = inner[2]
      end
    end
    if field~pos("!") > 0 then parse var field field "!" conv
    /* the field: index or name, then [key] or .attr parts */
    base = field; rest = ""
    k = verify(field, "[.", "M")
    if k > 0 then do; base = field~left(k - 1); rest = field~substr(k); end
    if base = "" then do; v = args[auto + 1]; auto = auto + 1; end
    else if base~datatype("W") then v = args[base + 1]
    else do
      if \kw~hasIndex(base) then self~pyRaise("KeyError", "'" || base || "'")
      v = kw[base]
    end
    if v == .nil then self~pyRaise("IndexError", "Replacement index out of range")
    do while rest \== ""
      if rest~left(1) = "[" then do
        parse var rest "[" key "]" rest
        if key~datatype("W") & v~t \= "dict" then v = self~getItem(v, .PyOps~int(key))
        else v = self~getItem(v, .PyOps~str(key))
      end
      else self~unsupported("attribute in format field")
    end
    if conv = "r" then v = .PyOps~str(.PyOps~repr(v))
    else if conv = "s" then v = .PyOps~str(.PyOps~toStr(v))
    out = out || self~formatValue(v, spec)
  end
  return out

/* nested fields of a spec, sharing the automatic field number */
::method strFormatAuto
  use strict arg spec, args, kw, auto
  out = ""; p = 1
  do while p <= spec~length
    ch = spec~subchar(p)
    if ch \== "{" then do; out = out || ch; p = p + 1; iterate; end
    q = spec~pos("}", p)
    name = spec~substr(p + 1, q - p - 1)
    if name = "" then do; v = args[auto + 1]; auto = auto + 1; end
    else if name~datatype("W") then v = args[name + 1]
    else v = kw[name]
    out = out || .PyOps~toStr(v)
    p = q + 1
  end
  return .array~of(out, auto)

/* ---------- argument helpers ---------- */
::method argAt
  use strict arg args, kw, i, name, default = .nil
  if i <= args~items then return args[i]
  if name \= "" then if kw~hasIndex(name) then return kw[name]
  return default

::method needArgs
  use strict arg args, lo, hi, what
  if args~items < lo | args~items > hi then self~pyRaise("TypeError", what "takes" lo "to" hi "arguments (" || args~items "given)")

::requires "PyBuiltins.cls"
::requires "PyParse.cls"
::requires "PyValues.cls"
::requires "rxmath" library
