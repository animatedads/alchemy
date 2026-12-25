/* CornermanMcp.cls -- dev24: the MCP protocol adapter. One engine, three
 * protocol revisions: 2026-07-28 (no session, every request carries its
 * version) and the two earlier handshake revisions 2025-11-25 and
 * 2025-06-18. Every revision reads the same catalogue and calls the same
 * tools through ShCornerman~mcpTools and ~mcpToolCall; nothing about a
 * plugin depends on which revision the caller spoke.
 *
 *  Architecture: Tom Dyer (21 Dec 2026 07:57: a solid, cross-platform MCP
 *                interface; 21:03: continue work)
 *  Code:         Claude (Fable 5.2), 2026-12-21 (credit corrected in dev25)
 *  Expectations: tests/mcp/expected.txt PM05-PM07, MA01-MA11 (REQ-00013727)
 *  Kit:          ShCornerman (mcpCaller, mcpTools, mcpToolCall, mcpListen),
 *                json.cls, CmJson (CornermanPlugins.cls).
 *
 *  The adapter is given an HTTP method, the request's headers and its body,
 *  and answers a directory: STATUS, HEADERS, BODY and STREAM (a
 *  CmMcpSubscription for subscriptions/listen, else .nil). It opens no
 *  socket; the HTTP listener that will carry it is not in this build.
 *
 *  Rules:
 *   - the bearer is checked on every request; no session id is issued and
 *     one that is sent is not read.
 *   - transport checks (Origin, method, JSON, headers against the body)
 *     come before the bearer check and read no account data.
 *   - a token's text is never logged or put in an answer.
 */

::requires "json.cls"
::requires "CornermanPlugins.cls"
::requires "CornermanAsk.cls"

/* ------------------------------------------------------------------ */
::class CmMcpSubscription public
/* One subscriptions/listen stream: SSE frames the listener sends in order.
   It keeps the caller's account and client id, never the token.          */
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-21"
::attribute account get
::attribute tenant get
::attribute client get
::attribute mark
::attribute closed get
::attribute wantsTools get

::method init
  expose idText account tenant client mark wantsTools frames closed
  use strict arg idText, account, tenant, client, mark, wantsTools
  frames = .queue~new
  closed = .false
  ack = '{"jsonrpc":"2.0","method":"notifications/subscriptions/acknowledged","params":{"_meta":{"io.modelcontextprotocol/subscriptionId":' || idText || '},"notifications":{'
  if wantsTools then ack = ack || '"toolsListChanged":true'
  self~push(ack || '}}}')

::method push private
  expose frames
  use strict arg json
  frames~queue("event: message" || "0a"x || "data:" json || "0a0a"x)

::method notifyTools
  /* .true when a frame was queued: only a caller who asked is told */
  expose idText wantsTools closed
  if closed | \wantsTools then return .false
  self~push('{"jsonrpc":"2.0","method":"notifications/tools/list_changed","params":{"_meta":{"io.modelcontextprotocol/subscriptionId":' || idText || '}}}')
  return .true

::method close
  /* the service ends the subscription: the listen request's own result */
  expose idText closed
  if closed then return
  self~push('{"jsonrpc":"2.0","id":' || idText || ',"result":{"_meta":{"io.modelcontextprotocol/subscriptionId":' || idText || '},"resultType":"complete"}}')
  closed = .true

::method pending
  expose frames
  return frames~items

::method next
  /* the next frame to send, or "" when none waits */
  expose frames
  if frames~items = 0 then return ""
  return frames~pull

/* ------------------------------------------------------------------ */
::class CmMcpAdapter public
::constant module_version "0.1-dev36"
::constant module_lastChanged "2026-12-24"
::constant MODERN "2026-07-28"
::constant EARLIER "2025-11-25 2025-06-18"
::constant K_VERSION "io.modelcontextprotocol/protocolVersion"
::constant K_CAPS "io.modelcontextprotocol/clientCapabilities"
::constant K_SERVER "io.modelcontextprotocol/serverInfo"
::constant INSTRUCTIONS "Cornerman: Sleeper Hold checks, second opinions and the channel products this account has. An answer with code NEEDS_WEB is a step the user takes on the site; give the user its link."

::method init
  expose service origins
  use strict arg service, origins = (.array~new)

