/* CornermanLinked.cls -- dev41: a customer's own account at a provider pays (linked billing).
 * Architecture: Tom Dyer (24 Dec 2026: "and then it bills their anthropic acct"; 25 Dec 2026: OpenAI and xAI will have
 * similar features, so who pays belongs to the provider and not to Anthropic).
 * Code: Claude (Opus 5.6), Cornerman chat, 2026-12-25.
 * Sealed expectations: tests/linked/expected.txt LB01-LB22 (REQ-00015451).
 *
 *  CmLinkedSettings   the config keys of claudebilling=ON, checked.  No socket, no HTTPS client.
 *  CmLinkedAccounts   what the activity that owns the service does: attempts, the state of a link, renewals, refusals.
 *                     It never talks to the network; CornermanLinkedNet.cls does.
 *  CmLinkedEgress     stands in front of a CmEgress with the same methods.  A call that a link pays for gets the
 *                     customer's access token here, after a renewal when that is needed.
 *
 * The way chosen: each customer's own access token.  It can bill that customer and nobody else.
 *
 * The states of a link in the vault:
 *   NONE      no link; the profile at Anthropic is kept for the next one
 *   LINKED    it pays
 *   RENEWING  its renewal token has left, or may have.  Anthropic ends a link whose renewal token comes twice, so a
 *             process that finds this state and did not set it itself never sends that token (LB17)
 *   ENDED     refused until the person links again or removes the link.  The stored key is not used instead (LB13)
 *
 * Config keys (it needs outside=LIVE too):
 *   claudebilling=ON     claudeclient=clid_...
 *   secrets/claude-client.secret   the client secret of the OAuth app, one line, mode 600
 *   secrets/claude-operator.key    an API key of our own organization, only to make user profiles, one line, mode 600
 */

::class CmLinkedSettings public
::constant module_version "0.1-dev41"
::constant module_lastChanged "2026-12-25"
::constant SECRET_FILE "claude-client.secret"
::constant OPERATOR_FILE "claude-operator.key"
::attribute problem get
::attribute client get
::attribute on get

::method init
  expose problem client on folder
  use strict arg cfg
  way = self~text(cfg~CLAUDEBILLING)~upper
  on = way == "ON"
  client = self~text(cfg~CLAUDECLIENT)
  folder = self~text(cfg~SECRETS) || .File~separator
  problem = ""
  if \on then do
    if way \== "" & way \== "OFF" then problem = "LINKED_CONFIG claudebilling is ON or OFF"
    return
  end
  select
    when client == "" then problem = "LINKED_CONFIG the config names no claudeclient"
    when client~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.") > 0 then problem = "LINKED_CONFIG claudeclient is not a client id"
    when self~text(cfg~OUTSIDE)~upper \== "LIVE" then problem = "LINKED_CONFIG claudebilling=ON needs outside=LIVE"
    otherwise do
      problem = self~fileProblem(self~SECRET_FILE)
      if problem == "" then problem = self~fileProblem(self~OPERATOR_FILE)
    end
  end

::method fileProblem private
  expose folder
  use strict arg name
  if \.File~new(folder || name)~exists then return "LINKED_SECRET the secrets folder holds no" name
  if .CmFs~modeOf(folder || name)~right(2) \== "00" then return "LINKED_SECRET" name "is readable by group or others"
  v = self~line(name)
  if v == "" then return "LINKED_SECRET" name "is empty"
  if v~verify(xrange("21"x, "7e"x)) > 0 then return "LINKED_SECRET" name "holds a character that no key has"
  return ""

::method secret unguarded
  return self~line(self~SECRET_FILE)
::method operatorKey unguarded
  return self~line(self~OPERATOR_FILE)

::method line private unguarded
  /* read when it is needed, and kept nowhere */
  expose folder
  use strict arg name
  s = .stream~new(folder || name)
  if s~open("read") \== "READY:" then return ""
  t = ""
  if s~lines > 0 then t = s~linein~strip
  s~close
  return t

::method text private
  use strict arg v
  if v == .nil then return ""
  return v~string~strip

