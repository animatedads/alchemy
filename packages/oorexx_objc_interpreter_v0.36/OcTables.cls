/* OcTables.cls -- map and hash tables of C: NSCreateMapTable, NSMapInsert, NSCreateHashTable and their like. Keys and
 *  values are pointers or numbers in the clothes of pointers, and functions say how they are compared, kept and let go.
 *  A table made so has its rows in o~data["c"], in the order they came; a table made by a method keeps its own way
 *  (OcLib), and the functions here go through its methods.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-29. */
::requires "OcOld.cls"
::options digits 60

::class OcTables public subclass OcOld
::constant module_version "0.36"
::constant module_lastChanged "2026-12-29"
::constant tableNames "NSCreateMapTable=3 NSCreateMapTableWithZone=4 NSCopyMapTableWithZone=2 NSFreeMapTable=1 NSResetMapTable=1 NSCompareMapTables=2 NSCountMapTable=1 NSMapMember=4 NSMapGet=2 NSMapInsert=3 NSMapInsertKnownAbsent=3 NSMapInsertIfAbsent=3 NSMapRemove=2 NSEnumerateMapTable=1 NSNextMapEnumeratorPair=3 NSEndMapTableEnumeration=1 NSAllMapTableKeys=1 NSAllMapTableValues=1 NSStringFromMapTable=1 NSCreateHashTable=2 NSCreateHashTableWithZone=3 NSCopyHashTableWithZone=2 NSFreeHashTable=1 NSResetHashTable=1 NSCompareHashTables=2 NSCountHashTable=1 NSHashGet=2 NSHashInsert=2 NSHashInsertKnownAbsent=2 NSHashInsertIfAbsent=2 NSHashRemove=2 NSEnumerateHashTable=1 NSNextHashEnumeratorItem=1 NSEndHashTableEnumeration=1 NSAllHashTableObjects=1 NSStringFromHashTable=1 _ocHash=2 _ocEqual=3 _ocRetain=2 _ocRelease=2 _ocDescribe=2 _ocFree=2"
::method clibCount unguarded
  expose mine
  use strict arg w
  if \var("mine") then do; mine = .stringTable~new; do x over self~tableNames~makeArray(" "); parse var x n "=" c; mine[n] = c; end; end
  if mine~hasIndex(w) then return mine[w]; return self~clibCount:super(w)

/* ---- how things are kept: NSObjectMapKeyCallBacks and its brothers ---- */
::method moreConstant unguarded
  expose kinds
  use strict arg w
  k = ""; do t over .array~of("MapKey", "MapValue", "Hash"); if w~right(t~length + 9) == t"CallBacks" & w~left(2) == "NS" then do; k = t; leave; end; end
  if k == "" then return self~moreConstant:super(w); how = w~substr(3, w~length - 11 - k~length)
  if wordpos(how, "Object NonRetainedObject Integer Int NonOwnedPointer NonOwnedPointerOrNull OwnedPointer PointerToStruct") = 0 then return self~moreConstant:super(w)
  if how == "PointerToStruct" then self~refuse("NOT_HERE", w)
  if \var("kinds") then kinds = .directory~new; if \kinds~hasIndex(w) then kinds[w] = self~kindMade(k, how); return .OcV~new(self~kindType(k), kinds[w])
::method kindType private unguarded
  use strict arg k
  return "{NS" || word("MapTableKey MapTableValue HashTable", wordpos(k, "MapKey MapValue Hash")) || "CallBacks}"
::method kindMade private unguarded
  use strict arg k, how
  s = self~newStruct(self~kindType(k), .true); if how~right(6) == "Object" then do
    if k \== "MapValue" then do; self~kindField(s, "hash", "_ocHash"); self~kindField(s, "isEqual", "_ocEqual"); end
    if how == "Object" then do; self~kindField(s, "retain", "_ocRetain"); self~kindField(s, "release", "_ocRelease"); end; self~kindField(s, "describe", "_ocDescribe")
  end
  if how == "OwnedPointer" then self~kindField(s, "release", "_ocFree"); return s
