/* test_names.rex -- every tool named in COLLISIONS.md exists, and every title quoted after it is its title. CN01 to CN03.
 *  Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 2026-12-31. */
root = value("ALCHEMY_REPO_ROOT", , "ENVIRONMENT"); here = .File~new(.context~package~name)~parentFile~parent
titles = .directory~new; n = 0
do p over .array~of("oorexx_cornerman_rules_v0.1-dev27", "oorexx_cornerman_vat_v0.1-dev11", "oorexx_cornerman_effects_v0.1-dev8", "oorexx_cornerman_cases_v0.1-dev6", "oorexx_cornerman_grounds_v0.1-dev10", "oorexx_cornerman_sheet_v0.1-dev2")
  s = .stream~new(root"/packages/"p"/cornerman.plugin.json"); if s~open("read") \== "READY:" then do; say "CN01 FAIL no manifest" p; exit 1; end
  m = .json~new~fromJson(s~charin(1, s~chars)); s~close
  do t over m["tools"]; titles[t["name"]] = t["title"]; n = n + 1; end
end
s = .stream~new(here"/COLLISIONS.md"); text = s~charin(1, s~chars); s~close
names = 0; quoted = 0; bad = ""; rest = text
do while rest~pos("`") > 0
  parse var rest . "`" name "`" rest
  if name~pos(".") = 0 | name~pos(" ") > 0 | name~pos("/") > 0 | name~right(4) == ".rex" then iterate
  names = names + 1
  if \titles~hasIndex(name) then do; bad = bad "unknown:"name; iterate; end
  if rest~left(3) == ' ("' then do
    parse var rest ' ("' title '")' .
    quoted = quoted + 1; if title \== titles[name] then bad = bad "title:"name
  end
end
if n = 92 then say "CN01 PASS 92 tools"; else say "CN01 FAIL" n "tools"
if names > 30 & pos("unknown:", bad) = 0 then say "CN02 PASS" names "names"; else say "CN02 FAIL" names bad
if quoted > 25 & pos("title:", bad) = 0 then say "CN03 PASS" quoted "titles"; else say "CN03 FAIL" quoted bad
exit \(n = 92 & names > 30 & quoted > 25 & bad == "")
::requires "json.cls"
