/* OBSERVATION_PLAN positive-list capture: disabled points return before the
 * caller's payload factory is evaluated. No generic pointer/scroll capture. */
::class WireObservationSubscription public
::method init
  expose sink plans
  use strict arg sink
  plans = .table~new
::method install
  expose plans
  use strict arg plan
  if plan["type"] \== "OBSERVATION_PLAN" | plan["protocolVersion"] \== "WIRE-UI/0.1" then return .false
  if plan["subscription"] == .nil | plan["revision"] == .nil then return .false
  if plans~hasIndex(plan["subscription"]) then do
    old = plans[plan["subscription"]]
    if plan["revision"] < old["revision"] then return .false
    if plan["revision"] = old["revision"] then return .WireValueSnapshot~same(plan, old)
  end
  seen = .set~new
  do point over plan["points"]
    if point["id"] == .nil | seen~hasIndex(point["id"]) then return .false
    if point["purpose"] == .nil | point["evidenceStrength"] == .nil | point["allowedFields"] == .nil then return .false
    seen~put(point["id"])
  end
  plans[plan["subscription"]] = .WireValueSnapshot~copyValue(plan)
  return .true
::method revoke
  expose plans
  use strict arg subscription
  plans~remove(subscription)
::method emit
  expose plans sink
  use strict arg subscription, pointId, factory
  plan = plans[subscription]
  if plan == .nil then return .false
  do point over plan["points"]
    if point["id"] \== pointId then iterate
    payload = factory~payload
    allowed = .set~new
    do field over point["allowedFields"]
      allowed~put(field)
    end
    do field over payload~allIndexes
      if \allowed~hasIndex(field) then return .false
    end
    message = .table~new
    message["type"] = "INTERACTION_OBSERVATION"
    message["protocolVersion"] = "WIRE-UI/0.1"
    message["subscription"] = subscription
    message["subscriptionRevision"] = plan["revision"]
    message["point"] = pointId
    message["purpose"] = point["purpose"]
    message["evidenceStrength"] = point["evidenceStrength"]
    message["observation"] = .WireValueSnapshot~copyValue(payload)
    return sink~sendMessage(message)
  end
  return .false
::requires "WireValueSnapshot.cls"
