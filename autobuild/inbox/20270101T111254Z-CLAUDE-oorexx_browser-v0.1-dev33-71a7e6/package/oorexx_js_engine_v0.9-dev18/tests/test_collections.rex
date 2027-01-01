/* Temporary test for JSCollections.cls.
   The parent integrated routing (JSBuiltins callNative routing for
   Map/Set/WeakMap/WeakSet/Date, JSInterpreter addProto and
   pre-created protos, Rexxmas ::requires JSCollections) and an
   install call in JSBuiltins~install guarded by
   .JSCollections~hasMethod("INSTALL"). That guard never fires:
   JSBuiltins.cls does not ::require JSCollections.cls, so
   .JSCollections does not resolve inside JSBuiltins (verified:
   typeof Map is undefined in a fresh engine, .environment has no
   JSCOLLECTIONS). So this test still installs manually, as
   originally tasked, and the last section checks end-to-end JS
   through the routing once installed.
   Run: REXX_PATH=src ~/workspace/oorexx-local/bin/rexx tests/test_collections_tmp.rex */
signal on syntax name testFailed
numeric digits 17
engine = .Rexxmas~new
interp = engine~interpreter
say "interp has addProto:" interp~hasMethod("ADDPROTO")
.TestState~setup(engine, interp)

call section "globals and prototype shape (JS, no routing needed)"
call checkJS "typeof Map", "function"
call checkJS "typeof Set", "function"
call checkJS "typeof WeakMap", "function"
call checkJS "typeof WeakSet", "function"
call checkJS "typeof Date", "function"
call checkJS "Map.length", "0"
call checkJS "Date.length", "7"
call checkJS "Date.UTC.length", "7"
call checkJS "Map.prototype[Symbol.toStringTag]", "Map"
call checkJS "Set.prototype[Symbol.toStringTag]", "Set"
call checkJS "WeakMap.prototype[Symbol.toStringTag]", "WeakMap"
call checkJS "WeakSet.prototype[Symbol.toStringTag]", "WeakSet"
call checkJS "Date.prototype[Symbol.toStringTag]", "undefined"
call checkJS "Map.prototype[Symbol.iterator] === Map.prototype.entries", "true"
call checkJS "Set.prototype[Symbol.iterator] === Set.prototype.values", "true"
call checkJS "Set.prototype.keys === Set.prototype.values", "true"
call checkJS "Map.prototype.constructor === Map", "true"
call checkJS "Date.prototype.constructor === Date", "true"
call checkJS "typeof WeakMap.prototype.size", "undefined"
call checkJS "typeof WeakMap.prototype[Symbol.iterator]", "undefined"
call checkJS "typeof WeakSet.prototype.size", "undefined"
call checkJS "typeof Date.now", "function"
call checkJS "typeof Date.parse", "function"
call checkJS "Object.getOwnPropertyDescriptor(Map.prototype, 'size').enumerable", "false"
call checkJS "Object.getOwnPropertyDescriptor(Map.prototype, 'size').get.name", "get size"

mapCtor = engine~eval("Map")
setCtor = engine~eval("Set")
weakMapCtor = engine~eval("WeakMap")
weakSetCtor = engine~eval("WeakSet")
dateCtor = engine~eval("Date")
undef = .JSUndefined~instance

call section "Map basics"
m = native("Map", undef, .array~new, 1, mapCtor)
call assertJS native("Map.prototype.size", m, .array~new, 0, .nil), "0", "empty size"
ret = native("Map.prototype.set", m, .array~of(.JSString~new("a"), .JSNumber~new(1)), 0, .nil)
call assertTrue ret~identityHash == m~identityHash, "set returns map"
dummy = native("Map.prototype.set", m, .array~of(.JSString~new("b"), .JSNumber~new(2)), 0, .nil)
dummy = native("Map.prototype.set", m, .array~of(.JSString~new("a"), .JSNumber~new(10)), 0, .nil)
call assertJS native("Map.prototype.get", m, .array~of(.JSString~new("a")), 0, .nil), "10", "get after re-set"
call assertJS native("Map.prototype.get", m, .array~of(.JSString~new("zz")), 0, .nil), "undefined", "get missing"
call assertJS native("Map.prototype.has", m, .array~of(.JSString~new("b")), 0, .nil), "true", "has"
call assertJS native("Map.prototype.size", m, .array~new, 0, .nil), "2", "size 2"
call assertEq iterJoin(native("Map.prototype.keys", m, .array~new, 0, .nil)), "a,b", "re-set keeps order"
call assertEq iterJoin(native("Map.prototype.values", m, .array~new, 0, .nil)), "10,2", "values order"
call assertEq iterJoin(native("Map.prototype.entries", m, .array~new, 0, .nil)), "['a', 10],['b', 2]", "entries"
call assertJS native("Map.prototype.delete", m, .array~of(.JSString~new("a")), 0, .nil), "true", "delete"
call assertJS native("Map.prototype.delete", m, .array~of(.JSString~new("a")), 0, .nil), "false", "delete again"
dummy = native("Map.prototype.set", m, .array~of(.JSString~new("a"), .JSNumber~new(3)), 0, .nil)
call assertEq iterJoin(native("Map.prototype.keys", m, .array~new, 0, .nil)), "b,a", "delete+set moves to end"

