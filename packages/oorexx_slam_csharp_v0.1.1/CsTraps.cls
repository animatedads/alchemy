/* CsTraps.cls -- C# the compiler accepts and the author did not mean.
 *  Architecture: Tom Dyer (incorrect casts).  Code: Claude (Opus 5.6),
 *  2026-12-24.
 *
 *  Reads the compiler's typed facts (CsReport~facts) about code that already
 *  compiles. fixes: what fails every time it runs, with the form that does
 *  what was asked. warnings: legal, and probably not meant; the text is not
 *  changed, and where the meaning is plain the warning carries the form
 *  probably wanted (CsFixer compiles them into "suggested").
 *
 *  Fixes: CAST_ALWAYS_FAILS LOOP_PAST_END; and, in text that came as Python,
 *  PYTHON_DIVISION NEGATIVE_INDEX.
 *  Warnings: CAST_WILL_FAIL INT_DIVISION INT_OVERFLOW CAST_BINDS_FIRST
 *  OBJECT_IDENTITY NEGATIVE_INDEX NEAR_NAME HIDES_MEMBER LOOP_PAST_END
 *  EMPTY_NOT_DECIDED CAST_OF_SEQUENCE FORMAT_PERCENT RESULT_UNUSED
 *  PRINTS_TYPE_NAME SELF_ASSIGNMENT
 *  Not warned: == on strings. In C# it compares the text.
 */
::requires "CsLex.cls"
::requires "CsNames.cls"

::class CsTraps public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"

::method init
  expose v fixer pythonic text lex T rep fixes warnings
  use strict arg v, fixer, pythonic = .false
  text = v["text"]; lex = v["lex"]; T = lex~tokens; rep = v["report"]
  fixes = .array~new; warnings = .array~new

::method run
  expose fixes warnings rep v lex text T fixer
  r = .directory~new
  r["fixes"] = fixes; r["warnings"] = warnings
  hasMain = .false; nearMain = .nil
  do f over rep~facts
    select case f[1]
      when "CAST" then self~cast(f)
      when "BIN" then self~binary(f)
      when "INDEX" then self~index(f)
      when "CALL" then self~castAll(f)
      when "LOOP" then self~loopEnd(f)
      when "UNUSED" then self~unused(f)
      when "PRINT" then self~printed(f)
      when "DECL" then do
        if f[4] == "Main" then hasMain = .true
        if f[4] == "main" & f[6] = 1 & f[5] <= 1 then nearMain = f
        self~declared(f)
      end
      otherwise nop
    end
  end
  if nearMain \== .nil & \hasMain then do
    a = self~at(nearMain[2]); b = self~at(nearMain[3])
    self~warn("NEAR_NAME", a, "main() is legal, but .NET starts only a method spelled Main", .array~of(a, b - a, "Main"))
  end
  do d over rep~warnings
    s = fixer~own(v, d["s"]); e = fixer~own(v, d["e"])
    if wordpos(d["code"], "CS0252 CS0253") > 0 then self~warn("OBJECT_IDENTITY", s, "one side is an object, so == asks if they are the same object, not the same text or value: cast it to the other type first", .nil)
    if d["code"] == "CS0114" then do
      parse value d["msg"] with "'" n "'"
      n = text~substr(s, e - s)
      i = lex~indexAt(s)
      if i > 1 then self~warn("HIDES_MEMBER", s, n || "() hides the one it was meant to replace, and callers through the base class still get the old one", .array~of(T[i - 1]~s, 0, "override "))
    end
    if d["code"] == "CS1717" then self~warn("SELF_ASSIGNMENT", s, "a variable assigned to itself", .nil)
  end
  self~formats
  return r

/* a fact's position (unit from 0 in the wrapped text) as a byte in the text */
::method at private
  expose rep v fixer
  use strict arg u
  return fixer~own(v, rep~at(u))

::method source private
  expose text
  use strict arg s, e
  return text~substr(s, e - s)

::method warn private
  expose warnings
  use strict arg code, at, what, splice
  if splice \== .nil then what = what || "; probably" splice[3]~strip
  warnings~append(.array~of(code, at, what, splice))

::method fix private
  expose fixes
  use strict arg code, s, e, new, what
  c = .directory~new
  c["code"] = code; c["flag"] = ""; c["what"] = what
  c["splices"] = .array~of(.array~of(s, e - s, new))
  fixes~append(c)

