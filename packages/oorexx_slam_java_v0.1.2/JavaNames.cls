/* JavaNames.cls -- what other languages call it, and what Java calls it.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-21.
 *  Only names that Java lacks are listed. A name that differs in case alone
 *  is not here: the compiler's own member list answers that. Every entry is
 *  a proposal; the compiler decides whether it stands.
 *
 *  Templates: {r} the receiver, {a} the arguments, {m} the name as written.
 *  A leading ? marks a choice of meaning (AMBIGUOUS).
 */
::class JavaNames public
::constant module_version "0.1.2"
::constant module_lastChanged "2026-12-24"

::method init class
  expose str col map arr sb free
  str = .directory~new; col = .directory~new; map = .directory~new; arr = .directory~new; sb = .directory~new; free = .directory~new
  self~put(str, "upper uppercase", "{r}.toUpperCase()")
  self~put(str, "lower lowercase", "{r}.toLowerCase()")
  self~put(str, "len size count getlength", "{r}.length()")
  self~put(str, "find index", "{r}.indexOf({a})")
  self~put(str, "rfind rindex", "{r}.lastIndexOf({a})")
  self~put(str, "lstrip trimstart trimleft", "{r}.stripLeading()")
  self~put(str, "rstrip trimend trimright", "{r}.stripTrailing()")
  self~put(str, "includes has contain", "{r}.contains({a})")
  self~put(str, "slice substr", "?{r}.substring({a})")
  self~put(str, "reverse reversed", "new StringBuilder({r}).reverse().toString()")
  self~put(str, "join", "String.join({r}, {a})")
  self~put(str, "at get", "{r}.charAt({a})")
  self~put(str, "isdigit isnumeric", "?{r}.chars().allMatch(Character::isDigit)")
  self~put(str, "isalpha", "?{r}.chars().allMatch(Character::isLetter)")
  self~put(str, "toint parseint intvalue", "Integer.parseInt({r})")
  self~put(str, "todouble tofloat doublevalue", "Double.parseDouble({r})")
  self~put(str, "eq", "{r}.equals({a})")
  self~put(col, "append push push_back pushback", "{r}.add({a})")
  self~put(col, "length len count getsize getlength", "{r}.size()")
  self~put(col, "includes has exists", "{r}.contains({a})")
  self~put(col, "empty", "{r}.isEmpty()")
  self~put(col, "pop", "{r}.remove({r}.size() - 1)")
  self~put(col, "extend addrange concat", "{r}.addAll({a})")
  self~put(col, "insert", "{r}.add({a})")
  self~put(col, "map filter reduce anymatch allmatch nonematch collect distinct limit skip maptoint maptoobj maptodouble flatmap findfirst", "{r}.stream().{m}({a})")
  self~put(col, "sorted", "{r}.stream().sorted({a})")
  self~put(col, "some any", "{r}.stream().anyMatch({a})")
  self~put(col, "every all", "{r}.stream().allMatch({a})")
  self~put(col, "join", "String.join({a}, {r})")
  self~put(col, "at", "{r}.get({a})")
  self~put(col, "removeat", "{r}.remove({a})")
  self~put(map, "items entries", "{r}.entrySet()")
  self~put(map, "keys", "{r}.keySet()")
  self~put(map, "contains has has_key haskey includes exists", "{r}.containsKey({a})")
  self~put(map, "set add insert append", "{r}.put({a})")
  self~put(map, "length len count", "{r}.size()")
  self~put(map, "delete", "{r}.remove({a})")
  self~put(map, "update", "{r}.putAll({a})")
  self~put(map, "setdefault", "{r}.putIfAbsent({a})")
  self~put(arr, "length size len count", "{r}.length")
  self~put(arr, "sort", "Arrays.sort({r})")
  self~put(arr, "map filter reduce sum max min anymatch allmatch maptoint maptoobj", "Arrays.stream({r}).{m}({a})")
  self~put(sb, "add push concat write", "{r}.append({a})")
  self~put(sb, "size len", "{r}.length()")
  self~put(free, "println puts echo console_log", "System.out.println({j})")
  self~put(free, "print", "System.out.println({j})")
  self~put(free, "printf", "System.out.printf({a})")
  self~put(free, "len length sizeof count", "{a}.length{|}{a}.length(){|}{a}.size()")
  self~put(free, "str tostring", "String.valueOf({a})")
  self~put(free, "abs max min pow sqrt round floor ceil sin cos tan log exp random hypot", "Math.{m}({a})")
  self~put(free, "fabs", "Math.abs({a})")
  self~put(free, "parseint", "Integer.parseInt({a})")
  self~put(free, "parsefloat", "Double.parseDouble({a})")
  self~put(free, "type", "{a}.getClass()")
  self~put(free, "ord", "(int) {a}")
  self~put(free, "chr", "(char) {a}")
  self~put(free, "not", "!({a})")
  self~put(free, "isinstance", "({1} instanceof {2})")
  self~put(free, "list", "new ArrayList<>({a})")
  self~put(free, "sleep", "Thread.sleep({a})")
  forward class (super)