::method kindField private unguarded
  use strict arg s, f, n
  c = s~cells[f]; c~v = .OcFn~new("LIBRARY", n); c~set = .true
::method asObject private unguarded                       /* what stands behind a void * has to be an object here */
  use strict arg x, who
  if x~v == .nil then return .nil; if \x~v~isA(.OcObject) & \x~v~isA(.OcClass) then self~refuse("TYPE", who "is given something that is no object: these callbacks are for objects"); if x~v~isA(.OcObject) then self~living(x~v); return x~v
::method u__ocHash private unguarded
  use strict arg a
  return self~send(.OcV~new("@", self~asObject(a[2], "a table")), "hash", .array~new)
::method u__ocEqual private unguarded
  use strict arg a
  x = self~asObject(a[2], "a table"); y = self~asObject(a[3], "a table"); if x == .nil | y == .nil then return self~bool(x == y); return self~bool(self~same(x, y))
::method u__ocRetain private unguarded
  use strict arg a
  x = self~asObject(a[2], "a table"); if x~isA(.OcObject) then self~keep(x); return self~void
::method u__ocRelease private unguarded
  use strict arg a
  if a[2]~v~isA(.OcObject) then self~drop(a[2]~v); return self~void
::method u__ocDescribe private unguarded
  use strict arg a
  x = self~asObject(a[2], "a table"); if x == .nil then return self~ns("(null)"); return self~send(.OcV~new("@", x), "description", .array~new)
::method u__ocFree private unguarded
  use strict arg a
  if a[2]~v \== .nil then self~callFn(.OcFn~new("LIBRARY", "free"), .array~of(a[2])); return self~void

/* ---- the rows ---- */
::method ofC private unguarded
  use strict arg o
  if \o~data~isA(.directory) then return .false; return o~data~hasIndex("c")
::method tableAt private unguarded                        /* the table a function is given */
  use strict arg x, who
  if x~v == .nil then self~refuse("NULL_POINTER", who "is given a table that is NULL"); if \x~v~isA(.OcObject) then self~refuse("TYPE", who "is given something that is no table"); self~living(x~v)
  if wordpos(x~v~cls~name, "NSMapTable NSHashTable") = 0 then self~refuse("TYPE", who "is given" self~article(x~v~cls~name)); return x~v
::method tableNew private unguarded
  use strict arg cls, keys, vals, weak = .false
  o = self~create(cls); if self~arc then self~fresh(o); d = .directory~new; d["c"] = .array~new; d["ck"] = keys; d["cv"] = vals; d["cw"] = weak; o~data = d; return o
::method kindOfArg private unguarded                      /* the callbacks are given by value: the table has its own copy */
  use strict arg x, t
  if x~t \== t then self~refuse("TYPE", "a table is made with" self~words(x~t) "where" self~words(t) "is wanted"); return self~copyStruct(x~v)
::method doing private unguarded                          /* the function in a field, or .nil */
  use strict arg s, f
  if s == .nil then return .nil; c = s~cells[f]; if c == .nil then return .nil; if \c~set then return .nil; return c~v
::method told2 private unguarded                          /* retain and release */
  use strict arg o, s, f, x
  g = self~doing(s, f); if g \== .nil then self~callFn(g, .array~of(.OcV~new("@", o), .OcV~new("^void", x)))
::method valueIn private unguarded
  use strict arg r
  if r[2]~isA(.OcCell) then return r[2]~v; return r[2]
::method rowOf private unguarded                          /* 0: not there */
  use strict arg o, x
  d = o~data; l = d["c"]; if d["cw"] then do i = l~items to 1 by -1; if l[i][2]~v == .nil then self~rowGone(o, i); end
  g = self~doing(d["ck"], "isEqual"); if g == .nil then a = self~addressOf(x)
  do i = 1 to l~items
    if g == .nil then do; if self~addressOf(l[i][1]) = a then return i; end
    else if self~truth(self~callFn(g, .array~of(.OcV~new("@", o), .OcV~new("^void", l[i][1]), .OcV~new("^void", x)))) then return i
  end
  return 0