::method article private
  use strict arg w
  if "AEIOaeio"~pos(w~left(1)) > 0 then return "an" w
  return "a" w

::method operand private
  use strict arg x
  l = .CsLex~new(x)
  if l~operandEnd(1) = l~tokens~items & wordpos(l~tokens[1]~v, "new - !") = 0 then return x
  return "(" || x || ")"

/* CAST start end innerStart innerEnd bracketed target source kindTarget
   kindSource innerKind method conversion neverHeld heldIsValue parent sequence */
::method cast private
  use strict arg f
  s = self~at(f[2]); e = self~at(f[3]); is = self~at(f[4]); ie = self~at(f[5])
  to = f[7]; from = f[8]; inner = self~source(is, ie)
  bare = inner
  if f[6] = 1 then bare = inner~substr(2, inner~length - 2)~strip
  tk = f[9]; m = f[12]
  if f[14] \== "" then do
    held = f[14]
    if self~source(1, s)~pos(bare "is ") > 0 then return      /* asked first */
    /* object o = 5; (long) o  : a boxed int comes out only as an int */
    if f[15] = 1 & .CsWords~numeric(held) & .CsWords~numeric(to) then do
      n = "(" || to || ") (" || held || ")" self~operand(bare)
      self~fix("CAST_ALWAYS_FAILS", s, e, n, bare "holds" self~article(held) "in a box, and a box opens only as its own type: (" || to || ") throws InvalidCastException every time:" n)
      return
    end
    self~warn("CAST_WILL_FAIL", s, bare "holds" self~article(held) || ", never" self~article(to) || ": the cast throws InvalidCastException every time", .nil)
    return
  end
  /* (List<T>) items.Where(..) : a query is never the list */
  if m~left(23) == "System.Linq.Enumerable." & f[17] = 1 then do
    name = m~substr(24)
    lazy = wordpos(name, "Where Select SelectMany Concat Distinct DistinctBy OrderBy OrderByDescending ThenBy Take Skip TakeWhile SkipWhile Union Intersect Except Zip Range Repeat Reverse Cast OfType Append Prepend GroupBy") > 0
    n = ""
    if to~left(5) == "List<" then n = ".ToList()"
    if to~right(2) == "[]" then n = ".ToArray()"
    if to~left(8) == "HashSet<" then n = ".ToHashSet()"
    if lazy & n \== "" then do
      new = self~operand(bare) || n
      self~fix("CAST_ALWAYS_FAILS", s, e, new, name || "() makes a query, not" self~article(to) || ", so the cast throws InvalidCastException every time: made with" n~substr(2))
      return
    end
  end
  if wordpos(to, "double float decimal") > 0 & f[11] == "DivideExpression" & f[6] = 1 then return      /* told by the division itself */
  if to == "long" & f[6] = 1 & from == "int" & wordpos(f[11], "MultiplyExpression AddExpression LeftShiftExpression") > 0 then do
    l = .CsLex~new(bare); k = l~operandEnd(1)
    n = "(long)" self~operand(bare)
    if k > 0 then n = "(long)" bare
    self~warn("INT_OVERFLOW", s, "the int result can overflow before it is cast to long: cast one side first", .array~of(s, e - s, n))
  end
  if f[16] == "MultiplyExpression" & wordpos(to, "int long") > 0 & (m == "System.Random.NextDouble" | m == "System.Random.NextSingle") then
    self~warn("CAST_BINDS_FIRST", s, "(" || to || ") applies to NextDouble() alone, which is always 0 then: the product needs brackets", .nil)

/* BIN start end op leftStart leftEnd rightStart rightEnd leftType rightType
   leftKind rightKind converted parent castType */
::method binary private
  expose pythonic
  use strict arg f
  if f[4] \== "/" then return
  s = self~at(f[2]); e = self~at(f[3])
  if f[11] == "whole" & f[12] == "whole" then do
    left = self~source(self~at(f[5]), self~at(f[6])); right = self~source(self~at(f[7]), self~at(f[8]))
    l = .CsLex~new(left)
    if l~operandEnd(1) \= l~tokens~items then left = "(" || left || ")"
    if pythonic & f[15] == "" then do
      n = "(double)" left "/" right
      self~fix("PYTHON_DIVISION", s, e, n, "Python's / keeps the fraction and C#'s does not between whole numbers:" n)
      return
    end
    want = f[13]
    if f[15] \== "" then want = f[15]
    if wordpos(want, "double float decimal") > 0 & \pythonic then self~warn("INT_DIVISION", s, "a whole-number division, made" self~article(want) "afterwards: the fraction is already gone", .array~of(s, e - s, "(" || want || ")" left "/" right))
  end
  self~emptyDivision(f, s, e)

