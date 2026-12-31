/* CornermanOAuth.cls -- C8: the OAuth 2.1 authorization server and resource
 * checks for MCP clients
 *
 *  Architecture: Tom Dyer (grid brief C8, 5 Dec 2026): MCP survives a
 *                failover; tokens stay valid across main and spare; the
 *                signing key is shared (C2); tokens carry the service's
 *                issuer, never a node name.
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-06
 *  Expectations: tests/oauth/expected.txt, sealed before this code
 *                (SHA-256 579e18d4..., REQ-00008283)
 *  Standard:     MCP authorization 2026-07-28: OAuth 2.1 with PKCE (S256),
 *                RFC 9728, RFC 8414, RFC 8707, RFC 9207, Client ID Metadata
 *                Documents; RFC 7591 registration kept for older clients.
 *
 *  Why not the kit's OidcProvider: it requires a confidential client (a
 *  client secret), the openid scope and a nonce. MCP clients are public
 *  clients with PKCE and resource indicators. The kit's HS256 JWT authority,
 *  PKCE check and base64url codec are used as they are.
 *
 *  Answers are HTTP-shaped directories: STATUS, HEADERS (directory), BODY
 *  (directory for JSON, string for a page), KIND (what a page is for), and
 *  LOCATION for a redirect. The HTTPS listener renders them.
 *
 *  Nothing here logs or answers with an access token, refresh token, code
 *  or verifier. Codes and refresh tokens are stored as SHA-256 only.
 */

::requires "crypto.cls"
::requires "RexxSqlBackend.cls"
::requires "JwtOidc.cls"
::requires "SleeperHoldVault.cls"
::requires "CornermanPolicy.cls"

::class ShOAuth public
::constant module_version "0.1-dev39"
::constant module_lastChanged "2026-12-24"
::constant SCOPE "cornerman"
::constant CODE_SECONDS 120
::constant ACCESS_SECONDS 3600
::constant REFRESH_SECONDS 2592000
::constant TX_SECONDS 900
::constant MAX_CLIENT_DOC 5120
::attribute issuer get
::attribute resource get
::attribute ready get
::attribute fetcher            /* get(url) -> directory STATUS BODY [MAXAGE]; .nil until the live transport */

::method init
  expose issuer resource session signin clock fetcher logger jwt ready
  use strict arg issuerArg, dbPath, keyFile, signin, clock, fetcher, logger
  issuer = issuerArg~strip~strip("T", "/")
  resource = issuer || "/mcp"
  ready = .false
  jwt = .nil
  if .File~new(keyFile)~exists then do
    hex = .ShKeyVault~masterFromFile(keyFile)
    if hex~length = 64 & hex~verify("0123456789abcdefABCDEF") = 0 then do
      secrets = .MemoryAuthSecretAuthority~new
      secrets~put("cornerman-oauth", x2c(hex))
      jwt = .Hs256JwtAuthority~new(secrets)
      ready = .true
    end
  end
  session = .RexxSqlSqliteSession~open(dbPath)
  ddl = .array~of( -
    "CREATE TABLE IF NOT EXISTS client (client_id TEXT PRIMARY KEY, kind TEXT, name TEXT, redirects TEXT, fetched_us TEXT, expires_us TEXT)", -
    "CREATE TABLE IF NOT EXISTS tx (id TEXT PRIMARY KEY, client_id TEXT, redirect_uri TEXT, state TEXT, challenge TEXT, resource TEXT, scope TEXT, created_us TEXT)", -
    "CREATE TABLE IF NOT EXISTS code (hash TEXT PRIMARY KEY, client_id TEXT, redirect_uri TEXT, resource TEXT, scope TEXT, account TEXT, challenge TEXT, grant_id TEXT, created_us TEXT, used TEXT)", -
    "CREATE TABLE IF NOT EXISTS oauth_grant (id TEXT PRIMARY KEY, account TEXT, client_id TEXT, scope TEXT, resource TEXT, created_us TEXT, revoked TEXT)", -
    "CREATE TABLE IF NOT EXISTS refresh (hash TEXT PRIMARY KEY, grant_id TEXT, created_us TEXT, expires_us TEXT, used TEXT)")
  do d over ddl
    r = session~execute(d)
    if r~status = "ERROR" then raise syntax 88.900 array("oauth DDL failed:" r~message)
  end
  if \ready then self~note("oauth: no usable signing key; authorize and token answer temporarily_unavailable, MCP calls 401")

