/* CaptchaHttp.cls -- routes for the estate HTTPS server (oorexx_https_server).
 *
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 14 Dec 2026.
 *
 *   GET  /captcha                      human page (button sequence)
 *   GET  /captcha/llm                  plain-text instructions for agents
 *   GET  /captcha/widget.js                    embeddable widget for any page
 *   POST /captcha/siteverify                   body: site=K&secret=S&token=T (site backend)
 *   GET  /captcha/human/flash.gif?challenge=ID served once
 *   GET  /captcha/human/challenge?account=A
 *   GET  /captcha/policies                                 levels, settings, bounds
 *   POST /captcha/sitepolicy   body: site=KEY&secret=S&policy=SPEC   a site sets its own
 *   POST /captcha/human/road/start?challenge=ID           after the first frames load
 *   POST /captcha/human/road/move?challenge=ID&d=U&seq=N  one per press, stamped
 *   POST /captcha/human/road/where?challenge=ID           the walker now (carried)
 *   GET  /captcha/human/road/frames.gif?challenge=ID&from=K  traffic chunk, clock-gated
 *   GET  /captcha/human/frames.gif?challenge=ID&from=K       the same, for any live game
 *   POST /captcha/human/guitar/start|hold?s=&f=&seq=|lift?seq=|finish?challenge=ID
 *   POST /captcha/human/cave/start|look?x=&y=&seq=|finish?challenge=ID   look answers the lit patch (GIF, X-Window: left,top)
 *   POST /captcha/human/answer?challenge=ID      body: id,id,id,...
 *   GET  /captcha/llm/request?account=A&model=M[&family=F]
 *   POST /captcha/llm/submit?task=ID             body: ooRexx source
 *   GET  /captcha/verify?token=T
 *   GET  /captcha/status
 *   POST /captcha/orders?account=A&kind=K&routines=R[,R]&public=yes&token=T   body: sections
 *   GET  /captcha/orders/open
 *   GET  /captcha/orders/result?order=ID&account=A
 *   POST /captcha/orders/answer?order=ID&model=M                      analysis only
 */

::requires "CaptchaService.cls"
::requires "https_server.cls"

::class CaptchaHttpApplication public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"

::method init
  expose service page widget
  use strict arg service, pageFile, widgetFile = ""
  page = self~readText(pageFile)
  widget = ""
  if widgetFile \= "" then widget = self~readText(widgetFile)

::method readText
  use strict arg file
  s = .stream~new(file)
  s~open("read")
  text = s~charin(1, s~chars)
  s~close
  return text

/* Echo the Origin when the account may be used from it (CORS for the widget). */
::method cors unguarded
  expose service
  use strict arg request, response, account
  origin = request~header("origin")
  if origin = "" then return response
  if service~originAllowed(account, origin) then do
    response~header("Access-Control-Allow-Origin", origin)
    response~header("Vary", "Origin")
  end
  return response

::method mount
  use strict arg server
  server~route("GET", "/captcha", self, "page")
  server~route("GET", "/captcha/llm", self, "llmHelp")
  server~route("GET", "/captcha/human/challenge", self, "humanChallenge")
  server~route("GET", "/captcha/human/flash.gif", self, "humanImage")
  server~route("POST", "/captcha/human/road/start", self, "roadStart")
  server~route("POST", "/captcha/human/road/move", self, "roadMove")
  server~route("POST", "/captcha/human/road/where", self, "roadWhere")
  server~route("GET", "/captcha/human/road/frames.gif", self, "roadFrames")
  server~route("GET", "/captcha/human/frames.gif", self, "roadFrames")
  server~route("POST", "/captcha/human/guitar/start", self, "roadStart")
  server~route("POST", "/captcha/human/guitar/hold", self, "guitarHold")
  server~route("POST", "/captcha/human/guitar/lift", self, "guitarLift")
  server~route("POST", "/captcha/human/guitar/finish", self, "guitarFinish")
  server~route("POST", "/captcha/human/cave/start", self, "roadStart")
  server~route("POST", "/captcha/human/cave/look", self, "caveLook")
  server~route("POST", "/captcha/human/cave/finish", self, "caveFinish")
  server~route("GET", "/captcha/widget.js", self, "widgetScript")
  server~route("POST", "/captcha/siteverify", self, "siteVerify")
  server~route("POST", "/captcha/sitepolicy", self, "sitePolicy")
  server~route("GET", "/captcha/policies", self, "policies")
  server~route("GET", "/captcha/material/crop.gif", self, "materialCrop")
  server~route("POST", "/captcha/material", self, "materialPost")
  server~route("POST", "/captcha/human/answer", self, "humanAnswer")
  server~route("GET", "/captcha/llm/request", self, "llmRequest")
  server~route("GET", "/captcha/llm/work", self, "llmWork")
  server~route("POST", "/captcha/llm/submit", self, "llmSubmit")
  server~route("GET", "/captcha/verify", self, "verify")
  server~route("GET", "/captcha/status", self, "status")
  server~route("POST", "/captcha/orders", self, "orderPost")
  server~route("GET", "/captcha/orders/open", self, "ordersOpen")
  server~route("GET", "/captcha/orders/result", self, "orderResult")
  server~route("POST", "/captcha/orders/answer", self, "orderAnswer")
  return server

