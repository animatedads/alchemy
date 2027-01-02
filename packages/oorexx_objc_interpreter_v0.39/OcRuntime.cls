/* OcRuntime.cls -- values, cells, objects and classes of a running program.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 */
::requires "OcLex.cls"
::options digits 60

/* a value: its C type and what it is. Numbers are ooRexx numbers; objects
   are OcObject, OcClass or .nil; pointers OcPtr or .nil; structs OcStruct */
::class OcV public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute t unguarded
::attribute v unguarded
::method init unguarded
  expose t v
  use strict arg t, v

/* a place a value lives in */
::class OcCell public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute t unguarded
::attribute v unguarded
::attribute set unguarded          /* has it ever been given a value? */
::attribute alive unguarded
::attribute weak unguarded
::attribute owned unguarded        /* does this cell keep its object? */
::attribute shared unguarded       /* __block */
::attribute unsafe unguarded       /* __unsafe_unretained: a block does not keep it either */
::attribute const unguarded
::attribute siblings unguarded     /* the other members of a union */
::attribute holds unguarded        /* scopes and blocks that keep the cell */
::attribute name unguarded
::attribute home unguarded         /* the object it is an ivar of */
::attribute lastW unguarded        /* last write: task, its clock, line */
::attribute reads unguarded        /* reads since then, by task: clock, line */
::attribute bits unguarded         /* of a bit field, or 0 */
::attribute shown unguarded        /* as the journal had it last, and for which value */
::attribute shownV unguarded
::attribute home2 unguarded        /* in a union: its bytes, and where */
::attribute within unguarded       /* the array or struct it is a part of, and which part */
::attribute nth unguarded
::method init unguarded
  expose t v set alive weak owned shared unsafe const holds name home lastW reads siblings bits home2 shown shownV within nth
  use strict arg t, name
  within = .nil; nth = 1
  shown = .nil; shownV = .nil
  siblings = .nil; bits = 0; home2 = .nil
  v = .nil; set = .false; alive = .true; weak = .false; owned = .false; shared = .false; unsafe = .false; const = .false; holds = 1; home = .nil; lastW = .nil; reads = .nil

/* the cells of an array: the type of one, and the cell whose value it is */
::class OcRun public subclass Array
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute of unguarded
::attribute owner unguarded
::method make class unguarded
  use strict arg of
  r = self~new; r~of = of; return r
::method init unguarded
  expose of owner
  of = ""; owner = .nil; self~init:super

/* a pointer into a run of cells */
::class OcPtr public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute cells get unguarded
::attribute at get unguarded
::method init unguarded
  expose cells at
  use strict arg cells, at

::class OcStruct public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute name get unguarded
::attribute order get unguarded
::attribute cells get unguarded
::attribute owner unguarded          /* the cell whose value it is */
::attribute pool unguarded           /* a union: its bytes, which are known, its leaves with their places */
::attribute pad unguarded            /* the bytes between the fields: .nil unknown, else those that are not 0 */
::method init unguarded
  expose name order cells owner pad pool
  use strict arg name
  owner = .nil; pad = .nil; pool = .nil
  order = .array~new; cells = .directory~new
::method add unguarded
  expose order cells
  use strict arg cell
  order~append(cell~name); cells[cell~name] = cell

::class OcTied public                    /* associated objects, in the order they came: a table would give them in the order of their addresses, another in every run */
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::method init unguarded
  expose keys values
  keys = .array~new; values = .array~new
::method place private unguarded
  expose keys
  use strict arg k
  do i = 1 to keys~items; if keys[i] == k then return i; end; return 0
::method hasIndex unguarded
  use strict arg k
  return self~place(k) > 0
::method "[]" unguarded
  expose values
  use strict arg k
  i = self~place(k); if i = 0 then return .nil; return values[i]
::method "[]=" unguarded
  expose keys values
  use strict arg v, k
  i = self~place(k); if i = 0 then do; keys~append(k); values~append(v); end; else values[i] = v
::method remove unguarded
  expose keys values
  use strict arg k
  i = self~place(k); if i = 0 then return .nil; v = values[i]; keys~delete(i); values~delete(i); return v