/* total / x.Length with nothing said about an empty x */
::method emptyDivision private
  expose text T lex
  use strict arg f, s, e
  b = self~source(self~at(f[7]), self~at(f[8]))~space(0)
  x = ""
  do z over .array~of(".Length", ".Count", ".Count()", ".LongCount()")
    if b~length > z~length & b~right(z~length) == z then x = b~left(b~length - z~length)
  end
  if x == "" then return
  from = 1; depth = 0
  do j = lex~indexAt(s) - 1 to 1 by -1
    if T[j]~v == "}" then depth = depth + 1
    if T[j]~v == "{" then do; depth = depth - 1; if depth < 0 then from = T[j]~s; end
    if depth < 0 then if wordpos(T[j]~v, "class struct record") > 0 then leave
  end
  before = text~substr(from, s - from)~space(0)~changeStr("0a"x, "")
  do ask over .array~of(b || "==0", b || "<1", b || ">0", b || "!=0", "0==" || b, b || "<=0", "0<" || b, x || ".Any()", b || "is0", x || "is{" || ".Length", b || ">=1")
    if before~pos(ask) > 0 then return
  end
  if before~pos(x || "={") > 0 | before~pos(x || "=new[]{") > 0 then return       /* filled on the spot */
  if f[11] == "whole" & f[12] == "whole" then r = "a DivideByZeroException"
  else if f[9] == "decimal" then r = "a DivideByZeroException"
  else r = "NaN (not a number)"
  self~warn("EMPTY_NOT_DECIDED", s, "an empty" x "gives" r "here: say what the answer for nothing should be (NaN, 0, null, an exception); it is not a fault SLAM can settle", .nil)

/* INDEX start end ownerStart ownerEnd text kind */
::method index private
  expose pythonic
  use strict arg f
  x = f[6]~space(0)
  if x~left(1) \== "-" | \x~substr(2)~datatype("W") then return
  if wordpos(f[7], "array string list") = 0 then return
  s = self~at(f[2]); e = self~at(f[3]); n = "^" || x~substr(2)
  why = "a negative subscript always fails in C#; from the end it is [" || n || "]"
  if pythonic then self~fix("NEGATIVE_INDEX", s, e, n, why)
  else self~warn("NEGATIVE_INDEX", s, why, .array~of(s, e - s, n))

/* CALL start end ownerStart ownerEnd Cast target element valueType */
::method castAll private
  use strict arg f
  if f[8] == "" | f[7] == f[8] then return
  if .CsWords~numeric(f[7]) & .CsWords~numeric(f[8]) then do
    s = self~at(f[2]); e = self~at(f[3])
    n = self~source(self~at(f[4]), self~at(f[5])) || ".Select(x => (" || f[7] || ") x)"
    self~warn("CAST_OF_SEQUENCE", s, "Cast<" || f[7] || ">() on" f[8] "items throws InvalidCastException at the first one: it unboxes, it does not convert", .array~of(s, e - s, n))
  end

/* UNUSED start end ownerStart ownerEnd method home ownerType returns kind
   nameStart nameEnd */
::method unused private
  use strict arg f
  s = self~at(f[2]); owner = self~source(self~at(f[4]), self~at(f[5]))
  if f[7] == "string" then do
    sp = .nil
    if f[9] == "string" then if owner~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789.") = 0 then sp = .array~of(s, 0, owner "= ")
    self~warn("RESULT_UNUSED", s, f[6] || "() gives a new string and leaves the old one as it was; the new one is not kept", sp)
    return
  end
  if f[6] == "Append" & wordpos(f[10], "list collection") > 0 then do
    self~warn("RESULT_UNUSED", s, "Append() gives a new sequence and leaves" owner "as it was", .array~of(self~at(f[11]), self~at(f[12]) - self~at(f[11]), "Add"))
    return
  end
  self~warn("RESULT_UNUSED", s, f[6] || "() gives a new result and leaves" owner "as it was; the result is not kept", .nil)