/* ---------------------------------------------------------------------- */
::class CmLinkedAccounts public
::constant module_version "0.1-dev41"
::constant module_lastChanged "2026-12-25"
::constant ISSUER "https://identity.anthropic.com/users"
::constant AUTHORIZE "https://auth.claude.com/oauth/authorize"
::constant CALLBACK "/keys/claude/callback"
::constant THEIR_PAGE "https://platform.claude.com/keys/linked-platforms"
::constant SECONDS 900             /* how long an attempt may take */
::constant MOST 2000               /* attempts kept */
::constant RENEW_BELOW 600         /* seconds left on an access token */
::constant YOUNG 60                /* a new link may be refused in its first seconds */
::attribute settings get
::attribute net                    /* CmLinkedCalls */

::method init
  expose service settings clock tries order renewing
  use strict arg service, settings, clock
  self~net = .nil
  tries = .directory~new
  order = .queue~new
  renewing = .set~new              /* tenant|provider whose renewal this process has sent */

/* ---- linking (LB04-LB08) ----------------------------------------------- */
::method open
  /* after the person's own button: the name of an attempt */
  expose service tries order
  use strict arg account, tenant, provider, one, day
  self~sweep
  t = .directory~new
  t~ACCOUNT = account
  t~TENANT = tenant
  t~PROVIDER = provider
  t~ONE = one
  t~DAY = day
  t~MADE = self~nowSeconds
  t~SESSION = ""
  t~STATE = .ShSignin~token
  t~VERIFIER = .ShSignin~token
  key = .ShSignin~hash(t~STATE)
  tries[key] = t
  order~queue(key)
  do while order~items > self~MOST
    x = tries~remove(order~pull)
  end
  self~note("begin", provider)
  return key

::method begin
  /* the attempt is now this session's; what a worker needs to ask Anthropic, or .nil */
  expose service settings tries
  use strict arg key, session
  self~sweep
  t = tries[key]
  if t == .nil then return .nil
  t~SESSION = .ShSignin~hash(session)
  out = .directory~new
  out~KEY = key
  out~CLIENT = settings~client
  out~REFERENCE = .SHA256~new("cornerman-profile|" || t~TENANT)~digest~lower~left(32)      /* opaque: no name, no address */
  out~PROFILE = ""
  row = service~vault~linkRow(t~TENANT, t~PROVIDER)
  if row \== .nil then out~PROFILE = row~PROFILE
  out~STATE = t~STATE
  out~CHALLENGE = .Pkce~challenge(t~VERIFIER)
  out~REDIRECT = self~redirectUri
  return out

::method keepProfile
  /* LB04: on disk before anything else is asked; the profile to use, which is an earlier one when there is one */
  expose service tries
  use strict arg key, profile
  t = tries[key]
  if t == .nil then return ""
  return service~vault~linkProfile(t~TENANT, t~PROVIDER, profile)

::method drop
  /* an attempt that did not get as far as the browser */
  expose tries
  use strict arg key, code
  x = tries~remove(key)
  self~note("refused", code)
  return code

::method authorizeAt
  expose settings
  use strict arg requestUri
  return self~AUTHORIZE || "?client_id=" || .AuthUriCodec~encodeComponent(settings~client) || "&request_uri=" || .AuthUriCodec~encodeComponent(requestUri)

::method redirectUri
  expose service
  return service~siteOrigin || self~CALLBACK

::method take
  /* LB06: state, then iss, then error, and the same person.  A ticket for the one exchange, or a code; the attempt is used up */
  expose service settings tries
  use strict arg session, params
  self~sweep
  state = self~pick(params, "state")
  if state == "" | session == "" then return self~refuse("STATE")
  key = .ShSignin~hash(state)
  t = tries[key]
  if t == .nil then return self~refuse("STATE")
  if t~SESSION \== .ShSignin~hash(session) then return self~refuse("STATE")
  acc = service~signin~resolve(session)
  if acc == .nil then return self~refuse("STATE")
  if acc~ACCOUNT \== t~ACCOUNT then return self~refuse("STATE")
  x = tries~remove(key)
  if self~pick(params, "iss") \== self~ISSUER then return self~refuse("ISSUER")
  e = self~pick(params, "error")
  if e == "user_profile_already_linked" then return self~refuse("ALREADY_LINKED")
  if e \== "" then return self~refuse("NOT_COMPLETED")
  code = self~pick(params, "code")
  if code == "" then return self~refuse("NO_CODE")
  out = .directory~new
  out~KIND = "TICKET"
  out~CODE = code
  out~VERIFIER = t~VERIFIER
  out~REDIRECT = self~redirectUri
  out~CLIENT = settings~client
  out~TRY = t
  return out