call section "Map SameValueZero keys"
dummy = native("Map.prototype.set", m, .array~of(.JSNumber~new("NaN"), .JSString~new("nanval")), 0, .nil)
call assertJS native("Map.prototype.get", m, .array~of(.JSNumber~new("NaN")), 0, .nil), "nanval", "NaN key"
dummy = native("Map.prototype.set", m, .array~of(.JSNumber~new("-0"), .JSString~new("zero")), 0, .nil)
call assertJS native("Map.prototype.get", m, .array~of(.JSNumber~new(0)), 0, .nil), "zero", "-0/+0 same key"
keys = iterItems(native("Map.prototype.keys", m, .array~new, 0, .nil))
zeroKey = keys[keys~items]
call assertTrue zeroKey~isA(.JSNumber), "zero key is number"
call assertTrue \zeroKey~isNegZero, "stored -0 key normalised to +0"
objKey = interp~makeObject
dummy = native("Map.prototype.set", m, .array~of(objKey, .JSString~new("objval")), 0, .nil)
call assertJS native("Map.prototype.get", m, .array~of(objKey), 0, .nil), "objval", "object key identity"
call assertJS native("Map.prototype.get", m, .array~of(interp~makeObject), 0, .nil), "undefined", "other object misses"
symKey = .JSSymbol~new("k")
dummy = native("Map.prototype.set", m, .array~of(symKey, .JSString~new("symval")), 0, .nil)
call assertJS native("Map.prototype.get", m, .array~of(symKey), 0, .nil), "symval", "symbol key identity"
call assertJS native("Map.prototype.get", m, .array~of(.JSSymbol~new("k")), 0, .nil), "undefined", "other symbol misses"

call section "Map constructor iterable, forEach, clear, brand"
pairs = engine~eval("[['x', 1], ['y', 2], ['x', 3]]")
m2 = native("Map", undef, .array~of(pairs), 1, mapCtor)
call assertJS native("Map.prototype.size", m2, .array~new, 0, .nil), "2", "ctor dedup"
call assertJS native("Map.prototype.get", m2, .array~of(.JSString~new("x")), 0, .nil), "3", "ctor last wins"
call assertEq iterJoin(native("Map.prototype.keys", m2, .array~new, 0, .nil)), "x,y", "ctor order"
mNull = native("Map", undef, .array~of(.JSNull~instance), 1, mapCtor)
call assertJS native("Map.prototype.size", mNull, .array~new, 0, .nil), "0", "Map(null) empty"
dummy = engine~runSafe("var seen = []; var thisSeen = '';")
cb = engine~eval("(function(v, k, map) { seen.push(k + '=' + v + ':' + (map === m2host)); thisSeen = this.tag; })")
dummy = engine~registerHost("m2host", m2)
thisArg = engine~eval("({ tag: 'T' })")
dummy = native("Map.prototype.forEach", m2, .array~of(cb, thisArg), 0, .nil)
call checkJS "seen.join('|')", "x=3:true|y=2:true"
call checkJS "thisSeen", "T"
dummy = native("Map.prototype.clear", m2, .array~new, 0, .nil)
call assertJS native("Map.prototype.size", m2, .array~new, 0, .nil), "0", "clear"
call expectThrow "Map", undef, .array~new, 0, mapCtor, "Map() without new", "TypeError"
call expectThrow "Map.prototype.get", interp~makeObject, .array~of(.JSString~new("a")), 0, .nil, "get on plain object", "TypeError"
call expectThrow "Map.prototype.get", .JSNumber~new(5), .array~of(.JSString~new("a")), 0, .nil, "get on primitive", "TypeError"
call expectThrow "Map", undef, .array~of(engine~eval("[1, 2]")), 1, mapCtor, "non-object entry", "TypeError"
call expectThrow "Map", undef, .array~of(.JSNumber~new(5)), 1, mapCtor, "non-iterable arg", "TypeError"
dummy = engine~registerHost("mhost", m)
call checkJS "mhost instanceof Map", "true"
call checkJS "Object.prototype.toString.call(mhost)", "[object Map]"

