/* BenchUmiTestPlaces.cls - µMIs on QEMU as places, for tests with Cornerman's host program.  Not for a node: there the
 * µMIs are started outside the bench's MI (Tom, 24 December 2026).  Needs rexxos_grid_emulator dev66 on REXX_PATH and
 * its GRID_UMI_ variables.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026. */
::requires "BenchQueue.cls"
::requires "UmiHost.cls"
::requires "UmiNativeHost.cls"
::requires "UmiProvision.cls"
::class BenchUmiTestPlaces public          /* bench.places=BenchUmiTestPlaces.cls BenchUmiTestPlaces NUMBER HEAP FOLDER */
::constant module_version "0.1-dev20"
::constant module_lastChanged "2027-01-02"
::method places class
  use strict arg zone,words
  parse var words number heap folder .
  .UmiHost~nativeCrypto
  list=.array~new
  do i=1 to number
    h=.UmiNativeHost~new("b"i,folder"/umi"i,16)
    h~provide(.UmiProvision~new~heap(heap)); h~start; list~append(.BenchUmiPlace~new("umi"i,zone,h,heap,.UmiProvision))
  end
  return list