::method allItems unguarded
  expose values
  return values~copy
::class OcObject public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute cls unguarded
::attribute rc unguarded           /* -1: never freed (a literal, NSNull) */
::attribute dead unguarded
::attribute dying unguarded
::attribute ivars unguarded
::attribute data unguarded
::attribute mut unguarded          /* changes made, for a loop to notice */
::attribute weakCells unguarded
::attribute line unguarded
::attribute id unguarded
::attribute tied unguarded         /* associated objects: key -> object, kept? */
::attribute heldBefore unguarded   /* an array: its items and the journal's words for them */
::attribute watchers unguarded     /* key-value observers */
::attribute guard unguarded        /* stands for the contents, when tasks share them */
::attribute loans unguarded        /* NSData: pointers to its bytes: kind, length, run, cells */
::attribute extra unguarded        /* .nil, or what a calendar date knows beside its time */
::attribute counts unguarded       /* its retains and releases: step, line, what, count */
::method init unguarded
  expose cls rc dead dying ivars data mut weakCells line id tied watchers guard counts heldBefore loans extra
  use strict arg cls, line, id
  loans = .nil; extra = .nil
  heldBefore = .nil
  rc = 1; dead = .false; dying = .false; ivars = .directory~new; data = .nil; mut = 0; weakCells = .array~new; tied = .nil; watchers = .nil; guard = .nil; counts = .nil

::class OcClass public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute name unguarded
::attribute up unguarded
::attribute builtin unguarded
::attribute imeth unguarded
::attribute cmeth unguarded
::attribute islots unguarded         /* the method list as a real runtime has it: arrays of table, name; what a category replaced has a table of its own */
::attribute cslots unguarded
::attribute ivars unguarded        /* arrays of name, type, attributes, owned, weak */
::attribute props unguarded
::attribute protocols unguarded
::attribute started unguarded
::attribute direct unguarded         /* the protocols it names itself, in order */
::attribute rootAt unguarded         /* where the properties of the protocol NSObject stand in its list */
::attribute gate unguarded           /* +initialize of the program: who carries it out, or .nil, and what he had seen */
::attribute tied unguarded           /* what objc_setAssociatedObject gave it */
::attribute meta unguarded           /* the class of this class, once it was asked for */
::method init unguarded
  expose islots cslots direct rootAt meta gate tied name up builtin imeth cmeth ivars props protocols started
  use strict arg name, up, builtin; islots = .array~new; cslots = .array~new
  imeth = .directory~new; cmeth = .directory~new; ivars = .array~new; props = .directory~new; protocols = .set~new; started = .false; meta = .nil; direct = .array~new; rootAt = 0; tied = .nil; gate = .nil
::method under unguarded
  use strict arg other
  c = self
  do while c \== .nil
    if c == other then return .true
    c = c~up
  end
  return .false

/* the class of a class: its instance methods are the class methods */
::class OcMeta public subclass OcClass
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute of unguarded
::method make class unguarded
  use strict arg c
  if c~isA(.OcMeta) then do; do while c~of~up \== .nil; c = c~up; end; return c; end      /* that of a metaclass: the root's */
  if c~meta \== .nil then return c~meta
  up = c; if c~up \== .nil then up = self~make(c~up)
  m = self~new(c~name, up, c~builtin); m~of = c; m~imeth = c~cmeth; m~islots = c~cslots; m~started = .true; c~meta = m
  return m

/* what a block took with it */
::class OcBlock public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute node unguarded
::attribute cells unguarded
::attribute defCls unguarded
::attribute stack unguarded            /* without ARC: "literal" while it stands on the stack and keeps nothing, "copied" while somebody has a copy, "" when it is of the heap for good */
::attribute wants unguarded            /* the cells that a copy keeps */
::attribute home unguarded             /* the pool that ends the literal */
::method init unguarded
  expose node cells defCls stack wants home
  use strict arg node, defCls
  cells = .directory~new; stack = ""; wants = .array~new; home = .nil

/* IEEE 754 doubles in exact decimal: every result is rounded to 53 bits, so
   0.1 + 0.2 is not 0.3 here either */