::method rowGone private unguarded
  use strict arg o, i
  d = o~data; r = d["c"][i]; d["c"]~delete(i); self~markTouched(o); self~told2(o, d["ck"], "release", r[1]); if r[2]~isA(.OcCell) then self~letGo2(r[2]); else if d["cv"] \== .nil then self~told2(o, d["cv"], "release", r[2])
::method letGo2 private unguarded                         /* a weak place is given up */
  use strict arg c
  v = c~v; if v~isA(.OcObject) then do i = v~weakCells~items to 1 by -1; if v~weakCells[i] == c then v~weakCells~delete(i); end; c~v = .nil
::method weakPlace private unguarded
  use strict arg x
  c = .OcCell~new("@", "an entry"); c~v = .nil; c~set = .true; c~weak = .true; c~owned = .false; self~store(c, .OcV~new("@", x)); return c
::method rowPut private unguarded
  use strict arg o, k, v, who
  d = o~data; m = self~doing(d["ck"], "notAKeyMarker"); if m \== .nil then if self~addressOf(m) = self~addressOf(k) then self~throwNew("NSInvalidArgumentException", "***" who || ": attempt to insert notAKeyMarker")
  i = self~rowOf(o, k)
  if i > 0 then do
    r = d["c"][i]; if d["cw"] then do; self~letGo2(r[2]); r[2] = self~weakPlace(v); return; end
    if d["cv"] == .nil then do; if self~addressOf(r[1]) \= self~addressOf(k) then do; self~told2(o, d["ck"], "retain", k); old = r[1]; r[1] = k; self~markTouched(o); self~told2(o, d["ck"], "release", old); end; return; end
    self~told2(o, d["cv"], "retain", v); old = r[2]; r[2] = v; self~markTouched(o); self~told2(o, d["cv"], "release", old); return
  end
  self~told2(o, d["ck"], "retain", k); if d["cw"] then v = self~weakPlace(v); else if d["cv"] \== .nil then self~told2(o, d["cv"], "retain", v)
  d["c"]~append(.array~of(k, v)); self~markTouched(o)
::method rowsGone private unguarded
  use strict arg o
  do while o~data["c"]~items > 0; self~rowGone(o, 1); end
::method finishing unguarded
  use strict arg o
  self~finishing:super(o); if wordpos(o~cls~name, "NSMapTable NSHashTable") > 0 then if self~ofC(o) then self~rowsGone(o)
::method moreEdges unguarded                              /* what it keeps, for those who look for leaks */
  use strict arg o, r
  if wordpos(o~cls~name, "NSMapTable NSHashTable") = 0 then return; if \self~ofC(o) then return
  d = o~data; do x over d["c"]; if self~doing(d["ck"], "retain") \== .nil then if x[1]~isA(.OcObject) then r~append(.array~of(x[1], "key")); if d["cv"] \== .nil then if self~doing(d["cv"], "retain") \== .nil then if x[2]~isA(.OcObject) then r~append(.array~of(x[2], "value")); end
::method inNoOrder private unguarded
  use strict arg o
  if o~data["c"]~items > 1 & \self~anyOrder then self~note("NO_ORDER", self~article(o~cls~name) "has no order: here its items come in the order they were put in, elsewhere they may not")
::method columnOf private unguarded                       /* the keys or the values, as objects */
  use strict arg o, j
  if \self~ofC(o) then return self~column(o, j); self~inNoOrder(o); l = .array~new
  do r over o~data["c"]~copy; x = r[1]; if j = 2 then x = self~valueIn(r); if x \== .nil then l~append(self~asObject(.OcV~new("^void", x), "NSAllMapTable.. or an enumerator")); end; return l