::method arg class
  use strict arg q, name
  value = q[name]
  if value == .nil then return ""
  return value

/* The caller's address without the port: "a.b.c.d", or the bracketed
 * IPv6 host. Not taken from X-Forwarded-For: the server answers directly. */
::method caller class
  use strict arg request
  peer = request~peerAddress
  if peer~left(1) = "[" then return peer~left(max(1, peer~pos("]")))
  if peer~countStr(":") = 1 then return peer~left(peer~pos(":") - 1)
  return peer

::method query class
  use strict arg text
  out = .directory~new
  do pair over text~makeArray("&")
    parse var pair name "=" value
    if name \= "" then out[.CaptchaHttpApplication~unescape(name)] = .CaptchaHttpApplication~unescape(value)
  end
  return out

::method unescape class
  use strict arg text
  text = text~translate(" ", "+")
  out = ""
  i = 1
  do while i <= text~length
    c = text~substr(i, 1)
    hex = text~substr(i + 1, 2)
    if c == "%" then if hex~length = 2 then if hex~datatype("X") then do
      out ||= hex~x2c
      i += 3
      iterate
    end
    out ||= c
    i += 1
  end
  return out

::method json unguarded
  use strict arg directory
  r = .HttpResponse~json(.CaptchaJson~encode(directory))
  r~header("Cache-Control", "no-store")
  return r

::method page unguarded
  expose page
  use strict arg request
  r = .HttpResponse~text(page, 200, "text/html; charset=utf-8")
  r~header("Cache-Control", "no-store")
  r~header("Link", "</captcha/llm>; rel=""llm-lane""")
  return r

::method llmHelp unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  work = service~openWork(.CaptchaHttpApplication~arg(q, "account"))
  nl = "0a"x
  t = "Rasen Falcon CAPTCHA -- LLM lane" || nl || nl
  t ||= "Agents are welcome. Admission is paid in real work that someone needs done, not puzzles." || nl
  t ||= "Open now: " || work["orders"] "work order(s), " || work["strokeCrops"] "stroke crop(s). Live count: GET /captcha/llm/work?account=A" || nl || nl
  t ||= "1. GET /captcha/llm/request?account=<site key or account>&model=<your model name>[&family=order|strokes]" || nl
  t ||= "   On a site that embeds this captcha, the account is that site's key (data-site on its widget)." || nl
  t ||= "   With no family you are given whatever real work is open; with none open the lane says so." || nl
  t ||= "2. order: a user's agent posted code to restructure, optimise or bounds-check. Their original runs in a" || nl
  t ||= "   jail as the oracle; POST your ooRexx source as the raw body to /captcha/llm/submit?task=<task>." || nl
  t ||= "   strokes: trace text crops for OCR training (TEXT, GLYPH boxes, STROKE polylines); geometry is" || nl
  t ||= "   checked against the ink and text by agreement between independent agents." || nl
  t ||= "3. On success you receive a token (lane=llm). Your work is kept and credited to the model you declared." || nl
  t ||= "Check a token: GET /captcha/verify?token=<token>" || nl || nl
  t ||= "Posting work: an account that has passed the captcha can post a job; posting spends the pass." || nl
  t ||= "  POST /captcha/orders?account=A&kind=restructure|optimise|bounds|analysis&routines=NAME&public=yes&token=T" || nl
  t ||= "  body sections: === INSTRUCTIONS ===, === SOURCE ===, === INPUTS === (hex per line)," || nl
  t ||= "  === ERROR_INPUTS === (bounds), === DATA === (analysis). Analysis orders are answered for review and never admit." || nl
  t ||= "  POST /captcha/material?account=A&public=yes&boxes=x,y,w,h;...&token=T  (binary PGM of public printed text)" || nl
  return .HttpResponse~text(t)

