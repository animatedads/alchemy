/* JavaCasts.cls -- Java the compiler accepts and the author did not mean.
 *  Architecture: Tom Dyer (incorrect casts).  Code: Claude (Opus 5.6),
 *  2026-12-21.
 *
 *  Walks the compiler's own typed tree, through BSF4ooRexx, over code that
 *  already compiles. fixes: casts that throw ClassCastException every time
 *  they run, with the form that does what was asked, and loops that always
 *  read one past the end. warnings: legal, and probably not meant; the text
 *  is not changed, and where the meaning is plain the warning carries the
 *  form probably wanted (JavaFixer compiles them into "suggested").
 *
 *  Fix: CAST_ALWAYS_FAILS LOOP_PAST_END; and, in text that came as Python, STRING_EQUALS
 *  and PYTHON_DIVISION. Warnings: CAST_WILL_FAIL INT_DIVISION
 *  INT_OVERFLOW CAST_BINDS_FIRST CAST_LOSES_VALUE STRING_IDENTITY
 *  BOXED_IDENTITY NEGATIVE_INDEX NEAR_NAME
 *  LOOP_PAST_END EMPTY_NOT_DECIDED
 */
::requires "BSF.CLS"
::requires "JavaNames.cls"
::requires "JavaLex.cls"

::class JavaCasts public
::constant module_version "0.1.2"
::constant module_lastChanged "2026-12-24"

::method init class
  expose kids
  kids = .directory~new
  k = "COMPILATION_UNIT:getTypeDecls* CLASS:getMembers* INTERFACE:getMembers* ENUM:getMembers* RECORD:getMembers* METHOD:getBody BLOCK:getStatements* VARIABLE:getInitializer"
  k = k "EXPRESSION_STATEMENT:getExpression IF:getCondition,getThenStatement,getElseStatement WHILE_LOOP:getCondition,getStatement DO_WHILE_LOOP:getCondition,getStatement"
  k = k "FOR_LOOP:getInitializer*,getCondition,getUpdate*,getStatement ENHANCED_FOR_LOOP:getExpression,getStatement RETURN:getExpression THROW:getExpression PARENTHESIZED:getExpression YIELD:getValue"
  k = k "SYNCHRONIZED:getExpression,getBlock TRY:getResources*,getBlock,getCatches*,getFinallyBlock CATCH:getBlock SWITCH:getExpression,getCases* SWITCH_EXPRESSION:getExpression,getCases* CASE:getStatements*,getBody"
  k = k "METHOD_INVOCATION:getMethodSelect,getArguments* NEW_CLASS:getArguments*,getClassBody NEW_ARRAY:getInitializers* MEMBER_SELECT:getExpression TYPE_CAST:getExpression ARRAY_ACCESS:getExpression,getIndex"
  k = k "ASSIGNMENT:getVariable,getExpression CONDITIONAL_EXPRESSION:getCondition,getTrueExpression,getFalseExpression LAMBDA_EXPRESSION:getBody INSTANCE_OF:getExpression LABELED_STATEMENT:getStatement"
  do b over "MULTIPLY DIVIDE REMAINDER PLUS MINUS LEFT_SHIFT RIGHT_SHIFT LESS_THAN GREATER_THAN LESS_THAN_EQUAL GREATER_THAN_EQUAL EQUAL_TO NOT_EQUAL_TO AND XOR OR CONDITIONAL_AND CONDITIONAL_OR"~makeArray(" ")
    k = k b || ":getLeftOperand,getRightOperand"
  end
  do b over "UNARY_MINUS UNARY_PLUS LOGICAL_COMPLEMENT BITWISE_COMPLEMENT"~makeArray(" ")
    k = k b || ":getExpression"
  end
  do b over "PLUS MINUS MULTIPLY DIVIDE REMAINDER"~makeArray(" ")
    k = k b || "_ASSIGNMENT:getExpression"
  end
  do e over k~makeArray(" ")
    parse var e name ":" list
    kids[name] = list~makeArray(",")
  end
  forward class (super)

