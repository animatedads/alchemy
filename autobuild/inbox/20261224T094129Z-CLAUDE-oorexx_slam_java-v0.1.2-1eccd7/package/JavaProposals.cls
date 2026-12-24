/* JavaProposals.cls -- candidate fixes for one compiler diagnostic.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-21.
 *  Nothing here is trusted: JavaFixer recompiles each candidate and keeps
 *  only what the compiler accepts. A candidate is a Directory: code, what,
 *  flag ("" one right fix, A a choice of meaning, I cut-off input closed),
 *  splices (arrays of start, length, new text), loose (may uncover faults
 *  elsewhere), only (certain: do not look for others).
 *
 *  Edit codes: LITERAL_SUFFIX QUOTES CAST_FIXED CAST_ADDED(A) LOSSY_CAST(A)
 *  STRING_PARSED TO_STRING WIDENED(A) CONDITION(A) ASSIGN_IN_CONDITION
 *  BOX_IN_GENERIC CASE_FIXED MISSPELLED(A) NAME_FIXED IMPORT_ADDED
 *  WRONG_PACKAGE MISSING_CALL SUBSCRIPT ARGUMENT_FIXED DECLARED(A)
 *  STRING_COMPARED STRING_REPEATED CHAINED_COMPARE SEMICOLON
 *  BRACKET_ADDED(A) BRACE_ADDED(I) BRACE_REMOVED(A) THROWS_ADDED(A)
 *  STATIC_ADDED(A) COLLECTION_MADE(A)
 */
::requires "JavaLex.cls"
::requires "JavaNames.cls"

::class JavaProposals public
::constant module_version "0.1.2"
::constant module_lastChanged "2026-12-24"

::method init
  expose v d fixer text lex T out
  use strict arg v, d, fixer
  text = v["text"]; lex = v["lex"]; T = lex~tokens
  out = .array~new

::method add private
  expose out
  use strict arg code, what, flag, splices, loose = .false, only = .false
  c = .directory~new
  c["code"] = code; c["what"] = what; c["flag"] = flag; c["splices"] = splices
  c["loose"] = loose; c["only"] = only; c["strict"] = .false
  out~append(c)

::method sp private
  use strict arg s, len, new
  return .array~of(s, len, new)

::method swap private          /* one splice over a span */
  use strict arg s, e, new
  return .array~of(.array~of(s, e - s, new))

::method list
  expose d out v
  c = d["code"]
  select
    when c == "err.prob.found.req" then self~convertFault
    when c == "err.type.found.req" then self~generic
    when c~left(16) == "err.cant.resolve" then self~unresolved
    when c == "err.doesnt.exist" then self~package
    when c == "err.array.req.but.found" then self~subscript
    when c == "err.operator.cant.be.applied" then self~unary
    when c == "err.operator.cant.be.applied.1" | c == "err.incomparable.types" then self~binary
    when c == "err.cant.apply.symbol" | c == "err.cant.apply.symbols" then self~arguments
    when c == "err.int.number.too.large" then self~bigNumber
    when c == "err.premature.eof" then self~endOfFile
    when c~left(12) == "err.expected" then self~expected
    when c == "err.unreported.exception.need.to.catch.or.throw" then self~throwsClause
    when c == "err.non-static.cant.be.ref" then self~staticMember
    when c == "err.method.does.not.override.superclass" then self~override
    when c == "err.illegal.initializer.for.type" then self~initializer
    when c == "err.class.method.or.field.expected" then self~expected       /* JDK 25's words for err.expected4 */
    when c == "err.missing.ret.stmt" | c~pos("override") > 0 | c~pos("does.not.override") > 0 then self~voidCase
    when c == "err.not.def.public.cant.access" then self~unresolved
    when c == "err.report.access" then self~noAccess
    otherwise nop
  end
  if v["parse"] > 0 then self~lineBefore
  return out

/* the parser often trips a line late: the line before it may lack its ; */
::method lineBefore private
  expose d text lex T
  nl = "0a"x
  if d["pos"] < 2 then return
  p = text~lastPos(nl, min(d["pos"] - 1, text~length))
  if p = 0 then return
  i = lex~indexAt(p) - 1
  if i < 1 then return
  if wordpos(T[i]~v, "; { } , ( [ . + - * / && || = -> ? :") > 0 then return
  self~add("SEMICOLON", "; added to the line before", "", self~swap(T[i]~e, T[i]~e, ";"), .true)

::method span private
  expose d text
  return text~substr(d["s"], d["e"] - d["s"])

/* ---- expressions ---- */
::method whole private        /* is the text one operand? */
  use strict arg x
  l = .JavaLex~new(x)
  if l~tokens~items = 0 then return .false
  f = l~tokens[1]~v
  if f == "new" | f == "-" | f == "!" then return .false
  return l~operandEnd(1) = l~tokens~items

::method operand private      /* the text, in brackets when it needs them */
  use strict arg x
  if self~whole(x) then return x
  return "(" || x || ")"

::method castOperand private
  use strict arg x
  if x~left(1) == "-" then return "(" || x || ")"
  l = .JavaLex~new(x)
  if l~tokens~items > 0 then if l~operandEnd(1) = l~tokens~items then return x
  return "(" || x || ")"

::method short private
  use strict arg t
  return .JavaText~plain(t~strip)

::method strings private
  use strict arg a, b
  return a == "java.lang.String" & b == "java.lang.String"

::method numeric private
  use strict arg t
  p = t
  if .JavaWords~primOf(t) \== "" then p = .JavaWords~primOf(t)
  return wordpos(p, "byte short char int long float double") > 0

