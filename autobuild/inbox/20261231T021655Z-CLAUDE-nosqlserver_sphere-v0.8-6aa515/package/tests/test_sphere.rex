/* test_sphere.rex - every article named in the sphere exists, parses and names its sphere; no article file is unnamed.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
root="packs/nosqlserver/"; bad=0; n=0
s=.json~fromJsonFile(root"00-sphere.json")
sections=.set~new; do x over s["sections"]; sections~put(x["id"]); end
do a over s["start_here"]
  x=.json~fromJsonFile(root"articles/"a".json"); n=n+1
  if x["id"]\==a | x["sphere"]\==s["id"] | x["version"]\==s["version"] | x["summary"]="" | \sections~hasIndex(x["section"]) then do
    bad=bad+1; say "WRONG" a
  end
end
files=SysFileTree(root"articles/*.json", "F.", "FO")
if F.0 \= n then do; bad=bad+1; say "WRONG:" F.0 "files," n "named"; end
say n "articles," bad "wrong"
exit bad>0
::requires "json.cls"
