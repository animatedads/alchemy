/* CsProposals.cls -- candidate fixes for one compiler diagnostic.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24.
 *  Nothing here is trusted: CsFixer recompiles each candidate and keeps only
 *  what the compiler accepts. A candidate is a Directory: code, what, flag
 *  ("" one right fix, A a choice of meaning, I cut-off input closed), splices
 *  (arrays of start, length, new text), loose (may uncover other faults),
 *  only (certain: do not look for others), first (preferred on a tie),
 *  strict (offered for a name that may belong to another file).
 *
 *  Edit codes: LITERAL_SUFFIX QUOTES CAST_FIXED CAST_ADDED(A) LOSSY_CAST(A)
 *  STRING_PARSED TO_STRING COPIED WIDENED(A) CONDITION(A)
 *  ASSIGN_IN_CONDITION CASE_FIXED MISSPELLED(A) NAME_FIXED USING_ADDED
 *  WRONG_NAMESPACE MISSING_CALL NOT_A_METHOD SUBSCRIPT SUBSTRING_LENGTH
 *  FORMAT_STRING ARGUMENT_FIXED DECLARED(A) STRING_COMPARED STRING_REPEATED
 *  CHAINED_COMPARE SEMICOLON BRACKET_ADDED(A) BRACE_ADDED(I)
 *  BRACE_REMOVED(A) BREAK_ADDED(A) STATIC_ADDED(A) ASYNC_ADDED(A)
 *  COLLECTION_MADE KEYWORD_CASE STATEMENTS_FIRST POWER DIAMOND
 *  NEW_ADDED OUT_ADDED OUT_REMOVED LAMBDA DECLARATION_WORD AWAIT_ADDED ACCESSOR_ADDED ACCESS_WIDENED(A) NULL_TEST(A) NULLABLE(A)
 */
::requires "CsLex.cls"
::requires "CsNames.cls"

::class CsProposals public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"

::method init
  expose v d fixer text lex T out
  use strict arg v, d, fixer
  text = v["text"]; lex = v["lex"]; T = lex~tokens
  out = .array~new

::method add private
  expose out
  use strict arg code, what, flag, splices, opts = ""
  c = .directory~new
  c["code"] = code; c["what"] = what; c["flag"] = flag; c["splices"] = splices
  do o over .array~of("loose", "only", "first", "strict"); c[o] = wordpos(o, opts) > 0; end
  out~append(c)

::method swap private
  use strict arg s, e, new
  return .array~of(.array~of(s, e - s, new))

::method span private
  expose d text
  return text~substr(d["s"], d["e"] - d["s"])

::method list
  expose d out v
  c = d["code"]
  select
    when wordpos(c, "CS0029 CS0266") > 0 then self~convertFault
    when c == "CS0030" then self~castFault
    when c == "CS0664" then self~suffix
    when c == "CS0031" | c == "CS0221" then self~tooBig
    when c == "CS1503" then self~argument
    when c == "CS0023" then self~unary
    when c == "CS0019" | c == "CS0034" then self~binary
    when c == "CS0193" then self~power
    when c == "CS7003" then self~diamond
    when c == "CS0037" then self~neverNull
    when c == "CS1929" then self~wrongReceiver
    when c == "CS0673" then self~add("KEYWORD_CASE", "C#'s keyword is void, not Void", "", self~swap(d["e"] - 4, d["e"], "void"), "loose only")
    when wordpos(c, "CS0149 CS0119") > 0 then self~newLine
    when wordpos(c, "CS9135 CS0150 CS0118") > 0 then self~notPattern
    when wordpos(c, "CS0539 CS0535") > 0 then self~interfaceMember
    when wordpos(c, "CS1620 CS1615") > 0 then self~byReference
    when wordpos(c, "CS0050 CS0051 CS0052 CS0053 CS0054 CS0055 CS0056 CS0057 CS0058 CS0059 CS0060 CS0061") > 0 then self~access
    when wordpos(c, "CS1061 CS0117") > 0 then self~member
    when c == "CS1955" then self~notAMethod
    when wordpos(c, "CS0428 CS8917 CS0201 CS0815 CS1656") > 0 then self~methodGroup
    when c == "CS0103" then self~name
    when wordpos(c, "CS0246 CS0308") > 0 then self~typeName
    when c == "CS0234" then self~spaceName
    when c == "CS0021" then self~subscript
    when c == "CS0120" then self~staticMember
    when wordpos(c, "CS4032 CS4033") > 0 then self~asyncMethod
    when c == "CS0115" then self~override
    when wordpos(c, "CS9176 CS0820") > 0 then self~collection
    when wordpos(c, "CS0622 CS8752") > 0 then self~braces
    when wordpos(c, "CS0163 CS8070") > 0 then self~fallThrough
    when c == "CS8803" then self~statementsFirst
    when c == "CS1022" then self~extra
    when c == "CS8180" then self~expected
    when c == "CS1014" then self~accessor
    when wordpos(c, "CS1002 CS1003 CS1026 CS1513 CS1514") > 0 then self~expected
    when c == "CS1501" | c == "CS7036" then self~argumentCount
    otherwise nop
  end
  if v["parse"] > 0 then self~lineBefore
  return out

/* ---- expressions ---- */
::method whole private
  use strict arg x
  l = .CsLex~new(x)
  if l~tokens~items = 0 then return .false
  if wordpos(l~tokens[1]~v, "new - ! await") > 0 then return .false
  return l~operandEnd(1) = l~tokens~items

::method operand private
  use strict arg x
  if self~whole(x) then return x
  return "(" || x || ")"

::method castOperand private
  use strict arg x
  l = .CsLex~new(x)
  if x~left(1) \== "-" & l~tokens~items > 0 then if l~operandEnd(1) = l~tokens~items then return x
  return "(" || x || ")"

::method article private
  use strict arg w
  if "AEIOaeio"~pos(w~left(1)) > 0 then return "an" w
  return "a" w

/* new text for x so that it is a `to`: arrays of (new, flag, code, what) */
::method conversions private
  use strict arg x, from, fk, to, cast
  r = .array~new
  l = .CsLex~new(x); kind = ""
  if l~tokens~items = 1 then kind = l~tokens[1]~k
  bareTo = to; p = to~pos("<"); if p > 0 then bareTo = to~left(p - 1)
  num = .CsWords~numeric(to); fnum = .CsWords~numeric(from)
  select
    when from == "" | from == "<null>" then nop
    when to == "string" then do
      if kind == "chr" then do
        b = x~substr(2, x~length - 2)
        if b == '"' then b = '\"'; if b == "\'" then b = "'"
        r~append(.array~of('"' || b || '"', "", "QUOTES", "the character" x "written as a string"))
      end
      else if from == "char[]" then r~append(.array~of("new string(" || x || ")", "", "TO_STRING", "characters made a string with new string(..)"))
      else if from == "object" then r~append(.array~of("(string)" self~castOperand(x), "A", "CAST_ADDED", "object cast to string; it fails at run time if it holds something else"))
      else if wordpos(fk, "whole real bool other") > 0 then r~append(.array~of(self~operand(x) || ".ToString()", "", "TO_STRING", self~article(from) "is made a string with ToString()"))
    end
    when from == "string" & to == "char" then do
      b = x~substr(2, max(0, x~length - 2))
      if kind == "str" then do
        if b == "'" then b = "\'"
        q = .CsLex~new("'" || b || "'")
        if q~tokens~items = 1 then if q~tokens[1]~k == "chr" then r~append(.array~of("'" || b || "'", "", "QUOTES", "the one-character string" x "written as a character"))
      end
      else r~append(.array~of(self~operand(x) || "[0]", "A", "SUBSCRIPT", "the first character of the string taken"))
    end
    when from == "string" & to == "bool" & \cast then do
      if x == '"true"' | x == '"false"' then r~append(.array~of(x~strip(, '"'), "", "QUOTES", "the string" x "written as the bool"))
      else r~append(.array~of(self~truth(x, fk, .false), "A", "CONDITION", "C# conditions are bool only: a string is asked whether it is empty"))
    end
    when from == "string" & (num | to == "bool" | to == "DateTime") then do
      f = "A"; if cast then f = ""
      t1 = to~strip("T", "?")
      why = "a string is never" self~article(t1) || ":"
      if cast then why = "a cast cannot turn a string into" self~article(t1) || ":"
      r~append(.array~of(t1 || ".Parse(" || x || ")", f, "STRING_PARSED", why "read with" t1 || ".Parse"))
    end
    when to == "bool" then do
      n = self~truth(x, fk, .false)
      if n \== "" then r~append(.array~of(n, "A", "CONDITION", "C# conditions are bool only: written as" n))
    end
    when from == "bool" & num then r~append(.array~of("(" || self~operand(x) "? 1 : 0)", "A", "CONDITION", "a bool is not a number in C#: true written as 1"))
    when from == to || "?" then r~append(.array~of(self~operand(x) || ".Value", "A", "CAST_FIXED", from "may be null: Value throws when it is"))
    when num & fnum then do
      if kind == "num" then do
        n = self~literal(x, to)
        if n \== "" then do; r~append(.array~of(n, "", "LITERAL_SUFFIX", x "written as" self~article(to) "literal," n)); return r; end
      end
      r~append(.array~of("(" || to || ")" self~castOperand(x), "A", "LOSSY_CAST", self~loss(from, to)))
    end
    when wordpos(fk, "list collection sequence array map") > 0 & bareTo == "List" then r~append(.array~of(self~operand(x) || ".ToList()", "", "COPIED", self~article(from) "is not a List: copied with ToList()"))
    when wordpos(fk, "list collection sequence") > 0 & to~right(2) == "[]" then r~append(.array~of(self~operand(x) || ".ToArray()", "", "COPIED", self~article(from) "is not an array: copied with ToArray()"))
    when wordpos(fk, "list collection sequence array") > 0 & bareTo == "HashSet" then r~append(.array~of(self~operand(x) || ".ToHashSet()", "", "COPIED", self~article(from) "is not a HashSet: copied with ToHashSet()"))
    when from == "Task<" || to || ">" then r~append(.array~of("await" self~castOperand(x), "", "AWAIT_ADDED", "the call gives a" from || ": await takes the" to "out of it"))
    when \cast then r~append(.array~of("(" || to || ")" self~castOperand(x), "A", "CAST_ADDED", from "cast to" to || "; it can fail at run time"))
    otherwise nop
  end
  return r