::method close
  expose session
  if session \== .nil then session~close
  session = .nil

::method note private
  expose logger
  use strict arg text
  if logger \== .nil then logger~logLine(text)

::method q private
  expose session
  use strict arg sql, values = (.array~new)
  binds = .array~new
  do v over values
    binds~append(.array~of("TEXT", v~string))
  end
  if binds~items = 0 then r = session~execute(sql)
  else r = session~executeBound(sql, binds)
  if r~status = "ERROR" then raise syntax 88.900 array("oauth store:" r~message)
  return r

::method nowUs private
  expose clock
  numeric digits 20
  return clock~now~fullDate

::method epoch private
  /* Unix seconds, for JWT claims */
  expose clock
  numeric digits 20
  return (clock~now~fullDate - .DateTime~new(1970, 1, 1)~fullDate) % 1000000

::method random class
  use strict arg bytes
  return .AuthBase64Url~encode(.ShKeyVault~randomBytes(bytes))

::method sha class
  use strict arg text
  return .SHA256~new(text)~digest~lower

/* ---- HTTP-shaped answers ------------------------------------------ */
::method answer class
  use strict arg status, body = "", kind = ""
  a = .directory~new
  a~STATUS = status
  a~HEADERS = .directory~new
  a~BODY = body
  a~KIND = kind
  a~LOCATION = ""
  return a

::method jsonError class
  use strict arg status, code, description = ""
  b = .directory~new
  b["error"] = code
  if description <> "" then b["error_description"] = description
  a = .ShOAuth~answer(status, b, "ERROR")
  a~HEADERS["Cache-Control"] = "no-store"
  return a

::method page class
  use strict arg status, kind, text
  return .ShOAuth~answer(status, text, kind)

::method redirect private
  expose issuer
  use strict arg uri, params
  q = ""
  do k over params~allIndexes~sort
    if params[k] = "" then iterate
    q = q || "&" || k || "=" || .AuthUriCodec~encodeComponent(params[k])
  end
  q = q || "&iss=" || .AuthUriCodec~encodeComponent(issuer)
  sepc = "?"
  if uri~pos("?") > 0 then sepc = "&"
  a = .ShOAuth~answer(302, "", "REDIRECT")
  a~LOCATION = uri || sepc || q~substr(2)
  a~HEADERS["Location"] = a~LOCATION
  return a

/* ---- discovery ----------------------------------------------------- */
::method protectedResourceMetadata
  expose issuer resource
  use strict arg path
  if path <> "/.well-known/oauth-protected-resource" & path <> "/.well-known/oauth-protected-resource/mcp" then return .ShOAuth~page(404, "NOT_FOUND", "not found")
  b = .directory~new
  b["resource"] = resource
  b["authorization_servers"] = .array~of(issuer)
  b["scopes_supported"] = .array~of(self~SCOPE)
  b["bearer_methods_supported"] = .array~of("header")
  b["resource_name"] = "Cornerman"
  return .ShOAuth~answer(200, b, "JSON")

::method serverMetadata
  expose issuer fetcher
  b = .directory~new
  b["issuer"] = issuer
  b["authorization_endpoint"] = issuer || "/authorize"
  b["token_endpoint"] = issuer || "/token"
  b["registration_endpoint"] = issuer || "/register"
  b["revocation_endpoint"] = issuer || "/revoke"      /* dev37 (RV01) */
  b["revocation_endpoint_auth_methods_supported"] = .array~of("none")
  b["response_types_supported"] = .array~of("code")
  b["grant_types_supported"] = .array~of("authorization_code", "refresh_token")
  b["code_challenge_methods_supported"] = .array~of("S256")
  b["token_endpoint_auth_methods_supported"] = .array~of("none")
  b["scopes_supported"] = .array~of(self~SCOPE)
  /* dev29 (CM01, CM02): say true only when this node can fetch a client's metadata document.
     dev16 to dev28 always said true; a client with a metadata URL then did not register and was refused. */
  if fetcher == .nil then b["client_id_metadata_document_supported"] = .JSON~false
  else b["client_id_metadata_document_supported"] = .JSON~true
  b["authorization_response_iss_parameter_supported"] = .JSON~true
  return .ShOAuth~answer(200, b, "JSON")

::method challenge
  /* 401 for an MCP call without a usable token */
  expose issuer
  use strict arg errorCode = ""
  h = 'Bearer resource_metadata="' || issuer || '/.well-known/oauth-protected-resource/mcp", scope="' || self~SCOPE || '"'
  if errorCode <> "" then h = h || ', error="' || errorCode || '"'
  a = .ShOAuth~answer(401, "", "CHALLENGE")
  a~HEADERS["WWW-Authenticate"] = h
  return a