/* new text for expr so that it is a `to`: array of (new, flag, code, what) */
::method conversions private
  expose v text T lex
  use strict arg x, from, to, cast
  r = .array~new
  fs = self~short(from); ts = self~short(to)
  toPrim = .JavaWords~primOf(to)
  if toPrim == "" & .JavaWords~primitive(to) then toPrim = to
  fromPrim = .JavaWords~primOf(from)
  if fromPrim == "" & .JavaWords~primitive(from) then fromPrim = from
  l = .JavaLex~new(x)
  kind = ""
  if l~tokens~items = 1 then kind = l~tokens[1]~k
  if from == "<nulltype>" then return r
  select
    when to == "java.lang.String" then do
      if kind == "chr" then do
        body = x~substr(2, x~length - 2)
        if body == '"' then body = '\"'
        if body == "\'" then body = "'"
        r~append(.array~of('"' || body || '"', "", "QUOTES", "the character" x "written as a string"))
      end
      else if fromPrim \== "" then r~append(.array~of("String.valueOf(" || x || ")", "", "TO_STRING", fs "made a String with String.valueOf"))
      else if from == "java.lang.Object" & \cast then r~append(.array~of("(String)" self~castOperand(x), "A", "CAST_ADDED", "Object cast to String; it fails at run time if it holds something else"))
      else if cast then r~append(.array~of("String.valueOf(" || x || ")", "A", "TO_STRING", "a" fs "is never a String: its text taken with String.valueOf"))
    end
    when from == "java.lang.String" & toPrim == "char" then do
      if kind == "str" then do
        ql = .JavaLex~new("'" || x~substr(2, x~length - 2) || "'")
        if ql~tokens~items = 1 then if ql~tokens[1]~k == "chr" then r~append(.array~of("'" || x~substr(2, x~length - 2) || "'", "", "QUOTES", "the one-character string" x "written as a character"))
        if x == '"''"' then r~append(.array~of("'\''", "", "QUOTES", "the one-character string written as a character"))
      end
      else r~append(.array~of(self~operand(x) || ".charAt(0)", "A", "STRING_PARSED", "the first character of the String taken"))
    end
    when from == "java.lang.String" & toPrim == "boolean" & \cast then do
      if x == '"true"' | x == '"false"' then r~append(.array~of(x~strip(, '"'), "", "QUOTES", "the string" x "written as the boolean"))
      else r~append(.array~of(self~truth(x, from, .false), "A", "CONDITION", "Java conditions are boolean only: a String is asked whether it is empty (null is another question)"))
    end
    when from == "java.lang.String" & toPrim \== "" then do
      f = "A"
      if cast then f = ""
      box = .JavaWords~boxOf(toPrim)
      p = box || ".parse" || toPrim~left(1)~upper || toPrim~substr(2)
      how = "a String is never" self~article(ts) || ": parsed with" p
      if cast then how = "a cast cannot turn a String into" self~article(ts) || ": parsed with" p
      r~append(.array~of(p || "(" || x || ")", f, "STRING_PARSED", how))
    end
    when toPrim \== "" & fromPrim \== "" & toPrim \== "boolean" & fromPrim \== "boolean" then do
      box = \(.JavaWords~primitive(to))
      if kind == "num" then do
        n = self~literal(x, fromPrim, toPrim)
        if n \== "" then do
          r~append(.array~of(n, "", "LITERAL_SUFFIX", x "written as" self~article(toPrim) "literal," n))
          return r
        end
      end
      widening = "byte short char int long float double"
      loses = wordpos(toPrim, widening) < wordpos(fromPrim, widening)
      if toPrim == "char" | fromPrim == "char" & wordpos(toPrim, "byte short") > 0 then loses = .true
      /* Long to Integer: the box's own method */
      if from~left(10) == "java.lang." & fromPrim \== "char" then do
        n = self~operand(x) || "." || toPrim || "Value()"
        if toPrim == "char" then n = "(char)" self~castOperand(x) || ".intValue()"
        f = "A"
        if cast | \loses then f = ""
        r~append(.array~of(n, f, "CAST_FIXED", self~article(fs)~word(1) fs "object is not" self~article(ts) || ": read with" toPrim || "Value()"))
        return r
      end
      n = "(" || toPrim || ")" self~castOperand(x)
      if cast then r~append(.array~of(n, "", "CAST_FIXED", self~article(fs) "cannot be cast to" ts "directly: cast to" toPrim "(it is boxed after)"))
      else if loses then r~append(.array~of(n, "A", "LOSSY_CAST", self~lossNote(fromPrim, toPrim)))
      else r~append(.array~of(n, "", "CAST_FIXED", fs "does not box to" ts || ": cast to" toPrim "first"))
    end
    when to == "boolean" | to == "java.lang.Boolean" then do
      n = self~truth(x, from, .false)
      if n \== "" then r~append(.array~of(n, "A", "CONDITION", "Java conditions are boolean only: written as" n))
    end
    when from == "boolean" & toPrim \== "" then r~append(.array~of("(" || x "? 1 : 0)", "A", "CONDITION", "a boolean is not a number in Java: true written as 1"))
    when to~right(2) == "[]" & to~countStr("[]") = 1 & v["report"]~members(from)~items > 0 then do
      el = to~left(to~length - 2)
      if self~hasMember(from, "toArray") then do
        if .JavaWords~primitive(el) then do
          if el == "int" then r~append(.array~of(self~operand(x) || ".stream().mapToInt(Integer::intValue).toArray()", "", "CAST_FIXED", "a collection is not an array: copied with mapToInt and toArray"))
        end
        else r~append(.array~of(self~operand(x) || ".toArray(new" self~short(el) || "[0])", "", "CAST_FIXED", "a collection is not an array: copied with toArray(new" self~short(el) || "[0])"))
      end
    end
    when from~right(2) == "[]" & from~countStr("[]") = 1 & (to~left(14) == "java.util.List" | to~left(20) == "java.util.Collection") then
      if \.JavaWords~primitive(from~left(from~length - 2)) then r~append(.array~of("Arrays.asList(" || x || ")", "A", "CAST_FIXED", "an array is not a List: wrapped with Arrays.asList (a fixed-size view)"))
    when to~pos("<captured") = 0 & to~pos("CAP#") = 0 & \cast & fromPrim == "" & toPrim == "" then do
      if (to~left(19) == "java.util.ArrayList" | to~left(20) == "java.util.LinkedList" | to~left(17) == "java.util.HashSet" | to~left(17) == "java.util.TreeSet") & self~hasMember(from, "iterator") then do
        p = ts~pos("<")
        n = ts
        if p > 0 then n = ts~left(p - 1)
        r~append(.array~of("new" n || "<>(" || x || ")", "A", "CAST_FIXED", self~article(self~bare(fs)) "is not always" self~article(n) || ": copied into a new one"))
      end
      else r~append(.array~of("(" || ts || ")" self~castOperand(x), "A", "CAST_ADDED", fs "cast to" ts || "; it fails at run time if the object is something else"))
    end
    when toPrim \== "" & from == "java.lang.Object" & \cast then r~append(.array~of("(" || ts || ")" self~castOperand(x), "A", "CAST_ADDED", "Object cast to" ts || "; it fails at run time if it holds something else"))
    otherwise nop
  end
  return r

::method bare private
  use strict arg t
  p = t~pos("<")
  if p > 0 then return t~left(p - 1)
  return t

::method article private
  use strict arg w
  if "AEIOaeio"~pos(w~left(1)) > 0 then return "an" w
  return "a" w

::method lossNote private
  use strict arg f, t
  if wordpos(f, "float double") > 0 & wordpos(t, "float double") = 0 then return f "to" t "needs a cast, and the cast drops the fraction (Math.round would round it)"
  if f == "double" & t == "float" then return "double to float needs a cast, and the cast drops digits"
  return f "to" t "needs a cast; a value outside" t || "'s range changes"