::method finish
  /* LB07, LB08 */
  expose service
  use strict arg ticket, reply
  if reply~CODE \== "" then return self~refuse(reply~CODE)
  t = ticket~TRY
  /* the row must still be there: a purge may have come between */
  if service~vault~linkRow(t~TENANT, t~PROVIDER) == .nil then return self~refuse("GONE")
  numeric digits 20
  now = self~nowSeconds
  service~vault~linkStore(t~TENANT, t~PROVIDER, reply~CONNECTION, reply~ACCESS, reply~REFRESH, now + reply~SECONDS, now + reply~REFRESH_SECONDS, t~ONE, t~DAY, now)
  self~note("linked", t~PROVIDER)
  out = .directory~new
  out~KIND = "LINKED"
  out~CODE = ""
  return out

::method refuse private
  use strict arg code
  self~note("refused", code)
  out = .directory~new
  out~KIND = "REFUSED"
  out~CODE = code
  return out

/* ---- ending (LB19) ------------------------------------------------------ */
::method close
  /* ended here at once; the profile whose link Anthropic must end, or "" */
  expose service
  use strict arg tenant, provider
  row = service~vault~linkRow(tenant, provider)
  if row == .nil then return ""
  service~vault~linkEnd(tenant, provider)
  self~note("ended by the person", provider)
  return row~PROFILE

/* ---- the state of a link ------------------------------------------------- */
::method stateOf
  /* NONE, LINKED or ENDED, as a caller sees it.  RENEWING that this process did not set is a lost renewal (LB17) */
  expose service renewing
  use strict arg tenant, provider
  numeric digits 20
  row = service~vault~linkRow(tenant, provider)
  if row == .nil then return "NONE"
  if row~STATE == "RENEWING" then do
    if renewing~hasIndex(tenant || "|" || provider) then return "LINKED"
    self~ended(tenant, provider, "RENEWAL_LOST")
    return "ENDED"
  end
  if row~STATE == "LINKED" then if row~REFRESH_UNTIL <= self~nowSeconds then do
    self~ended(tenant, provider, "TOO_OLD")
    return "ENDED"
  end
  return row~STATE

::method ended private
  expose service
  use strict arg tenant, provider, why
  service~vault~linkState(tenant, provider, "ENDED", why)
  self~note("ended", why)

::method token
  /* KIND READY with ACCESS, RENEW with a ticket for net~renew, WAIT, or ENDED */
  expose service settings renewing
  use strict arg tenant, provider
  numeric digits 20
  out = .directory~new
  out~KIND = "ENDED"
  if self~stateOf(tenant, provider) \== "LINKED" then return out
  row = service~vault~linkRow(tenant, provider)
  if row~STATE == "RENEWING" then do
    out~KIND = "WAIT"
    return out
  end
  s = service~vault~linkSecrets(tenant, provider)
  if s == .nil then do
    self~ended(tenant, provider, "DAMAGED")
    return out
  end
  if row~ACCESS_UNTIL - self~nowSeconds >= self~RENEW_BELOW then do
    out~KIND = "READY"
    out~ACCESS = s~ACCESS
    return out
  end
  /* LB15: on disk before the token can leave */
  service~vault~linkState(tenant, provider, "RENEWING", row~TROUBLE)
  renewing~put(tenant || "|" || provider)
  out~KIND = "RENEW"
  out~NAME = tenant || "|" || provider
  out~TENANT = tenant
  out~PROVIDER = provider
  out~CONNECTION = row~CONNECTION
  out~REFRESH = s~REFRESH
  out~CLIENT = settings~client
  self~note("renewal", "SENT")
  return out