/* ---- clients ------------------------------------------------------- */
::method isMetadataUrl class
  use strict arg id
  return id~left(8)~lower = "https://"

::method metadataUrlProblem class
  /* "" when the URL may be fetched, else why not */
  use strict arg url
  if url~left(8)~lower <> "https://" then return "not https"
  rest = url~substr(9)
  parse var rest hostport "/" path
  if path = "" | rest~pos("/") = 0 then return "no path"
  if url~pos("#") > 0 then return "fragment"
  host = hostport~lower
  if host~pos("@") > 0 then return "userinfo"
  if host~left(1) = "[" then return "IP address"
  parse var host host ":" .
  if host = "" then return "no host"
  if host~verify("0123456789.") = 0 then return "IP address"
  if host = "localhost" | host~right(10) = ".localhost" | host~right(6) = ".local" | host~right(9) = ".internal" then return "local name"
  if host~pos(".") = 0 then return "single-label name"
  return ""

::method resolveClient
  /* directory ID NAME REDIRECTS (array), or a string error code */
  expose fetcher
  use strict arg clientId
  numeric digits 20
  if clientId = "" then return "invalid_client"
  now = self~nowUs
  r = self~q("SELECT * FROM client WHERE client_id = ?", .array~of(clientId))
  if r~rowCount > 0 then do
    row = r~rows[1]
    if row["KIND"] = "DCR" | row["EXPIRES_US"] > now then return .ShOAuth~clientDir(row)
  end
  if \.ShOAuth~isMetadataUrl(clientId) then return "invalid_client"
  why = .ShOAuth~metadataUrlProblem(clientId)
  if why <> "" then do
    self~note("oauth client metadata refused (" || why || ")")
    return "invalid_client"
  end
  if fetcher == .nil then return "invalid_client"
  got = fetcher~get(clientId)
  if got == .nil then return "invalid_client"
  if got~STATUS <> 200 then return "invalid_client"
  if got~BODY~length > self~MAX_CLIENT_DOC then do
    self~note("oauth client metadata refused (over" self~MAX_CLIENT_DOC "bytes)")
    return "invalid_client"
  end
  signal on syntax name badDoc
  doc = .JSON~fromJSON(got~BODY)
  signal off syntax
  if \doc~isA(.directory) then return "invalid_client"
  if \doc~hasIndex("client_id") | \doc~hasIndex("client_name") | \doc~hasIndex("redirect_uris") then return "invalid_client"
  if doc["client_id"] \== clientId then return "invalid_client"
  if \doc["redirect_uris"]~isA(.array) then return "invalid_client"
  if doc["redirect_uris"]~items = 0 then return "invalid_client"
  if doc~hasIndex("token_endpoint_auth_method") then if doc["token_endpoint_auth_method"] <> "none" then return "invalid_client"
  life = 3600
  if got~hasIndex("MAXAGE") then if datatype(got~MAXAGE, "W") then life = min(max(got~MAXAGE, 0), 86400)
  redirects = doc["redirect_uris"]~makeString("L", "1e"x)
  self~q("INSERT OR REPLACE INTO client (client_id, kind, name, redirects, fetched_us, expires_us) VALUES (?,'CIMD',?,?,?,?)", .array~of(clientId, doc["client_name"]~string, redirects, now, now + life * 1000000))
  self~note("oauth client metadata fetched for host" .ShOAuth~hostOf(clientId))
  return .ShOAuth~clientDir(self~q("SELECT * FROM client WHERE client_id = ?", .array~of(clientId))~rows[1])
badDoc:
  return "invalid_client"

::method clientDir class
  use strict arg row
  d = .directory~new
  d~ID = row["CLIENT_ID"]
  d~NAME = row["NAME"]
  d~KIND = row["KIND"]
  d~REDIRECTS = row["REDIRECTS"]~makeArray("1e"x)
  return d

::method hostOf class
  use strict arg uri
  parse var uri . "://" hostport "/" .
  parse var hostport hostport "?" .
  return hostport~lower

::method loopbackOrHttps class
  use strict arg uri
  u = uri~lower
  if u~left(8) = "https://" then return u~length > 8
  if u~left(17) = "http://127.0.0.1:" | u~left(17) = "http://127.0.0.1/" then return .true
  if u~left(12) = "http://[::1]" then return .true
  if u~left(17) = "http://localhost:" | u~left(17) = "http://localhost/" then return .true
  return .false

