/* Exact lookup + full wire packet encode. Measures process-local, not network. */
parse arg n
if n == "" then n = 10000
snap = .DnsLabLoader~load("fixtures/lab.zone")
f = .stream~new("fixtures/wire_vectors.tsv")
f~open("READ")
parse value f~linein with label mode query expected
f~close
query = x2c(query)
expected = x2c(expected)
if snap~answer(query) \== expected then exit 1
call time "R"
do i=1 to n
  response = snap~answer(query)
end
elapsed = time("E")
if response \== expected then exit 1
if elapsed <= 0 then exit 2
say "BENCH" n "queries in" elapsed "s =" format(n/elapsed,,1) "queries/s (serial, in-process)"
exit 0
::requires "DnsLabLoader.cls"
