/* CornermanClaude.cls -- dev39: sign in with Claude.
 * Architecture: Tom Dyer (24 Dec 2026: "that's for the log on to claude to painlessly pass through claude -> cornerman").
 * Code: Claude (Opus 5.6), Cornerman chat, 2026-12-24.
 * Sealed expectations: tests/claudesignin/expected.txt CL01-CL20.
 *
 *  CmClaudeSettings  the config keys of claudesignin=ON, checked.  No socket, no HTTPS client.
 *  CmClaudeSignin    what the activity that owns the service does: attempts, the checks of the callback and of the ID
 *                    token, and whose account it is.  It never talks to the network.
 *
 * The calls to Anthropic are in CornermanClaudeNet.cls, which is loaded only with claudesignin=ON.  A listener worker
 * makes them, outside the service, between take and finish:
 *
 *   begin(cookie)            -> where to send the browser, and its cookie
 *   take(cookie, params)     -> a ticket for one token request, or a refusal        (state, then iss, then error)
 *   net~exchange(ticket)     -> the ID token and the key set, or a code              (on the worker)
 *   finish(ticket, reply)    -> SIGNED_IN, NEW, PROVE, REFER or a refusal
 *   create(cookie)           -> SIGNED_IN after the person's own button on the page for a new account
 *   proved(cookie, account)  -> joins the identity that waited for the e-mail link
 *
 * An identity is Anthropic's sub, for this one app.  An address is used only when Anthropic calls it verified; otherwise
 * the e-mail link proves it first.  If an unverified address could make an account, somebody could make one in another
 * person's name and wait for that person.
 *
 * Config keys (secrets/claude-client.secret holds the client secret, one line, mode 600):
 *   claudesignin=ON     claudeclient=clid_...     privacyurl=https://...     termsurl=https://...     outsideca=FILE
 * In the Console the app's ID token signing algorithm must be RS256.
 */

::class CmClaudeSettings public
::constant module_version "0.1-dev39"
::constant module_lastChanged "2026-12-24"
::constant SECRET_FILE "claude-client.secret"
::attribute problem get
::attribute client get
::attribute secretFile get
::attribute privacy get
::attribute terms get
::attribute on get

::method init
  expose problem client secretFile privacy terms on
  use strict arg cfg
  way = self~text(cfg~CLAUDESIGNIN)~upper
  on = way == "ON"
  client = self~text(cfg~CLAUDECLIENT)
  privacy = self~text(cfg~PRIVACYURL)
  terms = self~text(cfg~TERMSURL)
  secretFile = self~text(cfg~SECRETS) || .File~separator || self~SECRET_FILE
  problem = ""
  if \on then do
    if way \== "" & way \== "OFF" then problem = "CLAUDE_CONFIG claudesignin is ON or OFF"
    return
  end
  ca = self~text(cfg~OUTSIDECA)
  select
    when client == "" then problem = "CLAUDE_CONFIG the config names no claudeclient"
    when client~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.") > 0 then problem = "CLAUDE_CONFIG claudeclient is not a client id"
    when \self~webAddress(privacy) then problem = "CLAUDE_CONFIG privacyurl must be the https address of the privacy policy"
    when \self~webAddress(terms) then problem = "CLAUDE_CONFIG termsurl must be the https address of the terms"
    when ca == "" then problem = "CLAUDE_CONFIG the config names no outsideca"
    when \.File~new(ca)~exists then problem = "CLAUDE_CA_MISSING the outsideca file is not there"
    when \.File~new(secretFile)~exists then problem = "CLAUDE_SECRET the secrets folder holds no" self~SECRET_FILE
    when .CmFs~modeOf(secretFile)~right(2) \== "00" then problem = "CLAUDE_SECRET" self~SECRET_FILE "is readable by group or others"
    when self~secret == "" then problem = "CLAUDE_SECRET" self~SECRET_FILE "is empty"
    otherwise nop
  end

::method secret
  /* read when it is needed, and kept nowhere */
  expose secretFile
  s = .stream~new(secretFile)
  if s~open("read") \== "READY:" then return ""
  t = ""
  if s~lines > 0 then t = s~linein~strip
  s~close
  return t

