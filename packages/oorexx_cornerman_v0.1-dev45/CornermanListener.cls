/* CornermanListener.cls -- dev25: Cornerman over HTTPS. The door between the
 * estate's HTTPS server and the service: the MCP endpoint, OAuth, sign-in by
 * link, consent, health, and the file transfer routes of dev7.
 *
 *  Architecture: Tom Dyer (21 Dec 2026: a solid, cross-platform MCP
 *                interface; oorexx_https_server v0.4.5 supplied 21:58)
 *  Code:         Claude (Opus 5.6), 2026-12-21
 *  Expectations: tests/listener/expected.txt HL01-HL14, LV01-LV06
 *                (REQ-00013745)
 *  Kit:          oorexx_https_server_v0.4.5 (unchanged), CmMcpAdapter
 *                (dev24), ShOAuth, ShSignin, CmTransferRoutes (dev7),
 *                AuthUriCodec, CmJson.
 *
 *  Rules:
 *   - all service work runs on the activity that opened the service. RexxSQL
 *     connections do not work from another activity (measured 21 Dec 2026:
 *     rc -25, and "no such table" from a different database), so a worker
 *     queues its job (CmServiceQueue) and waits; the owner runs the jobs one
 *     at a time (HL12).
 *   - an address already in dotted form is not looked up. ooRexx's
 *     SockGetHostByName is not safe on several activities at once, and
 *     socket.cls calls it for every peer address (CmPeerAddress below).
 *   - the server cannot stream (it always sends a Content-Length), so
 *     subscriptions/listen is one finished answer after a bounded hold.
 *     Nothing is locked during the hold, and the bearer is checked after it.
 *   - a log line holds method, path and status. The server's access log is
 *     off: it prints the request target, and a sign-in link, an OAuth code
 *     and a transfer ticket all travel in one.
 *   - text from outside is HTML-escaped in every page; pages run no script.
 */

::requires "CornermanFault.cls"
::requires "https_server.cls"
::requires "AuthCodec.cls"
::requires "CornermanMcp.cls"
::requires "CornermanRoutes.cls"
::requires "CornermanOAuth.cls"
::requires "CornermanFs.cls"
::requires "CornermanPrograms.cls"   /* dev34 */
::requires "CornermanAsk.cls"        /* dev36 */
::requires "CornermanLinked.cls"     /* dev41 */
::requires "CornermanWire.cls"       /* dev38: CmPeerAddress */
::requires "CornermanServer.cls"     /* dev37: quiet connections hold no worker */
::requires "socket.cls"

/* ------------------------------------------------------------------ */
::class CmServiceQueue public
/* Jobs from the server's workers to the activity that owns the service.   */
::constant module_version "0.1-dev25"
::constant module_lastChanged "2026-12-21"
::method init
  expose jobs closed bell
  jobs = .queue~new
  closed = .false
  bell = .EventSemaphore~new
::method add
  expose jobs closed bell
  use strict arg job
  if closed then return .false
  jobs~queue(job)
  bell~post
  return .true
::method take
  expose jobs bell
  if jobs~items = 0 then do
    bell~reset
    return .nil
  end
  return jobs~pull
::method close
  /* no more jobs; those waiting are answered as failed */
  expose jobs closed
  closed = .true
  do while jobs~items > 0
    jobs~pull~abandon
  end
::method submit unguarded
  /* a worker's side: queue, wait, and answer or raise what the job did */
  use strict arg target, message, args
  job = .CmServiceJob~new(target, message, args)
  if \self~add(job) then raise syntax 88.900 array("the service is stopping")
  return job~outcome
::method pump unguarded
  /* the owner's side: run what is queued, waiting up to the given seconds */
  expose bell
  use strict arg seconds
  job = self~take
  if job == .nil then do
    x = bell~wait(seconds)
    job = self~take
  end
  n = 0
  do while job \== .nil
    job~run
    n = n + 1
    job = self~take
  end
  return n

::class CmServiceJob
::constant module_version "0.1-dev44"
::constant module_lastChanged "2026-12-28"
::method init
  expose target message args done value problem
  use strict arg target, message, args
  done = .EventSemaphore~new
  value = .nil
  problem = ""
::method run unguarded
  expose target message args done value problem
  signal on syntax name failed
  value = target~sendWith(message, args)
  done~post
  return
failed:
  c = condition("O")
  problem = .CmFault~of(c)      /* dev44 (FL01): the message may hold a customer's text */
  done~post
::method abandon unguarded
  expose done problem
  problem = "the service is stopping"
  done~post
::method outcome unguarded
  expose done value problem
  done~wait
  if problem~isA(.CmFault) then raise syntax 88.900 array("the service ended with an error", problem)
  if problem \== "" then raise syntax 88.900 array(problem)
  return value

/* ------------------------------------------------------------------ */
::class CmHttpDoor public
::constant module_version "0.1-dev44"
::constant module_lastChanged "2026-12-28"
::constant MAX_TEXT_BODY 1048576     /* MCP, forms and JSON; files keep dev7's limit */
::constant TX_COOKIE "cm_tx"
::constant SID_COOKIE "cm_session"
::constant LINKS '<p><a href="/keys">Provider keys</a> &middot; <a href="/opinions">Second opinions</a> &middot; <a href="/usage">Usage</a> &middot; <a href="/programs">Programs</a> &middot; <a href="/questions">Questions</a> &middot; <a href="/connected">Connected programs</a> &middot; <a href="/approvals">Approvals</a> &middot; <a href="/plugin/">Plugin pages</a></p>'
::constant STYLE "body{font:16px/1.5 system-ui,sans-serif;max-width:34rem;margin:3rem auto;padding:0 1rem}button,input{font:inherit;padding:.4rem .8rem;margin:.2rem .4rem .2rem 0}pre{white-space:pre-wrap;overflow-wrap:anywhere;border:1px solid;border-radius:4px;padding:.4rem}a.b{display:inline-block;border:1px solid;border-radius:8px;padding:.4rem .8rem;color:inherit;text-decoration:none}"

/* dev43 (PG03-PG05): the core's own page around a plugin's page.  Its script is the only way from the frame to a tool */
::constant FRAME_STYLE "html,body{margin:0;height:100%}body{display:flex;flex-direction:column;font:15px/1.4 system-ui,sans-serif}nav{padding:.4rem .8rem;border-bottom:1px solid #8888}nav a{margin-right:1rem}#n{color:#b00020}iframe{flex:1;border:0;width:100%}"
::method frameScript class
  t = .array~new
  t~append("(()=>{'use strict';const d=document.documentElement.dataset,f=document.getElementById('f'),n=document.getElementById('n'),q=[];let run=0;")
  t~append("const post=m=>f.contentWindow.postMessage(Object.assign({jsonrpc:'2.0'},m),'*');")
  t~append("const bad=(id,code,message)=>post({id,error:{code,message}});")
  t~append("async function next(){if(run>=2||!q.length)return;run++;const c=q.shift();")
  t~append("try{const r=await fetch(d.call,{method:'POST',redirect:'error',headers:{'Content-Type':'application/json'},body:c.body});")
  t~append("if(r.status===200){post({id:c.id,result:await r.json()})}")
  t~append("else{if(r.status===401)n.textContent='You are signed out. Open the sign-in page, then load this page again.';bad(c.id,-32000,(await r.text()).trim().slice(0,300))}}")
  t~append("catch(e){bad(c.id,-32000,'Cornerman does not answer')}finally{run--;next()}}")
  t~append("addEventListener('message',e=>{if(e.source!==f.contentWindow||e.origin!=='null')return;const m=e.data;")
  t~append("if(!m||typeof m!=='object'||m.jsonrpc!=='2.0'||typeof m.method!=='string')return;")
  t~append("const id=m.id;if(typeof id!=='string'&&typeof id!=='number')return;")
  t~append("if(m.method==='ping')return post({id,result:{}});")
  t~append("if(m.method==='ui/initialize')return post({id,result:{protocolVersion:'2026-01-26',hostInfo:{name:'Cornerman',version:d.version},hostCapabilities:{serverTools:{}},hostContext:{}}});")
  t~append("if(m.method!=='tools/call')return bad(id,-32601,'Method not found');")
  t~append("const p=m.params;if(!p||typeof p!=='object'||typeof p.name!=='string')return bad(id,-32602,'Invalid params: no tool name');")
  t~append("if(q.length>=64)return bad(id,-32000,'Too many calls at once');")
  t~append("let body;try{body=JSON.stringify({name:p.name,arguments:p.arguments??{}})}catch(x){return bad(id,-32602,'Invalid params')}q.push({id,body});next()});")
  t~append("f.src=d.page})()")
  return t~makeString("L", "0a"x)

::method init
  expose service adapter transfers hosts holdSeconds holdMax holding stopping styleHash site jobs claude linked frameStyleHash frameScriptHash
  use strict arg service, options = (.directory~new)
  claude = service~claude      /* dev39: .nil when sign in with Claude is off */
  linked = service~linked      /* dev41: .nil when no customer's own account pays */
  site = service~siteOrigin
  hosts = .array~of(hostOnly(site~substr(site~pos("://") + 3)))
  if options["hosts"] \== .nil then do h over options["hosts"]
    hosts~append(hostOnly(h))
  end
  origins = .array~new
  if options["origins"] \== .nil then origins = options["origins"]
  holdSeconds = 20
  if options["holdSeconds"] \== .nil then holdSeconds = options["holdSeconds"]
  workers = 16
  if options["workers"] \== .nil then workers = options["workers"]
  holdMax = workers % 2
  holding = 0
  stopping = .false
  jobs = options["queue"]     /* .nil: the caller owns the service itself */
  adapter = .CmMcpAdapter~new(service, origins)
  transfers = .CmTransferRoutes~new(service)
  styleHash = x2c(.SHA256~new(self~STYLE)~digest)~encodeBase64
  frameStyleHash = x2c(.SHA256~new(self~FRAME_STYLE)~digest)~encodeBase64
  frameScriptHash = x2c(.SHA256~new(self~class~frameScript)~digest)~encodeBase64