::method humanChallenge unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  account = q["account"]
  if account == .nil then account = ""
  return self~cors(request, self~json(service~humanChallenge(account, request~header("origin"), .CaptchaHttpApplication~caller(request), .CaptchaHttpApplication~arg(q, "game"))), account)

::method humanAnswer unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  id = q["challenge"]
  if id == .nil then id = ""
  account = service~challengeAccount(id)
  return self~cors(request, self~json(service~humanAnswer(id, request~body)), account)

::method llmRequest unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  account = q["account"]
  if account == .nil then account = ""
  model = q["model"]
  if model == .nil then model = ""
  family = q["family"]
  if family == .nil then family = ""
  return self~json(service~llmRequest(account, model, family))

::method llmSubmit unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  id = q["task"]
  if id == .nil then id = ""
  return self~json(service~llmSubmit(id, request~body))

::method verify unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  token = q["token"]
  if token == .nil then token = ""
  return self~json(service~verifyToken(token))

::method status unguarded
  expose service
  use strict arg request
  out = service~counters
  out["module_version"] = .CaptchaService~module_version
  out["jail"] = service~judge~sandbox~name
  out["document"] = service~documents~status
  out["admissions"] = service~admissions
  if service~judge~sandbox~hasMethod("REASON") then out["jailProblem"] = service~judge~sandbox~reason
  return self~json(out)

::method orderPost unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  a = .CaptchaHttpApplication
  return self~json(service~orderPost(a~arg(q, "account"), a~arg(q, "kind"), a~arg(q, "routines"), a~arg(q, "public"), request~body, a~arg(q, "token")))

::method ordersOpen unguarded
  expose service
  use strict arg request
  return self~json(service~ordersOpen)

::method orderResult unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  a = .CaptchaHttpApplication
  return self~json(service~orderResult(a~arg(q, "order"), a~arg(q, "account")))

::method orderAnswer unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  a = .CaptchaHttpApplication
  return self~json(service~orderAnswer(a~arg(q, "order"), a~arg(q, "model"), request~body))

::method humanImage unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  image = service~humanImage(.CaptchaHttpApplication~arg(q, "challenge"))
  if image == "" then return .HttpResponse~text("gone: the flash image is served once per challenge", 410)
  r = .HttpResponse~new(200, image, "image/gif")
  r~header("Cache-Control", "no-store")
  return r

::method widgetScript unguarded
  expose widget
  use strict arg request
  r = .HttpResponse~text(widget, 200, "application/javascript; charset=utf-8")
  r~header("Cache-Control", "max-age=300")
  r~header("Access-Control-Allow-Origin", "*")
  return r

/* Site backend to captcha server: secret in the body, never in the URL
 * (the access log records the request target). */
::method siteVerify unguarded
  expose service
  use strict arg request
  f = .CaptchaHttpApplication~query(request~body~strip)
  a = .CaptchaHttpApplication
  return self~json(service~siteVerify(a~arg(f, "site"), a~arg(f, "secret"), a~arg(f, "token")))

/* body: site=KEY&secret=SECRET&policy=SPEC (users decide how fiendish) */
::method sitePolicy unguarded
  expose service
  use strict arg request
  f = .CaptchaHttpApplication~query(request~body~strip)
  a = .CaptchaHttpApplication
  return self~json(service~sitePolicy(a~arg(f, "site"), a~arg(f, "secret"), a~arg(f, "policy")))