::class OcFloat public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::method init class unguarded
  expose two
  two = .directory~new
  forward class (super)

::method power class private unguarded
  expose two
  use strict arg n
  numeric digits 1100
  if \two~hasIndex(n) then do
    if n >= 0 then two[n] = 2 ** n
    else two[n] = 1 / (2 ** (-n))
  end
  return two[n]

::method round class unguarded
  use strict arg x, bits = 53
  if wordpos(x, "INF -INF NAN -0") > 0 then return x
  /* ordinary numbers need fewer digits: every product and every power of two
     below is still exact with these */
  size = 420; l = x~length
  if l < 130 then do
    numeric digits 160; z = abs(x)
    if z >= 0.00001 & z < 10000000000000000 then do
      size = max(100, l + 40)
      if z~datatype("W") then if z <= 9007199254740992 then if bits = 53 | z <= 16777216 then do; if x~verify(".Ee", "M") = 0 then return x + 0; return x % 1; end        /* a whole number that fits */
    end
  end
  numeric digits size
  if x = 0 then return 0
  s = ""; if x < 0 then do; s = "-"; numeric digits 1100; x = -x; numeric digits size; end      /* all its digits */
  numeric form scientific
  parse value format(x, 1, 17, , 0) with m "E" e
  if e == "" then e = 0
  n = trunc(e * 3.321928094887362 + 0.0000001) - (e < 0)
  if abs(n) > 1200 then do; if n > 0 then return s"INF"; if s == "" then return 0; return "-0"; end
  if abs(n) > 340 then numeric digits 1100
  do while self~power(n + 1) <= x; n = n + 1; end
  do while self~power(n) > x; n = n - 1; end
  top = 1023; if bits = 24 then top = 127
  if n > top then return s"INF"
  u = max(n - bits + 1, 2 - top - bits)                     /* the smallest numbers have fewer bits */
  q = x / self~power(u); w = q % 1; r = q - w
  if r > 0.5 | (r = 0.5 & w // 2 = 1) then w = w + 1
  if w = 0 then do; if s == "" then return 0; return "-0"; end
  y = w * self~power(u); if bits + n > top then if y >= self~power(top + 1) then return s"INF"
  if y~pos("E") > 0 then y = format(y, , , 0)
  if y~pos(".") > 0 then y = y~strip("T", "0")~strip("T", ".")
  return s || y

/* %.nf of an exact decimal, halves to even as C libraries do */
::method named class unguarded                    /* inf, nan, or "" */
  use strict arg x
  p = wordpos(x, "INF -INF NAN"); if p = 0 then return ""
  return word("inf -inf nan", p)
::method fixed class unguarded
  use strict arg x, places
  if self~named(x) \== "" then return self~named(x)
  numeric digits 1100; if x == "-0" then return "-"self~fixed(0, places)
  s = ""; if x < 0 then do; s = "-"; x = -x; end
  k = 10 ** places; q = x * k; w = q % 1; r = q - w
  if r > 0.5 | (r = 0.5 & w // 2 = 1) then w = w + 1
  if places = 0 then return s || w
  w = w~right(max(places + 1, w~length), "0")
  return s || w~left(w~length - places) || "." || w~right(places)

/* %e with p places: digits, exponent */
::method scientific class unguarded
  use strict arg x, places
  if self~named(x) \== "" then return self~named(x)
  numeric digits 1100; if x == "-0" then return "-"self~scientific(0, places)
  if x = 0 then return self~fixed(0, places) || "e+00"
  s = ""; if x < 0 then do; s = "-"; x = -x; end
  e = self~exponent(x)
  m = self~fixed(x * 10 ** (-e), places)
  if m >= 10 then do; e = e + 1; m = self~fixed(x * 10 ** (-e), places); end
  sign = "+"; if e < 0 then sign = "-"
  return s || m || "e" || sign || abs(e)~right(max(2, abs(e)~length), "0")

::method exponent class private unguarded
  use strict arg x
  numeric digits 1100
  if x >= 1 then return (x % 1)~length - 1
  f = x~string
  if f~pos("E") > 0 then f = format(x, , , 0)
  parse var f "." d
  return -d~verify("0")

/* %g */
::method general class unguarded
  use strict arg x, p = 6, keep = .false
  if self~named(x) \== "" then return self~named(x)
  numeric digits 1100; if x == "-0" then return "-"self~general(0, p, keep)
  if x = 0 then return "0"
  if p = 0 then p = 1
  t = self~scientific(x, p - 1)
  parse var t m "e" e
  if e < -4 | e >= p then do
    if m~pos(".") > 0 & \keep then m = m~strip("T", "0")~strip("T", ".")
    return m || "e" || e
  end
  f = self~fixed(x, p - 1 - e)
  if f~pos(".") > 0 & \keep then f = f~strip("T", "0")~strip("T", ".")
  return f

/* the shortest text that reads back as the same number */
::method shortest class unguarded                          /* a journal asks for the same few numbers at every step */
  expose told
  use strict arg x, bits = 53
  if \var("told") then told = .directory~new
  t = told[bits x]; if t \== .nil then return t
  t = self~shortText(x, bits); if told~items > 5000 then told = .directory~new; told[bits x] = t; return t
::method shortText class private unguarded
  use strict arg x, bits
  if self~named(x) \== "" then return self~named(x)
  if x == "-0" then return x
  if x~verify(".Ee", "M") = 0 then if x~datatype("W") & x~length < 7 then return x + 0
  numeric digits 1100
  /* 15 digits are always kept by a double, 6 by a float: so if they give it
     back, no shorter text can be another one */
  first = 1; if abs(x) > 1E-280 then do; first = 15; if bits = 24 then first = 6; if bits = 24 & abs(x) < 1E-35 then first = 1; end
  do p = first to 17
    t = self~general(x, p)
    if self~round(t~upper, bits) = x then return t
  end
  return t

/* what the whole-number types hold */
::class OcInt public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::constant ranges "bool=0:1 char=-128:127 uchar=0:255 short=-32768:32767 ushort=0:65535 int=-2147483648:2147483647 uint=0:4294967295 long=-9223372036854775808:9223372036854775807 ulong=0:18446744073709551615 int128=-170141183460469231731687303715884105728:170141183460469231731687303715884105727 uint128=0:340282366920938463463374607431768211455"

::method range class unguarded
  expose table
  use strict arg t
  if \var("table") then do
    table = .directory~new
    do w over self~ranges~makeArray(" "); parse var w n "=" lo ":" hi; table[n] = .array~of(lo, hi); end
  end
  return table[t]

/* a function, or a method as an IMP, held in a variable */
::class OcFn public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute kind get unguarded     /* FUNCTION METHOD BLOCK SEND */
::attribute def get unguarded      /* OcDef, or the block object */
::attribute cls get unguarded
::method init unguarded
  expose kind def cls
  use strict arg kind, def, cls = .nil

/* one line of execution under GCD: main, or a block handed to a queue */
::class OcTask public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute id get unguarded
::attribute clock unguarded
::attribute block unguarded
::attribute queue unguarded
::attribute group unguarded
::attribute line unguarded
::attribute at unguarded           /* for dispatch_after */
::method init unguarded
  expose id clock block queue group line at inside
  use strict arg id, clock, line
  block = .nil; queue = .nil; group = .nil; at = 0; inside = .array~new
::attribute inside get unguarded   /* the queues whose blocks it carries out itself, dispatch_sync: the innermost last */

/* a queue, a group, a semaphore or a lock */
::class OcQueue public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-29"
::attribute label unguarded
::attribute serial unguarded
::attribute busy unguarded
::attribute clock unguarded
::attribute count unguarded        /* group: entered; semaphore: its value; lock: depth */
::attribute after unguarded        /* group: what dispatch_group_notify left */
::attribute owner unguarded
::attribute target unguarded       /* the queue that its blocks go through, or .nil */
::attribute held unguarded         /* how many times it was suspended */
::method init unguarded
  expose label serial busy clock count after owner held target
  use strict arg label, serial, count = 0
  held = 0; target = .nil
  busy = .false; clock = .directory~new; after = .array~new; owner = .nil
