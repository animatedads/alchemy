/* RulesPlain.cls -- a rule as one sentence:
 *    code -> git
 *    if project("sourceforge migration").state = "ready" and not (age < 18)
 *       then code -> sourceforge
 *  to rows of tests. name("of").property is a lookup, for example a project.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34

::class RulesPlain public
::constant module_version "0.1-dev26"
::constant module_lastChanged "2026-12-23"
::attribute problem get
::attribute start get
::attribute length get
::attribute rows get        /* any row will do; in a row all tests must hold: arrays of field, operator, value, kind */
::attribute results get     /* output -> array of value, kind */
::attribute has get         /* name of a yes-or-no fact -> array of list, item, kind */
::attribute counted get     /* name of a number -> the list whose items it counts */
::attribute sums get        /* name of a number -> what is worked out from rows: list, op, columns, where */
::attribute lookups get     /* field name -> array of lookup, of, property */
::method init
  expose text problem start length rows results lookups tokens at has counted sums
  use strict arg text
  sums = .directory~new
  has = .directory~new; counted = .directory~new
  problem = ""; start = 1; length = 1; rows = .array~of(.array~new); results = .directory~new; lookups = .directory~new; tokens = .array~new; at = 1
  self~cut; if problem \== "" then return
  if self~word == "if" then do
    at = at + 1; tree = self~either; if problem \== "" then return
    if self~word == "then" then at = at + 1
    rows = self~flat(tree, .false); if problem \== "" then return
    if rows~items > 64 then do; self~fail("the condition has more than 64 cases: divide the rule"); return; end
  end
  self~back

/* arrays of kind (NAME TEXT NUMBER SIGN), text, place */
::method cut private
  expose text tokens at_
  i = 1; n = text~length; letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_"
  do while i <= n
    c = text~subchar(i)
    if c <= " " then do; i = i + 1; iterate; end
    if c == "'" then if self~doubled(i) then do; i = at_; iterate; end
    if c == '"' | c == "'" then do; e = text~pos(c, i + 1); if e = 0 then do; self~failAt("a closing quotation mark is missing", i, 1); return; end; v = text~substr(i + 1, e - i - 1); if v~pos('"') > 0 then do; self~failAt('text cannot hold a "', i, e - i + 1); return; end; tokens~append(.array~of("TEXT", v, i, e - i + 1)); i = e + 1; iterate; end
    if c == "." & i < n then do; w = self~take(i + 1, letters || "0123456789-"); if w~lower == "true" | w~lower == "false" then if self~loose(i) then do; tokens~append(.array~of("NAME", w~lower, i, w~length + 1)); i = i + 1 + w~length; iterate; end; end
    if c~datatype("W") | (c == "-" & text~substr(i + 1, 1)~datatype("W")) then do; w = c || self~take(i + 1, "0123456789.-"); if .RulesField~date(w) \== "" & w~length = 10 then k = "DATE"; else k = "NUMBER"; if k == "NUMBER" & \w~datatype("N") then do; self~failAt("not a number or a date:" w, i, w~length); return; end; tokens~append(.array~of(k, w, i, w~length)); i = i + w~length; iterate; end
    if letters~pos(c) > 0 | c >= "80"x then do; w = self~take(i, letters || "0123456789" || xrange("80"x, "FF"x)); tokens~append(.array~of("NAME", w, i, w~length)); i = i + w~length; iterate; end
    two = text~substr(i, 2); if wordpos(two, "-> == != <> <= >=") > 0 then do; tokens~append(.array~of("SIGN", two, i, 2)); i = i + 2; iterate; end
    if pos(c, "()=<>.,[]*") > 0 then do; tokens~append(.array~of("SIGN", c, i, 1)); i = i + 1; iterate; end
    self~failAt("a sign that is not known:" c, i, 1); return
  end
  tokens~append(.array~of("END", "", n + 1, 0))
/* 'O''Neill' */
::method doubled private
  expose text tokens at_
  use strict arg i
  k = i; do forever; k = text~pos("'", k + 1); if k = 0 then return .false; if text~substr(k + 1, 1) \== "'" then leave; k = k + 1; end
  v = text~substr(i + 1, k - i - 1); if v~pos("''") = 0 | v~pos('"') > 0 then return .false
  tokens~append(.array~of("TEXT", v~changeStr("''", "'"), i, k - i + 1)); at_ = k + 1; return .true