::method handle
  expose service origins
  use strict arg httpMethod, headers, body, query = .nil, wait = .nil
  numeric digits 20
  /* MA03: Origin, before anything else is read */
  origin = self~header(headers, "Origin")
  if origin \== "" then do
    allowed = origin == service~siteOrigin
    do o over origins
      if o == origin then allowed = .true
    end
    if \allowed then return self~note("-", "-", self~error(403, "", -32600, "Origin not allowed"))
  end
  /* MA02: POST only */
  if httpMethod~upper \== "POST" then do
    a = self~answer(405, "")
    a~HEADERS["Allow"] = "POST"
    return self~note("-", httpMethod~upper~left(8)~translate("?", "0a0d"x), a)
  end
  parsed = self~parse(body)
  if \parsed[1] then return self~note("-", "-", self~error(400, "null", -32700, "Parse error"))
  req = parsed[2]
  if req == .nil then return self~note("-", "-", self~error(400, "null", -32600, "Invalid request"))
  if req~isA(.Array) then return self~note("-", "-", self~error(400, "null", -32600, "Invalid request: one message for each POST"))
  if \req~isA(.MapCollection) then return self~note("-", "-", self~error(400, "null", -32600, "Invalid request"))
  method = req["method"]
  if method == .nil then return self~note("-", "-", self~error(400, "null", -32600, "Invalid request: no method"))
  if \method~isA(.JsonString) then return self~note("-", "-", self~error(400, "null", -32600, "Invalid request: method"))
  method = method~string
  if \req~hasIndex("id") then return self~note("-", "notification", self~answer(202, ""))
  id = req["id"]
  if id == .nil | id~isA(.MapCollection) | id~isA(.Array) | id~isA(.JSONBoolean) then return self~note("-", self~clean(method), self~error(400, "null", -32600, "Invalid request: id"))
  idText = .CmJson~canon(id, .true)
  params = req["params"]
  if params == .nil then params = .directory~new
  if \params~isA(.MapCollection) then return self~note("-", self~clean(method), self~error(400, idText, -32602, "Invalid params"))
  meta = params["_meta"]
  bodyVer = ""
  hasBodyVer = .false
  if meta \== .nil then if meta~isA(.MapCollection) then if meta~hasIndex(self~K_VERSION) then do
    hasBodyVer = .true
    if meta[self~K_VERSION] \== .nil then bodyVer = meta[self~K_VERSION]~string
  end
  hv = self~header(headers, "MCP-Protocol-Version")

  if hasBodyVer then do
    /* 2026-07-28 and whatever follows it: the request names its version */
    era = "MODERN"
    if hv == "" then return self~note(bodyVer, method, self~error(400, idText, -32020, "Header mismatch: the MCP-Protocol-Version header is missing"))
    if hv \== bodyVer then return self~note(bodyVer, method, self~error(400, idText, -32020, "Header mismatch: the MCP-Protocol-Version header does not match the body"))
    if bodyVer \== self~MODERN then return self~note(bodyVer, method, self~unsupported(idText, bodyVer))
    hm = self~header(headers, "Mcp-Method")
    if hm == "" then return self~note(bodyVer, method, self~error(400, idText, -32020, "Header mismatch: the Mcp-Method header is missing"))
    if hm \== method then return self~note(bodyVer, method, self~error(400, idText, -32020, "Header mismatch: the Mcp-Method header does not match the body"))
    if method == "tools/call" then do
      hn = self~header(headers, "Mcp-Name")
      if hn == "" then return self~note(bodyVer, method, self~error(400, idText, -32020, "Header mismatch: the Mcp-Name header is missing"))
      bn = params["name"]
      if bn == .nil then bn = ""
      if \self~sameName(hn, bn~string) then return self~note(bodyVer, method, self~error(400, idText, -32020, "Header mismatch: the Mcp-Name header does not match the body"))
    end
    if \meta~hasIndex(self~K_CAPS) then return self~note(bodyVer, method, self~error(400, idText, -32602, "Invalid params: _meta holds no" self~K_CAPS))
    ver = bodyVer
  end
  else do
    era = "EARLIER"
    ver = hv
    if method \== "initialize" then do
      if hv == "" then return self~note("-", method, self~error(400, idText, -32020, "Header mismatch: the MCP-Protocol-Version header is missing"))
      if hv == self~MODERN then return self~note(hv, method, self~error(400, idText, -32020, "Header mismatch: the body's _meta names no protocol version"))
      if wordpos(hv, self~EARLIER) = 0 then return self~note(hv, method, self~unsupported(idText, hv))
    end
  end

  /* MA01: the bearer, for every method in every revision */
  acc = service~mcpCaller(headers, query)
  if service~class~isChallenge(acc) then do
    a = self~answer(acc~STATUS, "")
    do k over acc~HEADERS~allIndexes
      a~HEADERS[k] = acc~HEADERS[k]
    end
    return self~note(ver, method, a)
  end

  modern = era == "MODERN"
  select
    when method == "server/discover" & modern then do
      r = .directory~new
      r["supportedVersions"] = self~versions
      r["capabilities"] = self~capabilities(.true)
      r["instructions"] = .JsonString~new(self~INSTRUCTIONS)
      r["ttlMs"] = .CmJsonNum~new("3600000")
      r["cacheScope"] = .JsonString~new("public")
      return self~note(ver, method, self~result(idText, r, modern, ""))
    end
    when method == "initialize" & \modern then do
      asked = params["protocolVersion"]
      pv = self~EARLIER~word(1)
      if asked \== .nil then if wordpos(asked~string, self~EARLIER) > 0 then pv = asked~string
      r = .directory~new
      r["protocolVersion"] = .JsonString~new(pv)
      r["capabilities"] = self~capabilities(.false)
      r["serverInfo"] = self~serverInfo
      r["instructions"] = .JsonString~new(self~INSTRUCTIONS)
      return self~note(pv, method, self~result(idText, r, modern, ""))
    end
    when method == "ping" & \modern then return self~note(ver, method, self~result(idText, .directory~new, modern, ""))
    when method == "tools/list" then do
      t = service~mcpTools(headers, query)
      r = .directory~new
      r["tools"] = t["tools"]
      if modern then do
        r["ttlMs"] = .CmJsonNum~new("60000")
        r["cacheScope"] = .JsonString~new("private")
      end
      return self~note(ver, method, self~result(idText, r, modern, ""))
    end
    when method == "tools/call" then do
      name = params["name"]
      if name == .nil then return self~note(ver, method, self~error(self~bad(modern), idText, -32602, "Invalid params: no tool name"))
      if \name~isA(.JsonString) then return self~note(ver, method, self~error(self~bad(modern), idText, -32602, "Invalid params: tool name"))
      given = params["arguments"]
      if given == .nil then given = .directory~new
      if \given~isA(.MapCollection) then return self~note(ver, method, self~error(self~bad(modern), idText, -32602, "Invalid params: arguments"))
      args = .directory~new
      why = ""
      do k over given~allIndexes~sort
        v = given[k]
        select
          when v == .nil then nop                     /* null: as if absent */
          when v~isA(.MapCollection) | v~isA(.Array) then if why == "" then why = "argument" self~clean(k) "must be text, a number or true or false"
          otherwise args[k] = v
        end
      end
      if why \== "" then out = service~mcpArgumentError(name~string, why)
      else out = service~mcpToolCall(name~string, args, headers, query, "", wait)
      if out~isA(.CmAskWait) then return out      /* dev36: the listener waits, and calls again */
      if \out~hasIndex("content") then do          /* the 401 challenge */
        a = self~answer(out~STATUS, "")
        do k over out~HEADERS~allIndexes
          a~HEADERS[k] = out~HEADERS[k]
        end
        return self~note(ver, method, a)
      end
      r = .directory~new
      r["content"] = out["content"]
      r["structuredContent"] = out["structuredContent"]
      r["isError"] = out["isError"]
      return self~note(ver, method, self~result(idText, r, modern, out["requestId"]))
    end
    when method == "subscriptions/listen" & modern then do
      wants = .false
      f = params["notifications"]
      if f \== .nil then if f~isA(.MapCollection) then do
        w = f["toolsListChanged"]
        if w \== .nil then if w~isA(.JSONBoolean) then wants = w~value
      end
      sub = service~mcpListen(headers, idText, wants, query)
      a = self~answer(200, "")
      a~HEADERS["Content-Type"] = "text/event-stream"
      a~HEADERS["Cache-Control"] = "no-store"
      a~HEADERS["X-Accel-Buffering"] = "no"
      a~STREAM = sub
      return self~note(ver, method, a)
    end
    otherwise do
      status = 200
      if modern then status = 404
      return self~note(ver, method, self~error(status, idText, -32601, "Method not found"))
    end
  end