/* every call into the service, its OAuth door and its sign-in */
::method enter private unguarded
  expose jobs
  use strict arg target, message, args = (.array~new)
  if jobs == .nil then return target~sendWith(message, args)
  return jobs~submit(target, message, args)

/* the server's interceptor pair: every request is answered here */
::method beforeRequest unguarded
  expose service
  use strict arg request, context = .nil
  signal on syntax name handlerFailed
  resp = self~answer(request)
  self~logRequest(request, resp~status)
  return resp
handlerFailed:
  c = condition("O")
  self~logRequest(request, 500)
  service~logLine("http handler failed" request~method self~logPath(request~path) .CmFault~of(c)~string)
  return self~plain(500, "Internal Server Error")

::method afterResponse unguarded
  use strict arg request, response, context = .nil
  return response

::method answer private unguarded
  expose hosts service
  use strict arg request
  if hosts~index(hostOnly(request~header("host", ""))) == .nil then return self~plain(421, "This is not that host")
  path = request~path
  verb = request~method
  if verb == "HEAD" then verb = "GET"
  if path~left(5) == "/api/" then if self~enter(service, "hasDoors") then return self~api(request)
  if path~left(8) == "/plugin/" then return self~pluginPath(request, path, verb)      /* dev43 */
  allow = self~allowed(path)
  if allow == "" then return self~plain(404, "Not found")
  if allow \== "*" then if wordpos(verb, allow) = 0 then return self~plain(405, "Method not allowed")~header("Allow", allow~changeStr(" ", ", "))
  if allow == "*" & path \== "/mcp" then return self~transfer(request)
  if request~body~length > self~MAX_TEXT_BODY then return self~plain(413, "Too large")
  select
    when path == "/mcp" then return self~mcp(request)
    when path == "/health" then return self~health
    when path == "/token" then return self~token(request)
    when path == "/register" then return self~register(request)
    when path == "/revoke" then return self~revoke(request)
    when path == "/authorize" then if verb == "GET" then return self~authorize(request)
      else return self~decide(request)
    when path == "/authorize/continue" then return self~continueRequest(request)
    when path == "/signin" then if verb == "GET" then return self~page(200, "Sign in", self~signinForm(""))
      else return self~signinRequest(request)
    when path == "/signin/confirm" then if verb == "GET" then return self~confirmPage(request)
      else return self~confirm(request)
    when path == "/signin/claude" then return self~toClaude(request)      /* dev39 */
    when path == "/signin/claude/callback" then return self~fromClaude(request)
    when path == "/signin/claude/create" then return self~claudeCreate(request)
    when path == "/keys/claude/callback" then return self~linkBack(request)      /* dev41 */
    when path == "/keys" then if verb == "GET" then return self~keysPage(request)
      else return self~keysPost(request)
    when path == "/connected" then if verb == "GET" then return self~connectedPage(request)
      else return self~connectedPost(request)
    when path == "/approvals" then if verb == "GET" then return self~approvalsPage(request)      /* dev40 */
      else return self~approvalsPost(request)
    when path == "/questions" then if verb == "GET" then return self~questionsPage(request)
      else return self~questionsPost(request)
    when path == "/programs" then if verb == "GET" then return self~programsPage(request)
      else return self~programsPost(request)
    when path == "/usage" then if verb == "GET" then return self~usagePage(request)
      else return self~usagePost(request)
    when path == "/opinions" then if verb == "GET" then return self~opinionsPage(request)
      else return self~opinionsPost(request)
    when path == "/.well-known/oauth-authorization-server" then return self~oauthAnswer(self~oauthCall("serverMetadata", .array~new))
    otherwise return self~oauthAnswer(self~oauthCall("protectedResourceMetadata", .array~of(path)))
  end

::method allowed private unguarded
  /* the methods of a path; "*": the handler decides; "": no such path */
  expose claude linked
  use strict arg path
  select
    when path == "/mcp" then return "*"
    when claude \== .nil & (path == "/signin/claude" | path == "/signin/claude/callback") then return "GET"
    when claude \== .nil & path == "/signin/claude/create" then return "POST"
    when path == "/keys/claude/callback" then do      /* dev41 (LB01) */
      if linked == .nil then return ""
      return "GET"
    end
    when wordpos(path, "/health /.well-known/oauth-protected-resource /.well-known/oauth-protected-resource/mcp /.well-known/oauth-authorization-server /authorize/continue") > 0 then return "GET"
    when wordpos(path, "/authorize /signin /signin/confirm /keys /opinions /usage /programs /questions /connected /approvals") > 0 then return "GET POST"
    when wordpos(path, "/token /register /revoke") > 0 then return "POST"
    when self~transferPrefix(path) \== "" then return "*"
    otherwise return ""
  end

::method transferPrefix private unguarded
  use strict arg path
  do p over .array~of(.CmTransferRoutes~UP, .CmTransferRoutes~DOWN, .CmTransferRoutes~UPSVC)
    if path~left(p~length) == p then return p
  end
  return ""

::method transfer private unguarded
  expose service transfers
  use strict arg request
  return self~enter(transfers, "beforeRequest", .array~of(request))

/* ---- MCP ------------------------------------------------------------ */
::method mcp private unguarded
  expose service adapter
  use strict arg request
  query = .nil
  if request~query \== "" then query = self~form(request~query)
  if query == "REPEATED" then return self~plain(400, "Repeated parameter")
  a = self~inPasses(adapter, "handle", .array~of(request~method, request~headers, request~body, query), 5)
  if a~STREAM \== .nil then return self~hold(a, request, query)
  return self~rendered(a~STATUS, a~HEADERS, a~BODY)

::method inPasses private unguarded
  /* dev36 (QA05, QA10): a call that asked an LLM answers a CmAskWait.  This worker waits here, outside the service and
     every lock, and then runs the same call again with it as argument "place"; the desk ends it after 4 passes or
     when the time is over */
  expose stopping
  use strict arg target, message, given, place
  a = self~enter(target, message, given)
  do while a~isA(.CmAskWait)
    w = a
    do while \w~ready
      if stopping then w~giveUp
      else call SysSleep .05
    end
    next = given~copy
    next[place] = w
    a = self~enter(target, message, next)
  end
  return a

::method hold private unguarded
  /* HL10, HL11: wait outside every lock, then one finished event stream */
  expose service holdSeconds stopping
  use strict arg a, request, query
  sub = a~STREAM
  if \self~takeHold then do
    x = self~enter(service, "mcpForget", .array~of(sub))
    return self~plain(503, "Too many subscriptions held; listen again shortly")~header("Retry-After", "5")
  end
  signal on syntax name holdFailed
  x = time("R")
  do while time("E") < holdSeconds
    if stopping | sub~closed then leave
    if sub~pending > 1 then leave
    call SysSleep .1
  end
  who = self~enter(service, "mcpFinish", .array~of(sub, request~headers, query))
  self~dropHold
  if who \== .nil then return self~rendered(who~STATUS, who~HEADERS, "")
  body = ""
  do while sub~pending > 0
    body = body || sub~next
  end
  return self~rendered(200, a~HEADERS, body)
holdFailed:
  c = condition("O")
  self~dropHold
  x = self~enter(service, "mcpForget", .array~of(sub))
  service~logLine("http hold failed" .CmFault~of(c)~string)
  return self~plain(500, "Internal Server Error")

::method takeHold private
  expose holding holdMax
  if holding >= holdMax then return .false
  holding = holding + 1
  return .true

::method dropHold private
  expose holding
  holding = holding - 1

::method holds
  expose holding
  return holding

::method stop unguarded
  /* held subscriptions answer at once with their own result */
  expose stopping
  stopping = .true

/* ---- health ---------------------------------------------------------- */
::method health private unguarded
  /* HL04: for the switch-over check; three facts and nothing else */
  expose service
  line = self~enter(service, "health")
  parse var line "role=" role . "version=" version . "writable=" writable .
  ready = role == "MAIN" & writable == "yes"
  d = .directory~new
  d["role"] = .JsonString~new(role)
  d["version"] = .JsonString~new(version)
  if ready then do
    d["status"] = .JsonString~new("ok")
    return self~json(200, .CmJson~canon(d))
  end
  d["status"] = .JsonString~new("unavailable")
  return self~json(503, .CmJson~canon(d))

/* ---- OAuth ----------------------------------------------------------- */
::method oauthCall private unguarded
  expose service
  use strict arg message, args
  return self~enter(service~oauth, message, args)

::method token private unguarded
  use strict arg request
  if self~mediaType(request) \== "application/x-www-form-urlencoded" then return self~plain(415, "A form body is needed")
  f = self~form(request~body)
  if f == "REPEATED" then return self~oauthAnswer(.ShOAuth~jsonError(400, "invalid_request", "a parameter is repeated"))
  return self~oauthAnswer(self~oauthCall("token", .array~of(f)))

::method revoke private unguarded
  /* dev37 (RV01): RFC 7009; a client ends its own grant */
  use strict arg request
  if self~mediaType(request) \== "application/x-www-form-urlencoded" then return self~plain(415, "A form body is needed")
  f = self~form(request~body)
  if f == "REPEATED" then return self~oauthAnswer(.ShOAuth~jsonError(400, "invalid_request", "a parameter is repeated"))
  return self~oauthAnswer(self~oauthCall("revoke", .array~of(f)))

::method register private unguarded
  use strict arg request
  if self~mediaType(request) \== "application/json" then return self~plain(415, "A JSON body is needed")
  return self~oauthAnswer(self~oauthCall("register", .array~of(self~jsonBody(request~body))))

::method jsonBody private unguarded
  /* the parsed body, or .nil when it is not JSON (the door answers 400) */
  use strict arg text
  signal on syntax name notJson
  /* dev26 (JT05): UTF-8 only, escapes read */
  return .CmJson~parse(text)
notJson:
  return .nil

::method authorize private unguarded
  expose claude
  use strict arg request
  q = self~form(request~query)
  if q == "REPEATED" then return self~page(400, "Connect an application", "<p>invalid_request: a parameter is repeated.</p>")
  a = self~oauthCall("authorize", .array~of(q, .CmTransferRoutes~sessionOf(request)))
  if a~KIND == "SIGN_IN" & claude \== .nil & q["idp_hint"] == "claude" then do
    /* dev39 (CL13): the person chose Claude in Claude's own window */
    r = self~seeOther("/signin/claude")
    r~header("Set-Cookie", self~txCookie(a~HEADERS["X-Cornerman-Tx"]))
    return r
  end
  return self~authorizeAnswer(a, .false)

