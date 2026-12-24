/* OcRuntime.cls -- values, cells, objects and classes of a running program.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 */
::requires "OcLex.cls"
::options digits 60

/* a value: its C type and what it is. Numbers are ooRexx numbers; objects
   are OcObject, OcClass or .nil; pointers OcPtr or .nil; structs OcStruct */
::class OcV public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute t
::attribute v
::method init
  expose t v
  use strict arg t, v

/* a place a value lives in */
::class OcCell public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute t
::attribute v
::attribute set          /* has it ever been given a value? */
::attribute alive
::attribute weak
::attribute owned        /* does this cell keep its object? */
::attribute shared       /* __block */
::attribute const
::attribute siblings     /* the other members of a union */
::attribute holds        /* scopes and blocks that keep the cell */
::attribute name
::attribute home         /* the object it is an ivar of */
::attribute lastW        /* last write: task, its clock, line */
::attribute reads        /* reads since then, by task: clock, line */
::method init
  expose t v set alive weak owned shared const holds name home lastW reads siblings
  use strict arg t, name
  siblings = .nil
  v = .nil; set = .false; alive = .true; weak = .false; owned = .false; shared = .false; const = .false; holds = 1; home = .nil; lastW = .nil; reads = .nil

/* a pointer into a run of cells */
::class OcPtr public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute cells get
::attribute at get
::method init
  expose cells at
  use strict arg cells, at

::class OcStruct public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute name get
::attribute order get
::attribute cells get
::method init
  expose name order cells
  use strict arg name
  order = .array~new; cells = .directory~new
::method add
  expose order cells
  use strict arg cell
  order~append(cell~name); cells[cell~name] = cell

::class OcObject public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute cls
::attribute rc           /* -1: never freed (a literal, NSNull) */
::attribute dead
::attribute dying
::attribute ivars
::attribute data
::attribute mut          /* changes made, for a loop to notice */
::attribute weakCells
::attribute line
::attribute id
::attribute tied         /* associated objects: key -> object, kept? */
::attribute watchers     /* key-value observers */
::attribute guard        /* stands for the contents, when tasks share them */
::attribute counts       /* its retains and releases: step, line, what, count */
::method init
  expose cls rc dead dying ivars data mut weakCells line id tied watchers guard counts
  use strict arg cls, line, id
  rc = 1; dead = .false; dying = .false; ivars = .directory~new; data = .nil; mut = 0; weakCells = .array~new; tied = .nil; watchers = .nil; guard = .nil; counts = .nil

::class OcClass public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute name
::attribute up
::attribute builtin
::attribute imeth
::attribute cmeth
::attribute ivars        /* arrays of name, type, attributes, owned, weak */
::attribute props
::attribute protocols
::attribute started
::method init
  expose name up builtin imeth cmeth ivars props protocols started
  use strict arg name, up, builtin
  imeth = .directory~new; cmeth = .directory~new; ivars = .array~new; props = .directory~new; protocols = .set~new; started = .false
::method under
  use strict arg other
  c = self
  do while c \== .nil
    if c == other then return .true
    c = c~up
  end
  return .false

/* what a block took with it */
::class OcBlock public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute node
::attribute cells
::attribute defCls
::method init
  expose node cells defCls
  use strict arg node, defCls
  cells = .directory~new

/* IEEE 754 doubles in exact decimal: every result is rounded to 53 bits, so
   0.1 + 0.2 is not 0.3 here either */
::class OcFloat public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::method init class
  expose two
  two = .directory~new
  forward class (super)

::method power class private
  expose two
  use strict arg n
  numeric digits 420
  if \two~hasIndex(n) then do
    if n >= 0 then two[n] = 2 ** n
    else two[n] = 1 / (2 ** (-n))
  end
  return two[n]

