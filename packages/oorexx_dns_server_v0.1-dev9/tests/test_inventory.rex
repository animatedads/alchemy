snap = .DnsLabLoader~load("fixtures/rr_data_lab.zone",.true)
file = .stream~new("fixtures/rr_data_vectors.tsv")
if file~open("READ") \== "READY:" then exit 2
checks=0
do while file~lines>0
  parse value file~linein with label mode query expected
  response=snap~answer(x2c(query),mode=="TCP")
  if response==.nil then do; say "FAIL" label "no answer"; exit 1; end
  if c2x(response)\==translate(expected) then do; say "FAIL" label; exit 1; end
  checks+=1
end
file~close
call check refused("fixtures/rr_data_lab.zone"),"gated RR profile not permitted in ordinary zone"
file=.stream~new("fixtures/reverse_vectors.tsv")
file~open("READ")
do while file~lines>0
  parse value file~linein with zone label mode query expected
  snap=.DnsLabLoader~load("fixtures/"||zone||".zone")
  call check c2x(snap~answer(x2c(query)))==translate(expected),label
  checks+=1
end
file~close
/* Every named registry type has an explicit classification and resolves
   both by mnemonic and numerically. */
file=.stream~new("docs/RR_TYPE_INVENTORY.tsv")
file~open("READ")
ignore=file~linein
types=0
do while file~lines>0
  parse value file~linein with code mnemonic kind
  call check .DnsTypes~code(mnemonic)=code,"registry mnemonic" mnemonic
  call check .DnsTypes~mnemonic(code)==mnemonic,"registry code" code
  if kind=="META_OR_UNIMPLEMENTED_DELEGATION" then call check \.DnsTypes~dataType(code),"non-data type" code
  else do
    call check .DnsTypes~dataType(code),"data type" code
    if kind=="LAB_DATA_ONLY_SEMANTICS_PENDING" then call check .DnsTypes~specialSemantics(code),"special policy" code
  end
  types+=1
end
file~close
say "PASS" checks "gated RR data/reverse DNS vectors;" types "IANA type mappings and classifications"
exit 0
refused: procedure
  use strict arg path
  signal on syntax name rejected
  snap=.DnsLabLoader~load(path)
  return .false
rejected:
  return .true
check: procedure
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  return
::requires "DnsLabLoader.cls"
::requires "DnsTypes.cls"