::method kidsOf class
  expose kids
  use strict arg kind
  if kids~hasIndex(kind) then return kids[kind]
  return .array~new

::method init
  expose v lex T text rep trees pos cu fixes warnings vars types pythonic
  use strict arg v, pythonic = .false
  lex = v["lex"]; T = lex~tokens; text = v["text"]; rep = v["report"]
  fixes = .array~new; warnings = .array~new; vars = .directory~new

::method run
  expose v T rep trees pos cu fixes warnings types
  r = .directory~new
  r["fixes"] = fixes; r["warnings"] = warnings
  if \self~worth then return r
  trees = bsf.loadClass("com.sun.source.util.Trees")~instance(rep~task)
  types = rep~task~getTypes
  pos = trees~getSourcePositions
  do cu over rep~units
    self~visit(cu, .bsf~new("com.sun.source.util.TreePath", cu), "")
  end
  return r

/* nothing here can matter without a cast, a comparison, a division, a
   negative subscript or a method name to look at */
::method worth private
  expose T
  do i = 1 to T~items - 1
    v = T[i]~v
    if wordpos(v, "== != / <=") > 0 then return .true
    if v == ")" & (T[i + 1]~k \== "op" | T[i + 1]~v == "(") then return .true
    if v == "[" & T[i + 1]~v == "-" then return .true
    if T[i]~k == "id" & T[i + 1]~v == "(" then if wordpos(v~upper, "MAIN EQUALS TOSTRING HASHCODE COMPARETO") > 0 then return .true
  end
  return .false

::method visit private
  use strict arg tree, path, parent
  kind = tree~getKind~toString
  select case kind
    when "TYPE_CAST" then self~cast(tree, path, parent)
    when "EQUAL_TO", "NOT_EQUAL_TO" then self~identity(tree, path, kind)
    when "VARIABLE" then self~variable(tree, path)
    when "ARRAY_ACCESS" then self~index(tree, path)
    when "METHOD" then self~method(tree, path)
    when "DIVIDE" then do; self~pythonDivision(tree, path); self~emptyDivision(tree, path); end
    when "FOR_LOOP" then self~loopEnd(tree, path)
    otherwise nop
  end
  do g over .JavaCasts~kidsOf(kind)
    many = g~right(1) == "*"
    if many then g = g~left(g~length - 1)
    c = tree~send(g)
    if c == .nil then iterate
    if many then do x over c
      if x \== .nil then self~visit(x, self~below(path, x), kind)
    end
    else self~visit(c, self~below(path, c), kind)
  end

::method below private
  use strict arg path, tree
  return .bsf~new("com.sun.source.util.TreePath", path, tree)

/* a node's text and span in the user's text */
::method span private
  expose pos cu rep v
  use strict arg tree
  s = rep~at(pos~getStartPosition(cu, tree)); e = rep~at(pos~getEndPosition(cu, tree))
  if v["pre"] > 0 & s > v["head"] then do; s = s - v["pre"]; e = e - v["pre"]; end
  return .array~of(s, e)

::method source private
  expose text
  use strict arg tree
  p = self~span(tree)
  return text~substr(p[1], p[2] - p[1])

::method typeOf private
  expose trees
  use strict arg path
  t = trees~getTypeMirror(path)
  if t == .nil then return ""
  return t~toString

::method warn private
  expose warnings
  use strict arg code, tree, what, new = "", over1 = .nil
  /* new: what the author probably meant, in place of over1 (or tree) */
  splice = .nil
  if new \== "" then do
    if over1 == .nil then over1 = tree
    sp = self~span(over1)
    splice = .array~of(sp[1], sp[2] - sp[1], new)
    what = what || "; probably" new
  end
  warnings~append(.array~of(code, self~span(tree)[1], what, splice))

::method whole private
  use strict arg t
  p = t
  if .JavaWords~primOf(t) \== "" then p = .JavaWords~primOf(t)
  return wordpos(p, "byte short char int long") > 0

