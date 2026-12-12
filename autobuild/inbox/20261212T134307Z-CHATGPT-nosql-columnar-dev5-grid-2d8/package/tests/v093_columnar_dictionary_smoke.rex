/* Physical codec acceptance: no SQL-parser stand-in. */
a=.array~new
b=.array~new
c=.array~new
do i=1 to 120
  if i // 2 = 0 then a~append("station 17")
  else a~append("station 21")
  b~append("same")
  if i // 3 = 0 then c~append(.nil)
  else c~append(x2c("000AFF"))
end
enc=.NoSQLColumnarCodec~encode(a)
if enc~left(2) \= "D|" then call fail "alternating values must choose dictionary"
if enc~length >= ("P|120"~length + 120*23) then call fail "dictionary compression"
restored=.NoSQLColumnarCodec~decode(enc)
if restored~items \= a~items then call fail "dictionary cardinality"
do i=1 to a~items
  if restored[i] \== a[i] then call fail "dictionary value"
end
runs=.NoSQLColumnarCodec~encode(b)
if runs~left(2) \= "R|" then call fail "constant run length"
do input over .array~of(a,b,c)
  bytes=.NoSQLColumnarCodec~encode(input)
  decoded=.NoSQLColumnarCodec~decode(bytes)
  if decoded~items \= input~items then call fail "roundtrip count"
  do n=1 to input~items
    if input[n] == .nil then do
      if decoded[n] \== .nil then call fail "NULL fidelity"
    end
    else if decoded[n] \== input[n] then call fail "binary/octet fidelity"
  end
end
if \bad("D|3|2|H3137|H3231|1|9|1") then call fail "invalid dictionary index"
if \bad("D|3|2|H3137|H3231|1|1") then call fail "truncated dictionary"
if \bad("R|1|1000000000:H31") then call fail "run amplification guard"
if \bad("P|1|H31|H32") then call fail "overlong literal"
say "PASS v0.93 dictionary/run/plain encodings, NULL/octets and corruption rejection"
exit 0
fail: procedure
  use arg reason
  say "FAIL" reason
  exit 1
bad: procedure
  use arg payload
  signal on syntax name caught
  ignore=.NoSQLColumnarCodec~decode(payload)
  signal off syntax
  return .false
caught:
  signal off syntax
  return .true
::requires "../src/NoSQLServerColumnar.cls"