call section "Set"
s = native("Set", undef, .array~of(engine~eval("[1, 2, 2, 3, 1]")), 1, setCtor)
call assertJS native("Set.prototype.size", s, .array~new, 0, .nil), "3", "set dedup size"
call assertEq iterJoin(native("Set.prototype.values", s, .array~new, 0, .nil)), "1,2,3", "set order"
call assertEq iterJoin(native("Set.prototype.entries", s, .array~new, 0, .nil)), "[1, 1],[2, 2],[3, 3]", "set entries"
ret = native("Set.prototype.add", s, .array~of(.JSNumber~new("NaN")), 0, .nil)
call assertTrue ret~identityHash == s~identityHash, "add returns set"
dummy = native("Set.prototype.add", s, .array~of(.JSNumber~new("NaN")), 0, .nil)
call assertJS native("Set.prototype.size", s, .array~new, 0, .nil), "4", "NaN dedup"
call assertJS native("Set.prototype.has", s, .array~of(.JSNumber~new("NaN")), 0, .nil), "true", "has NaN"
dummy = native("Set.prototype.add", s, .array~of(.JSNumber~new("-0")), 0, .nil)
call assertJS native("Set.prototype.has", s, .array~of(.JSNumber~new(0)), 0, .nil), "true", "has +0 after -0"
dummy = native("Set.prototype.add", s, .array~of(.JSNumber~new(0)), 0, .nil)
call assertJS native("Set.prototype.size", s, .array~new, 0, .nil), "5", "-0/+0 dedup"
vals = iterItems(native("Set.prototype.values", s, .array~new, 0, .nil))
call assertTrue \vals[vals~items]~isNegZero, "stored -0 normalised"
dummy = engine~runSafe("seen = [];")
cb2 = engine~eval("(function(v, v2, set) { seen.push(v + '/' + v2); })")
dummy = native("Set.prototype.forEach", s, .array~of(cb2), 0, .nil)
call checkJS "seen.join('|')", "1/1|2/2|3/3|NaN/NaN|0/0"
call assertJS native("Set.prototype.delete", s, .array~of(.JSNumber~new(2)), 0, .nil), "true", "set delete"
dummy = native("Set.prototype.clear", s, .array~new, 0, .nil)
call assertJS native("Set.prototype.size", s, .array~new, 0, .nil), "0", "set clear"
call expectThrow "Set", undef, .array~new, 0, setCtor, "Set() without new", "TypeError"
call expectThrow "Set.prototype.add", m, .array~of(.JSNumber~new(1)), 0, .nil, "Set.add on Map", "TypeError"
call expectThrow "Map.prototype.set", s, .array~of(.JSNumber~new(1), .JSNumber~new(2)), 0, .nil, "Map.set on Set", "TypeError"

call section "WeakMap / WeakSet"
wm = native("WeakMap", undef, .array~new, 1, weakMapCtor)
wk = interp~makeObject
ret = native("WeakMap.prototype.set", wm, .array~of(wk, .JSString~new("wv")), 0, .nil)
call assertTrue ret~identityHash == wm~identityHash, "weakmap set returns map"
call assertJS native("WeakMap.prototype.get", wm, .array~of(wk), 0, .nil), "wv", "weakmap get"
call assertJS native("WeakMap.prototype.has", wm, .array~of(wk), 0, .nil), "true", "weakmap has"
call assertJS native("WeakMap.prototype.get", wm, .array~of(.JSString~new("x")), 0, .nil), "undefined", "weakmap get primitive"
call assertJS native("WeakMap.prototype.has", wm, .array~of(.JSNumber~new(1)), 0, .nil), "false", "weakmap has primitive"
call assertJS native("WeakMap.prototype.delete", wm, .array~of(.JSNull~instance), 0, .nil), "false", "weakmap delete primitive"
call expectThrow "WeakMap.prototype.set", wm, .array~of(.JSString~new("x"), .JSNumber~new(1)), 0, .nil, "weakmap set primitive key", "TypeError"
call assertJS native("WeakMap.prototype.delete", wm, .array~of(wk), 0, .nil), "true", "weakmap delete"
wm2 = native("WeakMap", undef, .array~of(engine~eval("[[{}, 1]]")), 1, weakMapCtor)
call expectThrow "WeakMap", undef, .array~of(engine~eval("[['x', 1]]")), 1, weakMapCtor, "weakmap ctor primitive key", "TypeError"
ws = native("WeakSet", undef, .array~new, 1, weakSetCtor)
ret = native("WeakSet.prototype.add", ws, .array~of(wk), 0, .nil)
call assertTrue ret~identityHash == ws~identityHash, "weakset add returns set"
call assertJS native("WeakSet.prototype.has", ws, .array~of(wk), 0, .nil), "true", "weakset has"
call assertJS native("WeakSet.prototype.has", ws, .array~of(.JSString~new("x")), 0, .nil), "false", "weakset has primitive"
call assertJS native("WeakSet.prototype.delete", ws, .array~of(.JSNumber~new(1)), 0, .nil), "false", "weakset delete primitive"
call expectThrow "WeakSet.prototype.add", ws, .array~of(.JSNumber~new(1)), 0, .nil, "weakset add primitive", "TypeError"
call assertJS native("WeakSet.prototype.delete", ws, .array~of(wk), 0, .nil), "true", "weakset delete"
call expectThrow "WeakMap", undef, .array~new, 0, weakMapCtor, "WeakMap() without new", "TypeError"
call expectThrow "WeakSet.prototype.has", wm, .array~of(wk), 0, .nil, "WeakSet.has on WeakMap", "TypeError"