::method walk unguarded
  use strict arg o
  if wordpos(o~cls~name, "NSMapTable NSHashTable") > 0 then if self~ofC(o) then return self~columnOf(o, 1); return self~walk:super(o)

/* ---- methods sent to such a table ---- */
::method callNative unguarded
  use strict arg cls, sel, r, args, ofClass
  if ofClass | wordpos(cls, "NSMapTable NSHashTable") = 0 then return self~callNative:super(cls, sel, r, args, ofClass)
  o = r~v; if sel~left(8) == "initWith" & (sel~pos("initWithKeyOptions:") = 1 | sel~pos("initWithOptions:") = 1) then do
    n = args[1]~v; if n // 32 = 2 & wordpos(n - n // 256, "256 1280") > 0 then do                  /* numbers or bare pointers as keys */
      t = self~tableNew(cls, .nil, .nil); d = t~data; if self~arc then nop; o~data = d
      if cls == "NSMapTable" then do; v = args[2]~v // 32; d["cw"] = v = 5; if v = 0 then d["cv"] = self~moreConstant("NSObjectMapValueCallBacks")~v; else d["cv"] = self~moreConstant("NSNonOwnedPointerMapValueCallBacks")~v; end
      if \self~arc then do; t~data = .nil; self~drop(t); end; else t~data = .nil; return .OcV~new("@" || cls, o)
    end
    return self~callNative:super(cls, sel, r, args, ofClass)
  end
  if \self~ofC(o) then return self~callNative:super(cls, sel, r, args, ofClass)
  select case sel
    when "objectForKey:" then return .OcV~new("@", self~got2(o, args[1]~v))
    when "setObject:forKey:" then do; self~rowPut(o, args[2]~v, args[1]~v, "-[NSMapTable setObject:forKey:]"); return self~void; end
    when "removeObjectForKey:", "removeObject:" then do; i = self~rowOf(o, args[1]~v); if i > 0 then self~rowGone(o, i); return self~void; end
    when "addObject:" then do; self~rowPut(o, args[1]~v, .nil, "-[NSHashTable addObject:]"); return self~void; end
    when "containsObject:" then return self~bool(self~rowOf(o, args[1]~v) > 0)
    when "member:" then do; i = self~rowOf(o, args[1]~v); if i = 0 then return self~nilObject; return .OcV~new("@", o~data["c"][i][1]); end
    when "count" then return .OcV~new("ulong", o~data["c"]~items)
    when "removeAllObjects" then do; self~rowsGone(o); return self~void; end
    when "allObjects" then return self~arrayOf(self~columnOf(o, 1))
    when "keyEnumerator" then return self~send(self~arrayOf(self~columnOf(o, 1)), "objectEnumerator", .array~new)
    when "objectEnumerator" then return self~send(self~arrayOf(self~columnOf(o, 2 - (cls == "NSHashTable"))), "objectEnumerator", .array~new)
    when "description" then return self~ns(self~tableSaid(o))
    otherwise self~refuse("NOT_HERE", "-[" || cls sel || "] of a table that was made by a function of C")
  end
::method got2 private unguarded
  use strict arg o, k
  i = self~rowOf(o, k); if i = 0 then return .nil; return self~valueIn(o~data["c"][i])

/* ---- the functions ---- */
::method ptr2 private unguarded
  use strict arg x
  return .OcV~new("^void", x)
::method barePtr private unguarded                           /* an argument that is a void * */
  use strict arg x
  return self~convert(x, "^void")
::method u_NSCreateMapTable private unguarded
  use strict arg a
  return .OcV~new("@NSMapTable", self~tableNew("NSMapTable", self~kindOfArg(a[1], self~kindType("MapKey")), self~kindOfArg(a[2], self~kindType("MapValue"))))
::method u_NSCreateMapTableWithZone private unguarded
  use strict arg a
  return self~u_NSCreateMapTable(a)
::method u_NSCreateHashTable private unguarded
  use strict arg a
  return .OcV~new("@NSHashTable", self~tableNew("NSHashTable", self~kindOfArg(a[1], self~kindType("Hash")), .nil))
