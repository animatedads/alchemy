/* Adversarial sparse-window qualification for memory.fabric.sparse-array/0.1 */
call assertEq "ordinal exact", .MemoryFabricOrdinal~new("0003000000000000000000000000000")~value, "3000000000000000000000000000"

base=.MemoryFabricOrdinal~new("3000000000000000000000000000")
call assertEq "huge add exact", base~addSmall(200000)~value, "3000000000000000000000200000"
call assertEq "huge subtract exact", base~addSmall(200000)~subtract(base), "200000"
call assertTrue "huge compare", base~compare(.MemoryFabricOrdinal~new("2000000000000000000000000000"))>0

A=.MemoryFabricSparseArray~new("A",87)
t1=A~openCursor("T1","task-1","reader-1","30","1","200000",20000,"FORWARD")
t2=A~openCursor("T2","task-1","reader-2",base~value,base~value,base~addSmall(200000)~value,20000,"FORWARD")
call assertTrue "T1 opened", t1<>.nil
call assertTrue "T2 opened", t2<>.nil
call assertEq "two resident islands", A~residentExtents~items, 2
call assertEq "near state resident", A~stateAt("30"), "RESIDENT"
call assertEq "far state resident", A~stateAt(base~value), "RESIDENT"
call assertEq "middle is reference only", A~stateAt("999999999999999999999999"), "REFERENCE_ONLY"
/* 200000 + 200001 logical items: the astronomical gap costs no resident items. */
call assertEq "distance-independent residency", A~residentLogicalItemsText, "400001"

/* Event horizon belongs to T1, not to object A or T2. */
call assertTrue "T1 move near horizon", A~moveCursorTo("T1","185000")
call assertTrue "T1 horizon", t1~atEventHorizon
call assertTrue "T2 not horizon", \t2~atEventHorizon
call assertEq "only one horizon request", A~eventHorizonCursors~items, 1

/* Prefetch extends only T1.  The far reader remains an independent island. */
r=A~extendForwardWindow("T1",200000)
call assertEq "T1 extended", r~last~value, "400000"
call assertEq "still two islands", A~residentExtents~items, 2
call assertEq "gap still references", A~stateAt("999999999999999999999999"), "REFERENCE_ONLY"

/* Third reader overlaps T1.  Coalescing must not duplicate physical demand. */
t3=A~openCursor("T3","task-1","reader-3","250000","150000","350000",10000,"FORWARD")
call assertTrue "T3 opened", t3<>.nil
ext=A~residentExtents
call assertEq "overlap coalesced", ext~items, 2
call assertEq "near merged start", ext[1]~logicalRange~first~value, "1"
call assertEq "near merged end", ext[1]~logicalRange~last~value, "400000"
call assertEq "near reader count", ext[1]~readerCount, 2
call assertEq "coalesced resident count", A~residentLogicalItemsText, "600001"

/* Reader leaves: merged extent contracts to the remaining cursor demand. */
call assertTrue "close T1", A~closeCursor("T1")
ext=A~residentExtents
call assertEq "two islands after close", ext~items, 2
call assertEq "near contracted start", ext[1]~logicalRange~first~value, "150000"
call assertEq "near contracted end", ext[1]~logicalRange~last~value, "350000"

/* Add a fourth reader exactly adjacent to T3; adjacency coalesces. */
t4=A~openCursor("T4","task-1","reader-4","350001","350001","550000",10000,"FORWARD")
ext=A~residentExtents
call assertEq "adjacent coalesced", ext~items, 2
call assertEq "near adjacency end", ext[1]~logicalRange~last~value, "550000"
call assertEq "near adjacency readers", ext[1]~readerCount, 2
call assertTrue "far reader untouched", ext[2]~hasReader("T2")

/* Go far beyond the motivating example to flush out hidden numeric precision. */
monster="999999999999999999999999999999999999999999999999999999999999999999999999999999"
m=.MemoryFabricOrdinal~new(monster)
call assertEq "monster + 1 exact", m~addSmall(1)~value, "1000000000000000000000000000000000000000000000000000000000000000000000000000000"

say "PASS memory.fabric.sparse-array/0.1 arbitrary ordinal + multi-reader event horizons"
exit 0

assertTrue: procedure
  use arg label, condition
  if \condition then do
    say "FAIL" label
    exit 41
  end
  return

assertEq: procedure
  use arg label, actual, expected
  if actual<>expected then do
    say "FAIL" label "expected="expected "actual="actual
    exit 42
  end
  return

::requires "MemoryFabricSparseArray.cls"