/* RFC 7591, deprecated in MCP 2026-07-28, kept for older clients */
::method register
  use strict arg body
  numeric digits 20
  if \body~isA(.directory) then return .ShOAuth~jsonError(400, "invalid_client_metadata")
  method = "none"
  if body~hasIndex("token_endpoint_auth_method") then method = body["token_endpoint_auth_method"]
  if method <> "none" then return .ShOAuth~jsonError(400, "invalid_client_metadata", "only public clients (token_endpoint_auth_method none) are accepted")
  if \body~hasIndex("redirect_uris") then return .ShOAuth~jsonError(400, "invalid_redirect_uri")
  if \body["redirect_uris"]~isA(.array) then return .ShOAuth~jsonError(400, "invalid_redirect_uri")
  if body["redirect_uris"]~items = 0 then return .ShOAuth~jsonError(400, "invalid_redirect_uri")
  do u over body["redirect_uris"]
    if \.ShOAuth~loopbackOrHttps(u) | u~pos("#") > 0 then return .ShOAuth~jsonError(400, "invalid_redirect_uri", "redirect URIs are https, or http on a loopback address")
  end
  name = "MCP client"
  /* dev26 (Claude (Fable 5.2); JT05, JT09): at most 120 bytes, ending on a
     character; left(120) padded a shorter name with spaces               */
  if body~hasIndex("client_name") then do
    name = body["client_name"]~string
    if name~length > 120 then do
      n = 120
      do while n > 0
        b = name~subchar(n + 1)~c2d
        if b < 128 | b > 191 then leave
        n = n - 1
      end
      name = name~left(n)
    end
  end
  id = "dcr-" || .ShPolicyStore~randomHex(16)
  self~q("INSERT INTO client (client_id, kind, name, redirects, fetched_us, expires_us) VALUES (?,'DCR',?,?,?,'')", .array~of(id, name, body["redirect_uris"]~makeString("L", "1e"x), self~nowUs))
  self~note("oauth client registered (DCR)" id)
  b = .directory~new
  b["client_id"] = id
  b["client_name"] = name
  b["redirect_uris"] = body["redirect_uris"]
  b["token_endpoint_auth_method"] = "none"
  b["grant_types"] = .array~of("authorization_code", "refresh_token")
  b["response_types"] = .array~of("code")
  return .ShOAuth~answer(201, b, "JSON")

/* ---- the authorization endpoint ------------------------------------ */
::method canonical class
  use strict arg uri
  u = uri~strip
  parse var u scheme "://" rest
  parse var rest hostport "/" path
  out = scheme~lower || "://" || hostport~lower
  if rest~pos("/") > 0 then out = out || "/" || path
  return out~strip("T", "/")

::method authorize
  expose ready resource signin
  use strict arg params, sessionId
  numeric digits 20
  if \ready then return .ShOAuth~page(503, "ERROR", "temporarily_unavailable: Cornerman cannot sign tokens on this node just now")
  clientId = argOf(params, "client_id")
  redirectUri = argOf(params, "redirect_uri")
  state = argOf(params, "state")
  client = self~resolveClient(clientId)
  if \client~isA(.directory) then return .ShOAuth~page(400, "ERROR", "invalid_client: this application is not known to Cornerman")
  if redirectUri = "" | client~REDIRECTS~index(redirectUri) == .nil then return .ShOAuth~page(400, "ERROR", "invalid_request: the redirect address is not registered for this application")
  /* from here, errors go back to the client's registered address */
  if argOf(params, "response_type") <> "code" then return self~redirect(redirectUri, dir2("error", "invalid_request", "state", state))
  challenge = argOf(params, "code_challenge")
  if challenge = "" | argOf(params, "code_challenge_method") <> "S256" then return self~redirect(redirectUri, dir2("error", "invalid_request", "state", state))
  res = argOf(params, "resource")
  if res = "" then return self~redirect(redirectUri, dir2("error", "invalid_target", "state", state))
  if .ShOAuth~canonical(res) \== resource then return self~redirect(redirectUri, dir2("error", "invalid_target", "state", state))
  scope = argOf(params, "scope")
  if scope = "" then scope = self~SCOPE
  do w over scope~space(1)~makeArray(" ")
    if w <> self~SCOPE & w <> "offline_access" then return self~redirect(redirectUri, dir2("error", "invalid_scope", "state", state))
  end
  txId = "T" || .ShPolicyStore~randomHex(12)
  self~q("INSERT INTO tx (id, client_id, redirect_uri, state, challenge, resource, scope, created_us) VALUES (?,?,?,?,?,?,?,?)", .array~of(txId, clientId, redirectUri, state, challenge, resource, self~SCOPE, self~nowUs))
  acc = .nil
  if sessionId <> "" then acc = signin~resolve(sessionId)
  if acc == .nil then do
    a = .ShOAuth~page(200, "SIGN_IN", "Sign in to Cornerman to connect" client~NAME || ". After signing in you return to this request.")
    a~HEADERS["X-Cornerman-Tx"] = txId
    return a
  end
  return self~consentPage(txId, sessionId)