::method u_NSCreateHashTableWithZone private unguarded
  use strict arg a
  return self~u_NSCreateHashTable(a)
::method cTableCopy private unguarded
  use strict arg x, who
  o = self~tableAt(x, who); if \self~ofC(o) then return self~send(x, "copy", .array~new); d = o~data; n = self~tableNew(o~cls~name, d["ck"], d["cv"], d["cw"]); do r over d["c"]~copy; self~rowPut(n, r[1], self~valueIn(r), who); end; return .OcV~new("@" || o~cls~name, n)
::method u_NSCopyMapTableWithZone private unguarded
  use strict arg a
  return self~cTableCopy(a[1], "NSCopyMapTableWithZone")
::method u_NSCopyHashTableWithZone private unguarded
  use strict arg a
  return self~cTableCopy(a[1], "NSCopyHashTableWithZone")
::method tableFree private unguarded
  use strict arg x, who
  if x~v == .nil then return self~void; o = self~tableAt(x, who); if self~arc then return self~tableReset(x, who); self~drop(o); return self~void
::method tableReset private unguarded
  use strict arg x, who
  o = self~tableAt(x, who); if self~ofC(o) then self~rowsGone(o); else self~send(x, "removeAllObjects", .array~new); return self~void
::method u_NSFreeMapTable private unguarded
  use strict arg a
  return self~tableFree(a[1], "NSFreeMapTable")
::method u_NSFreeHashTable private unguarded
  use strict arg a
  return self~tableFree(a[1], "NSFreeHashTable")
::method u_NSResetMapTable private unguarded
  use strict arg a
  return self~tableReset(a[1], "NSResetMapTable")
::method u_NSResetHashTable private unguarded
  use strict arg a
  return self~tableReset(a[1], "NSResetHashTable")
::method tableCount private unguarded
  use strict arg x, who
  if x~v == .nil then return .OcV~new("ulong", 0); o = self~tableAt(x, who); return self~send(.OcV~new("@", o), "count", .array~new)
::method u_NSCountMapTable private unguarded
  use strict arg a
  return self~tableCount(a[1], "NSCountMapTable")
::method u_NSCountHashTable private unguarded
  use strict arg a
  return self~tableCount(a[1], "NSCountHashTable")
::method find2 private unguarded                           /* the row: key and value, or .nil */
  use strict arg x, k, who
  o = self~tableAt(x, who); k = self~barePtr(k)
  if self~ofC(o) then do; i = self~rowOf(o, k); if i = 0 then return .nil; r = o~data["c"][i]; return .array~of(r[1], self~valueIn(r)); end
  if k == .nil then return .nil; i = self~row(o, self~asObject(.OcV~new("^void", k), who)); if i = 0 then return .nil; r = o~data["cells"][i]; return .array~of(r[1]~v, r[2]~v)
::method u_NSMapGet private unguarded
  use strict arg a
  if a[1]~v == .nil then return self~ptr2(.nil); r = self~find2(a[1], a[2], "NSMapGet"); if r == .nil then return self~ptr2(.nil); return self~ptr2(r[2])
::method u_NSHashGet private unguarded
  use strict arg a
  if a[1]~v == .nil then return self~ptr2(.nil); r = self~find2(a[1], a[2], "NSHashGet"); if r == .nil then return self~ptr2(.nil); return self~ptr2(r[1])
::method u_NSMapMember private unguarded
  use strict arg a
  r = self~find2(a[1], a[2], "NSMapMember"); if r == .nil then return self~bool(.false)
  if \self~isNull(a[3]) then self~store(self~pointed(a[3]), self~ptr2(r[1])); if \self~isNull(a[4]) then self~store(self~pointed(a[4]), self~ptr2(r[2])); return self~bool(.true)