::method inner private       /* past brackets: array of tree, path, bracketed */
  use strict arg tree, path
  b = .false
  do while tree~getKind~toString == "PARENTHESIZED"
    tree = tree~getExpression
    path = self~below(path, tree)
    b = .true
  end
  return .array~of(tree, path, b)

::method cast private
  expose trees types fixes vars text v rep
  use strict arg tree, path, parent
  tt = self~typeOf(path)
  short = .JavaText~plain(tt)
  x = self~inner(tree~getExpression, self~below(path, tree~getExpression))
  e = x[1]; ep = x[2]
  ek = e~getKind~toString
  sp = self~span(tree)
  bare = tt
  p = bare~pos("<")
  if p > 0 then bare = bare~left(p - 1)
  if ek == "METHOD_INVOCATION" then do
    sel = e~getMethodSelect
    if sel~getKind~toString == "MEMBER_SELECT" then do
      name = sel~getIdentifier~toString
      recv = sel~getExpression
      rt = self~typeOf(self~below(self~below(ep, sel), recv))
      nargs = e~getArguments~size
      rs = self~source(recv)
      if name == "toArray" & nargs = 0 & tt~right(2) == "[]" & tt \== "java.lang.Object[]" & rt~left(10) == "java.util." then do
        el = tt~left(tt~length - 2)
        n = rs || ".toArray(new" .JavaText~plain(el) || "[0])"
        if rt~left(17) == "java.util.stream." then n = rs || ".toArray(" || .JavaText~plain(el) || "[]::new)"
        else if el~pos("<") > 0 then n = ""
        if n \== "" then self~fix(sp, n, "toArray() makes an Object[], so (" || short || ") throws ClassCastException every time:" n)
        return
      end
      made = .false
      full = rs || "." || name
      if wordpos(full, "Arrays.asList List.of List.copyOf Set.of Set.copyOf Map.of Map.copyOf Map.ofEntries Collections.unmodifiableList Collections.unmodifiableSet Collections.unmodifiableMap Collections.emptyList Collections.emptySet Collections.emptyMap Collections.singletonList Collections.singleton Collections.singletonMap Collections.nCopies Collections.synchronizedList") > 0 then made = .true
      if wordpos(name, "keySet values entrySet") > 0 & nargs = 0 & self~jdkMap(rt) then made = .true
      if name == "subList" & (rt~left(15) == "java.util.List<" | rt~left(20) == "java.util.ArrayList<") then made = .true
      if name == "toList" & nargs = 0 & rt~left(17) == "java.util.stream." then made = .true
      target = wordpos(bare, "java.util.ArrayList java.util.LinkedList java.util.HashSet java.util.LinkedHashSet java.util.TreeSet java.util.HashMap java.util.LinkedHashMap java.util.TreeMap") > 0
      if name == "values" & bare == "java.util.List" & made then do; target = .true; bare = "java.util.ArrayList"; end
      if made & target then do
        cn = bare~substr(bare~lastPos(".") + 1)
        n = "new" cn || "<>(" || self~source(e) || ")"
        self~fix(sp, n, full || "() does not make" self~article(cn) || ", so the cast throws ClassCastException every time: copied with new" cn || "<>()")
        return
      end
      if full == "Math.random" & self~whole(tt) & parent == "MULTIPLY" then self~warn("CAST_BINDS_FIRST", tree, "(" || short || ") applies to Math.random() alone, which is always 0 then; the product needs brackets")
    end
  end
  if ek == "NEW_CLASS" then if e~getClassBody == .nil then self~never(tree, tt, self~typeOf(ep), .true, "the object made here")
  if ek == "IDENTIFIER" then do
    n = e~getName~toString
    if vars~hasIndex(n) then self~never(tree, tt, vars[n][1], vars[n][2], n "(which holds" self~article(.JavaText~plain(vars[n][1])) || ")")
  end
  if .JavaWords~primitive(tt) then do
    if (tt == "double" | tt == "float") & x[3] & ek == "DIVIDE" then self~division(e, ep, "the cast comes after a whole-number division, and the fraction is already gone: cast one side first", tree, tt)
    if tt == "long" & x[3] & wordpos(ek, "MULTIPLY PLUS LEFT_SHIFT") > 0 then if self~typeOf(ep) == "int" then self~warn("INT_OVERFLOW", tree, "the int result can overflow before it is cast to long: cast one side first", self~castFirst("long", e), tree)
    if ek == "INT_LITERAL" | ek == "LONG_LITERAL" then do
      n = e~getValue   -- the bridge gives a number back as an ooRexx string
      numeric digits 25
      if n~datatype("W") then do
        big = .directory~new~~put(127, "byte")~~put(32767, "short")~~put(65535, "char")~~put(2147483647, "int")
        if big~hasIndex(tt) then if n > big[tt] then self~warn("CAST_LOSES_VALUE", tree, n "does not fit" self~article(tt) || ": the cast changes its value")
      end
    end
  end

