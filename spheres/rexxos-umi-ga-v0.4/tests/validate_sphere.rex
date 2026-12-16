/* validate_sphere.rex -- static validation of the rexxos-umi-ga sphere (shape, ids, provenance form).
   Architecture: Tom Dyer.  Validator: Claude (Opus 5.5), 15 Dec 2026; v0.4 (dev2.1) 16 Dec 2026.  ooRexx's own json.cls; no Python.
   It does not qualify the LLM Gopher loader or the package; it checks the sphere before Autobuild publishes it. */
root = filespec("location", .context~package~name)"../"
pack = root"packs/rexxos-umi-ga/"
pass = 0; fail = 0
meta = .json~fromJsonFile(pack"00-sphere.json")
policy = .json~fromJsonFile(pack"01-access-policy.json")
profile = .json~fromJsonFile(root"profiles/rexxos-umi-ga.json")
corpus = .json~fromJsonFile(pack"corpora/umiga.lessons.json")
call check meta["kind"] == "sphere" & meta["id"] == "rexxos-umi-ga", "sphere identity"
call check meta["access_policy"] == policy["id"] & policy["kind"] == "access-policy", "access policy bound"
readOnly = .true
do rule over policy["rules"]
  if rule["effect"] \== "allow" then readOnly = .false
  if rule["actions"]~items \= 1 then readOnly = .false
  else if rule["actions"][1] \== "read" then readOnly = .false
end
call check readOnly, "policy grants read only"
call check profile["id"] == meta["id"] & profile["packs"]~hasItem("packs/rexxos-umi-ga"), "profile names the pack"
call check corpus["kind"] == "corpus" & corpus["sphere"] == meta["id"] & corpus["records"]~items >= 5, "lessons corpus"
ids = .set~new
call SysFileTree pack"articles/*.json", "f.", "FO"
call check f.0 = 7, "seven articles"
do i = 1 to f.0
  a = .json~fromJsonFile(f.i)
  ids~put(a["id"])
  ok = a["kind"] == "article" & a["sphere"] == meta["id"] & length(a["summary"]) > 70
  ok = ok & a["invariants"]~items > 0 & a["provenance"]~items > 0
  do p over a["provenance"]
    if p["artifact"] \== "packages/rexxos_umi_ga_v0.1-dev2.1" then ok = .false
    if length(p["sha256"]) \= 64 | verify(p["sha256"], "0123456789abcdef") \= 0 then ok = .false
    if left(p["member"], length(p["artifact"]) + 1) \== p["artifact"]"/" then ok = .false
  end
  call check ok, "article" a["id"]
end
allStart = .true
do s over meta["start_here"]
  if \ids~hasIndex(s) then allStart = .false
end
call check allStart, "every start_here article exists"
say "RESULT pass="pass "fail="fail
exit fail > 0

check: procedure expose pass fail
  use arg ok, what
  if ok then do; pass += 1; say "PASS" what; end
  else do; fail += 1; say "FAIL" what; end
  return

::requires "json.cls"