::method loss private
  use strict arg f, t
  if wordpos(f, "float double decimal") > 0 & wordpos(t, "float double decimal") = 0 then return f "to" t "needs a cast, and the cast drops the fraction (Math.Round would round it)"
  if f == "decimal" | t == "decimal" then return f "and" t "do not mix: cast to" t || " (decimal is exact, double is not)"
  return f "to" t "needs a cast; a value outside" t || "'s range changes"

::method literal private
  use strict arg x, to
  s = x~changeStr("_", "")
  if s~left(2)~lower == "0x" | s~left(2)~lower == "0b" then return ""
  body = x
  if "lLuUfFdDmM"~pos(s~right(1)) > 0 then do; s = s~left(s~length - 1); body = x~left(x~length - 1); end
  if \s~datatype("N") then return ""
  numeric digits 40
  isWhole = s~pos(".") = 0 & s~upper~pos("E") = 0
  select case to
    when "float" then return body || "f"
    when "decimal" then return body || "m"
    when "double" then return body
    when "long" then if isWhole then return body
    when "int" then if isWhole then if s <= 2147483647 then return body
    otherwise nop
  end
  return ""

::method truth private
  use strict arg x, kind, negate
  if \self~whole(x) then x = "(" || x || ")"
  select case kind
    when "whole", "real" then do; if negate then return x "== 0"; return x "!= 0"; end
    when "string" then do; if negate then return "string.IsNullOrEmpty(" || x || ")"; return "!string.IsNullOrEmpty(" || x || ")"; end
    when "list", "collection", "map" then do; if negate then return x || ".Count == 0"; return x || ".Count > 0"; end
    when "array" then do; if negate then return x || ".Length == 0"; return x || ".Length > 0"; end
    when "sequence" then do; if negate then return "!" || x || ".Any()"; return x || ".Any()"; end
    when "other" then do; if negate then return x "== null"; return x "!= null"; end
    otherwise return ""
  end

/* ---- types that do not fit ---- */
::method convertFault private
  expose d text lex T fixer v
  parse value d["msg"] with "type '" from "' to '" to "'"
  from = self~short(from); to = self~short(to)
  x = self~span
  if x == "" then return
  i = lex~indexAt(d["s"])
  info = fixer~expression(v, d["s"], d["e"])
  fk = info["kind"]
  if i > 1 then if wordpos(T[i - 1]~v, "and or") > 0 then do; self~notPattern; return; end
  if to == "bool" then do
    /* if (x = 5) */
    j = lex~indexAt(d["e"]) - 1
    do k = i to j
      if T[k]~v == "=" then do
        self~add("ASSIGN_IN_CONDITION", "a condition assigns: = written as ==", "", self~swap(T[k]~s, T[k]~e, "=="), "only")
        return
      end
      if wordpos(T[k]~v, "( [ {") > 0 then k = max(k, lex~match(k))
    end
  end
  if to == "int" & i > 3 then if T[i]~k == "num" & T[i - 1]~v == "=" & T[i - 3]~v == "int" then do
    if self~literal(x, "int") == "" & T[i]~v~pos(".") = 0 then self~add("WIDENED", x "does not fit an int: the variable declared long", "A", self~swap(T[i - 3]~s, T[i - 3]~e, "long"))
    if self~literal(x, "int") == "" then if T[i]~v~pos(".") = 0 then return
  end
  /* total = 0 made total an int, and a double is added to it later */
  if wordpos(to, "int long float") > 0 & wordpos(from, "long float double") > 0 & i <= T~items then do
    n = ""
    if T[i]~k == "id" & i < T~items then if wordpos(T[i + 1]~v, "+= -= *= /=") > 0 then n = T[i]~v
    if i > 2 then if T[i - 1]~v == "=" & T[i - 2]~k == "id" then n = T[i - 2]~v
    if n \== "" then do
      k = self~declaredAt(n, i - 1)
      if k > 0 & k \= i - 3 then do
        f = "loose"; if T[k]~v == "var" then f = "loose first"
        self~add("WIDENED", n "is given a" from "later: declared" from, "A", self~swap(T[k]~s, T[k]~e, from), f)
      end
    end
    if fk == "" | x~pos("=") > 0 then return
  end
  /* b |= 1 << n : the right side is what needs the cast */
  if i <= T~items then do k = i + 1 to lex~indexAt(d["e"]) - 1
    if wordpos(T[k]~v, "( [ {") > 0 then do; k = max(k, lex~match(k)); iterate; end
    if wordpos(T[k]~v, "|= &= ^= += -= *= /= %=") = 0 then iterate
    x = text~substr(T[k + 1]~s, d["e"] - T[k + 1]~s)
    do c over self~conversions(x, from, "whole", to, .false)
      self~add(c[3], c[4], c[2], self~swap(T[k + 1]~s, d["e"], c[1]))
    end
    return
  end
  do c over self~conversions(x, from, fk, to, .false)
    self~add(c[3], c[4], c[2], self~swap(d["s"], d["e"], c[1]))
  end

/* (type) x that cannot be */
::method castFault private
  expose d text lex T fixer v
  parse value d["msg"] with "type '" from "' to '" to "'"
  from = self~short(from); to = self~short(to)
  i = lex~indexAt(d["s"])
  if i > T~items then return
  if T[i]~v \== "(" then return
  m = lex~match(i)
  if m = 0 | m >= T~items then return
  s = T[m + 1]~s
  x = text~substr(s, d["e"] - s)
  bare = x
  l = .CsLex~new(x)
  if l~tokens[1]~v == "(" then if l~match(1) = l~tokens~items then bare = x~substr(2, x~length - 2)~strip
  info = fixer~expression(v, s, d["e"])
  do c over self~conversions(bare, from, info["kind"], to, .true)
    self~add(c[3], c[4], c[2], self~swap(d["s"], d["e"], c[1]))
  end

::method suffix private
  expose d
  parse value d["msg"] with "type '" to "'"
  x = self~span
  n = self~literal(x, to)
  if n \== "" then self~add("LITERAL_SUFFIX", x "is a double: written as" self~article(to) "literal," n, "", self~swap(d["s"], d["e"], n), "only")

::method tooBig private
  expose d text lex T
  parse value d["msg"] with "Constant value '" n "' cannot be converted to a '" to "'"
  i = lex~indexAt(d["s"])
  if i > 3 then if T[i - 1]~v == "=" & T[i - 3]~v == to & n~datatype("W") then do
    numeric digits 30
    w = "long"
    if abs(n) <= 2147483647 then w = "int"
    self~add("WIDENED", n "does not fit" self~article(to) || ": the variable declared" w, "A", self~swap(T[i - 3]~s, T[i - 3]~e, w))
  end

