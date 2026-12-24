/* CsNames.cls -- what other languages call it, and what C# calls it.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24.
 *  A name that differs only in case or underscores is not here: the
 *  compiler's own member list answers that. Every entry is a proposal; the
 *  compiler decides whether it stands.
 *
 *  Templates: {r} receiver, {a} all arguments, {1} {2} single arguments, {m}
 *  the name. A leading ? marks a choice of meaning (AMBIGUOUS). {|} parts
 *  forms tried in turn.
 */
::class CsNames public
::constant module_version "0.1.1"
::constant module_lastChanged "2026-12-24"

::method init class
  expose tables
  tables = .directory~new
  do k over .array~of("STRING", "LIST", "COLLECTION", "SEQUENCE", "MAP", "ARRAY", "BUILDER", "OTHER", "FREE", "STATIC", "TYPE", "VALUE", "ERROR")
    tables[k] = .directory~new
  end
  self~put("STRING", "size len count getlength", "{r}.Length")
  self~put("STRING", "charat at get", "{r}[{a}]")
  self~put("STRING", "upper touppercase uppercase", "{r}.ToUpper()")
  self~put("STRING", "lower tolowercase lowercase", "{r}.ToLower()")
  self~put("STRING", "strip", "{r}.Trim()")
  self~put("STRING", "lstrip trimleft stripleading", "{r}.TrimStart()")
  self~put("STRING", "rstrip trimright striptrailing", "{r}.TrimEnd()")
  self~put("STRING", "find index", "{r}.IndexOf({a})")
  self~put("STRING", "rfind", "{r}.LastIndexOf({a})")
  self~put("STRING", "includes has", "{r}.Contains({a})")
  self~put("STRING", "isempty", "string.IsNullOrEmpty({r})")
  self~put("STRING", "isblank", "string.IsNullOrWhiteSpace({r})")
  self~put("STRING", "equalsignorecase", "{r}.Equals({a}, StringComparison.OrdinalIgnoreCase)")
  self~put("STRING", "reverse reversed", "new string({r}.Reverse().ToArray())")
  self~put("STRING", "join", "string.Join({r}, {a})")
  self~put("STRING", "repeat", "string.Concat(Enumerable.Repeat({r}, {a}))")
  self~put("STRING", "substr", "{r}.Substring({a})")
  self~put("STRING", "matches", "?System.Text.RegularExpressions.Regex.IsMatch({r}, {a})")
  self~put("STRING", "replaceall", "?System.Text.RegularExpressions.Regex.Replace({r}, {a})")
  self~put("STRING", "isdigit isnumeric", "?{r}.All(char.IsDigit)")
  self~put("STRING", "isalpha", "?{r}.All(char.IsLetter)")
  self~put("STRING", "chars", "{r}.AsEnumerable()")
  self~put("LIST", "get at elementat", "{r}[{a}]")
  self~put("LIST", "set", "{r}[{1}] = {2}")
  self~put("LIST", "pop", "{r}.RemoveAt({r}.Count - 1){|}{r}.RemoveAt({a})")
  do t over .array~of("LIST", "COLLECTION")
    self~put(t, "size length len", "{r}.Count")
    self~put(t, "append push push_back offer", "{r}.Add({a})")
    self~put(t, "extend addall concat", "{r}.AddRange({a})")
    self~put(t, "isempty empty", "{r}.Count == 0")
  end
  self~put("SEQUENCE", "size length len", "{r}.Count()")
  self~put("SEQUENCE", "isempty empty", "!{r}.Any()")
  self~put("ARRAY", "size count len getlength", "{r}.Length")
  self~put("ARRAY", "isempty", "{r}.Length == 0")
  self~put("ARRAY", "sort", "Array.Sort({r})")
  self~put("ARRAY", "foreach", "Array.ForEach({r}, {a})")
  self~put("ARRAY", "get at", "{r}[{a}]")
  do t over .array~of("LIST", "COLLECTION", "SEQUENCE", "ARRAY")
    self~put(t, "includes has exists", "{r}.Contains({a})")
    self~put(t, "map", "{r}.Select({a})")
    self~put(t, "filter", "{r}.Where({a})")
    self~put(t, "reduce", "{r}.Aggregate({a})")
    self~put(t, "stream", "{r}.AsEnumerable()")
    self~put(t, "anymatch some", "{r}.Any({a})")
    self~put(t, "allmatch every", "{r}.All({a})")
    self~put(t, "find findfirst", "{r}.FirstOrDefault({a})")
    self~put(t, "limit", "{r}.Take({a})")
    self~put(t, "flatmap", "{r}.SelectMany({a})")
    self~put(t, "foreach", "{r}.ToList().ForEach({a})")
    self~put(t, "join joining", "string.Join({a}, {r})")
    self~put(t, "sorted", "{r}.OrderBy(x => x)")
    self~put(t, "maptoint maptoobj maptodouble", "{r}.Select({a})")
    self~put(t, "collect", "{r}.ToList()")
  end
  self~put("MAP", "size length len", "{r}.Count")
  self~put("MAP", "put set", "{r}[{1}] = {2}")
  self~put("MAP", "get", "?{r}[{a}]{|}{r}.GetValueOrDefault({a})")
  self~put("MAP", "getordefault", "{r}.GetValueOrDefault({a})")
  self~put("MAP", "contains has has_key includes exists", "{r}.ContainsKey({a})")
  self~put("MAP", "keyset", "{r}.Keys")
  self~put("MAP", "entryset items entries", "{r}")
  self~put("MAP", "isempty", "{r}.Count == 0")
  self~put("MAP", "delete pop", "{r}.Remove({a})")
  self~put("MAP", "putifabsent setdefault", "{r}.TryAdd({a})")
  self~put("BUILDER", "add push concat write", "{r}.Append({a})")
  self~put("BUILDER", "size len", "{r}.Length")
  self~put("BUILDER", "charat", "{r}[{a}]")
  self~put("OTHER", "toisostring isoformat", '{r}.ToString("o")')
  self~put("OTHER", "getkey", "{r}.Key")
  self~put("OTHER", "getvalue", "{r}.Value")
  self~put("OTHER", "getmessage", "{r}.Message")
  self~put("OTHER", "printstacktrace", "Console.Error.WriteLine({r})")
  self~put("OTHER", "nextint", "{r}.Next({a})")
  self~put("OTHER", "getclass", "{r}.GetType()")
  self~put("OTHER", "nextline", "Console.ReadLine()")
  self~put("OTHER", "tostr str", "{r}.ToString()")

  self~put("FREE", "print println puts echo", "Console.WriteLine({j})")
  self~put("STATIC", "math.floordiv", "(int) Math.Floor((double) ({1}) / ({2}))")
  self~put("FREE", "printf", "Console.Write({f})")
  self~put("FREE", "len length sizeof count", "{a}.Length{|}{a}.Count{|}{a}.Count()")
  self~put("FREE", "str", "{a}.ToString()")
  self~put("FREE", "abs pow sqrt round floor ceiling sin cos tan log exp", "Math.{M}({a})")
  self~put("FREE", "ceil", "Math.Ceiling({a})")
  self~put("FREE", "max min", "Math.{M}({a}){|}{a}.{M}()")
  self~put("FREE", "sum", "{a}.Sum()")
  self~put("FREE", "sorted", "{a}.OrderBy(x => x).ToList()")
  self~put("FREE", "reversed", "Enumerable.Reverse({a})")
  self~put("FREE", "any all", "{a}.{M}(x => x)")
  self~put("FREE", "parseint", "int.Parse({a})")
  self~put("FREE", "parsefloat", "double.Parse({a})")
  self~put("FREE", "input", "Console.ReadLine()")
  self~put("FREE", "isinstance", "({1} is {2})")
  self~put("FREE", "type", "{a}.GetType()")
  self~put("FREE", "ord", "(int) {a}")
  self~put("FREE", "chr", "(char) {a}")
  self~put("FREE", "list", "{a}.ToList()")
  self~put("FREE", "set", "{a}.ToHashSet()")
  self~put("FREE", "range", "Enumerable.Range(0, {a})")
  self~put("FREE", "not", "!({a})")
  self~put("FREE", "sleep", "Thread.Sleep({a})")
  /* Class.method of Java's library: the class is not there at all */
  self~put("STATIC", "integer.parseint integer.valueof", "int.Parse({a})")
  self~put("STATIC", "long.parselong", "long.Parse({a})")
  self~put("STATIC", "integer.tostring", "{a}.ToString()")
  self~put("STATIC", "arrays.aslist list.of set.of", "new[] { {a} }.ToList()")
  self~put("STATIC", "arrays.sort", "Array.Sort({a})")
  self~put("STATIC", "arrays.tostring", "string.Join("", "", {a})")
  self~put("STATIC", "arrays.stream", "{a}.AsEnumerable()")
  self~put("STATIC", "collections.sort", "{a}.Sort()")
  self~put("STATIC", "objects.equals", "Equals({a})")
  self~put("STATIC", "character.isdigit", "char.IsDigit({a})")
  self~put("STATIC", "character.isletter", "char.IsLetter({a})")
  self~put("STATIC", "json.stringify", "System.Text.Json.JsonSerializer.Serialize({a})")
  self~put("STATIC", "system.currenttimemillis date.now", "DateTimeOffset.UtcNow.ToUnixTimeMilliseconds()")
  self~put("STATIC", "system.exit", "Environment.Exit({a})")
  self~put("STATIC", "math.random", "Random.Shared.NextDouble()")
  self~put("STATIC", "math.ceil", "Math.Ceiling({a})")
  self~put("STATIC", "math.floordiv", "(int) Math.Floor((double) {1} / {2})")
  self~put("STATIC", "double.parsedouble float.parsefloat", "double.Parse({a})")
  self~put("STATIC", "string.valueof", "{a}.ToString()")
  self~put("STATIC", "boolean.parseboolean", "bool.Parse({a})")

  self~put("TYPE", "boolean", "bool"); self~put("TYPE", "Integer", "int"); self~put("TYPE", "Character", "char")
  self~put("TYPE", "str", "string"); self~put("TYPE", "Long", "long"); self~put("TYPE", "Float", "float"); self~put("TYPE", "Short", "short")
  self~put("TYPE", "ArrayList list Vector", "List")
  self~put("TYPE", "HashMap Map LinkedHashMap dict Hashtable", "Dictionary")
  self~put("TYPE", "TreeMap", "SortedDictionary"); self~put("TYPE", "TreeSet", "SortedSet"); self~put("TYPE", "Set", "HashSet")
  self~put("TYPE", "Iterable", "IEnumerable"); self~put("TYPE", "Runnable", "Action"); self~put("TYPE", "Supplier", "Func")
  self~put("TYPE", "Deque ArrayDeque", "LinkedList")

  self~put("ERROR", "RuntimeException Error Throwable BaseException", "Exception")
  self~put("ERROR", "IllegalArgumentException ValueError", "ArgumentException")
  self~put("ERROR", "IllegalStateException RuntimeError", "InvalidOperationException")
  self~put("ERROR", "NullPointerException", "NullReferenceException")
  self~put("ERROR", "UnsupportedOperationException", "NotSupportedException")
  self~put("ERROR", "NotImplementedError", "NotImplementedException")
  self~put("ERROR", "IndexOutOfBoundsException ArrayIndexOutOfBoundsException IndexError", "IndexOutOfRangeException")
  self~put("ERROR", "ClassCastException TypeError", "InvalidCastException")
  self~put("ERROR", "NumberFormatException", "FormatException")
  self~put("ERROR", "KeyError NoSuchElementException", "KeyNotFoundException")
  self~put("ERROR", "ZeroDivisionError", "DivideByZeroException")
  self~put("ERROR", "FileNotFoundError", "FileNotFoundException"); self~put("ERROR", "OSError IOError", "IOException")

  self~put("VALUE", "True TRUE YES", "true"); self~put("VALUE", "False FALSE NO", "false")
  self~put("VALUE", "None NULL Null nil nullptr undefined", "null"); self~put("VALUE", "self This", "this")
  forward class (super)