::method article private
  use strict arg w
  if "AEIOaeio"~pos(w~left(1)) > 0 then return "an" w
  return "a" w

::method jdkMap private
  use strict arg rt
  return wordpos(rt~left(max(1, rt~pos("<") - 1)), "java.util.Map java.util.HashMap java.util.TreeMap java.util.LinkedHashMap") > 0

::method fix private
  expose fixes
  use strict arg sp, new, what, code = "CAST_ALWAYS_FAILS"
  c = .directory~new
  c["code"] = code; c["flag"] = ""; c["what"] = what
  c["splices"] = .array~of(.array~of(sp[1], sp[2] - sp[1], new))
  fixes~append(c)

/* a cast to a type the object can never have */
::method never private
  expose rep types
  use strict arg tree, tt, have, exact, what
  if .JavaWords~primitive(tt) | .JavaWords~primitive(have) | have == "" | tt~pos("[") > 0 | have~pos("[") > 0 then return
  a = self~mirror(have); b = self~mirror(tt)
  if a == .nil | b == .nil then return
  if types~isSubtype(a, b) then return
  if \exact then if types~isCastable(a, b) then return
  self~warn("CAST_WILL_FAIL", tree, what "is never" self~article(.JavaText~plain(tt)) || ": the cast throws ClassCastException every time")

::method mirror private
  expose rep types
  use strict arg n
  b = n
  p = b~pos("<")
  if p > 0 then b = b~left(p - 1)
  if b~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_$0123456789.") > 0 then return .nil
  te = rep~task~getElements~getTypeElement(b)
  if te == .nil then return .nil
  return types~erasure(te~asType)

/* a local set once: what it really holds */
::method variable private
  expose T vars trees
  use strict arg tree, path
  init = tree~getInitializer
  if init == .nil then return
  n = tree~getName~toString
  x = self~inner(init, self~below(path, init))
  k = x[1]~getKind~toString
  have = self~typeOf(x[2])
  declared = self~typeOf(path)
  if (declared == "double" | declared == "float") & k == "DIVIDE" then self~division(x[1], x[2], "a whole-number division, stored in a" declared || ": the fraction is already gone")
  sets = 0; decl = 0
  do i = 2 to T~items - 1
    if T[i]~v \== n | T[i]~k \== "id" then iterate
    if T[i - 1]~v == "." then iterate
    if wordpos(T[i + 1]~v, "= += ++ -- -= *= /= ??=") > 0 then sets = sets + 1
    if (T[i - 1]~k == "id" | T[i - 1]~v == ">" | T[i - 1]~v == "]") & wordpos(T[i - 1]~v, "return instanceof case throw new") = 0 then decl = decl + 1
  end
  if sets = 1 & decl = 1 then vars[n] = .array~of(have, k == "NEW_CLASS" | k~right(8) == "_LITERAL")

::method division private
  use strict arg tree, path, what, over1 = (tree), type = "double"
  a = tree~getLeftOperand; b = tree~getRightOperand
  if self~whole(self~typeOf(self~below(path, a))) & self~whole(self~typeOf(self~below(path, b))) then self~warn("INT_DIVISION", tree, what, self~castFirst(type, tree), over1)

