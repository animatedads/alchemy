/* BenchTestPlaces.cls - places for tests with Cornerman's host program.  Not for a node.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026. */
::requires "BenchHerePlace.cls"
::class BenchTestPlaces public             /* bench.places=BenchTestPlaces.cls BenchTestPlaces NUMBER */
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::method places class
  use strict arg zone,words
  list=.array~new
  do i=1 to words~word(1); list~append(.BenchHerePlace~new("here"i,zone)); end
  return list
