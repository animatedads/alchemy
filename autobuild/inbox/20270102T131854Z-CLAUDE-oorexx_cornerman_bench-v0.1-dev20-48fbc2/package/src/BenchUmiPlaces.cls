/* BenchUmiPlaces.cls - the bench's places on nodes that run rexxos_umi_starter: µMIs outside the bench's MI.
 * Architecture: Tom Dyer.  Starter and UmiRemoteHost: Claude (Opus 5.6), grid chat.  This: Claude (Opus 5.6), 25 December 2026.
 *   bench.places=BenchUmiPlaces.cls BenchUmiPlaces FILE NUMBER HEAP
 * FILE is the starter's places.conf; NUMBER runs may go at one time (each starter has its own most); HEAP is the most MiB for one run:
 * 192 serves every engine. A run is given what its engine needs (method heap), and HEAP only when its program needs more than that.
 *  A run of zone UKEU goes to a starter of UKEU only: UmiRemoteHost and the starter both see to it.
 * rexxos_umi_starter, rexxos_grid_emulator (dev70 or later) and Queue Fabric must be on REXX_PATH.                    */
::requires "BenchQueue.cls"
::requires "UmiRemote.cls"
::requires "UmiFabric.cls"
::requires "UmiProvision.cls"
::class BenchUmiPlaces public
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::method closeAll class
  expose at
  if var("AT") then at~close
::method places class
  expose at
  use strict arg zone,words
  parse var words file number heap .
  if number=="" then number=2
  if heap=="" then heap=64
  if \number~datatype("W") | \heap~datatype("W") then call benchRefuse "PLUGIN_UNAVAILABLE","bench.places: FILE NUMBER HEAP"
  s=.stream~new(file)
  if s~open("read")\=="READY:" then call benchRefuse "PLUGIN_UNAVAILABLE","bench.places: cannot read" file
  text=s~charin(1,s~chars); s~close
  signal on syntax name wrong
  at=umiPlacesFrom(text); list=.array~new     /* the starter's own reader: XTP lines, and the TCP lines of dev1 */
  signal off syntax
  do i=1 to number
    h=.UmiRemoteHost~new("bench"i,at,zone)
    h~provide(.UmiProvision~new~heap(heap))
    h~start
    list~append(.BenchUmiPlace~new("umi"i,zone,h,heap,.UmiProvision))
  end
  return list
  wrong:
  call benchRefuse "PLUGIN_UNAVAILABLE","bench.places:" file condition("O")~message