/* a number literal in another type, when its value is the same; else "" */
::method literal private
  use strict arg x, from, to
  s = x~changeStr("_", "")
  if s~left(2)~lower == "0x" | s~left(2)~lower == "0b" then return ""
  if s~length > 1 & s~left(1) == "0" & s~datatype("W") then return ""
  suffix = ""
  if "lLfFdD"~pos(s~right(1)) > 0 then do; suffix = s~right(1); s = s~left(s~length - 1); end
  body = x
  if suffix \== "" then body = x~left(x~length - 1)
  if \s~datatype("N") then return ""
  numeric digits 40
  isWhole = s~pos(".") = 0 & s~upper~pos("E") = 0
  select case to
    when "long" then if isWhole then return body || "L"
    when "float" then return body || "f"
    when "double" then do
      if isWhole then return body || ".0"
      return body
    end
    when "int" then if isWhole then if s <= 2147483647 then return body
    otherwise nop
  end
  return ""

/* Python and C truth, in Java */
::method truth private
  use strict arg x, type, negate
  p = .JavaWords~primOf(type)
  if .JavaWords~primitive(type) & type \== "boolean" then do
    if negate then return x "== 0"
    return x "!= 0"
  end
  l = .JavaLex~new(x)
  if \self~whole(x) then x = "(" || x || ")"
  if type~right(2) == "[]" then do
    if negate then return x || ".length == 0"
    return x || ".length > 0"
  end
  if type == "java.lang.String" | self~hasMember(type, "isEmpty") then do
    if negate then return x || ".isEmpty()"
    return "!" || x || ".isEmpty()"
  end
  if type == "<nulltype>" | type == "void" | p \== "" then return ""
  if negate then return x "== null"
  return x "!= null"

::method hasMember private
  expose v
  use strict arg type, name
  do m over v["report"]~members(type)
    if m["name"] == name then return .true
  end
  return .false

/* ---- incompatible types ---- */
::method convertFault private
  expose d text lex T
  L1 = d["lines"][1]
  if L1~pos("missing return value") > 0 then do
    m = self~enclosing(d["pos"])
    if m \== .nil then if m[1] > 2 then if T[m[1] - 2]~v == "Void" then self~add("KEYWORD_CASE", "a method that returns nothing is void, not Void", "", self~swap(T[m[1] - 2]~s, T[m[1] - 2]~e, "void"), .true, .true)
    return
  end
  x = self~span
  if x~strip == "" then return
  i = lex~indexAt(d["s"])
  if L1~pos("unexpected return value") > 0 then do
    /* a return that lost its ; takes the next line for its value */
    if i > 1 then if T[i - 1]~v == "return" then if text~substr(T[i - 1]~e, d["s"] - T[i - 1]~e)~pos("0a"x) > 0 then self~add("SEMICOLON", "; added after return", "", self~swap(T[i - 1]~e, T[i - 1]~e, ";"), .true)
    return
  end
  /* inside [ ]: the subscript itself is the fault, reported next */
  if i > 1 then if T[i - 1]~v == "[" then if L1~pos("String cannot be converted to int") > 0 then return
  if L1~pos("possible lossy conversion from") > 0 then parse var L1 "possible lossy conversion from " from " to " to
  else if L1~pos(" cannot be converted to ") > 0 then parse var L1 "incompatible types: " from " cannot be converted to " to
  else do
    /* ", ".join(list): Java's join is static */
    if x~right(5) == ".join" then self~joinCall
    return
  end
  from = from~strip; to = to~strip
  /* if (x = 5) */
  if to == "boolean" then do
    p = d["pos"]
    if text~substr(p, 1) == "=" & text~substr(p, 2) \== "==" & p > d["s"] then do
      k = lex~indexAt(p)
      if k <= T~items then if T[k]~v == "=" then do
        self~add("ASSIGN_IN_CONDITION", "a condition assigns: = written as ==", "", self~swap(p, p + 1, "=="))
        return
      end
    end
  end
  /* an explicit cast before it:  ( type ) expr  */
  from1 = d["s"]; cast = .false
  if i > 3 then if T[i - 1]~v == ")" then do
    m = lex~match(i - 1)
    if m > 0 then do
      inner = text~substr(T[m]~e, T[i - 1]~s - T[m]~e)~space(0)
      isCall = .false
      if m > 1 then do
        b = T[m - 1]
        isCall = b~v == ")" | b~v == "]" | (b~k == "id" & \(.JavaWords~keyword(b~v)))
      end
      if \isCall & inner == self~short(to)~space(0) then do; cast = .true; from1 = T[m]~s; end
    end
  end
  /* int x = 3000000000L: the variable is too small, not the number */
  if from == "long" & to == "int" & i > 3 then if T[i]~k == "num" then if T[i - 1]~v == "=" & T[i - 3]~v == "int" then do
    if self~literal(x, "long", "int") == "" then self~add("WIDENED", x "does not fit an int: the variable declared long", "A", self~swap(T[i - 3]~s, T[i - 3]~e, "long"))
  end
  do c over self~conversions(x, from, to, cast)
    new = c[1]
    if to == "boolean" & \self~whole(new) then do
      /* a && x: != binds tighter than &&; only a leading ! or call needs care */
      if i > 1 then if T[i - 1]~v == "!" then new = "(" || new || ")"
    end
    self~add(c[3], c[4], c[2], self~swap(from1, d["e"], new))
  end

::method joinCall private
  expose d text lex T
  x = self~span
  i = lex~indexAt(d["e"])
  if i > T~items then return
  if T[i]~v \== "(" then return
  m = lex~match(i)
  if m = 0 then return
  args = text~substr(T[i]~e, T[m]~s - T[i]~e)~strip
  self~add("NAME_FIXED", "Java's join is static: String.join(separator, items)", "", self~swap(d["s"], T[m]~e, "String.join(" || x~left(x~length - 5) || "," args || ")"))

::method generic private
  expose d
  x = self~span
  if .JavaWords~primitive(x) then self~add("BOX_IN_GENERIC", "a type argument cannot be the primitive" x || ":" .JavaWords~boxOf(x), "", self~swap(d["s"], d["e"], .JavaWords~boxOf(x)))

::method bigNumber private
  expose d text lex T
  i = lex~indexAt(d["pos"])
  if i > T~items then return
  if T[i]~k \== "num" then return
  self~add("LITERAL_SUFFIX", T[i]~v "is too large for an int: written as a long literal," T[i]~v || "L", "", self~swap(T[i]~s, T[i]~e, T[i]~v || "L"), .true)

/* ---- operators ---- */
::method unary private
  expose d
  L1 = d["lines"][1]
  parse var L1 "bad operand type " type " for unary operator '" op "'"
  if op \== "!" then return
  x = self~span
  y = x~substr(2)~strip
  if y~left(1) == "(" & y~right(1) == ")" then if self~whole(y) then y = y~substr(2, y~length - 2)~strip
  n = self~truth(y, type, .true)
  if n \== "" then self~add("CONDITION", "Java's ! takes a boolean only: written as" n, "A", self~swap(d["s"], d["e"], n))

