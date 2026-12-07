/* Architecture: Tom Dyer. ChatGPT. Offline phase/checkpoint contract.
 * Caller is the trusted protected server worker, not an MCP tool or client.
 * No role grant, endpoint registration, credential retrieval or live transport.
 */
::class CmProviderZoneGate public
::method init
  expose authority
  use strict arg authority
  if authority==.nil then raise syntax 88.900 array("ZONE_AUTHORITY_REQUIRED")
::method check
  expose authority
  use strict arg inputs,expectedRoute,selectedRoute
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if \inputs~isA(.Array) | \expectedRoute~isA(.Array) | \selectedRoute~isA(.Array) then return "ZONE_ROUTE_MISSING"
  if inputs~items=0 | expectedRoute~items=0 then return "ZONE_ROUTE_MISSING"
  if expectedRoute~items<>selectedRoute~items then return "ZONE_ROUTE_MISMATCH"
  types=.set~new
  do i=1 to expectedRoute~items
    ep=expectedRoute[i]
    if \ep~isA(.String) | ep\==selectedRoute[i] then return "ZONE_ROUTE_MISMATCH"
    parse var ep kind ':' id
    if id=="" | wordpos(kind,"NODE PROVIDER WORKSPACE ROUTE STAGE")=0 | ep~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.:-")<>0 then return "ZONE_ROUTE_INVALID"
    types~put(kind)
  end
  do kind over .array~of("NODE","PROVIDER","WORKSPACE","ROUTE")
    if \types~hasIndex(kind) then return "ZONE_ROUTE_INCOMPLETE"
  end
  book=authority~zoneBook
  if \book~isA(.StorageZoneBook) then return "ZONE_AUTHORITY_UNAVAILABLE"
  do ref over inputs
    if \ref~isA(.CmProviderDataRef) then return "ZONE_REF_INVALID"
    decision=book~check(ref,selectedRoute)
    if \decision~allowed then return decision~code
  end
  return "OK"
  denied: return "ZONE_AUTHORITY_UNAVAILABLE"
::method checkIntent
  use strict arg inputs,intent,expectedRoute,selectedRoute
  signal on syntax name denied
  signal on error name denied
  if \intent~isA(.Directory) | \selectedRoute~isA(.Array) then return "INTENT_REQUIRED"
  if \selectedRoute~hasItem(intent~ENDPOINT_ID) then return "INTENT_ENDPOINT_MISMATCH"
  return self~check(inputs,expectedRoute,selectedRoute)
  denied: return "ZONE_AUTHORITY_UNAVAILABLE"
::method checkResult
  expose authority
  use strict arg inputs,resultRef,expectedRoute,selectedRoute
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  z=self~check(inputs,expectedRoute,selectedRoute)
  if z\=="OK" then return z
  if \resultRef~isA(.CmProviderDataRef) then return "RESULT_REF_REQUIRED"
  book=authority~zoneBook
  if \book~isA(.StorageZoneBook) then return "ZONE_AUTHORITY_UNAVAILABLE"
  out=book~policy(resultRef)
  if out==.nil then return "RESULT_POLICY_MISSING"
  do ref over inputs
    p=book~policy(ref)
    if p==.nil then return "ZONE_POLICY_MISSING"
    if \p~global then do
      if out~global then return "RESULT_POLICY_WIDENED"
      if \p~permits(out~countries) then return "RESULT_POLICY_WIDENED"
    end
  end
  z=book~check(resultRef,selectedRoute)
  if \z~allowed then return z~code
  return "OK"
  denied: return "ZONE_AUTHORITY_UNAVAILABLE"

::class CmProviderJobState public
/* In-memory guarded transition reference, NOT a durable journal or a ticket issuer.
 * Production implementation must atomically bind confirmation, custody/role
 * revision, quote reservation and journal commit BEFORE any network byte.
 * begin returns an attempt number; only the trusted worker can complete it.
 * Provider continuation capabilities stay in a provider-private store; this
 * object never accepts or exposes them.
 */
::method init
  expose id lifecycle inputs gate authority expected state billing attempt pendingPhase prior selected resultRef
  use strict arg id,lifecycle,inputs,expectedArg,gate,authority
  if wordpos(lifecycle,"SYNC ASYNC")=0 | id=="" | authority==.nil then raise syntax 88.900 array("JOB_CONTRACT")
  if \inputs~isA(.Array) | inputs~items=0 then raise syntax 88.900 array("JOB_DATA_REQUIRED")
  if \expectedArg~isA(.Directory) then raise syntax 88.900 array("JOB_ROUTE_REQUIRED")
  inputs=inputs~copy; expected=.directory~new
  do phase over expectedArg~allIndexes
    if \expectedArg[phase]~isA(.Array) then raise syntax 88.900 array("JOB_ROUTE_REQUIRED")
    expected[phase]=expectedArg[phase]~copy
  end
  state="NEW"; billing="UNRESERVED"; attempt=0; pendingPhase=""; prior=""; selected=.nil; resultRef=.nil