::method continueRequest private unguarded
  use strict arg request
  a = self~oauthCall("consentPage", .array~of(self~cookie(request, self~TX_COOKIE), .CmTransferRoutes~sessionOf(request)))
  return self~authorizeAnswer(a, .false)

::method decide private unguarded
  /* the person's own decision, from the consent page (HL06, HL07) */
  use strict arg request
  f = self~ownForm(request)
  if f~isA(.HttpResponse) then return f
  tx = ""
  if f["tx"] \== .nil then tx = f["tx"]
  shown = ""
  if f["as"] \== .nil then shown = f["as"]
  a = self~oauthCall("approve", .array~of(tx, .CmTransferRoutes~sessionOf(request), f["decision"] == "allow", shown))
  return self~authorizeAnswer(a, .true)

::method authorizeAnswer private unguarded
  use strict arg a, posted
  tx = a~HEADERS["X-Cornerman-Tx"]
  if tx == .nil then tx = ""
  select
    when a~KIND == "REDIRECT" then do
      status = a~STATUS
      if posted then status = 303
      r = .HttpResponse~new(status, "", "text/plain; charset=utf-8")
      r~header("Location", a~LOCATION)
      r~header("Cache-Control", "no-store")
      r~header("Referrer-Policy", "no-referrer")
      if posted then r~header("Set-Cookie", self~TX_COOKIE || "=; Path=/; HttpOnly; Secure; SameSite=Lax; Max-Age=0")
      return r
    end
    when a~KIND == "SIGN_IN" then do
      r = self~page(a~STATUS, "Sign in", self~paragraphs(a~BODY) || self~signinForm(""))
      if tx \== "" then r~header("Set-Cookie", self~txCookie(tx))
      return r
    end
    when a~KIND == "CONSENT" then do
      f = '<form method="post" action="/authorize"><input type="hidden" name="tx" value="' || self~html(tx) || '"><input type="hidden" name="as" value="' || self~html(a~HEADERS["X-Cornerman-Account"]) || '">'
      f = f || '<button type="submit" name="decision" value="allow">Allow</button><button type="submit" name="decision" value="deny">Do not allow</button></form>'
      /* no form-action here: browsers apply it to the redirect as well,
         and the redirect goes to the application's own address           */
      return self~page(a~STATUS, "Connect an application", self~paragraphs(a~BODY) || f, .false)
    end
    otherwise return self~page(a~STATUS, "Connect an application", self~paragraphs(a~BODY~string))
  end

::method txCookie private unguarded
  use strict arg tx
  return self~TX_COOKIE || "=" || tx || "; Path=/; HttpOnly; Secure; SameSite=Lax; Max-Age=" || .ShOAuth~TX_SECONDS

::method oauthAnswer private unguarded
  /* a JSON answer of the OAuth door, as it stands */
  use strict arg a
  body = a~BODY
  if body~isA(.MapCollection) then do
    d = .directory~new
    do k over body~allIndexes
      d[k] = body[k]
    end
    if d["expires_in"] \== .nil then d["expires_in"] = .CmJsonNum~new(d["expires_in"]~string)
    r = self~json(a~STATUS, .CmJson~canon(d))
  end
  else r = self~plain(a~STATUS, body~string)
  do k over a~HEADERS~allIndexes
    if k~upper~left(2) \== "X-" then r~header(k, a~HEADERS[k])
  end
  return r

/* ---- sign-in ---------------------------------------------------------- */
::method signinForm private unguarded
  expose claude
  use strict arg note
  t = ""
  if note \== "" then t = "<p>" || self~html(note) || "</p>"
  if claude \== .nil then t = t || '<p><a class="b" href="/signin/claude">Continue with Claude</a></p><p>Or by e-mail:</p>'
  return t || '<form method="post" action="/signin"><label>E-mail address <input type="email" name="email" required autocomplete="email"></label><button type="submit">Send me a sign-in link</button></form>'

::method signinRequest private unguarded
  expose service
  use strict arg request
  f = self~ownForm(request)
  if f~isA(.HttpResponse) then return f
  mail = ""
  if f["email"] \== .nil then mail = f["email"]
  /* dev39 (CL15): through the service, which refers the people of a company in another zone */
  a = self~enter(service, "signinRequest", .array~of(mail))
  text = a~value
  if \a~ok then text = a~detail
  return self~page(200, "Sign in", "<p>" || self~html(text) || "</p>")

::method confirmPage private unguarded
  /* GET spends nothing: mail scanners follow links */
  use strict arg request
  q = self~form(request~query)
  t = ""
  if q \== "REPEATED" then if q["t"] \== .nil then t = q["t"]
  if t == "" | t~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_") > 0 then return self~page(400, "Sign in", "<p>This sign-in link is not complete. Ask for a new one.</p>" || self~signinForm(""))
  return self~page(200, "Sign in", '<form method="post" action="/signin/confirm"><input type="hidden" name="t" value="' || t || '"><button type="submit">Sign in to Cornerman</button></form>')

::method confirm private unguarded
  expose service claude
  use strict arg request
  f = self~ownForm(request)
  if f~isA(.HttpResponse) then return f
  t = ""
  if f["t"] \== .nil then t = f["t"]
  s = self~enter(service~signin, "confirm", .array~of(t))
  if s == .nil then return self~page(400, "Sign in", "<p>This sign-in link has been used or has expired. Ask for a new one.</p>" || self~signinForm(""))
  if claude \== .nil then x = self~enter(claude, "proved", .array~of(self~cookie(request, claude~COOKIE), s~ACCOUNT))      /* dev39 (CL11) */
  return self~welcome(request, s)

::method welcome private unguarded
  /* the person is signed in: s has SESSION and COOKIE */
  use strict arg request, s
  /* an application waiting in this browser: on to its consent page */
  tx = self~cookie(request, self~TX_COOKIE)
  r = .nil
  if tx \== "" then do
    a = self~oauthCall("consentPage", .array~of(tx, s~SESSION))
    if a~KIND == "CONSENT" then do
      r = .HttpResponse~new(303, "", "text/plain; charset=utf-8")
      r~header("Location", "/authorize/continue")
      r~header("Cache-Control", "no-store")
    end
  end
  if r == .nil then r = self~page(200, "Signed in", "<p>You are signed in to Cornerman.</p>" || self~LINKS)
  r~header("Set-Cookie", s~COOKIE)
  return r

/* ---- dev39: sign in with Claude (tests/claudesignin) ---------------------- */
::method toClaude private unguarded
  expose claude
  use strict arg request
  a = self~enter(claude, "begin", .array~of(self~cookie(request, claude~COOKIE)))
  r = self~seeOther(a~LOCATION)
  r~header("Referrer-Policy", "no-referrer")
  r~header("Set-Cookie", a~COOKIE)
  return r

::method fromClaude private unguarded
  /* this worker talks to Anthropic, outside the service: nobody waits for it */
  expose claude
  use strict arg request
  q = self~form(request~query)
  if q == "REPEATED" then return self~page(400, "Sign in", self~signinForm("Signing in with Claude did not finish. Please try again."))
  net = claude~net
  /* before take: a person who finds no room can load the same address again (CL18) */
  if \net~room then do
    r = self~page(503, "Sign in", "<p>Many people are signing in just now. Load this page again in a few seconds.</p>")
    r~header("Retry-After", "3")
    return r
  end
  signal on any name broke
  a = self~enter(claude, "take", .array~of(self~cookie(request, claude~COOKIE), q))
  if a~KIND == "TICKET" then a = self~enter(claude, "finish", .array~of(a, net~exchange(a)))
  signal off any
  net~leave
  return self~claudeAnswer(request, a)
broke:
  c = condition("O")
  net~leave
  raise syntax 88.900 array("sign in with Claude", .CmFault~of(c))

::method claudeCreate private unguarded
  expose claude
  use strict arg request
  f = self~ownForm(request)
  if f~isA(.HttpResponse) then return f
  return self~claudeAnswer(request, self~enter(claude, "create", .array~of(self~cookie(request, claude~COOKIE))))

::method claudeAnswer private unguarded
  expose claude
  use strict arg request, a
  papers = '<p><a href="' || self~html(claude~settings~terms) || '">Terms</a> &middot; <a href="' || self~html(claude~settings~privacy) || '">Privacy policy</a></p>'
  select
    when a~KIND == "SIGNED_IN" then return self~welcome(request, a)
    when a~KIND == "NEW" then return self~page(200, "Create your account", "<p>There is no Cornerman account for" self~html(a~EMAIL) "yet.</p><p>Creating one accepts the terms. The privacy policy says what is kept: this address and the identifier that Claude gave for you.</p>" || papers || '<form method="post" action="/signin/claude/create"><button type="submit">Create my account</button></form><p>You have an account under another address? <a href="/signin">Sign in by e-mail</a>.</p>')
    when a~KIND == "PROVE" & a~SENT == .true then return self~page(200, "One more step", "<p>We need to check that the address of your Claude account is yours. A sign-in link is on its way to it.</p><p>Open the link in this browser. After that, Claude signs you in directly.</p>" || papers)
    when a~KIND == "PROVE" then return self~page(200, "One more step", "<p>We need to check that the address of your Claude account is yours, with a sign-in link.</p><p>" || self~html(a~TEXT) || "</p>")
    when a~CODE == "REFER" then return self~page(200, "Sign in", "<p>" || self~html(a~TEXT) || "</p>")
    when a~CODE == "NO_ADDRESS" then return self~page(400, "Sign in", self~signinForm("Claude gave no e-mail address that Cornerman can use. Please sign in by e-mail."))
    when a~CODE == "NOT_REACHED" | a~CODE == "KEYS_NOT_THERE" then return self~page(503, "Sign in", self~signinForm("Claude's sign-in service cannot be reached just now. Try again shortly, or sign in by e-mail."))
    otherwise return self~page(400, "Sign in", self~signinForm("Signing in with Claude did not finish. Try again, or sign in by e-mail."))
  end

