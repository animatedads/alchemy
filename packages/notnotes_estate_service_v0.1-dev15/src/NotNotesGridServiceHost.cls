/* A Grid DEV2 threaded model witness, not a production XTP listener.
 * Client identity comes from the trusted local origin table, never message
 * principal/role. Real deployment must verify the Queue Fabric/XTP session,
 * MI incarnation/attestation and signed zone context before this boundary.
 */
::class NotNotesGridServiceHost public
::method init
  expose grid hostMi service credentials
  use strict arg grid,hostMi,service,credentials
  if grid == .nil | service == .nil | credentials == .nil then -
    raise syntax 88.900 array("trusted grid, service and credential map required")
  /* GridProxy service resolution is checked by the trusted MI bootstrap,
   * before this package-scoped service host is constructed. In threaded
   * Grid mode the resolver remains available for an extra check. */
  if grid~hasMethod("RESOLVE") then do
    if grid~resolve("NOTNOTES.READ") \== hostMi then -
      raise syntax 88.900 array("NotNotes service must be published on exact hosting MI")
  end

::method poll
  expose grid hostMi service credentials
  msg = grid~recv(hostMi)
  if msg == .nil then return .nil
  if \msg~hasMethod("HASINDEX") then return .nil
  origin = msg["from"]
  if origin == .nil | \credentials~hasIndex(origin) then return .nil
  if grid~zone(origin) \== "UK" | grid~zone(hostMi) \== "UK" then return .nil
  replyEnvelope = .directory~new
  replyEnvelope["schema"] = "notnotes.reply/1"
  replyEnvelope["type"] = "NOTNOTES.REPLY"
  replyEnvelope["requestId"] = msg["requestId"]
  replyEnvelope["label"] = "UK-RESIDENT"
  replyEnvelope["ok"] = .false
  replyEnvelope["code"] = "DENIED"
  valid = msg["schema"] == "notnotes.request/1" & msg["type"] == "NOTNOTES.CALL"
  valid = valid & msg["label"] == "UK-RESIDENT" & msg["to"] == hostMi
  valid = valid & \msg~hasIndex("principal") & \msg~hasIndex("role") & \msg~hasIndex("credential")
  if valid then do
    action = msg["action"]
    if action == "list" | action == "read" then do
      detail = .table~new
      payload = msg["detail"]
      if payload \== .nil then if payload~hasMethod("HASINDEX") then do
        if action == "list" then do
          if payload~hasIndex("start") then detail["start"] = payload["start"]
          if payload~hasIndex("count") then detail["count"] = payload["count"]
        end
        else if payload~hasIndex("key") then detail["key"] = payload["key"]
        /* Credentials are assigned by trusted host to origin, not by client. */
        ingress = service~session(credentials[origin],"mi")
        decision = ingress~invoke(action,detail)
        replyEnvelope["ok"] = decision~ok
        replyEnvelope["code"] = decision~code
        if decision~ok then replyEnvelope["value"] = decision~value
      end
    end
  end
  if \grid~send(hostMi,origin,replyEnvelope) then raise syntax 88.900 array("service response route missing")
  return replyEnvelope

::requires "NotNotesEstateService.cls"
::requires "GridEmulator.cls"
