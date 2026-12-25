/* CornermanPlugins.cls -- NOT the core's file: a small stand-in with the same names, so that the unchanged plugin runs in the trial
 * without a Cornerman. The plugin in the real core is tested in its own package.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::requires "json.cls"
::class CmJsonBool public
::attribute value get
::method init; expose value; use strict arg value
::method true class; return self~new(.true)
::method false class; return self~new(.false)
::class CmJsonNum public
::attribute text get
::method init; expose text; use strict arg text
::class CmPluginSurface public
::method init; expose ctx; use strict arg ctx
::method context private; expose ctx; return ctx
::method toolArgs private; use strict arg tool, values; return values[1]
::method ok private; use strict arg d; return .array~of("OK", self~text(d))
::method failed private; use strict arg code, detail; e = .directory~new; e["code"] = code; e["detail"] = detail; return .array~of("NO", self~text(e))
::method run; use strict arg method, a; return self~send(method, a)
::method text private
  use strict arg x
  select
    when x~isA(.CmJsonBool) then return word("false true", x~value + 1)
    when x~isA(.CmJsonNum) then return x~text
    when x~isA(.array) then do; t = ""; do y over x; t = t || "," || self~text(y); end; return "[" || t~substr(2) || "]"; end
    when x~isA(.directory) then do; t = ""; do k over x~allIndexes~sort; t = t || ',"' || k || '":' || self~text(x[k]); end; return "{" || t~substr(2) || "}"; end
    otherwise return .JSON~new~toJSON(.JsonString~new(x~string))~changeStr("0a"x, "")
  end
::class TrialContext public
::method init; expose s; s = .TrialStore~new
::method account; return "trial"
::method now; return .DateTime~new~utcIsoDate~left(19) || "Z"
::method log; use strict arg t; return 1
::method meter; use strict arg id, n; return 1
::method store; expose s; use strict arg name; return s
::class TrialStore
::method init; expose d; d = .directory~new
::method get; expose d; use strict arg k; return d[k]
::method put; expose d; use strict arg k, v; d[k] = v~string; return .true
::method remove; expose d; use strict arg k; d~remove(k); return .true
::method entries; expose d; o = .array~new; do k over d~allIndexes~sort; e = .directory~new; e["key"] = k; e["value"] = d[k]; e["written"] = ""; o~append(e); end; return o