/* ---- dev31: the person's own pages (KP01-KP13) -------------------------- */
::method signInFirst private unguarded
  return self~page(401, "Sign in", self~signinForm("Sign in to see this page."))

::method seeOther private unguarded
  use strict arg where
  r = .HttpResponse~new(303, "", "text/plain; charset=utf-8")
  r~header("Location", where)
  r~header("Cache-Control", "no-store")
  return r

::method keysPage private unguarded
  expose service
  use strict arg request, note = "", status = 200
  a = self~enter(service, "keysPage", .array~of(self~cookie(request, self~SID_COOKIE)))
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if \a~ok then return self~page(503, "Provider keys", "<p>" || self~html(a~detail) || "</p>")
  t = self~LINKS
  if note \== "" then t = t || "<p><strong>" || self~html(note) || "</strong></p>"
  t = t || "<p>A second opinion is billed by the provider to your own key. A stored key is never shown again.</p>"
  links = ""
  choices = ""
  do p over a~value["providers"]
    id = self~html(p["provider"])
    choices = choices || '<option value="' || id || '">' || id || "</option>"
    if p["hasKey"] \== "yes" then t = t || "<p>" || id || ": no key</p>"
    else t = t || '<form method="post" action="/keys"><p>' || id || ": key stored" self~html(p["stored"]) || "; at most" self~html(p["perCallCapUsd"]) "USD for one call and" self~html(p["dailyCapUsd"]) 'USD a day <input type="hidden" name="action" value="remove"><input type="hidden" name="provider" value="' || id || '"><button type="submit">Remove</button></p></form>'
    links = links || self~linkPart(p)
  end
  t = t || links
  t = t || '<h2>Store or replace a key</h2><form method="post" action="/keys"><input type="hidden" name="action" value="store">'
  t = t || '<p><label>Provider <select name="provider">' || choices || '</select></label></p>'
  t = t || '<p><label>Key <input type="password" name="key" required autocomplete="off"></label></p>'
  t = t || '<p><label>Most for one call, USD <input type="text" name="percall" value="1.00" inputmode="decimal" required></label></p>'
  t = t || '<p><label>Most in a day, USD <input type="text" name="daily" value="10.00" inputmode="decimal" required></label></p>'
  t = t || '<p><button type="submit">Store the key</button></p></form>'
  return self~page(status, "Provider keys", t)

/* ---- dev41: a customer's own account pays (tests/linked) ---- */
::method linkPart private unguarded
  /* one provider's part of /keys, "" where nothing can be linked and nothing is */
  use strict arg p
  id = self~html(p["provider"])
  if p["link"] == "NONE" & p["canLink"] \== "yes" then return ""
  t = "<h2>Your own" id "account</h2>"
  gone = '<form method="post" action="/keys"><input type="hidden" name="action" value="unlink"><input type="hidden" name="provider" value="' || id || '"><p><button type="submit">Remove the link</button></p></form>'
  if p["link"] \== "NONE" then do
    if p["link"] == "LINKED" then t = t || "<p><strong>Your linked organization pays.</strong> At most" self~html(p["linkPerCallCapUsd"]) "USD for one call and" self~html(p["linkDailyCapUsd"]) "USD a day. A stored key is not used while the link is there.</p>"
    if p["link"] == "ENDED" then t = t || "<p><strong>The link has ended.</strong> Nothing is asked until you link again or remove the link. A stored key is not used in its place.</p>"
    if p["link"] == "OFF" then t = t || "<p><strong>This node cannot bill your linked organization now.</strong> Nothing is asked until you remove the link.</p>"
    if p["link"] == "LINKED" & p["linkNote"] \== "" then t = t || "<p>The last answer:" self~html(p["linkNote"]) || "</p>"
    t = t || gone
    if p["link"] \== "ENDED" | p["canLink"] \== "yes" then return t
  end
  /* LB05: before the button */
  t = t || "<p>You can link your Claude organization instead of storing a key.</p><ul>"
  t = t || "<li>This uses <strong>Claude Platform credit, not your Claude subscription</strong>. Without credit there, Anthropic refuses the calls.</li>"
  t = t || "<li>Anthropic bills your organization directly, at your own prices. There you can also set a limit for each month.</li>"
  t = t || "<li>You need the Admin or Billing role in that organization.</li>"
  t = t || "<li>Your questions run under Cornerman's organization at Anthropic, with its data settings and not with yours.</li></ul>"
  t = t || '<form method="post" action="/keys"><input type="hidden" name="action" value="link"><input type="hidden" name="provider" value="' || id || '">'
  t = t || '<p><label>Most for one call, USD <input type="text" name="percall" value="1.00" inputmode="decimal" required></label></p>'
  t = t || '<p><label>Most in a day, USD <input type="text" name="daily" value="10.00" inputmode="decimal" required></label></p>'
  return t || '<p><button type="submit">Link your Claude organization</button></p></form>'

::method linkBusy private unguarded
  r = self~page(503, "Provider keys", "<p>Many people are linking an account just now. Try again in a few seconds.</p>")
  r~header("Retry-After", "3")
  return r

::method linkStart private unguarded
  /* this worker talks to Anthropic, outside the service: nobody waits for it (LB09) */
  expose service linked
  use strict arg request, f, sid
  net = linked~net
  if \net~room then return self~linkBusy
  signal on any name broke
  where = ""
  why = ""
  a = self~enter(service, "linkAccount", .array~of(self~field(f, "provider"), self~field(f, "percall"), self~field(f, "daily"), sid))
  if a~ok then do
    key = a~value["attempt"]
    t = self~enter(linked, "begin", .array~of(key, sid))
    if t == .nil then why = "STATE"
    else do
      if t~PROFILE \== "" then r = net~revoke(t~PROFILE)      /* LB08: what an earlier link may have left there */
      else do
        r = net~profile(t)
        if r~CODE == "" then t~PROFILE = self~enter(linked, "keepProfile", .array~of(key, r~PROFILE))
      end
      if r~CODE == "" & t~PROFILE \== "" then r = net~push(t)
      if r~CODE == "" then where = linked~authorizeAt(r~REQUEST_URI)
      else why = self~enter(linked, "drop", .array~of(key, r~CODE))
    end
  end
  signal off any
  net~leave
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if \a~ok then return self~keysPage(request, "Nothing was changed:" a~detail || ".", 400)
  if where == "" then return self~keysPage(request, self~linkWhy(why), 503)
  r = self~seeOther(where)
  r~header("Referrer-Policy", "no-referrer")
  return r
broke:
  c = condition("O")
  net~leave
  raise syntax 88.900 array("linked billing", .CmFault~of(c))

::method linkBack private unguarded
  expose linked
  use strict arg request
  q = self~form(request~query)
  if q == "REPEATED" then return self~keysPage(request, self~linkWhy("STATE"), 400)
  net = linked~net
  /* before take: a person who finds no room can load the same address again */
  if \net~room then return self~linkBusy
  signal on any name broke
  a = self~enter(linked, "take", .array~of(self~cookie(request, self~SID_COOKIE), q))
  if a~KIND == "TICKET" then a = self~enter(linked, "finish", .array~of(a, net~exchange(a)))
  signal off any
  net~leave
  if a~KIND == "LINKED" then return self~seeOther("/keys")
  return self~keysPage(request, self~linkWhy(a~CODE), 400)
broke:
  c = condition("O")
  net~leave
  raise syntax 88.900 array("linked billing", .CmFault~of(c))

::method linkWhy private unguarded
  use strict arg code
  select
    when code == "ALREADY_LINKED" then return "Nothing was linked: Anthropic says that this organization is linked to Cornerman already, perhaps by another account here."
    when code == "NOT_COMPLETED" then return "Nothing was linked: it was not approved at Anthropic. It needs the Admin or Billing role in the organization."
    when code == "NOT_REACHED" then return "Nothing was linked: Anthropic cannot be reached just now. Try again shortly."
    otherwise return "Nothing was linked: it did not finish. Please try again."
  end

::method linkEnd private unguarded
  /* LB19: ended here first, whatever Anthropic says */
  expose service linked
  use strict arg request, f, sid
  a = self~enter(service, "unlinkAccount", .array~of(self~field(f, "provider"), sid))
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if \a~ok then return self~keysPage(request, "Nothing was changed:" a~detail || ".", 400)
  profile = a~value["profile"]
  if profile == "" then return self~seeOther("/keys")
  told = .false
  if linked \== .nil then told = self~linkTold(linked~net, profile)
  if told then return self~seeOther("/keys")
  return self~keysPage(request, "Cornerman does not use the link any more. Anthropic could not be told: please unlink Cornerman there too, at" .CmLinkedAccounts~THEIR_PAGE || ".")

::method linkTold private unguarded
  use strict arg net, profile
  if \net~room then return .false
  told = .false
  signal on any name broke
  told = net~revoke(profile)~CODE == ""
broke:
  signal off any
  net~leave
  return told

::method keysPost private unguarded
  expose service linked
  use strict arg request
  f = self~ownForm(request)
  if f~isA(.HttpResponse) then return f
  sid = self~cookie(request, self~SID_COOKIE)
  select
    when f["action"] == "store" then a = self~enter(service, "storeKey", .array~of(self~field(f, "provider"), self~field(f, "key"), self~field(f, "percall"), self~field(f, "daily"), sid))
    when f["action"] == "link" & linked \== .nil then return self~linkStart(request, f, sid)      /* dev41 */
    when f["action"] == "unlink" then return self~linkEnd(request, f, sid)
    when f["action"] == "remove" then a = self~enter(service, "removeKey", .array~of(self~field(f, "provider"), sid))
    otherwise return self~keysPage(request, "Nothing was changed: this form is not complete.", 400)
  end
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if a~ok then return self~seeOther("/keys")
  return self~keysPage(request, "Nothing was changed:" a~detail || ".", 400)

::method field private unguarded
  use strict arg f, name
  if f[name] == .nil then return ""
  return f[name]

