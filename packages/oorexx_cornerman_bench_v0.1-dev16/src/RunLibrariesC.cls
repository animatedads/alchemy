/* RunLibrariesC.cls - joined to RunLibraries.cls for C only.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 27 December 2026. */
::routine benchCLibrary
  use arg contract,provider
  return .BenchCLibrary~new(contract,provider)
/* The C interpreter may begin a run again to go on from its start; the calls are counted from one again. */
::class BenchCLibrary subclass CConnectorLibrary
::method init
  expose mine
  use strict arg contract,provider
  mine=provider
  self~init:super(contract,provider)
::method beginRun
  expose mine
  mine~fresh
  forward class (super)