call section "Date epoch and fields"
d0 = native("Date", undef, .array~of(.JSNumber~new(0)), 1, dateCtor)
call assertJS native("Date.prototype.getTime", d0, .array~new, 0, .nil), "0", "epoch getTime"
call assertJS native("Date.prototype.valueOf", d0, .array~new, 0, .nil), "0", "epoch valueOf"
call assertJS native("Date.prototype.toISOString", d0, .array~new, 0, .nil), "1970-01-01T00:00:00.000Z", "epoch ISO"
call assertJS native("Date.prototype.toString", d0, .array~new, 0, .nil), ,
  "Thu Jan 01 1970 00:00:00 GMT+0000 (Coordinated Universal Time)", "epoch toString"
call assertJS native("Date.prototype.toUTCString", d0, .array~new, 0, .nil), ,
  "Thu, 01 Jan 1970 00:00:00 GMT", "epoch UTC string"
call assertJS native("Date.prototype.getUTCFullYear", d0, .array~new, 0, .nil), "1970", "year"
call assertJS native("Date.prototype.getUTCMonth", d0, .array~new, 0, .nil), "0", "month"
call assertJS native("Date.prototype.getUTCDate", d0, .array~new, 0, .nil), "1", "date"
call assertJS native("Date.prototype.getUTCDay", d0, .array~new, 0, .nil), "4", "Thursday"
call assertJS native("Date.prototype.getFullYear", d0, .array~new, 0, .nil), "1970", "local alias year"
call assertJS native("Date.prototype.getTimezoneOffset", d0, .array~new, 0, .nil), "0", "tz offset"
call assertJS native("Date.prototype.toJSON", d0, .array~new, 0, .nil), "1970-01-01T00:00:00.000Z", "toJSON"
dNeg = native("Date", undef, .array~of(.JSNumber~new(-1)), 1, dateCtor)
call assertJS native("Date.prototype.toISOString", dNeg, .array~new, 0, .nil), "1969-12-31T23:59:59.999Z", "pre-epoch ISO"
call assertJS native("Date.prototype.getUTCDay", dNeg, .array~new, 0, .nil), "3", "pre-epoch Wednesday"
call assertJS native("Date.prototype.getUTCMilliseconds", dNeg, .array~new, 0, .nil), "999", "pre-epoch ms"

call section "Date construction and parsing"
call assertJS native("Date.UTC", undef, .array~of(.JSNumber~new(2020), .JSNumber~new(0), .JSNumber~new(2), .JSNumber~new(3), .JSNumber~new(4), .JSNumber~new(5), .JSNumber~new(6)), 0, dateCtor), "1577934245006", "Date.UTC fields"
call assertJS native("Date.UTC", undef, .array~of(.JSNumber~new(2020)), 0, dateCtor), "1577836800000", "Date.UTC year only"
call assertJS native("Date.UTC", undef, .array~of(.JSNumber~new(99), .JSNumber~new(0)), 0, dateCtor), "915148800000", "Date.UTC 99 -> 1999"
dFields = native("Date", undef, .array~of(.JSNumber~new(99), .JSNumber~new(0), .JSNumber~new(1)), 1, dateCtor)
call assertJS native("Date.prototype.getUTCFullYear", dFields, .array~new, 0, .nil), "1999", "ctor 99 -> 1999"
dRoll = native("Date", undef, .array~of(.JSNumber~new(2020), .JSNumber~new(13), .JSNumber~new(32)), 1, dateCtor)
call assertJS native("Date.prototype.toISOString", dRoll, .array~new, 0, .nil), "2021-03-04T00:00:00.000Z", "field rollover"
call assertJS native("Date.parse", undef, .array~of(.JSString~new("2020-01-02T03:04:05.006Z")), 0, dateCtor), "1577934245006", "parse ISO Z"
call assertJS native("Date.parse", undef, .array~of(.JSString~new("2020-01-02")), 0, dateCtor), "1577923200000", "parse date only"
call assertJS native("Date.parse", undef, .array~of(.JSString~new("2020")), 0, dateCtor), "1577836800000", "parse year only"
call assertJS native("Date.parse", undef, .array~of(.JSString~new("2020-02")), 0, dateCtor), "1580515200000", "parse year-month"
call assertJS native("Date.parse", undef, .array~of(.JSString~new("2020-01-02T03:04:05+02:30")), 0, dateCtor), "1577925245000", "parse zone offset"
call assertJS native("Date.parse", undef, .array~of(.JSString~new("2020-01-02T03:04")), 0, dateCtor), "1577934240000", "parse HH:mm zone-less as UTC"
call assertJS native("Date.parse", undef, .array~of(.JSString~new("2020-02-30")), 0, dateCtor), "1583020800000", "Feb 30 rolls to Mar 1"
call assertJS native("Date.parse", undef, .array~of(.JSString~new("2020-13-01")), 0, dateCtor), "NaN", "month 13 invalid"
call assertJS native("Date.parse", undef, .array~of(.JSString~new("hello")), 0, dateCtor), "NaN", "garbage invalid"
call assertJS native("Date.parse", undef, .array~of(.JSString~new("-000001-01-01T00:00:00.000Z")), 0, dateCtor), "-62198755200000", "signed year parse"
dStr = native("Date", undef, .array~of(.JSString~new("2020-01-02T03:04:05.006Z")), 1, dateCtor)
call assertJS native("Date.prototype.getTime", dStr, .array~new, 0, .nil), "1577934245006", "ctor ISO string"
dCopy = native("Date", undef, .array~of(dStr), 1, dateCtor)
call assertJS native("Date.prototype.getTime", dCopy, .array~new, 0, .nil), "1577934245006", "ctor copy of Date"
dBool = native("Date", undef, .array~of(.JSBoolean~true), 1, dateCtor)
call assertJS native("Date.prototype.getTime", dBool, .array~new, 0, .nil), "1", "ctor boolean"
dBig = native("Date", undef, .array~of(.JSNumber~new(8640000000000000)), 1, dateCtor)
call assertJS native("Date.prototype.toISOString", dBig, .array~new, 0, .nil), "+275760-09-13T00:00:00.000Z", "max date ISO"
dTooBig = native("Date", undef, .array~of(.JSNumber~new(8640000000000001)), 1, dateCtor)
call assertJS native("Date.prototype.getTime", dTooBig, .array~new, 0, .nil), "NaN", "beyond max invalid"