::method opinionsPage private unguarded
  expose service
  use strict arg request, note = "", status = 200
  a = self~enter(service, "opinionsPage", .array~of(self~cookie(request, self~SID_COOKIE)))
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if \a~ok then return self~page(503, "Second opinions", "<p>" || self~html(a~detail) || "</p>")
  t = self~LINKS
  if note \== "" then t = t || "<p><strong>" || self~html(note) || "</strong></p>"
  if a~value["waiting"]~items = 0 then t = t || "<p>No second opinion waits for you.</p>"
  do q over a~value["waiting"]
    t = t || "<h2>" || self~html(q["provider"]) || ", " || self~html(q["model"]) || "</h2><p>Question: " || self~html(q["ask"]) || "</p><p>Estimated cost: " || self~html(q["estimatedCostUsd"]) "USD, billed to your" payerWords(q["paidBy"]) || ".</p>"
    t = t || "<details><summary>Everything that will be sent</summary><pre>" || self~html(q["packet"]) || "</pre></details>"
    t = t || '<form method="post" action="/opinions"><input type="hidden" name="quote" value="' || self~html(q["quoteId"]) || '"><button type="submit">Confirm</button></form>'
  end
  if a~value["past"]~items > 0 then t = t || "<h2>Earlier</h2>"
  do q over a~value["past"]
    cost = ""
    if q["costUsd"] \== "" then cost = "," q["costUsd"] "USD"
    t = t || "<p>" || self~html(q["created"] q["provider"] q["model"] || ":" q["status"] || cost) || "</p>"
  end
  return self~page(status, "Second opinions", t)

/* ---- dev34: a customer's program at a plugin's door (DR02-DR07) ---- */
::method api private unguarded
  expose service
  use strict arg request
  if .CmProgramKeys~hasKeyIn(request~target) then return self~apiPlain(400, '{"code":"INVALID_ARGUMENT","detail":"a key does not belong in an address: send it in the Authorization header, and replace this one"}')
  if request~body~length > 65536 then return self~apiPlain(413, '{"code":"INVALID_ARGUMENT","detail":"the body is over 65536 bytes"}')
  auth = request~header("authorization")
  key = ""
  if auth~words = 2 then if auth~word(1)~lower == "bearer" then key = auth~word(2)
  verb = request~method
  if verb == "HEAD" then verb = "GET"
  hs = .directory~new
  do k over request~headers~allIndexes
    if wordpos(k~lower, "authorization cookie") = 0 then hs[k~lower] = request~headers[k]
  end
  a = self~inPasses(service, "apiCall", .array~of(key, verb, request~path, request~query, hs, request~body), 7)
  type = "application/json"
  do h over a["HEADERS"]
    if h[1] == "content-type" then type = h[2]
  end
  r = .HttpResponse~new(a["STATUS"], a["BODY"], type)
  r~header("Cache-Control", "no-store")      /* the server itself adds X-Content-Type-Options */
  do h over a["HEADERS"]
    if h[1] == "cache-control" then r~header("Cache-Control", h[2])
    else if h[1] \== "content-type" then r~header(h[1], h[2])
  end
  return r

::method apiPlain private unguarded
  use strict arg status, text
  r = .HttpResponse~new(status, text, "application/json")
  r~header("Cache-Control", "no-store")
  return r

/* ---- dev43: /plugin/ (PG03-PG11) ----
   /plugin/              the pages that are open to this person
   /plugin/ID/           the core's page, with the plugin's page in a frame without the site's origin
   /plugin/ID/page/FILE  a file of the plugin's signed folder: static, and nothing of any person is in it
   /plugin/ID/call       POST: one tool that the page names                                                       */
::method pluginPath private unguarded
  expose service site
  use strict arg request, path, verb
  rest = path~substr(9)
  parse var rest id "/" more
  none = self~plain(404, "Not found")
  if rest == "" then do
    if verb \== "GET" then return self~plain(405, "Method not allowed")~header("Allow", "GET")
    return self~pluginList(request)
  end
  if \.CmPluginManifest~goodId(id) then return none
  if rest == id then return none
  select
    when more == "" then do
      if verb \== "GET" then return self~plain(405, "Method not allowed")~header("Allow", "GET")
      return self~pluginFrame(request, id)
    end
    when more == "call" then do
      if verb \== "POST" then return self~plain(405, "Method not allowed")~header("Allow", "POST")
      return self~pluginCall(request, id)
    end
    when more~left(5) == "page/" then do
      if verb \== "GET" then return self~plain(405, "Method not allowed")~header("Allow", "GET")
      name = more~substr(6)
      if \.CmPluginManifest~goodPath(name) then return none
      text = self~enter(service, "pluginPageFile", .array~of(id, name))
      if text == .nil then return none
      return self~pageFile(id, name, text)
    end
    otherwise return none
  end

::method pluginList private unguarded
  expose service
  use strict arg request
  a = self~enter(service, "pluginPages", .array~of(self~cookie(request, self~SID_COOKIE)))
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if \a~ok then return self~page(503, "Plugin pages", "<p>" || self~html(a~detail) || "</p>")
  t = self~LINKS
  if a~value["pages"]~items = 0 then t = t || "<p>No plugin here has a page for you.</p>"
  do p over a~value["pages"]
    t = t || '<h2><a href="/plugin/' || self~html(p["id"]) || '/">' || self~html(p["title"]) || "</a></h2><p>" || self~html(p["summary"]) || "</p>"
  end
  return self~page(200, "Plugin pages", t)

::method pluginFrame private unguarded
  expose service site frameStyleHash frameScriptHash
  use strict arg request, id
  a = self~enter(service, "pluginPages", .array~of(self~cookie(request, self~SID_COOKIE), id))
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if \a~ok then return self~page(503, "Plugin pages", "<p>" || self~html(a~detail) || "</p>")
  if a~value["pages"]~items = 0 then return self~page(404, "Plugin pages", self~LINKS || "<p>There is no such page for you here.</p>")
  p = a~value["pages"][1]
  base = "/plugin/" || id || "/"
  title = self~html(p["title"])
  body = '<!DOCTYPE html><html lang="en" data-call="' || base || 'call" data-page="' || base || "page/" || self~html(p["html"]) || '" data-version="' || self~html(a~value["version"]) || '"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>' || title || " - Cornerman</title><style>" || self~FRAME_STYLE || '</style></head><body><nav><a href="/plugin/">Cornerman</a><a href="/approvals">Approvals</a><a href="/usage">Usage</a><span id="n" role="alert"></span></nav><iframe id="f" title="' || title || '" sandbox="allow-scripts allow-forms" referrerpolicy="no-referrer"></iframe><script>' || self~class~frameScript || "</script></body></html>"
  r = .HttpResponse~new(200, body, "text/html; charset=utf-8")
  r~header("Content-Security-Policy", "default-src 'none'; style-src 'sha256-" || frameStyleHash || "'; script-src 'sha256-" || frameScriptHash || "'; connect-src" site || base || "call; frame-src" site || base || "page/; base-uri 'none'; form-action 'none'; frame-ancestors 'none'")
  r~header("X-Frame-Options", "DENY")
  r~header("Cross-Origin-Opener-Policy", "same-origin")
  r~header("Referrer-Policy", "same-origin")
  r~header("Cache-Control", "no-store")
  return r

::method pageFile private unguarded
  /* PG04: also when it is opened by itself, it has no origin and no way out */
  expose site
  use strict arg id, name, text
  own = site || "/plugin/" || id || "/page/"
  select
    when name~right(5) == ".html" then type = "text/html; charset=utf-8"
    when name~right(4) == ".css" then type = "text/css; charset=utf-8"
    otherwise type = "text/javascript; charset=utf-8"
  end
  r = .HttpResponse~new(200, text, type)
  r~header("Content-Security-Policy", "default-src 'none'; script-src" own || "; style-src" own || "; img-src data:; connect-src 'none'; form-action 'none'; base-uri 'none'; frame-ancestors 'self'; sandbox allow-scripts allow-forms")
  r~header("Referrer-Policy", "no-referrer")
  r~header("Cache-Control", "no-store")
  return r

::method pluginCall private unguarded
  /* PG08: only the core's own page can send this: the browser puts the origin there, and a sandboxed page has none */
  expose service site
  use strict arg request, id
  if request~header("origin", "") \== site then return self~plain(403, "This call was not sent from Cornerman's own page")
  if self~mediaType(request) \== "application/json" then return self~plain(415, "application/json is needed")
  if request~body~length > self~MAX_TEXT_BODY then return self~plain(413, "Too large")
  signal on syntax name notJson
  if \.CmJson~utf8(request~body) then return self~plain(400, "The body is not UTF-8 text")
  b = .CmJson~parse(request~body)
  signal off syntax
  sound = b~isA(.MapCollection)
  if sound then sound = b["name"]~isA(.JsonString) & b~items <= 2
  if sound then do
    given = b["arguments"]
    if given == .nil then given = .directory~new
    sound = given~isA(.MapCollection)
  end
  if \sound then return self~plain(400, "The body must have a name and arguments")
  a = self~inPasses(service, "pluginPageCall", .array~of(id, b["name"]~string, given, self~cookie(request, self~SID_COOKIE)), 5)
  if a~isA(.WireUIResult) then return self~plain(401, "Sign in first")
  a = a~copy      /* as CmMcpAdapter gives it */
  meta = .directory~new
  meta["cornerman/requestId"] = .JsonString~new(a~remove("requestId"))
  a["_meta"] = meta
  return self~json(200, .CmJson~canon(a))
notJson:
  return self~plain(400, "The body is not JSON")