/* (double) a / b : the cast on the left operand, not on the result */
::method castFirst private
  use strict arg type, tree
  s = self~span(tree); l = self~span(tree~getLeftOperand)
  t = self~source(tree); left = self~source(tree~getLeftOperand)
  lx = .JavaLex~new(left)
  if lx~operandEnd(1) \= lx~tokens~items then left = "(" || left || ")"
  return "(" || type || ")" left || t~substr(l[2] - s[1] + 1)

/* for (int i = 0; i <= x.length; i++) ... x[i] ...: the last turn is one past
   the end, every time. Fixed when nothing in the body could stop it first. */
::method loopEnd private
  expose text fixes
  use strict arg tree, path
  c = tree~getCondition
  if c == .nil then return
  if c~getKind~toString \== "LESS_THAN_EQUAL" then return
  if c~getLeftOperand~getKind~toString \== "IDENTIFIER" then return
  i = c~getLeftOperand~getName~toString
  end1 = self~source(c~getRightOperand)~space(0)
  select
    when end1~right(7) == ".length" then x = end1~left(end1~length - 7)
    when end1~right(9) == ".length()" then x = end1~left(end1~length - 9)
    when end1~right(7) == ".size()" then x = end1~left(end1~length - 7)
    otherwise return
  end
  if tree~getUpdate~size \= 1 | tree~getInitializer~size \= 1 then return
  if wordpos(self~source(tree~getUpdate~get(0))~space(0)~strip(, ";"), i || "++ ++" || i i || "+=1") = 0 then return
  body = self~source(tree~getStatement)
  squeezed = body~space(0)~changeStr("0a"x, "")
  at = 0
  do form over .array~of(x || "[" || i || "]", x || ".get(" || i || ")", x || ".charAt(" || i || ")")
    p = squeezed~pos(form)
    if p > 0 then if at = 0 | p < at then at = p
  end
  if at = 0 then return
  /* anything that could stop, skip or change the last turn */
  lx = .JavaLex~new(body); T = lx~tokens
  certain = .true
  do k = 1 to T~items
    v = T[k]~v
    if wordpos(v, "break return throw continue try if while for switch && || ? catch") > 0 & T[k]~k \== "str" then certain = .false
    if v == i & k < T~items then if wordpos(T[k + 1]~v, "= += -= ++ --") > 0 then certain = .false
    if v == i & k > 1 then if wordpos(T[k - 1]~v, "++ --") > 0 then certain = .false
    if wordpos(v, "add remove clear removeFirst removeLast addAll") > 0 then certain = .false
  end
  s = self~source(tree~getInitializer~get(0))~space(0)~strip(, ";")
  first = s~substr(s~pos("=") + 1)
  if wordpos(first, "0 1") = 0 then certain = .false
  new = i "<" self~source(c~getRightOperand)
  why = "the last turn reads" x "one past its end (its last item is at" end1 "- 1)"
  if certain then self~fix(self~span(c), new, why || ", every time:" new, "LOOP_PAST_END")
  else self~warn("LOOP_PAST_END", c, why "unless something stops the loop first", new)

/* total / x.length with nothing said about an empty x */
::method emptyDivision private
  expose text T lex
  use strict arg tree, path
  b = self~source(tree~getRightOperand)
  q = b~space(0)
  select
    when q~right(7) == ".length" then x = q~left(q~length - 7)
    when q~right(7) == ".size()" then x = q~left(q~length - 7)
    when q~right(9) == ".length()" then x = q~left(q~length - 9)
    when q~right(8) == ".count()" then x = q~left(q~length - 8)
    otherwise return
  end
  /* guarded: its size or isEmpty is asked about before, in the same method */
  here = self~span(tree)[1]
  k = lex~indexAt(here)
  depth = 0; from = 1
  do j = k - 1 to 1 by -1
    if T[j]~v == "}" then depth = depth + 1
    if T[j]~v == "{" then do
      depth = depth - 1
      if depth < 0 then from = T[j]~s
    end
    if depth < 0 & j > 1 then if wordpos(T[j]~v, "class interface enum record") > 0 then leave
  end
  before = text~substr(from, here - from)~space(0)~changeStr("0a"x, "")
  if before~pos(x || ".isEmpty()") > 0 then return
  do ask over .array~of(q || "==0", q || "<1", q || ">0", q || "!=0", "0==" || q, q || "<=0", "0<" || q)
    if before~pos(ask) > 0 then return
  end
  if self~typeOf(path) == "double" | self~typeOf(path) == "float" then r = "NaN (not a number)"
  else r = "an ArithmeticException"
  self~warn("EMPTY_NOT_DECIDED", tree, "an empty" x "gives" r "here: say what the answer for nothing should be (NaN, 0, an exception, an OptionalDouble); it is not a fault SLAM can settle")