::method binary private
  expose d text lex T
  a = ""; b = ""
  if d["code"] == "err.incomparable.types" then do
    s = d["lines"][1]
    parse var s ": " a " and " b
    if b~pos(" cannot be converted") > 0 then parse var s ": " a " cannot be converted to " b
  end
  else do l over d["lines"]
    s = l~strip
    if s~left(11) == "first type:" then a = s~substr(12)~strip
    if s~left(12) == "second type:" then b = s~substr(13)~strip
  end
  k = lex~indexAt(d["pos"])
  if k > T~items | a == "" then return
  op = T[k]~v
  left = text~substr(d["s"], T[k]~s - d["s"])~strip
  right = text~substr(T[k]~e, d["e"] - T[k]~e)~strip
  rs = d["e"] - text~substr(T[k]~e, d["e"] - T[k]~e)~strip("L")~length
  le = d["s"] + left~length
  relation = wordpos(op, "< > <= >=") > 0
  select
    when relation & self~strings(a, b) then self~add("STRING_COMPARED", "Strings have no" op "in Java: compareTo", "", self~swap(d["s"], d["e"], self~operand(left) || ".compareTo(" || right || ")" op "0"))
    when op == "*" & a == "java.lang.String" & wordpos(b, "int short byte char") > 0 then self~add("STRING_REPEATED", "Strings have no * in Java: repeat", "", self~swap(d["s"], d["e"], self~operand(left) || ".repeat(" || right || ")"))
    when op == "*" & b == "java.lang.String" & wordpos(a, "int short byte char") > 0 then self~add("STRING_REPEATED", "Strings have no * in Java: repeat", "", self~swap(d["s"], d["e"], self~operand(right) || ".repeat(" || left || ")"))
    when relation & a == "boolean" & self~numeric(b) & k > 3 then do
      /* 0 < x < 10 */
      m = lex~operandStart(k - 1)
      if m > 1 then if T[m]~s > d["s"] then if wordpos(T[m - 1]~v, "< > <= >=") > 0 then do
        mid = text~substr(T[m]~s, T[k - 1]~e - T[m]~s)
        self~add("CHAINED_COMPARE", "Java does not chain comparisons:" mid "compared twice, joined with &&", "", self~swap(T[k]~s, T[k]~s, "&&" mid || " "))
      end
    end
    when op == "&&" | op == "||" then do
      if a \== "boolean" & a \== "java.lang.Boolean" then do
        n = self~truth(left, a, .false)
        if n \== "" then self~add("CONDITION", "Java's" op "takes booleans only: written as" n, "A", self~swap(d["s"], le, n))
      end
      else do
        n = self~truth(right, b, .false)
        if n \== "" then self~add("CONDITION", "Java's" op "takes booleans only: written as" n, "A", self~swap(rs, d["e"], n))
      end
    end
    when (op == "==" | op == "!=") & (a == "char" | b == "char") & (a == "java.lang.String" | b == "java.lang.String") then do
      if a == "char" then do; x = right; s = rs; e = d["e"]; end
      else do; x = left; s = d["s"]; e = le; end
      do c over self~conversions(x, "java.lang.String", "char", .false)
        self~add(c[3], c[4], c[2], self~swap(s, e, c[1]))
      end
    end
    when self~numeric(a) & b == "java.lang.String" | self~numeric(b) & a == "java.lang.String" then do
      if self~numeric(a) then do; x = right; s = rs; e = d["e"]; o = a; end
      else do; x = left; s = d["s"]; e = le; o = b; end
      t = "int"
      if wordpos(self~short(o), "double float Double Float") > 0 then t = "double"
      if wordpos(self~short(o), "long Long") > 0 then t = "long"
      do c over self~conversions(x, "java.lang.String", t, .false)
        self~add(c[3], c[4], c[2], self~swap(s, e, c[1]))
      end
    end
    otherwise nop
  end

/* ---- names ---- */
::method unresolved private
  expose d v
  y = .JavaText~symbol(d)
  select case y["kind"]
    when "class" then self~typeName(y)
    when "variable" then self~variableName(y)
    when "method" then self~methodName(y)
    otherwise nop
  end

::method typeName private
  expose d text lex T fixer v
  use strict arg y
  n = y["name"]
  x = self~span
  /* the last name in the span is the wrong one */
  s = d["e"] - n~length
  if text~substr(s, n~length) \== n then return
  inImport = .false
  i = lex~indexAt(d["s"])
  j = i
  do while j > 1
    if T[j - 1]~v == "import" then do; inImport = .true; leave; end
    if T[j - 1]~v \== "static" then leave
    j = j - 1
  end
  if inImport then do
    self~importOf(n)
    return
  end
  if .JavaWords~keyword(n~lower) & fixer~jdk(n)~items = 0 then do
    /* Public X() and Return x; parse as types that do not exist */
    self~add("KEYWORD_CASE", "Java's keyword is" n~lower || ", not" n, "", self~swap(s, d["e"], n~lower), .true, .true)
    return
  end
  a = .JavaNames~typeAlias(n)
  if a \== "" then do
    self~add("NAME_FIXED", n "is not a Java type:" a, "", self~swap(s, d["e"], a), .true, .true)
    return
  end
  hit = .false
  do t2 over self~typesInSource
    if t2~upper == n~upper & t2 \== n then do
      self~add("CASE_FIXED", n "is spelled" t2, "", self~swap(s, d["e"], t2), .true, .true)
      return
    end
  end
  exact = fixer~jdk(n)
  if exact~items > 0 then do
    do c over exact
      self~add("IMPORT_ADDED", "import" c, "", .array~of(self~importSplice(c)), .true)
    end
    return
  end
  seen = .set~new
  do c over fixer~jdk(n, .true)
    m = c~substr(c~lastPos(".") + 1)
    if seen~hasIndex(m) then iterate
    seen~put(m)
    self~add("CASE_FIXED", n "is spelled" m, "", self~swap(s, d["e"], m), .true, .true)
    return
  end
  m = fixer~nearClass(n)
  if m \== "" then self~add("MISSPELLED", n "read as" m, "A", self~swap(s, d["e"], m), .true)

/* Void f() { } : Void is a class, and void was meant */
::method voidCase private
  expose d lex T
  k = 0
  /* the fault is at the closing brace: look from the opening one */
  i = lex~indexAt(d["pos"])
  if i <= T~items then if T[i]~v == "}" then do
    o = lex~match(i)
    if o > 1 & o < T~items then do
      m = self~enclosing(T[o + 1]~s)
      if m \== .nil then k = m[1] - 2
    end
  end
  if d["code"] \== "err.missing.ret.stmt" then do
    /* the diagnostic is on the declaration itself */
    i = lex~indexAt(d["s"])
    k = 0
    do j = i to min(i + 6, T~items - 2)
      if T[j]~v == "Void" & T[j + 2]~v == "(" then do; k = j; leave; end
    end
  end
  if k < 1 then return
  if T[k]~v == "Void" then self~add("KEYWORD_CASE", "a method that returns nothing is void, not Void", "", self~swap(T[k]~s, T[k]~e, "void"), .true, .true)