/* ---- dev40: /approvals (YN03-YN12) ---- */
::method approvalsPage private unguarded
  expose service
  use strict arg request, note = "", status = 200
  sid = self~cookie(request, self~SID_COOKIE)
  a = self~enter(service, "approvalsPage", .array~of(sid))
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if a~code == "READ_ONLY_ACCOUNT" then return self~page(403, "Approvals", self~LINKS || "<p>" || self~html(a~detail) || ".</p>")
  if \a~ok then return self~page(503, "Approvals", "<p>" || self~html(a~detail) || "</p>")
  t = self~LINKS
  if note \== "" then t = t || "<p><strong>" || self~html(note) || "</strong></p>"
  ps = a~value["plugins"]
  if ps~items = 0 then return self~page(status, "Approvals", t || "<p>No plugin here asks for a yes or no.</p>")
  t = t || "<p>Some things wait until you say yes. Read what would be sent and where it goes. What stands in a box was written by a web site or a program, and not by Cornerman.</p>"
  /* all are asked at once: one that does not answer holds up nobody else (YN11) */
  asked = .array~new
  do p over ps
    asked~append(self~start("askPart", p["id"], sid))
  end
  do i = 1 to ps~items
    r = asked[i]~result
    t = t || "<h2>" || self~html(ps[i]["title"]) || "</h2>"
    if \r~ok then t = t || "<p>It cannot be asked just now. Load this page again in a moment.</p>"
    else do
      if r~value["waiting"]~items = 0 then t = t || "<p>Nothing waits here.</p>"
      do w over r~value["waiting"]
        t = t || self~approvalPart(ps[i]["id"], w)
      end
    end
  end
  return self~page(status, "Approvals", t)

::method askPart unguarded
  /* one plugin's part of the page, on an activity of its own; not private, as an object may not start its private methods */
  expose service
  use strict arg pid, sid
  signal on syntax name broke
  return self~inPasses(service, "approvalsOf", .array~of(pid, sid), 3)
broke:
  service~logLine("http approvals of" pid "failed" condition("O")~code)
  return .WireUIResult~failure("INTERNAL", "")

::method approvalPart private unguarded
  /* one thing that waits.  Every text in it comes ready from CmApprovalDesk, and is made plain HTML text here */
  use strict arg pid, w
  if w["kind"] == "DECIDE" then return self~decisionPart(pid, w)
  t = "<h3>Wants to:</h3><pre>" || self~html(w["what"]) || "</pre>"
  if w["host"] \== "" then do
    t = t || "<p>It goes to <strong>" || self~html(w["host"]) || "</strong>"
    if w["open"] then t = t || ", and is not encrypted on the way"
    t = t || ".</p>"
  end
  t = t || "<p>Whole address:</p><pre>" || self~html(w["address"]) || "</pre>"
  if w["fields"]~items = 0 then t = t || "<p>No fields.</p>"
  do f over w["fields"]
    t = t || "<p>Field, and its value (" || f["length"] "characters):</p><pre>" || self~html(f["name"]) || "</pre><pre>" || self~html(f["value"]) || "</pre>"
  end
  if w["until"] \== "" then t = t || "<p>It waits until" self~html(w["until"]) || ".</p>"
  if w["problem"] \== "" then t = t || "<p><strong>This cannot be approved:" self~html(w["problem"]) || ".</strong></p>"
  if w["id"] == "" then return t
  if w["problem"] == "" & w["answer"] \== "no" then t = t || self~approvalForm(pid, w["id"], w["digest"], "yes", "Yes, send it")
  if w["answer"] \== "yes" then t = t || self~approvalForm(pid, w["id"], w["digest"], "no", "No")
  return t

::method decisionPart private unguarded
  /* dev42 (DC01): a yes or no where nothing is sent */
  use strict arg pid, w
  t = "<h3>For you to decide:</h3><pre>" || self~html(w["what"]) || "</pre><p>Nothing is sent anywhere by your answer.</p>"
  do f over w["fields"]
    t = t || "<p><strong>" || self~html(f["name"]) || "</strong> (" || f["length"] "characters)</p><pre>" || self~html(f["value"]) || "</pre>"
  end
  if w["until"] \== "" then t = t || "<p>You can answer on this page until" self~html(w["until"]) || ". After that, load it again.</p>"
  if w["problem"] \== "" then t = t || "<p><strong>This cannot be approved:" self~html(w["problem"]) || ".</strong></p>"
  if w["id"] == "" then return t
  if w["problem"] == "" & w["answer"] \== "no" then t = t || self~approvalForm(pid, w["id"], w["digest"], "yes", "Yes")
  if w["answer"] \== "yes" then t = t || self~approvalForm(pid, w["id"], w["digest"], "no", "No")
  return t

::method decisionWords private unguarded
  /* dev42 (DC03) */
  use strict arg s
  select
    when s == "DONE" then return "<p>It is done.</p>"
    when s == "DECLINED" then return "<p>You said no. Nothing was changed.</p>"
    when s == "GONE" then return "<p>Nothing was changed: it no longer waited.</p>"
    when s == "FAILED" then return "<p>It did not work, and nothing was changed.</p>"
    when s == "LATE" then return "<p>There is no outcome yet. The button below asks again, and does not do it a second time.</p>"
    otherwise return "<p>The outcome is not known. Load the page again and see whether it still waits.</p>"
  end

::method approvalForm private unguarded
  use strict arg pid, id, digest, answer, label
  return '<form method="post" action="/approvals"><input type="hidden" name="plugin" value="' || self~html(pid) || '"><input type="hidden" name="id" value="' || self~html(id) || '"><input type="hidden" name="digest" value="' || self~html(digest) || '"><button type="submit" name="answer" value="' || answer || '">' || label || '</button></form>'

::method approvalsPost private unguarded
  expose service
  use strict arg request
  f = self~ownForm(request)
  if f~isA(.HttpResponse) then return f
  pid = self~field(f, "plugin")
  id = self~field(f, "id")
  digest = self~field(f, "digest")
  answer = self~field(f, "answer")
  a = self~inPasses(service, "answerApproval", .array~of(pid, id, digest, answer, self~cookie(request, self~SID_COOKIE)), 6)
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if \a~ok then do
    select
      when a~code == "NOT_SHOWN" then why = "Nothing was done: this page was too old, or that no longer waits. Read it again."
      when a~code == "CHANGED" then why = "Nothing was done: it has changed since you read it. Read it again."
      when a~code == "EXPIRED" then why = "Nothing was done: the time for it was over."
      when a~code == "ANSWERED" then why = "Nothing was done: you have answered this already."
      when a~code == "UNSOUND" then why = "Nothing was done: this cannot be approved."
      otherwise why = "Nothing was done:" a~detail || "."
    end
    return self~approvalsPage(request, why, 400)
  end
  s = a~value["state"]
  select
    when a~value["kind"] == "DECIDE" then t = self~decisionWords(s)
    when s == "SENT" then t = "<p>It was sent.</p>"
    when s == "DECLINED" then t = "<p>It was not sent.</p>"
    when s == "GONE" then t = "<p>It was not sent: it no longer waited.</p>"
    when s == "FAILED" then t = "<p>It did not work.</p>"
    when s == "LATE" & answer == "no" then t = "<p>There is no answer yet. Ask again with the button.</p>"
    when s == "LATE" then t = "<p>There is no outcome yet. It may have gone out already. The button below asks again, and does not send it a second time.</p>"
    otherwise t = "<p>The outcome is not known. It may have gone out. Look at the web site itself before you try again.</p>"
  end
  if a~value["detail"] \== "" then t = t || "<p>The plugin says:</p><pre>" || self~html(a~value["detail"]) || "</pre>"
  if s == "LATE" then t = t || self~approvalForm(pid, id, digest, answer, "Ask for the outcome")
  return self~page(200, "Approvals", self~LINKS || t || '<p><a href="/approvals">What else waits</a></p>')

/* ---- dev37: /connected (CP01, CP02) ---- */
::method connectedPage private unguarded
  expose service
  use strict arg request, note = "", status = 200
  a = self~enter(service, "connectedPage", .array~of(self~cookie(request, self~SID_COOKIE)))
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if \a~ok then return self~page(503, "Connected programs", "<p>" || self~html(a~detail) || "</p>")
  t = self~LINKS
  if note \== "" then t = t || "<p><strong>" || self~html(note) || "</strong></p>"
  t = t || "<p>These programs, such as a chat app, may use Cornerman in your name because you allowed it. End the access of one that you no longer use or do not know. It can ask you again.</p>"
  if a~value["programs"]~items = 0 then t = t || "<p>No program is connected.</p>"
  do p over a~value["programs"]
    t = t || '<form method="post" action="/connected"><p><strong>' || self~html(p["name"]) || "</strong>, " || self~html(p["host"]) || ", since" self~html(p["since"]) 'UTC <input type="hidden" name="client" value="' || self~html(p["clientId"]) || '"><button type="submit">End its access</button></p></form>'
  end
  return self~page(status, "Connected programs", t || '<p>Keys for your own programs are on <a href="/programs">Programs</a>.</p>')

::method connectedPost private unguarded
  expose service
  use strict arg request
  f = self~ownForm(request)
  if f~isA(.HttpResponse) then return f
  id = self~field(f, "client")
  if id == "" then return self~connectedPage(request, "Nothing was changed: this form is not complete.", 400)
  a = self~enter(service, "revokeClient", .array~of(id, self~cookie(request, self~SID_COOKIE)))
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if \a~ok then return self~connectedPage(request, "Nothing was changed:" a~detail || ".", 400)
  if a~value["grantsRevoked"] = 0 then return self~connectedPage(request, "Nothing was changed: that program is not connected.", 400)
  return self~seeOther("/connected")

/* ---- dev36: /questions (QA02, QA15) ---- */
::method questionsPage private unguarded
  expose service
  use strict arg request, note = "", status = 200
  a = self~enter(service, "questionsPage", .array~of(self~cookie(request, self~SID_COOKIE)))
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if \a~ok then return self~page(503, "Questions", "<p>" || self~html(a~detail) || "</p>")
  t = self~LINKS
  if note \== "" then t = t || "<p><strong>" || self~html(note) || "</strong></p>"
  t = t || "<p>A decision may need an answer that no rule can give. A plugin can then ask an LLM, on your own provider key, without asking you each time. The question and the data that it needs go to that provider, and the provider bills you. Nothing is asked until you set a cap here. The caps on Provider keys stay above these.</p>"
  if a~value["plugins"]~items = 0 then return self~page(status, "Questions", t || "<p>No plugin on this node asks questions.</p>")
  do p over a~value["plugins"]
    t = t || self~questionsPart(p)
  end
  return self~page(status, "Questions", t)

