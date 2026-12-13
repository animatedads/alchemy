/* check_sphere.rex: structural check of a Gopher sphere.
 * Every pack and profile JSON parses with ooRexx json.cls; the expected number
 * of articles is there; each has a title, a summary and provenance; each names
 * this sphere; start_here names an existing article.
 * Architecture: Tom Dyer. Author: Claude (Opus 5.5), 2026-12-13 (after the
 * oodialog-wasm sphere check by Claude (Fable 5.2)).
 * Use: rexx tests/check_sphere.rex root sphereId articleCount   exit 0 PASS, 1 FAIL */
parse arg root sphereId wanted
if root = "" | sphereId = "" | \datatype(wanted, "W") then call fail "use: check_sphere.rex root sphereId articleCount"
call SysFileTree root"/packs/*.json", "f.", "FSO"
call SysFileTree root"/profiles/*.json", "p.", "FSO"
files = .array~new
do i = 1 to f.0
  files~append(f.i)
end
do i = 1 to p.0
  files~append(p.i)
end
articles = .directory~new
start = ""
count = 0
do name over files
  s = .stream~new(name)
  s~open("read")
  text = s~charin(1, s~chars)
  s~close
  signal on syntax name bad
  doc = .json~fromJson(text)
  signal off syntax
  count = count + 1
  if \doc~isA(.directory) then iterate
  if doc["kind"] == "article" then do
    id = doc["id"]
    articles[id] = doc
    do field over .array~of("title", "summary")
      if doc[field] == .nil then call fail "article" id "has no" field
      if doc[field]~length < 20 then call fail "article" id "has a" field "that is too short"
    end
    if doc["sphere"] \== sphereId then call fail "article" id "names sphere" doc["sphere"]", not" sphereId
    if doc["provenance"] == .nil then call fail "article" id "has no provenance"
    if doc["provenance"]~items < 1 then call fail "article" id "has no evidence"
  end
  if doc["kind"] == "sphere" then do
    if doc["id"] \== sphereId then call fail "sphere id is" doc["id"]", not" sphereId
    start = doc["start_here"][1]
  end
end
if articles~items \= wanted then call fail "expected" wanted "articles, found" articles~items
if start == "" then call fail "the sphere names no start_here article"
if \articles~hasIndex(start) then call fail "start_here names" start", which is not an article"
say "PASS" sphereId "sphere:" count "JSON documents parse," articles~items "articles with evidence, start_here" start
exit 0
bad:
  say "FAIL JSON does not parse:" name "rc="rc "sigl="sigl "condition="condition("C") condition("D")
  exit 1
fail:
  parse arg why
  say "FAIL" why
  exit 1
::requires "json.cls"
