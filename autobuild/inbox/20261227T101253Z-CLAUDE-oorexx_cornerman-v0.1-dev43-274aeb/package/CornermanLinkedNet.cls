/* CornermanLinkedNet.cls -- dev41: the calls that linked billing makes to Anthropic, except the questions themselves.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-25.
 * Sealed expectations: tests/linked/expected.txt LB04, LB08, LB09, LB16, LB19.
 *
 *  A listener worker calls, between room and leave:
 *    profile(ticket)    a user profile in our organization, for one customer
 *    revoke(profile)    ends every link of that profile
 *    push(ticket)       the pushed authorization request
 *    exchange(ticket)   the code for the customer's tokens
 *  The owner's activity calls startRenewal and collectRenewal; the renewal runs on an activity of its own.
 *
 * Two things that only the real other side can confirm: that the token service takes client_secret in the body, and that
 * /v1/user_profiles takes an ordinary API key.  Each is in one place: identify and profile.
 *
 * The HTTPS client is packages/oorexx_api_client_v0.4.1 (ChatGPT), used and not changed.  Loaded only for claudebilling=ON.
 */

::class CmLinkedCalls public
::constant module_version "0.1-dev41"
::constant module_lastChanged "2026-12-25"
::constant TIMEOUT 10
::constant MOST_BYTES 262144
::constant AGAIN_WITHIN 4          /* seconds in which a lost renewal may be asked for once more */
::constant ANTHROPIC_VERSION "2026-10-21"
::constant SCOPE "billing:attribution offline_access"
::attribute problem get
::attribute places                 /* workers that may wait at once */
::attribute authBase unguarded     /* tests send these to a server of their own */
::attribute apiBase unguarded

::method init
  expose settings egress problem inside done
  use strict arg cfg, settings
  copy = cfg~copy
  copy~OUTSIDETIMEOUT = self~TIMEOUT
  egress = .CmEgressSettings~new(copy)
  problem = egress~problem
  self~places = 4
  self~authBase = "https://auth.claude.com"
  self~apiBase = "https://api.anthropic.com"
  inside = 0
  done = .queue~new

::method room
  expose inside
  if inside >= self~places then return .false
  inside = inside + 1
  return .true

::method leave
  expose inside
  inside = inside - 1

/* ---- linking ------------------------------------------------------------ */
::method profile unguarded
  /* CODE "" with PROFILE, or a CODE.  No name and no address of the customer goes along */
  expose settings
  use strict arg ticket
  b = .directory~new
  b["external_user_details"] = .directory~new
  b["external_user_details"]["reference_id"] = ticket~REFERENCE
  h = .directory~new
  h["x-api-key"] = settings~operatorKey
  h["anthropic-version"] = self~ANTHROPIC_VERSION
  a = self~call(self~apiBase || "/v1/user_profiles", b, h)
  out = self~result(a, "PROFILE", 200 201)
  if out~CODE \== "" then return out
  id = self~word(a~DOC, "id")
  if id~left(6) \== "uprof_" | id~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-") > 0 then out~CODE = "PROFILE_UNREADABLE"
  out~PROFILE = id
  return out

::method revoke unguarded
  use strict arg profile
  b = self~identify
  b["user_profile_id"] = profile
  return self~result(self~call(self~authBase || "/v1/oauth/revoke", b), "REVOKE", 200)

::method push unguarded
  /* CODE "" with REQUEST_URI */
  use strict arg ticket
  b = self~identify
  b["response_type"] = "code"
  b["redirect_uri"] = ticket~REDIRECT
  b["scope"] = self~SCOPE
  b["connection_type"] = "organization_shared"
  b["connection_auth_target"] = "platform"
  b["user_profile_id"] = ticket~PROFILE
  b["state"] = ticket~STATE
  b["code_challenge"] = ticket~CHALLENGE
  b["code_challenge_method"] = "S256"
  a = self~call(self~authBase || "/v1/oauth/par", b)
  out = self~result(a, "REQUEST", 200 201)
  if out~CODE \== "" then return out
  out~REQUEST_URI = self~word(a~DOC, "request_uri")
  if out~REQUEST_URI == "" then out~CODE = "REQUEST_UNREADABLE"
  return out

::method exchange unguarded
  use strict arg ticket
  b = self~identify
  b["grant_type"] = "authorization_code"
  b["code"] = ticket~CODE
  b["code_verifier"] = ticket~VERIFIER
  b["redirect_uri"] = ticket~REDIRECT
  a = self~call(self~authBase || "/v1/oauth/token", b)
  out = self~result(a, "EXCHANGE", 200)
  if out~CODE \== "" then return out
  if \self~tokens(a~DOC, out) then do
    out~CODE = "EXCHANGE_UNREADABLE"
    return out
  end
  out~CONNECTION = self~word(a~DOC, "connection_id")
  if out~CONNECTION == "" then out~CODE = "EXCHANGE_UNREADABLE"
  return out

/* ---- renewing (LB14-LB16) ------------------------------------------------- */
::method startRenewal
  use strict arg ticket
  self~start("renewal", ticket)

::method collectRenewal
  expose done
  if done~items = 0 then return .nil
  return done~pull

::method hand private
  expose done
  use strict arg r
  done~queue(r)

