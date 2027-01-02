/* BenchOwnPlaces.cls - places in this process: for your own programs on your own computer, and for tests.  Never for customers.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026. */
::requires "BenchHerePlace.cls"
::class BenchOwnPlaces public             /* bench.places=BenchOwnPlaces.cls BenchOwnPlaces NUMBER */
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-24"
::method places class
  use strict arg zone,words
  list=.array~new
  do i=1 to words~word(1); list~append(.BenchHerePlace~new("here"i,zone)); end
  return list