::method questionsPart private unguarded
  /* one plugin: its caps, the form, and what was asked */
  use strict arg p
  t = "<h2>" || self~html(p["title"]) || "</h2>"
  one = p["oneUsd"]
  day = p["dayUsd"]
  if day = 0 then do
    t = t || "<p>Off. It asks nothing.</p>"
    one = "0.05"
  end
  else t = t || "<p>On: at most" self~html(one) "USD for one question and" self~html(day) "USD a day (UTC). Today:" self~html(p["todayUsd"]) "USD.</p>"
  t = t || '<form method="post" action="/questions"><input type="hidden" name="plugin" value="' || self~html(p["plugin"]) || '">'
  t = t || '<p><label>Most for one question, USD <input type="text" name="one" value="' || self~html(one) || '" inputmode="decimal" required></label></p>'
  t = t || '<p><label>Most in a day, USD; 0 turns it off <input type="text" name="day" value="' || self~html(day) || '" inputmode="decimal" required></label></p>'
  t = t || '<p><button type="submit">Set the caps</button></p></form>'
  do q over p["recent"]
    select
      when q["costUsd"] \== "" then cost = q["costUsd"] "USD"
      when wordpos(q["status"], "NOT_SENT FAILED") > 0 then cost = "no cost"
      otherwise cost = "cost not known, counted as" q["estimatedUsd"] "USD"
    end
    t = t || "<p>" || self~html(q["at"] q["name"] || "," q["provider"] || ":" self~questionWord(q["status"]) || "," cost) || "</p>"
  end
  return t

::method questionWord private unguarded
  use strict arg status
  select
    when status == "ANSWERED" then return "answered"
    when status == "DISPATCHED" then return "waiting for the provider"
    when status == "NOT_SENT" then return "not sent"
    when status == "FAILED" then return "refused by the provider"
    when status == "CUT_SHORT" then return "cut short"
    when status == "REFUSED" then return "declined by the model"
    otherwise return "uncertain"
  end

::method questionsPost private unguarded
  expose service
  use strict arg request
  f = self~ownForm(request)
  if f~isA(.HttpResponse) then return f
  sid = self~cookie(request, self~SID_COOKIE)
  a = self~enter(service, "setQuestionsCap", .array~of(self~field(f, "plugin"), self~field(f, "one"), self~field(f, "day"), sid))
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if a~ok then return self~seeOther("/questions")
  return self~questionsPage(request, "Nothing was changed:" a~detail || ".", 400)

/* ---- dev34: /programs (PK01-PK04) ---- */
::method programsPage private unguarded
  expose service
  use strict arg request, note = "", status = 200, made = ""
  a = self~enter(service, "programsPage", .array~of(self~cookie(request, self~SID_COOKIE)))
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if a~code == "READ_ONLY_ACCOUNT" then return self~page(403, "Programs", self~LINKS || "<p>" || self~html(a~detail) || ".</p>")
  if \a~ok then return self~page(503, "Programs", "<p>" || self~html(a~detail) || "</p>")
  t = self~LINKS
  if note \== "" then t = t || "<p><strong>" || self~html(note) || "</strong></p>"
  if made \== "" then t = t || "<h2>Your new key</h2><p>Copy it now. It is not shown again, and nobody can look it up.</p><pre>" || self~html(made) || "</pre>"
  t = t || "<p>A key lets one of your own programs call one plugin's doors in your name. What it does counts as your usage. Whoever holds the key can use it, so keep it like a password.</p>"
  if a~value["keys"]~items = 0 then t = t || "<p>You have no key.</p>"
  do k over a~value["keys"]
    used = "not used yet"
    if k["lastUsed"] \== "" then used = "last used" k["lastUsed"]
    t = t || '<form method="post" action="/programs"><p>' || self~html(k["name"] || ":" k["plugin"] || ", made" k["created"] || ", ends" k["ends"] || "," used) '<input type="hidden" name="action" value="end"><input type="hidden" name="id" value="' || self~html(k["id"]) || '"><button type="submit">Remove</button></p></form>'
  end
  if a~value["plugins"]~items = 0 then return self~page(status, "Programs", t || "<p>No plugin on this node has a door for programs.</p>")
  choices = ""
  do p over a~value["plugins"]
    choices = choices || '<option value="' || self~html(p) || '">' || self~html(p) || "</option>"
  end
  t = t || '<h2>Make a key</h2><form method="post" action="/programs"><input type="hidden" name="action" value="make">'
  t = t || '<p><label>Name of the program <input type="text" name="name" maxlength="60" required></label></p>'
  t = t || '<p><label>Plugin <select name="plugin">' || choices || '</select></label></p>'
  t = t || '<p><label>Days until it ends, 1 to 365 <input type="text" name="days" value="90" inputmode="numeric" required></label></p>'
  t = t || '<p><button type="submit">Make the key</button></p></form>'
  return self~page(status, "Programs", t)

::method programsPost private unguarded
  expose service
  use strict arg request
  f = self~ownForm(request)
  if f~isA(.HttpResponse) then return f
  sid = self~cookie(request, self~SID_COOKIE)
  select
    when f["action"] == "make" then a = self~enter(service, "makeProgramKey", .array~of(self~field(f, "name"), self~field(f, "plugin"), self~field(f, "days"), sid))
    when f["action"] == "end" then a = self~enter(service, "endProgramKey", .array~of(self~field(f, "id"), sid))
    otherwise return self~programsPage(request, "Nothing was changed: this form is not complete.", 400)
  end
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if a~code == "READ_ONLY_ACCOUNT" then return self~programsPage(request)
  if \a~ok then return self~programsPage(request, "Nothing was changed:" a~detail || ".", 400)
  if f["action"] == "make" then return self~programsPage(request, "", 200, a~value["key"])
  return self~seeOther("/programs")

/* ---- dev33: /usage (AL15, AL16) ---- */
::method usagePage private unguarded
  expose service
  use strict arg request, note = "", status = 200
  a = self~enter(service, "usagePage", .array~of(self~cookie(request, self~SID_COOKIE)))
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if \a~ok then return self~page(503, "Usage", "<p>" || self~html(a~detail) || "</p>")
  v = a~value
  t = self~LINKS
  if note \== "" then t = t || "<p><strong>" || self~html(note) || "</strong></p>"
  if v["counted"] \== "yes" then return self~page(status, "Usage", t || "<p>Usage is not counted on this node.</p>")
  t = t || "<p>Usage is measured in work load units (WLU). It covers Cornerman's own work. A provider bills its own work separately, to your key or to the account that you linked.</p>"
  t = t || "<p>Month" self~html(v["month"]) || ": allowance" self~html(v["allowanceWlu"]) "WLU, used" self~html(v["usedWlu"]) || ", left" self~html(v["leftWlu"]) || ". It starts again on" self~html(v["startsAgain"]) || " (UTC).</p>"
  t = t || '<h2>When the allowance is used</h2><p>Work that is counted stops, unless you set a limit for going over. Your limit:' self~html(v["extraWlu"]) 'WLU a month.</p>'
  t = t || '<form method="post" action="/usage"><p><label>Limit for going over, WLU a month <input type="text" name="extra" value="' || self~html(v["extraWlu"]) || '" inputmode="decimal" required></label> <button type="submit">Set the limit</button></p></form>'
  t = t || "<h2>This month</h2>"
  if v["charges"]~items = 0 then t = t || "<p>Nothing yet.</p>"
  do c over v["charges"]
    state = ""
    if c["state"] == "HELD" then state = ", not finished"
    t = t || "<p>" || self~html(c["at"] c["kind"] || ":" c["wlu"] "WLU (" || c["facts"] || ")" || state) || "</p>"
  end
  t = t || "<p>Rate card" self~html(v["card"]) || "</p>"
  return self~page(status, "Usage", t)

::method usagePost private unguarded
  expose service
  use strict arg request
  f = self~ownForm(request)
  if f~isA(.HttpResponse) then return f
  a = self~enter(service, "setUsageCap", .array~of(self~field(f, "extra"), self~cookie(request, self~SID_COOKIE)))
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if a~ok then return self~seeOther("/usage")
  return self~usagePage(request, "Nothing was changed:" a~detail || ".", 400)

::method opinionsPost private unguarded
  expose service
  use strict arg request
  f = self~ownForm(request)
  if f~isA(.HttpResponse) then return f
  a = self~enter(service, "confirmOpinion", .array~of(self~field(f, "quote"), self~cookie(request, self~SID_COOKIE)))
  if a~code == "UNAUTHENTICATED" then return self~signInFirst
  if a~ok then return self~seeOther("/opinions")
  return self~opinionsPage(request, "Nothing was confirmed: that second opinion does not wait for you.", 400)

/* ---- the pieces -------------------------------------------------------- */
::method ownForm private unguarded
  /* HL07: a form sent from this site's own pages, or the refusal */
  expose site
  use strict arg request
  origin = request~header("origin", "")
  if origin \== "" then own = origin == site
  else do
    ref = request~header("referer", "")
    own = ref == site | ref~left(site~length + 1) == site || "/"
  end
  if \own then return self~plain(403, "This form was not sent from Cornerman's own page")
  if self~mediaType(request) \== "application/x-www-form-urlencoded" then return self~plain(415, "A form body is needed")
  f = self~form(request~body)
  if f == "REPEATED" then return self~plain(400, "Repeated field")
  return f

::method form private unguarded
  /* the fields, or "REPEATED" (HL09); a broken escape reads as repeated
     input would: refused                                                 */
  use strict arg text
  signal on syntax name broken
  d = .directory~new
  do part over text~makeArray("&")
    if part == "" then iterate
    parse var part k "=" v
    k = .AuthUriCodec~decodeComponent(k)
    if d~hasIndex(k) then return "REPEATED"
    d[k] = .AuthUriCodec~decodeComponent(v)
  end
  return d
broken:
  return "REPEATED"

::method mediaType private unguarded
  use strict arg request
  parse value request~header("content-type", "") with t ";" .
  return t~strip~lower

::method cookie private unguarded
  use strict arg request, name
  do part over request~header("cookie", "")~makeArray(";")
    parse var part k "=" v
    if k~strip == name then return v~strip
  end
  return ""

::method html private unguarded
  use strict arg text
  t = text~string~changeStr("&", "&amp;")~changeStr("<", "&lt;")~changeStr(">", "&gt;")~changeStr('"', "&quot;")~changeStr("'", "&#39;")
  return t~translate(" ", xrange("00"x, "09"x) || xrange("0b"x, "1f"x))