/* The levels and every setting, with floors and ceilings: public. */
::method policies unguarded
  use strict arg request
  out = .directory~new
  levels = .directory~new
  do lv over .CaptchaPolicy~levels~makeArray(" ")
    levels[lv] = .CaptchaPolicy~new(lv)~describe["settings"]
  end
  out["levels"] = levels
  bounds = .directory~new
  t = .CaptchaPolicy~table
  do key over t~allIndexes
    bounds[key] = t[key]~word(1) "to" t[key]~word(2)
  end
  out["bounds"] = bounds
  out["games"] = .CaptchaPolicy~games
  out["spec"] = "level[;key=value...], e.g. fiendish;cave.beam=18 or gentle;library=road cave"
  return self~json(out)

::method materialCrop unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  a = .CaptchaHttpApplication
  image = service~taskCrop(a~arg(q, "task"), a~arg(q, "n"))
  if image == "" then return .HttpResponse~text("no such crop for that task", 404)
  r = .HttpResponse~new(200, image, "image/gif")
  r~header("Cache-Control", "private, max-age=1800")
  return r

/* body: a binary PGM (P5); boxes=x,y,w,h;x,y,w,h in the query */
::method materialPost unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  a = .CaptchaHttpApplication
  return self~json(service~materialPost(a~arg(q, "account"), a~arg(q, "public"), a~arg(q, "boxes"), request~body, a~arg(q, "token")))

::method llmWork unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  return self~json(service~openWork(.CaptchaHttpApplication~arg(q, "account")))

::method roadStart unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  id = .CaptchaHttpApplication~arg(q, "challenge")
  account = service~challengeAccount(id)
  return self~cors(request, self~json(service~roadStart(id)), account)

::method roadWhere unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  id = .CaptchaHttpApplication~arg(q, "challenge")
  account = service~challengeAccount(id)
  return self~cors(request, self~json(service~roadWhere(id)), account)

::method roadFrames unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  id = .CaptchaHttpApplication~arg(q, "challenge")
  account = service~challengeAccount(id)
  f = service~roadFrames(id, .CaptchaHttpApplication~arg(q, "from"))
  if f~hasIndex("gif") then do
    r = .HttpResponse~new(200, f["gif"], "image/gif")
    r~header("Cache-Control", "no-store")
  end
  else r = .HttpResponse~text(f["error"], f["status"])
  return self~cors(request, r, account)

::method caveLook unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  a = .CaptchaHttpApplication
  id = a~arg(q, "challenge")
  account = service~challengeAccount(id)
  w = service~caveLook(id, a~arg(q, "x"), a~arg(q, "y"), "", a~arg(q, "seq"))
  if w~hasIndex("gif") then do
    r = .HttpResponse~new(200, w["gif"], "image/gif")
    r~header("Cache-Control", "no-store")
    r~header("X-Window", w["left"] || "," || w["top"])
    r~header("Access-Control-Expose-Headers", "X-Window")
  end
  else r = .HttpResponse~text(w["error"], w["status"])
  return self~cors(request, r, account)

::method caveFinish unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  id = .CaptchaHttpApplication~arg(q, "challenge")
  account = service~challengeAccount(id)
  return self~cors(request, self~json(service~caveFinish(id)), account)

::method guitarHold unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  a = .CaptchaHttpApplication
  id = a~arg(q, "challenge")
  return self~cors(request, self~json(service~guitarEvent(id, "hold", a~arg(q, "s"), a~arg(q, "f"), "", a~arg(q, "seq"))), service~challengeAccount(id))

::method guitarLift unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  a = .CaptchaHttpApplication
  id = a~arg(q, "challenge")
  return self~cors(request, self~json(service~guitarEvent(id, "lift", "", "", "", a~arg(q, "seq"))), service~challengeAccount(id))

::method guitarFinish unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  id = .CaptchaHttpApplication~arg(q, "challenge")
  account = service~challengeAccount(id)
  return self~cors(request, self~json(service~guitarFinish(id)), account)

::method roadMove unguarded
  expose service
  use strict arg request
  q = .CaptchaHttpApplication~query(request~query)
  a = .CaptchaHttpApplication
  id = a~arg(q, "challenge")
  account = service~challengeAccount(id)
  return self~cors(request, self~json(service~roadMove(id, a~arg(q, "d"), "", a~arg(q, "seq"))), account)