/* .true is a value; the point in project("x").true is not */
::method loose private
  expose tokens
  use strict arg i
  if tokens~items = 0 then return .true
  t = tokens~lastItem; return t[3] + t[4] < i | t[1] == "SIGN" & t[2] \== ")"
::method take private
  expose text
  use strict arg i, set
  e = text~verify(set, "N", i); if e = 0 then e = text~length + 1
  return text~substr(i, max(0, e - i))
::method fail private
  expose tokens at
  use strict arg why
  t = tokens[at]; self~failAt(why, t[3], max(1, t[4])); return .nil
::method failAt private
  expose problem start length
  use strict arg why, i, n
  if problem == "" then do; problem = why; start = i; length = n; end
::method word private
  expose tokens at
  if tokens[at][1] \== "NAME" then return ""
  return tokens[at][2]~lower
::method sign private
  expose tokens at
  if tokens[at][1] \== "SIGN" then return ""
  return tokens[at][2]
::method now private
  expose tokens at
  if tokens[at][1] == "END" then return "the end of the rule"
  return '"' || tokens[at][2] || '"'

/* trees: OR a b, AND a b, NOT a, TEST field operator value kind */
::method either private
  expose at problem
  a = self~both; do while problem == "" & self~word == "or"; at = at + 1; a = .array~of("OR", a, self~both); end; return a
::method both private
  expose at problem
  a = self~one; do while problem == "" & self~word == "and"; at = at + 1; a = .array~of("AND", a, self~one); end; return a
::method one private
  expose at problem tokens
  if self~word == "not" then do; at = at + 1; return .array~of("NOT", self~one); end
  if self~sign == "(" then do; at = at + 1; a = self~either; if problem \== "" then return .nil; if self~sign \== ")" then return self~fail("a bracket is not closed before" self~now); at = at + 1; return a; end
  f = self~name; if problem \== "" then return .nil
  if self~word == "has" then do                                /* tags has "red", has any ( ), has all ( ) */
    at = at + 1; how = self~word; if wordpos(how, "any all") = 0 | tokens[at + 1][2] \== "(" | tokens[at + 1][1] \== "SIGN" then return self~hasOne(f)
    at = at + 1; a = .nil; how = word("OR AND", wordpos(how, "any all"))
    do until self~sign \== ","; at = at + 1; t = self~hasOne(f); if problem \== "" then return .nil; if a == .nil then a = t; else a = .array~of(how, a, t); end
    if self~sign \== ")" then return self~fail("a list is not closed before" self~now); at = at + 1; return a
  end
  /* "is not" and "not in", as people write them. dev26 */
  neg = .false; if self~word == "not" then if tokens[at + 1][1] == "NAME" & tokens[at + 1][2]~lower == "in" then do; neg = .true; at = at + 1; end
  op = self~sign; if self~word == "is" then do; op = "="; if tokens[at + 1][1] == "NAME" & tokens[at + 1][2]~lower == "not" then do; op = "!="; at = at + 1; end; end
  if op == "==" then op = "="; if op == "<>" then op = "!="
  if self~word == "in" then do
    at = at + 1; close = ")"; if self~sign == "[" then close = "]"; else if self~sign \== "(" then return self~fail("in needs a list in brackets")
    a = .nil; do until self~sign \== ","; at = at + 1; v = self~value; if problem \== "" then return .nil; t = .array~of("TEST", f, "=", v[1], v[2]); if a == .nil then a = t; else a = .array~of("OR", a, t); end
    if self~sign \== close then return self~fail("a list is not closed before" self~now); at = at + 1; if neg then return .array~of("NOT", a); return a
  end
  if wordpos(op, "= != < <= > >=") = 0 then do
    if wordpos(self~word, "and or then") > 0 | self~sign == ")" then return .array~of("TEST", f, "=", "true", "NAME")
    return self~fail("a comparison was expected and not" self~now)
  end
  at = at + 1; v = self~value; if problem \== "" then return .nil
  return .array~of("TEST", f, op, v[1], v[2])