::method argument private
  expose d v fixer lex T text
  parse value d["msg"] with "Argument" . "cannot convert from '" from "' to '" to "'"
  from = self~short(from); to = self~short(to)
  x = self~span
  info = fixer~expression(v, d["s"], d["e"])
  /* TryParse(s, n): the compiler blames the string, but it is the out that is missing */
  i = lex~indexAt(d["s"])
  if i > 3 then if T[i - 1]~v == "(" & T[i - 2]~v~left(3) == "Try" then do
    m = lex~match(i - 1)
    if m > i + 2 then if T[m - 2]~v == "," & T[m - 1]~k == "id" then self~add("OUT_ADDED", T[i - 2]~v "gives its answer through out:" "out" T[m - 1]~v, "", self~swap(T[m - 1]~s, T[m - 1]~s, "out "), "loose first")
  end
  /* Parse(5): the number is already one */
  i = lex~indexAt(d["s"])
  if i > 4 then if T[i - 1]~v == "(" & T[i - 2]~v == "Parse" & T[i - 3]~v == "." then do
    m = lex~match(i - 1)
    if m > 0 & info["kind"] \== "string" then self~add("ARGUMENT_FIXED", from "needs no parsing", "", self~swap(T[i - 4]~s, T[m]~e, self~operand(x)), "only")
  end
  /* the overload named may not be the one meant: try what the kind allows */
  wants = .array~of(to)
  if info["kind"] == "string" then do w over .array~of("int", "double"); if \wants~hasItem(w) then wants~append(w); end
  if wordpos(info["kind"], "whole real bool other") > 0 then if \wants~hasItem("string") then wants~append("string")
  do w over wants
    do c over self~conversions(x, from, info["kind"], w, .false)
      self~add("ARGUMENT_FIXED", c[4], c[2], self~swap(d["s"], d["e"], c[1]))
    end
  end

::method argumentCount private
  nop

/* ---- operators ---- */
::method unary private
  expose d fixer v
  x = self~span
  if x~left(1) \== "!" then return
  y = x~substr(2)~strip
  info = fixer~expression(v, d["e"] - y~length, d["e"])
  if y~left(1) == "(" then if self~whole(y) then y = y~substr(2, y~length - 2)~strip
  n = self~truth(y, info["kind"], .true)
  if n \== "" then self~add("CONDITION", "C#'s ! takes a bool only: written as" n, "A", self~swap(d["s"], d["e"], n))

::method binary private
  expose d text lex T fixer v
  parse value d["msg"] with "Operator '" op "' " . "operands of type '" a "' and '" b "'"
  a = self~short(a); b = self~short(b)
  if a == "" then return
  /* the operator at the top of the span: the last one of that text outside brackets */
  i = lex~indexAt(d["s"]); j = lex~indexAt(d["e"]) - 1
  k = 0; n = i
  do while n <= j
    if wordpos(T[n]~v, "( [ {") > 0 | T[n]~k == "is" then n = max(n, lex~match(n))
    else if T[n]~v == op then k = n
    n = n + 1
  end
  if k <= i | k >= j then return
  left = text~substr(d["s"], T[k - 1]~e - d["s"]); right = text~substr(T[k + 1]~s, d["e"] - T[k + 1]~s)
  ls = d["s"]; le = T[k - 1]~e; rs = T[k + 1]~s; re = d["e"]
  ak = fixer~expression(v, ls, le)["kind"]; bk = fixer~expression(v, rs, re)["kind"]
  relation = wordpos(op, "< > <= >=") > 0
  if a == "method group" | b == "method group" then do
    if a == "method group" then do; s = ls; e = le; end
    else do; s = rs; e = re; end
    x = text~substr(s, e - s)
    if x~right(6) == ".Count" then self~add("NAME_FIXED", "an array's size is Length", "", self~swap(e - 5, e, "Length"), "only")
    self~add("MISSING_CALL", x "is a method: called with ()", "", self~swap(e, e, "()"))
    return
  end
  if relation & a == "string" & b == "string" then self~add("STRING_COMPARED", "strings have no" op "in C#: compared by character code, as Python and Java do", "", self~swap(d["s"], d["e"], "string.CompareOrdinal(" || left || "," right || ")" op "0"))
  if op == "*" & (a == "string" & b == "int" | a == "int" & b == "string") then do
    s1 = left; n1 = right
    if b == "string" then do; s1 = right; n1 = left; end
    self~add("STRING_REPEATED", "strings have no * in C#: repeated with Enumerable.Repeat", "", self~swap(d["s"], d["e"], "string.Concat(Enumerable.Repeat(" || s1 || "," n1 || "))"))
  end
  if relation & a == "bool" & wordpos(bk, "whole real") > 0 then do
    m = lex~operandStart(k - 1)
    if m > 1 then if T[m]~s > d["s"] then if wordpos(T[m - 1]~v, "< > <= >=") > 0 then do
      mid = text~substr(T[m]~s, T[k - 1]~e - T[m]~s)
      self~add("CHAINED_COMPARE", "C# does not chain comparisons:" mid "compared twice, joined with &&", "", self~swap(T[k]~s, T[k]~s, "&&" mid || " "))
    end
  end
  if op == "&&" | op == "||" then do
    if a \== "bool" then do; x = left; kd = ak; s = ls; e = le; end
    else do; x = right; kd = bk; s = rs; e = re; end
    n = self~truth(x, kd, .false)
    if n \== "" then self~add("CONDITION", "C#'s" op "takes bools only: written as" n, "A", self~swap(s, e, n))
  end
  if wordpos(op, "== !=") > 0 & (a == "char" & b == "string" | a == "string" & b == "char") then do
    if a == "char" then do; x = right; s = rs; e = re; end
    else do; x = left; s = ls; e = le; end
    do c over self~conversions(x, "string", "string", "char", .false); self~add(c[3], c[4], c[2], self~swap(s, e, c[1])); end
  end
  if (a == "decimal" & wordpos(b, "double float") > 0) | (b == "decimal" & wordpos(a, "double float") > 0) then do
    if a == "decimal" then do; x = right; s = rs; e = re; f = b; end
    else do; x = left; s = ls; e = le; f = a; end
    do c over self~conversions(x, f, "real", "decimal", .false); self~add(c[3], c[4], c[2], self~swap(s, e, c[1])); end
  end
  if a == "string" & wordpos(bk, "whole real") > 0 | b == "string" & wordpos(ak, "whole real") > 0 then do
    if a == "string" then do; x = left; s = ls; e = le; o = b; end
    else do; x = right; s = rs; e = re; o = a; end
    l = .CsLex~new(x)
    if l~tokens~items = 1 & l~tokens[1]~k == "str" & x~strip(, '"')~datatype("N") then self~add("QUOTES", "the number" x "written without quotes", "", self~swap(s, e, x~strip(, '"')))
    else do c over self~conversions(x, "string", "string", o, .false); self~add(c[3], c[4], c[2], self~swap(s, e, c[1])); end
  end

/* Inconsistent accessibility: base class 'B' is less accessible than class 'A' */
::method access private
  expose d T
  parse value d["msg"] with "accessibility:" . "'" n "'"
  p = n~pos("<"); if p > 0 then n = n~left(p - 1)
  n = n~substr(n~lastPos(".") + 1)
  do j = 2 to T~items
    if T[j]~v \== n | wordpos(T[j - 1]~v, "class struct record interface enum") = 0 then iterate
    k = j - 1
    do while k > 1
      if T[k - 1]~k \== "id" then leave
      k = k - 1
    end
    if wordpos(T[k]~v, "internal private protected") > 0 then self~add("ACCESS_WIDENED", n "is used by something public: made public too", "A", self~swap(T[k]~s, T[k]~e, "public"))
    else self~add("ACCESS_WIDENED", n "is used by something public: made public too", "A", self~swap(T[k]~s, T[k]~s, "public "))
    return
  end

/* System.Collections.Generic.List<string>  ->  List<string> */
::method short private
  use strict arg t
  o = ""; w = ""
  do i = 1 to t~length
    c = t~subchar(i)
    if c == "." then do; w = ""; iterate; end
    if c~datatype("A") | c == "_" then do; w = w || c; iterate; end
    o = o || w || c; w = ""
  end
  return o || w

/* d.Contains(k) on a Dictionary finds LINQ's, which wants a pair */
::method wrongReceiver private
  expose d text T lex
  parse value d["msg"] with "'" own "'" . "definition for '" n "'"
  if n == "Contains" & own~pos("Dictionary<") > 0 then do i = lex~indexAt(d["s"]) to T~items - 1
    if T[i]~v == ";" then return
    if T[i]~v == "Contains" & T[i + 1]~v == "(" then do
      self~add("NAME_FIXED", "a Dictionary is asked for a key with ContainsKey", "", self~swap(T[i]~s, T[i]~e, "ContainsKey"), "only")
      return
    end
  end

/* x = y  <newline> (a, b) = ..  : read as a call of y when the ; is missing */
::method newLine private
  expose d lex T text
  do i = lex~indexAt(d["s"]) to min(T~items, lex~indexAt(d["e"]))
    if i < 2 then iterate
    if T[i]~v == "(" & text~substr(T[i - 1]~e, T[i]~s - T[i - 1]~e)~pos("0a"x) > 0 then do
      self~add("SEMICOLON", "; added", "", self~swap(T[i - 1]~e, T[i - 1]~e, ";"), "loose only")
      return
    end
  end