::method paragraphs private unguarded
  use strict arg text
  out = ""
  do l over text~string~makeArray("0a"x)
    if l~strip \== "" then out = out || "<p>" || self~html(l) || "</p>"
  end
  return out

::method page private unguarded
  /* HL08: no script, no frame, nothing from elsewhere */
  expose styleHash
  use strict arg status, title, inner, formsHere = .true
  body = '<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>' || self~html(title) || " - Cornerman</title><style>" || self~STYLE || "</style></head><body><h1>" || self~html(title) || "</h1>" || inner || "</body></html>"
  r = .HttpResponse~new(status, body, "text/html; charset=utf-8")
  csp = "default-src 'none'; style-src 'sha256-" || styleHash || "'; base-uri 'none'; frame-ancestors 'none'"
  if formsHere then csp = csp || "; form-action 'self'"
  r~header("Content-Security-Policy", csp)
  r~header("X-Frame-Options", "DENY")
  /* same-origin, not no-referrer: under no-referrer a browser sends its
     own forms with Origin: null, which HL07 refuses                      */
  r~header("Referrer-Policy", "same-origin")
  r~header("Cache-Control", "no-store")
  return r

::method plain private unguarded
  use strict arg status, text
  r = .HttpResponse~text(text || "0a"x, status)
  r~header("Cache-Control", "no-store")
  return r

::method json private unguarded
  use strict arg status, text
  r = .HttpResponse~new(status, text, "application/json")
  r~header("Cache-Control", "no-store")
  return r

::method rendered private unguarded
  use strict arg status, headers, body
  type = "text/plain; charset=utf-8"
  r = .HttpResponse~new(status, body, type)
  do k over headers~allIndexes
    r~header(k, headers[k])
  end
  return r

::method logPath private unguarded
  /* a path this door knows, a transfer path without its ticket, or "?" */
  use strict arg path
  p = self~transferPrefix(path)
  if p \== "" then return p || "..."
  if path~left(5) == "/api/" then return "/api/..."
  if path~left(8) == "/plugin/" then return "/plugin/..."
  if self~allowed(path) \== "" then return path
  return "?"

::method logRequest private unguarded
  expose service
  use strict arg request, status
  m = request~method
  if wordpos(m, "GET HEAD POST PUT DELETE OPTIONS PATCH") = 0 then m = "?"
  service~logLine("http" m self~logPath(request~path) status)

/* ------------------------------------------------------------------ */
::class CmListener public
/* The operator's listener: cornerman.rex listen. Config keys: listenaddress
   (127.0.0.1), listenport, tlscert, tlskey, httpsbridge, listenworkers (16),
   listenhold (20 seconds), listenhosts, listenorigins (blank separated).
   It runs until <root>/listener.stop appears (cornerman.rex unlisten).     */
::constant module_version "0.1-dev41"
::constant module_lastChanged "2026-12-25"
::attribute server get
::attribute door get
::attribute problem get

::method init
  expose cfg server door problem running
  use strict arg cfg
  server = .nil
  door = .nil
  running = .nil
  problem = self~check

::method check private
  /* LV01: "" when the listener may start, else a code and the reason. No
     socket is opened and no key is read here.                            */
  expose cfg
  if self~value("LISTENPORT", "") == "" then return "NO_PORT the config names no listenport"
  if \datatype(self~value("LISTENPORT", ""), "W") then return "NO_PORT listenport is not a number"
  do k over .array~of("TLSCERT", "TLSKEY")
    f = self~value(k, "")
    if f == "" then return "NO_" || k "the config names no" k~lower
    if \.File~new(f)~exists then return "NO_" || k "the" k~lower "file is not there"
  end
  m = .CmFs~modeOf(cfg~TLSKEY)
  if m == "?" then return "KEY_MODE the mode of the tlskey file cannot be read"
  if m~right(2) \== "00" then return "KEY_MODE the tlskey file is readable by group or others (mode" m || ")"
  b = self~bridgeDir
  if b == "" then return "NO_BRIDGE the HTTPS server's bridge folder was not found; set httpsbridge"
  w = self~value("LISTENWORKERS", 16)
  if \datatype(w, "W") then return "BAD_WORKERS listenworkers must be 2 to 64"
  if w < 2 | w > 64 then return "BAD_WORKERS listenworkers must be 2 to 64"
  do k over .array~of("WAITFIRST 15 2 60", "WAITIDLE 60 2 600")      /* dev37 (WR03) */
    parse var k key given low high
    v = self~value(key, given)
    if \datatype(v, "W") then return "BAD_WAIT" key~lower "must be" low "to" high "seconds"
    if v < low | v > high then return "BAD_WAIT" key~lower "must be" low "to" high "seconds"
  end
  h = self~value("LISTENHOLD", 20)
  if \datatype(h, "W") then return "BAD_HOLD listenhold must be 1 to 60 seconds"
  if h < 1 | h > 60 then return "BAD_HOLD listenhold must be 1 to 60 seconds"
  return ""

::method value private
  expose cfg
  use strict arg key, default
  if cfg[key] == .nil then return default
  return cfg[key]

::method bridgeDir private
  /* httpsbridge, or the bridge folder beside the loaded server class */
  sep = .File~separator
  b = self~value("HTTPSBRIDGE", "")
  if b == "" then b = filespec("location", .HttpsServer~package~name) || ".." || sep || "bridge"
  if \.File~new(b || sep || "openssl_tls.bridge.json")~exists then return ""
  return .File~new(b)~absolutePath

::method start
  /* opens the socket; .true when it accepts, else problem holds the reason */
  expose cfg server door problem running service jobs
  use strict arg service
  if problem \== "" then return .false
  c = .HttpsServerConfig~new
  c~bindAddress = self~value("LISTENADDRESS", "127.0.0.1")
  c~port = self~value("LISTENPORT", "")
  c~certificateFile = cfg~TLSCERT
  c~privateKeyFile = cfg~TLSKEY
  c~bridgeDirectory = self~bridgeDir
  c~accessLog = .false
  c~connectionWorkers = self~value("LISTENWORKERS", 16)
  c~maxPendingConnections = max(64, c~connectionWorkers)
  c~maxBodyBytes = .CmListener~BODY_LIMIT
  o = .directory~new
  o["workers"] = c~connectionWorkers
  o["holdSeconds"] = self~value("LISTENHOLD", 20)
  o["hosts"] = self~value("LISTENHOSTS", "")~space~makeArray(" ")
  o["origins"] = self~value("LISTENORIGINS", "")~space~makeArray(" ")
  jobs = .CmServiceQueue~new
  o["queue"] = jobs
  signal on syntax name notStarted
  .CmPeerAddress~install
  lacks = .CmServerParts~check
  if lacks \== "" then do
    problem = "SERVER_PARTS" lacks || "; this Cornerman was made for oorexx_https_server v0.4.5"
    return .false
  end
  .CmServerParts~install
  door = .CmHttpDoor~new(service, o)
  service~askSlots(max(1, c~connectionWorkers % 4))      /* dev36 (QA10) */
  if service~linked \== .nil then service~linked~net~places = max(1, c~connectionWorkers % 4)      /* dev41 (LB09) */
  if service~claude \== .nil then service~claude~net~places = max(1, c~connectionWorkers % 4)      /* dev39 (CL18) */
  server = .CmHttpsServer~new(c, self~value("WAITFIRST", 15), self~value("WAITIDLE", 60))
  server~interceptor(door, "beforeRequest", "afterResponse")
  running = server~start("serve")
  do i = 1 to 100
    if server~lifecycleState == "accepting" then do
      service~openLinks      /* dev38 */
      service~logLine("listener accepting address" c~bindAddress "port" server~actualPort "workers" c~connectionWorkers "hold" o["holdSeconds"])
      return .true
    end
    if running~completed then leave
    call SysSleep .1
  end
  problem = "NOT_LISTENING the port could not be opened"
  return .false
notStarted:
  e = condition("O")
  problem = "NOT_STARTED" e~message~string~translate(" ", "0a0d"x)
  return .false

::constant BODY_LIMIT 16777216       /* dev7's upload limit, 16 MiB */

::method port
  expose server
  if server == .nil then return 0
  return server~actualPort

::method stop
  /* LV05: no new connections; held subscriptions answer; then the rest.
     Called by the owner of the service, which goes on running the jobs    */
  expose server door running service jobs
  use strict arg seconds = 30
  if server == .nil then return .true
  door~stop
  x = service~mcpCloseSubscriptions
  server~stop
  x = time("R")
  do while (server~activeConnectionCount > 0 | service~outsideBusy > 0) & time("E") < seconds
    n = jobs~pump(.1)
    x = service~outsideTick              /* dev30: a call that ends now is still recorded */
  end
  service~closeLinks
  jobs~close
  done = server~drain(5)
  do i = 1 to 50
    if running~completed then leave
    call SysSleep .1
  end
  service~logLine("listener stopped drained" done "accept loop ended" running~completed)
  server~close
  return done & running~completed

::method pump
  /* run the workers' jobs on this activity, for up to the given seconds */
  expose jobs service lastTick
  use strict arg seconds
  numeric digits 20
  n = jobs~pump(seconds)
  x = service~outsideTick                /* dev30 (OU06): record the providers' answers */
  /* dev28 (SB10): the mailer's turn, on this activity, at most once in 2 seconds */
  if \var("LASTTICK") then lastTick = 0
  t = .DateTime~new~ticks
  if t - lastTick >= 2 then do
    lastTick = t
    x = service~mailTick
  end
  return n

::method stopFile class
  use strict arg cfg
  return cfg~ROOT || .File~separator || "listener.stop"

/* ------------------------------------------------------------------ */
::routine hostOnly
  /* a Host value without its port, in lower case */
  use strict arg h
  h = h~strip~lower
  if h~left(1) == "[" then return h~left(max(1, h~pos("]")))
  parse var h name ":" .
  return name

::routine payerWords
  use strict arg paidBy
  if paidBy == "linked account" then return "linked Claude organization"
  return "key"
