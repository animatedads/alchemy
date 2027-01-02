/* CageStore.cls - designs, for one tenant: d1, d2 ..  each with the texts that came before, to go back to.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.  CageFiles is for a person's own computer; CagePluginStore takes the store that Cornerman gives a plugin (after BenchPluginStore). */
::requires "CageCore.cls"
::class CageShelf public                   /* what both have: get, put, drop and keys of a tenant are theirs */
::constant BACK 30
::method list; use strict arg tenant; n = .array~new; do k over self~keys(tenant); if k~left(1) == "d" & k~substr(2)~datatype("W") then n~append(k~substr(2) + 0); end; o = .array~new; do number over n~sortWith(.NumericComparator~new); o~append("d" || number); end; return o
::method load; use strict arg tenant, id; if id~left(1) \== "d" | \id~substr(2)~datatype("W") | id~length > 8 then call cageRefuse "NOT_FOUND", "there is no design" id~left(20); t = self~get(tenant, id); if t == .nil then call cageRefuse "NOT_FOUND", "there is no design" id; return t
::method newId; use strict arg tenant; n = self~get(tenant, "last"); if n == .nil then n = 0; n += 1; self~put(tenant, "last", n); return "d"n
::method save                              /* the text before it can be had again */
  use strict arg tenant, id, text, back = .true; old = self~get(tenant, id); if old == text then return; if back & old \== .nil then do; b = self~past(tenant, id); b~append(old); do while b~items > self~BACK; b~delete(1); end; self~keep(tenant, id, b); end; self~put(tenant, id, text)
::method past; use strict arg tenant, id; t = self~get(tenant, id".past"); b = .array~new; if t \== .nil then do l over t~makeArray("0A"x); if l \== "" then b~append(l~x2c); end; return b
::method keep private; use strict arg tenant, id, b; t = ""; do x over b; t = t || x~c2x || "0A"x; end; self~put(tenant, id".past", t)
::method undo; use strict arg tenant, id; b = self~past(tenant, id); if b~items = 0 then call cageRefuse "CONFLICT", "there is nothing to undo"; t = b[b~items]; b~delete(b~items); self~keep(tenant, id, b); self~put(tenant, id, t); return t
::method erase; use strict arg tenant, id; self~drop(tenant, id); self~drop(tenant, id".past")
::class CageFiles public subclass CageShelf
::method init; expose root; use strict arg root; .File~new(root)~makeDirs
::method folder private; expose root; use strict arg tenant; f = root"/t"tenant~c2x; if \SysIsFileDirectory(f) then .File~new(f)~makeDirs; return f
::method keys; use strict arg tenant; call SysFileTree self~folder(tenant)"/*", "F.", "FO"; o = .array~new; do i = 1 to f.0; o~append(f.i~substr(f.i~lastPos("/") + 1)); end; return o
::method get; use strict arg tenant, k; return cageRead(self~folder(tenant)"/"k)
::method put; use strict arg tenant, k, t; if \cageWrite(self~folder(tenant)"/"k, t) then call cageRefuse "INTERNAL", "the design was not kept"
::method drop; use strict arg tenant, k; call SysFileDelete self~folder(tenant)"/"k
::class CagePluginStore public subclass CageShelf
::method init; expose stores; stores = .directory~new
::method bind; expose stores; use strict arg tenant, s; if s == .nil then call cageRefuse "INTERNAL", "no store for this account"; stores[tenant~c2x] = s
::method release; expose stores; use strict arg tenant; stores~remove(tenant~c2x)
::method of private; expose stores; use strict arg tenant; s = stores[tenant~c2x]; if s == .nil then call cageRefuse "INTERNAL", "no store for this account"; return s
::method keys; use strict arg tenant; o = .array~new; do e over self~of(tenant)~entries; o~append(e["key"]); end; return o
::method get; use strict arg tenant, k; return self~of(tenant)~get(k)
::method put; use strict arg tenant, k, t; if \self~of(tenant)~put(k, t) then call cageRefuse "INTERNAL", "the design was not kept"
::method drop; use strict arg tenant, k; x = self~of(tenant)~remove(k)