/* a is B or c : "or" joins patterns, and c is not one */
::method notPattern private
  expose d lex T
  k = min(lex~indexAt(d["s"]), T~items)
  do j = k to 2 by -1
    if wordpos(T[j]~v, "; { } =>") > 0 then return
    if T[j]~v == "or" then w = "||"
    else if T[j]~v == "and" then w = "&&"
    else iterate
    self~add("WORD_OPERATOR", T[j]~v "joins patterns only; between two conditions it is" w, "", self~swap(T[j]~s, T[j]~e, w), "loose")
  end

/* the interface asks for CompareTo, the class has compareTo */
::method interfaceMember private
  expose d T
  if d["code"] == "CS0539" then do
    n = self~span
    n = n~substr(n~lastPos(".") + 1)
    m = n~left(1)~upper || n~substr(2)
    if m \== n then self~add("CASE_FIXED", n "is spelled" m, "", self~swap(d["e"] - n~length, d["e"], m), "only")
    return
  end
  parse value d["msg"] with "interface member '" m "'"
  p = m~pos("("); if p > 0 then m = m~left(p - 1)
  m = m~substr(m~lastPos(".") + 1)
  do j = 1 to T~items
    if T[j]~v \== m & T[j]~k == "id" & .CsNames~folded(T[j]~v) == .CsNames~folded(m) then self~add("CASE_FIXED", T[j]~v "is" m "in the interface", "", self~swap(T[j]~s, T[j]~e, m), "loose")
  end

/* TryParse(s, n)  ->  TryParse(s, out n) */
::method byReference private
  expose d
  x = self~span
  parse value d["msg"] with "with the '" w "'"
  if d["code"] == "CS1620" then self~add("OUT_ADDED", w "is said at the call too:" w x, "", self~swap(d["s"], d["s"], w || " "), "loose")
  else if x~word(1) == w then self~add("OUT_REMOVED", "this argument is not" self~article(w), "", self~swap(d["s"], d["s"] + w~length + 1, ""), "loose")

/* int x = null;  if (x is null) with an int */
::method neverNull private
  expose d lex T
  parse value d["msg"] with "null to '" ty "'"
  ty = self~short(ty)
  i = lex~indexAt(d["s"])
  if i < 3 then return
  if ty == "bool" then self~notPattern
  if self~listed then return
  if T[i - 1]~v == "is" then do
    self~add("NULL_TEST", self~article(ty) "is never null, so this is always false: is it meant to be" ty || "?", "A", self~swap(T[i - 1]~s, T[i - 1]~e, "=="), "only")
    return
  end
  if i > 3 then if T[i - 1]~v == "=" & T[i - 3]~v == ty then self~add("NULLABLE", self~article(ty) "cannot be null, a" ty || "? can", "A", self~swap(T[i - 3]~e, T[i - 3]~e, "?"), "loose")

/* where a local or field is declared: index of its type word, or 0 */
::method declaredAt private
  expose T
  use strict arg n, before
  do k = before to 2 by -1
    if T[k]~v == n & T[k - 1]~k == "id" & k < T~items then if T[k + 1]~v == "=" & wordpos(T[k - 1]~v, "var int long float double") > 0 then return k - 1
  end
  return 0

/* a ** b parses as a * (*b) */
::method power private
  expose d text lex T
  i = 0
  do j = lex~indexAt(d["s"]) to max(2, lex~indexAt(d["s"]) - 2) by -1
    if j < T~items then if T[j]~v == "**" then do; i = j; leave; end
  end
  if i = 0 then return
  l = lex~operandStart(i - 1); r = lex~operandEnd(i + 1)
  if l = 0 | r = 0 then return
  self~add("POWER", "C# has no **: Math.Pow, which gives a double", "", self~swap(T[l]~s, T[r]~e, "Math.Pow(" || text~substr(T[l]~s, T[i - 1]~e - T[l]~s) || "," text~substr(T[i + 1]~s, T[r]~e - T[i + 1]~s) || ")"))

/* new ArrayList<>() : Java leaves the type out, C# leaves out the name too */
::method diamond private
  expose d T lex
  i = lex~indexAt(d["s"])
  do j = i to max(1, i - 6) by -1
    if T[j]~v \== "new" then iterate
    do k = j + 1 to min(T~items - 1, j + 8)
      if T[k]~v == "<" & T[k + 1]~v == ">" then do
        self~add("DIAMOND", "C# writes Java's new Name<>() as new()", "", self~swap(T[j]~e, T[k + 1]~e, ""), "loose only")
        return
      end
    end
    leave
  end

/* ---- names ---- */
/* the brackets after a position: (args text, end, parts, index of "("), or .nil */
::method callArgs private
  expose text lex T
  use strict arg pos
  i = lex~indexAt(pos)
  if i > T~items then return .nil
  if T[i]~v \== "(" then return .nil
  m = lex~match(i)
  if m = 0 then return .nil
  parts = .array~new; st = T[i]~e; k = i + 1
  do while k < m
    if wordpos(T[k]~v, "( [ {") > 0 | T[k]~k == "is" then do; z = lex~match(k); if z = 0 | z > m then return .nil; k = z; end
    else if T[k]~v == "," then do; parts~append(text~substr(st, T[k]~s - st)~strip); st = T[k]~e; end
    k = k + 1
  end
  last = text~substr(st, T[m]~s - st)~strip
  if last \== "" then parts~append(last)
  return .array~of(text~substr(T[i]~e, T[m]~s - T[i]~e)~strip, T[m]~e, parts, i)

/* a template's text; "" when it asks for arguments that are not there */
::method fill private
  use strict arg template, r, m, call
  a = ""; parts = .array~new
  if call \== .nil then do; a = call[1]; parts = call[3]; end
  if m == "collect" & a \== "" then do
    if a~lower~pos("tolist") > 0 then a = ""
    else if a~lower~pos("toset") > 0 then return r || ".ToHashSet()"
    else return ""
    parts = .array~new
  end
  /* arguments the template has no place for are not dropped */
  if parts~items > 0 & template~pos("{a}") = 0 & template~pos("{1}") = 0 & template~pos("{j}") = 0 & template~pos("{f}") = 0 then return ""
  /* JavaScript's reduce(f, start) is Aggregate(start, f) */
  if m == "reduce" & parts~items = 2 then if parts[1]~pos("=>") > 0 & parts[2]~pos("=>") = 0 then a = parts[2] || "," parts[1]
  s = template~changeStr("{r}", r)
  if s~pos("{a}") > 0 & s~pos("({a})") = 0 & s~pos("{ {a} }") = 0 then a = self~operand(a)
  s = s~changeStr("{m}", m)~changeStr("{M}", m~left(1)~upper || m~substr(2)~lower)
  do i = 1 to 3
    if s~pos("{" || i || "}") > 0 then do
      if i > parts~items then return ""
      s = s~changeStr("{" || i || "}", parts[i])
    end
  end
  s = s~changeStr("{a}", a)
  if s~pos("{j}") > 0 then do
    j = a
    if parts~items > 1 then do
      j = '$"'
      do p over parts
        if j \== '$"' then j = j || " "
        l = .CsLex~new(p)
        if l~tokens~items = 1 & l~tokens[1]~k == "str" & p~left(1) == '"' then j = j || p~substr(2, p~length - 2)~changeStr("{", "{{")~changeStr("}", "}}")
        else j = j || "{" || p || "}"
      end
      j = j || '"'
    end
    s = s~changeStr("{j}", j)
  end
  if s~pos("{f}") > 0 then s = s~changeStr("{f}", self~formatArgs(parts))
  return s

/* !x.isEmpty()  ->  !(x.Count == 0) : brackets where the place needs them */
::method guard private
  expose T lex
  use strict arg new, s, e
  if new == "" then return new
  l = .CsLex~new(new)
  if l~operandEnd(1) = l~tokens~items then return new
  a = lex~indexAt(s) - 1; b = lex~indexAt(e); tight = .false
  if a > 0 then tight = wordpos(T[a]~v, "! - + * / % == != < > <= >= . is as await in") > 0
  if b <= T~items then if wordpos(T[b]~v, "- + * / % == != < > <= >= . [ is as ?.") > 0 then tight = .true
  if tight then return "(" || new || ")"
  return new

