/* shared corpus, fatal on any wrong result */
m=.stream~new("shared/manifest.tsv")
m~open("READ")
n=0; bad=0
do while m~lines>0
  parse value m~linein with filename "09"x mode "09"x expected
  if filename="" then iterate
  s=.stream~new("shared/"||filename)
  s~open("READ")
  source=s~charin(1,s~chars); s~close
  result=runCase(source)
  n+=1
  ok=0
  if result[1]==mode then do
    if mode="RETURN" then ok=result[2]==expected
    else ok=pos(expected||":",result[2])>0
  end
  if ok then say "PASS" filename mode expected
  else do
    bad+=1
    say "FAIL" filename mode expected "got" result[1] result[2]
  end
end
m~close
say n "cases," bad "failures"
exit (bad>0)

::routine runCase
  use strict arg source
  engine=.CEngine~new
  engine~stepLimit=100000
  signal on syntax name refused
  v=engine~run(source)
  return .array~of("RETURN",v)
  refused:
  return .array~of("REFUSE",condition("O")~message)
::requires "src/CInterpreter.cls"
