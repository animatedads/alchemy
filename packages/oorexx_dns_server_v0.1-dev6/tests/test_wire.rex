use strict arg zonePath="fixtures/lab.zone", vectorsPath="fixtures/wire_vectors.tsv"
snap = .DnsLabLoader~load(zonePath)
file = .stream~new(vectorsPath)
if file~open("READ") \== "READY:" then exit 2
checks = 0
do while file~lines > 0
  parse value file~linein with label transport query expected
  result = snap~answer(x2c(query),transport == "TCP")
  if expected == "DROP" then do
    if result \== .nil then do; say "FAIL" label "expected drop"; exit 1; end
  end
  else do
    if result == .nil then do; say "FAIL" label "unexpected drop"; exit 1; end
    if c2x(result) \== translate(expected) then do
      say "FAIL" label
      say "expected" translate(expected)
      say "actual  " c2x(result)
      exit 1
    end
  end
  checks += 1
end
file~close
say "PASS" checks "independent DNS byte-exact vectors"
exit 0
::requires "DnsLabLoader.cls"