/* "%s is %.2f", a, b  ->  "{0} is {1:F2}", a, b */
::method formatArgs private
  use strict arg parts
  if parts~items = 0 then return ""
  f = parts[1]
  if f~left(1) \== '"' | f~pos("%") = 0 then return parts~makeString("L", ", ")
  if parts~items = 1 & f~pos("%n") = 0 then return f
  o = ""; n = 0; i = 1
  f = f~changeStr("{", "{{")~changeStr("}", "}}")
  do while i <= f~length
    c = f~subchar(i)
    if c \== "%" then do; o = o || c; i = i + 1; iterate; end
    j = f~verify("-+0123456789.,", "N", i + 1)
    if j = 0 then return parts~makeString("L", ", ")
    k = f~subchar(j); spec = f~substr(i + 1, j - i - 1)
    select
      when k == "%" then o = o || "%"
      when k == "n" then o = o || "\n"
      when pos(k, "sdifxXb") > 0 then do
        q = ""
        p = spec~pos(".")
        if k == "f" then do; if p > 0 then q = ":F" || spec~substr(p + 1); else q = ":F6"; end
        if k == "x" | k == "X" then q = ":" || k
        o = o || "{" || n || q || "}"; n = n + 1
      end
      otherwise return parts~makeString("L", ", ")
    end
    i = j + 1
  end
  r = parts~copy; r[1] = o
  return r~makeString("L", ", ")

::method member private
  expose d text lex T v fixer
  parse value d["msg"] with "definition for '" n "'"
  if n == "" then return
  s = d["s"]
  if self~span \== n then return
  m = fixer~members(v, s)
  call1 = self~callArgs(d["e"])
  r = text~substr(m["s"], m["e"] - m["s"])
  called = call1 \== .nil
  mine = .CsNames~folded(n)
  kind = m["kind"]~upper
  if kind == "" | wordpos(kind, "STRING LIST COLLECTION SEQUENCE MAP ARRAY BUILDER") = 0 then table = "OTHER"
  else table = kind
  /* Java's and JavaScript's substring names the end, C#'s Substring the length */
  if n == "substring" & kind == "STRING" & called then if call1[3]~items = 2 then do
    a = call1[3][1]; b = call1[3][2]
    if a~datatype("W") & b~datatype("W") then len = b - a
    else if a == "0" then len = b
    else len = self~operand(b) "-" self~operand(a)
    self~add("SUBSTRING_LENGTH", "written as Java's substring(start, end); C#'s Substring takes start and length:" len, "A", self~swap(s, call1[2], "Substring(" || a || "," len || ")"), "only")
    return
  end
  /* "{} is {}".format(a, b) */
  if n == "format" & kind == "STRING" & called & r~left(1) == '"' & r~pos("{") > 0 then do
    f = r; k = 0
    do while f~pos("{}") > 0
      p = f~pos("{}"); f = f~left(p) || k || f~substr(p + 1); k = k + 1
    end
    self~add("FORMAT_STRING", "Python's s.format(..) is string.Format(s, ..), with the places numbered", "", self~swap(m["s"], call1[2], "string.Format(" || f || "," call1[1] || ")"), "only")
    return
  end
  /* Java's remove(index) and add(index, x) */
  if table == "LIST" & called then do
    if n == "remove" & call1[3]~items = 1 then if fixer~expression(v, T[call1[4] + 1]~s, T[lex~match(call1[4]) - 1]~e)["kind"] == "whole" then
      self~add("NAME_FIXED", "remove with a number read as Java's remove(index): RemoveAt", "A", self~swap(s, d["e"], "RemoveAt"), "only")
    if n == "add" & call1[3]~items = 2 then self~add("NAME_FIXED", "add(index, item) is Insert in C#", "", self~swap(s, d["e"], "Insert"), "only")
  end
  if n == "round" & self~typeText(m["type"]) == "Math" & called then if call1[3]~items = 1 then do
    self~add("NAME_FIXED", "Java's and JavaScript's round takes a half up, C#'s Round takes it to the even number: told to take it away from zero", "A", self~swap(s, call1[2], "Round(" || call1[1] || ", MidpointRounding.AwayFromZero)"), "only loose")
    return
  end
  if (n == "reverse" | n == "reversed") & kind == "STRING" & called then do
    self~add("NAME_FIXED", "a string has no" n || ": its characters reversed and made a string", "", self~swap(m["s"], call1[2], "new string(" || r || ".Reverse().ToArray())"), "only")
    return
  end
  /* list.append(x): LINQ has an Append too, and it leaves the list as it was */
  if wordpos(table, "LIST COLLECTION") > 0 & called & n == "append" then do
    self~add("NAME_FIXED", "append is Add in C#; Append exists too, but gives a new sequence and leaves this one as it was", "", self~swap(s, d["e"], "Add"), "only")
    return
  end
  /* the type's own member, in another case or with underscores */
  done = .set~new
  do x over m["members"]
    if .CsNames~folded(x["name"]) \== mine | x["name"] == n | done~hasIndex(x["name"] || x["kind"]) then iterate
    done~put(x["name"] || x["kind"])
    nm = x["name"]
    select
      when x["kind"] == "METHOD" & called then do
        if nm == "Format" then do
          self~add("FORMAT_STRING", n "is spelled Format, and its placeholders are {0}, not %s", "", self~swap(s, call1[2], "Format(" || self~formatArgs(call1[3]) || ")"), "only")
          return
        end
        self~add("CASE_FIXED", n || "() is spelled" nm || "()", "", self~swap(s, d["e"], nm), "first")
      end
      when x["kind"] == "METHOD" then do
        self~add("MISSING_CALL", nm "is a method: called with ()", "", self~swap(s, d["e"], nm || "()"))
        self~add("CASE_FIXED", n "is spelled" nm, "", self~swap(s, d["e"], nm), "first")
      end
      when called, call1[1] == "" then self~add("NOT_A_METHOD", nm "is a property in C#, without ()", "", self~swap(s, call1[2], nm), "first")
      when wordpos(x["kind"], "PROPERTY FIELD NAMEDTYPE EVENT") > 0 then self~add("CASE_FIXED", n "is spelled" nm, "", self~swap(s, d["e"], nm), "first")
      otherwise nop
    end
  end
  /* what another language calls it */
  t1 = .CsNames~lookup("STATIC", r || "." || n)
  if t1 == "" & \m["static"] then t1 = .CsNames~lookup(table, n)
  if t1 == "" & table \== "OTHER" & \m["static"] then t1 = .CsNames~lookup("OTHER", n)
  /* a collection of its own kind says its size by Count or Length */
  if t1 \== "" & wordpos(mine, "SIZE LENGTH LEN COUNT") > 0 then do p1 over .array~of("Count", "Length")
    do x over m["members"]
      if x["name"] == p1 & x["kind"] == "PROPERTY" then do; t1 = "{r}." || p1; leave p1; end
    end
  end
  if t1 == "" & self~listed then return
  if t1 \== "" then do
    f = ""
    if t1~left(1) == "?" then do; f = "A"; t1 = t1~substr(2); end
    if t1~countStr("{r}") > 1 & \self~simple(r) then return
    e = d["e"]; if called then e = call1[2]
    do piece over t1~changeStr("{|}", "00"x)~makeArray("00"x)
      new = self~guard(self~fill(piece, r, n, call1), m["s"], e)
      extra = ""
      if table == "MAP" & n == "get" & new~right(1) == "]" then extra = ", which throws where the key is missing (get gives null or None there)"
      if new \== "" then self~add("NAME_FIXED", self~article(self~typeText(m["type"])) "has no" n || ":" new || extra, f, self~swap(m["s"], e, new), "first loose")
    end
    return
  end
  if m["kind"] == "namespace" then return
  names = .set~new
  do x over m["members"]; names~put(x["name"]); end
  do nm over .CsNames~nearest(n, names)
    if n~length >= 4 & .CsNames~distance(nm~upper, n~upper) <= max(1, n~length % 4) then self~add("MISSPELLED", n "read as" nm, "A", self~swap(s, d["e"], nm))
  end

::method listed private
  expose out
  return out~items > 0

::method typeText private
  use strict arg t
  if t == "" then return "type"
  return t

::method simple private
  use strict arg r
  return r~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789.") = 0

::method notAMethod private
  expose d T fixer
  c = self~callArgs(d["e"])
  if c == .nil then return
  n = self~span
  do j = 1 to T~items - 1
    if T[j + 1]~v == n & wordpos(T[j]~v, "class struct record") > 0 then do
      self~add("NEW_ADDED", n "is a type: an object of it is made with new", "", self~swap(d["s"], d["s"], "new "), "only")
      return
    end
  end
  if d["msg"]~pos("'" || n || "'") > 0 & d["msg"]~pos(".") = 0 | fixer~lang~types(n)~items > 0 then self~add("NEW_ADDED", n "is a type: an object of it is made with new", "", self~swap(d["s"], d["s"], "new "))
  if c[1] == "" then self~add("NOT_A_METHOD", n "is a property in C#, without ()", "", self~swap(d["e"], c[2], ""), "only")
  else self~add("SUBSCRIPT", n || "(..) read as" n || "[..]", "A", self~swap(d["e"], c[2], "[" || c[1] || "]"))