call section "Date invalid, setters, now, toPrimitive, brand"
dBad = native("Date", undef, .array~of(.JSString~new("hello")), 1, dateCtor)
call assertJS native("Date.prototype.getTime", dBad, .array~new, 0, .nil), "NaN", "invalid getTime"
call assertJS native("Date.prototype.toString", dBad, .array~new, 0, .nil), "Invalid Date", "invalid toString"
call assertJS native("Date.prototype.toJSON", dBad, .array~new, 0, .nil), "null", "invalid toJSON null"
call assertJS native("Date.prototype.getUTCFullYear", dBad, .array~new, 0, .nil), "NaN", "invalid getter"
call expectThrow "Date.prototype.toISOString", dBad, .array~new, 0, .nil, "invalid toISOString", "RangeError"
dSet = native("Date", undef, .array~of(.JSNumber~new(0)), 1, dateCtor)
call assertJS native("Date.prototype.setTime", dSet, .array~of(.JSNumber~new(1577934245006)), 0, .nil), "1577934245006", "setTime returns ms"
call assertJS native("Date.prototype.setUTCDate", dSet, .array~of(.JSNumber~new(3)), 0, .nil), "1578020645006", "setUTCDate"
call assertJS native("Date.prototype.setUTCHours", dSet, .array~of(.JSNumber~new(0), .JSNumber~new(0), .JSNumber~new(0), .JSNumber~new(0)), 0, .nil), "1578009600000", "setUTCHours"
call assertJS native("Date.prototype.toISOString", dSet, .array~new, 0, .nil), "2020-01-03T00:00:00.000Z", "after setters"
call assertJS native("Date.prototype.toPrimitive", d0, .array~of(.JSString~new("number")), 0, .nil), "0", "toPrimitive number"
call assertJS native("Date.prototype.toPrimitive", d0, .array~of(.JSString~new("default")), 0, .nil), ,
  "Thu Jan 01 1970 00:00:00 GMT+0000 (Coordinated Universal Time)", "toPrimitive default is string"
before = .JSCollections~nowMs
nowVal = native("Date.now", undef, .array~new, 0, dateCtor)
after = .JSCollections~nowMs
call assertTrue nowVal~value >= before - 1000, "Date.now not before"
call assertTrue nowVal~value <= after + 1000, "Date.now not after"
dNow = native("Date", undef, .array~new, 1, dateCtor)
nowTime = native("Date.prototype.getTime", dNow, .array~new, 0, .nil)
call assertTrue nowTime~value >= before - 1000, "new Date() not before"
call assertTrue nowTime~value <= after + 1000, "new Date() not after"
dateStr = native("Date", undef, .array~new, 0, dateCtor)
call assertTrue dateStr~isA(.JSString), "Date() returns string"
call assertTrue pos("GMT+0000", dateStr~value) > 0, "Date() string has GMT+0000"
call expectThrow "Date.prototype.getTime", interp~makeObject, .array~new, 0, .nil, "getTime on plain object", "TypeError"
call expectThrow "Date.prototype.getTime", m, .array~new, 0, .nil, "getTime on Map", "TypeError"
dummy = engine~registerHost("dhost", d0)
call checkJS "dhost instanceof Date", "true"
call checkJS "Object.prototype.toString.call(dhost)", "[object Date]"

call section "subclass-instance initialisation shape"
subMap = .JSObject~new(engine~eval("Map.prototype"), "Object")
subRet = native("Map", subMap, .array~new, 0, mapCtor)
call assertTrue subRet~identityHash == subMap~identityHash, "super() initialises in place"
dummy = native("Map.prototype.set", subMap, .array~of(.JSString~new("k"), .JSNumber~new(9)), 0, .nil)
call assertJS native("Map.prototype.get", subMap, .array~of(.JSString~new("k")), 0, .nil), "9", "subclass instance works"
subDate = .JSObject~new(engine~eval("Date.prototype"), "Object")
subRet = native("Date", subDate, .array~of(.JSNumber~new(42)), 0, dateCtor)
call assertJS native("Date.prototype.getTime", subDate, .array~new, 0, .nil), "42", "Date subclass instance works"

