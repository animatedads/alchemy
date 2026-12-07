/* Qualification: sparse physical backing must scale with material content, not
 * with astronomical logical ordinal distance. */
map=.MemoryFabricSparseBackingMap~new("A")
page=2097152
huge="100000000000000000000000000000000000000000000000000000000000000000000000000000000"
h=.MemoryFabricOrdinal~new(huge)
farLast=h~addSmall(2097151)

/* Three real pages near the beginning, an absurd hole, then three real pages. */
map~addExtent("1","2097152","DATA","mu:block:1",page)
map~addExtent("2097153","4194304","DATA","mu:block:2",page)
map~addExtent("4194305","6291456","DATA","mu:block:3",page)
holeFirst=.MemoryFabricOrdinal~new("6291456")~successor
map~addExtent(holeFirst,h~predecessor,"HOLE")
map~addExtent(h, h~addSmall(2097151),"DATA","mu:block:4",page)
map~addExtent(h~addSmall(2097152),h~addSmall(4194303),"DATA","mu:block:5",page)
map~addExtent(h~addSmall(4194304),h~addSmall(6291455),"DATA","mu:block:6",page)

call assertEq "physical before",map~physicalBytes,6*page
call assertEq "extent count before",map~extentCount,7
snap=map~snapshot
oldGen=snap~generation
call assertEq "old snapshot sees explicit hole",snap~stateAt("999999999999999999999999999999"),"HOLE"

r=map~crunch
call assertEq "one hole descriptor elided",r["holes_elided"],1
call assertEq "six physical extents remain",map~extentCount,6
call assertEq "physical unchanged",map~physicalBytes,6*page
call assertTrue "generation advanced",map~generation>oldGen
call assertEq "gap remains hole by absence",map~stateAt("999999999999999999999999999999"),"HOLE"
call assertEq "old snapshot retained",snap~extentCount,7

/* Content sparsity inside a window becomes a transfer vector, not a monolith. */
v=.MemoryFabricSparseBackingMap~new("V")
v~addExtent("100000","149999","DATA","mu:d1",4096)
v~addExtent("150000","199999","ZERO")
v~addExtent("200000","249999","REFERENCE","storage://checkpoint/42")
v~addExtent("250000","300000","DATA","mu:d2",4096)
plan=v~transferPlan("100000","300000")
call assertEq "vector segment count",plan~items,4
call assertEq "segment1",plan[1]~action,"DMA_DATA"
call assertEq "segment2",plan[2]~action,"SYNTH_ZERO"
call assertEq "segment3",plan[3]~action,"RESOLVE_REFERENCE"
call assertEq "segment4",plan[4]~action,"DMA_DATA"

say "PASS sparse backing crunch: 10^80 logical space, six real pages, exact transfer vector"
exit 0

assertTrue: procedure
  use arg label, condition
  if \condition then do; say "FAIL" label; exit 61; end
  return
assertEq: procedure
  use arg label, actual, expected
  if actual<>expected then do; say "FAIL" label "expected="expected "actual="actual; exit 62; end
  return

::requires "MemoryFabricSparseBacking.cls"