::method typesInSource private
  expose T
  r = .array~new
  do j = 1 to T~items - 1
    if wordpos(T[j]~v, "class interface enum record") > 0 & T[j + 1]~k == "id" then r~append(T[j + 1]~v)
  end
  return r

::method importSplice private
  expose T text
  use strict arg c
  nl = "0a"x
  at = 0; pkg = 0
  i = 1
  do while i <= T~items
    v1 = T[i]~v
    if v1 \== "import" & v1 \== "package" then leave
    j = i
    do while j <= T~items
      if T[j]~v == ";" then leave
      j = j + 1
    end
    if j > T~items then leave
    if v1 == "import" then at = T[j]~e
    else pkg = T[j]~e
    i = j + 1
  end
  if at > 0 then return self~sp(at, 0, nl || "import" c || ";")
  if pkg > 0 then return self~sp(pkg, 0, nl || nl || "import" c || ";")
  return self~sp(1, 0, "import" c || ";" || nl || nl)

/* a wrong import: the class exists somewhere else, or in another case */
::method importOf private
  expose d fixer
  use strict arg n
  x = self~span
  list = fixer~jdk(n)
  if list~items = 0 then list = fixer~jdk(n, .true)
  do c over list
    code = "WRONG_PACKAGE"
    if c~upper == x~upper then code = "CASE_FIXED"
    self~add(code, "import" x "is" c, "", self~swap(d["s"], d["e"], c), .true)
  end

::method package private
  expose d text lex T fixer
  x = self~span
  p = d["lines"][1]~word(2)
  first = x~makeArray(".")[1]
  i = lex~indexAt(d["s"])
  if i > 1 then if T[i - 1]~v == "import" | T[i - 1]~v == "static" then do
    if first~lower == "java" | first~lower == "javax" then self~importOf(x~substr(x~lastPos(".") + 1))
    return
  end
  /* system.out: a class in the wrong case */
  if first == p then self~classInCase(first, d["s"])

::method classInCase private
  expose fixer
  use strict arg n, s
  do t2 over self~typesInSource
    if t2~upper == n~upper & t2 \== n then do
      self~add("CASE_FIXED", n "is spelled" t2, "", self~swap(s, s + n~length, t2), .true, .true)
      return
    end
  end
  do c over fixer~jdk(n, .true)
    m = c~substr(c~lastPos(".") + 1)
    if m == n then iterate
    self~add("CASE_FIXED", n "is spelled" m, "", self~swap(s, s + n~length, m), .true, .true)
    return
  end

/* a receiver's kind, for the names other languages use */
::method receiverKind private
  use strict arg type
  if type~right(2) == "[]" then return "array"
  if type == "java.lang.String" then return "string"
  if type == "java.lang.StringBuilder" | type == "java.lang.StringBuffer" then return "builder"
  if self~hasMember(type, "keySet") then return "map"
  if self~hasMember(type, "iterator") & self~hasMember(type, "size") then return "collection"
  return ""

/* the brackets after a name: array of (args text, end position, items); .nil without */
::method callArgs private
  expose text lex T
  use strict arg pos
  i = lex~indexAt(pos)
  if i > T~items then return .nil
  if T[i]~v \== "(" then return .nil
  m = lex~match(i)
  if m = 0 then return .nil
  parts = .array~new
  st = T[i]~e
  k = i + 1
  do while k < m
    t1 = T[k]~v
    if T[k]~k == "op" then do
      if t1 == "(" | t1 == "[" | t1 == "{" then do; z = lex~match(k); if z = 0 | z > m then return .nil; k = z; end
      else if t1 == "," then do; parts~append(text~substr(st, T[k]~s - st)~strip); st = T[k]~e; end
    end
    k = k + 1
  end
  lastPart = text~substr(st, T[m]~s - st)~strip
  if lastPart \== "" then parts~append(lastPart)
  return .array~of(text~substr(T[i]~e, T[m]~s - T[i]~e)~strip, T[m]~e, parts)

::method fill private
  use strict arg template, r, a, m, parts = (.array~new)
  j = ""
  do p over parts
    if parts~items > 1 then p = self~operand(p)
    if j == "" then j = p
    else j = j '+ " " +' p
  end
  if parts~items > 1 then if parts[1]~left(1) \== '"' then j = '""' '+' j
  s = template~changeStr("{r}", r)~changeStr("{m}", m)~changeStr("{j}", j)
  do i = 1 to min(parts~items, 9)
    s = s~changeStr("{" || i || "}", parts[i])
  end
  return s~changeStr("{a}", a)

::method methodName private
  expose d text lex T v fixer
  use strict arg y
  n = y["name"]
  x = self~span
  s = d["e"] - n~length
  if text~substr(s, n~length) \== n then return
  call1 = self~callArgs(d["e"])
  type = y["on"]
  hasReceiver = x \== n & x~right(n~length + 1) == "." || n
  members = v["report"]~members(type)
  /* the type's own member, in another case */
  seen = .set~new
  do m over members
    if m["name"]~upper == n~upper & m["name"] \== n & \seen~hasIndex(m["name"]) then do
      seen~put(m["name"])
      nm = m["name"]
      if m["kind"] == "METHOD" then self~add("CASE_FIXED", n || "() is spelled" nm || "()", "", self~swap(s, d["e"], nm), .false, .true)
      else if call1 \== .nil then self~add("MISSING_CALL", nm "is a field of" self~short(type) || ", not a method", "", self~swap(s, call1[2], nm), .false, .true)
    end
  end
  if seen~items > 0 then return
  if hasReceiver & call1 \== .nil then do
    r = x~left(x~length - n~length - 1)~strip
    kind = self~receiverKind(type)
    t1 = .JavaNames~lookup(kind, n)
    if t1 \== "" then do
      flag = ""
      if t1~left(1) == "?" then do; flag = "A"; t1 = t1~substr(2); end
      if t1~countStr("{r}") > 1 & r~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_$0123456789.") > 0 then return
      m = n
      new = self~fill(t1, r, call1[1], m, call1[3])
      self~add("NAME_FIXED", self~short(type) "has no" n || "():" new, flag, self~swap(d["s"], call1[2], new), .false, .true)
      return
    end
  end
  if \hasReceiver & call1 \== .nil then do
    /* a method of this source, in another case, is a member and was tried */
    t1 = .JavaNames~lookup("free", n)
    if t1 \== "" then do
      if call1[1]~pos("sep=") > 0 | call1[1]~pos("end=") > 0 then return
      do piece over t1~changeStr("{|}", "00"x)~makeArray("00"x)
        a = call1[1]
        if piece~left(5) == "{a}.l" | piece~left(5) == "{a}.s" | piece~left(5) == "{a}.g" then a = self~operand(a)
        if piece~left(1) == "(" then a = self~castOperand(a)
        new = self~fill(piece, "", a, n, call1[3])
        self~add("NAME_FIXED", "Java has no" n || "():" new, "", self~swap(d["s"], call1[2], new), .false)
      end
      return
    end
  end
  /* a slip of a letter or two */
  best = .JavaText~nearest(n, members)
  do nm over best
    if .JavaNames~distance(nm~upper, n~upper) <= max(1, n~length % 4) & n~length >= 4 then self~add("MISSPELLED", n || "() read as" nm || "()", "A", self~swap(s, d["e"], nm))
  end