/* ---- the pieces ---------------------------------------------------- */
::method versions private
  v = .array~of(.JsonString~new(self~MODERN))
  do w over self~EARLIER~makeArray(" ")
    v~append(.JsonString~new(w))
  end
  return v

::method capabilities private
  use strict arg listChanged
  t = .directory~new
  if listChanged then t["listChanged"] = .CmJsonBool~true
  else t["listChanged"] = .CmJsonBool~false
  c = .directory~new
  c["tools"] = t
  return c

::method serverInfo private
  expose service
  d = .directory~new
  d["name"] = .JsonString~new("cornerman")
  d["title"] = .JsonString~new("Cornerman")
  d["version"] = .JsonString~new(service~class~VERSION)
  return d

::method bad private
  /* the status of a protocol error: 400 for 2026-07-28, 200 before it */
  use strict arg modern
  if modern then return 400
  return 200

::method result private
  use strict arg idText, r, modern, requestId
  if modern then do
    r["resultType"] = .JsonString~new("complete")
    m = .directory~new
    m[self~K_SERVER] = self~serverInfo
    if requestId \== "" then m["cornerman/requestId"] = .JsonString~new(requestId)
    r["_meta"] = m
  end
  else if requestId \== "" then do
    m = .directory~new
    m["cornerman/requestId"] = .JsonString~new(requestId)
    r["_meta"] = m
  end
  a = self~answer(200, '{"id":' || idText || ',"jsonrpc":"2.0","result":' || .CmJson~canon(r) || '}')
  a~HEADERS["Content-Type"] = "application/json"
  a~HEADERS["Cache-Control"] = "no-store"
  return a

