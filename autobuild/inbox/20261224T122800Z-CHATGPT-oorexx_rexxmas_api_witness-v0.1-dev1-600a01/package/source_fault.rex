parse arg file failName ordinal
s=.stream~new(file); s~open("read"); source=s~charin(1,s~chars); s~close
e=.CEngine~new
if failName\=="none" then e~injectAllocationFailure(failName,ordinal)
signal on syntax name refused
v=e~run(source)
say "RETURN" v e~heapLeaks~items
exit 0
refused:
say "REFUSE" condition("O")~message
exit 0
::requires "CInterpreter.cls"