::method renewed
  /* LB15, LB16: what came of a renewal.  A link that the person ended or made again meanwhile is left alone */
  expose service renewing
  use strict arg r
  numeric digits 20
  renewing~remove(r~NAME)
  row = service~vault~linkRow(r~TENANT, r~PROVIDER)
  if row == .nil then return
  if row~STATE \== "RENEWING" | row~CONNECTION \== r~CONNECTION then do
    self~note("renewal", "THROWN_AWAY")
    return
  end
  select
    when r~KIND == "NEW" then do
      now = self~nowSeconds
      service~vault~linkRenew(r~TENANT, r~PROVIDER, r~ACCESS, r~REFRESH, now + r~SECONDS, now + r~REFRESH_SECONDS)
      self~note("renewal", "DONE")
    end
    when r~KIND == "KEPT" then do
      service~vault~linkState(r~TENANT, r~PROVIDER, "LINKED", "RENEWAL_FAILED")
      self~note("renewal", "KEPT" r~CODE)
    end
    otherwise self~ended(r~TENANT, r~PROVIDER, r~CODE)
  end

/* ---- refusals (LB18) ------------------------------------------------------ */
::method answered
  /* an outcome of a call that a link paid for: "" or a word; the state of the link follows it */
  expose service
  use strict arg o
  numeric digits 20
  if o~KIND \== "ANSWERED" then return ""
  tenant = o~TENANT
  provider = o~PROVIDER
  row = service~vault~linkRow(tenant, provider)
  if row == .nil then return ""
  if o~STATUS = 200 then do
    if row~TROUBLE \== "" & row~STATE \== "ENDED" then service~vault~linkState(tenant, provider, row~STATE, "")
    return ""
  end
  code = self~errorCode(o~BODY)
  select
    when o~STATUS = 401 then word = "LINK_TOKEN"
    when o~STATUS = 402 & code == "linked_organization_spend_limit_reached" then word = "LINK_LIMIT"
    when o~STATUS = 402 then word = "LINK_BILLING"
    when o~STATUS = 403 & code == "user_profile_not_billable" then word = "LINK_BILLING"
    when o~STATUS = 403 & code == "user_profile_billing_not_authorized" then do
      if self~nowSeconds - row~MADE < self~YOUNG then word = "LINK_NEW"
      else word = "LINK_ENDED"
    end
    when o~STATUS = 429 & code == "enforced_spend_limit_reached" then word = "LINK_OURS"
    otherwise return ""
  end
  self~note("refusal", word)
  if row~STATE \== "LINKED" & row~STATE \== "RENEWING" then return word
  if word == "LINK_ENDED" then self~ended(tenant, provider, "NOT_AUTHORIZED")
  else service~vault~linkState(tenant, provider, row~STATE, word)
  if word == "LINK_TOKEN" then service~vault~linkStale(tenant, provider)
  return word

::method errorCode private
  /* error.details.error_code, or "" */
  use strict arg body
  signal on syntax name none
  v = .ShJsonPath~get(.json~fromJSON(body), "error.details.error_code")
  if v \== .nil then return v~string
none:
  return ""

/* ---- small parts ------------------------------------------------------ */
::method kept
  expose tries
  return tries~items

::method sweep private
  expose tries order
  numeric digits 20
  limit = self~nowSeconds - self~SECONDS
  do while order~items > 0
    t = tries[order~peek]
    if t \== .nil then if t~MADE >= limit then leave
    x = tries~remove(order~pull)
  end

::method nowSeconds
  expose clock
  numeric digits 20
  return (clock~now~fullDate - .DateTime~new(1970, 1, 1)~fullDate) % 1000000

::method pick private
  use strict arg d, name
  v = d[name]
  if v == .nil then return ""
  if v~isA(.String) then return v~string
  return ""