::method put class private
  use strict arg table, names, template
  do n over names~makeArray(" ")
    table[n~upper] = template
  end

::method lookup class
  expose str col map arr sb free
  use strict arg where, name
  select case where
    when "string" then t = str
    when "collection" then t = col
    when "map" then t = map
    when "array" then t = arr
    when "builder" then t = sb
    when "free" then t = free
    otherwise return ""
  end
  if t~hasIndex(name~upper) then return t[name~upper]
  return ""

::method isFree class
  expose free
  use strict arg name
  return free~hasIndex(name~upper)

/* a type name another language uses */
::method typeAlias class
  use strict arg n
  select case n
    when "bool" then return "boolean"
    when "str" then return "String"
    when "string" then return "String"
    when "decimal" then return "double"
    when "dict" then return "Map"
    when "Dictionary" then return "Map"
    when "IList" then return "List"
    when "uint" then return "int"
    otherwise return ""
  end

/* a word another language uses for a value */
::method varAlias class
  use strict arg n
  select case n
    when "True" then return "true"
    when "TRUE" then return "true"
    when "False" then return "false"
    when "FALSE" then return "false"
    when "None" then return "null"
    when "NULL" then return "null"
    when "Null" then return "null"
    when "nil" then return "null"
    when "nullptr" then return "null"
    when "undefined" then return "null"
    when "self" then return "this"
    when "This" then return "this"
    otherwise return ""
  end

/* edit distance; two neighbours swapped count as one slip */
::method distance class
  use strict arg a, b
  la = a~length; lb = b~length
  if abs(la - lb) > 4 then return 9
  d. = 0
  do i = 0 to la
    d.i.0 = i
  end
  do j = 0 to lb
    d.0.j = j
  end
  do i = 1 to la
    i1 = i - 1
    do j = 1 to lb
      j1 = j - 1
      cost = a~subchar(i) \== b~subchar(j)
      m = min(d.i1.j + 1, d.i.j1 + 1, d.i1.j1 + cost)
      if i > 1 & j > 1 then if a~subchar(i) == b~subchar(j1) & a~subchar(i1) == b~subchar(j) then do
        i2 = i - 2; j2 = j - 2
        m = min(m, d.i2.j2 + 1)
      end
      d.i.j = m
    end
  end
  return d.la.lb

/* reading the compiler's messages */
::class JavaText public
::constant module_version "0.1.2"
::constant module_lastChanged "2026-12-24"
/* the compiler's message with package names of well-known types left out */
::method plain class
  use strict arg s
  do p over .array~of("java.lang.", "java.util.")
    q = 1
    do forever
      f = s~pos(p, q)
      if f = 0 then leave
      c = s~substr(f + p~length, 1)
      if c \== " " & c~verify(xrange("A", "Z")) = 0 then s = s~delStr(f, p~length)
      else q = f + 1
    end
  end
  return s


/* symbol: kind and name; location: on (type), where (variable, class ...) */
::method symbol class
  use strict arg d
  r = .directory~new
  r["kind"] = ""; r["name"] = ""; r["args"] = ""; r["on"] = ""; r["where"] = ""
  do l over d["lines"]
    s = l~strip
    if s~left(7) == "symbol:" then do
      parse var s "symbol:" kind rest
      r["kind"] = kind; rest = rest~strip
      p = rest~pos("(")
      if p > 0 then do
        r["args"] = rest~substr(p + 1, rest~length - p - 1)
        rest = rest~left(p - 1)
      end
      if rest~left(1) == "<" then rest = rest~substr(rest~pos(">") + 1)
      r["name"] = rest
    end
    if s~left(9) == "location:" then do
      parse var s "location:" where rest
      r["where"] = where; rest = rest~strip
      p = rest~pos(" of type ")
      if p > 0 then r["on"] = rest~substr(p + 9)
      else r["on"] = rest
    end
  end
  return r


/* the names in a member list closest to a wrong one (at most 5) */
::method nearest class
  use strict arg name, members
  best = .array~new
  seen = .set~new
  do dist = 0 to 3
    do m over members
      n = m["name"]
      if seen~hasIndex(n) then iterate
      x = .JavaNames~distance(name~upper, n~upper)
      hit = x = dist & x * 3 <= max(name~length, n~length)
      if dist = 3 & \hit then if name~length >= 3 then hit = n~caselessPos(name) > 0
      if hit then do; seen~put(n); best~append(n); end
    end
  end
  /* at one distance the longer name first: printn is println, not print */
  return self~longest(best, name)~section(1, 5)

::method longest class private
  use strict arg names, name
  out = .array~new
  do dist = 0 to 12
    do len = 60 to 1 by -1
      do n over names
        if n~length = len then if .JavaNames~distance(name~upper, n~upper) = dist then out~append(n)
      end
    end
  end
  return out

