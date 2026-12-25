/* BenchUmiPlaces.cls - the bench's places on nodes that run rexxos_umi_starter: µMIs outside the bench's MI.
 * Architecture: Tom Dyer.  Starter and UmiRemoteHost: Claude (Opus 5.6), grid chat.  This: Claude (Opus 5.6), 25 December 2026.
 *   bench.places=BenchUmiPlaces.cls BenchUmiPlaces FILE NUMBER HEAP
 * FILE is the starter's places.conf; NUMBER runs may go at one time (each starter has its own most); HEAP is 64 for C++ and
 * Objective-C.  A run of zone UKEU goes to a starter of UKEU only: UmiRemoteHost and the starter both see to it.
 * rexxos_umi_starter, rexxos_grid_emulator (dev68 or later) and Queue Fabric must be on REXX_PATH.                    */
::requires "BenchQueue.cls"
::requires "UmiRemote.cls"
::requires "UmiFabric.cls"
::requires "UmiProvision.cls"
::class BenchUmiPlaces public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2026-12-25"
::method closeAll class
  expose links
  if \var("LINKS") then return
  do l over links; l~close; end
::method places class
  expose links
  use strict arg zone,words
  parse var words file number heap .
  if number=="" then number=2
  if heap=="" then heap=64
  if \number~datatype("W") | \heap~datatype("W") then call benchRefuse "PLUGIN_UNAVAILABLE","bench.places: FILE NUMBER HEAP"
  s=.stream~new(file)
  if s~open("read")\=="READY:" then call benchRefuse "PLUGIN_UNAVAILABLE","bench.places: cannot read" file
  text=s~charin(1,s~chars); s~close
  at=.UmiPlaces~new; list=.array~new; links=.array~new
  do l over text~makearray("0a"x)            /* as umiPlacesFrom of the starter does it; the links are kept, to close them */
    if l~strip=="" | l~strip~left(1)=="#" then iterate
    f=umiFields(l~subword(2),"name zones me listen to key")
    if l~word(1)\=="PLACE" then f="a line is not PLACE"
    if f~isA(.string) then call benchRefuse "PLUGIN_UNAVAILABLE","bench.places:" file f
    c=.UmiFabricPlace~new(f["me"],f["name"],umiLinkKey(f["key"]),f["listen"],f["to"]); c~open; links~append(c)
    at~add(f["name"],f["zones"]~translate(" ",","),c)
  end
  do i=1 to number
    h=.UmiRemoteHost~new("bench"i,at,zone)
    h~provide(.UmiProvision~new~heap(heap))
    h~start
    list~append(.BenchUmiPlace~new("umi"i,zone,h))
  end
  return list