::method note private
  /* LB21: an event and a code, never a token, a code, a state or an address */
  expose service
  use strict arg event, code
  service~logLine("linked billing" event code)

/* ---------------------------------------------------------------------- */
::class CmLinkedEgress public
/* The owner's activity calls every method here, as with CmEgress. */
::constant module_version "0.1-dev41"
::constant module_lastChanged "2026-12-25"

::method init
  expose inner accounts parked ready failed mine
  use strict arg inner, accounts
  parked = .directory~new          /* tenant|provider -> the calls that wait for its renewal */
  ready = .queue~new               /* calls that may go when there is room */
  failed = .queue~new              /* outcomes of calls that never left */
  mine = .set~new                  /* names of calls that a link pays for */

::method problem
  expose inner
  return inner~problem

::method free
  expose inner ready parked
  if ready~items > 0 then return .false
  if parked~items >= 8 then return .false
  return inner~free

::method waitingCalls private
  expose parked ready failed
  n = ready~items + failed~items
  do k over parked~allIndexes
    n = n + parked[k]~items
  end
  return n

::method busy
  expose inner
  return inner~busy + self~waitingCalls

::method knows
  expose inner parked ready failed
  use strict arg name
  if inner~knows(name) then return .true
  do t over ready
    if t~NAME == name then return .true
  end
  do t over failed
    if t~NAME == name then return .true
  end
  do k over parked~allIndexes
    do t over parked[k]
      if t~NAME == name then return .true
    end
  end
  return .false

::method send
  expose inner
  use strict arg ticket
  if ticket~PAYER \== "LINKED" then return inner~send(ticket)
  if self~knows(ticket~NAME) then return .false
  self~way(ticket)
  return .true

::method way private
  /* one call that a link pays for: out, or waiting, or refused */
  expose inner accounts parked mine
  use strict arg ticket
  a = accounts~token(ticket~TENANT, ticket~PROVIDER)
  key = ticket~TENANT || "|" || ticket~PROVIDER
  select
    when a~KIND == "READY" then do
      /* LB10: the customer's token and no other credential */
      ticket~HEADERS~remove("x-api-key")
      ticket~HEADERS["authorization"] = "Bearer" a~ACCESS
      mine~put(ticket~NAME)
      x = inner~send(ticket)
    end
    when a~KIND == "ENDED" then self~fail(ticket, "LINK_ENDED")
    otherwise do
      if \parked~hasIndex(key) then parked[key] = .queue~new
      parked[key]~queue(ticket)
      if a~KIND == "RENEW" then accounts~net~startRenewal(a)
    end
  end

::method fail private
  expose failed
  use strict arg ticket, code
  o = .directory~new
  o~NAME = ticket~NAME
  o~TENANT = ticket~TENANT
  o~QUOTE = ticket~QUOTE
  o~SHA = ticket~SHA
  o~PROVIDER = ticket~PROVIDER
  o~KIND = "NOT_SENT"
  o~CODE = code
  o~STATUS = 0
  o~BODY = ""
  o~MS = 0
  failed~queue(o)

::method collect
  expose inner accounts parked ready failed mine
  /* renewals first: they set calls free, or refuse them */
  do forever
    r = accounts~net~collectRenewal
    if r == .nil then leave
    accounts~renewed(r)
    calls = parked~remove(r~NAME)
    if calls == .nil then iterate
    do t over calls
      if r~KIND == "KEPT" then self~fail(t, "LINK_RENEWAL")      /* LB16: the call has not been sent */
      else ready~queue(t)
    end
  end
  do while ready~items > 0
    if \inner~free then leave
    self~way(ready~pull)
  end
  if failed~items > 0 then return failed~pull
  o = inner~collect
  if o == .nil then return .nil
  if mine~hasIndex(o~NAME) then do
    mine~remove(o~NAME)
    o~WORD = accounts~answered(o)
  end
  return o

::requires "CornermanSignin.cls"
::requires "CornermanFs.cls"
::requires "SleeperHoldOpinion.cls"
::requires "JwtOidc.cls"
::requires "AuthCodec.cls"
::requires "crypto.cls"
::requires "json.cls"
