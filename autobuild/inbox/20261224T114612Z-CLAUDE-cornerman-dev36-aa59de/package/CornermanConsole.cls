/* CornermanConsole.cls -- the company admin's Wire console: a gateway
 *
 *  Architecture: Tom Dyer (7 Dec 2026: Wire keeps the logic on the server;
 *                the only route is the approved route)
 *  Code:         Claude (Opus 5.5), 2026-12-07
 *  Kit:          wire_ui_server_v0.17 (WireUIApplication workspaces,
 *                WireUIEvidenceEntry), alchemy_secured_dispatch_v0.1-dev6
 *                (WireUISecuredApplication, SecuredIngress); ChatGPT
 *  Expectations: tests/admin/expected.txt AD01, AD07, AD08, AD11
 *  Source zone:  GATEWAY. This package is locked by the kit with a deny-all
 *                Security Manager: it holds a sealed ingress and nothing
 *                else, names no surface, and cannot send a protected method.
 *
 *  Server-owned state: the accounts workspace (query, selection, result
 *  revisions) and the event timeline. A bulk action takes the accounts to
 *  act on from the server's selection, never from the client, and only
 *  when the client's workspace context is the current one (AD11).
 */

::requires "SecuredAdapters.cls"
::requires "WireUIAll.cls"

::class CmAdminConsole public subclass WireUISecuredApplication
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-07"
::constant WORKSPACE "ACCOUNTS"

::method gatewayPackage class
  return self~package

::method init
  expose ingressRef rows timeline
  use strict arg aid, sid, ap, view, projection, ingress
  self~init:super(aid, sid, ap, view, projection, ingress)
  ingressRef = ingress
  rows = .array~new
  timeline = .array~new
  x = self~registerWorkspace(self~WORKSPACE)

::method rows
  expose rows
  return rows~copy

::method timeline
  expose timeline
  return timeline~copy

/* ---- the accounts workspace (AD07) ---- */
::method showAccounts
  /* the authoritative membership for the current filter, as one result */
  expose ingressRef rows
  use strict arg filter = ""
  if filter <> "" then x = self~setWorkspaceFilter(self~WORKSPACE, "state", filter)
  d = .directory~new
  d["filter"] = filter
  r = self~unpacked(ingressRef~invoke("accounts", d))
  if \r~ok then return r
  rows = r~value
  if \rows~isA(.Array) then rows = .array~new
  return self~publishWorkspaceResult(self~WORKSPACE, rows~items)

::method select
  /* the semantic identities chosen, at the current scope */
  use strict arg refs
  q = self~workspaceQuery(self~WORKSPACE)
  return self~setWorkspaceSelection(self~WORKSPACE, q~scopeRevision, refs)

/* ---- the event timeline (AD08) ---- */
::method showEvents
  expose ingressRef timeline
  use strict arg kind = ""
  d = .directory~new
  d["kind"] = kind
  r = self~unpacked(ingressRef~invoke("events", d))
  if \r~ok then return r
  timeline = .array~new
  do e over r~value
    attrs = .directory~new
    do k over .array~of("operation", "basis", "hops", "categories", "counts", "action", "target")
      if e~hasIndex(k) then attrs[k] = e[k]
    end
    timeline~append(.WireUIEvidenceEntry~new(e["ref"], e["kind"], e["at"], "INFO", e["kind"]~lower, "CORNERMAN", "policy-event", "", attrs))
  end
  return .WireUIResult~success(timeline~items, "EVENTS")

/* ---- every semantic action goes through the sealed ingress (AD01) ---- */
::method dispatchSemanticAction
  use strict arg action, message
  if message~class \== .Directory & message~class \== .Table then return .WireUIResult~failure("INVALID_MESSAGE")
  detail = message["detail"]
  if action == "suspend" | action == "resume" then do
    /* AD11: the client's context must be the current one, and the accounts
       come from the server's selection */
    current = self~workspaceCommandContext(self~WORKSPACE)
    if current == .nil then return .WireUIResult~failure("WORKSPACE_NOT_FOUND")
    if detail == .nil then return .WireUIResult~failure("WORKSPACE_CONTEXT_REQUIRED")
    if \detail~hasIndex("workspaceContext") then return .WireUIResult~failure("WORKSPACE_CONTEXT_REQUIRED")
    if \self~sameContext(detail["workspaceContext"], current~asWire) then return .WireUIResult~failure("WORKSPACE_CONTEXT_STALE")
    if current~resultRevision == .nil then return .WireUIResult~failure("WORKSPACE_RESULT_NOT_CURRENT")
    if \current~resultCurrent then return .WireUIResult~failure("WORKSPACE_RESULT_NOT_CURRENT")
    if current~selectedIds~items = 0 then return .WireUIResult~failure("NOTHING_SELECTED")
    d = .directory~new
    d["refs"] = current~selectedIds~makeString("L", " ")
    m = .directory~new
    m["detail"] = d
    return self~unpacked(self~dispatchSemanticAction:super(action, m))
  end
  return self~unpacked(self~dispatchSemanticAction:super(action, message))

::method unpacked private
  /* the business answer inside the dispatcher's projection */
  use strict arg r
  if r~code \== "SECURED_ACTION_HANDLED" then return r
  p = r~value
  if p == .nil then return .WireUIResult~failure("EMPTY_ANSWER")
  if \p~hasMethod("HASINDEX") then return .WireUIResult~failure("EMPTY_ANSWER")
  detail = ""
  if p~hasIndex("detail") then detail = p["detail"]
  if p["ok"] == 1 then return .WireUIResult~success(p["value"], p["code"])
  return .WireUIResult~failure(p["code"], detail)

::method lockProbe
  /* AD01: a direct protected send from this package must be refused 98.948 */
  use strict arg target
  return target~ACCOUNTS("")

::method sameContext private
  use strict arg supplied, current
  if supplied == .nil then return .false
  if \supplied~hasMethod("HASINDEX") then return .false
  do k over current~allIndexes
    if \supplied~hasIndex(k) then return .false
    a = current[k]
    b = supplied[k]
    if a~isA(.Array) then do
      if \b~isA(.Array) then return .false
      if a~items \= b~items then return .false
      do i = 1 to a~items
        if a[i]~string \== b[i]~string then return .false
      end
    end
    else if a~string \== b~string then return .false
  end
  return .true