call section "second engine isolation"
engine2 = .Rexxmas~new
mapCtor2 = engine2~eval("Map")
mOther = .JSCollections~callNative("Map", engine2~interpreter, undef, .array~new, 1, mapCtor2)
call assertTrue mOther~getProto~identityHash \== m~getProto~identityHash, "per-engine prototypes differ"

call section "end-to-end JS through parent routing"
call checkJS "(()=>{ const m = new Map([['a',1]]); m.set('b',2); m.set('a',10); return m.size + ':' + [...m.keys()].join(',') + ':' + m.get('a'); })()", "2:a,b:10"
call checkJS "(()=>{ const m = new Map([[NaN,'n'],[-0,'z']]); return m.get(NaN) + m.get(0) + ':' + m.size; })()", "nz:2"
call checkJS "(()=>{ let out=''; for (const e of new Map([['x',1],['y',2]])) out += e[0]+e[1]; return out; })()", "x1y2"
call checkJS "(()=>{ const s = new Set([1,2,2,3]); s.add(3); s.delete(1); return [...s].join(',') + ':' + s.size + ':' + s.has(2); })()", "2,3:2:true"
call checkJS "(()=>{ const wm = new WeakMap(); const k = {}; wm.set(k, 7); const ws = new WeakSet([k]); return wm.get(k) + ':' + ws.has(k) + ':' + wm.has('x'); })()", "7:true:false"
call checkJS "(()=>{ try { new WeakMap().set('x', 1); return 'no throw'; } catch (e) { return e.name; } })()", "TypeError"
call checkJS "(()=>{ try { Map(); return 'no throw'; } catch (e) { return e.name; } })()", "TypeError"
call checkJS "(()=>{ try { Map.prototype.get.call({}); return 'no throw'; } catch (e) { return e.name; } })()", "TypeError"
call checkJS "new Date(0).toISOString()", "1970-01-01T00:00:00.000Z"
call checkJS "new Date('2020-01-02T03:04:05.006Z').getTime()", "1577934245006"
call checkJS "Date.UTC(2020, 0, 2)", "1577923200000"
call checkJS "Date.parse('2020-01-02')", "1577923200000"
call checkJS "new Date(2020, 0, 2, 3, 4, 5).toISOString()", "2020-01-02T03:04:05.000Z"
call checkJS "+new Date(42)", "42"
call checkJS "new Date(0) + ''", "Thu Jan 01 1970 00:00:00 GMT+0000 (Coordinated Universal Time)"
call checkJS "JSON.stringify({ d: new Date(0) })", "{""d"":""1970-01-01T00:00:00.000Z""}"
call checkJS "typeof Date()", "string"
call checkJS "new Date(NaN).toString()", "Invalid Date"
call checkJS "(()=>{ class MyMap extends Map {} const mm = new MyMap([['a',1]]); return (mm instanceof Map) + ':' + mm.get('a') + ':' + mm.size; })()", "true:1:1"
call checkJS "(()=>{ class MyDate extends Date {} const md = new MyDate(42); return (md instanceof Date) + ':' + md.getTime(); })()", "true:42"
call checkJS "(()=>{ const m = new Map([['a',1]]); const m2 = new Map(m); return m2.get('a') + ':' + m2.size; })()", "1:1"
call checkJS "Object.prototype.toString.call(new Set())", "[object Set]"
call checkJS "Object.prototype.toString.call(new Date())", "[object Date]"

call checkJS "Object.keys(new Map([['a',1]])).length", "0"
call checkJS "[...new Set('aba')].join(',')", "a,b"
call checkJS "(()=>{ const m=new Map([['a',1],['b',2]]); const seen=[]; m.forEach((v,k)=>{ seen.push(k); if(k==='a'){ m.delete('b'); m.set('c',3);} }); return seen.join(',')+':'+[...m.keys()].join(','); })()", "a,c:a,c"
call checkJS "new Date('2020-01-01T24:00:00Z').toISOString()", "2020-01-02T00:00:00.000Z"
call checkJS "(()=>{ const d=new Date(NaN); d.setFullYear(2020); return d.toISOString(); })()", "2020-01-01T00:00:00.000Z"
call checkJS "new Date(86400000) - new Date(0)", "86400000"

