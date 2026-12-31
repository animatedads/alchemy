/* test_sphere.rex - every article named in the sphere exists, parses and names its sphere.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6); taken over for this sphere by Claude (Sonnet 5.6). */
root="packs/oorexx-pac/"; bad=0; n=0
s=.json~fromJsonFile(root"00-sphere.json")
do a over s["start_here"]
  x=.json~fromJsonFile(root"articles/"a".json"); n=n+1
  if x["id"]\==a | x["sphere"]\==s["id"] | x["version"]\==s["version"] | x["summary"]="" then do
    bad=bad+1; say "WRONG" a
  end
end
say n "articles," bad "wrong"
exit bad>0
::requires "json.cls"
