/* Oracle is externally pre-sealed in tests/precision/expected.txt.
 * Only the two known true source paths count in the proven tier. */
s=.CaSlamRegistry~scan("tests/precision","Fixture","Fixture-line",1,"fixture:sealed-REQ-00008455")
g=.CaGraph~new
if g~attach(s)\=="OK" then exit 1
r=g~impact("Fixture.Target.dispatch",100,1)
trueCallers=.set~of("Fixture.Factory.direct"~upper,"Fixture.Door.handle"~upper)
proved=.set~new; tp=0; fp=0
do row over r~ROWS
  if row~EVIDENCE\=="PROVEN_SOURCE_PATH" then iterate
  say "PROVED" row~CONSUMER row~LINE row~PROOF
  if row~FILE_HASH~length\==64 | row~SOURCE_ID\=="fixture:sealed-REQ-00008455" | row~PROOF==.nil | row~PROOF=="" then exit 1
  if proved~hasIndex(row~CONSUMER~upper) then exit 1
  proved~put(row~CONSUMER~upper)
  if trueCallers~hasIndex(row~CONSUMER~upper) then do
    if row~CONSUMER~upper=="FIXTURE.DOOR.HANDLE" & row~LINE\==13 then exit 1
    if row~CONSUMER~upper=="FIXTURE.FACTORY.DIRECT" & row~LINE\==21 then exit 1
    tp+=1
  end
  else fp+=1
end
fn=trueCallers~items-tp
say "TP="||tp "FP="||fp "FN="||fn
if tp\==2 | fp\==0 | fn\==0 then exit 1
short=g~impact("Fixture.Target.dispatch",2,1)
if short~ROWS~items\==2 then exit 1
do row over short~ROWS
  if row~EVIDENCE\=="PROVEN_SOURCE_PATH" then exit 1
end
say "PASS precision=2/2 recall=2/2 ranked proof tier first"
exit 0
::requires "CodeAssist.cls"