/* iterators are live, as in a browser (dev28) */
call checkJS "(()=>{ const s=new Set([1,2]); const out=[]; for (const v of s) { out.push(v); if (v<4) s.add(v+2); } return out.join(','); })()", "1,2,3,4,5"
call checkJS "(()=>{ const m=new Map([['a',1],['b',2],['c',3]]); const it=m.keys(); const a=it.next().value; m.delete('b'); m.set('d',4); return a+':'+[...it].join(','); })()", "a:c,d"
call checkJS "(()=>{ const s=new Set([1]); const it=s.values(); it.next(); const e=it.next().done; s.add(2); return e+':'+it.next().done; })()", "true:true"
call checkJS "(()=>{ const s=new Set([1,2]); const it=s.entries(); s.clear(); s.add(9); return it.next().value.join('-')+':'+it.next().done; })()", "9-9:true"
call checkJS "(()=>{ const m=new Map([[1,2]]); const it=m.entries(); return (it[Symbol.iterator]()===it)+':'+it.next().value.join(); })()", "true:1,2"
/* a proxy has no date in it */
call checkJS "Object.prototype.toString.call(new Proxy(new Date(), {}))", "[object Object]"
call checkJS "Object.prototype.toString.call(new (class D extends Date {})())", "[object Date]"

/* for..of takes one value at a time and closes what it leaves; so does [a, b] = iterator (dev32).
   The expected values are Node 22's. */
call checkJS "String((()=>{function* g(){let i=0; while(true) yield i++} let s=''; for(const v of g()){ if(v>3) break; s+=v } return s})())", "0123"
call checkJS "String((()=>{function* g(){let i=0; for(;;) yield i++} for(const v of g()) if(v==5) return v})())", "5"
call checkJS "String((()=>{let o=''; function* g(){try{yield 1; yield 2}finally{o+='F'}} for(const v of g()){o+=v; break} return o+'E'})())", "1FE"
call checkJS "String((()=>{let o=[]; function* g(){try{yield 1; yield 2}finally{o.push('F')}} (function(){for(const v of g()) return v})(); return o.join()})())", "F"
call checkJS "String((()=>{let o=''; function* g(){try{yield 1}finally{o+='F'}} try{for(const v of g()) throw 'x'}catch(e){o+=e} return o})())", "Fx"
call checkJS "String((()=>{let c=0; const it={i:0,[Symbol.iterator](){return this},next(){return {done:this.i>=2,value:this.i++}},return(){c++;return {}}}; let s=''; for(const v of it) s+=v; return s+':'+c})())", "01:0"
call checkJS "String((()=>{let c=0; const it={i:0,[Symbol.iterator](){return this},next(){return {done:false,value:this.i++}},return(){c++;return {}}}; for(const v of it) if(v==2) break; return it.i+':'+c})())", "3:1"
call checkJS "String((()=>{let c=0; const it={[Symbol.iterator](){return this},next(){return {done:false,value:1}},return(){c++;return {}}}; a: for(const x of [1,2]) for(const v of it) continue a; return c})())", "2"
call checkJS "String((()=>{let c=0; const it={[Symbol.iterator](){return this},next(){return {done:false,value:1}},return(){c++;return {}}}; a: for(const x of [1,2]) for(const v of it) break a; return c})())", "1"
call checkJS "String((()=>{let c=0; const it={i:0,[Symbol.iterator](){return this},next(){return {done:this.i>2,value:this.i++}},return(){c++;return {}}}; b: for(const v of it) continue b; return it.i+':'+c})())", "4:0"
call checkJS "String((()=>{let c=0; const it={[Symbol.iterator](){return this},next(){throw 'n'},return(){c++;return {}}}; try{for(const v of it);}catch(e){return e+c}})())", "n0"
call checkJS "String((()=>{const it={[Symbol.iterator](){return this},next(){return {done:false}},return(){throw 'r'}}; try{for(const v of it) break}catch(e){return e}})())", "r"
call checkJS "String((()=>{const it={[Symbol.iterator](){return this},next(){return {done:false}},return(){throw 'r'}}; try{for(const v of it) throw 'b'}catch(e){return e}})())", "b"
call checkJS "String((()=>{const it={[Symbol.iterator](){return this},next(){return {done:false}},return(){return 1}}; try{for(const v of it) break}catch(e){return e.name}})())", "TypeError"
call checkJS "String((()=>{let o=''; function* g(){o+='a'; yield 1; o+='b'; yield 2; o+='c'} for(const v of g()) o+=v; return o})())", "a1b2c"
call checkJS "String((()=>{const a=[1,2]; let s=''; for(const v of a){s+=v; if(v<3) a.push(v+2)} return s})())", "1234"
call checkJS "String((()=>{const a=[1,2,3,4]; let s=''; for(const v of a){s+=v; a.pop()} return s})())", "12"
call checkJS "String((()=>{let s=''; for(const v of [1,,3]) s+=v; return s})())", "1undefined3"
call checkJS "String((()=>{function* g(){let i=0; while(true) yield i++} const [a,b]=g(); return a+','+b})())", "0,1"
call checkJS "String((()=>{let o=''; function* g(){try{yield 1; yield 2}finally{o+='F'}} const [a]=g(); return a+o})())", "1F"
call checkJS "String((()=>{let c=0; const it={i:0,[Symbol.iterator](){return this},next(){return {done:this.i>=1,value:this.i++}},return(){c++;return {}}}; const [a,b,d]=it; return a+','+b+','+d+':'+c})())", "0,undefined,undefined:0"
call checkJS "String((()=>{function* g(){yield 1; yield 2; yield 3} const [a,...r]=g(); return a+':'+r.join()})())", "1:2,3"
call checkJS "String((()=>{function* g(){let i=0; for(;;) yield i++} const [,,c]=g(); return c})())", "2"
call checkJS "String((()=>{function* g(){let i=5; for(;;) yield i++} let a,b; [a,b]=g(); return a+b})())", "11"
call checkJS "String((()=>{let c=0; const it={[Symbol.iterator](){return this},next(){return {done:false,value:null}},return(){c++;return {}}}; try{for(const {x} of it);}catch(e){return e.name+c}})())", "TypeError1"
call checkJS "String((()=>{let o=''; function* i(){try{for(;;) yield 1}finally{o+='I'}} function* g(){for(const v of i()) yield v} const x=g(); x.next(); x.return(); return o})())", "I"
call checkJS "String((function(){let s=''; for(const v of arguments) s+=v; return s})(1,2))", "12"
call checkJS "String((()=>{function* g(){let i=0; for(;;) yield i++} for(var v of g()) if(v>2) break; return v})())", "3"
call checkJS "String((()=>{function* g(){yield 1; yield 2} const f=[]; for(const v of g()) f.push(()=>v); return f.map(x=>x()).join()})())", "1,2"
call checkJS "String((()=>{try{for(const v of 5);}catch(e){return e.name}})())", "TypeError"
call checkJS "String((()=>{const it=new Map([[1,2],[3,4],[5,6]]).keys(); for(const k of it) break; return [...it].join()})())", "3,5"
call checkJS "String((()=>{function* g(){yield 1; yield 2; yield 3} const it=g(); for(const v of it) break; return [...it].length})())", "0"