::method renewal unguarded         /* started on an activity of its own */
  use strict arg ticket
  numeric digits 20
  r = .directory~new
  r~NAME = ticket~NAME
  r~TENANT = ticket~TENANT
  r~PROVIDER = ticket~PROVIDER
  r~CONNECTION = ticket~CONNECTION
  r~KIND = "ENDED"
  r~CODE = "RENEWAL_LOST"
  signal on any name lost
  b = self~identify
  b["grant_type"] = "refresh_token"
  b["refresh_token"] = ticket~REFRESH
  t0 = .DateTime~new~fullDate
  self~judge(self~call(self~authBase || "/v1/oauth/token", b), r)
  if r~KIND == "UNCLEAR" then do
    r~KIND = "ENDED"
    if (.DateTime~new~fullDate - t0) / 1000000 < self~AGAIN_WITHIN then do
      self~judge(self~call(self~authBase || "/v1/oauth/token", b), r)
      /* the first may have worked: only new tokens count now */
      if r~KIND \== "NEW" then do
        r~KIND = "ENDED"
        r~CODE = "RENEWAL_LOST"
      end
    end
  end
lost:
  signal off any
  ticket~REFRESH = ""
  self~hand(r)

::method judge private unguarded
  /* KIND NEW, KEPT (nothing was used up), ENDED or UNCLEAR */
  use strict arg a, r
  r~CODE = ""
  select
    when a~KIND == "NOT_SENT" then do
      r~KIND = "KEPT"
      r~CODE = "NOT_REACHED"
    end
    when a~KIND == "UNCERTAIN" then do
      r~KIND = "UNCLEAR"
      r~CODE = "RENEWAL_LOST"
    end
    when a~STATUS = 200 then do
      r~KIND = "NEW"
      if \self~tokens(a~DOC, r) then do
        r~KIND = "ENDED"
        r~CODE = "RENEWAL_UNREADABLE"
      end
    end
    when a~STATUS >= 400 & a~STATUS < 500 then do
      r~KIND = "KEPT"
      r~CODE = "RENEWAL_" || a~STATUS self~reason(a~DOC)
      if self~word(a~DOC, "error") == "invalid_grant" then r~KIND = "ENDED"
    end
    when a~STATUS = 503 & self~word(a~DOC, "type") == "error" then do
      r~KIND = "KEPT"
      r~CODE = "RENEWAL_503"
    end
    otherwise do
      r~KIND = "UNCLEAR"
      r~CODE = "RENEWAL_LOST"
    end
  end

/* ---- small parts ------------------------------------------------------- */
::method identify private unguarded
  /* who we are, in every body to auth.claude.com */
  expose settings
  b = .directory~new
  b["client_id"] = settings~client
  b["client_secret"] = settings~secret
  return b

::method tokens private unguarded
  /* the pair and its times, checked: they go into a header line later */
  use strict arg doc, out
  out~ACCESS = self~word(doc, "access_token")
  out~REFRESH = self~word(doc, "refresh_token")
  do t over .array~of(out~ACCESS, out~REFRESH)
    if t == "" | t~length > 16384 | t~verify(xrange("21"x, "7e"x)) > 0 then return .false
  end
  out~SECONDS = self~word(doc, "expires_in")
  out~REFRESH_SECONDS = self~word(doc, "refresh_token_expires_in")
  do n over .array~of(out~SECONDS, out~REFRESH_SECONDS)
    if \datatype(n, "W") then return .false
    if n < 1 then return .false
  end
  out~SECONDS = min(out~SECONDS, 3600)
  return .true

::method result private unguarded
  use strict arg a, what, good
  out = .directory~new
  out~CODE = ""
  select
    when a~KIND == "NOT_SENT" then out~CODE = "NOT_REACHED"
    when a~KIND == "UNCERTAIN" then out~CODE = what || "_LOST"
    when wordpos(a~STATUS, good) = 0 then out~CODE = what || "_" || a~STATUS self~reason(a~DOC)
    when a~DOC == .nil then out~CODE = what || "_UNREADABLE"
    otherwise nop
  end
  return out

::method reason private unguarded
  /* their word for it when it is one, for the log; never their text */
  use strict arg doc
  why = self~word(doc, "error")
  if why == "" & doc \== .nil then if doc["error"]~isA(.directory) then why = self~word(doc["error"], "type")
  if why == "" | why~length > 40 | why~verify("abcdefghijklmnopqrstuvwxyz_") > 0 then return "other"
  return why

::method word private unguarded
  use strict arg doc, name
  if doc == .nil then return ""
  v = doc[name]
  if v == .nil then return ""
  if v~isA(.String) then return v~string
  return ""

::method call private unguarded
  /* one POST: KIND ANSWERED with STATUS and DOC, NOT_SENT or UNCERTAIN */
  expose egress
  use strict arg url, body, more = (.directory~new)
  out = .directory~new
  out~KIND = "NOT_SENT"
  out~STATUS = 0
  out~DOC = .nil
  transport = .nil
  connector = .CmEgressConnector~new(self~TIMEOUT)
  signal on any name broke
  config = egress~clientConfig
  config~maxBodyBytes = self~MOST_BYTES
  transport = .ApiHttpsTransport~new(config, connector)
  h = more~copy
  h["Accept"] = "application/json"
  h["Content-Type"] = "application/json"
  r = transport~execute(.ApiRequest~new("linked-billing", "POST", url, h, .CmJson~canon(body)))
  select
    when r~errorCode == "" then do
      out~KIND = "ANSWERED"
      out~STATUS = r~status
      out~DOC = parsed(r~body)
    end
    when wordpos(r~errorCode, .CmEgress~BEFORE) > 0 then nop
    when connector~connected then out~KIND = "UNCERTAIN"
    otherwise nop
  end
  signal gone
broke:
  if connector~connected then out~KIND = "UNCERTAIN"
gone:
  signal off any
  signal on any name shut
  if transport \== .nil then transport~close
shut:
  return out

::routine parsed
  use strict arg text
  signal on syntax name not
  d = .JSON~fromJSON(text)
  if d~isA(.directory) then return d
not:
  return .nil

::requires "CornermanLinked.cls"
::requires "CornermanEgress.cls"
::requires "CornermanPlugins.cls"