/* a method named but not called */
::method methodGroup private
  expose d text lex T
  e = d["e"]
  i = lex~indexAt(e) - 1
  if i < 1 then return
  if T[i]~k \== "id" then return
  if .CsWords~keyword(T[i]~v~lower) then return
  s = T[i]~s
  if T[i]~v == "Count" & i > 2 then self~add("NAME_FIXED", "an array's size is Length", "", self~swap(s, e, "Length"))
  self~add("MISSING_CALL", T[i]~v "is a method: called with ()", "", self~swap(e, e, "()"))

::method name private
  expose d text lex T v fixer out
  parse value d["msg"] with "name '" n "'"
  s = d["s"]
  if self~span \== n then return
  i = lex~indexAt(s)
  after = ""; if i < T~items then after = T[i + 1]~v
  /* x -> x * 2 : C# reads -> as a pointer's member */
  if after == "->" then do
    self~add("LAMBDA", "a lambda's -> is => in C#", "", self~swap(T[i + 1]~s, T[i + 1]~e, "=>"), "loose only")
    return
  end
  a = .CsNames~lookup("VALUE", n)
  if a \== "" then do
    self~add("NAME_FIXED", n "is not C#:" a, "", self~swap(s, d["e"], a), "loose only")
    return
  end
  if .CsWords~keyword(n~lower) & n \== n~lower then do
    self~add("KEYWORD_CASE", "C#'s keyword is" n~lower || ", not" n, "", self~swap(s, d["e"], n~lower), "loose only")
    return
  end
  call1 = self~callArgs(d["e"])
  if call1 \== .nil & self~usedAsType(n) then do
    self~add("NEW_ADDED", n "is a type: an object of it is made with new", "", self~swap(s, s, "new "), "only")
    return
  end
  /* Integer.parseInt(..), Arrays.asList(..), Integer.MAX_VALUE */
  if after == "." & i + 2 <= T~items then do
    t1 = .CsNames~lookup("STATIC", n || "." || T[i + 2]~v)
    if t1 \== "" then do
      c2 = self~callArgs(T[i + 2]~e)
      if c2 \== .nil then do
        new = self~fill(t1, n, T[i + 2]~v, c2)
        if new \== "" then self~add("NAME_FIXED", n || "." || T[i + 2]~v "is not C#'s:" new, "", self~swap(s, c2[2], new), "loose first")
      end
    end
    ta = .CsNames~typeAlias(n)
    if ta \== "" then self~add("NAME_FIXED", n "is" ta "in C#", "", self~swap(s, d["e"], ta), "loose")
  end
  /* the source's own names, in another case */
  names = .set~new
  do t1 over T
    if t1~k == "id" & t1~v \== n then if \.CsWords~keyword(t1~v) then names~put(t1~v)
  end
  ofType = self~usedAsType(n)
  if \ofType then do nm over names
    if .CsNames~folded(nm) \== .CsNames~folded(n) then iterate
    f = ""
    if n~left(1) == "_" & v["context"]~items > 0 then iterate      /* a field of the half not shown */
    if n~left(1)~datatype("U") & nm~left(1)~datatype("L") then do
      if v["context"]~items > 0 then iterate
      if after == "." then f = "A"
    end
    self~add("CASE_FIXED", n "is spelled" nm, f, self~swap(s, d["e"], nm), "strict first")
  end
  if self~listed & after \== "." then return
  if after == "." then do
    do c over self~ranked(fixer~lang~types(n))
      ns = c~left(c~lastPos(".") - 1)
      if \self~common(ns) & v["context"]~items > 0 then iterate
      self~add("USING_ADDED", "using" ns, "", .array~of(self~usingSplice(ns)), "loose")
    end
    seen = .set~new
    do c over self~ranked(fixer~lang~typesCaseless(n))
      nm = c~substr(c~lastPos(".") + 1)
      if nm == n | seen~hasIndex(nm) then iterate
      seen~put(nm)
      self~add("CASE_FIXED", n "is spelled" nm, "", self~swap(s, d["e"], nm), "loose")
    end
  end
  if call1 \== .nil then do
    t1 = .CsNames~lookup("FREE", n)
    if t1 \== "" then do
      if call1[1]~pos("sep:") > 0 | call1[1]~pos("end:") > 0 then return
      if n == "input" & call1[1] \== "" then do
        self~add("NAME_FIXED", "input() is Console.ReadLine(), which shows no prompt:" call1[1] "is left out, to be written first with Console.Write", "A", self~swap(s, call1[2], "Console.ReadLine()"), "only")
        return
      end
      do piece over t1~changeStr("{|}", "00"x)~makeArray("00"x)
        if wordpos(n, "max min") > 0 & piece~left(5) == "Math." & call1[3]~items < 2 then iterate
        new = self~guard(self~fill(piece, "", n, call1), s, call1[2])
        if new \== "" then self~add("NAME_FIXED", "C# has no" n || "():" new, "", self~swap(s, call1[2], new), "first")
      end
      return
    end
  end
  if after == "=" then do
    startOk = i = 1
    if i > 1 then startOk = wordpos(T[i - 1]~v, "; { } )") > 0
    if startOk then if T[min(i + 2, T~items)]~v \== "null" then self~add("DECLARED", n "was never declared: declared where it is first set (check the type: a whole number makes it an int)", "A", self~swap(s, s, "var "), "loose")
  end
  if n~length >= 4 then do nm over names
    if "I" || nm == n | "I" || n == nm then iterate           /* an interface and its class */
    if v["context"]~items > 0 & (nm~left(1) \== n~left(1) | nm || "s" == n | n || "s" == nm) then iterate
    if nm~length >= 4 & .CsNames~distance(nm~upper, n~upper) = 1 then self~add("MISSPELLED", n "read as" nm, "A", self~swap(s, d["e"], nm))
  end

::method usedAsType private
  expose T
  use strict arg n
  do j = 1 to T~items - 1
    if T[j]~v \== n then iterate
    if T[j + 1]~k == "id" & wordpos(T[j + 1]~v, "is as in") = 0 then return .true
    if j > 1 then if wordpos(T[j - 1]~v, "new throws is as < typeof") > 0 then return .true
  end
  return .false

::method ranked private
  use strict arg list
  out = .array~new
  do p over .array~of("System", "System.Collections.Generic", "System.Linq", "System.IO", "System.Text", "System.Threading.Tasks", "System.Threading", "System.Globalization", "System.Text.RegularExpressions", "System.Diagnostics", "System.Net.Http", "System.Text.Json")
    do c over list
      if c~left(c~lastPos(".") - 1) == p then out~append(c)
    end
  end
  do c over list
    if \out~hasItem(c) then out~append(c)
  end
  return out

::method imported private
  expose text
  use strict arg ns
  if wordpos(ns, "System System.IO System.Linq System.Collections.Generic System.Net.Http System.Threading System.Threading.Tasks") > 0 then return .true
  return text~pos("using" ns || ";") > 0

::method common private
  use strict arg ns
  return wordpos(ns, "System System.IO System.Linq System.Text System.Net System.Net.Http System.Numerics System.Globalization System.Diagnostics System.Reflection System.Threading System.Threading.Tasks System.Collections System.Collections.Generic System.Collections.Concurrent System.Collections.Immutable System.Collections.Frozen System.Collections.ObjectModel System.ComponentModel System.ComponentModel.DataAnnotations System.Text.Json System.Text.Json.Serialization System.Text.RegularExpressions System.Runtime.CompilerServices System.Runtime.InteropServices System.Security.Cryptography System.Diagnostics.CodeAnalysis") > 0

::method usingSplice private
  expose T lex fixer
  use strict arg ns
  h = fixer~class~headEnd(lex)
  if h > 0 then return .array~of(h + 1, 0, "0a"x || "using" ns || ";")
  return .array~of(1, 0, "using" ns || ";" || "0a0a"x)