/* a name written like a class, with something taken from it */
::method classLike private
  expose d T lex
  i = lex~indexAt(d["s"])
  if i >= T~items then return .false
  if T[i + 1]~v \== "." & T[i + 1]~v \== "::" then return .false
  n = T[i]~v
  return n~left(1)~verify(xrange("A", "Z")) = 0

/* Speech speech, new Speech(), List<Speech>: the text itself says it is a type */
::method usedAsType private
  expose T
  use strict arg n
  do j = 1 to T~items - 1
    if T[j]~v \== n then iterate
    if T[j + 1]~k == "id" & wordpos(T[j + 1]~v, "instanceof") = 0 then return .true
    if j > 1 then if wordpos(T[j - 1]~v, "new import extends implements throws instanceof <") > 0 then return .true
  end
  return .false

/* "java.lang.System.Out has private access in java.lang.System": JDK 25 has a
   private class of that name, so out in the wrong case is no longer "not found" */
::method noAccess private
  expose d
  parse value d["msg"] with what " has " . " access in " where
  if what~pos("(") > 0 | where == "" then do; self~unresolved; return; end
  y = .directory~new
  y["kind"] = "variable"; y["name"] = what~substr(what~lastPos(".") + 1); y["args"] = ""
  y["where"] = "class"; y["on"] = where~strip
  self~variableName(y)

::method variableName private
  expose d text lex T v fixer out
  use strict arg y
  n = y["name"]
  x = self~span
  s = d["e"] - n~length
  if text~substr(s, n~length) \== n then return
  type = y["on"]
  hasReceiver = x \== n & x~right(n~length + 1) == "." || n
  if hasReceiver then do
    r = x~left(x~length - n~length - 1)~strip
    members = v["report"]~members(type)
    /* for this.Name the compiler names no type: the source's own names */
    if type == "" & r == "this" then do
      tried = .set~new
      do t1 over T
        if t1~k \== "id" | t1~v == n | tried~hasIndex(t1~v) then iterate
        if t1~v~upper \== n~upper then iterate
        tried~put(t1~v)
        self~add("CASE_FIXED", n "is spelled" t1~v, "", self~swap(s, d["e"], t1~v), .false, .true)
      end
    end
    if type~right(2) == "[]" then do
      if n~upper == "LENGTH" then self~add("CASE_FIXED", "an array's" n "is spelled length", "", self~swap(s, d["e"], "length"), .false, .true)
      else if wordpos(n~lower, "size len count") > 0 then self~add("NAME_FIXED", "an array has no" n || ": length", "", self~swap(s, d["e"], "length"), .false, .true)
      return
    end
    do m over members
      if m["name"]~upper \== n~upper then iterate
      if m["kind"] == "METHOD" then do
        if m["sig"]~right(2) == "()" then do
          self~add("MISSING_CALL", self~short(type) "has the method" m["name"] || "(), not a field", "", self~swap(s, d["e"], m["name"] || "()"), .false, .true)
          return
        end
      end
      else do
        self~add("CASE_FIXED", n "is spelled" m["name"], "", self~swap(s, d["e"], m["name"]), .false, .true)
        return
      end
    end
    t1 = .JavaNames~lookup(self~receiverKind(type), n)
    if t1~right(7) == ".size()" | t1~right(9) == ".length()" | t1~right(9) == ".keySet()" then do
      new = self~fill(t1, r, "", n)
      self~add("NAME_FIXED", self~short(type) "has no" n || ":" new, "", self~swap(d["s"], d["e"], new), .false, .true)
      return
    end
    do nm over .JavaText~nearest(n, members)
      if .JavaNames~distance(nm~upper, n~upper) <= max(1, n~length % 4) & n~length >= 4 then self~add("MISSPELLED", n "read as" nm, "A", self~swap(s, d["e"], nm))
    end
    /* this.x in a class with no field x */
    if r == "this" then self~fieldDeclared(n)
    return
  end
  a = .JavaNames~varAlias(n)
  if a \== "" then do
    self~add("NAME_FIXED", n "is not Java:" a, "", self~swap(s, d["e"], a), .true, .true)
    return
  end
  /* the source's own names, in another case */
  names = .set~new
  do t1 over T
    if t1~k == "id" then if \.JavaWords~keyword(t1~v) & t1~v \== n then names~put(t1~v)
  end
  do nm over names
    if nm~upper \== n~upper then iterate
    /* Name.x: a class in another file, or the variable name */
    f = ""
    if self~classLike then do
      if self~usedAsType(n) then iterate
      f = "A"
    end
    self~add("CASE_FIXED", n "is spelled" nm, f, self~swap(s, d["e"], nm), .false, .true)
    out~lastItem["strict"] = .true
  end
  i = lex~indexAt(d["s"])
  after = ""
  if i < T~items then after = T[i + 1]~v
  if after == "." | after == "::" then do
    if fixer~jdk(n)~items > 0 then do
      do c over fixer~jdk(n)
        self~add("IMPORT_ADDED", "import" c, "", .array~of(self~importSplice(c)), .true)
      end
      return
    end
    self~classInCase(n, d["s"])
    if fixer~jdk(n, .true)~items > 0 then return
  end
  if after == "=" then do
    startOk = i = 1
    if i > 1 then startOk = wordpos(T[i - 1]~v, "; { } )") > 0
    if startOk then do
      rhs = ""
      if i + 3 <= T~items then if T[i + 3]~v == ";" then rhs = T[i + 2]~k
      if T[min(i + 2, T~items)]~v == "null" then return
      type = "var"
      if \fixer~releaseAtLeast(10) then type = self~literalType(T[min(i + 2, T~items)])
      if type \== "" then self~add("DECLARED", n "was never declared: declared where it is first set (check the type: a whole number makes it an int)", "A", self~swap(d["s"], d["s"], type || " "), .true)
    end
  end
  if n~length >= 4 then do nm over names
    if .JavaNames~distance(nm~upper, n~upper) = 1 & nm~length >= 4 then self~add("MISSPELLED", n "read as" nm, "A", self~swap(s, d["e"], nm))
  end

::method literalType private
  use strict arg t1
  select case t1~k
    when "str" then return "String"
    when "chr" then return "char"
    when "num" then do
      if t1~v~datatype("W") then return "int"
      return "double"
    end
    otherwise return ""
  end

