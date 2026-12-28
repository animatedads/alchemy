/* Thin host adapter for the shared Rexxmas connector, architecture Tom Dyer.
   No native libraries are loaded by this module. */
::requires "RexxmasConnector.cls"
::class CConnectorLibrary public
::attribute contract get
::method init
  expose contract provider overrides sourceEvents connector
  use strict arg contract,provider,sourceEvents=.nil
  if \contract~isA(.LibraryContract) | \provider~isA(.LibraryProvider) then raise syntax 93.900 additional("CONNECTOR_CONTRACT: library/provider")
  if provider~kind=="RECORDED" & sourceEvents==.nil then raise syntax 93.900 additional("CONNECTOR_REPLAY: supply fresh recording via replay constructor")
  overrides=.directory~new; connector=.nil
  if sourceEvents\==.nil then sourceEvents=.ConnectorCodec~clone(sourceEvents)
::method replay class
  use strict arg contract,events
  return self~new(contract,.RecordedProvider~new(events),events)
::method functions
  expose contract
  return contract~functions~allIndexes
::method override
  expose contract overrides sourceEvents
  use strict arg name,p
  if sourceEvents\==.nil then raise syntax 93.900 additional("CONNECTOR_REPLAY: override not allowed")
  if \contract~functions~hasIndex(name) | \p~isA(.LibraryProvider) then raise syntax 93.900 additional("CONNECTOR_PROVIDER: override")
  if p~kind=="RECORDED" then raise syntax 93.900 additional("CONNECTOR_REPLAY: recorded override unsupported")
  overrides[name]=p
::method seal
  expose connector sourceEvents
  if connector==.nil then raise syntax 93.900 additional("CONNECTOR_REPLAY: no run to seal")
  events=connector~journal
  do e over events
    if e["status"]\=="OK" | e["replayable"]\==1 then raise syntax 93.900 additional("CONNECTOR_REPLAY: recording contains nonreplayable boundary")
  end
  sourceEvents=.ConnectorCodec~clone(events)
::method beginRun
  expose contract provider overrides sourceEvents connector
  use strict arg stepping=0
  if stepping & sourceEvents==.nil then do
    if provider~kind=="NATIVE" then raise syntax 93.900 additional("CONNECTOR_REPLAY: seal native recording before stepping")
    do v over overrides~allItems
      if v~kind=="NATIVE" then raise syntax 93.900 additional("CONNECTOR_REPLAY: seal native recording before stepping")
    end
  end
  p=provider
  if sourceEvents\==.nil then p=.RecordedProvider~new(sourceEvents)
  connector=.LibraryConnector~new(contract,p)
  if sourceEvents==.nil then do n over overrides~allIndexes; connector~override(n,overrides[n]); end
::method call
  expose connector
  use strict arg name,values,site
  return connector~call(name,values,site)
::method finishWrites
  expose connector
  use strict arg seq,ids,ok=1
  connector~finishWrites(seq,ids,ok)
::method journal
  expose connector
  if connector==.nil then return .array~new
  return connector~journal