::method typeName private
  expose d text lex T fixer v
  parse value d["msg"] with "'" n "'"
  p = n~pos("<"); if p > 0 then n = n~left(p - 1)
  s = d["s"]; e = s + n~length
  if n~right(9) == "Attribute" & text~substr(s, n~length) \== n then do        /* [Obsolete] is ObsoleteAttribute */
    n = n~left(n~length - 9); e = s + n~length
    if text~substr(s, n~length) \== n then return
    do c over self~ranked(fixer~lang~types(n || "Attribute"))
      ns = c~left(c~lastPos(".") - 1)
      if \self~common(ns) & v["context"]~items > 0 then iterate
      self~add("USING_ADDED", "using" ns, "", .array~of(self~usingSplice(ns)), "loose")
    end
    if self~listed then return
    do c over self~ranked(fixer~lang~typesCaseless(n || "Attribute"))
      nm = c~substr(c~lastPos(".") + 1); nm = nm~left(nm~length - 9)
      self~add("CASE_FIXED", n "is spelled" nm, "", self~swap(s, e, nm), "loose only")
      return
    end
    return
  end
  if text~substr(s, n~length) \== n then do
    s = text~pos(n, s)
    if s = 0 | s >= d["e"] then return
    e = s + n~length
  end
  if fixer~inUsing(lex, s) then do
    /* using system;  using java.util; */
    i = lex~indexAt(s); j = i
    do while j < T~items
      if T[j]~v == ";" then leave
      j = j + 1
    end
    whole = text~substr(s, T[j]~s - s)~space(0)
    if whole~lower~left(5) == "java." | whole~lower~left(6) == "javax." then do
      b = i - 1
      cut = T[j]~e - T[b]~s
      if text~substr(T[j]~e, 1) == "0a"x then cut = cut + 1
      self~add("WRONG_NAMESPACE", "using" whole || ": a Java package, removed", "", .array~of(.array~of(T[b]~s, cut, "")), "loose only")
      return
    end
    near = self~space(whole)
    if near \== "" then self~add("WRONG_NAMESPACE", whole "is" near, "", self~swap(s, T[j]~s, near), "loose only")
    return
  end
  i = lex~indexAt(e)
  if i < T~items then if T[i]~v == "<" & T[i + 1]~v == ">" then do; self~diamond; if self~listed then return; end
  if wordpos(n, "let val") > 0 then do
    self~add("DECLARATION_WORD", n "is var in C#", "", self~swap(s, e, "var"), "loose only")
    return
  end
  a = .CsNames~typeAlias(n)
  if .CsWords~keyword(n~lower) & a == "" & fixer~lang~types(n)~items = 0 then do
    self~add("KEYWORD_CASE", "C#'s keyword is" n~lower || ", not" n, "", self~swap(s, e, n~lower), "loose only")
    return
  end
  if a \== "" then self~add("NAME_FIXED", n "is" a "in C#", "", self~swap(s, e, a), "loose first")
  do j = 1 to T~items - 1
    if wordpos(T[j]~v, "class interface enum record struct") = 0 then iterate
    t2 = T[j + 1]~v
    if t2 \== n & .CsNames~folded(t2) == .CsNames~folded(n) then do
      self~add("CASE_FIXED", n "is spelled" t2, "", self~swap(s, e, t2), "loose only")
      return
    end
  end
  if a \== "" then return
  exact = self~ranked(fixer~lang~types(n))
  do c over exact
    ns = c~left(c~lastPos(".") - 1)
    if \self~common(ns) & v["context"]~items > 0 then iterate
    self~add("USING_ADDED", "using" ns, "", .array~of(self~usingSplice(ns)), "loose")
  end
  if exact~items > 0 then return
  do c over self~ranked(fixer~lang~typesCaseless(n))
    nm = c~substr(c~lastPos(".") + 1); ns = c~left(c~lastPos(".") - 1)
    if v["context"]~items > 0 & \self~imported(ns) then iterate       /* more likely somebody else's */
    self~add("CASE_FIXED", n "is spelled" nm, "", self~swap(s, e, nm), "loose first")
    return
  end

/* a whole namespace name in another case, or a slip away from one */
::method space private
  expose fixer
  use strict arg whole
  p = whole~lastPos(".")
  if p = 0 then return fixer~nearSpace("", whole)~strip("L", ".")
  return fixer~nearSpace(whole~left(p - 1), whole~substr(p + 1))

::method spaceName private
  expose d text lex T fixer
  parse value d["msg"] with "name '" n "'" "namespace '" ns "'"
  suffix = 0
  if n~right(9) == "Attribute" & text~substr(d["e"] - n~length, n~length) \== n then suffix = 9
  i = lex~indexAt(d["s"])
  if i > T~items then return
  if fixer~inUsing(lex, d["s"]) then do
    b = i
    do while b > 1; if T[b - 1]~v == "using" | T[b - 1]~v == "=" | T[b - 1]~v == "static" then leave; b = b - 1; end
    j = i
    do while j < T~items; if T[j]~v == ";" then leave; j = j + 1; end
    whole = text~substr(T[b]~s, T[j]~s - T[b]~s)~space(0)
    near = self~space(whole)
    if near == "" then do
      /* System.List: a type taken for a namespace */
      last = whole~substr(whole~lastPos(".") + 1)
      c = self~ranked(fixer~lang~typesCaseless(last))
      if c~items > 0 then near = c[1]~left(c[1]~lastPos(".") - 1)
    end
    if near \== "" then self~add("WRONG_NAMESPACE", "using" whole "is using" near, "", self~swap(T[b]~s, T[j]~s, near), "loose only")
    return
  end
  /* System.currentTimeMillis() */
  t1 = .CsNames~lookup("STATIC", ns || "." || n)
  c2 = self~callArgs(d["e"])
  if t1 \== "" & c2 \== .nil then self~add("NAME_FIXED", ns || "." || n "is not C#'s:" self~fill(t1, ns, n, c2), "", self~swap(d["s"], c2[2], self~fill(t1, ns, n, c2)), "loose only")
  do c over self~ranked(fixer~lang~typesCaseless(n))
    if c~left(ns~length + 1) \== ns || "." | c~countStr(".") \= ns~countStr(".") + 1 then iterate
    nm = c~substr(c~lastPos(".") + 1); nm = nm~left(nm~length - suffix)
    if text~substr(d["e"] - nm~length, nm~length) == nm then iterate
    self~add("CASE_FIXED", n~left(n~length - suffix) "is spelled" nm, "", self~swap(d["e"] - nm~length, d["e"], nm), "loose only")
  end

/* x[i] on a sequence, a set or a queue */
::method subscript private
  expose d text lex T
  i = lex~indexAt(d["e"]) - 1
  if T[i]~v \== "]" then return
  o = lex~match(i)
  if o = 0 then return
  ix = text~substr(T[o]~e, T[i]~s - T[o]~e)~strip
  if d["msg"]~pos("expression of type '(") > 0 & ix~datatype("W") then do
    self~add("SUBSCRIPT", "a tuple's parts are Item1, Item2 ..", "", self~swap(T[o]~s, T[i]~e, ".Item" || (ix + 1)), "only")
    return
  end
  self~add("SUBSCRIPT", "this cannot be indexed with [ ]: ElementAt", "", self~swap(T[o]~s, T[i]~e, ".ElementAt(" || ix || ")"))

/* ---- structure ---- */
::method expected private
  expose d text lex T
  c = d["code"]; m = d["msg"]; p = d["pos"]
  i = lex~indexAt(p) - 1
  e = p
  if i > 0 then e = T[i]~e
  select
    when c == "CS8180" then self~add("SEMICOLON", "; added", "", self~swap(e, e, ";"), "loose")
    when c == "CS1002" then do
      /* x = y  <newline> [Attribute] : read as a subscript of y */
      if i > 0 then if T[i]~v == "]" then do
        o = lex~match(i)
        do while o > 1
          if T[o - 1]~v \== "]" then leave
          o = lex~match(o - 1)
        end
        if o > 1 then if text~substr(T[o - 1]~e, T[o]~s - T[o - 1]~e)~pos("0a"x) > 0 then self~add("SEMICOLON", "; added before the attribute", "", self~swap(T[o - 1]~e, T[o - 1]~e, ";"), "loose first only")
      end
      self~add("SEMICOLON", "; added", "", self~swap(e, e, ";"), "loose")
    end
    when c == "CS1514" then do
      k = i
      do while k > 1
        if T[k]~v == "namespace" then leave
        if T[k]~k \== "id" & T[k]~v \== "." then do; k = 0; leave; end
        k = k - 1
      end
      if k > 0 then if T[k]~v == "namespace" then do
        self~add("SEMICOLON", "; added: this namespace covers the whole file", "", self~swap(e, e, ";"), "loose only")
        return
      end
      self~add("BRACE_ADDED", "{ added", "A", self~swap(e, e, " {"), "loose")
    end
    when c == "CS1003" & m~pos("','") > 0 & i > 0 & i < T~items then do
      two = .false                                   /* .. int b = 2 : a declaration begins */
      if i + 2 <= T~items then two = T[i + 1]~k == "id" & T[i + 2]~k == "id" & wordpos(T[i + 1]~v, "and or is as in not") = 0
      if two | text~substr(T[i]~e, T[i + 1]~s - T[i]~e)~pos("0a"x) > 0 then self~add("SEMICOLON", "; added", "", self~swap(e, e, ";"), "loose")
    end
    when c == "CS1026" then self~add("BRACKET_ADDED", ") added", "A", self~swap(e, e, ")"), "loose")
    when c == "CS1003" & m~pos("']'") > 0 then self~add("BRACKET_ADDED", "] added", "A", self~swap(e, e, "]"), "loose")
    when c == "CS1513" then do
      need = 0
      do t1 over T
        if t1~v == "{" then need = need + 1
        if t1~v == "}" then need = need - 1
      end
      if need > 0 then do
        f = "A"; if p >= text~strip("T", " " || "090a0d"x)~length then f = "I"
        nl = "0a"x
        s = text~strip("T", " " || "090a0d"x)~length + 1
        tail = ""
        do k = need - 1 to 0 by -1; tail = tail || nl || "    "~copies(k) || "}"; end
        self~add("BRACE_ADDED", "the text ends inside a block:" need "} added", f, self~swap(s, text~length + 1, tail || nl), "loose only")
      end
    end
    otherwise nop
  end