::method put class private
  expose tables
  use strict arg table, names, template
  exact = wordpos(table, "TYPE VALUE ERROR") > 0
  do n over names~makeArray(" ")
    if exact then tables[table]["=" || n] = template
    else tables[table][n~upper] = template
  end

::method lookup class
  expose tables
  use strict arg table, name
  k = name~upper
  if wordpos(table, "TYPE VALUE ERROR") > 0 then k = "=" || name
  if \tables~hasIndex(table) then return ""
  if tables[table]~hasIndex(k) then return tables[table][k]
  return ""

::method typeAlias class
  use strict arg n
  a = self~lookup("TYPE", n)
  if a == "" then a = self~lookup("ERROR", n)
  return a

/* letters only, upper case: read_line, readLine and ReadLine are one name */
::method folded class
  use strict arg n
  return n~strip("L", "@")~changeStr("_", "")~upper

/* edit distance; two neighbours swapped count as one slip */
::method distance class
  use strict arg a, b
  la = a~length; lb = b~length
  if abs(la - lb) > 4 then return 9
  d. = 0
  do i = 0 to la; d.i.0 = i; end
  do j = 0 to lb; d.0.j = j; end
  do i = 1 to la
    i1 = i - 1
    do j = 1 to lb
      j1 = j - 1
      m = min(d.i1.j + 1, d.i.j1 + 1, d.i1.j1 + (a~subchar(i) \== b~subchar(j)))
      if i > 1 & j > 1 then if a~subchar(i) == b~subchar(j1) & a~subchar(i1) == b~subchar(j) then do
        i2 = i - 2; j2 = j - 2
        m = min(m, d.i2.j2 + 1)
      end
      d.i.j = m
    end
  end
  return d.la.lb

/* the names closest to a wrong one, best first, at most five */
::method nearest class
  use strict arg name, names
  out = .array~new; seen = .set~new
  u = name~upper
  do dist = 0 to 3
    do n over names
      if seen~hasIndex(n) then iterate
      if abs(n~length - name~length) > dist then iterate
      if self~distance(u, n~upper) = dist, dist * 3 <= max(name~length, n~length) then do; seen~put(n); out~append(n); end
    end
  end
  do n over names
    if out~items >= 5 | name~length < 3 then leave
    if \seen~hasIndex(n), n~caselessPos(name) > 0 then do; seen~put(n); out~append(n); end
  end
  return out~section(1, 5)
