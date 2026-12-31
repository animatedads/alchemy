/* RulesOverrule.cls -- the part of RulesDesk that sees a rule for a place overruled by a newer one for a wider
 *  area. With LATEST the newest rule counts, and not the narrowest: that is right for opinions and easily a
 *  surprise for regions. It warns and changes nothing.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
::options digits 34
::requires "RulesCheck.cls"

::class RulesOverrule public mixinclass Object
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-24"
::constant overrulePairs 150
::constant overruleSteps 900

/* adds the warnings to the findings of a check. day: the first day to look at */
::method overruled
  use strict arg w, c, day
  e = w["endpoint"]; place = ""; def = w["record"]["definition"]["regions"]; if def == .nil | w["record"]["leaves"]~items < 2 then return; place = def["parameter"]~string
  leaves = w["record"]["leaves"]; none = .directory~new; where_ = .directory~new
  do u over e~rules
    if u~gives~items = 0 | u~mandatory then iterate; if u~until \== "" then if u~until < day then iterate
    s = .set~new; do x over leaves; x = x~string; if u~scope~hasIndex(place) then if u~scope[place]~matches(x, none) \== 1 then iterate; s~put(x); end; where_[u~id] = s
  end
  pairs = 0; steps = 0; left_ = .false; check = .RulesCheck~new(e)
  do o over e~outputs
    if e~combine[o] \== "LATEST" then iterate; judge = .nil
    do a over e~rules
      if \where_~hasIndex(a~id) | \a~gives~hasItem(o) then iterate; mine = where_[a~id]; if mine~items = 0 | mine~items = leaves~items then iterate
      do b over e~rules
        if \where_~hasIndex(b~id) | \b~gives~hasItem(o) then iterate; if b~from == "" | b~from <= a~from then iterate
        if a~until \== "" then if a~until < b~from then iterate; wide = where_[b~id]; if wide~items <= mine~items then iterate; if \mine~subset(wide) then iterate
        pairs = pairs + 1; if pairs > self~overrulePairs | steps > self~overruleSteps then do; left_ = .true; leave a; end
        if judge == .nil then do; any = e~withAny(o); judge = .RulesJudge~new(any); end
        both = .array~of(a, b); uses = .array~new; do u over both; do x over judge~needs(u); if \uses~hasItem(x) then uses~append(x); end; end
        cells = .RulesCells~new(any, check~ordered(uses), uses, day, check~hardFields(uses), .array~new)
        walk = .RulesWalk~new(judge, o, cells, .directory~new, day, 300, .nil, both); steps = steps + walk~steps
        hit = .nil; do x over walk~boxes; if x[1]["status"] == "CONFLICT" & x[1]["winners"]~items > 1 then do; hit = x; leave; end; end
        if hit == .nil then do; if walk~stopped then left_ = .true; iterate; end
        r = check~regionOf(o, cells, hit, "PROVED", .array~new); if r~hasIndex("unsure") then do; left_ = .true; iterate; end; c["findings"]~append(self~overruleSaid(w, a, b, mine, wide~items = leaves~items, o, r))
      end
    end
  end
  if left_ then c["findings"]~append(.RulesEndpoint~finding("NOTE", "OVERRULED_NOT_ALL", "", "not every rule for a place was compared with newer ones for a wider area: there are too many"))

::method overruleSaid private
  use strict arg w, a, b, mine, everywhere, o, r
  at = mine~makeArray~sort; t = at~section(1, 4)~makeString("L", ", "); if at~items > 4 then t = t "and" (at~items - 4) "more"
  ta = '"' || self~titleOf(w, a~id) || '"'; tb = '"' || self~titleOf(w, b~id) || '"'; n = w["record"]["meta"][b~id]["rule"]
  ex = .array~new; do k over r["example"]~allIndexes~sort; ex~append(k .RulesSay~json(r["example"][k])); end
  m = tb "is newer (from" .RulesField~pretty("DATE", b~from) || ") and for a wider area, so it overrules" ta "for" t || ": the newest rule counts, not the narrowest. For example on" r["asOf"] || ":" ex~makeString("L", ", ") || ". If" t "should keep" ta || ", put" n "again with exceptRegions, or put the rule for" t "again with a later day"
  f = .RulesEndpoint~finding("WARNING", "OVERRULES_PLACE", b~id, m); f["output"] = o; f["overrules"] = w["record"]["meta"][a~id]["rule"]; f["example"] = r["example"]; f["asOf"] = r["asOf"]; return f
