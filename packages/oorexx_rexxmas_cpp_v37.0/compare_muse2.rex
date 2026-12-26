m=.stream~new("../c-rexxmas2/c-side-v02/shared/manifest.tsv")
m~open("READ")
do while m~lines>0
  parse value m~linein with filename "09"x mode "09"x expected
  if filename="" then iterate
  s=.stream~new("../c-rexxmas2/c-side-v02/shared/"||filename)
  s~open("READ"); source=s~charin(1,s~chars); s~close
  r=trial(source)
  say filename mode expected "=>" r
end
::routine trial
  use strict arg source
  e=.CppEngine~new
  e~stepLimit=100000
  signal on syntax name refused
  v=e~run(source)
  return "RETURN" v~value
  refused:
  return "REFUSE" condition("O")~message
::requires "src/CppInterpreter.cls"