/* this.x = x with a typed parameter x and no field: the field was left out */
::method fieldDeclared private
  expose d lex T text
  use strict arg n
  i = lex~indexAt(d["e"])
  if i + 1 > T~items then return
  if T[i]~v \== "=" then return
  val = T[i + 1]~v
  type = ""
  j = i
  do while j > 2
    if T[j]~v == val & (T[j + 1]~v == "," | T[j + 1]~v == ")") & T[j]~k == "id" then do
      a = j - 1
      do while a > 1 & T[a]~v \== "(" & T[a]~v \== ","
        a = a - 1
      end
      cand = text~substr(T[a]~e, T[j]~s - T[a]~e)~strip
      if cand \== "" & wordpos(T[a]~v, "( ,") > 0 then do; type = cand; leave; end
    end
    j = j - 1
  end
  if type == "" & T[i + 2]~v == ";" then type = self~literalType(T[i + 1])
  if type == "" then return
  /* the enclosing class body */
  depth = 0; j = i
  do while j > 1
    if T[j]~v == "}" then depth = depth + 1
    if T[j]~v == "{" then do
      if depth = 0 then do
        k = j - 1
        do while k > 1 & wordpos(T[k]~v, "; } {") = 0 & T[k]~v \== "class"
          k = k - 1
        end
        if T[k]~v == "class" then do
          self~add("DECLARED", "the field" n "was never declared: added as" type, "A", self~swap(T[j]~e, T[j]~e, "0a"x || "    private" type n || ";"))
          return
        end
      end
      else depth = depth - 1
    end
    j = j - 1
  end

/* x[i] on something that is not an array */
::method subscript private
  expose d text lex T
  L1 = d["lines"][1]
  parse var L1 "array required, but " type " found"
  o = lex~indexAt(d["pos"])
  if o > T~items then return
  if T[o]~v \== "[" then return
  c = lex~match(o)
  if c = 0 then return
  r = text~substr(d["s"], T[o]~s - d["s"])~strip
  ix = text~substr(T[o]~e, T[c]~s - T[o]~e)~strip
  kind = self~receiverKind(type)
  back = ix~left(1) == "-" & ix~substr(2)~strip~datatype("W")
  after = ""
  if c < T~items then after = T[c + 1]~v
  ends = 0
  if after == "=" | wordpos(after, "+= -= *= /=") > 0 then do
    k = c + 2
    do while k <= T~items
      if wordpos(T[k]~v, "( [ {") > 0 then do; k = lex~match(k); if k = 0 then return; end
      else if T[k]~v == ";" then do; ends = k; leave; end
      k = k + 1
    end
    if ends = 0 then return
    rhs = text~substr(T[c + 1]~e, T[ends]~s - T[c + 1]~e)~strip
  end
  select case kind
    when "string" then do
      if back then ix = r || ".length() -" ix~substr(2)~strip
      if ends = 0 then self~add("SUBSCRIPT", "a String is not an array: charAt", "", self~swap(d["s"], T[c]~e, r || ".charAt(" || ix || ")"))
    end
    when "collection", "map" then do
      get = "get"; set = "set"
      if kind == "map" then do; set = "put"; back = .false; end
      if back then ix = r || ".size() -" ix~substr(2)~strip
      if ends = 0 then self~add("SUBSCRIPT", self~article(self~bare(self~short(type))) "is not an array: get", "", self~swap(d["s"], T[c]~e, r || ".get(" || ix || ")"))
      else do
        if after \== "=" then rhs = r || ".get(" || ix || ")" after~left(1) self~operand(rhs)
        self~add("SUBSCRIPT", self~article(self~bare(self~short(type))) "is not an array:" set, "", self~swap(d["s"], T[ends]~s, r || "." || set || "(" || ix || "," rhs || ")"))
      end
    end
    otherwise nop
  end

/* ---- calls with the wrong arguments ---- */
::method arguments private
  expose d text lex T v
  x = self~span
  call1 = self~callArgs(d["e"])
  if call1 == .nil then return
  if x~right(5) == ".join" then self~joinCall
  req = ""; fnd = ""
  do l over d["lines"]
    s = l~strip
    if s~left(9) == "required:" then req = s~substr(10)~strip
    if s~left(6) == "found:" then fnd = s~substr(7)~strip
  end
  if d["code"] == "err.cant.apply.symbols" then do
    /* no suitable method found for f(A,B); each  method T.f(P,Q) is not applicable */
    parse value d["lines"][1] with "found for " rest
    fnd = rest~substr(rest~pos("(") + 1)
    fnd = fnd~left(fnd~lastPos(")") - 1)
    tried = 0
    do l over d["lines"]
      s = l~strip
      if s~left(7) \== "method " & s~left(12) \== "constructor " then iterate
      if s~right(18) \== "is not applicable" & s~pos(" is not applicable") = 0 then iterate
      sig = s~left(s~pos(" is not applicable"))~strip
      req = sig~substr(sig~pos("(") + 1)
      req = req~left(req~lastPos(")") - 1)
      tried = tried + 1
      if tried <= 12 then self~matchArgs(call1, self~types(req), self~types(fnd))
    end
    return
  end
  a = self~types(req); b = self~types(fnd)
  if x~right(4) == ".get" & a~items = 1 & b~items = 2 then do
    r = x~left(x~length - 4)
    self~add("NAME_FIXED", "Java's get takes no default: getOrDefault", "", self~swap(d["s"], d["e"], r || ".getOrDefault"))
  end
  if b~items = 0 & fnd == "no arguments" then return
  self~matchArgs(call1, a, b)

::method types private
  use strict arg s
  r = .array~new
  if s == "" | s == "no arguments" then return r
  depth = 0; st = 1
  do i = 1 to s~length
    c = s~subchar(i)
    if c == "<" then depth = depth + 1
    if c == ">" then depth = depth - 1
    if c == "," & depth = 0 then do; r~append(s~substr(st, i - st)~strip); st = i + 1; end
  end
  r~append(s~substr(st)~strip)
  return r

::method matchArgs private
  expose text lex d
  use strict arg call1, want, have
  parts = call1[3]
  if want~items \= have~items | parts~items \= have~items then return
  s = .array~new; flag = ""; notes = ""
  open = lex~tokens[lex~indexAt(d["e"])]~e
  at = open
  do i = 1 to parts~items
    p = text~pos(parts[i], at)
    if p = 0 then return
    at = p + parts[i]~length
    if want[i] == have[i] then iterate
    if want[i]~length = 1 then iterate
    if self~assignable(have[i], want[i]) then iterate
    c = self~conversions(parts[i], have[i], want[i], .false)
    if c~items = 0 then return
    s~append(self~sp(p, parts[i]~length, c[1][1]))
    if c[1][2] \== "" then flag = c[1][2]
    notes = notes || ", argument" i || ":" c[1][4]
  end
  if s~items = 0 then return
  self~add("ARGUMENT_FIXED", notes~substr(3), flag, s)

