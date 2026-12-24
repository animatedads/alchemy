/* check_named.rex -- every package that the documents and settings name is there.
 *  A changed version number once named an engine that never existed.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
root = value("ALCHEMY_REPO_ROOT", , "ENVIRONMENT"); if root == "" then do; say "FAIL check_named: ALCHEMY_REPO_ROOT is not set"; exit 1; end
own = "oorexx_cornerman_rules_v"; good = "abcdefghijklmnopqrstuvwxyz0123456789_"; bad = 0; seen = .set~new
do f over .array~of("README.md", "integration.json", "cornerman.plugin.json", "tests/run_core.sh", "CmRulesSurface.cls")
  s = .stream~new(f); t = s~charIn(1, s~chars)~changeStr(" v0.", "_v0."); s~close; p = 0
  do forever
    p = t~pos("_v0.", p + 1); if p = 0 then leave
    a = p; do while a > 1; if good~pos(t~subChar(a - 1)) = 0 then leave; a = a - 1; end
    b = p + 4; do while b <= t~length; if t~subChar(b)~verify("0123456789abcdefghijklmnopqrstuvwxyz.-") > 0 then leave; b = b + 1; end
    n = t~substr(a, b - a)~strip("T", ".")~strip("T", "-"); if n~left(1) == "_" | n~left(own~length) == own | seen~hasIndex(n) then iterate; seen~put(n)
    if n~pos("oorexx_") = 0 & n~pos("wire_") = 0 & n~pos("runtime_") = 0 then iterate
    if \SysFileExists(root || "/packages/" || n) then do; bad = bad + 1; say f "names" n || ", and there is no such package"; end
  end
end
if bad = 0 then say "PASS check_named:" seen~items "names"; else say "FAIL check_named:" bad; exit bad > 0
