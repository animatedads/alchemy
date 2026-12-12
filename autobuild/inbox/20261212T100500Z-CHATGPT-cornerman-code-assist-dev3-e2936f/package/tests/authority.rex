/* Architecture Tom Dyer; coding ChatGPT. Pre-implementation seal REQ-00009613. */
s=.CaSlamRegistry~scan("tests/precision","Fixture","Fixture-line",1,"fixture:authority")
raw=s~asText
r=.CaShard~fromText(raw)
call check "A01", r~asText==raw & r~header[7]=="fixture:authority" & r~header[8]=="OBSERVED" & r~rows~items=s~rows~items
h=s~header; rows=s~rows
h[8]="SSC_ACCEPTED"
call check "A02a", rejectedConstructor(h,rows)
forged=changestr("|OBSERVED"||"0a"x,raw,"|SSC_ACCEPTED"||"0a"x)
call check "A02b", forged\==raw & rejectedText(forged)
file=SysTempFileName("/tmp/ca-authority-??????.psv")
f=.stream~new(file); f~open("WRITE REPLACE"); f~charout(forged); f~close
rejected=rejectedFile(file); call SysFileDelete file
call check "A02c", rejected
h=s~header; rows=s~rows
fresh=.CaShard~new(h,rows)
h[7]="forged"; h[8]="SSC_ACCEPTED"; rows[1][2]="forged.cls"; rows~append(.array~of("F","extra.cls","fake"))
call check "A03", fresh~asText==raw
h=fresh~header; rows=fresh~rows
h[8]="SSC_ACCEPTED"; rows[1][2]="forged.cls"
call check "A04", fresh~asText==raw
pool=.CaGraph~new
call check "A05a", pool~attach(fresh)=="OK"
before=pool~lookup("Fixture.Target.dispatch")~ROWS[1]
h=fresh~header; rows=fresh~rows
h[7]="forged"; h[8]="SSC_ACCEPTED"
/* Mutate the actual symbol record, not just a file row copied into a map. */
do row over rows
  if row[1]\=="S" then iterate
  if row[2]\=="Fixture.Target.dispatch" then iterate
  row[10]="forged.cls"
  row[8]=copies("0",64)
end
after=pool~lookup("Fixture.Target.dispatch")~ROWS[1]
call check "A05b", after~AUTHORITY=="OBSERVED" & after~SOURCE_ID==before~SOURCE_ID & after~FILE_HASH==before~FILE_HASH & after~PATH==before~PATH & after~CONTRACT_HASH==before~CONTRACT_HASH
say "PASS authority and immutable evidence"
exit 0
check:
  use arg id,ok
  if \ok then do
    say "FAIL" id
    exit 1
  end
  say "PASS" id
  return
rejectedConstructor: procedure
  use arg h,rows
  signal on syntax name rejectedCtor
  unused=.CaShard~new(h,rows)
  return .false
rejectedCtor: return condition("O")["CODE"]=="88.900"
rejectedText: procedure
  use arg raw
  signal on syntax name rejectedRaw
  unused=.CaShard~fromText(raw)
  return .false
rejectedRaw: return condition("O")["CODE"]=="88.900"
rejectedFile: procedure
  use arg file
  signal on syntax name rejectedLoad
  unused=.CaShard~load(file)
  return .false
rejectedLoad: return condition("O")["CODE"]=="88.900"
::requires "CodeAssist.cls"