/* int X { return x; } : a property's body belongs to its get */
::method accessor private
  expose d text T lex
  j = min(lex~indexAt(d["pos"]), T~items)
  do while j > 1
    if T[j]~v == "{" then leave
    j = j - 1
  end
  m = lex~match(j)
  if m <= j + 1 then return
  self~add("ACCESSOR_ADDED", "a property's code belongs to its get: get { .. } put round it", "", .array~of(.array~of(T[j]~e, 0, " get {"), .array~of(T[m]~s, 0, "} ")), "loose only")

::method extra private
  expose d T lex
  i = lex~indexAt(d["pos"])
  if i <= T~items then if T[i]~v == "}" then self~add("BRACE_REMOVED", "a } with no { removed", "A", self~swap(T[i]~s, T[i]~e, ""), "loose")

::method lineBefore private
  expose d text lex T
  if d["pos"] < 2 then return
  p = text~lastPos("0a"x, min(d["pos"] - 1, text~length))
  if p = 0 then return
  i = lex~indexAt(p) - 1
  if i < 1 then return
  if wordpos(T[i]~v, "; { } , ( [ . + - * / && || = => ? :") > 0 then return
  self~add("SEMICOLON", "; added to the line before", "", self~swap(T[i]~e, T[i]~e, ";"), "loose")

/* the method whose body holds a position: indexes of its ( and { , or .nil */
::method enclosing private
  expose lex T
  use strict arg pos
  j = min(lex~indexAt(pos), T~items); depth = 0
  do while j > 1
    if T[j]~v == "}" then depth = depth + 1
    if T[j]~v == "{" then do
      if depth > 0 then depth = depth - 1
      else if T[j - 1]~v == ")" then do
        o = lex~match(j - 1)
        if o > 2 then if T[o - 1]~k == "id" & \.CsWords~keyword(T[o - 1]~v) & wordpos(T[o - 2]~v, "new .") = 0 then return .array~of(o, j)
      end
    end
    j = j - 1
  end
  return .nil

/* where a declaration begins, past its access words: index */
::method declarationStart private
  expose T
  use strict arg i
  do while i > 1
    if wordpos(T[i - 1]~v, "; { } ]") > 0 then leave
    i = i - 1
  end
  do while wordpos(T[i]~v, "public private protected internal") > 0; i = i + 1; end
  return i

::method staticMember private
  expose d T
  parse value d["msg"] with "property '" full "'"
  n = full
  p = n~pos("("); if p = 0 then return
  n = n~left(p - 1)
  n = n~substr(n~lastPos(".") + 1)
  do i = 2 to T~items - 1
    if T[i]~v \== n | T[i + 1]~v \== "(" then iterate
    if \(T[i - 1]~k == "id" | wordpos(T[i - 1]~v, "> ] ?") > 0) then iterate
    if wordpos(T[i - 1]~v, "return new else throw await") > 0 then iterate
    k = self~declarationStart(i)
    self~add("STATIC_ADDED", n || "() is called without an object: made static", "A", self~swap(T[k]~s, T[k]~s, "static "))
    return
  end

::method asyncMethod private
  expose d T text
  m = self~enclosing(d["pos"])
  if m == .nil then return
  k = self~declarationStart(m[1] - 1)
  do while wordpos(T[k]~v, "static virtual override") > 0; k = k + 1; end
  ret = text~substr(T[k]~s, T[m[1] - 1]~s - T[k]~s)~strip
  if ret == "void" then new = "async Task"
  else if ret~left(4) == "Task" then new = "async" ret
  else new = "async Task<" || ret || ">"
  self~add("ASYNC_ADDED", "await needs an async method:" ret "made" new "(its callers must await it)", "A", self~swap(T[k]~s, T[m[1] - 1]~s, new || " "))

::method override private
  expose d fixer v
  n = self~span
  m = fixer~members(v, d["s"])
  names = .set~of("ToString", "Equals", "GetHashCode", "Dispose", "Main")
  do x over m["members"]; if x["kind"] == "METHOD" then names~put(x["name"]); end
  do nm over names
    if nm \== n & .CsNames~folded(nm) == .CsNames~folded(n) then self~add("CASE_FIXED", n || "() overrides" nm || "(), spelled so", "", self~swap(d["s"], d["e"], nm), "only")
  end
  if n~lower == "hashcode" then self~add("NAME_FIXED", "Java's hashCode is GetHashCode in C#", "", self~swap(d["s"], d["e"], "GetHashCode"), "only")

/* var x = [1, 2]; */
::method collection private
  expose d
  x = self~span
  inner = x~substr(2, max(0, x~length - 2))~strip
  if inner == "" then self~add("COLLECTION_MADE", "var cannot tell what [] holds: a List<object>, to be made the right type", "A", self~swap(d["s"], d["e"], "new List<object>()"), "loose")
  else self~add("COLLECTION_MADE", "var cannot tell what [ ] makes: a List", "", self~swap(d["s"], d["e"], "new[] {" inner "}.ToList()"), "loose")

/* List<int> x = {1, 2};  Dictionary<..> d = {}; */
::method braces private
  expose d
  x = self~span
  if x~left(1) \== "{" then return
  self~add("COLLECTION_MADE", "{ } alone makes only arrays: new() before it", "", self~swap(d["s"], d["s"], "new() "))

::method fallThrough private
  expose d lex T text
  i = lex~indexAt(d["s"])
  depth = 0
  do j = i + 1 to T~items
    if wordpos(T[j]~v, "( [ {") > 0 then do; j = max(j, lex~match(j)); iterate; end
    if (T[j]~v == "case" | T[j]~v == "default" | T[j]~v == "}") & j > i + 1 then do
      self~add("BREAK_ADDED", "C# does not fall through from one case to the next: break added (goto case would fall through)", "A", self~swap(T[j - 1]~e, T[j - 1]~e, " break;"))
      return
    end
  end

/* class A { }  var a = new A(); */
::method statementsFirst private
  expose d text lex T fixer
  h = fixer~class~headEnd(lex)
  i = lex~indexAt(h + 1); n = T~items
  from = h + 1; types = ""; rest = ""
  do while i <= n
    st = i
    /* past attributes and modifiers to the word that tells */
    k = i
    do while k < n
      if T[k]~v == "[" then do; k = max(k, lex~match(k)) + 1; iterate; end
      if wordpos(T[k]~v, "public private protected internal static sealed abstract partial readonly ref unsafe file") = 0 then leave
      k = k + 1
    end
    if wordpos(T[k]~v, "extends implements") > 0 then return
    isType = wordpos(T[k]~v, "class struct interface enum namespace delegate") > 0
    if T[k]~v == "record" & k < n then isType = T[k + 1]~k == "id"
    j = k
    do while j <= n
      if T[j]~v == ";" then leave
      if wordpos(T[j]~v, "( [ {") > 0 | T[j]~k == "is" then do
        m = lex~match(j)
        if m = 0 then return
        opened = T[j]~v
        j = m
        if opened == "{" then do
          if j = n then leave
          if isType then do; if T[j + 1]~v == ";" then j = j + 1; leave; end
          if wordpos(T[j + 1]~v, "else catch finally while ; . , ) ( ? [ =") = 0 then leave
        end
      end
      j = j + 1
    end
    j = min(j, n)
    piece = text~substr(from, T[j]~e - from)
    if isType then types = types || piece
    else rest = rest || piece
    from = T[j]~e
    i = j + 1
  end
  if types == "" | rest == "" then return
  nl = "0a"x
  lead = ""; if h > 0 then lead = nl
  new = lead || self~bare(rest) || nl || nl || self~bare(types) || nl
  if new~space(0) == text~substr(h + 1)~space(0) then return
  self~add("STATEMENTS_FIRST", "statements outside a class come before the classes in C#", "", self~swap(h + 1, text~length + 1, new), "loose only")

/* without the blank lines round it */
::method bare private
  use strict arg s
  nl = "0a"x
  s = s~strip("T", " " || nl || "09"x)
  if s~strip~pos(nl) = 0 then return s~strip
  do while s~pos(nl) > 0
    if s~left(s~pos(nl) - 1)~strip \== "" then leave
    s = s~substr(s~pos(nl) + 1)
  end
  return s