::method consentPage
  expose signin
  use strict arg txId, sessionId
  numeric digits 20
  tx = self~txRow(txId)
  if tx == .nil then return .ShOAuth~page(400, "ERROR", "This request has expired; start again from your application.")
  acc = signin~resolve(sessionId)
  if acc == .nil then return .ShOAuth~page(200, "SIGN_IN", "Sign in to Cornerman first.")
  client = self~resolveClient(tx["CLIENT_ID"])
  if \client~isA(.directory) then return .ShOAuth~page(400, "ERROR", "invalid_client")
  t = "Allow" client~NAME "to use Cornerman as" acc~EMAIL || "?" || "0a"x
  t = t || "It will return to" .ShOAuth~hostOf(tx["REDIRECT_URI"]) || "." || "0a"x
  t = t || "It may run the hold, store and search your knowledge slots, and prepare second opinions; a billed call still needs your confirmation here." || "0a"x
  a = .ShOAuth~page(200, "CONSENT", t)
  a~HEADERS["X-Cornerman-Tx"] = txId
  a~HEADERS["X-Cornerman-Account"] = .ShOAuth~sha(acc~ACCOUNT)      /* dev39 (CL14) */
  return a

::method txRow private
  use strict arg txId
  numeric digits 20
  r = self~q("SELECT * FROM tx WHERE id = ?", .array~of(txId))
  if r~rowCount = 0 then return .nil
  if self~nowUs - r~rows[1]["CREATED_US"] > self~TX_SECONDS * 1000000 then return .nil
  return r~rows[1]

/* The user's decision, on the user channel (a POST from the consent page). */
::method approve
  expose ready signin
  use strict arg txId, sessionId, allow, shown = ""      /* dev39 (CL14): the account that the page named */
  numeric digits 20
  if \ready then return .ShOAuth~page(503, "ERROR", "temporarily_unavailable")
  tx = self~txRow(txId)
  if tx == .nil then return .ShOAuth~page(400, "ERROR", "This request has expired; start again from your application.")
  acc = signin~resolve(sessionId)
  if acc == .nil then return .ShOAuth~page(200, "SIGN_IN", "Sign in to Cornerman first.")
  if shown \== "" then if shown \== .ShOAuth~sha(acc~ACCOUNT) then return self~consentPage(txId, sessionId)
  self~q("DELETE FROM tx WHERE id = ?", .array~of(txId))
  if allow \== .true then do
    self~note("oauth consent denied by account" acc~ACCOUNT)
    return self~redirect(tx["REDIRECT_URI"], dir2("error", "access_denied", "state", tx["STATE"]))
  end
  code = .ShOAuth~random(32)
  grantId = "G" || .ShPolicyStore~randomHex(12)
  self~q("INSERT INTO code (hash, client_id, redirect_uri, resource, scope, account, challenge, grant_id, created_us, used) VALUES (?,?,?,?,?,?,?,?,?,'')", -
    .array~of(.ShOAuth~sha(code), tx["CLIENT_ID"], tx["REDIRECT_URI"], tx["RESOURCE"], tx["SCOPE"], acc~ACCOUNT, tx["CHALLENGE"], grantId, self~nowUs))
  self~note("oauth consent given by account" acc~ACCOUNT "to client host" .ShOAuth~hostOf(tx["CLIENT_ID"]))
  return self~redirect(tx["REDIRECT_URI"], dir2("code", code, "state", tx["STATE"]))

/* ---- the token endpoint -------------------------------------------- */
::method token
  expose ready
  use strict arg form
  if \ready then return .ShOAuth~jsonError(503, "temporarily_unavailable")
  gt = argOf(form, "grant_type")
  if gt = "authorization_code" then return self~codeGrant(form)
  if gt = "refresh_token" then return self~refreshGrant(form)
  return .ShOAuth~jsonError(400, "unsupported_grant_type")

