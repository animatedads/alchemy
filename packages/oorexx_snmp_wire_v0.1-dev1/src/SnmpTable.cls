/* SnmpTable.cls - a view for SnmpAgentWire: OIDs and their values, in the order of SNMP.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Two ways to use it: put values into it and change them, or make a subclass with fill(), which puts all values anew when they are older than maxAge. */
::requires "SnmpWire.cls"
::class SnmpTable public
::attribute maxAge                         /* seconds; 0: fill() is asked once, and again after forget() */
::method init
  expose values order names stale filledAt writers
  values = .directory~new; writers = .directory~new; order = .array~new; names = .directory~new; stale = .true; filledAt = 0; self~maxAge = 0
::method fill                              /* for a subclass */
  return
::method put                               /* put(oid, type, value) */
  expose values stale
  use strict arg oid, type, value = ""
  values[oid] = .SnmpValue~new(type, value); stale = .true
::method remove
  expose values stale
  use strict arg oid
  values~remove(oid); stale = .true
::method writable                          /* judge(oid, value) -> "" or the name of an error, and write(oid, value) of this object are asked at a SET */
  expose writers
  use strict arg oid, object
  writers[oid] = object
::method forget
  expose filledAt
  filledAt = 0
::method fresh private
  expose values order names stale filledAt
  numeric digits 20; now = time("F")
  if filledAt = 0 | self~maxAge > 0 & now - filledAt > self~maxAge * 1000000 then do; if self~class \== .SnmpTable then do; values = .directory~new; stale = .true; end; self~fill; filledAt = now; end
  if \stale then return; numeric digits 9
  order = .array~new; names = .directory~new; do o over values~allIndexes; k = .SnmpBer~sortKey(o); order~append(k); names[k] = o; end; order~sort; stale = .false
::method get
  expose values
  use strict arg oid
  self~fresh; return values[oid]
::method next                              /* the first OID behind this one, or .nil */
  expose order names
  use strict arg oid
  self~fresh; k = .SnmpBer~sortKey(oid); low = 1; high = order~items + 1; do while low < high; m = (low + high) % 2; if order[m] >> k then high = m; else low = m + 1; end
  if low > order~items then return .nil; return names[order[low]]
::method knows                             /* a value of the same object is here: its OID differs in the last part only.  An index of several parts wants a method of its own */
  expose values
  use strict arg oid
  self~fresh; base = oid~left(oid~lastPos(".")); if base == "" then return .false; n = self~next(base~strip("T", ".")); if n == .nil then return .false; return n~abbrev(base)
::method set
  expose writers
  use strict arg oid, value, really
  w = writers[oid]; if w == .nil then do; if self~get(oid) == .nil then return "noCreation"; return "notWritable"; end
  if really then do; w~write(oid, value); self~forget; return ""; end; return w~judge(oid, value)