::method hasOne private
  expose at tokens problem has
  use strict arg f
  v = self~value; if problem \== "" then return .nil
  if v[1]~verify("|#", "match") > 0 | v[1]~length > 80 then do; at = at - 1; return self~fail("an item of 1 to 80 characters without | and # was expected"); end
  n = f "has" v[1]; has[n] = .array~of(f, v[1], v[2]); return .array~of("TEST", n, "=", "true", "NAME")
/* a parameter, or name("of").property */
::method name private
  expose at tokens problem lookups counted sums
  if tokens[at][1] \== "NAME" then return self~fail("a name was expected and not" self~now)
  if wordpos(self~word, "and or not then if in is true false") > 0 then return self~fail("a name was expected and not" self~now)
  n = tokens[at][2]; at = at + 1; of_ = .nil
  if n~lower == "sum" & self~sign == "(" then if wordpos(tokens[at + 1][1], "NAME NUMBER") > 0 then return self~sum
  if n~lower == "count" & self~sign == "(" then if tokens[at + 1][1] == "NAME" then do          /* count(tags) */
    at = at + 1; l = tokens[at][2]; at = at + 1; do while self~sign == "."; at = at + 1; if tokens[at][1] \== "NAME" then return self~fail("a name was expected after the point"); l = l"."tokens[at][2]; at = at + 1; end
    if self~word == "where" then return self~rowsOf(l, "count", .array~new)
    if self~sign \== ")" then return self~fail("a bracket is not closed before" self~now); at = at + 1; n = "count(" || l || ")"; counted[n] = l; return n
  end
  if self~sign == "(" then do
    at = at + 1; if tokens[at][1] \== "TEXT" then return self~fail(n || "( ) needs a name in quotation marks"); of_ = tokens[at][2]; at = at + 1
    if of_~pos("|") > 0 | of_~pos("#") > 0 | of_ == "" | of_~length > 80 then do; at = at - 1; return self~fail("a name of 1 to 80 characters without | and # was expected"); end
    if self~sign \== ")" then return self~fail("a bracket is not closed before" self~now); at = at + 1
    if self~sign \== "." then return self~fail("a property was expected: " || n || '("' || of_ || '").state')
  end
  p = ""; do while self~sign == "."; at = at + 1; if tokens[at][1] \== "NAME" then return self~fail("a name was expected after the point"); if p \== "" then p = p"."; p = p || tokens[at][2]; at = at + 1; end
  if of_ == .nil then do; if p \== "" then n = n"."p; return n; end
  f = n"("of_")."p; lookups[f] = .array~of(n, of_, p)
  return f
/* sum(basket.price * basket.quantity * 1.2 where category = "wine") */
::method sum private
  expose at tokens
  numeric digits 60; l = ""; cols = .array~new; factor = 1
  do until self~sign \== "*"
    at = at + 1
    if tokens[at][1] == "NUMBER" then do; v = tokens[at][2]; if \v~datatype("N") then return self~fail("a number was expected and not" self~now); if v <= 0 then return self~fail("a factor in a sum is above 0, and not" v || ". Turn the comparison round, or take the other side"); factor = factor * v; if (factor + 0)~length > 20 then return self~fail("a factor in a sum has at most 20 characters"); at = at + 1; iterate; end
    if tokens[at][1] \== "NAME" then return self~fail("a column was expected, for example basket.price, and not" self~now); p = tokens[at][2]; at = at + 1; c = ""
    do while self~sign == "."; at = at + 1; if tokens[at][1] \== "NAME" then return self~fail("a name was expected after the point"); if c \== "" then p = p"."c; c = tokens[at][2]; at = at + 1; end
    if c == "" then return self~fail("a sum needs a column: sum(" || p || ".price)"); if l \== "" & l \== p then return self~fail("a sum is over one basket, and not over" l "and" p); l = p; cols~append(c); if cols~items > 4 then return self~fail("a sum has at most 4 factors")
  end
  if cols~items = 0 then return self~fail("a sum needs a column, for example sum(basket.price * 1.2)")
  return self~rowsOf(l, "sum", cols, factor)