::method revoke
  /* dev37 (RV01): RFC 7009.  A refresh or an access token ends its whole grant; an unknown one answers the same */
  expose ready
  use strict arg form
  if \ready then return .ShOAuth~jsonError(503, "temporarily_unavailable")
  token = argOf(form, "token")
  if token = "" then return .ShOAuth~jsonError(400, "invalid_request")
  grant = self~grantOfToken(token)
  if grant \== "" then do
    row = self~q("SELECT client_id, revoked FROM oauth_grant WHERE id = ?", .array~of(grant))~rows
    client = argOf(form, "client_id")
    if row~items > 0 then if row[1]["REVOKED"] = "" & (client = "" | client == row[1]["CLIENT_ID"]) then self~revokeGrant(grant, "revoked by the client")
  end
  return .ShOAuth~answer(200, "", "NONE")

::method grantOfToken private
  /* the grant that a refresh token or a sound access token belongs to, or "" */
  expose jwt issuer
  use strict arg token
  r = self~q("SELECT grant_id FROM refresh WHERE hash = ?", .array~of(.ShOAuth~sha(token)))
  if r~rowCount > 0 then return r~rows[1]["GRANT_ID"]
  v = jwt~verify(token, "cornerman-oauth")
  if \v~ok then return ""
  c = v~claims
  if \c~hasIndex("iss") | \c~hasIndex("gid") then return ""
  if c["iss"] \== issuer then return ""
  return c["gid"]

::method verifierOk class
  use strict arg v
  if v~length < 43 | v~length > 128 then return .false
  return v~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~") = 0

::method codeGrant private
  expose resource
  use strict arg form
  numeric digits 20
  code = argOf(form, "code")
  r = self~q("SELECT * FROM code WHERE hash = ?", .array~of(.ShOAuth~sha(code)))
  if code = "" | r~rowCount = 0 then return .ShOAuth~jsonError(400, "invalid_grant")
  row = r~rows[1]
  if row["USED"] <> "" then do
    self~revokeGrant(row["GRANT_ID"], "code used twice")
    return .ShOAuth~jsonError(400, "invalid_grant")
  end
  self~q("UPDATE code SET used = ? WHERE hash = ?", .array~of(self~nowUs, row["HASH"]))
  if self~nowUs - row["CREATED_US"] > self~CODE_SECONDS * 1000000 then return .ShOAuth~jsonError(400, "invalid_grant")
  if argOf(form, "client_id") \== row["CLIENT_ID"] then return .ShOAuth~jsonError(400, "invalid_grant")
  if argOf(form, "redirect_uri") \== row["REDIRECT_URI"] then return .ShOAuth~jsonError(400, "invalid_grant")
  res = argOf(form, "resource")
  if res = "" then return .ShOAuth~jsonError(400, "invalid_target")
  if .ShOAuth~canonical(res) \== row["RESOURCE"] then return .ShOAuth~jsonError(400, "invalid_target")
  v = argOf(form, "code_verifier")
  if \.ShOAuth~verifierOk(v) then return .ShOAuth~jsonError(400, "invalid_grant")
  if \.Pkce~verify(v, row["CHALLENGE"]) then return .ShOAuth~jsonError(400, "invalid_grant")
  self~q("INSERT INTO oauth_grant (id, account, client_id, scope, resource, created_us, revoked) VALUES (?,?,?,?,?,?,'')", .array~of(row["GRANT_ID"], row["ACCOUNT"], row["CLIENT_ID"], row["SCOPE"], row["RESOURCE"], self~nowUs))
  self~note("oauth tokens issued: grant" row["GRANT_ID"] "account" row["ACCOUNT"] "client host" .ShOAuth~hostOf(row["CLIENT_ID"]))
  return self~issue(row["GRANT_ID"], row["ACCOUNT"], row["CLIENT_ID"], row["SCOPE"])

