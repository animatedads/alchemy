/* test_sphere.rex - every article the sphere starts at exists, parses, names
 * the sphere and has a summary.  Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6),
 * after the test of oorexx_asm_machine_dotnet_sphere (Claude). */
root = "packs/oodialog-designer/"; bad = 0; n = 0
s = .json~fromJsonFile(root"00-sphere.json")
do a over s["start_here"]
  x = .json~fromJsonFile(root"articles/"a".json"); n = n + 1
  if x["id"] \== a | x["sphere"] \== s["id"] | x["summary"] = "" then do
    bad = bad + 1; say "WRONG" a
  end
end
say n "articles," bad "wrong"
exit bad > 0
::requires "json.cls"
