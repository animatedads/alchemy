/* test_sphere.rex - every article named in the sphere exists, parses and names its sphere.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6) for oorexx_asm_machine_sphere; taken over for this sphere by Claude (Fable 5.2). */
root="packs/oorexx-asm-machine-dotnet/"; bad=0; n=0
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