/* the rest of it, from where to the bracket: tests joined with and */
::method rowsOf private
  expose at tokens sums problem
  use strict arg l, op_, cols, factor = 1
  where_ = .array~new
  if self~word == "where" then do until self~word \== "and"
    at = at + 1; neg = .false; if self~word == "not" then do; neg = .true; at = at + 1; end
    if self~word == "or" | tokens[at][1] \== "NAME" then return self~fail("a column was expected and not" self~now); c = tokens[at][2]; at = at + 1
    if self~sign == "." then do; if c \== l then return self~fail("a column of" l "was expected"); at = at + 1; c = tokens[at][2]; at = at + 1; end
    if self~word == "not" then if tokens[at + 1][1] == "NAME" & tokens[at + 1][2]~lower == "in" then do; neg = \neg; at = at + 1; end
    op = self~sign; if self~word == "is" then do; op = "="; if tokens[at + 1][1] == "NAME" & tokens[at + 1][2]~lower == "not" then do; op = "!="; at = at + 1; end; end; if op == "==" then op = "="; if op == "<>" then op = "!="; vals = .array~new
    if self~word == "in" then do
      op = "="; at = at + 1; if self~sign \== "(" then return self~fail("in needs a list in brackets"); do until self~sign \== ","; at = at + 1; v = self~value; if problem \== "" then return .nil; vals~append(v[1]); end
      if self~sign \== ")" then return self~fail("a list is not closed before" self~now); at = at + 1
    end
    else if self~sign == ")" | self~word == "and" then do; op = "="; vals~append("true"); end
    else do; if wordpos(op, "= != < <= > >=") = 0 then return self~fail("a comparison was expected and not" self~now); at = at + 1; v = self~value; if problem \== "" then return .nil; vals~append(v[1]); end
    if neg then op = word("!= = >= > <= <", wordpos(op, "= != < <= > >=")); where_~append(.array~of(c, op, vals)); if where_~items > 8 then return self~fail("at most 8 conditions after where")
  end
  if self~word == "or" then return self~fail("after where, conditions are joined with and. For one of several values: category in (""a"", ""b"")")
  if self~sign \== ")" then return self~fail("a bracket is not closed before" self~now); at = at + 1
  d = .directory~new; d["list"] = l; d["op"] = op_; d["columns"] = cols; d["where"] = where_; d["factor"] = factor; n = "(" || sums~items + 1 || ") from" l; sums[n] = d; return n
::method value private
  expose at tokens
  t = tokens[at]
  if t[1] == "END" | t[1] == "SIGN" then return self~fail("a value was expected and not" self~now)
  if t[1] == "NAME" & wordpos(t[2]~lower, "and or not then if") > 0 then return self~fail("a value was expected and not" self~now)
  at = at + 1; v = t[2]; if t[1] == "NAME" & (v~lower == "true" | v~lower == "false") then v = v~lower
  return .array~of(v, t[1])

/* what comes back: name -> value, name -> value */
::method back private
  expose at tokens results problem
  do forever
    if self~sign == ")" then return self~fail("a closing bracket without an opening one")
    if tokens[at][1] \== "NAME" then return self~fail("what comes back was expected, for example code -> git, and not" self~now)
    n = tokens[at][2]; at = at + 1; do while self~sign == "."; at = at + 1; n = n"."tokens[at][2]; at = at + 1; end
    if self~sign \== "->" then return self~fail("-> was expected after" n "and not" self~now); at = at + 1
    v = self~value; if problem \== "" then return .nil
    if results~hasIndex(n) then do; at = at - 1; return self~fail(n "is given twice"); end
    results[n] = v; if self~sign \== "," then leave; at = at + 1
  end
  if tokens[at][1] \== "END" then return self~fail("the rule should end here and not go on with" self~now)
  return .nil

/* a tree to rows; other: the opposite is wanted */
::method flat private
  expose problem
  use strict arg t, other
  if problem \== "" then return .array~new
  select
    when t[1] == "NOT" then return self~flat(t[2], \other)
    when t[1] == "TEST" then do
      op = t[3]; if other then op = word("!= = >= > <= <", wordpos(op, "= != < <= > >="))
      return .array~of(.array~of(.array~of(t[2], op, t[4], t[5])))
    end
    otherwise do
      a = self~flat(t[2], other); c = self~flat(t[3], other)
      if (t[1] == "OR") \== other then return a~copy~~appendAll(c)
      out = .array~new
      if a~items * c~items > 512 then do; self~failAt("the condition has too many cases: divide the rule", 1, 1); return out; end
      do p over a; do q over c; out~append(p~copy~~appendAll(q)); end; end
      return out
    end
  end
::requires "RulesFields.cls"