/* the text was Python, where / never drops the fraction */
::method pythonDivision private
  expose pythonic
  use strict arg tree, path
  if \pythonic then return
  a = tree~getLeftOperand; b = tree~getRightOperand
  if \self~whole(self~typeOf(self~below(path, a))) | \self~whole(self~typeOf(self~below(path, b))) then return
  l = self~source(a); lx = .JavaLex~new(l)
  if lx~operandEnd(1) \= lx~tokens~items then l = "(" || l || ")"
  n = "(double)" l "/" self~source(b)
  self~fix(self~span(tree), n, "Python's / keeps the fraction and Java's does not between whole numbers:" n, "PYTHON_DIVISION")

::method identity private
  expose pythonic
  use strict arg tree, path, kind
  a = tree~getLeftOperand; b = tree~getRightOperand
  at = self~typeOf(self~below(path, a)); bt = self~typeOf(self~below(path, b))
  op = "=="
  if kind == "NOT_EQUAL_TO" then op = "!="
  if at == "java.lang.String" & bt == "java.lang.String" & pythonic then do
    n = self~equalsForm(a, b, op)
    self~fix(self~span(tree), n, "Python's" op "compares the text and Java's compares the object:" n, "STRING_EQUALS")
    return
  end
  if at == "java.lang.String" & bt == "java.lang.String" then self~warn("STRING_IDENTITY", tree, op "on Strings asks if they are the same object, not the same text", self~equalsForm(a, b, op), tree)
  else if .JavaWords~primOf(at) \== "" & .JavaWords~primOf(bt) \== "" then self~warn("BOXED_IDENTITY", tree, op "on" .JavaText~plain(at) "objects asks if they are the same object: equals (it seems to work from -128 to 127)", self~equalsForm(a, b, op), tree)

::method equalsForm private
  use strict arg a, b, op
  neg = ""
  if op == "!=" then neg = "!"
  l = self~source(a); r = self~source(b)
  if b~getKind~toString == "STRING_LITERAL" then return neg || r || ".equals(" || l || ")"
  if a~getKind~toString == "STRING_LITERAL" then return neg || l || ".equals(" || r || ")"
  return neg || "java.util.Objects.equals(" || l || "," r || ")"

::method index private
  use strict arg tree, path
  ix = tree~getIndex
  t = self~source(ix)~space(0)
  if t~left(1) == "-" & t~substr(2)~datatype("W") then self~warn("NEGATIVE_INDEX", tree, "a negative subscript always fails in Java; Python's [-1] is [length - 1]")

::method method private
  use strict arg tree, path
  n = tree~getName~toString
  c = tree~getParameters~size
  select case n~upper
    when "MAIN" then want = "main"
    when "EQUALS" then want = "equals"
    when "TOSTRING" then want = "toString"
    when "HASHCODE" then want = "hashCode"
    when "COMPARETO" then want = "compareTo"
    otherwise return
  end
  if want == n then return
  if wordpos(want, "toString hashCode") > 0 & c \= 0 then return
  if wordpos(want, "equals compareTo main") > 0 & c \= 1 then return
  if want == "main" then why = "Java starts only a method spelled main"
  else why = "Java calls" want || "(), so this method is never used for it"
  self~warn("NEAR_NAME", tree, n || "() is legal but" why)