::method assignable private
  use strict arg a, b
  if b == "java.lang.Object" then return .true
  order = "byte short int long float double"
  pa = a
  if .JavaWords~primOf(a) \== "" then pa = .JavaWords~primOf(a)
  if pa == "char" then pa = "int"
  if wordpos(pa, order) > 0 & wordpos(b, order) > 0 then return wordpos(pa, order) <= wordpos(b, order)
  return .false

/* ---- structure ---- */
::method expected private
  expose d text lex T
  m = d["lines"][1]
  p = d["pos"]
  if m~pos("';'") > 0 then do
    i = lex~indexAt(p) - 1
    if i > 0 then if T[i]~e < p then self~add("SEMICOLON", "; added", "", self~swap(T[i]~e, T[i]~e, ";"), .true)
    self~add("SEMICOLON", "; added at the fault", "", self~swap(p, p, ";"), .true)
  end
  if m~left(3) == "')'" | m~pos(" ')'") > 0 then self~add("BRACKET_ADDED", ") added", "A", self~swap(p, p, ")"), .true)
  if m~left(3) == "']'" then self~add("BRACKET_ADDED", "] added", "A", self~swap(p, p, "]"), .true)
  if m == "class expected" then do
    i = lex~indexAt(p)
    if i <= T~items then if T[i]~v~lower == "class" & T[i]~v \== "class" then self~add("KEYWORD_CASE", "Java's keyword is class, not" T[i]~v, "", self~swap(T[i]~s, T[i]~e, "class"), .true)
  end
  if m~pos("class, interface, enum") > 0 | d["code"] == "err.class.method.or.field.expected" then do
    i = lex~indexAt(p)
    if i <= T~items then if T[i]~v == "}" then self~add("BRACE_REMOVED", "a } with no { removed", "A", self~swap(T[i]~s, T[i]~e, ""), .true)
  end

::method endOfFile private
  expose text T
  need = 0
  do t1 over T
    if t1~v == "{" then need = need + 1
    if t1~v == "}" then need = need - 1
  end
  if need < 1 then return
  nl = "0a"x
  s = text~strip("T", " " || "090a0d"x)
  e = s~length + 1
  tail = ""
  do k = need - 1 to 0 by -1
    tail = tail || nl || "    "~copies(k) || "}"
  end
  self~add("BRACE_ADDED", "the text ends inside a block:" need "} added", "I", self~swap(e, text~length + 1, tail || nl), .true)

/* the method round a position: (index of its "(", index of its "{"), or .nil */
::method enclosing private
  expose lex T
  use strict arg pos
  j = min(lex~indexAt(pos), T~items)
  depth = 0
  do while j > 1
    if T[j]~v == "}" then depth = depth + 1
    if T[j]~v == "{" then do
      if depth > 0 then depth = depth - 1
      else do
        if T[j - 1]~v == "->" then return .nil
        k = j - 1
        do while k > 1 & T[k]~v \== ")" & (T[k]~k == "id" | T[k]~v == "," | T[k]~v == ".")
          k = k - 1
        end
        if T[k]~v == ")" then do
          o = lex~match(k)
          if o > 2 then if T[o - 1]~k == "id" & \.JavaWords~keyword(T[o - 1]~v) then do
            b = T[o - 2]
            if b~v \== "new" & b~v \== "." then return .array~of(o, j, k)
          end
        end
      end
    end
    j = j - 1
  end
  return .nil

::method throwsClause private
  expose d text T
  L1 = d["lines"][1]
  parse var L1 "unreported exception " ex ";"
  m = self~enclosing(d["pos"])
  if m == .nil then return
  ex = self~short(ex)
  if ex~left(8) == "java.io." then do
    /* the name needs its import; the full name is right without one */
    nop
  end
  if m[3] + 1 < m[2] then self~add("THROWS_ADDED", "the method can throw" ex || ": added to its throws (try/catch is the other way)", "A", self~swap(T[m[2] - 1]~e, T[m[2] - 1]~e, "," ex))
  else self~add("THROWS_ADDED", "the method can throw" ex || ": declared with throws (try/catch is the other way)", "A", self~swap(T[m[3]]~e, T[m[3]]~e, " throws" ex))

::method staticMember private
  expose d T
  L1 = d["lines"][1]
  parse var L1 "non-static method " n "("
  if n == "" | L1~left(17) \== "non-static method" then return
  if n~left(1) == "<" then n = n~substr(n~pos(">") + 1)
  do i = 2 to T~items - 1
    if T[i]~v \== n | T[i + 1]~v \== "(" then iterate
    b = T[i - 1]
    if \(b~k == "id" | b~v == ">" | b~v == "]") then iterate
    if wordpos(b~v, "return new else throw") > 0 then iterate
    /* back to the start of the declaration, past the modifiers */
    k = i - 1
    do while k > 1 & wordpos(T[k]~v, "; { } )") = 0
      k = k - 1
    end
    k = k + 1
    do while wordpos(T[k]~v, "public private protected") > 0
      k = k + 1
    end
    self~add("STATIC_ADDED", n || "() is called without an object: made static", "A", self~swap(T[k]~s, T[k]~s, "static "))
    return
  end

::method override private
  expose d T lex v text
  i = lex~indexAt(d["s"])
  k = i + 1
  do while k < T~items
    if T[k]~v == "(" then leave
    k = k + 1
  end
  if k >= T~items then return
  n = T[k - 1]~v
  /* the enclosing class */
  c = ""; depth = 0; j = i
  do while j >= 1
    if T[j]~v == "}" then depth = depth + 1
    if T[j]~v == "{" then depth = depth - 1
    if depth < 0 & wordpos(T[j]~v, "class enum record interface") > 0 then do; c = T[j + 1]~v; leave; end
    j = j - 1
  end
  if c == "" then return
  do m over v["report"]~members(c)
    if m["name"]~upper == n~upper & m["name"] \== n then do
      self~add("CASE_FIXED", n || "() overrides" m["name"] || "(), spelled so", "", self~swap(T[k - 1]~s, T[k - 1]~e, m["name"]), .false, .true)
      return
    end
  end

/* Map<..> m = {};  List<..> l = {1, 2}; */
::method initializer private
  expose d text
  L1 = d["lines"][1]
  parse var L1 "illegal initializer for " type
  x = self~span
  inner = x~substr(2, max(0, x~length - 2))~strip
  b = self~bare(self~short(type))
  if b == "Map" & inner == "" then self~add("COLLECTION_MADE", "{} is not a Map: new HashMap<>()", "", self~swap(d["s"], d["e"], "new HashMap<>()"), .true)
  if (b == "List" | b == "ArrayList" | b == "Collection") then do
    if inner == "" then n = "new ArrayList<>()"
    else n = "new ArrayList<>(List.of(" || inner || "))"
    self~add("COLLECTION_MADE", "{ } is not a List:" n, "", self~swap(d["s"], d["e"], n), .true)
  end