::method refreshGrant private
  expose resource
  use strict arg form
  numeric digits 20
  rt = argOf(form, "refresh_token")
  r = self~q("SELECT * FROM refresh WHERE hash = ?", .array~of(.ShOAuth~sha(rt)))
  if rt = "" | r~rowCount = 0 then return .ShOAuth~jsonError(400, "invalid_grant")
  row = r~rows[1]
  if row["USED"] <> "" then do
    self~revokeGrant(row["GRANT_ID"], "spent refresh token presented")
    return .ShOAuth~jsonError(400, "invalid_grant")
  end
  g = self~q("SELECT * FROM oauth_grant WHERE id = ?", .array~of(row["GRANT_ID"]))
  if g~rowCount = 0 then return .ShOAuth~jsonError(400, "invalid_grant")
  grant = g~rows[1]
  if grant["REVOKED"] <> "" then return .ShOAuth~jsonError(400, "invalid_grant")
  if self~nowUs > row["EXPIRES_US"] then return .ShOAuth~jsonError(400, "invalid_grant")
  if argOf(form, "client_id") \== grant["CLIENT_ID"] then return .ShOAuth~jsonError(400, "invalid_grant")
  res = argOf(form, "resource")
  if res <> "" then if .ShOAuth~canonical(res) \== grant["RESOURCE"] then return .ShOAuth~jsonError(400, "invalid_target")
  self~q("UPDATE refresh SET used = ? WHERE hash = ?", .array~of(self~nowUs, row["HASH"]))
  self~note("oauth refresh rotated: grant" grant["ID"])
  return self~issue(grant["ID"], grant["ACCOUNT"], grant["CLIENT_ID"], grant["SCOPE"])

::method issue private
  expose jwt issuer resource
  use strict arg grantId, account, clientId, scope
  numeric digits 20
  now = self~epoch
  claims = .directory~new
  claims["iss"] = issuer
  claims["aud"] = resource
  claims["sub"] = account
  claims["client_id"] = clientId
  claims["scope"] = scope
  claims["iat"] = now
  claims["exp"] = now + self~ACCESS_SECONDS
  claims["jti"] = .ShPolicyStore~randomHex(12)
  claims["gid"] = grantId
  access = jwt~sign(claims, "cornerman-oauth")
  rt = .ShOAuth~random(32)
  self~q("INSERT INTO refresh (hash, grant_id, created_us, expires_us, used) VALUES (?,?,?,?,'')", .array~of(.ShOAuth~sha(rt), grantId, self~nowUs, self~nowUs + self~REFRESH_SECONDS * 1000000))
  b = .directory~new
  b["access_token"] = access
  b["token_type"] = "Bearer"
  b["expires_in"] = self~ACCESS_SECONDS
  b["refresh_token"] = rt
  b["scope"] = scope
  a = .ShOAuth~answer(200, b, "JSON")
  a~HEADERS["Cache-Control"] = "no-store"
  return a

::method revokeGrant
  use strict arg grantId, why
  self~q("UPDATE oauth_grant SET revoked = ? WHERE id = ? AND revoked = ''", .array~of(self~nowUs, grantId))
  self~q("UPDATE refresh SET used = ? WHERE grant_id = ? AND used = ''", .array~of(self~nowUs, grantId))
  self~note("oauth grant" grantId "revoked (" || why || ")")
  return .true

/* ---- the resource side --------------------------------------------- */
/* headers: a directory with Authorization; query: the URL's parameters.
   Answers the account id, or a 401 answer.                              */
::method bearer
  expose ready jwt issuer resource
  use strict arg headers, query = .nil
  numeric digits 20
  if query \== .nil then if argOf(query, "access_token") <> "" then return self~challenge("invalid_request")
  auth = argOf(headers, "Authorization")
  if auth = "" then return self~challenge
  if auth~word(1)~lower <> "bearer" | auth~words <> 2 then return self~challenge("invalid_token")
  if \ready then return self~challenge("invalid_token")
  v = jwt~verify(auth~word(2), "cornerman-oauth")
  if \v~ok then return self~challenge("invalid_token")
  c = v~claims
  do k over .array~of("iss", "aud", "sub", "exp", "gid")
    if \c~hasIndex(k) then return self~challenge("invalid_token")
  end
  if c["iss"] \== issuer | c["aud"] \== resource then return self~challenge("invalid_token")
  if \datatype(c["exp"], "W") then return self~challenge("invalid_token")
  if c["exp"] <= self~epoch then return self~challenge("invalid_token")
  g = self~q("SELECT revoked, account FROM oauth_grant WHERE id = ?", .array~of(c["gid"]))
  if g~rowCount = 0 then return self~challenge("invalid_token")
  if g~rows[1]["REVOKED"] <> "" | g~rows[1]["ACCOUNT"] \== c["sub"] then return self~challenge("invalid_token")
  return c["sub"]