::method begin
  expose id lifecycle inputs gate authority expected state billing attempt pendingPhase prior selected resultRef
  use strict arg phase,selectedRoute
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if pendingPhase\=="" then return "PHASE_IN_FLIGHT"
  allowed=.false
  select
    when phase=="SUBMIT" then allowed=(state=="NEW")
    when phase=="POLL" then allowed=(state=="PENDING" & lifecycle=="ASYNC")
    when phase=="COLLECT" then allowed=(state=="READY")
    when phase=="CANCEL" then allowed=(state=="PENDING" & lifecycle=="ASYNC")
    when phase=="VERIFY" then allowed=(state=="COLLECTED")
    when phase=="RECONCILE" then allowed=(wordpos(state,"UNKNOWN_BILLING CANCELLED FAILED VERIFIED")>0 & billing\=="RECONCILED")
    otherwise nop
  end
  if \allowed then return "PHASE_FORBIDDEN"
  zone=gate~check(inputs,expected[phase],selectedRoute)
  if zone\=="OK" then return zone
  /* This authority MUST be backed by current protected Access Roles and the
   * confirmed/reserved quote. Its production implementation also checks exact
   * selected socket, deployment/model revision, node epoch, quote hash and
   * credential scope/revision. This code does not confer those permissions. */
  if authority~admitPhase(id,phase,selectedRoute)\==.true then return "AUTHORITY_DENIED"
  if phase=="VERIFY" then do
    zone=gate~checkResult(inputs,resultRef,expected[phase],selectedRoute)
    if zone\=="OK" then return zone
  end
  selected=selectedRoute~copy
  prior=state
  pendingPhase=phase; attempt+=1
  if phase=="SUBMIT" then do
    state="SUBMITTING"; billing="RESERVED"
  end
  return attempt
  denied: return "AUTHORITY_UNAVAILABLE"
::method finish
  expose id lifecycle inputs gate authority expected state billing attempt pendingPhase prior selected resultRef
  use strict arg ticket,outcome,stagedRef=.nil
  signal on syntax name denied
  signal on error name denied
  signal on failure name denied
  if pendingPhase=="" | ticket\==attempt then return "ATTEMPT_MISMATCH"
  if (pendingPhase=="COLLECT" & outcome=="STAGED") | (pendingPhase=="VERIFY" & outcome=="VERIFIED") then do
    candidate=resultRef
    if pendingPhase=="COLLECT" then candidate=stagedRef
    z=gate~checkResult(inputs,candidate,expected[pendingPhase],selected)
    if z\=="OK" then return z
    if authority~admitPhase(id,pendingPhase,selected)\==.true then return "AUTHORITY_DENIED"
  end
  select
    when pendingPhase=="SUBMIT" then do
      select
        when outcome=="AMBIGUOUS" then do
          state="UNKNOWN_BILLING"; billing="UNKNOWN"
        end
        when outcome=="PENDING" & lifecycle=="ASYNC" then state="PENDING"
        when outcome=="READY" & lifecycle=="SYNC" then state="READY"
        when outcome=="FAILED" then state="FAILED"
        otherwise return "OUTCOME_INVALID"
      end
    end
    when pendingPhase=="POLL" then do
      select
        when outcome=="PENDING" then state="PENDING"
        when outcome=="READY" then state="READY"
        when outcome=="FAILED" then state="FAILED"
        when outcome=="AMBIGUOUS" then state="PENDING" /* status read only */
        otherwise return "OUTCOME_INVALID"
      end
    end
    when pendingPhase=="COLLECT" then do
      select
        when outcome=="STAGED" then do
          state="COLLECTED"; resultRef=stagedRef
        end
        when outcome=="FAILED" | outcome=="AMBIGUOUS" then state="READY"
        otherwise return "OUTCOME_INVALID"
      end
    end
    when pendingPhase=="CANCEL" then do
      select
        when outcome=="CANCELLED" then state="CANCELLED"
        when outcome=="AMBIGUOUS" then do
          state="UNKNOWN_BILLING"; billing="UNKNOWN"
        end
        when outcome=="FAILED" then state=prior
        otherwise return "OUTCOME_INVALID"
      end
    end
    when pendingPhase=="VERIFY" then do
      select
        when outcome=="VERIFIED" then state="VERIFIED"
        when outcome=="FAILED" then state="FAILED"
        otherwise return "OUTCOME_INVALID"
      end
    end
    when pendingPhase=="RECONCILE" then do
      if outcome\=="RECONCILED" & outcome\=="AMBIGUOUS" then return "OUTCOME_INVALID"
      if outcome=="RECONCILED" then billing="RECONCILED"
    end
    otherwise return "PHASE_FORBIDDEN"
  end
  pendingPhase=""; prior=""; selected=.nil
  return state
  denied: return "AUTHORITY_UNAVAILABLE"
::method status
  expose id state billing pendingPhase
  out=.directory~new
  out~JOB_ID=id; out~STATE=state; out~BILLING=billing; out~IN_FLIGHT=pendingPhase
  out~ACCEPTED=(state=="VERIFIED")
  out~FACT_SLOT=.false
  return out
::requires "CornermanProviderAdapters.cls"
::requires "StorageZoning.cls"