::method putRow private unguarded
  use strict arg x, k, v, who
  o = self~tableAt(x, who); k = self~barePtr(k); if v~isA(.OcV) then v = self~barePtr(v)
  if self~ofC(o) then self~rowPut(o, k, v, who); else if o~cls~name == "NSMapTable" then self~send(x, "setObject:forKey:", .array~of(.OcV~new("@", self~asObject(self~ptr2(v), who)), .OcV~new("@", self~asObject(self~ptr2(k), who)))); else self~send(x, "addObject:", .array~of(.OcV~new("@", self~asObject(self~ptr2(k), who))))
  return self~void
::method u_NSMapInsert private unguarded
  use strict arg a
  return self~putRow(a[1], a[2], a[3], "NSMapInsert")
::method u_NSHashInsert private unguarded
  use strict arg a
  return self~putRow(a[1], a[2], .nil, "NSHashInsert")
::method u_NSMapInsertKnownAbsent private unguarded
  use strict arg a
  if self~find2(a[1], a[2], "NSMapInsertKnownAbsent") \== .nil then self~throwNew("NSInvalidArgumentException", "NSMapInsertKnownAbsent(): key is already in the table"); return self~putRow(a[1], a[2], a[3], "NSMapInsertKnownAbsent")
::method u_NSHashInsertKnownAbsent private unguarded
  use strict arg a
  if self~find2(a[1], a[2], "NSHashInsertKnownAbsent") \== .nil then self~throwNew("NSInvalidArgumentException", "NSHashInsertKnownAbsent(): the element is already in the table"); return self~putRow(a[1], a[2], .nil, "NSHashInsertKnownAbsent")
::method u_NSMapInsertIfAbsent private unguarded
  use strict arg a
  r = self~find2(a[1], a[2], "NSMapInsertIfAbsent"); if r \== .nil then return self~ptr2(r[2]); self~putRow(a[1], a[2], a[3], "NSMapInsertIfAbsent"); return self~ptr2(.nil)
::method u_NSHashInsertIfAbsent private unguarded
  use strict arg a
  r = self~find2(a[1], a[2], "NSHashInsertIfAbsent"); if r \== .nil then return self~ptr2(r[1]); self~putRow(a[1], a[2], .nil, "NSHashInsertIfAbsent"); return self~ptr2(.nil)
::method outRow private unguarded
  use strict arg x, k, who
  if x~v == .nil then return self~void; o = self~tableAt(x, who); k = self~barePtr(k); if self~ofC(o) then do; i = self~rowOf(o, k); if i > 0 then self~rowGone(o, i); return self~void; end
  return self~send(x, word("removeObject: removeObjectForKey:", 1 + (o~cls~name == "NSMapTable")), .array~of(.OcV~new("@", self~asObject(self~ptr2(k), who))))
::method u_NSMapRemove private unguarded
  use strict arg a
  return self~outRow(a[1], a[2], "NSMapRemove")
::method u_NSHashRemove private unguarded
  use strict arg a
  return self~outRow(a[1], a[2], "NSHashRemove")
::method enumFrom private unguarded
  use strict arg x, t, who
  o = self~tableAt(x, who); if self~ofC(o) then self~inNoOrder(o); s = self~newStruct(t, .true); self~store(s~cells["_bs"], self~ptr2(o)); return .OcV~new(t, s)
::method enumNext private unguarded                       /* the next row, or .nil */
  use strict arg p, who
  if self~isNull(p) then self~refuse("NULL_POINTER", who "is given NULL"); f = self~pointed(p)~v~cells; o = self~load(f["_bs"])~v; if o == .nil then return .nil; self~living(o); i = self~load(f["_pi"])~v + 1; self~store(f["_pi"], .OcV~new("ulong", i))
  if self~ofC(o) then do; l = o~data["c"]; if i > l~items then return .nil; return .array~of(l[i][1], self~valueIn(l[i])); end
  l = o~data["cells"]; if i > l~items then return .nil; return .array~of(l[i][1]~v, l[i][2]~v)