::method clientHostOf
  /* dev9 (DZ04-DZ07): the host of the client_id URL the bearer token was
     issued to, checked as bearer checks it; "" when the token does not
     verify or the client has no URL identity. The zone adapter names the
     recipient by it; a client's own claim about its region is not read.  */
  expose ready jwt issuer resource
  use strict arg token
  numeric digits 20
  if \ready | token~class \== .String | token = "" then return ""
  v = jwt~verify(token, "cornerman-oauth")
  if \v~ok then return ""
  c = v~claims
  do k over .array~of("iss", "aud", "sub", "exp", "gid")
    if \c~hasIndex(k) then return ""
  end
  if c["iss"] \== issuer | c["aud"] \== resource then return ""
  if \datatype(c["exp"], "W") then return ""
  if c["exp"] <= self~epoch then return ""
  g = self~q("SELECT revoked, account, client_id FROM oauth_grant WHERE id = ?", .array~of(c["gid"]))
  if g~rowCount = 0 then return ""
  row = g~rows[1]
  if row["REVOKED"] <> "" | row["ACCOUNT"] \== c["sub"] then return ""
  id = row["CLIENT_ID"]
  if id~left(8)~lower <> "https://" then return ""
  return .ShOAuth~hostOf(id)

::method clientIdOf
  /* dev23 (PM01): the client_id a bearer token was issued to, checked as
     bearer checks it; "" when the token does not verify                  */
  expose ready jwt issuer resource
  use strict arg token
  numeric digits 20
  if \ready | token~class \== .String | token = "" then return ""
  v = jwt~verify(token, "cornerman-oauth")
  if \v~ok then return ""
  c = v~claims
  do k over .array~of("iss", "aud", "sub", "exp", "gid")
    if \c~hasIndex(k) then return ""
  end
  if c["iss"] \== issuer | c["aud"] \== resource then return ""
  if \datatype(c["exp"], "W") then return ""
  if c["exp"] <= self~epoch then return ""
  g = self~q("SELECT revoked, account, client_id FROM oauth_grant WHERE id = ?", .array~of(c["gid"]))
  if g~rowCount = 0 then return ""
  row = g~rows[1]
  if row["REVOKED"] <> "" | row["ACCOUNT"] \== c["sub"] then return ""
  return row["CLIENT_ID"]

/* ---- the user channel ---------------------------------------------- */
::method grantsOf
  use strict arg account
  return self~q("SELECT id, client_id, created_us, revoked FROM oauth_grant WHERE account = ? ORDER BY created_us", .array~of(account))~rows

::method programsOf
  /* dev37 (CP01): the clients with a live grant of this account: client_id, name, first grant */
  use strict arg account
  numeric digits 20
  return self~q("SELECT g.client_id AS client_id, MIN(g.created_us) AS since, MAX(c.name) AS name FROM oauth_grant g LEFT JOIN client c ON c.client_id = g.client_id WHERE g.account = ? AND g.revoked = '' AND EXISTS (SELECT 1 FROM refresh r WHERE r.grant_id = g.id AND r.used = '' AND CAST(r.expires_us AS INTEGER) > ?) GROUP BY g.client_id ORDER BY since", .array~of(account, self~nowUs))~rows

::method revokeClient
  use strict arg account, clientId
  n = 0
  do row over self~q("SELECT id FROM oauth_grant WHERE account = ? AND client_id = ? AND revoked = ''", .array~of(account, clientId))~rows
    self~revokeGrant(row["ID"], "revoked by the user")
    n = n + 1
  end
  return n

::method purgeAccount
  /* a tenant moved into its zone: nothing of its OAuth state stays here */
  use strict arg account
  grants = self~q("SELECT id FROM oauth_grant WHERE account = ?", .array~of(account))~rows
  do g over grants
    self~q("DELETE FROM refresh WHERE grant_id = ?", .array~of(g["ID"]))
  end
  self~q("DELETE FROM oauth_grant WHERE account = ?", .array~of(account))
  self~q("DELETE FROM code WHERE account = ?", .array~of(account))
  self~q("VACUUM")
  self~q("PRAGMA wal_checkpoint(TRUNCATE)")
  self~note("oauth state purged for account" account "grants" grants~items)
  return grants~items

::routine argOf
  use strict arg d, name
  if d == .nil then return ""
  do k over d~allIndexes
    if k~upper = name~upper then return d[k]~string~strip
  end
  return ""

::routine dir2
  use strict arg k1, v1, k2, v2
  d = .directory~new
  d[k1] = v1
  d[k2] = v2
  return d