::method round class
  use strict arg x, bits = 53
  numeric digits 420
  if x = 0 then return 0
  s = ""; if x < 0 then do; s = "-"; x = -x; end
  numeric form scientific
  parse value format(x, 1, 17, , 0) with m "E" e
  if e == "" then e = 0
  n = trunc(e * 3.321928094887362 + 0.0000001) - (e < 0)
  if abs(n) > 340 then raise syntax 98.900 array("OCRANGE")
  do while self~power(n + 1) <= x; n = n + 1; end
  do while self~power(n) > x; n = n - 1; end
  top = 1023; if bits = 24 then top = 127
  if n > top | n < 1 - top then raise syntax 98.900 array("OCRANGE")
  u = n - bits + 1
  q = x / self~power(u); w = q % 1; r = q - w
  if r > 0.5 | (r = 0.5 & w // 2 = 1) then w = w + 1
  y = w * self~power(u)
  if y~pos("E") > 0 then y = format(y, , , 0)
  if y~pos(".") > 0 then y = y~strip("T", "0")~strip("T", ".")
  return s || y

/* %.nf of an exact decimal, halves to even as C libraries do */
::method fixed class
  use strict arg x, places
  numeric digits 420
  s = ""; if x < 0 then do; s = "-"; x = -x; end
  k = 10 ** places; q = x * k; w = q % 1; r = q - w
  if r > 0.5 | (r = 0.5 & w // 2 = 1) then w = w + 1
  if places = 0 then return s || w
  w = w~right(max(places + 1, w~length), "0")
  return s || w~left(w~length - places) || "." || w~right(places)

/* %e with p places: digits, exponent */
::method scientific class
  use strict arg x, places
  numeric digits 420
  if x = 0 then return self~fixed(0, places) || "e+00"
  s = ""; if x < 0 then do; s = "-"; x = -x; end
  e = self~exponent(x)
  m = self~fixed(x * 10 ** (-e), places)
  if m >= 10 then do; e = e + 1; m = self~fixed(x * 10 ** (-e), places); end
  sign = "+"; if e < 0 then sign = "-"
  return s || m || "e" || sign || abs(e)~right(max(2, abs(e)~length), "0")

::method exponent class private
  use strict arg x
  numeric digits 420
  if x >= 1 then return (x % 1)~length - 1
  f = x~string
  if f~pos("E") > 0 then f = format(x, , , 0)
  parse var f "." d
  return -d~verify("0")

/* %g */
::method general class
  use strict arg x, p = 6, keep = .false
  numeric digits 420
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
::method shortest class
  use strict arg x, bits = 53
  numeric digits 420
  do p = 1 to 17
    t = self~general(x, p)
    if self~round(t~upper, bits) = x then return t
  end
  return t

/* what the whole-number types hold */
::class OcInt public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::constant ranges "bool=0:1 char=-128:127 uchar=0:255 short=-32768:32767 ushort=0:65535 int=-2147483648:2147483647 uint=0:4294967295 long=-9223372036854775808:9223372036854775807 ulong=0:18446744073709551615"

::method range class
  expose table
  use strict arg t
  if \var("table") then do
    table = .directory~new
    do w over self~ranges~makeArray(" "); parse var w n "=" lo ":" hi; table[n] = .array~of(lo, hi); end
  end
  return table[t]

/* a function, or a method as an IMP, held in a variable */
::class OcFn public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute kind get     /* FUNCTION METHOD BLOCK SEND */
::attribute def get      /* OcDef, or the block object */
::attribute cls get
::method init
  expose kind def cls
  use strict arg kind, def, cls = .nil

/* one line of execution under GCD: main, or a block handed to a queue */
::class OcTask public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute id get
::attribute clock
::attribute block
::attribute queue
::attribute group
::attribute line
::attribute at           /* for dispatch_after */
::method init
  expose id clock block queue group line at
  use strict arg id, clock, line
  block = .nil; queue = .nil; group = .nil; at = 0

/* a queue, a group, a semaphore or a lock */
::class OcQueue public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute label
::attribute serial
::attribute busy
::attribute clock
::attribute count        /* group: entered; semaphore: its value; lock: depth */
::attribute after        /* group: what dispatch_group_notify left */
::attribute owner
::method init
  expose label serial busy clock count after owner
  use strict arg label, serial, count = 0
  busy = .false; clock = .directory~new; after = .array~new; owner = .nil