::method enumOver private unguarded
  use strict arg p
  if self~isNull(p) then return self~void; self~store(self~pointed(p)~v~cells["_bs"], self~ptr2(.nil)); return self~void
::method u_NSEnumerateMapTable private unguarded
  use strict arg a
  return self~enumFrom(a[1], "{NSMapEnumerator}", "NSEnumerateMapTable")
::method u_NSEnumerateHashTable private unguarded
  use strict arg a
  return self~enumFrom(a[1], "{NSHashEnumerator}", "NSEnumerateHashTable")
::method u_NSNextMapEnumeratorPair private unguarded
  use strict arg a
  r = self~enumNext(a[1], "NSNextMapEnumeratorPair"); if r == .nil then return self~bool(.false); do i = 1 to 2; if \self~isNull(a[i + 1]) then self~store(self~pointed(a[i + 1]), self~ptr2(r[i])); end; return self~bool(.true)
::method u_NSNextHashEnumeratorItem private unguarded
  use strict arg a
  r = self~enumNext(a[1], "NSNextHashEnumeratorItem"); if r == .nil then return self~ptr2(.nil); return self~ptr2(r[1])
::method u_NSEndMapTableEnumeration private unguarded
  use strict arg a
  return self~enumOver(a[1])
::method u_NSEndHashTableEnumeration private unguarded
  use strict arg a
  return self~enumOver(a[1])
::method u_NSAllMapTableKeys private unguarded
  use strict arg a
  return self~arrayOf(self~columnOf(self~tableAt(a[1], "NSAllMapTableKeys"), 1))
::method u_NSAllMapTableValues private unguarded
  use strict arg a
  return self~arrayOf(self~columnOf(self~tableAt(a[1], "NSAllMapTableValues"), 2))
::method u_NSAllHashTableObjects private unguarded
  use strict arg a
  return self~arrayOf(self~columnOf(self~tableAt(a[1], "NSAllHashTableObjects"), 1))
::method saidBy private unguarded
  use strict arg o, s, x
  g = self~doing(s, "describe"); if g == .nil then return "0x" || self~addressOf(x)~d2x~lower~strip("L", 0); return self~text(self~callFn(g, .array~of(.OcV~new("@", o), self~ptr2(x)))~v)
::method tableSaid private unguarded
  use strict arg o
  d = o~data; r = ""; self~inNoOrder(o); do x over d["c"]; r = r || self~saidBy(o, d["ck"], x[1]); if o~cls~name == "NSMapTable" then r = r "=" self~saidBy(o, d["cv"], self~valueIn(x)) || ";"; r = r || "0a"x; end; return r
::method u_NSStringFromMapTable private unguarded
  use strict arg a
  o = self~tableAt(a[1], "NSStringFromMapTable"); if self~ofC(o) then return self~ns(self~tableSaid(o)); return self~send(a[1], "description", .array~new)
::method u_NSStringFromHashTable private unguarded
  use strict arg a
  o = self~tableAt(a[1], "NSStringFromHashTable"); if self~ofC(o) then return self~ns(self~tableSaid(o)); return self~send(a[1], "description", .array~new)
::method alikeTables private unguarded
  use strict arg a, who
  x = self~tableAt(a[1], who); y = self~tableAt(a[2], who); if \self~ofC(x) | \self~ofC(y) then self~refuse("NOT_HERE", who "with tables that were made by a method"); if x~data["c"]~items \= y~data["c"]~items then return self~bool(.false)
  do r over x~data["c"]~copy; i = self~rowOf(y, r[1]); if i = 0 then return self~bool(.false); if x~data["cv"] \== .nil then if self~addressOf(self~valueIn(r)) \= self~addressOf(self~valueIn(y~data["c"][i])) then return self~bool(.false); end
  return self~bool(.true)
::method u_NSCompareMapTables private unguarded
  use strict arg a
  return self~alikeTables(a, "NSCompareMapTables")
::method u_NSCompareHashTables private unguarded
  use strict arg a
  return self~alikeTables(a, "NSCompareHashTables")
