/* Sealed fixture/expectations REQ-00008479. */
s=.CaSlamRegistry~scan("tests/super","SuperFixture","Super-line",1,"fixture:sealed-REQ-00008479")
g=.CaGraph~new
if g~attach(s)\=="OK" then exit 1
direct=g~impact("SuperFixture.Target.invoke",20,1)
if direct~PROVEN\==1 then exit 1
r=g~impact("SuperFixture.Target.invoke",3,2)
if r~PROVEN\==3 | r~ROWS~items\==3 then exit 1
seen=.set~new
do row over r~ROWS
  say row~CONSUMER row~LINE row~DEPTH row~PROOF
  if row~EVIDENCE\=="PROVEN_SOURCE_PATH" | row~FILE_HASH~length\==64 | row~SOURCE_ID\=="fixture:sealed-REQ-00008479" then exit 1
  if row~DEPTH==1 then do
    if row~CONSUMER\=="SuperFixture.Parent.semanticAction" | row~LINE\==7 then exit 1
  end
  else do
    if row~DEPTH\==2 | row~CONSUMER\=="SuperFixture.Child.semanticAction" then exit 1
    if row~TARGET\=="SuperFixture.Parent.semanticAction" | row~PROOF~pos("EXPLICIT_SUPER")==0 | row~VIA~pos("SuperFixture.Target.invoke")==0 then exit 1
    seen~put(row~LINE)
  end
end
if seen~items\==2 | \seen~hasIndex(10) | \seen~hasIndex(11) then exit 1
say "PASS 1 direct plus 2 indirect :super paths; proof tier exact, decoy/quote excluded"
exit 0
::requires "CodeAssist.cls"
