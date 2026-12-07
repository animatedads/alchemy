/* Qualification: event horizon is placed from measured rate/latency, while AT
 * still only emits a demand once the selected block threshold is crossed. */
A=.MemoryFabricSparseArray~new("adaptive",10)
A~putValue("179999","before")
A~putValue("180000","trigger")
c=A~openCursor("C1","task","reader","1","1","200000",20,"FORWARD")
A~armHorizonProjection

/* 100k items/s * 100ms * safety 2 = 20,000 item warning distance. */
d=A~adaptCursorHorizon("C1",100000,100,2,1,100000)
call assertEq "adaptive distance",d,20000
call assertEq "threshold",A~cursorHorizonThreshold("C1")~value,"180000"
call assertEq "before value",A~at("179999"),"before"
call assertEq "before silent",A~activeHorizonDemands~items,0
call assertEq "trigger value",A~at("180000"),"trigger"
call assertEq "one demand",A~activeHorizonDemands~items,1

/* Faster acquisition narrows a fresh cursor's horizon. */
B=.MemoryFabricSparseArray~new("fast",11)
B~putValue("199990","fast-trigger")
B~openCursor("C2","task","reader","1","1","200000",20,"FORWARD")
B~armHorizonProjection
d2=B~adaptCursorHorizon("C2",1000,10,1,1,1000)
call assertEq "fast distance",d2,10
call assertEq "fast threshold",B~cursorHorizonThreshold("C2")~value,"199990"
call assertEq "fast trigger",B~at("199990"),"fast-trigger"
call assertEq "fast one demand",B~activeHorizonDemands~items,1

say "PASS adaptive event horizon from observed consumption rate and transfer latency"
exit 0

assertEq: procedure
  use arg label, actual, expected
  if actual<>expected then do; say "FAIL" label "expected="expected "actual="actual; exit 71; end
  return

::requires "MemoryFabricSparseArray.cls"