::method text private
  use strict arg v
  if v == .nil then return ""
  return v~string~strip

::method webAddress private
  use strict arg u
  if u~left(8) \== "https://" | u~length < 12 then return .false
  return u~verify(" ""'<>\" || xrange("00"x, "1f"x) || xrange("7f"x, "ff"x), "M") = 0

/* ---------------------------------------------------------------------- */
::class CmClaudeSignin public
::constant module_version "0.1-dev39"
::constant module_lastChanged "2026-12-24"
::constant ISSUER "https://identity.anthropic.com/users"
::constant AUTHORIZE "https://auth.claude.com/oauth/authorize"
::constant PATH "/signin/claude"
::constant COOKIE "cm_claude"
::constant SECONDS 900             /* how long an attempt may take */
::constant MOST 2000               /* attempts kept */
::constant SKEW 60                 /* seconds that two clocks may differ */
::attribute settings get
::attribute net                    /* CmClaudeCalls */

::method init
  expose service settings clock tries order waiting waitOrder
  use strict arg service, settings, clock
  self~net = .nil
  tries = .directory~new
  order = .queue~new
  waiting = .directory~new
  waitOrder = .queue~new

/* ---- the way out ------------------------------------------------------ */
::method begin
  /* STATUS, LOCATION and COOKIE for a browser that wants to sign in with Claude */
  expose settings tries order
  use strict arg cookie
  self~sweep
  if \self~sound(cookie) then cookie = .ShSignin~token
  t = .directory~new
  t~BROWSER = .ShSignin~hash(cookie)
  t~NONCE = .ShSignin~token
  t~VERIFIER = .ShSignin~token
  t~MADE = self~nowSeconds
  state = .ShSignin~token
  key = .ShSignin~hash(state)
  tries[key] = t
  order~queue(key)
  do while order~items > self~MOST
    x = tries~remove(order~pull)
  end
  q = "response_type=code&client_id=" || enc(settings~client) || "&redirect_uri=" || enc(self~redirectUri)
  q = q || "&scope=" || enc("openid email") || "&state=" || state || "&nonce=" || t~NONCE
  q = q || "&code_challenge=" || .Pkce~challenge(t~VERIFIER) || "&code_challenge_method=S256"
  out = .directory~new
  out~LOCATION = self~AUTHORIZE || "?" || q
  out~COOKIE = self~COOKIE || "=" || cookie || "; Path=/signin; HttpOnly; Secure; SameSite=Lax; Max-Age=" || self~SECONDS
  self~note("begin", "SENT_TO_CLAUDE")
  return out

::method redirectUri
  expose service
  return service~siteOrigin || self~PATH || "/callback"

/* ---- the way back ----------------------------------------------------- */
::method take
  /* CL04: state, then iss, then error.  A ticket for the one token request, or a refusal; the attempt is used up. */
  expose tries settings
  use strict arg cookie, params
  self~sweep
  state = pick(params, "state")
  if state == "" | \self~sound(cookie) then return self~refuse("STATE")
  key = .ShSignin~hash(state)
  t = tries[key]
  if t == .nil then return self~refuse("STATE")
  if t~BROWSER \== .ShSignin~hash(cookie) then return self~refuse("STATE")
  x = tries~remove(key)
  if pick(params, "iss") \== self~ISSUER then return self~refuse("ISSUER")
  if pick(params, "error") \== "" then return self~refuse("NOT_COMPLETED")
  code = pick(params, "code")
  if code == "" then return self~refuse("NO_CODE")
  out = .directory~new
  out~KIND = "TICKET"
  out~CODE = code
  out~VERIFIER = t~VERIFIER
  out~NONCE = t~NONCE
  out~BROWSER = t~BROWSER
  out~REDIRECT = self~redirectUri
  out~CLIENT = settings~client
  return out

::method finish
  expose service
  use strict arg ticket, reply
  if reply~CODE \== "" then return self~refuse(reply~CODE)
  c = self~identity(reply~TOKEN, reply~KEYS, ticket~NONCE)
  if \c~isA(.directory) then return self~refuse(c)
  signin = service~signin
  who = signin~identityAccount(self~ISSUER, c~SUB)
  if who \== "" then return self~enter(who, "KNOWN")      /* CL08 */
  mail = .ShSignin~normal(c~EMAIL)
  if \.ShSignin~valid(mail) then return self~refuse("NO_ADDRESS")
  refer = service~referral(mail)
  if refer \== .nil then do      /* CL15 */
    out = self~refuse("REFER")
    out~TEXT = refer~detail
    return out
  end
  acc = signin~accountByEmail(mail)
  if \c~VERIFIED then return self~prove(ticket, c, mail, "ADDRESS_NOT_VERIFIED")
  if acc \== .nil then do
    if signin~hasIdentity(self~ISSUER, acc~ACCOUNT) then return self~prove(ticket, c, mail, "OTHER_IDENTITY")
    signin~joinIdentity(self~ISSUER, c~SUB, acc~ACCOUNT)      /* CL10 */
    return self~enter(acc~ACCOUNT, "JOINED")
  end
  self~wait(ticket~BROWSER, "NEW", c~SUB, mail)      /* CL09 */
  out = self~answer("NEW")
  out~EMAIL = mail
  self~note("finish", "NEW_PERSON")
  return out

::method create
  /* CL09: the button on the page for a new account */
  expose service waiting
  use strict arg cookie
  self~sweep
  w = self~waitingFor(cookie, "NEW")
  if w == .nil then return self~refuse("STATE")
  x = waiting~remove(.ShSignin~hash(cookie))
  signin = service~signin
  /* a minute has gone by: look again */
  if signin~identityAccount(self~ISSUER, w~SUB) \== "" | signin~accountByEmail(w~EMAIL) \== .nil then return self~refuse("CHANGED")
  id = signin~createAccount(w~EMAIL)
  signin~joinIdentity(self~ISSUER, w~SUB, id)
  return self~enter(id, "CREATED")

::method proved
  /* CL11: an e-mail link was confirmed in this browser.  .true when a waiting identity was joined to that account */
  expose service waiting
  use strict arg cookie, account
  self~sweep
  w = self~waitingFor(cookie, "PROVE")
  if w == .nil then return .false
  acc = service~signin~accountById(account)
  if acc == .nil then return .false
  if acc~EMAIL \== w~EMAIL then return .false
  x = waiting~remove(.ShSignin~hash(cookie))
  if service~signin~identityAccount(self~ISSUER, w~SUB) \== "" then return .false
  service~signin~joinIdentity(self~ISSUER, w~SUB, account)
  self~note("proved", "JOINED")
  return .true

::method kept
  /* attempts and waiting identities (CL19) */
  expose tries waiting
  return tries~items waiting~items

/* ---- the ID token (CL06) ---------------------------------------------- */
::method identity private
  /* SUB, EMAIL and VERIFIED, or a code */
  expose settings
  use strict arg token, keys, nonce
  numeric digits 20
  signal on syntax name unsound
  v = .Rs256JwtAuthority~new(.StaticJwksSource~new(keys))~verify(token)
  if \v~ok then return "TOKEN_" || v~code
  c = v~claims
  if pick(c, "iss") \== self~ISSUER then return "TOKEN_ISSUER"
  if pick(c, "aud") \== settings~client then return "TOKEN_AUDIENCE"
  now = self~nowSeconds
  if \datatype(pick(c, "exp"), "W") | \datatype(pick(c, "iat"), "W") then return "TOKEN_TIME"
  if c["exp"] <= now - self~SKEW then return "TOKEN_EXPIRED"
  if c["iat"] > now + self~SKEW then return "TOKEN_TIME"
  if c~hasIndex("nbf") then do
    if \datatype(pick(c, "nbf"), "W") then return "TOKEN_TIME"
    if c["nbf"] > now + self~SKEW then return "TOKEN_TIME"
  end
  if pick(c, "nonce") \== nonce then return "TOKEN_NONCE"
  sub = pick(c, "sub")
  if sub == "" | sub~length > 255 | sub~verify(xrange("21"x, "7e"x)) > 0 then return "TOKEN_SUBJECT"
  out = .directory~new
  out~SUB = sub
  out~EMAIL = pick(c, "email")
  out~VERIFIED = .false
  /* JSON's own true and nothing else: the text "true" does not count */
  if c["email_verified"]~isA(.JSONBoolean) then out~VERIFIED = c["email_verified"] == .true
  return out
unsound:
  signal off syntax
  return "TOKEN_UNSOUND"

/* ---- small parts ------------------------------------------------------ */
::method prove private
  /* CL11: the address first, by our own link */
  expose service
  use strict arg ticket, c, mail, why
  self~wait(ticket~BROWSER, "PROVE", c~SUB, mail)
  x = service~signin~request(mail)
  sent = service~signin~lastCode
  self~note("finish", why sent)
  out = self~answer("PROVE")
  out~SENT = sent == "SENT"
  out~TEXT = x
  return out

::method enter private
  expose service
  use strict arg account, how
  s = service~signin~openSession(account)
  self~note("finish", "SIGNED_IN" how)
  out = self~answer("SIGNED_IN")
  out~SESSION = s~SESSION
  out~COOKIE = s~COOKIE
  return out

::method wait private
  expose waiting waitOrder
  use strict arg browser, kind, sub, mail
  w = .directory~new
  w~KIND = kind
  w~SUB = sub
  w~EMAIL = mail
  w~MADE = self~nowSeconds
  waiting[browser] = w
  waitOrder~queue(.array~of(browser, w))
  do while waitOrder~items > self~MOST
    self~letGo(waitOrder~pull)
  end

::method letGo private
  expose waiting
  use strict arg pair
  if waiting[pair[1]] == pair[2] then x = waiting~remove(pair[1])

::method waitingFor private
  expose waiting
  use strict arg cookie, kind
  if \self~sound(cookie) then return .nil
  w = waiting[.ShSignin~hash(cookie)]
  if w == .nil then return .nil
  if w~KIND \== kind then return .nil
  return w

::method sweep private
  /* what is older than SECONDS goes; both queues are in the order of time */
  expose tries order waiting waitOrder
  numeric digits 20
  limit = self~nowSeconds - self~SECONDS
  do while order~items > 0
    t = tries[order~peek]
    if t \== .nil then if t~MADE >= limit then leave
    x = tries~remove(order~pull)
  end
  do while waitOrder~items > 0
    if waitOrder~peek[2]~MADE >= limit then leave
    self~letGo(waitOrder~pull)
  end

::method nowSeconds private
  expose clock
  numeric digits 20
  return (clock~now~fullDate - .DateTime~new(1970, 1, 1)~fullDate) % 1000000

::method sound private
  use strict arg cookie
  if cookie~length \= 43 then return .false
  return cookie~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_") = 0

::method answer private
  use strict arg kind
  out = .directory~new
  out~KIND = kind
  out~CODE = ""
  out~TEXT = ""
  return out

::method refuse private
  use strict arg code
  self~note("refused", code)
  out = self~answer("REFUSED")
  out~CODE = code
  return out

::method note private
  /* CL17: an event and a code, never an address, a sub, a code or a token */
  expose service
  use strict arg event, code
  service~logLine("claude signin" event code)
  if code == "TOKEN_ALGORITHM_REJECTED" then service~logLine("claude signin: set the ID token signing algorithm of the app to RS256 in the Claude Console")

::routine enc
  use strict arg text
  return .AuthUriCodec~encodeComponent(text)

::routine pick
  /* a text or number of a directory, "" when it is not there or is something else */
  use strict arg d, name
  v = d[name]
  if v == .nil then return ""
  if v~isA(.String) then return v~string
  return ""

::requires "CornermanSignin.cls"
::requires "CornermanFs.cls"
::requires "JwtOidc.cls"
::requires "AuthCodec.cls"
::requires "json.cls"
