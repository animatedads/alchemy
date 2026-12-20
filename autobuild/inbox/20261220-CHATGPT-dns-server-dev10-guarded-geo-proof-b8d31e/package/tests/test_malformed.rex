snap = .DnsLabLoader~load("fixtures/lab.zone")
/* A deterministic hostile-wire battery; no network or arbitrary external data. */
seed = random(0,255,20261205)
do i = 1 to 5000
  size = random(0,150)
  packet = ""
  do j = 1 to size
    packet ||= d2c(random(0,255),1)
  end
  response = snap~answer(packet)
  if response <> .nil then do
    if length(response) < 12 | length(response) > 512 then do
      say "FAIL response size" i
      exit 1
    end
    if left(response,2) \== left(packet,2) then do
      say "FAIL transaction id" i
      exit 1
    end
    if c2d(substr(response,3,2)) < 32768 then do
      say "FAIL response flag" i
      exit 1
    end
  end
end
say "PASS 5000 deterministic malformed-wire cases"
exit 0
::requires "DnsLabLoader.cls"