::method error private
  use strict arg status, idText, code, message, data = .nil
  e = .directory~new
  e["code"] = .CmJsonNum~new(code)
  e["message"] = .JsonString~new(message)
  if data \== .nil then e["data"] = data
  b = '{"error":' || .CmJson~canon(e)
  if idText \== "" then b = b || ',"id":' || idText
  a = self~answer(status, b || ',"jsonrpc":"2.0"}')
  a~HEADERS["Content-Type"] = "application/json"
  a~HEADERS["Cache-Control"] = "no-store"
  return a

::method unsupported private
  /* MA05: -32022 with what was asked for and what is served */
  use strict arg idText, requested
  d = .directory~new
  d["requested"] = .JsonString~new(requested)
  d["supported"] = self~versions
  return self~error(400, idText, -32022, "Unsupported protocol version", d)

::method answer private
  use strict arg status, body
  a = .directory~new
  a~STATUS = status
  a~HEADERS = .directory~new
  a~BODY = body
  a~STREAM = .nil
  return a

::method note private
  /* one log line for each request: revision, method, status. No header
     and no body text is logged.                                         */
  expose service
  use strict arg ver, method, a
  service~logLine("mcp request" self~clean(ver) self~clean(method) a~STATUS)
  return a

::method clean private
  /* a caller's word made safe for one log line */
  use strict arg text
  t = text~string~left(min(text~string~length, 48))
  return t~translate(copies("?", 33), xrange("00"x, "20"x))

::method header private
  use strict arg headers, name
  if headers == .nil then return ""
  do k over headers~allIndexes
    if k~upper == name~upper then return headers[k]~string
  end
  return ""

::method sameName private
  /* Mcp-Name against the body's name; =?base64?...?= is decoded first */
  use strict arg headerValue, bodyName
  if headerValue~left(9) == "=?base64?" & headerValue~right(2) == "?=" & headerValue~length > 11 then do
    signal on syntax name notBase64
    return headerValue~substr(10, headerValue~length - 11)~decodeBase64 == bodyName
  end
  return headerValue == bodyName
notBase64:
  return .false

::method parse private
  /* (.true, value) or (.false, .nil) when the body is not JSON */
  use strict arg text
  signal on syntax name notJson
  signal on user JsonError name notJson
  if text~strip == "" then return .array~of(.false, .nil)
  v = .CmJson~parse(text)            /* dev26: UTF-8 checked, escapes read (JT01-JT04) */
  return .array~of(.true, v)
notJson:
  return .array~of(.false, .nil)