/* PRINT start end type kind */
::method printed private
  use strict arg f
  s = self~at(f[2]); e = self~at(f[3]); x = self~source(s, e)
  self~warn("PRINTS_TYPE_NAME", s, "this prints the name of the type" f[4] || ", not what is in it", .array~of(s, e - s, 'string.Join(", ",' x || ")"))

/* DECL start end name parameters static returns override returnStart */
::method declared private
  use strict arg f
  if f[8] = 1 then return
  n = f[4]; c = f[5]
  want = ""
  select case .CsNames~folded(n)
    when "TOSTRING" then if c = 0 then want = "ToString"
    when "EQUALS" then if c = 1 then want = "Equals"
    when "HASHCODE", "GETHASHCODE" then if c = 0 then want = "GetHashCode"
    otherwise nop
  end
  if want == "" | want == n then return
  s = self~at(f[2]); e = self~at(f[3])
  self~warn("NEAR_NAME", s, n || "() is legal, but C# calls" want || "(), so this method is never used for it: public override .." want, .nil)

/* LOOP condStart condEnd variable right bodyStart bodyEnd step first */
::method loopEnd private
  use strict arg f
  i = f[4]; end1 = f[5]~space(0); x = ""
  do z over .array~of(".Length", ".Count")
    if end1~right(z~length) == z then x = end1~left(end1~length - z~length)
  end
  if x == "" | wordpos(f[8]~space(0), i || "++ ++" || i i || "+=1") = 0 then return
  body = self~source(self~at(f[6]), self~at(f[7]))
  if body~space(0)~pos(x || "[" || i || "]") = 0 then return
  l = .CsLex~new(body); T = l~tokens
  certain = wordpos(f[9], "0 1") > 0
  do k = 1 to T~items
    w = T[k]~v
    if T[k]~k \== "str" & wordpos(w, "break return throw continue try if while for foreach switch && || ? ?? catch goto Add AddRange Remove RemoveAt Clear Insert") > 0 then certain = .false
    if w == i & k < T~items then if wordpos(T[k + 1]~v, "= += -= ++ --") > 0 then certain = .false
    if w == i & k > 1 then if wordpos(T[k - 1]~v, "++ --") > 0 then certain = .false
  end
  s = self~at(f[2]); e = self~at(f[3])
  new = i "<" f[5]
  why = "the last turn reads" x "one past its end (its last item is at" end1 "- 1)"
  if certain then self~fix("LOOP_PAST_END", s, e, new, why || ", every time:" new)
  else self~warn("LOOP_PAST_END", s, why "unless something stops the loop first", .array~of(s, e - s, new))

/* string.Format("%s ..", x) prints the %s */
::method formats private
  expose T lex text
  do i = 1 to T~items - 3
    if T[i]~v \== "Format" & T[i]~v \== "WriteLine" then iterate
    if T[i + 1]~v \== "(" | T[i + 2]~k \== "str" | T[i + 3]~v \== "," then iterate
    f = T[i + 2]~v
    if f~left(1) \== '"' | f~pos("{0") > 0 then iterate
    p = f~pos("%")
    if p = 0 then iterate
    if pos(f~substr(p + 1, 1), "sdfx.") = 0 then iterate
    n = 0; o = ""; k = 1
    do while k <= f~length
      c = f~subchar(k)
      if c \== "%" then do; o = o || c; k = k + 1; iterate; end
      q = f~verify("0123456789.", "N", k + 1)
      if q = 0 then leave
      kind = f~subchar(q); spec = f~substr(k + 1, q - k - 1)
      if pos(kind, "sdfx") = 0 then do; o = o || c; k = k + 1; iterate; end
      a = ""
      if kind == "f" then do; a = ":F6"; if spec~pos(".") > 0 then a = ":F" || spec~substr(spec~pos(".") + 1); end
      if kind == "x" then a = ":x"
      o = o || "{" || n || a || "}"; n = n + 1; k = q + 1
    end
    self~warn("FORMAT_PERCENT", T[i]~s, "C# prints %s as it stands: its placeholders are {0}, {1}", .array~of(T[i + 2]~s, T[i + 2]~e - T[i + 2]~s, o))
  end