say "PASS test_collections:" .TestState~count "asserts"
exit 0

testFailed:
  cond = condition('O')
  say "FAIL collections tmp at line" sigl":" cond["MESSAGE"]
  if cond["ADDITIONAL"]~identityHash \== .nil~identityHash then do
    say "  additional:" cond["ADDITIONAL"]~string
  end
  exit 1

/* ---- helpers ---- */

::routine section
  use strict arg label
  say "--" label
  return

::routine native
  use strict arg id, thisVal, args, isNew, func
  interp = .TestState~interp
  return .JSCollections~callNative(id, interp, thisVal, args, isNew, func)

::routine checkJS
  use strict arg source, expected
  .TestState~bump
  engine = .TestState~engine
  v = engine~eval(source)
  actual = .JSConvert~inspect(v)
  if actual \== expected then do
    raise syntax 93.900 additional ("checkJS ["source"]: expected ["expected"] got ["actual"]")
  end
  return

::routine assertJS
  use strict arg v, expected, label
  .TestState~bump
  actual = .JSConvert~inspect(v)
  if actual \== expected then do
    raise syntax 93.900 additional ("assertJS ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::routine assertEq
  use strict arg actual, expected, label
  .TestState~bump
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::routine assertTrue
  use strict arg cond, label
  .TestState~bump
  if \cond then raise syntax 93.900 additional ("assertTrue failed ["label"]")
  return

::routine expectThrow
  use strict arg id, thisVal, args, isNew, func, label, errorName
  .TestState~bump
  signal on syntax name caughtThrow
  dummy = .JSCollections~callNative(id, .TestState~interp, thisVal, args, isNew, func)
  raise syntax 93.900 additional ("expected throw ["label"]")
  caughtThrow:
  cond = condition('O')
  additional = cond["ADDITIONAL"]
  if additional~isA(.Array) then do
    if additional~items = 1 then do
      errObj = additional[1]
      if errObj~isObject then do
        nameVal = errObj~jsGet("name")
        if nameVal~isA(.JSString) then do
          if nameVal~value == errorName then return
          raise syntax 93.900 additional ("wrong error ["label"]: expected "errorName" got "nameVal~value)
        end
      end
    end
  end
  raise syntax 93.900 additional ("wrong throw shape ["label"]: "cond["MESSAGE"])
  return

::routine iterItems
  use strict arg iter
  interp = .TestState~interp
  out = .array~new
  nextFn = interp~memberGet(iter, "next")
  do forever
    step = interp~callFunction(nextFn, iter, .array~new)
    if .JSConvert~truthy(step~jsGet("done")) then leave
    out~append(step~jsGet("value"))
  end
  return out

::routine iterJoin
  use strict arg iter
  parts = .array~new
  do item over iterItems(iter)
    parts~append(.JSConvert~inspect(item))
  end
  return parts~toString("L", ",")

::class TestState public
::method setup class
  expose engine interp count
  use strict arg engineArg, interpArg
  engine = engineArg
  interp = interpArg
  count = 0
::method engine class
  expose engine
  return engine
::method interp class
  expose interp
  return interp
::method count class
  expose count
  return count
::method bump class
  expose count
  count = count + 1
  return count

::requires "Rexxmas.cls"
::requires "JSCollections.cls"
