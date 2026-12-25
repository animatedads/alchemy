/* CornermanClaudeNet.cls -- dev39: the two kinds of call that sign in with Claude makes to Anthropic.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-24.
 * Sealed expectations: tests/claudesignin/expected.txt CL05, CL07, CL18.
 *
 *  CmClaudeCalls~room      a place for one worker, or .false when a quarter of them wait already
 *  CmClaudeCalls~exchange  the code for an ID token, and the key set to check it with.  Called by a listener worker.
 *
 * The HTTPS client is packages/oorexx_api_client_v0.4.1 (ChatGPT), used and not changed.  Loaded only with claudesignin=ON.
 */

::class CmClaudeCalls public
::constant module_version "0.1-dev39"
::constant module_lastChanged "2026-12-24"
::constant KEEP_SECONDS 86400
::constant TIMEOUT 10
::constant MOST_BYTES 262144
::attribute problem get
::attribute places                 /* workers that may wait at once */
::attribute tokenUrl unguarded     /* tests send these to a server of their own */
::attribute discoveryUrl unguarded

::method init
  expose settings egress problem keys kids fetched inside
  use strict arg cfg, settings
  copy = cfg~copy
  copy~OUTSIDETIMEOUT = self~TIMEOUT
  egress = .CmEgressSettings~new(copy)
  problem = egress~problem
  self~places = 4
  self~tokenUrl = "https://auth.claude.com/v1/oauth/token"
  self~discoveryUrl = "https://identity.anthropic.com/users/.well-known/openid-configuration"
  keys = .nil
  kids = .set~new
  fetched = 0
  inside = 0

::method room
  expose inside
  if inside >= self~places then return .false
  inside = inside + 1
  return .true

::method leave
  expose inside
  inside = inside - 1

::method exchange unguarded
  /* CODE "" with TOKEN and KEYS, or a CODE */
  expose settings
  use strict arg ticket
  out = .directory~new
  out~TOKEN = ""
  out~KEYS = .nil
  signal on any name broke
  b = .directory~new
  b["grant_type"] = "authorization_code"
  b["code"] = ticket~CODE
  b["code_verifier"] = ticket~VERIFIER
  b["redirect_uri"] = ticket~REDIRECT
  b["client_id"] = ticket~CLIENT
  b["client_secret"] = settings~secret
  a = self~call("POST", self~tokenUrl, .CmJson~canon(b))
  b = .nil
  if a~CODE \== "" then do
    out~CODE = a~CODE
    return out
  end
  doc = self~parsed(a~BODY)
  select
    when a~STATUS \= 200 then do
      why = ""
      if doc \== .nil then if doc["error"]~isA(.String) then why = doc["error"]~string
      if why == "" | why~length > 40 | why~verify("abcdefghijklmnopqrstuvwxyz_") > 0 then why = "other"
      out~CODE = "EXCHANGE_" || a~STATUS why
      return out
    end
    when doc == .nil then nop
    when \doc["id_token"]~isA(.String) then nop
    otherwise out~TOKEN = doc["id_token"]~string
  end
  if out~TOKEN == "" then do
    out~CODE = "NO_ID_TOKEN"
    return out
  end
  k = self~keysFor(kidOf(out~TOKEN))
  out~CODE = k~CODE
  out~KEYS = k~KEYS
  return out
broke:
  signal off any
  out~CODE = "CALL_ERROR"
  return out

::method keysFor private unguarded
  /* CL07: kept for a day; a key id that is not known makes one new fetch */
  use strict arg kid
  k = self~kept(kid)
  if k~KEYS \== .nil then return k
  return self~fetch

::method kept private
  expose keys kids fetched
  use strict arg kid
  numeric digits 20
  out = .directory~new
  out~CODE = ""
  out~KEYS = .nil
  if keys \== .nil then if kids~hasIndex(kid) & .DateTime~new~ticks - fetched < self~KEEP_SECONDS then out~KEYS = keys
  return out

::method keep private
  expose keys kids fetched
  use strict arg doc
  keys = doc
  kids = .set~new
  do k over doc["keys"]
    if k~isA(.directory) then if k["kid"]~isA(.String) then kids~put(k["kid"]~string)
  end
  fetched = .DateTime~new~ticks

::method fetch private unguarded
  out = .directory~new
  out~CODE = "KEYS_NOT_THERE"
  out~KEYS = .nil
  a = self~call("GET", self~discoveryUrl, "")
  if a~CODE \== "" | a~STATUS \= 200 then return out
  d = self~parsed(a~BODY)
  if d == .nil then return out
  if \d["issuer"]~isA(.String) | \d["jwks_uri"]~isA(.String) then return out
  if d["issuer"]~string \== .CmClaudeSignin~ISSUER | hostOf(d["jwks_uri"]~string) \== hostOf(self~discoveryUrl) then do
    out~CODE = "KEYS_ELSEWHERE"
    return out
  end
  a = self~call("GET", d["jwks_uri"]~string, "")
  if a~CODE \== "" | a~STATUS \= 200 then return out
  d = self~parsed(a~BODY)
  if d == .nil then return out
  if \d["keys"]~isA(.array) then return out
  self~keep(d)
  out~CODE = ""
  out~KEYS = d
  return out

::method parsed private unguarded
  use strict arg text
  signal on syntax name not
  d = .JSON~fromJSON(text)
  if d~isA(.directory) then return d
not:
  return .nil

::method call private unguarded
  /* one request: STATUS and BODY, or CODE NOT_REACHED */
  expose egress
  use strict arg verb, url, body
  out = .directory~new
  out~CODE = "NOT_REACHED"
  out~STATUS = 0
  out~BODY = ""
  transport = .nil
  signal on any name broke
  config = egress~clientConfig
  config~maxBodyBytes = self~MOST_BYTES
  transport = .ApiHttpsTransport~new(config, .CmEgressConnector~new(self~TIMEOUT))
  h = .directory~new
  h["Accept"] = "application/json"
  if verb == "POST" then h["Content-Type"] = "application/json"
  r = transport~execute(.ApiRequest~new("claude-signin", verb, url, h, body))
  if r~errorCode == "" then do
    out~CODE = ""
    out~STATUS = r~status
    out~BODY = r~body
  end
broke:
  signal off any
  signal on any name shut
  if transport \== .nil then transport~close
shut:
  return out

::routine kidOf
  /* the key id in a token's header, "" when there is none; nothing here is trusted yet */
  use strict arg token
  signal on syntax name none
  parse var token h "." .
  d = .JSON~fromJSON(.AuthBase64Url~decode(h))
  if d~isA(.directory) then if d["kid"]~isA(.String) then return d["kid"]~string
none:
  return ""

::routine hostOf
  use strict arg url
  parse var url scheme "://" host "/" .
  return scheme~lower || "://" || host~lower

::requires "CornermanClaude.cls"
::requires "CornermanEgress.cls"
::requires "CornermanPlugins.cls"
