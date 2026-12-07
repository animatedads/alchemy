/* Qualification: live per-instance AT projection + selected-block horizons. */
A=.MemoryFabricSparseArray~new("A",91)
alias=A
base=.MemoryFabricOrdinal~new("3000000000000000000000000000")
farEnd=base~addSmall(200000)

/* Data values are sparse qualification values; the production resolver can
 * replace fabricBaseAt without changing horizon semantics. */
A~putValue("20","near-20")
A~putValue("199979","before-horizon")
A~putValue("199980","at-horizon")
A~putValue("199981","after-horizon")
A~putValue(base~value,"far-start")
farTrigger=.MemoryFabricOrdinal~new(farEnd~subtract(.MemoryFabricOrdinal~new("20")))
A~putValue(farTrigger~value,"far-horizon")

/* Same logical object, two independently selected resident blocks. */
t1=A~openCursor("T1","task-1","reader-1","20","1","200000",20,"FORWARD")
t2=A~openCursor("T2","task-1","reader-2",base~value,base~value,farEnd~value,20,"FORWARD")

/* Before projection, AT remains a plain read and emits no paging demand. */
call assertEq "baseline value", A~at("199980"), "at-horizon"
call assertEq "baseline no demand", A~activeHorizonDemands~items, 0
classBefore=A~class~id
pg=A~armHorizonProjection
call assertTrue "projection armed", A~horizonProjected
call assertTrue "projection generation advanced", pg>1
call assertTrue "same object identity", alias==A
call assertEq "same class identity", A~class~id, classBefore

/* Ordinary access is deliberately silent. */
call assertEq "ordinary read", A~at("20"), "near-20"
call assertEq "ordinary no demand", A~activeHorizonDemands~items, 0
call assertEq "pre-horizon read", A~at("199979"), "before-horizon"
call assertEq "still no demand", A~activeHorizonDemands~items, 0

/* Crossing the selected block's trigger creates exactly one demand. */
call assertEq "horizon read", A~at("199980"), "at-horizon"
d=A~activeHorizonDemands
call assertEq "one near demand", d~items, 1
near=d[1]
call assertEq "near requested first", near~requestedRange~first~value, "200001"
call assertEq "near requested last", near~requestedRange~last~value, "400000"
call assertEq "near participants", near~participantCount, 1

/* Reads beyond N do not create an event storm. */
call assertEq "second horizon read", A~at("199981"), "after-horizon"
call assertEq "deduped near demand", A~activeHorizonDemands~items, 1

/* A second cursor on the same selected block joins the existing demand. */
t3=A~openCursor("T3","task-1","reader-3","199980","1","200000",20,"FORWARD")
call assertEq "join read", A~at("199980"), "at-horizon"
d=A~activeHorizonDemands
call assertEq "still one near demand", d~items, 1
call assertEq "coalesced participants", d[1]~participantCount, 2

/* The huge distant block creates a second independent demand; no middle data. */
call assertEq "far horizon read", A~at(farTrigger~value), "far-horizon"
d=A~activeHorizonDemands
call assertEq "two independent islands demand", d~items, 2
call assertEq "astronomical gap reference only", A~stateAt("999999999999999999999999"), "REFERENCE_ONLY"

/* Satisfy and re-arm by moving the selected near window forward. */
call assertTrue "satisfy near", A~satisfyHorizonDemand(near~demandId)
r=A~extendForwardWindow("T1",200000)
call assertEq "new near end", r~last~value, "400000"
A~putValue("399980","next-horizon")
call assertEq "next block horizon read", A~at("399980"), "next-horizon"
call assertTrue "new demand exists", A~activeHorizonDemands~items>=2

/* Removing projection restores baseline AT without replacing the object. */
pg2=A~disarmHorizonProjection
call assertTrue "projection disarmed", \A~horizonProjected
call assertTrue "projection generation advanced again", pg2>pg
call assertTrue "still same object after disarm", alias==A
before=A~activeHorizonDemands~items
A~putValue("399981","plain-again")
call assertEq "plain read restored", A~at("399981"), "plain-again"
call assertEq "disarmed read emits nothing", A~activeHorizonDemands~items, before

say "PASS memory.fabric horizon AT live behaviour projection + coalesced selected-block events"
exit 0

assertTrue: procedure
  use arg label, condition
  if \condition then do
    say "FAIL" label
    exit 51
  end
  return

assertEq: procedure
  use arg label, actual, expected
  if actual<>expected then do
    say "FAIL" label "expected="expected "actual="actual
    exit 52
  end
  return

::requires "MemoryFabricSparseArray.cls"
