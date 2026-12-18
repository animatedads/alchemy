/* Host-only runner approvals. A registration/credential is not spend consent.
   Exact game, power, sponsor, model and vault reference must match a sealed
   admission. Request/response budgets are call/byte limits, not money quotes. */
::requires 'DiplomacyEngine.cls'
::requires 'DiplomacyApiTransport.cls'

::class DiplomacyRunnerAdmission public
::method init
  expose transportFactory grants sealed
  use strict arg transportFactory
  if transportFactory==.nil then raise syntax 93.900 array('Trusted transport factory required')
  grants=.table~new; sealed=.false
::method approve
  expose grants sealed
  use strict arg gameId,power,principal,provider,model,vaultRef,effort,maxOutput,timeout,maxCalls,maxBytes
  if sealed then return .false
  if gameId=='' | principal=='' | vaultRef=='' then return .false
  if \.array~of('AUS','ENG','FRA','GER','ITA','RUS','TUR')~hasItem(power) then return .false
  if \maxCalls~datatype('W') | \maxBytes~datatype('W') then return .false
  if maxCalls<1 | maxCalls>10000 | maxBytes<1 | maxBytes>1048576 then return .false
  if \maxOutput~datatype('W') | \timeout~datatype('W') then return .false
  if maxOutput<1 | maxOutput>65536 | timeout<1 | timeout>600 then return .false
  if provider=='ANTHROPIC' then family='HAIKU'
  else if provider=='OPENAI' then family='SOL'
  else return .false
  signal on syntax name invalid
  profile=.DiplomacyEngineProfile~new(family,model,effort,maxOutput,timeout)
  id=gameId':'power
  if grants~hasIndex(id) then return .false
  grants[id]=.array~of(principal,provider,model,vaultRef,profile,maxCalls,maxBytes)
  return .true
invalid:
  return .false
::method seal
  expose sealed
  sealed=.true
  return self
::method forSeat
  expose grants sealed transportFactory
  use strict arg gameId,power,principal,provider,model,vaultRef
  if \sealed then return .nil
  entry=grants[gameId':'power]
  if entry==.nil then return .nil
  if entry[1]\==principal | entry[2]\==provider | entry[3]\==model | entry[4]\==vaultRef then return .nil
  /* Retain the same usage allowance across attempted preparations. Transport
     creation from the host is lazy and must not call a remote model. */
  if entry~items==7 then do
    base=transportFactory~make(gameId,power,principal,provider,model,vaultRef)
    if base==.nil then return .nil
    entry~append(.DiplomacyBudgetTransport~new(base,entry[5],entry[6],entry[7]))
  end
  return .DiplomacyEngine~new(entry[5],entry[8])

::class DiplomacyBudgetTransport public
::method init
  expose base profile left maxBytes
  use strict arg base,profile,left,maxBytes
::method post
  expose base profile left maxBytes
  use strict arg provider,body,timeout
  if provider\==profile~provider | timeout\==profile~timeout | body~length>maxBytes | left<1 then return .array~of('ERROR',0,'')
  left-=1
  return base~post(provider,body,timeout)
::method remaining
  expose left
  return left

/* Explicitly installed by approved host only. Secret Broker governs the
   opaque reference and each new lease; no raw credential meets the game UI.
   The provider underneath must be encrypted/durable, not an env-key demo. */
::class DiplomacyLeaseTransportFactory public
::method init
  expose broker port route origin maxResponse
  use strict arg broker,port,route,origin,maxResponse=1048576
  if broker==.nil | port==.nil | route==.nil | origin=='' then raise syntax 93.900 array('Host API authority missing')
::method make
  expose broker port route origin maxResponse
  use strict arg gameId,power,principal,provider,model,vaultRef
  if provider=='ANTHROPIC' then family='HAIKU'
  else if provider=='OPENAI' then family='SOL'
  else return .nil
  return .DiplomacyApiTransport~new(broker,vaultRef,family,port,route,origin,gameId':'power,maxResponse)
