/* Browser.cls - pages: load HTML, styles and scripts, lay out, click, submit.
   Architecture: Tom Dyer. First version: Muse (Meta Muse), 22 Dec 2026.
   This version: Claude (Opus 5.6), 23 Dec 2026, lane cornerman-browser.
   One character cell stands for roughly 8x16 px.

   The browser has no network and no policy of its own. It is given a
   transport (the contract is in WebTransport.cls) and without one it works
   on local files and text only. The JavaScript engine is reached through its
   host seam; each class here says in jsHostMethods what a page may call.  */

::class RexxmasBrowser public
::method module_version class unguarded
  return "0.1-dev16"
::method module_lastChanged class unguarded
  return "2026-12-25"
::attribute lastStatus unguarded
::attribute lastRefused unguarded      /* why the last page was not fetched: the transport's code */
::attribute lastError unguarded
::attribute resourceBudget unguarded
::attribute transport get unguarded
::attribute scripts unguarded  /* run the page's JavaScript */
::attribute pageClockRate unguarded  /* ms of work for 1 ms of performance.now() */
::attribute scriptSeconds unguarded  /* for one load or one click; 0 = no limit */
::attribute scriptDepth unguarded  /* nested JavaScript calls; 0 = no limit */
::attribute localFiles unguarded  /* may open files of this computer */
::attribute held get unguarded  /* a form that waits for approval, or .nil */
::attribute notices get unguarded  /* what was refused or skipped on this page */
::attribute asked get unguarded  /* the questions that pages asked (confirm, prompt) and what was answered; the caller empties it */
::attribute profiles unguarded  /* a .ScriptProfiles, or .nil: the operator's */
::attribute noops get unguarded  /* what the profile put out of action on this page */
::attribute recorder unguarded  /* .nil, or who is asked and told about each script */
::method init unguarded
  expose width document engine rules alerts url baseUrl history securityManager transport held notices styles parts profile noops noopValue asked yesTo
  use strict arg width = 80, transport = (.OfflineTransport~new)
  self~scripts = 1
  self~profiles = .nil
  self~recorder = .nil
  profile = .nil
  noops = .array~new
  self~scriptSeconds = 10
  self~pageClockRate = 50
  self~scriptDepth = 200
  self~localFiles = 1
  held = .nil
  notices = .array~new
  styles = .directory~new
  parts = .directory~new
  document = .nil
  engine = .nil
  rules = .array~new
  alerts = .array~new
  asked = .array~new
  yesTo = .nil
  url = "about:blank"
  baseUrl = ""
  history = .array~new
  self~lastStatus = ""
  self~lastRefused = ""
  self~lastError = ""
  self~resourceBudget = .RexxmasBrowser~MOSTPARTS
  securityManager = .nil
::method userAgent class unguarded
  return .RexxmasBrowser~PRODUCT || "Browser/" || .RexxmasBrowser~module_version "(ooRexx)"
::constant PRODUCT "Rexxmas"         /* the name, in one place: it may change */
::method documentNode unguarded
  expose document
  return document
::method engineObject unguarded
  expose engine document
  if engine~identityHash == .nil~identityHash & document~identityHash \== .nil~identityHash then self~startEngine
  return engine
::method securityManagerObject unguarded
  expose securityManager
  return securityManager
::method setSecurityPolicy unguarded
  /* Host/Cornerman policy: pass a JSSecurityManager, or .nil to
     remove. Applies to the current page engine and future loads. */
  expose engine securityManager
  use arg manager = .nil
  securityManager = manager
  if engine~identityHash \== .nil~identityHash then engine~setSecurityManager(manager)
  return self
::method jsLog unguarded
  expose engine
  signal on syntax name noLog
  text = engine~eval("window.__rexxmasLog ? window.__rexxmasLog.join('\\n') : ''")~string
  return text~makeArray("0a"x)
  noLog:
  return .array~new
::method alertsList unguarded
  expose alerts
  return alerts
/* A page's question (confirm, prompt). Nobody is at the screen, so the answer
   is no, and the caller is told. The caller may say beforehand, for one
   question and by its exact words, that the answer is yes: answerYes(text).
   answerYes(.nil) takes that back. */
::method answerYes unguarded
  expose yesTo
  use strict arg text
  yesTo = text
  return self
::method question unguarded
  expose asked yesTo
  use strict arg kind, text
  q = .directory~new
  q["kind"] = kind
  q["text"] = text
  q["answer"] = "no"
  if kind == "confirm", yesTo~identityHash \== .nil~identityHash then if yesTo == text then do
    q["answer"] = "yes"
    yesTo = .nil                              /* once */
  end
  if asked~items < 20 then asked~append(q)
  return q["answer"] == "yes"
::method addAlert unguarded
  expose alerts
  use strict arg text
  alerts~append(text)
  return .nil
::method viewportWidth unguarded
  expose width
  return width

::method currentURL unguarded
  expose url
  return url
::method urlValue unguarded
  expose url
  return url
::method baseUrlValue unguarded
  expose baseUrl
  return baseUrl
::method loadURL unguarded
  use strict arg target, runScripts = 1
  self~startPage
  return self~showAnswer(self~ask(target, "PAGE", ""), target, runScripts)
/* A page that is empty without its scripts is read again with more of them;
   the page itself is not asked for again. */
::method readAgainWhenThin private unguarded
  expose profile noops
  use strict arg html, runScripts, address
  if profile~identityHash == .nil~identityHash then return
  if noops~items = 0 | profile~thin~identityHash == .nil~identityHash | self~lastError \== "" then return
  words = self~render(0)~words
  if words >= profile~FEWWORDS then return
  was = profile~name
  other = profile~thin
  if other~isA(.ScriptProfile) then how = "with the profile" other~name
  else how = "with all its scripts"
  given = self~profiles
  self~profiles = .OneProfile~new(other)
  self~loadHTML(html, runScripts, address)
  self~profiles = given
  self~notice("under the profile" was "the page had only" words "words; it was read again" how)
::method startPage private unguarded
  expose transport held notices
  held = .nil
  notices = .array~new
  self~lastRefused = ""
  self~lastError = ""
  transport~pageStarted
::method ask private unguarded
  expose transport
  use strict arg target, purpose, initiator, method = "GET", body = ""
  request = .directory~new
  request["url"] = target
  request["purpose"] = purpose
  request["initiator"] = initiator
  request["method"] = method
  request["body"] = body
  return transport~fetch(request)
::method partRequest private unguarded
  expose baseUrl
  use strict arg address
  request = .directory~new
  request["url"] = address
  request["purpose"] = "PART"
  request["initiator"] = baseUrl
  return request
::method part private unguarded
  /* a style sheet or script of the page: fetched ahead, or now */
  expose transport parts
  use strict arg address
  if \parts~hasIndex(address) then parts[address] = transport~fetch(self~partRequest(address))
  return parts[address]
::method fetchAhead private unguarded
  /* what the page names itself, all at once. It is used later in the page's
     own order, so scripts run in turn as they always did. */
  expose document transport parts baseUrl width profile
  use strict arg withScripts
  parts = .directory~new
  wanted = .array~new
  scripts = .array~new
  do el over document~descendants
    if el~tagNameValue == "link" then do
      if wordpos("stylesheet", lower(el~getAttributeValue("rel"))) = 0 | el~getAttributeValue("href") == "" then iterate
      if \.CSSParser~mediaMatches(el~getAttributeValue("media"), width * 8) then iterate
      self~wantOnce(wanted, .WebUrl~resolve(baseUrl, el~getAttributeValue("href")))
    end
    else if withScripts & el~tagNameValue == "script" then ,
      if el~getAttributeValue("src") \== "" then scripts~append(.WebUrl~resolve(baseUrl, el~getAttributeValue("src")))
  end
  do address over scripts
    if profile~identityHash \== .nil~identityHash then if profile~verdict(address, "")~identityHash \== .nil~identityHash then iterate
    self~wantOnce(wanted, address)
  end
  if wanted~items < 2 | \transport~hasMethod("fetchAll") then return
  requests = .array~new
  do address over wanted
    if requests~items >= self~resourceBudget then leave
    requests~append(self~partRequest(address))
  end
  answers = transport~fetchAll(requests)
  do i = 1 to requests~items
    parts[requests[i]["url"]] = answers[i]
  end
::method wantOnce private unguarded
  use strict arg list, address
  if \list~hasItem(address) then list~append(address)
/* the name that this page's own host was given */
::method nameHere unguarded
  expose transport baseUrl
  if \transport~hasMethod("nameFor") then return .RexxmasBrowser~userAgent
  return transport~nameFor(.WebUrl~parseURL(baseUrl)["host"])
/* the profile of this page's host; without scripts there is nothing to do */
::method chooseProfile private unguarded
  expose profile noops noopValue baseUrl
  use strict arg withScripts
  profile = .nil
  noopValue = .nil
  noops = .array~new
  if \withScripts | self~profiles~identityHash == .nil~identityHash then return
  parts = .WebUrl~parseURL(baseUrl)
  host = "localhost"
  if parts~identityHash \== .nil~identityHash then if parts~hasIndex("host") then if parts["host"] \== "" then host = parts["host"]
  profile = self~profiles~forHost(host)
/* 1 when the profile leaves no script of this page */
::method everyScriptOut private unguarded
  expose profile document noops baseUrl
  if profile~identityHash == .nil~identityHash then return 0
  out = .array~new
  do el over document~getElementsNamed("script")
    src = el~getAttributeValue("src")
    if src \== "" then address = .WebUrl~resolve(baseUrl, src)
    else address = ""
    code = el~textContentValue
    if address == "" then if code~strip == "" | \self~isProgram(el) then iterate
    if profile~verdict(address, code)~identityHash == .nil~identityHash then return 0
    out~append(self~nameOfScript(address, code))
  end
  if out~items = 0 then return 0
  noops = out
  self~notice("profile" profile~name || ": none of the page's" out~items "scripts was run")
  return 1
::method isProgram private unguarded
  use strict arg el
  parse value lower(strip(el~getAttributeValue("type"))) with kind ";"
  return kind == "" | kind == "module" | wordpos(kind, .RexxmasBrowser~SCRIPTTYPES) > 0
::method nameOfScript private unguarded
  use strict arg address, code
  if address \== "" then return address
  return "in the page:" .DOMUtil~cut(code~translate(" ", xrange("00"x, "1f"x))~space, 60)
::method armProfile private unguarded
  expose profile engine
  if profile~identityHash == .nil~identityHash then return
  do n over profile~absent
    engine~interpreter~declareGlobal(n, self~noopValue, 1)
  end
  if profile~browserNames~items + profile~onceNames~items > 0 then do
    /* the names are letters, digits, _ $ and . only: ScriptProfile looked */
    set = engine~eval("(function (noop) { return " || .ScriptProfile~onceSource || "(globalThis, '" || profile~onceNames~toString("L", " ") || "'.split(' '), '" || profile~browserNames~toString("L", " ") || "'.split(' '), noop); })")
    left = engine~callJS(set, .nil, .array~of(self~noopValue))~string
    if left \== "" then self~notice("the profile cannot replace" left)
  end
  if profile~codeNames~items > 0 then engine~interpreter~setStandIns(profile~codeNames, self~noopValue)
::method noopValue private unguarded
  expose noopValue engine
  if noopValue~identityHash == .nil~identityHash then noopValue = engine~eval(.ScriptProfile~noopSource)
  return noopValue
/* 1 when this script is out of action. address "": written in the page. */
::method outOfAction private unguarded
  expose profile noops engine
  use strict arg n, address, code
  names = .nil
  if self~recorder~identityHash \== .nil~identityHash then names = self~recorder~verdict(n, address, code)
  if names~identityHash == .nil~identityHash then if profile~identityHash \== .nil~identityHash then names = profile~verdict(address, code)
  if names~identityHash == .nil~identityHash then return 0
  noops~append(self~nameOfScript(address, code))
  do name over names~makeArray(" ")
    if name == "" then iterate
    if engine~interpreter~globalNames~hasIndex(name) then iterate
    engine~interpreter~declareGlobal(name, self~noopValue, 1)
  end
  return 1
::method notice unguarded
  expose notices
  use strict arg text
  /* every script that was cut off says so; "the page's scripts were stopped" says it for all */
  if text~pos("SecurityManager") > 0 then if text~pos("time budget of") > 0 then return self
  if notices~hasItem(text) then return self            /* once is enough */
  if notices~items < 50 then notices~append(text)
  return self
::method problemPage private unguarded
  use strict arg target, why
  return self~loadHTML("<html><head><title>Cannot load</title></head><body><h1>Cannot load</h1><p>" || ,
    .HTMLSerializer~escape(target) || "</p><p>" || .HTMLSerializer~escape(why) || "</p></body></html>", 0, target)
::method showAnswer private unguarded
  use strict arg fetched, target, runScripts = 1, hop = 0
  self~lastStatus = "HTTP" fetched["status"] length(fetched["body"]) "bytes" fetched["error"]
  self~lastRefused = fetched["refused"]
  self~lastError = fetched["error"]
  if fetched["error"] \== "" then return self~problemPage(target, fetched["error"])
  type = ""
  if fetched["headers"]~hasIndex("content-type") then type = fetched["headers"]["content-type"]~lower
  parse var type type ";" .
  type = type~strip
  select
    when type == "" | type == "text/html" | type == "application/xhtml+xml" then do
      self~loadHTML(fetched["body"], runScripts, fetched["url"])
      self~readAgainWhenThin(fetched["body"], runScripts, fetched["url"])
      self~followRefresh(fetched["url"], runScripts, hop)
      return self
    end
    when type~left(5) == "text/" | type~pos("json") > 0 | type~pos("xml") > 0 then ,
      return self~loadHTML("<html><head><title></title></head><body><pre>" || .HTMLSerializer~escape(fetched["body"]) || "</pre></body></html>", 0, fetched["url"])
    otherwise do
      self~lastError = "not a page:" type
      return self~problemPage(fetched["url"], "This is not a page:" type || "," fetched["body"]~length "bytes. It was not kept.")
    end
  end
::method followRefresh private unguarded
  /* <meta http-equiv=refresh> that asks for another page within 5 seconds is
     followed, once. What is not followed is said in a notice. */
  expose document baseUrl
  use strict arg address, runScripts, hop
  scripted = runScripts & self~scripts
  do el over document~getElementsNamed("meta")
    if lower(strip(el~getAttributeValue("http-equiv"))) \== "refresh" then iterate
    /* what a browser with scripts does not read is not obeyed */
    node = el~outerParent
    hidden = 0
    do while node~identityHash \== .nil~identityHash
      if node~nodeType = 1 then do
        if node~tagNameValue == "template" then hidden = 1
        if node~tagNameValue == "noscript" & scripted then hidden = 1
      end
      node = node~outerParent
    end
    if hidden then iterate
    content = el~getAttributeValue("content")~changeStr(",", ";")
    parse var content delay ";" rest
    delay = strip(delay)
    if \datatype(delay, "N") then iterate
    if delay < 0 then iterate
    rest = strip(rest)
    if lower(left(rest, 3)) == "url" then do
      after = strip(substr(rest, 4))
      if left(after, 1) == "=" then rest = strip(substr(after, 2))
    end
    quote = left(rest, 1)
    if quote == "'" | quote == '"' then parse var rest (quote) rest (quote)
    if rest == "" then return              /* only reads itself again */
    to = .WebUrl~resolve(baseUrl, rest)
    if to == address then return
    said = .DOMUtil~cut(to, 200)
    select
      when delay > 5 then self~notice("the page asks to go to" said "after" delay "seconds; it was not followed")
      when hop > 0 then self~notice("the page asks to go on again, to" said || "; only one such step is followed")
      when wordpos(lower(left(to, to~pos(":"))), "http: https:") = 0 then self~notice("not followed: the page's refresh to" said)
      otherwise do
        next = self~ask(to, "PAGE", baseUrl)
        if next["error"] \== "" then self~notice("the page asked to go to" said || "; not followed:" next["error"])
        else do
          self~notice("the page asked to go on to" said "and was followed")
          self~showAnswer(next, to, runScripts, hop + 1)
        end
      end
    end
    return
  end
/* The end of this browser. A program must say it: a script that waits for something
   (await, a generator) has a thread, and with that the process does not end. */
::method close unguarded
  expose engine
  if engine~identityHash \== .nil~identityHash then engine~dispose
  engine = .nil
::method loadHTML unguarded
  expose newParts document engine rules alerts width url baseUrl securityManager transport styles prepared styleSources workLeft
  workLeft = 0
  newParts = .array~new
  self~added = 0
  self~heldParts = .array~new
  self~holding = 0
  self~leftOut = 0
  self~scriptNumber = 0
  drop styleSources                        /* read again: which rules are kept depends on the page */
  use strict arg html, runScripts = 1, base = ""
  self~lap("")
  self~readBefore = .JSInterpreter~readMillis
  baseUrl = base
  if base \== "" then url = base
  styles = .directory~new
  if engine~identityHash \== .nil~identityHash then engine~dispose
  engine = .nil
  .Rexxmas~heapRoom("engine", self~heapRoomSize)         /* once: reading a page makes many small things */
  document = .HTMLParser~parse(html)
  parse value html~left(2000) with "<!" kind name ">"
  if kind~caselessEquals("doctype") then document~setKindOfPage(name~word(1)~lower)
  if html~caselessPos("shadowrootmode") > 0 then self~attachShadows(document)
  self~lap("page read")
  /* with scripts, what noscript holds is text and nothing of it counts;
     without them it is part of the page */
  self~chooseProfile(runScripts & self~scripts)
  every = runScripts & self~scripts & self~everyScriptOut
  if every then runScripts = 0            /* then it is a page without scripts */
  document~scripting = runScripts & self~scripts
  if document~scripting then do el over document~getElementsNamed("noscript")
    inner = el~innerHTMLValue
    el~childNodesList~empty
    el~appendChild(.DOMText~new(inner, document))
  end
  if securityManager~identityHash == .nil~identityHash then do
    securityManager = .JSSecurityManager~new
    loopLimit = value("REXXMAS_LOOP_LIMIT", , "ENVIRONMENT")
    if datatype(loopLimit, "W"), loopLimit > 0 then securityManager~setLoopLimit(loopLimit)
    callLimit = value("REXXMAS_TOTAL_CALL_LIMIT", , "ENVIRONMENT")
    if datatype(callLimit, "W"), callLimit > 0 then securityManager~setTotalCallLimit(callLimit)
  end
  alerts = .array~new
  window = .DOMWindow~new(self, document)
  document~window = window
  prepared = \(runScripts & self~scripts)
  if prepared then do
    /* No script will run: no engine is made for it, and what only a script or a
       drawing would use goes (Tom Dyer, 24 Dec 2026: prepare such pages) */
    self~armLimits
    self~prepare
    self~resourceBudget = .RexxmasBrowser~MOSTPARTS
    self~fetchAhead(0)
    self~collectStyles
    self~restyle
    return self
  end
  self~startEngine
  self~armProfile
  self~lap("engine made")
  self~resourceBudget = .RexxmasBrowser~MOSTPARTS
  self~fetchAhead(1)
  self~lap("fetched")
  self~collectStyles
  self~lap("styles read")
  sent = self~wordsInBody
  self~holding = sent >= .RexxmasBrowser~READABLE
  /* much script makes many objects: with little free memory two thirds of the time went into clearing up */
  if self~scriptBytes > 500000 then .Rexxmas~heapRoom("large", self~heapRoomSize * 2)
  self~runScripts
  self~lap("scripts")
  event = .DOMEvent~new("DOMContentLoaded", 1, 0)
  document~dispatchEventObject(event)
  self~scriptErrors(event~handlerErrors)
  self~settle("dispatchLoad", window)
  self~settleEngine
  self~lap("events and timers")
  if securityManager~stopped then self~notice("the page's scripts were stopped after" self~scriptSeconds "seconds")
  if document~takeSubmit~identityHash \== .nil~identityHash then ,
    self~notice("a script wanted to send a form while the page loaded; that was not done")
  if self~heldParts~items > 0 then self~notice("waiting until something is done on this page:" self~heldParts~items "script" || word("s", 1 + (self~heldParts~items = 1)) "that its scripts added")
  if sent >= 50 then if self~wordsInBody < 5 then do
    self~loadHTML(html, 0, base)
    self~notice("the page's scripts took away its" sent "words; this is the page as it was sent")
    return self
  end
  self~restyle
  return self
::method scriptBytes private unguarded
  expose document parts baseUrl
  n = 0
  do el over document~getElementsNamed("script")
    if \el~hasAttributeValue("src") then iterate
    address = .WebUrl~resolve(baseUrl, el~getAttributeValue("src"))
    if parts~hasIndex(address) then if parts[address]["body"]~isA(.String) then n = n + parts[address]["body"]~length
  end
  return n
::method wordsInBody private unguarded
  expose document
  n = 0
  todo = .array~of(document~bodyNode)
  do while todo~items > 0
    node = todo~remove(todo~items)
    if node~identityHash == .nil~identityHash then iterate
    if node~nodeType = 3 then n = n + node~dataValue~words
    else if node~nodeType = 1 then do
      if wordpos(node~tagNameValue, "script style noscript template") > 0 then iterate
      do c over node~childNodesList; todo~append(c); end
      if node~shadow~identityHash \== .nil~identityHash then do c over node~shadow~childNodesList; todo~append(c); end
    end
  end
  return n
/* the page's JavaScript engine; for a prepared page only when a program asks for it */
::method startEngine private unguarded
  expose document engine baseUrl securityManager
  .Rexxmas~heapRoom("engine", self~heapRoomSize)
  engine = .Rexxmas~new
  engine~setPageClockRate(self~pageClockRate)
  engine~setOutput(.array~new)          /* console text goes to jsLog, not to the screen */
  engine~setFilesystemModules(0)
  self~armLimits
  engine~setSecurityManager(securityManager)
  window = document~window
  engine~registerHost("document", document)
  engine~registerHost("window", window)
  engine~setGlobalDelegate(engine~wrapHost(window))
  engine~registerFetcher(.PageFetcher~new(self))
  engine~setModuleResolver(.ModuleResolver~new(self))
  engine~run(.DOMPrelude~source)
  engine~setTasksWait(1)
  engine~interpreter~failedTasks = self
  engine~interpreter~pageAddress = baseUrl
  .Rexxmas~heapRoom("scripts", self~heapRoomSize)
  document~jsWrapper~setProto(.DOMUtil~protoOf("HTMLDocument"))
  window~jsWrapper~setProto(.DOMUtil~protoOf("Window"))
  /* engine v0.4 event loop: surface timers/Promise/fetch on window */
  engine~run("window.setTimeout = setTimeout; window.setInterval = setInterval;" || ,
    "window.clearTimeout = clearTimeout; window.clearInterval = clearInterval;" || ,
    "window.reportError = reportError = function(e) { setTimeout(function() { throw e; }, 0); };" || ,
    "window.queueMicrotask = queueMicrotask; window.Promise = Promise;" || ,
    "window.URL = URL; window.Headers = Headers; window.Request = Request;" || ,
    "window.Response = Response; window.AbortController = AbortController;" || ,
    "window.EventTarget = EventTarget; window.FormData = FormData;" || ,
    "window.postMessage = function(data, to) {" || ,
    "  to = to && typeof to === 'object' ? to.targetOrigin : to;" || ,
    "  if (to !== undefined && to !== '*' && to !== '/' && to !== location.origin) return;" || ,
    "  data = structuredClone(data); var from = location.origin;" || ,
    "  setTimeout(function() { var e = new Event('message'); e.data = data; e.origin = from; e.source = window; window.dispatchEvent(e); }, 0); };" || ,
    "window.fetch = (function(orig, base) { return function(u, init) {" || ,
    "  if (!(u instanceof Request)) try { u = new URL(String(u), base).href; } catch (e) {}" || ,
    "  return orig(u, init); }; })(fetch, " || ,
    "'" || changestr("'", changestr("\", baseUrl, "\\"), "\'") || "');" || ,
    "fetch = window.fetch;" || ,
    "window.__rexxmasLog = [];" || ,
    "['log','info','warn','error','debug'].forEach(function(k) { var orig = console[k]; console[k] = function() { window.__rexxmasLog.push(k + ': ' + Array.prototype.join.call(arguments, ' ')); if (orig) orig.apply(console, arguments); }; });" || ,
    "window.addEventListener('error', function(e) { window.__rexxmasLog.push('error: ' + e.message); });")
/* <x-menu><template shadowrootmode="open">...: what the template holds is what
   is drawn of x-menu; its own children stand where the slots are */
::method attachShadows private unguarded
  use strict arg top
  if .HTMLParser~attachShadows(top)~items > 0 then top~hasShadows = 1
/* A shadow has its own style sheets; those of the page do not reach into it. */
::method styleShadows private unguarded
  expose document
  do host over document~shadowHostList
    dummy = .CSSSelector~within(host)
    signal on any name failed
    do c over host~shadow~childNodesList
      if c~nodeType = 1 then .CSSCascade~computeTree(c, host~shadowRules, host~computed)
    end
  end
  dummy = .CSSSelector~within(.nil)
  return
  failed:
  dummy = .CSSSelector~within(.nil)
  raise propagate
/* before anything is styled: what a shadow's sheets say of its host counts there */
::method readShadowRules private unguarded
  expose document width
  sheets = .stringTable~new
  do host over document~shadowHostList
    text = ""
    do el over host~shadow~descendants
      if el~tagNameValue == "style" then text = text || self~styleText(el) || "0a"x
    end
    text = text || self~adoptedText(host~shadow)
    if \sheets~hasIndex(text) then sheets[text] = .CSSRuleIndex~new(.CSSCascade~forDrawing(.CSSParser~parseStylesheet(text, width * 8, 0)))
    host~setShadowRules(sheets[text])
  end
/* a page whose scripts are all out of action, as text to be read */
::method prepare private unguarded
  expose document
  gone = .array~new
  do el over document~descendants
    tag = el~tagNameValue
    if tag == "script" | tag == "template" then gone~append(el)
    else if tag == "svg" then if el~textContentValue~strip == "" then el~childNodesList~empty
  end
  do el over gone
    up = el~parentNode
    if up~identityHash \== .nil~identityHash then up~takeOut(el)
  end
/* Megabytes of free memory asked for before an engine is made and again
   before the first scripts run; REXXMAS_HEAP_ROOM_MB=0 on a small machine. */
::method heapRoomSize private unguarded
  room = value("REXXMAS_HEAP_ROOM_MB", , "ENVIRONMENT")
  if datatype(room, "W") then return max(room, 0)
  return 192
::method armLimits private unguarded
  /* each load and each click has its own script budget */
  expose securityManager
  securityManager~setTimeLimit(self~scriptSeconds)
  securityManager~setDepthLimit(self~scriptDepth)
  securityManager~resetCounts
::method settleEngine private unguarded
  expose engine
  if engine~identityHash \== .nil~identityHash then self~settle("runWaiting", self)
/* What waits (timers, messages) runs until four fifths of the script time are used, and
   the rest with the next step. Cut off in the middle by the limit, a page's program is
   often of no use afterwards. A page that left work before gets less time for it. */
::method runWaiting unguarded
  expose engine workLeft
  if \var("workLeft") then workLeft = 0
  share = .8
  if workLeft then share = .3
  before = workLeft
  do 10 while self~runNewParts; end            /* a script's answer comes before a timer's turn, mostly */
  workLeft = engine~drainEventLoopUntil(self~scriptSeconds * share, self~PAGETIME)
  do 40                                      /* what they made may be elements of the page's own, or more scripts */
    n = self~upgradeElements
    if \self~runNewParts & n = 0 then leave
    workLeft = engine~drainEventLoopUntil(self~scriptSeconds * share, self~PAGETIME)
  end
  if self~leftOut > 0 then self~notice(self~leftOut "scripts or style sheets were not fetched: the page has more of them than are fetched here")
  self~tellRejections
  if workLeft & \before then self~notice("the page's scripts had more to do; that goes on with the next step on this page")
/* Where the time of a page goes: milliseconds for each stage since the browser was
   made, in a table (page read, engine made, fetched, styles read, scripts, events
   and timers, styles applied, laid out; scripts read is part of the others). */
::method lap unguarded
  expose lapAt laps
  use strict arg name
  now = .DateTime~new
  if \var("laps") then laps = .table~new
  if name \== "" then if var("lapAt") then do
    took = (now - lapAt)~totalSeconds * 1000 % 1
    if laps~hasIndex(name) then took = took + laps[name]
    laps[name] = took
  end
  lapAt = now
::method laps unguarded
  expose laps
  if \var("laps") then laps = .table~new
  laps["scripts read"] = .JSInterpreter~readMillis - self~readBefore
  return laps
::attribute readBefore unguarded
::method scriptsOver unguarded
  expose securityManager
  if \var("securityManager") then return 0
  if securityManager~identityHash == .nil~identityHash then return 0
  return securityManager~stopped
/* Elements that a script has a class for (customElements.define) and that are in
   the page now: each is made one of its class and told that it is in the page.
   Answers how many it did something for. */
::method upgradeElements private unguarded
  expose engine document securityManager
  if engine~identityHash == .nil~identityHash then return 0
  if \document~usesCustom then return 0
  if securityManager~stopped then return 0
  signal on syntax name failed
  n = engine~eval("__rexxmasUpgrade()")~string
  if datatype(n, "W") then return n
  return 0
  failed:
  self~notice("a script failed:" self~reason(condition("O")))
  return 0
::method settle private unguarded
  /* a script that fails, or meets its limit, does not end the browser */
  use strict arg message, target
  signal on syntax name stopped
  target~sendWith(message, .array~new)       /* the browser has a method send of its own */
  return
  stopped:
  self~notice("a script stopped:" self~reason(condition("O")))
  return
::method reason private unguarded
  use strict arg cond
  if cond["ADDITIONAL"]~isA(.Array) then if cond["ADDITIONAL"]~items > 0 then if cond["ADDITIONAL"][1]~isA(.JSValue) then return .DOMUtil~cut(.JSConvert~inspect(cond["ADDITIONAL"][1]), 300)
  return .DOMUtil~cut(cond["MESSAGE"]~string, 300)
::method loadFile unguarded
  use strict arg path, runScripts = 1
  if \self~localFiles then return self~problemPage(path, "This session may not open files of this computer.")
  self~startPage
  stream = .stream~new(path)
  if stream~query("exists") == "" then do
    self~lastStatus = "file not found:" path
    return self~problemPage(path, "File not found.")
  end
  stream~open("read")
  html = stream~charin(, stream~chars)
  stream~close
  self~lastStatus = "file" length(html) "bytes"
  return self~loadHTML(html, runScripts, path)
/* the text of a <style>, or of its sheet when a script has changed that (style.sheet.insertRule) */
::method styleText private unguarded
  expose document
  use strict arg el
  text = el~textContentValue
  if \document~usesSheets then return text
  sheet = el~jsWrapper~jsGetOwn("__rexxmasSheet")
  if \sheet~isA(.JSObject) then return text
  if .DOMUtil~text(el~jsWrapper~jsGetOwn("__rexxmasBase"), "") \== text then return text
  return self~sheetText(sheet)
/* the same for a <link>: what its address gave, or what a script made of that */
::method linkText private unguarded
  expose document
  use strict arg el, text
  if \document~usesSheets then return text
  sheet = el~jsWrapper~jsGetOwn("__rexxmasSheet")
  if \sheet~isA(.JSObject) then return text
  if .DOMUtil~text(el~jsWrapper~jsGetOwn("__rexxmasBase"), "") \== el~getAttributeValue("href") then return text
  return self~sheetText(sheet)
/* link.sheet: the text of a style sheet that has come, or .nil */
::method sheetOf unguarded
  expose styles baseUrl
  use strict arg el
  if wordpos("stylesheet", lower(el~getAttributeValue("rel"))) = 0 then return .nil
  href = .WebUrl~resolve(baseUrl, el~getAttributeValue("href"))
  if \styles~hasIndex(href) | el~hasAttributeValue("data-rexxmas-unfetched") then return .nil
  return styles[href]
/* the sheets that a script gave to the page or to one shadow tree (adoptedStyleSheets) */
::method adoptedText private unguarded
  expose document
  use strict arg root
  if \document~usesSheets then return ""
  list = root~jsWrapper~jsGetOwn("__rexxmasAdopted")
  if \list~isA(.JSArray) then return ""
  out = .MutableBuffer~new
  do sheet over list~getElems
    if sheet~isA(.JSObject) then out~append(self~sheetText(sheet), "0a"x)
  end
  return out~string
/* Only plain properties are read here: none of the page's code runs */
::method sheetText private unguarded
  use strict arg sheet
  if .DOMUtil~yes(sheet~jsGetOwn("__rexxmasOff")) then return ""
  rules = sheet~jsGetOwn("__rexxmasRules")
  if rules~isA(.JSArray) then do
    out = .MutableBuffer~new
    do r over rules~getElems
      if r~isA(.JSObject) then out~append(self~plainText(r~jsGetOwn("cssText")), "0a"x)
    end
    text = out~string
  end
  else text = self~plainText(sheet~jsGetOwn("__rexxmasText"))
  media = self~plainText(sheet~jsGetOwn("__rexxmasMedia"))
  if media \== "" then text = "@media" media "{" || text || "}"
  return text
::method plainText private unguarded       /* a JavaScript string as it is; anything else is nothing */
  use strict arg value
  if \value~isA(.JSValue) & \value~isA(.String) then return ""
  if value~isA(.JSObject) then return ""
  return .DOMUtil~text(value, "")
::method collectStyles unguarded
  /* the page's rules; read again only when its style sheets have changed */
  expose document rules ruleIndex width baseUrl styles styleSources prepared
  sources = .array~new
  missed = .stringTable~new                /* why -> the addresses, for one notice each */
  do el over document~descendants
    if el~tagNameValue = "style" then sources~append(self~styleText(el))
    else if el~tagNameValue = "link" then do
      if wordpos("stylesheet", lower(el~getAttributeValue("rel"))) = 0 | el~getAttributeValue("href") == "" then iterate
      if \.CSSParser~mediaMatches(el~getAttributeValue("media"), width * 8) then iterate
      href = .WebUrl~resolve(baseUrl, el~getAttributeValue("href"))
      if \styles~hasIndex(href) then do
        if self~resourceBudget <= 0 then iterate
        self~resourceBudget = self~resourceBudget - 1
        fetched = self~part(href)
        ok = fetched["error"] == "" & fetched["status"] >= 200 & fetched["status"] < 300
        if ok then styles[href] = fetched["body"]
        else do
          styles[href] = ""
          el~setAttributeValue("data-rexxmas-unfetched", href || " (" || fetched["error"] || ")")
          why = fetched["error"]
          if why == "" then why = "status" fetched["status"]
          if \missed~hasIndex(why) then missed[why] = .array~new
          missed[why]~append(href)
        end
      end
      if el~hasAttributeValue("disabled") then iterate
      sources~append(self~linkText(el, styles[href]))
    end
  end
  adopted = self~adoptedText(document)
  if adopted \== "" then sources~append(adopted)
  do why over missed~allIndexes~sort
    if missed[why]~items = 1 then self~notice("a style sheet did not load:" .DOMUtil~cut(missed[why][1], 200) why)
    else self~notice(missed[why]~items "style sheets did not load:" why)
  end
  same = var("styleSources")
  if same then same = sources~items = styleSources~items
  if same then do i = 1 to sources~items
    if sources[i] \== styleSources[i] then do
      same = 0
      leave
    end
  end
  if same then return rules
  styleSources = sources
  /* another page of this program with the same sheets and blocks? */
  before = .StyleSets~find(sources, width, prepared)
  if before~identityHash \== .nil~identityHash then do
    rules = before[1]
    ruleIndex = before[2]
    return rules
  end
  rules = .array~new
  order = 0
  do text over sources
    do r over .CSSParser~parseStylesheet(text, width * 8, order)
      rules~append(r)
      order = r["order"] + 1
    end
  end
  if prepared then rules = .CSSCascade~forDrawing(rules)
  ruleIndex = .CSSRuleIndex~new(rules)
  .StyleSets~keep(sources, width, prepared, rules, ruleIndex)
  return rules
::method runScripts unguarded
  expose document engine baseUrl securityManager noops profile
  number = 0
  /* a module and a script with defer wait until the page is read: after the others */
  now = .array~new
  later = .array~new
  do el over document~getElementsNamed("script")
    if lower(strip(el~getAttributeValue("type"))) == "module" then later~append(el)
    else if el~hasAttributeValue("defer") & el~hasAttributeValue("src") then later~append(el)
    else now~append(el)
  end
  do el over now~~appendAll(later)
    if el~tagNameValue = "script" then do
      if securityManager~stopped then leave      /* reading more is for nothing */
      src = el~getAttributeValue("src")
      kind = self~scriptKind(el)
      if kind == "" then iterate
      isModule = kind == "module"
      if src \== "" then do
        href = .WebUrl~resolve(baseUrl, src)
        number = number + 1
        if self~outOfAction(number, href, "") then iterate
        if self~resourceBudget <= 0 then do
          self~leftOut = self~leftOut + 1
          iterate
        end
        self~resourceBudget = self~resourceBudget - 1
        fetched = self~part(href)
        if length(fetched["body"]) > .RexxmasBrowser~MOSTSCRIPT then self~tooLarge(el, fetched["body"])
        else if fetched["error"] == "", fetched["status"] >= 200, fetched["status"] < 300 then do
          self~telling("before", number, href, fetched["body"])
          if isModule then do
            outcome = self~moduleSafely(fetched["body"], href)
          end
          else do
            document~currentScript = el
            outcome = engine~runSafe(fetched["body"])
            document~currentScript = .nil
          end
          self~telling("after", number, href, fetched["body"])
          self~upgradeElements
          if outcome["status"] \== "ok" then ,
            self~scriptFailed(el, outcome)
        end
        else el~setAttributeValue("data-rexxmas-unfetched", href || " (" || fetched["error"] || ")")
      end
      else do
        code = el~textContentValue
        number = number + 1
        if self~outOfAction(number, "", code) then iterate
        if length(code) > .RexxmasBrowser~MOSTSCRIPT then self~tooLarge(el, code)
        else if strip(code) \== "" then do
          self~telling("before", number, "", code)
          if isModule then do
            /* each is a module of its own, though all have the address of the page */
            parse var baseUrl address "#"
            outcome = self~moduleSafely(code, address || "#inline-" || number)
          end
          else do
            document~currentScript = el
            outcome = engine~runSafe(code)
            document~currentScript = .nil
          end
          self~telling("after", number, "", code)
          self~upgradeElements
          if outcome["status"] \== "ok" then ,
            self~scriptFailed(el, outcome)
        end
      end
    end
  end
  self~scriptNumber = number
  if noops~items > 0 & self~recorder~identityHash == .nil~identityHash then self~notice("profile" profile~name || ":" noops~items "of" number "scripts were not run")
  return self
/* module, classic, or "" for what is not to run: data, a template, a script for old browsers */
::method scriptKind private unguarded
  use strict arg el
  kind = lower(strip(el~getAttributeValue("type")))
  if kind == "module" then return kind
  parse var kind kind ";"
  if kind \== "" & wordpos(kind, .RexxmasBrowser~SCRIPTTYPES) = 0 then return ""
  if el~hasAttributeValue("nomodule") then return ""
  return "classic"
/* SCRIPTS THAT A SCRIPT ADDS. Many sites bring the rest of their program in this way. They
   come by the same way and under the same rules as the page's own scripts (site list,
   profile, size, number of requests), MOSTADDED of them for a page. */
::constant MOSTADDED 24
::constant MOSTPARTS 40                /* scripts and style sheets of the page itself */
::attribute scriptNumber unguarded
::attribute leftOut unguarded         /* scripts of the page beyond the number that is fetched */
::attribute added unguarded
/* A page that can be read as it was sent (READABLE words) gains nothing for a reader from what
   its scripts add, and Wikipedia took twice the time for it. There they wait until something is
   done on the page (a click, a word typed), and run before that. */
::constant READABLE 200
::attribute heldParts unguarded
::attribute holding unguarded
::method catchUp private unguarded
  expose newParts
  if \self~holding then return
  self~holding = 0
  if self~heldParts~items = 0 then return
  self~armLimits
  newParts = self~heldParts~~appendAll(newParts)
  self~heldParts = .array~new
  self~settleEngine
/* an address that a script gives to the page it is on: the same site only, and nothing is fetched */
::method showAddress unguarded
  expose url baseUrl
  use strict arg address
  address = .WebUrl~resolve(baseUrl, .DOMUtil~text(address, "undefined", "null"))
  if \.WebUrl~sameOrigin(url, address) then return 0
  if baseUrl == url then baseUrl = address
  url = address
  return 1
::method takeMade unguarded
  expose newParts
  use strict arg el
  if el~tagNameValue == "link" then do
    if wordpos("stylesheet", lower(el~getAttributeValue("rel"))) = 0 | el~getAttributeValue("href") == "" then return
    newParts~append(el)
    return
  end
  if self~scriptKind(el) == "" then return
  if el~getAttributeValue("src") \== "" | self~scriptKind(el) == "module" then do
    newParts~append(el)
    return
  end
  self~runAdded(el, el~textContentValue, "")            /* its text runs at once, in the midst of the other */
::method runAdded private unguarded
  expose document engine securityManager
  use strict arg el, code, address
  if securityManager~stopped then return 0
  if strip(code) == "" then return 1
  self~scriptNumber = self~scriptNumber + 1
  number = self~scriptNumber
  if address == "" then if self~outOfAction(number, "", code) then return 1
  if length(code) > .RexxmasBrowser~MOSTSCRIPT then do
    self~tooLarge(el, code)
    return 0
  end
  self~telling("before", number, address, code)
  before = document~currentScript
  outcome = .directory~new
  outcome["status"] = "ok"
  if self~scriptKind(el) == "module" then do
    if address == "" then do
      parse value self~baseUrlValue with address "#"
      address = address || "#added-" || number
    end
    outcome = self~moduleSafely(code, address)
  end
  else if address \== "" then do
    document~currentScript = el
    outcome = engine~runSafe(code)
  end
  else do
    document~currentScript = el
    signal on syntax name failed
    interp = engine~interpreter
    dummy = interp~callFunction(interp~globalObject~jsGet("eval"), .JSUndefined~instance, .array~of(.JSString~new(code)))
    signal off syntax
  end
  done:
  document~currentScript = before
  self~telling("after", number, address, code)
  if outcome["status"] \== "ok" then self~scriptFailed(el, outcome)
  return 1
  failed:
  outcome["status"] = "error"
  outcome["message"] = self~reason(condition("O"))
  signal done
/* those with an address: fetched together, run in their order, and each is told "load" or "error" */
::method runNewParts private unguarded
  expose newParts parts transport baseUrl width securityManager
  if \var("newParts") then return 0
  if newParts~items = 0 then return 0
  if securityManager~stopped then return 0
  these = newParts
  newParts = .array~new
  wanted = .array~new
  todo = .array~new
  do el over these
    if self~holding & el~tagNameValue == "script" then do
      self~heldParts~append(el)
      iterate
    end
    attribute = word("src href", 1 + (el~tagNameValue == "link"))
    address = ""
    if el~getAttributeValue(attribute) \== "" then do
      address = .WebUrl~resolve(baseUrl, el~getAttributeValue(attribute))
      if attribute == "src" then do
        self~scriptNumber = self~scriptNumber + 1
        if self~outOfAction(self~scriptNumber, address, "") then iterate
      end
      if \parts~hasIndex(address) then do
        if self~added >= .RexxmasBrowser~MOSTADDED then do
          self~leftOut = self~leftOut + 1
          iterate
        end
        self~added = self~added + 1
        self~wantOnce(wanted, address)
      end
    end
    todo~append(.array~of(el, address))
  end
  if todo~items = 0 then return 0
  if wanted~items > 1 & transport~hasMethod("fetchAll") then do
    requests = .array~new
    do address over wanted
      requests~append(self~partRequest(address))
    end
    answers = transport~fetchAll(requests)
    do i = 1 to requests~items
      parts[requests[i]["url"]] = answers[i]
    end
  end
  do pair over todo
    if securityManager~stopped then leave
    parse value "1 load" with good type
    el = pair[1]
    address = pair[2]
    if address == "" then code = el~textContentValue
    else do
      fetched = self~part(address)
      code = fetched["body"]
      good = fetched["error"] == "" & fetched["status"] >= 200 & fetched["status"] < 300
      if \good then do
        el~setAttributeValue("data-rexxmas-unfetched", address || " (" || fetched["error"] || ")")
        if fetched["refused"] \== "" then self~notice("a" word("script style", 1 + (el~tagNameValue == "link")) "added by a script was" fetched["error"])
      end
    end
    if good & el~tagNameValue == "script" then good = self~runAdded(el, code, address)
    if \good then type = "error"
    event = .DOMEvent~new(type, 0, 0)
    el~dispatchEventObject(event)
    self~scriptErrors(event~handlerErrors)
  end
  return 1
::constant SCRIPTTYPES "text/javascript application/javascript application/x-javascript text/ecmascript application/ecmascript text/jscript"
::constant MOSTSCRIPT 600000
::constant PAGETIME 10000             /* of the page's own time in one step, milliseconds */
::method telling private unguarded
  use strict arg when, number, address, code
  if self~recorder~identityHash \== .nil~identityHash then self~recorder~send(when, self, number, address, code)
::method tooLarge private unguarded
  use strict arg el, code
  el~setAttributeValue("data-rexxmas-skipped", "script too large:" length(code))
  self~notice("a script of" length(code) "characters was not run; the most is" self~MOSTSCRIPT)
::method scriptFailed private unguarded
  use strict arg el, outcome
  text = ""
  if outcome~hasIndex("message") then text = outcome["message"]~string
  if outcome~hasIndex("error") then do
    if outcome["error"]~isA(.JSValue) then text = .JSConvert~inspect(outcome["error"])
    else text = outcome["error"]~string      /* a fault of the engine itself */
    if self~tellError(outcome["error"], text) then return
  end
  el~setAttributeValue("data-rexxmas-script-error", .DOMUtil~cut(text, 300))
  self~notice("a script failed:" .DOMUtil~cut(text, 300))
::method moduleSafely private unguarded
  expose engine
  use strict arg code, address
  outcome = .directory~new
  outcome["status"] = "ok"
  outcome["message"] = ""
  signal on syntax name failed
  engine~runModule(code, address)
  engine~drainEventLoopUntil(self~scriptSeconds * .8, self~PAGETIME)
  return outcome
  failed:
  outcome["status"] = "error"
  outcome["message"] = self~reason(condition("O"))
  return outcome
::method attachHandler unguarded
  expose engine
  use strict arg el, name, code
  signal on syntax name failed
  el~jsWrapper~jsSet(name, engine~eval("(function(event) { " || code || "0a"x || " })"))
  return
  failed:
  self~notice("the page's" name "handler cannot be read:" self~reason(condition("O")))
  return
/* What a script asks of one element's style: with all properties, for that
   element and those above it only. The page itself is styled for drawing. */
::method styleOf unguarded
  expose document ruleIndex rules fullAt fullOnes prepared
  use strict arg element
  self~restyle
  if prepared then return element~computed
  if document~hasShadows then if element~rootNode~nodeType = 11 then return element~computed   /* other rules hold there */
  if var("fullAt") then if fullAt \== .DOMNode~changes then drop fullAt
  if \var("fullAt") then do
    fullAt = .DOMNode~changes
    fullOnes = .identityTable~new
  end
  if fullOnes~items > 400 then do          /* a script that asks for everything */
    if fullOnes~hasIndex(document) then return element~computed
    .CSSCascade~computeTree(document~documentElementNode, ruleIndex)
    fullOnes[document] = 1
    return element~computed
  end
  chain = .array~new
  node = element
  do while node~identityHash \== .nil~identityHash
    if node~nodeType \= 1 then leave
    if fullOnes~hasIndex(node) then leave
    chain~append(node)
    node = node~outerParent
  end
  above = .nil
  if node~identityHash \== .nil~identityHash then if node~nodeType = 1 then above = node~computed
  do i = chain~items to 1 by -1
    above = .CSSCascade~compute(chain[i], ruleIndex, above)
    fullOnes[chain[i]] = 1
  end
  return element~computed
::method restyle unguarded
  /* only when the page has changed since the last time */
  expose document rules ruleIndex styledAt prepared
  if var("styledAt") then if styledAt == .DOMNode~changes then return self
  self~collectStyles
  root = document~documentElementNode
  if root~identityHash \== .nil~identityHash then do
    index = ruleIndex
    if \prepared then index = ruleIndex~forDrawing(rules)
    if document~hasShadows then self~readShadowRules
    .CSSCascade~computeTree(root, index)
    if document~hasShadows then self~styleShadows
  end
  styledAt = .DOMNode~changes
  return self
::method computedStyleFor unguarded
  expose document
  use strict arg selector
  el = document~querySelector(selector)
  if el~isA(.JSNull) then return .nil
  return self~styleOf(el~hostObject)
::method clickSelector unguarded
  expose document baseUrl
  use strict arg selector
  nodes = document~querySelectorAllNodes(selector)
  if nodes~items = 0 then return 0
  return self~clickNode(nodes[1])
::method clickNode unguarded
  /* the click event, then what a browser does with it */
  expose document baseUrl
  use strict arg node
  self~catchUp
  self~armLimits
  event = .DOMEvent~new("click", 1, 1)
  document~takeSubmit
  self~press(node)
  node~dispatchEventObject(event)
  errors = event~handlerErrors
  self~settleEngine
  if \event~defaultPrevented then do
    for = self~clickedFor(node)
    if for~identityHash \== .nil~identityHash then if for~tagNameValue == "label" then do
      to = self~labelledBy(for)
      if to~identityHash \== .nil~identityHash then do
        c = .directory~new
        c["element"] = to
        c["tag"] = to~tagNameValue
        c["type"] = lower(to~getAttributeValue("type"))
        self~scriptErrors(errors)
        return self~activateControl(c, .nil, 1)
      end
    end
    anchor = node
    do while anchor~identityHash \== .nil~identityHash
      if anchor~nodeType = 1, anchor~tagNameValue = "a", ,
         anchor~getAttributeValue("href") \== "" then do
        href = anchor~getAttributeValue("href")
        if left(href, 1) \= "#" then do
          window = anchor~getAttributeValue("target")
          went = self~navigate(.WebUrl~resolve(baseUrl, href))
          if window~lower == "_blank" then self~notice("the link asked for a new window; it was followed here")
          self~scriptErrors(errors)
          return went
        end
        leave
      end
      anchor = anchor~outerParent
    end
  end
  self~runScriptSubmit
  self~scriptErrors(errors)
  self~restyle
  return 1
::method navigate unguarded
  expose history url
  use strict arg target
  if url \== "", url \= "about:blank", history~items < 200 then history~append(url)
  target = target~strip
  if .WebUrl~hasScheme(target) then do
    scheme = target~left(target~pos(":") - 1)~lower
    if scheme == "http" | scheme == "https" then return self~loadURL(target)
    self~notice("not followed: a" scheme "address")
    return 0
  end
  if url~pos("://") > 0 then do                       /* a web page may not open a file here */
    self~notice("not followed:" .DOMUtil~cut(target, 200))
    return 0
  end
  parse value target with filePart "?" .
  result = self~loadFile(filePart)
  url = target
  return result
::method back unguarded
  expose history
  if history~items = 0 then return 0
  target = history[history~items]
  history~delete(history~items)
  if left(target, 7) = "http://" | left(target, 8) = "https://" then self~loadURL(target)
  else self~loadFile(target)
  return 1
::method links unguarded
  expose document baseUrl
  out = .array~new
  do el over document~everyElement
    if el~tagNameValue = "a", el~getAttributeValue("href") \== "" then do
      d = .directory~new
      d["text"] = strip(.DOMUtil~collapseSpace(el~textContentValue))
      if d["text"] == "" then d["text"] = el~getAttributeValue("href")
      d["href"] = .WebUrl~resolve(baseUrl, el~getAttributeValue("href"))
      out~append(d)
    end
  end
  return out
::method urlEncode class unguarded
  use strict arg text
  out = ""
  do i = 1 to length(text)
    ch = substr(text, i, 1)
    if datatype(ch, "A") | pos(ch, "-_.~") > 0 then out = out || ch
    else if ch = " " then out = out || "+"
    else out = out || "%" || right(c2x(ch), 2, "0")
  end
  return out
::method submitFirstForm unguarded
  expose document
  use strict arg value
  do el over document~everyElement
    if el~tagNameValue = "form" then return self~implicitSubmit(el, value)
  end
  return 0

/* Forms, as the HTML standard has them. A person's sending goes through the
   form's first submit button, with its click and its guards; the constraints
   the form states are checked; then the submit event. A script's submit()
   does neither and requestSubmit() does both. */
::method implicitSubmit unguarded
  use strict arg form, override = .nil
  button = self~defaultButton(form)
  if button~identityHash == .nil~identityHash then return self~submitForm(form, .nil, override)
  c = .directory~new
  c["element"] = button
  c["tag"] = button~tagNameValue
  c["type"] = lower(button~getAttributeValue("type"))
  return self~activateControl(c, override, 1)          /* Enter clicks the button; no mouse is pressed */
::method formOwner unguarded
  /* the form="id" a control names, else the form it stands in */
  expose document
  use strict arg el
  if el~hasAttributeValue("form") then do
    node = document~getElementByIdNode(el~getAttributeValue("form"))
    if node~identityHash \== .nil~identityHash then if node~tagNameValue == "form" then return node
    return .nil
  end
  return self~formOf(el~outerParent)
::method formControls unguarded
  expose document
  use strict arg form
  id = form~getAttributeValue("id")
  inside = form~descendants
  elsewhere = 0
  if id \== "" then do el over document~everyElement
    if el~getAttributeValue("form") == id then do
      elsewhere = 1
      leave
    end
  end
  out = .array~new
  if \elsewhere then do el over inside
    if el~hasAttributeValue("form") then if el~getAttributeValue("form") \== id then iterate
    out~append(el)
  end
  else do
    held = .table~new
    do el over inside
      held[el] = 1
    end
    do el over document~everyElement
      if el~hasAttributeValue("form") then do
        if el~getAttributeValue("form") == id then out~append(el)
      end
      else if held~hasIndex(el) then out~append(el)
    end
  end
  return out
::method isDisabled unguarded
  /* by its own attribute, or in a fieldset that is disabled and not in that fieldset's first legend */
  use strict arg el
  if wordpos(el~tagNameValue, "button input select textarea fieldset option") = 0 then return .false
  if el~hasAttributeValue("disabled") then return .true
  child = el
  node = el~outerParent
  do while node~identityHash \== .nil~identityHash
    if node~nodeType = 1 then if node~tagNameValue == "fieldset" then if node~hasAttributeValue("disabled") then do
      first = .nil
      do k over node~childNodesList
        if k~nodeType = 1 then if k~tagNameValue == "legend" then do
          first = k
          leave
        end
      end
      if first~identityHash \== child~identityHash then return .true
    end
    child = node
    node = node~outerParent
  end
  return .false
::method isSubmitControl unguarded
  use strict arg el
  type = lower(el~getAttributeValue("type"))
  if el~tagNameValue == "button" then return type \== "button" & type \== "reset"
  return el~tagNameValue == "input" & (type == "submit" | type == "image")
::method defaultButton unguarded
  use strict arg form
  do el over self~formControls(form)
    if self~isSubmitControl(el) then return el
  end
  return .nil
::method chosenIn private unguarded
  use strict arg sel
  o = sel~chosenOption
  if o~identityHash == .nil~identityHash then return ""
  return self~optionValue(o)
::method optionValue private unguarded
  use strict arg o
  if o~hasAttributeValue("value") then return o~getAttributeValue("value")
  return strip(o~textContentValue)
::method firstFault private unguarded
  /* what keeps this form from being sent, in words; "" for nothing. Each control
     that is at fault gets its invalid event, as in a browser */
  use strict arg controls
  first = ""
  do el over controls
    fault = self~faultOf(el)
    if fault~identityHash == .nil~identityHash then iterate
    el~dispatchEventObject(.DOMEvent~new("invalid", 0, 1))
    if first \== "" then iterate
    name = el~getAttributeValue("aria-label")
    if name == "" then name = el~getAttributeValue("name")
    if name == "" then name = el~tagNameValue
    first = .DOMUtil~cut(name, 60) fault["words"]
  end
  return first
::method isChecked unguarded           /* is this control one that is checked before sending (willValidate)? */
  use strict arg el
  tag = el~tagNameValue
  if wordpos(tag, "input select textarea button") = 0 then return .false
  type = lower(el~getAttributeValue("type"))
  if tag == "input" then if wordpos(type, "hidden button reset") > 0 then return .false
  if tag == "button" then if wordpos(type, "button reset") > 0 then return .false
  if tag == "input" | tag == "textarea" then if el~hasAttributeValue("readonly") then return .false
  if el~within1("datalist")~identityHash \== .nil~identityHash then return .false
  return \self~isDisabled(el)
::method faultOf unguarded
  /* the first rule of the HTML standard that a control breaks: a directory with
     flag (the name in validity) and words; .nil when it breaks none */
  use strict arg el
  if \self~isChecked(el) then return .nil
  if el~customFault \== "" then return self~fault("customError", "was refused by the page:" .DOMUtil~cut(el~customFault, 200))
  tag = el~tagNameValue
  type = lower(el~getAttributeValue("type"))
  value = ""
  select
    when tag == "textarea" then value = el~controlValue
    when tag == "select" then value = self~chosenIn(el)
    when tag == "input" then value = el~controlValue
    otherwise return .nil
  end
  if tag == "input" then do
    if wordpos(type, "checkbox radio") > 0 then do
      if \el~hasAttributeValue("required") then return .nil
      if el~isOn then return .nil
      if type == "radio" then if self~groupTicked(el) then return .nil
      return self~fault("valueMissing", "is required")
    end
    if wordpos(type, "submit image range color file") > 0 then return .nil
  end
  if value == "" then do
    if tag == "input" then if el~wasPerson then if el~rawValue \== "" then do     /* typed, but no number or date */
      if type == "number" then return self~fault("badInput", "must be a number")
      if wordpos(type, "date month week time datetime-local") > 0 then ,
        return self~fault("badInput", "must be written as" word("2027-01-31 2027-01 2027-W04 18:30 2027-01-31T18:30", wordpos(type, "date month week time datetime-local")))
    end
    if el~hasAttributeValue("required") then return self~fault("valueMissing", "is required")
    return .nil
  end
  if tag == "select" then return .nil
  if el~wasPerson then do                        /* length counts only for what a person changed */
    size = value~translate(copies("80"x, 64), xrange("80"x, "BF"x))~changeStr("80"x, "")~length
    least = el~getAttributeValue("minlength")
    most = el~getAttributeValue("maxlength")
    if datatype(least, "W") then if size < least then return self~fault("tooShort", "must have at least" least "characters")
    if datatype(most, "W") then if most >= 0 & size > most then return self~fault("tooLong", "may have at most" most "characters")
  end
  if tag == "textarea" then return .nil
  if type == "number" then return self~numberFault(el, value)
  if wordpos(type, "date month week time datetime-local") > 0 then do      /* their written form sorts as they do */
    low = el~getAttributeValue("min")
    high = el~getAttributeValue("max")
    if low \== "" then if value << low then return self~fault("rangeUnderflow", "may not be before" .DOMUtil~cut(low, 40))
    if high \== "" then if value >> high then return self~fault("rangeOverflow", "may not be after" .DOMUtil~cut(high, 40))
    return .nil
  end
  if type == "email" then do
    parts = .array~of(value)
    if el~hasAttributeValue("multiple") then parts = value~makeArray(",")
    do part over parts
      if \self~isMailAddress(strip(part)) then return self~fault("typeMismatch", "must be an e-mail address")
    end
  end
  if type == "url" then if \self~isWholeAddress(strip(value)) then return self~fault("typeMismatch", "must be a whole web address, with http:// or https://")
  if el~hasAttributeValue("pattern") then if \self~fitsPattern(el~getAttributeValue("pattern"), value) then do
    title = el~getAttributeValue("title")
    if title \== "" then title = ":" .DOMUtil~cut(title, 200)
    return self~fault("patternMismatch", "is not in the form that the page asks for" || title)
  end
  return .nil
::method fault private unguarded
  use strict arg flag, words
  d = .directory~new
  d["flag"] = flag
  d["words"] = words
  return d
::method groupTicked private unguarded
  expose document
  use strict arg radio
  name = radio~getAttributeValue("name")
  if name == "" then return 0
  form = self~formOwner(radio)
  if form~identityHash == .nil~identityHash then others = document~everyElement
  else others = self~formControls(form)
  do el over others
    if el~tagNameValue \== "input" then iterate
    if lower(el~getAttributeValue("type")) \== "radio" | el~getAttributeValue("name") \== name then iterate
    if el~isOn then return 1
  end
  return 0
::method numberFault private unguarded
  use strict arg el, value
  numeric digits 20
  if \datatype(value, "N") | value~verify("0123456789.+-eE") > 0 then return self~fault("badInput", "must be a number")
  low = el~getAttributeValue("min")
  high = el~getAttributeValue("max")
  if datatype(low, "N") then if value < low then return self~fault("rangeUnderflow", "must be at least" low)
  if datatype(high, "N") then if value > high then return self~fault("rangeOverflow", "must be at most" high)
  step = lower(strip(el~getAttributeValue("step")))
  if step == "any" then return .nil
  if \datatype(step, "N") then step = 1
  if step <= 0 then step = 1
  base = low                                     /* steps count from min, else from the value the page gave */
  if \datatype(base, "N") then do
    base = el~getAttributeValue("value")
    if \datatype(base, "N") then base = 0
  end
  if (value - base) // step \= 0 then return self~fault("stepMismatch", "must go in steps of" step "from" base)
  return .nil
::method isMailAddress private unguarded         /* the standard's own rule, not the mail standard's */
  use strict arg text
  if text~countStr("@") \= 1 then return 0
  parse var text who "@" host
  letters = xrange("a", "z") || xrange("A", "Z") || xrange("0", "9")
  if who == "" | host == "" then return 0
  if who~verify(letters || ".!#$%&'*+/=?^_`{|}~-") > 0 then return 0
  if right(host, 1) == "." then return 0
  do part over host~makeArray(".")
    if part == "" | part~length > 63 then return 0
    if part~verify(letters || "-") > 0 then return 0
    if left(part, 1) == "-" | right(part, 1) == "-" then return 0
  end
  return 1
::method isWholeAddress private unguarded
  use strict arg text
  if \.WebUrl~hasScheme(text) then return 0
  parse var text scheme ":" rest
  if wordpos(lower(scheme), "http https ftp ws wss") = 0 then return 1
  rest = rest~strip("L", "/")
  host = rest~left(rest~length + 1, "/")
  host = host~left(host~verify("/?#", "M") - 1)
  return host \== "" & left(host, 1) \== ":" & host~verify(" <>^|%", "M") = 0
::method fitsPattern private unguarded
  /* the whole value. A pattern that cannot be read is no pattern; one that takes
     too many steps counts as not met, so nothing is sent on it */
  use strict arg pattern, value
  readable = 0
  signal on syntax name wrong
  one = .JSRegExpEngine~new(pattern, "v")
  one = .JSRegExpEngine~new("^(?:" || pattern || ")$", "v")
  readable = 1
  return one~searchFrom(value)~identityHash \== .nil~identityHash
  wrong:
  return \readable
::method submitForm unguarded
  expose baseUrl document
  use strict arg form, submitter = .nil, override = .nil, how = "user"
  pressed = submitter~identityHash \== .nil~identityHash
  controls = self~formControls(form)
  if how \== "script", \form~hasAttributeValue("novalidate") then do
    skip = 0
    if pressed then skip = submitter~hasAttributeValue("formnovalidate")
    if \skip then do
      missing = self~firstFault(controls)
      if missing \== "" then do
        self~notice("the form was not sent:" missing)
        self~restyle
        return 1
      end
    end
  end
  errors = .array~new
  if how \== "script" then do
    /* a form with no named field is sent too, with nothing in it: Delete, Lend, Log out */
    event = .DOMEvent~new("submit", 1, 1)
    document~takeSubmit
    form~dispatchEventObject(event)
    errors = event~handlerErrors
    asked = document~takeSubmit
    if event~defaultPrevented then do
      /* the usual "stop, look, then this.submit()" */
      if asked~identityHash \== .nil~identityHash then if asked["how"] == "script" then ,
        return self~submitForm(asked["form"], .nil, .nil, "script")
      self~notice("the form was not sent the usual way: the page's script took it over or stopped it")
      self~scriptErrors(errors)
      self~restyle
      return 1
    end
    controls = self~formControls(form)             /* the handler may have changed it */
  end
  method = lower(form~getAttributeValue("method"))
  action = form~getAttributeValue("action")
  window = form~getAttributeValue("target")
  if pressed then do
    if submitter~hasAttributeValue("formmethod") then method = lower(submitter~getAttributeValue("formmethod"))
    if submitter~hasAttributeValue("formaction") then action = submitter~getAttributeValue("formaction")
    if submitter~hasAttributeValue("formtarget") then window = submitter~getAttributeValue("formtarget")
  end
  if method == "dialog" then do
    self~notice("the form was not sent: it only closes a box on the page")
    self~restyle
    return 1
  end
  pairs = self~formPairs(controls, submitter, override, form)
  if action == "" then action = baseUrl
  target = .WebUrl~resolve(baseUrl, action)
  if method == "post" then do
    if left(target, 7) = "http://" | left(target, 8) = "https://" then went = self~send(target, pairs~toString("L", "&"))
    else do
      self~notice("the form was not sent: its address is not on the web")
      went = 0
    end
  end
  else do
    parse var target target "#" .
    parse var target target "?" .
    if pairs~items = 0 then went = self~navigate(target)
    else went = self~navigate(target || "?" || pairs~toString("L", "&"))
  end
  if window~lower == "_blank" then self~notice("the form asked for a new window; the answer is shown here")
  self~scriptErrors(errors)
  return went
::method formPairs private unguarded
  use strict arg controls, submitter, override, form
  pairs = .array~new
  do p over self~toldPage(form, self~entriesOf(controls, submitter, override))
    pairs~append(.RexxmasBrowser~urlEncode(self~lineEnds(p[1])) || "=" || .RexxmasBrowser~urlEncode(self~lineEnds(p[2])))
  end
  return pairs
/* "formdata": the page may see what the form is going to send, and change it. Only the names and
   values come back; where they go, and whether, is decided after this as before. */
::method lineEnds private unguarded            /* a form sends each line end as CR LF */
  use strict arg text
  if text~verify("0a0d"x, "M") = 0 then return text
  return text~changeStr("0d0a"x, "0a"x)~translate("0a"x, "0d"x)~changeStr("0a"x, "0d0a"x)
::method toldPage private unguarded
  expose engine document
  use strict arg form, pairs
  if engine~identityHash == .nil~identityHash then return pairs
  heard = 0
  node = form
  do while node~identityHash \== .nil~identityHash & \heard
    if node~hasHeard("formdata") then heard = 1
    node = node~outerParent
  end
  if \heard then if document~window~hasHeard("formdata") then heard = 1
  if \heard then return pairs
  list = .array~new
  do p over pairs
    list~append(.DOMUtil~jsList(.array~of(.JSString~new(p[1]), .JSString~new(p[2]))))
  end
  signal on syntax name failed
  interp = engine~interpreter
  told = interp~callFunction(interp~evalExpression("__rexxmasFormData"), .JSUndefined~instance, .array~of(form~jsWrapper, .DOMUtil~jsList(list)))
  out = .array~new
  do p over told~getElems
    two = p~getElems
    out~append(.array~of(.DOMUtil~text(two[1], ""), .DOMUtil~text(two[2], "")))
  end
  return out
  failed:
  self~notice("a script failed:" self~reason(condition("O")))
  return pairs
::method formEntries unguarded
  use strict arg form, submitter = .nil
  return self~entriesOf(self~formControls(form), submitter, .nil)
::method entriesOf private unguarded
  /* name and value of all that a form sends */
  use strict arg controls, submitter, override
  mainInput = 0
  pressed = submitter~identityHash \== .nil~identityHash
  pairs = .array~new
  do el over controls
    tag = el~tagNameValue
    name = el~getAttributeValue("name")
    mine = 0
    if pressed then mine = el~identityHash == submitter~identityHash
    type = lower(el~getAttributeValue("type"))
    if mine, tag == "input", type == "image" then do      /* where it was clicked: its corner */
      stem = ""
      if name \== "" then stem = name || "."
      pairs~append(.array~of(stem || "x", "0"))
      pairs~append(.array~of(stem || "y", "0"))
      iterate
    end
    if name == "" | self~isDisabled(el) then iterate
    if el~within1("datalist")~identityHash \== .nil~identityHash then iterate
    select
      when tag = "input" then select
        when type == "submit" then if mine then pairs~append(.array~of(name, el~controlValue))
        when wordpos(type, "button reset image") > 0 then nop
        when type == "file" then pairs~append(.array~of(name, "", "file"))       /* no file can be chosen: an empty one goes */
        when type == "checkbox" | type == "radio" then if el~isOn then do
          v = el~controlValue
          if \el~hasAttributeValue("value") then v = "on"
          pairs~append(.array~of(name, v))
        end
        when type == "hidden" then pairs~append(.array~of(name, el~controlValue))
        otherwise do
          v = el~controlValue
          if \mainInput, override~identityHash \== .nil~identityHash then do
            mainInput = 1
            v = override
          end
          pairs~append(.array~of(name, v))
        end
      end
      when tag = "button" then if mine then pairs~append(.array~of(name, el~controlValue))
      when tag = "textarea" then pairs~append(.array~of(name, el~controlValue))
      when tag = "select" then do
        if el~hasAttributeValue("multiple") then chosen = el~optionsList
        else chosen = .array~of(el~chosenOption)
        do o over chosen
          if o~identityHash == .nil~identityHash then iterate
          if el~hasAttributeValue("multiple") then if \o~isOn then iterate
          if \o~cannotChoose then pairs~append(.array~of(name, self~optionValue(o)))
        end
      end
      otherwise nop
    end
  end
  return pairs
/* What a script threw and did not catch: window hears "error" (onerror too, in its own old
   manner), and unless it says that it has dealt with it the user is told. */
::method taskFailed unguarded
  use strict arg cond
  value = .nil
  if cond["ADDITIONAL"]~isA(.Array) then if cond["ADDITIONAL"]~items > 0 then value = cond["ADDITIONAL"][1]
  text = self~reason(cond)
  if \self~tellError(value, text) then self~notice("a script failed:" .DOMUtil~cut(text, 300))
::method tellError unguarded                   /* answers whether the page dealt with it */
  expose engine telling
  use strict arg value, text
  if \var("telling") then telling = 0
  if telling | engine~identityHash == .nil~identityHash then return 0
  if self~scriptsOver then return 0
  telling = 1
  signal on any name failed
  interp = engine~interpreter
  if \value~isA(.JSValue) then value = interp~makeError("Error", text)
  dealt = .JSConvert~truthy(interp~callFunction(interp~evalExpression("__rexxmasError"), .JSUndefined~instance, .array~of(value, .JSString~new(self~baseUrlValue))))
  telling = 0
  return dealt
  failed:
  telling = 0
  return 0
/* the same for promises: "unhandledrejection" */
::method tellRejections private unguarded
  expose engine
  if engine~identityHash == .nil~identityHash then return
  if self~scriptsOver then return
  do 20
    fresh = engine~interpreter~freshRejections
    if fresh~items = 0 then leave
    do pair over fresh
      dealt = 0
      signal on any name failed
      interp = engine~interpreter
      dealt = .JSConvert~truthy(interp~callFunction(interp~evalExpression("__rexxmasRejected"), .JSUndefined~instance, .array~of(pair[1], pair[2])))
      if \dealt then self~notice("a script failed:" .DOMUtil~cut(.JSConvert~inspect(pair[2]), 300))
    end
  end
  return
  failed:
  self~notice("a script failed:" self~reason(condition("O")))
::method scriptErrors unguarded
  use strict arg errors
  do e over errors
    self~notice("a script failed:" .DOMUtil~cut(e, 300))
  end
::method runScriptSubmit private unguarded
  /* what form.submit(), requestSubmit() or reset() asked for, once the script has ended */
  expose document
  asked = document~takeSubmit
  if asked~identityHash == .nil~identityHash then return 0
  if asked["how"] == "request" & asked["submitter"]~identityHash == .nil~identityHash then ,
    return self~submitForm(asked["form"], .nil, .nil, "request")
  return self~submitForm(asked["form"], asked["submitter"], .nil, asked["how"])
::method resetForm unguarded            /* each control as the page began it */
  use strict arg form
  event = .DOMEvent~new("reset", 1, 1)
  form~dispatchEventObject(event)
  if \event~defaultPrevented then do el over self~formControls(form)
    el~forgetState
    if el~tagNameValue == "select" then do o over el~optionsList
      o~forgetState
    end
  end
  self~restyle
  return 1
::method send private unguarded
  expose baseUrl held
  use strict arg target, data
  fetched = self~ask(target, "FORM", baseUrl, "POST", data)
  if fetched["refused"] == "EFFECT" then do
    held = .directory~new
    held["method"] = "POST"
    held["url"] = .WebUrl~parseURL(target)["text"]
    held["purpose"] = "FORM"
    held["body"] = data
    self~notice("the form was not sent: sending data needs approval")
    return 0
  end
  self~startPage
  return self~showAnswer(fetched, target)
::method sendHeld unguarded
  /* the held form, exactly as it was held; the caller has the approval */
  expose held transport
  if held~identityHash == .nil~identityHash then return 0
  form = held
  held = .nil
  transport~arm(form)
  out = self~send(form["url"], form["body"])
  transport~disarm
  return out
::method requestLog unguarded
  expose transport
  return transport~log
::method setControlValue unguarded
  /* what a person does by typing: the value, then the events */
  use strict arg node, text
  self~catchUp
  self~armLimits
  if node~isA(.DOMElement) then do
    node~focus
    if self~heardAbove(node, "keydown keypress keyup beforeinput") then do
      self~typeKeys(node, text)
      self~tellPage(node)
      return 1
    end
  end
  node~setControlText(text, 1)
  self~tellPage(node)
  return 1
::method chooseOption unguarded
  /* by the option's text or value; 0 when there is none */
  use strict arg node, wanted
  found = .nil
  do opt over node~descendants
    if opt~tagNameValue \== "option" | opt~hasAttributeValue("disabled") then iterate
    if strip(opt~textContentValue) == wanted | opt~getAttributeValue("value") == wanted then do
      found = opt
      leave
    end
  end
  if found~identityHash == .nil~identityHash then return 0
  self~catchUp
  self~armLimits
  do opt over node~optionsList                     /* the one that was asked for, and no other */
    opt~setOn(opt~identityHash == found~identityHash)
  end
  self~tellPage(node)
  return 1
::method tellPage private unguarded
  use strict arg node
  node~dispatchEventObject(.DOMEvent~new("input", 1, 0))
  node~dispatchEventObject(.DOMEvent~new("change", 1, 0))
  self~settleEngine
  self~runScriptSubmit
::method linkSpansInLine unguarded
  /* Every link whose text occurs in this rendered line, with columns.
     A line can carry several links; each gets its own span so the
     caller can tell them apart instead of following the first. */
  use strict arg line
  spans = .array~new
  lowerLine = lower(line)
  do link over self~links
    text = link["text"]
    if length(text) >= 2 then do
      at = pos(lower(text), lowerLine)
      if at > 0 then do
        d = .directory~new
        d["text"] = text
        d["href"] = link["href"]
        d["start"] = at
        d["end"] = at + length(text) - 1
        spans~append(d)
      end
    end
  end
  /* a link whose words lie inside a longer link's words is not on this line:
     "Transparency" in "Transparency documents"; the same link twice is one */
  kept = .array~new
  do d over spans
    drop_ = 0
    do o over spans
      if o~identityHash == d~identityHash then iterate
      if o["start"] <= d["start"] & o["end"] >= d["end"] & o["end"] - o["start"] > d["end"] - d["start"] then drop_ = 1
    end
    do o over kept
      if o["start"] = d["start"] & o["end"] = d["end"] & o["href"] == d["href"] then drop_ = 1
    end
    if \drop_ then kept~append(d)
  end
  spans = kept
  /* sort by start column */
  do i = 1 to spans~items - 1
    do j = i + 1 to spans~items
      if spans[j]["start"] < spans[i]["start"] then do
        tmp = spans[i]
        spans[i] = spans[j]
        spans[j] = tmp
      end
    end
  end
  return spans
::method pageBackground unguarded
  /* RGB of body/html background-color, or .nil if none/transparent.
     Named, hex and rgb() colours; the panel and ANSI paint use it. */
  expose document
  do tag over .array~of("body", "html")
    node = .nil
    do el over document~descendants
      if el~tagNameValue = tag then node = el
    end
    if node~identityHash \== .nil~identityHash then do
      value = lower(strip(.BrowserLayout~styleOf(node, "background-color", "")))
      if value == "" | value = "transparent" then do
        shorthand = lower(.BrowserLayout~styleOf(node, "background", ""))
        do token over shorthand~makeArray(" ")
          if left(token, 1) = "#" | left(token, 4) = "rgb(" then value = token
        end
      end
      if value \== "", value \= "transparent" then do
        rgb = .BrowserLayout~parseColor(value)
        if rgb~identityHash \== .nil~identityHash then return rgb
        named = .directory~new
        named["white"] = .array~of(255,255,255)
        named["black"] = .array~of(0,0,0)
        named["red"] = .array~of(255,0,0)
        named["green"] = .array~of(0,128,0)
        named["blue"] = .array~of(0,0,255)
        named["yellow"] = .array~of(255,255,0)
        named["cyan"] = .array~of(0,255,255)
        named["magenta"] = .array~of(255,0,255)
        named["gray"] = .array~of(128,128,128)
        named["grey"] = .array~of(128,128,128)
        named["orange"] = .array~of(255,165,0)
        named["pink"] = .array~of(255,192,203)
        named["brown"] = .array~of(165,42,42)
        named["purple"] = .array~of(128,0,128)
        if named~hasIndex(value) then return named[value]
      end
    end
  end
  return .nil
::method controls unguarded
  expose document
  out = .array~new
  do el over document~everyElement
    tag = el~tagNameValue
    if tag = "button" | tag = "summary" | (tag = "input" & (el~getAttributeValue("type") == "" | wordpos(lower(el~getAttributeValue("type")), "submit button checkbox radio text search email password") > 0)) | tag = "select" | tag = "textarea" then do
      d = .directory~new
      label = strip(space(el~textContentValue))
      if label == "" then label = el~getAttributeValue("value")
      if label == "" then label = el~getAttributeValue("aria-label")
      if label == "" then label = el~getAttributeValue("name")
      if label == "" then label = tag
      d["text"] = label
      d["tag"] = tag
      d["type"] = lower(el~getAttributeValue("type"))
      d["element"] = el
      out~append(d)
    end
  end
  return out
::method controlsInLine unguarded
  use strict arg line
  out = .array~new
  do c over self~controls
    at = pos(lower(space(c["text"])), lower(space(line)))
    if length(c["text"]) >= 2, at > 0 then do
      c["start"] = at
      out~append(c)
    end
  end
  do i = 1 to out~items - 1
    do j = i + 1 to out~items
      if out[j]["start"] < out[i]["start"] then do
        tmp = out[i]
        out[i] = out[j]
        out[j] = tmp
      end
    end
  end
  return out
/* a box or a button of a group changes before its click is heard; answers what was before */
::method isTurned private unguarded            /* a radio button that was on already tells nobody */
  use strict arg el, were
  if were~items = 0 then return 0
  return el~typeValue \== "radio" | were[1][2] \= 1
::method tickFirst private unguarded
  use strict arg el
  were = .array~new
  type = lower(el~getAttributeValue("type"))
  if el~tagNameValue == "input" & (type == "checkbox" | type == "radio") then do
    changed = .array~of(el)
    if type == "radio" then changed~appendAll(el~radioBrothers)
    do n over changed
      were~append(.array~of(n, n~isOn))
    end
    half = el~half
    el~setHalf(0)
    if half then were~append(.array~of(el, "half"))
    el~tick(type == "radio" | \el~isOn)
  end
  return were
::method openOrClose private unguarded
  use strict arg summary
  box = summary~outerParent
  if box~identityHash == .nil~identityHash then return
  if box~nodeType \= 1 then return
  if box~tagNameValue \== "details" then return
  if box~hasAttributeValue("open") then box~removeAttribute("open")
  else box~setAttributeValue("open", "")
  box~dispatchEventObject(.DOMEvent~new("toggle", 0, 0))
/* whose click it is when something within a button, a label or a link is clicked */
::method clickedFor private unguarded
  use strict arg node
  do while node~identityHash \== .nil~identityHash
    if node~nodeType = 1 then if wordpos(node~tagNameValue, "a button input label summary select textarea option") > 0 then return node
    node = node~outerParent
  end
  return .nil
/* the field that a label belongs to, or .nil */
::method labelledBy unguarded
  expose document
  use strict arg label
  if label~hasAttributeValue("for") then return document~getElementByIdNode(label~getAttributeValue("for"))
  do el over label~descendants
    if wordpos(el~tagNameValue, "button input select textarea meter output progress") > 0 then ,
      if lower(el~getAttributeValue("type")) \== "hidden" then return el
  end
  return .nil
/* element.click(). A form that it sends waits until the script has ended, as with form.submit() */
::method scriptClick unguarded
  expose document
  use strict arg el
  if self~isDisabled(el) then return
  were = self~tickFirst(el)
  event = .DOMEvent~new("click", 1, 1)
  went = el~dispatchEventObject(event)
  self~scriptErrors(event~handlerErrors)
  if \went then do
    do w over were
      if w[2] == "half" then w[1]~setHalf(1)
      else w[1]~setOn(w[2])
    end
    return
  end
  if were~items > 0 then do
    if \self~isTurned(el, were) then return
    el~dispatchEventObject(.DOMEvent~new("input", 1, 0))
    el~dispatchEventObject(.DOMEvent~new("change", 1, 0))
    return
  end
  for = self~clickedFor(el)
  if for~identityHash == .nil~identityHash then return
  select
    when for~tagNameValue == "label" then do
      to = self~labelledBy(for)
      if to~identityHash \== .nil~identityHash & to~identityHash \== el~identityHash then self~scriptClick(to)
    end
    when for~tagNameValue == "summary" then self~openOrClose(for)
    when self~isDisabled(for) then nop
    when self~isSubmitControl(for) then do
      form = self~formOwner(for)
      if form~identityHash \== .nil~identityHash then form~requestSubmit(for)
    end
    when wordpos(for~tagNameValue, "button input") > 0 & lower(for~getAttributeValue("type")) == "reset" then do
      form = self~formOwner(for)
      if form~identityHash \== .nil~identityHash then self~resetForm(form)
    end
    otherwise nop
  end
/* What comes before a person's click: the button goes down and up, and the focus moves, unless
   the page says no to that. Menus open on it. */
::method press private unguarded
  expose document
  use strict arg node
  do type over .array~of("pointerdown", "mousedown", "pointerup", "mouseup")
    event = .DOMEvent~new(type, 1, 1)
    node~dispatchEventObject(event)
    self~scriptErrors(event~handlerErrors)
    if type == "mousedown" & \event~defaultPrevented then do
      to = node
      do while to~identityHash \== .nil~identityHash
        if to~isA(.DOMElement) then if to~canFocus then leave
        to = to~outerParent
      end
      if to~identityHash \== .nil~identityHash then to~focus
      else if document~focused~identityHash \== .nil~identityHash then document~focused~blur
    end
  end
/* The Enter key in a field. The page may do its own on it, or say no to it: then no form goes.
   Else the form of the field is sent, as a person's Enter does, by the same rules as ever. */
::method pressEnter unguarded
  expose document
  use strict arg node
  self~catchUp
  self~armLimits
  document~takeSubmit
  node~focus
  same = .array~of("key", "Enter", "code", "Enter", "keyCode", .JSNumber~new(13), "which", .JSNumber~new(13))
  goes = self~tellKey(node, "keydown", same)
  if goes then goes = self~tellKey(node, "keypress", same)
  self~tellKey(node, "keyup", same)
  self~settleEngine
  form = self~formOwner(node)
  if goes & form~identityHash \== .nil~identityHash then return self~implicitSubmit(form)
  if \goes & form~identityHash \== .nil~identityHash then self~notice("the form was not sent the usual way: the page's script took the Enter key")
  self~runScriptSubmit
  self~restyle
  return 1
/* does the page listen to one of these types, at this element or above it? */
::method heardAbove private unguarded
  expose document
  use strict arg node, types
  do while node~identityHash \== .nil~identityHash
    do type over types~makeArray(" ")
      if node~hasHeard(type) then return 1
    end
    node = node~outerParent
  end
  do type over types~makeArray(" ")
    if document~window~hasHeard(type) then return 1
  end
  return 0
/* Key by key, for a page that listens to keys: it may refuse one, or write the field itself. "input"
   is told once, when all is typed, so that a field that searches as one types asks once. */
::method typeKeys private unguarded
  use strict arg node, text
  node~setControlText("", 1)
  do i = 0 to .JSText~units(text) - 1
    key = .JSText~part(text, i, i + 1)
    code = ""
    number = 0
    if key~datatype("M") then do
      code = "Key" || upper(key)
      number = upper(key)~c2d
    end
    else if key~datatype("W") & key~length = 1 then do
      code = "Digit" || key
      number = key~c2d
    end
    else if key == " " then do
      code = "Space"
      number = 32
    end
    same = .array~of("key", .JSString~new(key), "code", code, "keyCode", .JSNumber~new(number), "which", .JSNumber~new(number))
    goes = self~tellKey(node, "keydown", same)
    if goes then goes = self~tellKey(node, "keypress", same)
    if goes then goes = self~tellKey(node, "beforeinput", .array~of("data", .JSString~new(key), "inputType", "insertText"))
    if goes then node~setControlText(.JSText~join(node~rawValue, key), 1)
    self~tellKey(node, "keyup", same)
    if self~scriptsOver then do
      node~setControlText(text, 1)
      return
    end
  end
::method tellKey private unguarded
  use strict arg node, type, more
  event = .DOMEvent~new(type, 1, 1)
  event~sendWith("setMore", more)
  node~dispatchEventObject(event)
  self~scriptErrors(event~handlerErrors)
  return \event~defaultPrevented
::method activateControl unguarded
  expose document
  use strict arg control, override = .nil, pressed = 0        /* pressed: it was, on its label */
  self~catchUp
  self~armLimits
  el = control["element"]
  if self~isDisabled(el) then do
    self~notice("that control is disabled; nothing was done")
    return 1
  end
  type = control["type"]
  document~takeSubmit
  signal on syntax name clickFailed
  if \pressed then self~press(el)
  if self~isDisabled(el) then do                /* the page took it out just now */
    self~notice("that control is disabled; nothing was done")
    return 1
  end
  were = self~tickFirst(el)
  event = .DOMEvent~new("click", 1, 1)
  notPrevented = el~dispatchEventObject(event)
  signal off syntax
  errors = event~handlerErrors
  if \notPrevented then do w over were          /* a canceled click leaves the boxes as they were */
    if w[2] == "half" then w[1]~setHalf(1)
    else w[1]~setOn(w[2])
  end
  else if self~isTurned(el, were) then do
    el~dispatchEventObject(.DOMEvent~new("input", 1, 0))
    el~dispatchEventObject(.DOMEvent~new("change", 1, 0))
  end
  self~settleEngine
  if el~tagNameValue == "summary", notPrevented then do
    self~openOrClose(el)
    self~settleEngine
  end
  submits = self~isSubmitControl(el)
  resets = (el~tagNameValue == "button" | el~tagNameValue == "input") & type == "reset"
  if submits, \notPrevented then self~notice("the form was not sent: the page's script stopped the click")
  if (submits | resets) & notPrevented & \self~isDisabled(el) then do
    form = self~formOwner(el)
    if form~identityHash \== .nil~identityHash then do
      document~takeSubmit                       /* the button's own action comes after the script's */
      if resets then out = self~resetForm(form)
      else out = self~submitForm(form, el, override)
      self~scriptErrors(errors)
      return out
    end
  end
  self~runScriptSubmit
  self~scriptErrors(errors)
  self~restyle
  return 1
  clickFailed:
  cond = condition("O")
  el~setAttributeValue("data-rexxmas-click-error", cond["MESSAGE"])
  self~restyle
  return 1
::method followLinkText unguarded
  expose document baseUrl
  use strict arg text
  do el over document~everyElement
    if el~tagNameValue = "a", pos(lower(text), lower(el~textContentValue)) > 0 then ,
      return self~navigate(.WebUrl~resolve(baseUrl, el~getAttributeValue("href")))
  end
  return 0
::method title unguarded
  expose document
  return document~titleValue
::method render unguarded
  expose document width
  use strict arg ansi = 0
  self~lap("")
  self~restyle
  self~lap("styles applied")
  body = document~bodyNode
  lines = .array~new
  .BrowserLayout~layoutBlock(body, width, lines, ansi, 0)
  self~lap("laid out")
  /* trim trailing blank lines */
  do while lines~items > 0, strip(lines[lines~items]) == ""
    lines~delete(lines~items)
  end
  return lines~toString("L", "0a"x)
::method screen unguarded
  /* The page as numbered lines, and where each link and control stands:
     a directory with lines (an array of text) and items (an array of
     directories: element, kind LINK, BUTTON, ENTRY, SECRET, CHOICE, CHECK or
     RADIO, line, column, width). A link over two lines gives two items.
     Columns count characters, from 1. */
  expose document width
  use strict arg borders = 1
  document~noBorders = \borders
  marked = .array~new
  do el over document~everyElement
    el~markNumber = 0
    kind = .RexxmasBrowser~kindOf(el)
    if kind == "" then iterate
    marked~append(.array~of(el, kind))
    el~markNumber = marked~items
  end
  text = self~render(2)
  document~noBorders = 0
  out = .directory~new
  lines = .array~new
  items = .array~new
  do raw over text~makeArray("0a"x)
    plain = .MutableBuffer~new
    from = 1
    open = 0
    last = .nil
    do forever
      i = raw~pos("1b"x, from)
      if i = 0 then leave
      plain~append(raw~substr(from, i - from))
      j = raw~pos("m", i)
      if j = 0 then leave
      number = raw~substr(i + 2, j - i - 2)
      from = j + 1
      if number \= 0 then do
        open = number
        start = .RexxmasBrowser~cells(plain~string) + 1
        iterate
      end
      stop = .RexxmasBrowser~cells(plain~string)
      m = marked[open]
      if last~identityHash == .nil~identityHash then same = 0
      else same = last["element"]~identityHash == m[1]~identityHash
      /* the blank before a link is not the link */
      if \same then if .RexxmasBrowser~cutCells(plain~string, start, stop - start + 1)~strip == "" then iterate
      if last~identityHash \== .nil~identityHash then ,
        if last["element"]~identityHash == m[1]~identityHash & start - last["column"] - last["width"] <= 1 then do
          last["width"] = stop - last["column"] + 1
          iterate
        end
      last = .directory~new
      last["element"] = m[1]
      last["kind"] = m[2]
      last["line"] = lines~items + 1
      last["column"] = start
      last["width"] = stop - start + 1
      items~append(last)
    end
    plain~append(raw~substr(from))
    lines~append(strip(plain~string, "T"))
  end
  out["lines"] = lines
  out["items"] = items
  return out
::method cells class unguarded
  /* characters, not bytes */
  use strict arg text
  if text~verify(xrange("80"x, "ff"x), "M") = 0 then return text~length
  return text~length - text~translate("", xrange("00"x, "7f"x) || xrange("c0"x, "ff"x), "00"x)~changeStr("00"x, "")~length
::method cutCells class unguarded
  /* as substr, by characters */
  use strict arg text, start, count
  if text~verify(xrange("80"x, "ff"x), "M") = 0 then return text~substr(start, count)
  out = .MutableBuffer~new
  n = 0
  do i = 1 to text~length
    c = text~subchar(i)
    if c < "80"x | c > "bf"x then n = n + 1
    if n >= start + count then leave
    if n >= start then out~append(c)
  end
  return out~string || copies(" ", max(0, start + count - 1 - n))
::method kindOf class unguarded
  use strict arg el
  tag = el~tagNameValue
  type = lower(el~getAttributeValue("type"))
  select
    when tag == "a" then if el~getAttributeValue("href") \== "" then return "LINK"; else return ""
    when tag == "button" then return "BUTTON"
    when tag == "summary" then if el~outerParent~tagNameValue == "details" then return "BUTTON"; else return ""
    when tag == "select" then return "CHOICE"
    when tag == "textarea" then return "ENTRY"
    when tag \== "input" | type == "hidden" | type == "file" then return ""
    when wordpos(type, "submit button image reset") > 0 then return "BUTTON"
    when type == "checkbox" then return "CHECK"
    when type == "radio" then return "RADIO"
    when type == "password" then return "SECRET"
    otherwise return "ENTRY"
  end
::method formOf unguarded
  use strict arg node
  do while node~identityHash \== .nil~identityHash
    if node~nodeType = 1 then if node~tagNameValue == "form" then return node
    node = node~outerParent
  end
  return .nil
::method dumpDOM unguarded
  expose document
  use strict arg node = .nil, indent = ""
  if node~identityHash == .nil~identityHash then node = document~documentElementNode
  if node~nodeType = 3 then do
    text = strip(.DOMUtil~collapseSpace(node~dataValue))
    if text == "" then return ""
    return indent || '"' || text || '"' || "0a"x
  end
  out = indent || "<" || node~tagNameValue
  attrs = node~attributesMap
  do a over attrs~allIndexes
    out = out || " " || a || '="' || attrs[a] || '"'
  end
  out = out || ">" || "0a"x
  do c over node~childNodesList
    out = out || self~dumpDOM(c, indent || "  ")
  end
  return out

/* What a page expects to find and what is simplest said in JavaScript. */
::class DOMPrelude public
::constant module_version "0.1-dev39"
::constant module_lastChanged "2027-01-02"
::method source class unguarded
  expose text
  if var("text") then return text
  text = .context~package~resource("PRELUDE")~toString("L", "0a"x)
  return text

::resource PRELUDE
(function (window) {
  function define(name, parent, make) {
    var f = make || function () { throw new TypeError('Illegal constructor'); };
    f.prototype = Object.create(parent ? parent.prototype : Object.prototype);
    Object.defineProperty(f.prototype, 'constructor', { value: f, writable: true, configurable: true });
    Object.defineProperty(f, 'name', { value: name, configurable: true });
    Object.defineProperty(f.prototype, Symbol.toStringTag, { value: name, configurable: true });
    window[name] = f;
    return f;
  }
  var Node = define('Node', EventTarget);
  Node.ELEMENT_NODE = 1; Node.TEXT_NODE = 3; Node.COMMENT_NODE = 8; Node.DOCUMENT_NODE = 9; Node.DOCUMENT_FRAGMENT_NODE = 11;
  var El = define('Element', Node), Html = define('HTMLElement', El, function HTMLElement() { return ownElement(new.target); }), Data = define('CharacterData', Node);
  define('Window', EventTarget); define('DocumentType', Node);
  define('SVGElement', El); define('MathMLElement', El);
  define('Text', Data, function (t) { return document.createTextNode(t === undefined ? '' : t); });
  define('Comment', Data, function (t) { return document.createComment(t === undefined ? '' : t); });
  define('DocumentFragment', Node, function () { return document.createDocumentFragment(); });
  define('ShadowRoot', window.DocumentFragment);
  define('HTMLDocument', define('Document', Node));
  ('Script Anchor Button Form Input Select Option TextArea Template Image IFrame Media Div Span Paragraph Heading UList OList LI DList Table TableRow TableSection TableCell TableCaption TableCol Label FieldSet Legend Link Meta Style Title Head Body Html Base Source Track Canvas Details Dialog Pre BR HR Slot Picture Progress Meter Output OptGroup DataList Area Map Object Param Embed Quote Mod Time Data Menu Unknown').split(' ').forEach(function (n) { define('HTML' + n + 'Element', Html, function () { return ownElement(new.target); }); });
  ['Video', 'Audio'].forEach(function (n) { define('HTML' + n + 'Element', window.HTMLMediaElement, function () { return ownElement(new.target); }); });
  ['NodeList', 'HTMLCollection', 'DOMTokenList', 'CSSStyleDeclaration', 'Attr', 'NamedNodeMap'].forEach(function (n) { define(n); });
  ['NodeList', 'HTMLCollection'].forEach(function (n) {
    /* a list of ours is an array inside, and keeps the methods of one */
    var p = Object.create(Array.prototype);
    Object.defineProperty(p, 'constructor', { value: window[n], writable: true, configurable: true });
    Object.defineProperty(p, 'item', { value: function (i) { return this[i] || null; }, writable: true, configurable: true });
    Object.defineProperty(p, 'namedItem', { value: function (k) { return this.find(function (e) { return e.id === k || e.getAttribute('name') === k; }) || null; }, writable: true, configurable: true });
    window[n].prototype = p;
  });
  (function () {                                /* element.attributes: also by name */
    var p = Object.create(Array.prototype), own = { item: function (i) { return this[i] || null; },
      getNamedItem: function (k) { k = String(k).toLowerCase(); return this.find(function (a) { return a.name === k; }) || null; },
      setNamedItem: function (a) { return this.__rexxmasOf.setAttributeNode(a); },
      removeNamedItem: function (k) {
        var a = this.getNamedItem(k);
        if (!a) throw new DOMException('There is no attribute ' + k, 'NotFoundError');
        this.__rexxmasOf.removeAttribute(k);
        return a;
      } };
    own.constructor = window.NamedNodeMap;
    Object.keys(own).forEach(function (k) { Object.defineProperty(p, k, { value: own[k], writable: true, configurable: true }); });
    window.NamedNodeMap.prototype = p;
  })();
  Object.defineProperty(window.DOMTokenList.prototype, 'toString', { value: function () { return this.value; }, writable: true, configurable: true });
  [['forEach', function (f, me) { for (var i = 0; i < this.length; i++) f.call(me, this.item(i), i, this); }],
   ['values', function () { var a = []; for (var i = 0; i < this.length; i++) a.push(this.item(i)); return a.values(); }],
   [Symbol.iterator, function () { return this.values(); }]].forEach(function (m) {
    Object.defineProperty(window.DOMTokenList.prototype, m[0], { value: m[1], writable: true, configurable: true }); });
  /* no font is ever loaded here: whoever waits for them may go on */
  if (!document.fonts) document.fonts = { ready: Promise.resolve(null), status: 'loaded', size: 0, check: function () { return true; }, load: function () { return Promise.resolve([]); },
    add: function () {}, forEach: function () {}, addEventListener: function () {}, removeEventListener: function () {} };
  window.HTMLScriptElement.prototype.noModule = false;
  window.Option = function Option(text, value, standard, chosen) {
    var o = document.createElement('option');
    if (text !== undefined) o.textContent = text;
    if (value !== undefined) o.value = value;
    if (standard) o.defaultSelected = true;
    if (chosen) o.selected = true;
    return o;
  };
  window.Option.prototype = window.HTMLOptionElement.prototype;
  window.Image = function (w, h) { var i = document.createElement('img'); if (w !== undefined) i.width = w; if (h !== undefined) i.height = h; return i; };

  /* Libraries take the functions of a node from its prototype and call them
     later. The node itself answers; these only pass the question on. */
  function lend(proto, readable, callable) {
    readable.split(' ').forEach(function (n) {
      var asking = null;
      Object.defineProperty(proto, n, {
        get: function () { if (asking === this) return null; asking = this; try { return this[n]; } finally { asking = null; } },
        set: function (v) { if (asking === this) return; asking = this; try { this[n] = v; } finally { asking = null; } },
        configurable: true, enumerable: true
      });
    });
    callable.split(' ').forEach(function (n) {
      var f = function () { var own = this[n]; if (own === f || typeof own !== 'function') throw new TypeError('Illegal invocation'); return own.apply(this, arguments); };
      proto[n] = f;
    });
  }
  lend(Node.prototype, 'nodeType nodeName nodeValue parentNode childNodes firstChild lastChild nextSibling previousSibling ownerDocument textContent', 'appendChild removeChild insertBefore replaceChild cloneNode contains hasChildNodes compareDocumentPosition normalize isSameNode isEqualNode getRootNode');
  lend(El.prototype, 'attributes innerHTML outerHTML className', 'getAttribute setAttribute removeAttribute hasAttribute querySelector querySelectorAll getElementsByTagName getElementsByClassName matches closest remove insertAdjacentHTML insertAdjacentElement insertAdjacentText append prepend before after replaceWith replaceChildren hasAttributes getAttributeNames getAttributeNode setAttributeNode removeAttributeNode getAttributeNS setAttributeNS removeAttributeNS hasAttributeNS toggleAttribute attachShadow webkitMatchesSelector getElementsByTagNameNS getBoundingClientRect getClientRects scrollIntoView scrollTo scrollBy');

  /* walking through a tree */
  window.NodeFilter = { FILTER_ACCEPT: 1, FILTER_REJECT: 2, FILTER_SKIP: 3, SHOW_ALL: 4294967295, SHOW_ELEMENT: 1, SHOW_ATTRIBUTE: 2, SHOW_TEXT: 4, SHOW_CDATA_SECTION: 8, SHOW_PROCESSING_INSTRUCTION: 64, SHOW_COMMENT: 128, SHOW_DOCUMENT: 256, SHOW_DOCUMENT_FRAGMENT: 1024 };
  function walker(root, show, filter) {
    show = show === undefined || show === null ? 4294967295 : show >>> 0;
    function verdict(n) {
      if (Math.floor(show / Math.pow(2, n.nodeType - 1)) % 2 !== 1) return 3;
      return !filter ? 1 : Number(typeof filter === 'function' ? filter(n) : filter.acceptNode(n));
    }
    function after(n, skip) {                      /* the next one in the order of the text */
      var c = skip ? null : n.firstChild;
      if (c) return c;
      while (n && n !== root) { if (n.nextSibling) return n.nextSibling; n = n.parentNode; }
      return null;
    }
    function before(n) {
      if (n === root) return null;
      var p = n.previousSibling;
      if (!p) return n.parentNode;
      while (p.lastChild) p = p.lastChild;
      return p;
    }
    function shown(n) {                            /* no rejected parent, and accepted */
      for (var p = n.parentNode; p && n !== root && p !== root; p = p.parentNode) if (verdict(p) === 2) return false;
      return verdict(n) === 1;
    }
    return { verdict: verdict, after: after, before: before, shown: shown, show: show };
  }
  define('TreeWalker'); define('NodeIterator');
  function treeWalker(root, show, filter) {
    var w = walker(root, show, filter), t = Object.create(window.TreeWalker.prototype);
    t.root = t.currentNode = root; t.whatToShow = w.show; t.filter = filter || null;
    function go(n) { if (n) t.currentNode = n; return n || null; }
    t.nextNode = function () {
      var n = t.currentNode, skip = false;
      while ((n = w.after(n, skip))) { var v = w.verdict(n); if (v === 1) return go(n); skip = v === 2; }
      return null;
    };
    t.previousNode = function () { var n = t.currentNode; while ((n = w.before(n))) if (w.shown(n)) return go(n); return null; };
    t.parentNode = function () { var n = t.currentNode; while (n && n !== root) { n = n.parentNode; if (n && w.verdict(n) === 1) return go(n); } return null; };
    function child(first, step) { return function () { for (var n = t.currentNode[first]; n; n = n[step]) if (w.verdict(n) === 1) return go(n); return null; }; }
    t.firstChild = child('firstChild', 'nextSibling'); t.lastChild = child('lastChild', 'previousSibling');
    t.nextSibling = child('nextSibling', 'nextSibling'); t.previousSibling = child('previousSibling', 'previousSibling');
    return t;
  }
  function nodeIterator(root, show, filter) {
    var w = walker(root, show, filter), t = Object.create(window.NodeIterator.prototype), last = null, done = false;
    t.root = root; t.whatToShow = w.show; t.filter = filter || null; t.referenceNode = root;
    /* The one just given may have been taken out of the tree since: then go on
       from the last one before it that is still there, as a cleaner of HTML
       relies on - what it is not shown it does not clean. */
    var trail = [];
    function there(n) { while (n && n !== root) n = n.parentNode; return n === root; }
    t.nextNode = function () {
      var n;
      if (!done) { done = true; n = root; }
      else { while (trail.length && !there(trail[trail.length - 1])) trail.pop(); n = trail.length ? w.after(trail[trail.length - 1]) : null; }
      for (; n; n = w.after(n)) { trail.push(n); if (w.verdict(n) === 1) { last = t.referenceNode = n; return n; } }
      return null;
    };
    t.previousNode = function () { while (trail.length) { last = trail.pop(); if (there(last) && w.verdict(last) === 1) { t.referenceNode = last; return last; } } done = false; return null; };
    t.detach = function () {};
    return t;
  }
  document.createTreeWalker = treeWalker; document.createNodeIterator = nodeIterator;

  /* XPath as far as pages use it: steps with / and //, names, and in brackets
     a place, @a, @a="b", starts-with(), contains(), text(), name(), and, or */
  function xpath(text) {
    var src = String(text), at = 0;
    function no() { throw new SyntaxError('XPath: not understood here: ' + src); }
    function blank() { while (/\s/.test(src.charAt(at))) at++; }
    function take(s) { blank(); if (src.substr(at, s.length) !== s) return false; at += s.length; return true; }
    function word() { blank(); var m = /^[A-Za-z_*][\w:.\-]*/.exec(src.slice(at)); if (!m) no(); at += m[0].length; return m[0]; }
    function value() {
      blank();
      var c = src.charAt(at), end;
      if (c === '"' || c === "'") { end = src.indexOf(c, at + 1); if (end < 0) no(); c = src.slice(at + 1, end); at = end + 1; return function () { return c; }; }
      if (take('@')) {
        c = word();
        if (c !== '*') return function (n) { return n.getAttribute ? n.getAttribute(c) : null; };
        var inner = take('[') ? either() : null;
        if (inner && !take(']')) no();
        return function (n) { var a = n.attributes || [], i; for (i = 0; i < a.length; i++) if (!inner || inner(a[i])) return a[i].value || ' '; return null; };
      }
      if (take('text()')) return function (n) { for (var c = n.firstChild; c; c = c.nextSibling) if (c.nodeType === 3) return c.nodeValue; return null; };
      if (take('normalize-space(')) { var v = src.charAt(at) === ')' ? function (n) { return n.textContent; } : value(); if (!take(')')) no(); return function (n) { return String(v(n) || '').trim().replace(/\s+/g, ' '); }; }
      if (take('name()') || take('local-name()')) return function (n) { return n.nodeType === 2 ? n.name : n.nodeName.toLowerCase(); };
      if (take('.')) return function (n) { return n.nodeType === 2 ? n.value : n.textContent; };
      no();
    }
    function test() {
      blank();
      var f, a, b;
      if (take('not(')) { f = either(); if (!take(')')) no(); return function (n, i) { return !f(n, i); }; }
      if (take('(')) { f = either(); if (!take(')')) no(); return f; }
      if ((f = /^\d+/.exec(src.slice(at)))) { at += f[0].length; a = Number(f[0]); return function (n, i) { return i === a; }; }
      if ((f = /^(starts-with|contains)\(/.exec(src.slice(at)))) {
        at += f[0].length; a = value(); if (!take(',')) no(); b = value(); if (!take(')')) no();
        return f[1] === 'contains' ? function (n) { return String(a(n) || '').indexOf(b(n)) >= 0; } : function (n) { return String(a(n) || '').indexOf(b(n)) === 0; };
      }
      a = value();
      if (take('!=')) { b = value(); return function (n) { var v = a(n); return v !== null && v !== b(n); }; }
      if (take('=')) { b = value(); return function (n) { return a(n) === b(n); }; }
      return function (n) { var v = a(n); return v !== null && v !== ''; };
    }
    function both() { var f = test(), g; while (take('and ')) { g = (function (x, y) { return function (n, i) { return x(n, i) && y(n, i); }; })(f, test()); f = g; } return f; }
    function either() { var f = both(), g; while (take('or ')) { g = (function (x, y) { return function (n, i) { return x(n, i) || y(n, i); }; })(f, both()); f = g; } return f; }
    var steps = [], whole = false, deep, step;
    blank();
    if (src.charAt(at) === '/') whole = true; else if (src.charAt(at) === '.' && src.charAt(at + 1) === '/') at++;
    while (blank(), at < src.length) {
      deep = take('//'); if (!deep && !take('/') && steps.length) no();
      step = { deep: deep, name: word().toLowerCase(), tests: [] };
      while (take('[')) { step.tests.push(either()); if (!take(']')) no(); }
      steps.push(step);
    }
    if (!steps.length) no();
    return function (from) {
      var now = [whole ? (from.nodeType === 9 ? from : from.ownerDocument) : from];
      steps.forEach(function (s) {
        var next = [];
        now.forEach(function (n) {
          var kids = s.deep ? n.querySelectorAll(s.name) : [].filter.call(n.childNodes, function (c) { return c.nodeType === 1 && (s.name === '*' || c.nodeName.toLowerCase() === s.name); });
          var list = [].slice.call(kids);
          s.tests.forEach(function (t) {
            var seen = [], count = [];
            list = list.filter(function (c, i) {
              if (s.deep) { var k = seen.indexOf(c.parentNode); if (k < 0) { k = seen.push(c.parentNode) - 1; count[k] = 0; } i = count[k]++; }
              return t(c, i + 1);
            });
          });
          list.forEach(function (c) { if (next.indexOf(c) < 0) next.push(c); });
        });
        now = next;
      });
      return now;
    };
  }
  function xresult(list, type) {
    var i = 0, r = Object.create(window.XPathResult.prototype);
    r.resultType = type || 4; r.snapshotLength = list.length; r.singleNodeValue = list[0] || null; r.numberValue = list.length; r.booleanValue = list.length > 0; r.stringValue = list.length ? list[0].textContent : '';
    r.iterateNext = function () { return list[i++] || null; };
    r.snapshotItem = function (k) { return list[k] || null; };
    return r;
  }
  var kinds = define('XPathResult');
  ['ANY_TYPE', 'NUMBER_TYPE', 'STRING_TYPE', 'BOOLEAN_TYPE', 'UNORDERED_NODE_ITERATOR_TYPE', 'ORDERED_NODE_ITERATOR_TYPE', 'UNORDERED_NODE_SNAPSHOT_TYPE', 'ORDERED_NODE_SNAPSHOT_TYPE', 'ANY_UNORDERED_NODE_TYPE', 'FIRST_ORDERED_NODE_TYPE'].forEach(function (n, i) { kinds[n] = i; });
  window.XPathEvaluator = function XPathEvaluator() {};
  window.XPathEvaluator.prototype.createExpression = function (t) { var f = xpath(t); return { evaluate: function (n, type) { return xresult(f(n), type); } }; };
  window.XPathEvaluator.prototype.evaluate = document.evaluate = function (t, n, resolver, type) { return xresult(xpath(t)(n || document), type); };

  var Ev = define('Event', null, function Event(type, how) { return event(type, how, '', new.target); });
  function event(type, how, more, made) {
    if (type === undefined) throw new TypeError('Event: a type is needed');
    var e = document.createEvent('Event');
    how = how || {};
    e.initEvent(String(type), !!how.bubbles, !!how.cancelable);
    e.markFromScript(); e.composed = !!how.composed;
    (more || '').split(' ').forEach(function (k) {
      if (k) e[k] = how[k] !== undefined ? how[k] : /Key$/.test(k) ? false : /^(button|buttons|clientX|clientY|keyCode)$/.test(k) ? 0 : /^(key|code|inputType)$/.test(k) ? '' : null;
    });
    /* class Saved extends Event { }: new Saved is one of its class */
    if (made && made.prototype !== Object.getPrototypeOf(e)) Object.setPrototypeOf(e, made.prototype);
    return e;
  }
  Ev.NONE = 0; Ev.CAPTURING_PHASE = 1; Ev.AT_TARGET = 2; Ev.BUBBLING_PHASE = 3;
  define('CustomEvent', Ev, function (t, h) { return event(t, h, 'detail', new.target); });
  define('UIEvent', Ev, function (t, h) { return event(t, h, 'detail view', new.target); });
  define('MouseEvent', window.UIEvent, function (t, h) { return event(t, h, 'detail view button buttons clientX clientY relatedTarget ctrlKey shiftKey altKey metaKey', new.target); });
  define('PointerEvent', window.MouseEvent, function (t, h) { return event(t, h, 'detail view button buttons clientX clientY relatedTarget ctrlKey shiftKey altKey metaKey pointerId pointerType isPrimary', new.target); });
  define('KeyboardEvent', window.UIEvent, function (t, h) { return event(t, h, 'detail view key code keyCode ctrlKey shiftKey altKey metaKey', new.target); });
  define('FocusEvent', window.UIEvent, function (t, h) { return event(t, h, 'relatedTarget', new.target); });
  define('InputEvent', window.UIEvent, function (t, h) { return event(t, h, 'data inputType', new.target); });

  /* An EventTarget that a script made is of the engine, the events of a page are
     of its document: such an event is given to the listeners from here. */
  (function (P) {
    var lists = new WeakMap(), add = P.addEventListener, take = P.removeEventListener, send = P.dispatchEvent;
    function same(a, b) { return a.type === b.type && a.f === b.f && a.capture === b.capture; }
    function entry(type, f, how) { return { type: String(type), f: f, capture: !!(how && (how === true || how.capture)), once: !!(how && how.once), signal: how && how.signal }; }
    P.addEventListener = function (type, f, how) {
      add.apply(this, arguments);
      var l = lists.get(this), x = entry(type, f, how);
      if (!l) lists.set(this, l = []);
      if (f && !l.some(function (y) { return same(x, y); })) l.push(x);
    };
    P.removeEventListener = function (type, f, how) {
      take.apply(this, arguments);
      var x = entry(type, f, how);
      lists.set(this, (lists.get(this) || []).filter(function (y) { return !same(x, y); }));
    };
    P.dispatchEvent = function (e) {
      if (!(e instanceof Ev)) return send.call(this, e);
      var me = this;
      ['target', 'currentTarget'].forEach(function (k) { Object.defineProperty(e, k, { value: me, configurable: true }); });
      (lists.get(me) || []).slice().forEach(function (x) {
        if (x.type !== e.type || x.signal && x.signal.aborted) return;
        if (x.once) me.removeEventListener(x.type, x.f, x.capture);
        try { if (typeof x.f === 'function') x.f.call(me, e); else x.f.handleEvent(e); } catch (wrong) { setTimeout(function () { throw wrong; }, 0); }
      });
      return !e.defaultPrevented;
    };
  })(EventTarget.prototype);

  /* events that are only made, or that come from here: name, above it, what it holds */
  [['WheelEvent', 'MouseEvent', 'detail view button buttons clientX clientY ctrlKey shiftKey altKey metaKey deltaX deltaY deltaZ deltaMode'], ['DragEvent', 'MouseEvent', 'dataTransfer'],
   ['TouchEvent', 'UIEvent', 'touches targetTouches changedTouches'], ['CompositionEvent', 'UIEvent', 'data'], ['HashChangeEvent', 'Event', 'oldURL newURL'],
   ['PopStateEvent', 'Event', 'state'], ['ProgressEvent', 'Event', 'lengthComputable loaded total'], ['StorageEvent', 'Event', 'key oldValue newValue url storageArea'],
   ['PageTransitionEvent', 'Event', 'persisted'], ['AnimationEvent', 'Event', 'animationName elapsedTime pseudoElement'], ['TransitionEvent', 'Event', 'propertyName elapsedTime pseudoElement'],
   ['SubmitEvent', 'Event', 'submitter'], ['FormDataEvent', 'Event', 'formData'], ['ToggleEvent', 'Event', 'oldState newState'], ['ClipboardEvent', 'Event', 'clipboardData'], ['BeforeUnloadEvent', 'Event', '']].forEach(function (d) {
    define(d[0], window[d[1]], function (t, h) { return event(t, h, d[2], new.target); });
  });
  (function () {                                /* form.elements.size: its value is that of the one that is on */
    define('RadioNodeList');
    var p = Object.create(window.NodeList.prototype), q = Object.create(window.NodeList.prototype);
    function radio(e) { return e.tagName === 'INPUT' && e.type === 'radio'; }
    Object.defineProperty(p, 'constructor', { value: window.RadioNodeList, writable: true, configurable: true });
    Object.defineProperty(p, 'value', { get: function () { var on = this.find(function (e) { return radio(e) && e.checked; }); return on ? on.value : ''; },
      set: function (v) { var to = this.find(function (e) { return radio(e) && e.value === String(v); }); if (to) to.checked = true; }, configurable: true });
    window.RadioNodeList.prototype = p;
    define('FileList'); Object.defineProperty(q, 'constructor', { value: window.FileList, writable: true, configurable: true }); window.FileList.prototype = q;
  })();
  ['HTMLAnchorElement', 'HTMLAreaElement'].forEach(function (n) { if (window[n]) Object.defineProperty(window[n].prototype, 'toString', { value: function () { return this.href; }, writable: true, configurable: true }); });
  Object.defineProperty(window, '__rexxmasPart', { value: function (href, part, text) { var u = new URL(href); u[part] = text; return u.href; } });
  (function (P) {                               /* dates and times as numbers */
    var day = 864e5;
    function num(e) {
      var v = e.value, m;
      if (v === '') return NaN;
      switch (e.type) {
        case 'number': case 'range': return Number(v);
        case 'date': return Date.parse(v);
        case 'datetime-local': return Date.parse(v + 'Z');
        case 'time': return Date.parse('1970-01-01T' + v + 'Z');
        case 'month': m = v.split('-'); return (m[0] - 1970) * 12 + (m[1] - 1);
        case 'week': m = v.split('-W'); m = Date.UTC(+m[0], 0, 4) + (m[1] - 1) * 7 * day; return m - (new Date(m).getUTCDay() + 6) % 7 * day;
      }
      return NaN;
    }
    function two(n) { return (n < 10 ? '0' : '') + n; }
    function text(type, n) {
      var d = new Date(n), s;
      switch (type) {
        case 'date': return d.toISOString().slice(0, 10);
        case 'datetime-local': s = d.toISOString().slice(0, 23); break;
        case 'time': s = d.toISOString().slice(11, 23); break;
        case 'month': return 1970 + Math.floor(n / 12) + '-' + two((n % 12 + 12) % 12 + 1);
        case 'week': d = new Date(n + (3 - (d.getUTCDay() + 6) % 7) * day); return d.getUTCFullYear() + '-W' + two(1 + Math.floor((d - Date.UTC(d.getUTCFullYear(), 0, 1)) / day / 7));
      }
      return s.replace(/(:00)?\.000$/, '');
    }
    function able(e, types) { if (types.indexOf(e.type) < 0) throw new DOMException('A field of type ' + e.type + ' has no such value', 'InvalidStateError'); }
    Object.defineProperty(P, 'valueAsNumber', { get: function () { return num(this); }, set: function (n) {
      able(this, ['number', 'range', 'date', 'datetime-local', 'time', 'month', 'week']);
      this.value = isNaN(n) ? '' : this.type === 'number' || this.type === 'range' ? String(+n) : text(this.type, +n); }, configurable: true });
    Object.defineProperty(P, 'valueAsDate', { get: function () {
      if (['date', 'time', 'month', 'week'].indexOf(this.type) < 0) return null;
      var n = num(this); if (isNaN(n)) return null;
      return new Date(this.type === 'month' ? Date.UTC(1970, n) : n); }, set: function (d) {
      able(this, ['date', 'time', 'month', 'week']);
      this.value = d === null ? '' : this.type === 'month' ? d.toISOString().slice(0, 7) : text(this.type, +d); }, configurable: true });
    Object.defineProperty(P, 'list', { get: function () {
      var id = this.getAttribute('list'), l = id ? document.getElementById(id) : null;
      return l && l.tagName === 'DATALIST' ? l : null; }, configurable: true });
  })(window.HTMLInputElement.prototype);
  /* What belongs to a class can be asked of the class: libraries such as DOMPurify take the getters from there,
     so that a field named "childNodes" in a form does not deceive them */
  (function (all) {
    for (var n in all) if (window[n]) all[n].split(' ').forEach(function (k) {
      var P = window[n].prototype;
      if (!Object.getOwnPropertyDescriptor(P, k)) Object.defineProperty(P, k, {
        get: function () { return this.ownPart(k); }, set: function (v) { this.ownPart(k, v); }, enumerable: false, configurable: true });
    });
  })({
    Node: 'nodeType nodeName nodeValue textContent parentNode parentElement childNodes firstChild lastChild previousSibling nextSibling ownerDocument isConnected baseURI',
    Element: 'tagName localName namespaceURI prefix id className classList attributes innerHTML outerHTML children firstElementChild lastElementChild nextElementSibling previousElementSibling childElementCount shadowRoot scrollTop scrollLeft scrollWidth scrollHeight clientWidth clientHeight clientTop clientLeft',
    HTMLElement: 'style dataset innerText title lang dir hidden tabIndex offsetWidth offsetHeight offsetTop offsetLeft offsetParent',
    HTMLAnchorElement: 'href', HTMLImageElement: 'src', HTMLScriptElement: 'src', HTMLIFrameElement: 'src', HTMLLinkElement: 'href',
    HTMLInputElement: 'type name defaultValue defaultChecked disabled form', HTMLSelectElement: 'options selectedIndex', HTMLFormElement: 'elements action method', HTMLTemplateElement: 'content',
    CharacterData: 'data length'
  });
  /* React and others take the value of a field by its class's own getter and setter, and put theirs before them */
  [['HTMLInputElement', 'value'], ['HTMLInputElement', 'checked'], ['HTMLTextAreaElement', 'value'], ['HTMLSelectElement', 'value']].forEach(function (x) {
    var P = window[x[0]] && window[x[0]].prototype, k = x[1];
    if (P) Object.defineProperty(P, k, { get: function () { return this.ownPart(k); }, set: function (v) { this.ownPart(k, v); }, enumerable: true, configurable: true });
  });
  Object.defineProperty(window.HTMLProgressElement.prototype, 'position', { get: function () { return this.hasAttribute('value') ? this.value / this.max : -1; }, configurable: true });
  ['Location', 'Navigator', 'Screen', 'DOMStringMap', 'ValidityState', 'HTMLFormControlsCollection', 'RadioNodeList', 'HTMLOptionsCollection', 'FileList'].forEach(function (n) { if (!window[n]) define(n); });
  define('SVGSVGElement', window.SVGElement); define('XMLDocument', window.Document);
  define('DOMRect', null, function DOMRect(x, y, w, h) { this.x = +x || 0; this.y = +y || 0; this.width = +w || 0; this.height = +h || 0; });
  [['left', function () { return Math.min(this.x, this.x + this.width); }], ['top', function () { return Math.min(this.y, this.y + this.height); }], ['right', function () { return Math.max(this.x, this.x + this.width); }], ['bottom', function () { return Math.max(this.y, this.y + this.height); }]].forEach(function (g) { Object.defineProperty(window.DOMRect.prototype, g[0], { get: g[1], configurable: true }); });
  window.Audio = function Audio(src) { var a = document.createElement('audio'); if (src !== undefined) a.src = src; return a; };
  Ev.prototype.initUIEvent = function (t, b, c, view, detail) { this.initEvent(t, b, c); this.view = view; this.detail = detail; };
  Ev.prototype.initMouseEvent = function (t, b, c, view, detail, sx, sy, cx, cy, ctrl, alt, shift, meta, button, other) {
    this.initEvent(t, b, c); var e = this;
    [['view', view], ['detail', detail], ['screenX', sx], ['screenY', sy], ['clientX', cx], ['clientY', cy], ['ctrlKey', !!ctrl], ['altKey', !!alt], ['shiftKey', !!shift], ['metaKey', !!meta], ['button', button || 0], ['relatedTarget', other || null]].forEach(function (p) { e[p[0]] = p[1]; });
  };
  /* console: what the engine has not. They must not fail; group and time say nothing of use here */
  ['group', 'groupCollapsed', 'trace', 'dirxml'].forEach(function (k) { if (typeof console[k] !== 'function') console[k] = function () { if (arguments.length) console.log.apply(console, arguments); }; });
  ['groupEnd', 'clear', 'countReset', 'time', 'timeEnd', 'timeLog', 'timeStamp', 'profile', 'profileEnd'].forEach(function (k) { if (typeof console[k] !== 'function') console[k] = function () {}; });
  /* performance: marks and measures are kept */
  (function (P) {
    var all = [];
    function entry(type, name, start, length, detail) { var e = { name: String(name), entryType: type, startTime: start, duration: length, detail: detail === undefined ? null : detail, toJSON: function () { return Object.assign({}, this); } }; all.push(e); return e; }
    function when(x, other) { if (x === undefined) return other; if (typeof x === 'number') return x; for (var i = all.length - 1; i >= 0; i--) if (all[i].name === x && all[i].entryType === 'mark') return all[i].startTime; throw new DOMException("There is no mark '" + x + "'", 'SyntaxError'); }
    P.mark = function (name, o) { return entry('mark', name, o && o.startTime !== undefined ? o.startTime : P.now(), 0, o && o.detail); };
    P.measure = function (name, a, b) { var o = a && typeof a === 'object' ? a : { start: a, end: b }, s = when(o.start, 0), e = when(o.end, P.now()); return entry('measure', name, s, e - s, o.detail); };
    P.getEntries = function () { return all.slice(); };
    P.getEntriesByName = function (n, t) { return all.filter(function (e) { return e.name === n && (!t || e.entryType === t); }); };
    P.getEntriesByType = function (t) { return all.filter(function (e) { return e.entryType === t; }); };
    P.clearMarks = function (n) { all = all.filter(function (e) { return e.entryType !== 'mark' || n !== undefined && e.name !== n; }); };
    P.clearMeasures = function (n) { all = all.filter(function (e) { return e.entryType !== 'measure' || n !== undefined && e.name !== n; }); };
  })(performance);
  /* files and blobs that a page reads itself */
  var Reader = define('FileReader', EventTarget, function FileReader() { var o = new EventTarget(); Object.setPrototypeOf(o, (new.target || Reader).prototype); o.readyState = 0; o.result = null; o.error = null; return o; });
  Reader.EMPTY = 0; Reader.LOADING = 1; Reader.DONE = 2;
  function reads(work) {
    return function (blob) {
      var me = this;
      if (me.readyState === 1) throw new DOMException('It is reading already', 'InvalidStateError');
      if (!blob || typeof blob.arrayBuffer !== 'function') throw new TypeError('FileReader: a blob is needed');
      me.readyState = 1; me.result = null; var round = me.__round = (me.__round || 0) + 1;
      function say(t) { var e = new window.ProgressEvent(t); if (typeof me['on' + t] === 'function') me['on' + t](e); me.dispatchEvent(e); }
      blob.arrayBuffer().then(function (b) { return work(new Uint8Array(b), blob); }).then(function (v) { setTimeout(function () { if (me.__round !== round) return; me.readyState = 2; me.result = v; say('load'); say('loadend'); }, 0); },
        function (wrong) { me.readyState = 2; me.error = wrong; say('error'); say('loadend'); });
    };
  }
  function binary(b) { var s = ''; for (var i = 0; i < b.length; i++) s += String.fromCharCode(b[i]); return s; }
  Reader.prototype.readAsText = reads(function (b) { return new TextDecoder().decode(b); });
  Reader.prototype.readAsArrayBuffer = reads(function (b) { return b.buffer; });
  Reader.prototype.readAsBinaryString = reads(binary);
  Reader.prototype.readAsDataURL = reads(function (b, blob) { return 'data:' + (blob.type || 'application/octet-stream') + ';base64,' + btoa(binary(b)); });
  Reader.prototype.abort = function () { this.__round = (this.__round || 0) + 1; this.readyState = 2; this.result = null; };
  (function () {                                /* an address for a blob: it names it, nothing is fetched by it */
    var kept = {}, n = 0;
    URL.createObjectURL = function (b) { if (!b || b.size === undefined) throw new TypeError('createObjectURL: a blob is needed'); var u = 'blob:' + location.origin + '/' + crypto.randomUUID(); kept[u] = b; return u; };
    URL.revokeObjectURL = function (u) { delete kept[u]; };
  })();
  if (!Response.prototype.formData) Response.prototype.formData = function () {
    var type = this.headers.get('content-type') || '';
    return this.text().then(function (t) {
      var f = new FormData();
      if (/urlencoded/i.test(type)) { new URLSearchParams(t).forEach(function (v, k) { f.append(k, v); }); return f; }
      var mark = /boundary="?([^";]+)/i.exec(type);
      if (!mark) throw new TypeError('This answer is no form');
      t.split('--' + mark[1]).slice(1, -1).forEach(function (p) { var at = p.indexOf('\r\n\r\n'), name = /name="([^"]*)"/i.exec(p.slice(0, at)); if (name) f.append(name[1], p.slice(at + 4).replace(/\r\n$/, '')); });
      return f;
    });
  };

  /* what changes in the page is kept for who watches it, and told when the script has ended */
  var watchers = 0;
  var MO = define('MutationObserver', null, function MutationObserver(f) {
    if (typeof f !== 'function') throw new TypeError('MutationObserver: a function is needed');
    var me = this, id = ++watchers, kept = [], asked = false;
    function tell() {
      asked = false;
      if (!kept.length) return;
      var all = kept; kept = [];
      try { f.call(me, all, me); } catch (wrong) { setTimeout(function () { throw wrong; }, 0); }
    }
    function note(type, target, name, old, added, removed, before, after) {
      var r = Object.create(MR.prototype);
      r.type = type; r.target = target; r.attributeName = name; r.attributeNamespace = null; r.oldValue = old;
      r.addedNodes = added; r.removedNodes = removed; r.previousSibling = before; r.nextSibling = after;
      kept.push(r);
      if (!asked) { asked = true; queueMicrotask(tell); }
    }
    Object.defineProperty(this, '__rexxmasWatch', { value: {
      add: function (node, how, names) { document.watchNode(id, node, how, names, note); },
      end: function () { kept = []; document.unwatchAll(id); },
      take: function () { var all = kept; kept = []; return all; }
    } });
  });
  var MR = define('MutationRecord');
  MO.prototype.observe = function (node, o) {
    o = o || {};
    if (!node || !node.nodeType) throw new TypeError('MutationObserver.observe: a node is needed');
    var a = o.attributes === undefined ? o.attributeOldValue !== undefined || o.attributeFilter !== undefined : !!o.attributes;
    var c = o.characterData === undefined ? o.characterDataOldValue !== undefined : !!o.characterData;
    if (!a && !c && !o.childList) throw new TypeError('MutationObserver.observe: nothing is asked for');
    var how = [a && 'attributes', a && o.attributeOldValue && 'attributesOld', c && 'characterData', c && o.characterDataOldValue && 'characterDataOld', o.childList && 'childList', o.subtree && 'subtree'].filter(Boolean).join(' ');
    this.__rexxmasWatch.add(node, how, o.attributeFilter ? Array.from(o.attributeFilter).join(' ') : '*');
  };
  MO.prototype.disconnect = function () { this.__rexxmasWatch.end(); };
  MO.prototype.takeRecords = function () { return this.__rexxmasWatch.take(); };
  window.WebKitMutationObserver = MO;
  /* The whole page is in view here and nothing moves: what is watched is reported once, when
     the script has ended, as in view and with its size. Pages wait for that to fetch a picture
     or a part. A page that adds to itself each time it is told (an endless list) is told so
     in ROUNDS turns only, afterwards that the new thing is out of view. */
  function watcher(name, entry, both) {
    var rounds = 0, ROUNDS = 3;
    var f = define(name, null, function (tell, how) {
      if (typeof tell !== 'function') throw new TypeError(name + ': a function is needed');
      how = how || {};
      var me = this, on = new Set(), news = [], asked = false;
      function report() {
        asked = false;
        var all = news.filter(function (n) { return on.has(n); });
        news = [];
        if (!all.length) return;
        var seen = rounds++ < ROUNDS * 20 && me.__turns++ < ROUNDS;
        tell.call(me, all.map(function (n) { return entry(n, seen); }), me);
      }
      Object.defineProperty(this, '__turns', { value: 0, writable: true });
      Object.defineProperty(this, '__watch', { value: {
        add: function (n) { if (on.has(n)) return; on.add(n); news.push(n); if (!asked) { asked = true; setTimeout(report, 0); } },
        drop: function (n) { on.delete(n); }, end: function () { on.clear(); news = []; } } });
      if (both) { this.root = how.root || null; this.rootMargin = how.rootMargin || '0px'; this.thresholds = [].concat(how.threshold === undefined ? 0 : how.threshold); }
    });
    f.prototype.observe = function (n) {
      if (!n || n.nodeType !== 1) throw new TypeError(name + '.observe: an element is needed');
      this.__watch.add(n);
    };
    f.prototype.unobserve = function (n) { this.__watch.drop(n); };
    f.prototype.disconnect = function () { this.__watch.end(); };
    f.prototype.takeRecords = function () { return []; };
  }
  function lazily(o, parts) { Object.keys(parts).forEach(function (k) { Object.defineProperty(o, k, { get: parts[k], enumerable: true, configurable: true }); }); return o; }
  watcher('IntersectionObserver', function (n, seen) {
    var box = function () { return n.getBoundingClientRect(); };
    return lazily({ target: n, isIntersecting: seen, isVisible: seen, intersectionRatio: seen ? 1 : 0, time: performance.now() },
      { boundingClientRect: box, intersectionRect: box, rootBounds: function () { return document.documentElement.getBoundingClientRect(); } });
  }, true);
  define('IntersectionObserverEntry'); window.IntersectionObserverEntry.prototype.intersectionRatio = 0; window.IntersectionObserverEntry.prototype.isIntersecting = false;
  watcher('ResizeObserver', function (n) {
    function size() { var r = n.getBoundingClientRect(); return [{ inlineSize: r.width, blockSize: r.height }]; }
    return lazily({ target: n }, { contentRect: function () { return n.getBoundingClientRect(); }, contentBoxSize: size, borderBoxSize: size, devicePixelContentBoxSize: size });
  });
  /* this one has nothing to tell */
  (function () {
    var f = define('PerformanceObserver', null, function () {});
    f.supportedEntryTypes = [];
    f.prototype.observe = f.prototype.unobserve = f.prototype.disconnect = function () {};
    f.prototype.takeRecords = function () { return []; };
  })();
  window.requestAnimationFrame = function (f) { return setTimeout(function () { f(performance.now()); }, 16); };
  window.cancelAnimationFrame = function (id) { clearTimeout(id); };
  window.requestIdleCallback = function (f) { return setTimeout(function () { f({ didTimeout: false, timeRemaining: function () { return 10; } }); }, 1); };
  window.cancelIdleCallback = window.cancelAnimationFrame;
  window.matchMedia = function (q) {
    return { matches: false, media: String(q), onchange: null, addListener: function () {}, removeListener: function () {}, addEventListener: function () {}, removeEventListener: function () {}, dispatchEvent: function () { return false; } };
  };
  (function () {                                /* what a script has selected; a person selects nothing here */
    var range = null;
    var S = define('Selection');
    function no(v, other) { return function () { return range ? v(range) : other; }; }
    [['rangeCount', no(function () { return 1; }, 0)], ['isCollapsed', no(function (r) { return r.collapsed; }, true)], ['type', no(function (r) { return r.collapsed ? 'Caret' : 'Range'; }, 'None')],
     ['anchorNode', no(function (r) { return r.startContainer; }, null)], ['anchorOffset', no(function (r) { return r.startOffset; }, 0)], ['focusNode', no(function (r) { return r.endContainer; }, null)], ['focusOffset', no(function (r) { return r.endOffset; }, 0)]].forEach(function (p) {
      Object.defineProperty(S.prototype, p[0], { get: p[1], configurable: true }); });
    var P = S.prototype;
    P.toString = function () { return range ? range.toString() : ''; };
    P.getRangeAt = function (i) { if (!range || i) throw new DOMException('There is no such range', 'IndexSizeError'); return range; };
    P.addRange = function (r) { if (!range) range = r; };
    P.removeAllRanges = P.empty = function () { range = null; };
    P.removeRange = function (r) { if (r === range) range = null; };
    P.collapse = P.setPosition = function (n, i) { if (!n) { range = null; return; } range = new window.Range(); range.setStart(n, i || 0); range.setEnd(n, i || 0); };
    P.collapseToStart = function () { if (range) range.collapse(true); };
    P.collapseToEnd = function () { if (range) range.collapse(false); };
    P.selectAllChildren = function (n) { range = new window.Range(); range.selectNodeContents(n); };
    P.setBaseAndExtent = function (a, i, b, k) { range = new window.Range(); range.setStart(a, i); range.setEnd(b, k); };
    P.extend = function (n, i) { if (range) range.setEnd(n, i || 0); };
    P.containsNode = function (n) { return !!range && range.intersectsNode(n); };
    P.deleteFromDocument = function () { if (range) range.deleteContents(); };
    var one = Object.create(P);
    window.getSelection = document.getSelection = function () { return one; };
  })();
  window.screen = { width: window.innerWidth, height: 600, availWidth: window.innerWidth, availHeight: 600, colorDepth: 24, pixelDepth: 24 };
  window.name = '';
  (function () {                                /* the addresses and states that a page gives itself */
    var all = [{ state: null, url: null }], at = 0;
    function put(how) {
      return function (s, title, url) {
        s = s === undefined ? null : structuredClone(s);
        if (url !== undefined && url !== null && !document.showAddress(String(url))) throw new DOMException('That address is not of this site', 'SecurityError');
        if (all[at].url === null) all[at].url = was;
        was = location.href;
        if (how) all.splice(++at, all.length, { state: s, url: was }); else all[at] = { state: s, url: was };
      };
    }
    var was = location.href;
    function go(n) {
      setTimeout(function () {
        if (!n || !all[at + n]) return;
        at += n; was = all[at].url; document.showAddress(was);
        var e = new Event('popstate'); e.state = all[at].state; window.dispatchEvent(e);
      }, 0);
    }
    var H = define('History');
    H.prototype.pushState = put(true); H.prototype.replaceState = put(false);
    H.prototype.go = go; H.prototype.back = function () { go(-1); }; H.prototype.forward = function () { go(1); };
    Object.defineProperty(H.prototype, 'state', { get: function () { return all[at].state; } });
    Object.defineProperty(H.prototype, 'length', { get: function () { return all.length; } });
    H.prototype.scrollRestoration = 'auto';
    window.history = Object.create(H.prototype);
  })();
  /* Elements of the page's own: customElements.define('x-menu', class extends HTMLElement { }).
     An element in the page becomes one of its class when the class is there (upgrade) and is
     told that it is in the page (connectedCallback); __rexxmasUpgrade does both for what is new. */
  var classes = {}, classNames = new Map(), watched = {}, asked = {}, building = [], isOwn = new WeakSet(), isIn = new WeakSet(), plainElement = document.createElement;
  var extended = {}, inPage = new Set();
  /* the name whose class an element takes: its tag, or for a built-in its is="name" */
  function nameFor(el) {
    var is = el.getAttribute('is');
    if (is && extended[is] === el.localName) return is;
    return extended[el.localName] ? '' : el.localName;
  }
  function later(wrong) { setTimeout(function () { throw wrong; }, 0); }
  function ownElement(made) {
    if (!made) throw new TypeError("Illegal constructor: use new");
    var top = building[building.length - 1];
    if (top && top.c === made && top.e) { var e = top.e; top.e = null; return e; }
    var name = classNames.get(made);
    if (!name) throw new TypeError('Illegal constructor');
    var el = plainElement.call(document, extended[name] || name);
    if (extended[name]) el.setAttribute('is', name);
    Object.setPrototypeOf(el, made.prototype);
    el.classOwns(namesOf(made));
    isOwn.add(el);
    watch(el, name);
    return el;
  }
  function namesOf(c) {
    var all = {}, p = c.prototype;
    for (; p && p !== Html.prototype && p !== Object.prototype; p = Object.getPrototypeOf(p)) Object.getOwnPropertyNames(p).forEach(function (n) { if (n !== 'constructor' && n.indexOf(' ') < 0) all[n] = 1; });
    return Object.keys(all).join(' ');
  }
  function watch(el, name) {
    var list = watched[name];
    if (!list.length || typeof el.attributeChangedCallback !== 'function') return;
    var set = el.setAttribute, remove = el.removeAttribute;
    el.setAttribute = function (n, v) { var was = this.getAttribute(n); set.call(this, n, v); if (list.indexOf(String(n).toLowerCase()) >= 0) this.attributeChangedCallback(n, was, String(v), null); };
    el.removeAttribute = function (n) { var was = this.getAttribute(n); remove.call(this, n); if (was !== null && list.indexOf(String(n).toLowerCase()) >= 0) this.attributeChangedCallback(n, was, null, null); };
    el.toggleAttribute = function (n, on) { var has = this.hasAttribute(n); if (on === undefined) on = !has; if (on && !has) this.setAttribute(n, ''); if (!on && has) this.removeAttribute(n); return !!on; };
  }
  function upgrade(el) {
    var name = nameFor(el), c = classes[name];
    if (!c || isOwn.has(el)) return 0;
    isOwn.add(el);
    Object.setPrototypeOf(el, c.prototype);
    el.classOwns(namesOf(c));
    building.push({ c: c, e: el });
    try { Reflect.construct(c, []); } catch (wrong) { later(wrong); } finally { building.pop(); }
    watch(el, name);
    if (typeof el.attributeChangedCallback === 'function') watched[name].forEach(function (n) {
      if (el.hasAttribute(n)) try { el.attributeChangedCallback(n, null, el.getAttribute(n), null); } catch (wrong) { later(wrong); } });
    return 1;
  }
  function arrive(el) {
    var n = upgrade(el);
    if (isIn.has(el) || !isOwn.has(el) || !el.isConnected) return n;
    isIn.add(el); inPage.add(el);
    if (typeof el.connectedCallback === 'function') try { el.connectedCallback(); } catch (wrong) { later(wrong); }
    return n + 1;
  }
  function leave(el) {
    if (!isIn.has(el)) return 0;
    isIn.delete(el); inPage.delete(el);
    if (typeof el.disconnectedCallback === 'function') try { el.disconnectedCallback(); } catch (wrong) { later(wrong); }
    return 1;
  }
  function came(list) { Array.from(list).forEach(function (el) { if (classes[nameFor(el)]) arrive(el); }); }
  function went(list) { Array.from(list).forEach(leave); }
  function upgradeAll() {
    var n = 0;
    Array.from(inPage).forEach(function (el) { if (!el.isConnected) n += leave(el); });
    [].forEach.call(document.customCandidates(), function (el) { if (classes[nameFor(el)]) n += arrive(el); });
    return n;
  }
  Object.defineProperty(window, '__rexxmasUpgrade', { value: upgradeAll });
  document.createElement = function (name, how) { var el = plainElement.call(document, name); if (how && how.is) el.setAttribute('is', String(how.is)); if (classes[nameFor(el)]) upgrade(el); return el; };
  /* a copy of a template's content: the elements in it are of their classes at once, as in other browsers */
  var plainImport = document.importNode;
  document.importNode = function (node, deep) {
    var copy = plainImport.call(document, node, deep);
    if (classNames.size && copy && copy.querySelectorAll) [].forEach.call(copy.querySelectorAll('*'), function (el) { if (classes[nameFor(el)]) upgrade(el); });
    return copy;
  };
  window.customElements = {
    define: function (name, c, how) {
      name = String(name);
      if (typeof c !== 'function') throw new TypeError('customElements.define: the second argument is not a class');
      if (!/^[a-z][^A-Z\s\/>]*-[^A-Z\s\/>]*$/.test(name) || ['annotation-xml', 'color-profile', 'font-face', 'missing-glyph'].indexOf(name) >= 0) throw new DOMException("'" + name + "' is no name for an element of the page's own", 'SyntaxError');
      if (classes[name] || classNames.has(c)) throw new DOMException("'" + name + "' or its class is defined already", 'NotSupportedError');
      var list = c.observedAttributes;
      watched[name] = list ? [].map.call(list, function (n) { return String(n).toLowerCase(); }) : [];
      classes[name] = c; classNames.set(c, name);
      if (how && how.extends) extended[name] = String(how.extends).toLowerCase();
      document.noteCustomElements(came, went);
      upgradeAll();
      if (asked[name]) { asked[name].yes(c); delete asked[name]; }
    },
    get: function (name) { return classes[name]; },
    getName: function (c) { return classNames.has(c) ? classNames.get(c) : null; },
    whenDefined: function (name) {
      if (classes[name]) return Promise.resolve(classes[name]);
      if (!asked[name]) { asked[name] = {}; asked[name].promise = new Promise(function (yes) { asked[name].yes = yes; }); }
      return asked[name].promise;
    },
    upgrade: function () { upgradeAll(); }
  };
  Html.prototype.attachInternals = function () { return { shadowRoot: this.shadowRoot, form: null, labels: [], states: new Set(), willValidate: false, validity: { valid: true }, validationMessage: '', setFormValue: function () {}, setValidity: function () {}, checkValidity: function () { return true; }, reportValidity: function () { return true; } }; };
  function inSlot(slot, onlyElements) {
    var root = slot.getRootNode(), host = root && root.host, name = slot.getAttribute('name') || '';
    if (!host) return [];
    return [].filter.call(host.childNodes, function (c) { return c.nodeType === 1 ? (c.getAttribute('slot') || '') === name : !onlyElements && c.nodeType === 3 && name === ''; });
  }
  Html.prototype.assignedNodes = function () { return inSlot(this, false); };
  Html.prototype.assignedElements = function () { return inSlot(this, true); };
  /* style sheets made or changed by a script. The browser reads the __rexxmas properties: a sheet's
     text until somebody asks for its rules, then the rules one by one */
  function keep(o, name, v) { Object.defineProperty(o, name, { value: v, writable: true, enumerable: false, configurable: true }); }
  function cut(t) { return document.cssRulesOf(String(t)); }
  function Rule(t) { this.cssText = t; }
  window.CSSRule = window.CSSStyleRule = Rule;
  Object.defineProperty(Rule.prototype, 'selectorText', { get: function () { return this.cssText.slice(0, this.cssText.indexOf('{')).trim(); }, configurable: true });
  Object.defineProperty(Rule.prototype, 'type', { get: function () { return this.cssText.charAt(0) !== '@' ? 1 : /^@media/i.test(this.cssText) ? 4 : 0; }, configurable: true });
  function Sheet(options) {
    var media = options && options.media;
    keep(this, '__rexxmasText', ''); keep(this, '__rexxmasRules', null); keep(this, '__rexxmasOff', false);
    keep(this, '__rexxmasMedia', media ? String(media.mediaText || media) : '');
    keep(this, '__rexxmasMade', true); this.ownerNode = null; this.href = null; this.type = 'text/css';
    document.noteSheets();
  }
  function rulesOf(s) {
    if (s.__rexxmasForeign) throw new DOMException('The rules of a style sheet of another site are not shown', 'SecurityError');
    if (!s.__rexxmasRules) { s.__rexxmasRules = cut(s.__rexxmasText).map(function (t) { return new Rule(t); }); s.__rexxmasText = ''; }
    return s.__rexxmasRules;
  }
  Object.defineProperty(Sheet.prototype, 'cssRules', { get: function () { return rulesOf(this); }, configurable: true });
  Object.defineProperty(Sheet.prototype, 'rules', { get: function () { return rulesOf(this); }, configurable: true });
  Object.defineProperty(Sheet.prototype, 'disabled', { get: function () { return this.__rexxmasOff; }, set: function (v) { this.__rexxmasOff = !!v; document.noteSheets(); }, configurable: true });
  Sheet.prototype.insertRule = function (t, i) {
    var all = rulesOf(this), one = cut(t); i = i === undefined ? 0 : i >>> 0;
    if (i > all.length) throw new DOMException('The index is past the end of the rules', 'IndexSizeError');
    if (one.length !== 1) throw new DOMException('This is not one rule', 'SyntaxError');
    all.splice(i, 0, new Rule(one[0])); document.noteSheets(); return i;
  };
  Sheet.prototype.deleteRule = function (i) {
    var all = rulesOf(this); i = i >>> 0;
    if (i >= all.length) throw new DOMException('There is no such rule', 'IndexSizeError');
    all.splice(i, 1); document.noteSheets();
  };
  Sheet.prototype.addRule = function (who, what, i) { this.insertRule(who + '{' + what + '}', i === undefined ? rulesOf(this).length : i); return -1; };
  Sheet.prototype.removeRule = function (i) { this.deleteRule(i || 0); };
  Sheet.prototype.replaceSync = function (t) {
    if (!this.__rexxmasMade) throw new DOMException('Only a sheet made by a script can be replaced', 'NotAllowedError');
    this.__rexxmasRules = null; this.__rexxmasText = String(t); document.noteSheets();
  };
  Sheet.prototype.replace = function (t) { var s = this; return new Promise(function (yes) { s.replaceSync(t); yes(s); }); };
  window.CSSStyleSheet = window.StyleSheet = Sheet;
  Object.defineProperty(Sheet, 'name', { value: 'CSSStyleSheet' });
  /* what a program puts here may also be changed later with push: so a look counts as a change */
  [window.Document, window.ShadowRoot].forEach(function (C) {
    Object.defineProperty(C.prototype, 'adoptedStyleSheets', {
      get: function () { if (!this.__rexxmasAdopted) keep(this, '__rexxmasAdopted', []); document.noteSheets(); return this.__rexxmasAdopted; },
      set: function (list) {
        list = Array.from(list);
        list.forEach(function (s) {
          if (!(s instanceof Sheet)) throw new TypeError('adoptedStyleSheets takes only CSSStyleSheet objects');
          if (!s.__rexxmasMade) throw new DOMException('Only a sheet made by a script can be adopted', 'NotAllowedError');
        });
        keep(this, '__rexxmasAdopted', list); document.noteSheets();
      }, configurable: true });
  });
  /* the sheet of a <style> or a <link>: its rules count as long as the element's text or address is not
     changed. One from another site is there, but its rules are not shown to the page (CSSOM) */
  Object.defineProperty(Html.prototype, 'sheet', { get: function () {
    var link = this.tagName === 'LINK';
    if (!link && this.tagName !== 'STYLE') return undefined;
    if (!this.isConnected || link && this.hasAttribute('disabled')) return null;
    var t = link ? this.getAttribute('href') : this.textContent, s = this.__rexxmasSheet;
    if (!s || this.__rexxmasBase !== t) {
      var text = link ? document.sheetOfLink(this) : t;
      if (text === null) return null;
      s = new Sheet({ media: this.getAttribute('media') }); s.__rexxmasText = text; s.__rexxmasMade = false; s.ownerNode = this;
      if (link) { s.href = this.href; if (new URL(this.href, location.href).origin !== location.origin) keep(s, '__rexxmasForeign', true); }
      keep(this, '__rexxmasSheet', s); keep(this, '__rexxmasBase', t);
    }
    return s;
  }, configurable: true });
  Object.defineProperty(window.Document.prototype, 'styleSheets', { get: function () {
    var out = [].map.call(this.querySelectorAll('style, link[rel~=stylesheet]'), function (e) { return e.sheet; }).filter(Boolean);
    out.item = function (i) { return this[i] || null; };
    return out;
  }, configurable: true });
  /* new FormData(form, button) holds what that form would send */
  var Data = window.FormData || FormData;
  window.FormData = FormData = function FormData(form, button) {
    var d = new Data();
    if (form !== undefined) {
      if (!form || form.tagName !== 'FORM') throw new TypeError('FormData takes a form');
      if (button !== undefined && button !== null) {
        if (!button.tagName || button.type !== 'submit' && button.type !== 'image') throw new TypeError('That is no button that sends');
        if (button.form !== form) throw new DOMException('The button is not of this form', 'NotFoundError');
      }
      document.formEntries(form, button).forEach(function (p) { d.append(p[0], p[2] === 'file' ? new File([], '', { type: 'application/octet-stream' }) : p[1]); });
      tell(form, d);
    }
    return d;
  };
  function tell(form, d) { var e = new Event('formdata', { bubbles: true }); e.formData = d; form.dispatchEvent(e); }
  /* an error that nobody caught. onerror(message, address, line, column, error) says true when it has dealt with it */
  function within(name) { var f = window[name]; return typeof f === 'function' ? f : null; }
  define('ErrorEvent', Ev, function (t, h) { return event(t, h, 'message filename lineno colno error', new.target); });
  define('PromiseRejectionEvent', Ev, function (t, h) { return event(t, h, 'promise reason', new.target); });
  Object.defineProperty(window, '__rexxmasError', { value: function (error, address) {
    var e = new window.ErrorEvent('error', { cancelable: true, message: 'Uncaught ' + (error && error.message !== undefined ? (error.name ? error.name + ': ' : '') + error.message : String(error)), filename: address, lineno: 0, colno: 0, error: error });
    var old = within('onerror');
    if (old) { window.onerror = null; try { if (old.call(window, e.message, address, 0, 0, error) === true) e.preventDefault(); } finally { if (window.onerror === null) window.onerror = old; } }
    window.onerror = null; window.dispatchEvent(e); window.onerror = old;
    return e.defaultPrevented;
  } });
  Object.defineProperty(window, '__rexxmasRejected', { value: function (promise, reason) {
    var e = new window.PromiseRejectionEvent('unhandledrejection', { cancelable: true, promise: promise, reason: reason });
    window.dispatchEvent(e);
    return e.defaultPrevented;
  } });
  Object.defineProperty(window, '__rexxmasFormData', { value: function (form, pairs) {
    var d = new Data();
    pairs.forEach(function (p) { d.append(p[0], p[1]); });
    tell(form, d);
    return Array.from(d.entries()).map(function (p) { return [String(p[0]), typeof p[1] === 'object' && p[1] ? String(p[1].name) : String(p[1])]; });
  } });
  window.FormData.prototype = Data.prototype; Data.prototype.constructor = window.FormData;
  /* a range knows its two ends; a page is not cut or joined with it here */
  var Rg = define('Range', null, function Range() { this.startContainer = this.endContainer = document; this.startOffset = this.endOffset = 0; });
  (function (P) {
    function at(n) { return Array.prototype.indexOf.call(n.parentNode.childNodes, n); }
    function size(n) { return n.nodeType === 3 || n.nodeType === 8 ? n.data.length : n.childNodes.length; }
    function order(a, i, b, k) {                /* which of two places comes first: below 0, 0, above 0 */
      var c;
      if (a === b) return i - k;
      if (a.contains(b)) { for (c = b; c.parentNode !== a; ) c = c.parentNode; return at(c) < i ? 1 : -1; }
      if (b.contains(a)) { for (c = a; c.parentNode !== b; ) c = c.parentNode; return at(c) < k ? -1 : 1; }
      return a.compareDocumentPosition(b) & 4 ? -1 : 1;
    }
    Object.defineProperty(P, 'collapsed', { get: function () { return this.startContainer === this.endContainer && this.startOffset === this.endOffset; } });
    Object.defineProperty(P, 'commonAncestorContainer', { get: function () { var n = this.startContainer; while (!n.contains(this.endContainer)) n = n.parentNode; return n; } });
    P.setStart = function (n, i) {
      if (i > size(n)) throw new DOMException('There is no such place', 'IndexSizeError');
      this.startContainer = n; this.startOffset = i;
      if (order(n, i, this.endContainer, this.endOffset) > 0 || n.getRootNode() !== this.endContainer.getRootNode()) { this.endContainer = n; this.endOffset = i; }
    };
    P.setEnd = function (n, i) {
      if (i > size(n)) throw new DOMException('There is no such place', 'IndexSizeError');
      this.endContainer = n; this.endOffset = i;
      if (order(this.startContainer, this.startOffset, n, i) > 0 || n.getRootNode() !== this.startContainer.getRootNode()) { this.startContainer = n; this.startOffset = i; }
    };
    P.setStartBefore = function (n) { this.setStart(n.parentNode, at(n)); };
    P.setStartAfter = function (n) { this.setStart(n.parentNode, at(n) + 1); };
    P.setEndBefore = function (n) { this.setEnd(n.parentNode, at(n)); };
    P.setEndAfter = function (n) { this.setEnd(n.parentNode, at(n) + 1); };
    P.selectNode = function (n) { this.setStartBefore(n); this.setEndAfter(n); };
    P.selectNodeContents = function (n) { this.setStart(n, 0); this.setEnd(n, size(n)); };
    P.collapse = function (first) { if (first) { this.endContainer = this.startContainer; this.endOffset = this.startOffset; } else { this.startContainer = this.endContainer; this.startOffset = this.endOffset; } };
    P.cloneRange = function () { var r = new window.Range(); r.setStart(this.startContainer, this.startOffset); r.setEnd(this.endContainer, this.endOffset); return r; };
    Rg.START_TO_START = 0; Rg.START_TO_END = 1; Rg.END_TO_END = 2; Rg.END_TO_START = 3;
    P.compareBoundaryPoints = function (how, o) {
      var mine = how === 0 || how === 3 ? [this.startContainer, this.startOffset] : [this.endContainer, this.endOffset];
      var other = how === 0 || how === 1 ? [o.startContainer, o.startOffset] : [o.endContainer, o.endOffset];
      return Math.sign(order(mine[0], mine[1], other[0], other[1]));
    };
    P.comparePoint = function (n, i) { return order(n, i, this.startContainer, this.startOffset) < 0 ? -1 : order(n, i, this.endContainer, this.endOffset) > 0 ? 1 : 0; };
    P.isPointInRange = function (n, i) { return this.comparePoint(n, i) === 0; };
    P.intersectsNode = function (n) { var p = n.parentNode; return !p || order(p, at(n), this.endContainer, this.endOffset) < 0 && order(p, at(n) + 1, this.startContainer, this.startOffset) > 0; };
    /* what lies within it: each whole node, and the part of a text that the range begins or ends in */
    function within(r, out, take) {
      var s = r.startContainer, i = r.startOffset, e = r.endContainer, k = r.endOffset, todo = [];
      function part(t, to) {
        var a = t === s ? i : 0, z = t === e ? k : t.data.length;
        todo.push(function () { var c = t.cloneNode(false); c.data = t.data.slice(a, z); if (to) to.appendChild(c); if (take) t.deleteData(a, z - a); });
      }
      function walk(p, to) {
        Array.from(p.childNodes).forEach(function (c, n) {
          if (order(p, n + 1, s, i) <= 0 || order(p, n, e, k) >= 0) return;
          if (order(p, n, s, i) >= 0 && order(p, n + 1, e, k) <= 0) todo.push(function () { if (!take) { if (to) to.appendChild(c.cloneNode(true)); } else if (to) to.appendChild(c); else p.removeChild(c); });
          else if (c.nodeType === 3 || c.nodeType === 8) part(c, to);
          else { var shell = to && c.cloneNode(false); if (to) todo.push(function () { to.appendChild(shell); }); walk(c, shell); }
        });
      }
      if (r.collapsed) return out;
      if (s === e && (s.nodeType === 3 || s.nodeType === 8)) part(s, out); else walk(r.commonAncestorContainer, out);
      todo.forEach(function (f) { f(); });
      if (take) r.collapse(s === e || s.contains(e));
      return out;
    }
    P.cloneContents = function () { return within(this, document.createDocumentFragment(), false); };
    P.extractContents = function () { return within(this, document.createDocumentFragment(), true); };
    P.deleteContents = function () { within(this, null, true); };
    P.insertNode = function (n) {
      var s = this.startContainer, i = this.startOffset, last = n.nodeType === 11 ? n.lastChild : n;
      var was = this.collapsed;
      if (s.nodeType === 3) { var rest = s.splitText(i); s.parentNode.insertBefore(n, rest); } else s.insertBefore(n, s.childNodes[i] || null);
      if (was && last) this.setEndAfter(last);
    };
    P.surroundContents = function (n) { var f = this.extractContents(); while (n.firstChild) n.removeChild(n.firstChild); this.insertNode(n); n.appendChild(f); this.selectNode(n); };
    P.createContextualFragment = function (t) { var x = document.createElement('template'); x.innerHTML = String(t); return x.content; };
    P.getBoundingClientRect = function () { return document.documentElement.getBoundingClientRect(); };
    P.getClientRects = function () { return []; };
    P.toString = function () {
      var f = this.cloneContents(), w = document.createTreeWalker(f, 4), o = '', n;
      while (n = w.nextNode()) o += n.data;
      return o;
    };
    P.detach = function () {};
  })(Rg.prototype);
  document.createRange = function () { return new window.Range(); };
  window.DOMParser = function DOMParser() {};
  window.DOMParser.prototype.parseFromString = function (text, type, how) { var d; if (/^text\/html$/i.test(type)) d = document.implementation.documentOf(String(text)); else if (/^(text\/xml|application\/xml|application\/xhtml\+xml|image\/svg\+xml)$/.test(type)) d = document.implementation.xmlDocumentOf(String(text), type); else throw new TypeError('DOMParser does not read ' + type); if (how && how.includeShadowRoots) d.attachDeclaredShadows(); return d; };
  window.XMLSerializer = function XMLSerializer() {};
  window.XMLSerializer.prototype.serializeToString = function (n) {
    if (n.nodeType === 9 || n.nodeType === 11) return Array.prototype.map.call(n.childNodes, function (c) { return window.XMLSerializer.prototype.serializeToString(c); }).join('');
    if (n.nodeType === 8) return '<!--' + n.data + '-->';
    if (n.nodeType === 3) return n.data.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
    return n.outerHTML; };
  window.CSS = { supports: function () { return false; }, escape: function (s) {
    return String(s).replace(/[\s\S]/g, function (c, i, all) {
      var n = c.charCodeAt(0);
      if (n === 0) return '\uFFFD';
      if (n < 32 || n === 127 || /\d/.test(c) && (i === 0 || i === 1 && all[0] === '-')) return '\\' + n.toString(16) + ' ';
      if (n > 127 || /[\w\-]/.test(c) && !(c === '-' && all.length === 1)) return c;
      return '\\' + c;
    });
  } };

  /* XMLHttpRequest on fetch, so that the same rules hold for it; never waits */
  var Xhr = define('XMLHttpRequest', EventTarget, function () {
    this.responseXML = null; this.UNSENT = 0; this.OPENED = 1; this.HEADERS_RECEIVED = 2; this.LOADING = 3; this.DONE = 4;
    this.readyState = 0; this.status = 0; this.statusText = ''; this.responseText = ''; this.response = ''; this.responseType = ''; this.responseURL = '';
    this.timeout = 0; this.withCredentials = false; this._h = {}; this._l = {}; this._a = {}; this.upload = { addEventListener: function () {} };
  });
  Xhr.UNSENT = 0; Xhr.OPENED = 1; Xhr.HEADERS_RECEIVED = 2; Xhr.LOADING = 3; Xhr.DONE = 4;
  var x = Xhr.prototype;
  x.open = function (method, url, async) {
    if (async === false) throw new Error('XMLHttpRequest: a request that waits is not possible here');
    this._m = method; this._u = url; this._h = {}; this.readyState = 1; this._say('readystatechange');
  };
  x.setRequestHeader = function (k, v) { this._h[k] = String(v); };
  x.getResponseHeader = function (k) { var v = this._a[String(k).toLowerCase()]; return v === undefined ? null : v; };
  x.getAllResponseHeaders = function () { var a = this._a; return Object.keys(a).map(function (k) { return k + ': ' + a[k] + '\r\n'; }).join(''); };
  x.overrideMimeType = function () {};
  x.abort = function () { this._gone = true; };
  x.addEventListener = function (t, f) { (this._l[t] = this._l[t] || []).push(f); };
  x.removeEventListener = function (t, f) { this._l[t] = (this._l[t] || []).filter(function (g) { return g !== f; }); };
  x._say = function (t) {
    var self = this, e = { type: t, target: self, currentTarget: self, loaded: 0, total: 0, lengthComputable: false };
    if (typeof self['on' + t] === 'function') self['on' + t](e);
    (self._l[t] || []).slice().forEach(function (f) { f.call(self, e); });
  };
  x.send = function (body) {
    var self = this, how = { method: self._m, headers: self._h };
    if (body !== undefined && body !== null && !/^(get|head)$/i.test(self._m)) how.body = body;
    window.fetch(self._u, how).then(function (r) {
      self.status = r.status; self.statusText = r.statusText; self.responseURL = r.url;
      if (r.headers && r.headers.forEach) r.headers.forEach(function (v, k) { self._a[String(k).toLowerCase()] = v; });
      return r.text();
    }).then(function (t) {
      if (self._gone) return;
      self.responseText = t; self.response = self.responseType === 'json' ? JSON.parse(t) : t; self.readyState = 4;
      var kind = /^\s*(text\/xml|application\/xml|[\w.\/-]+\+xml)/i.exec(self._a['content-type'] || ''), page = self.responseType === 'document';
      self.responseXML = null;
      if (kind || page) try {
        self.responseXML = new DOMParser().parseFromString(t, kind ? 'application/xml' : 'text/html');
        if (kind && self.responseXML.querySelector('parsererror')) self.responseXML = null;
        if (page) self.response = self.responseXML;
      } catch (e) {}
      self._say('readystatechange'); self._say('load'); self._say('loadend');
    }, function () {
      if (self._gone) return;
      self.status = 0; self.readyState = 4; self._say('readystatechange'); self._say('error'); self._say('loadend');
    });
  };
})(window);
(function (window) {
  (function () {
    var consts = { ATTRIBUTE_NODE: 2, CDATA_SECTION_NODE: 4, ENTITY_REFERENCE_NODE: 5, ENTITY_NODE: 6, PROCESSING_INSTRUCTION_NODE: 7, DOCUMENT_TYPE_NODE: 10, NOTATION_NODE: 12, ELEMENT_NODE: 1, TEXT_NODE: 3, COMMENT_NODE: 8, DOCUMENT_NODE: 9, DOCUMENT_FRAGMENT_NODE: 11,
      DOCUMENT_POSITION_DISCONNECTED: 1, DOCUMENT_POSITION_PRECEDING: 2, DOCUMENT_POSITION_FOLLOWING: 4, DOCUMENT_POSITION_CONTAINS: 8, DOCUMENT_POSITION_CONTAINED_BY: 16, DOCUMENT_POSITION_IMPLEMENTATION_SPECIFIC: 32 };
    function put(to, names) { if (to) for (var k in names) if (!(k in to)) Object.defineProperty(to, k, { value: names[k], enumerable: false }); }
    put(window.Node, consts); put(window.Node.prototype, consts);
    put(window.Range, { START_TO_START: 0, START_TO_END: 1, END_TO_END: 2, END_TO_START: 3 }); put(window.Range && window.Range.prototype, { START_TO_START: 0, START_TO_END: 1, END_TO_END: 2, END_TO_START: 3 });
    put(window.Event.prototype, { NONE: 0, CAPTURING_PHASE: 1, AT_TARGET: 2, BUBBLING_PHASE: 3 });
    function methods(name, of) { var C = window[name]; if (C) for (var k in of) if (!(k in C.prototype)) Object.defineProperty(C.prototype, k, { value: of[k], writable: true, configurable: true }); }
    function values(name, of) { var C = window[name]; if (C) for (var k in of) (function (v) { if (!(k in C.prototype)) Object.defineProperty(C.prototype, k, { get: function () { return v; }, set: function () {}, configurable: true }); })(of[k]); }
    function attrs(name, of) { var C = window[name]; if (C) of.split(' ').forEach(function (k) { var a = k.toLowerCase(); if (!(k in C.prototype)) Object.defineProperty(C.prototype, k, { get: function () { return this.getAttribute(a) || ''; }, set: function (v) { this.setAttribute(a, v); }, configurable: true }); }); }
    /* nothing is drawn and nothing is played here: a page is told so in the way that the standard has for it */
    methods('HTMLCanvasElement', { getContext: function () { return null; }, toDataURL: function () { return 'data:,'; }, toBlob: function (f) { setTimeout(function () { f(null); }, 0); } });
    methods('HTMLMediaElement', { canPlayType: function () { return ''; }, play: function () { return Promise.reject(new DOMException('Nothing is played here', 'NotSupportedError')); }, pause: function () {}, load: function () {}, addTextTrack: function () { return null; } });
    values('HTMLMediaElement', { paused: true, ended: false, seeking: false, currentTime: 0, duration: NaN, readyState: 0, networkState: 3, volume: 1, playbackRate: 1, defaultPlaybackRate: 1, currentSrc: '', error: null });
    values('HTMLVideoElement', { videoWidth: 0, videoHeight: 0 });
    attrs('HTMLMediaElement', 'preload'); attrs('HTMLVideoElement', 'poster');
    attrs('HTMLElement', 'accessKey nonce'); attrs('HTMLInputElement', 'autocomplete dirName inputMode formTarget'); attrs('HTMLTextAreaElement', 'autocomplete dirName inputMode wrap');
    attrs('HTMLImageElement', 'srcset sizes'); attrs('HTMLAnchorElement', 'hreflang'); attrs('HTMLLinkElement', 'hreflang sizes'); attrs('HTMLButtonElement', 'formTarget'); attrs('HTMLStyleElement', 'media'); attrs('HTMLIFrameElement', 'srcdoc allow sandbox');
    attrs('HTMLTableCellElement', 'headers scope abbr axis height width'); attrs('HTMLTableElement', 'border width'); attrs('HTMLDetailsElement', 'name');
    values('HTMLImageElement', { currentSrc: '' }); values('HTMLIFrameElement', { contentWindow: null, contentDocument: null });
    values('MouseEvent', { screenX: 0, screenY: 0, offsetX: 0, offsetY: 0, movementX: 0, movementY: 0 });
    ['pageX:clientX', 'pageY:clientY', 'x:clientX', 'y:clientY'].forEach(function (p) { p = p.split(':'); var P = window.MouseEvent && window.MouseEvent.prototype; if (P && !(p[0] in P)) Object.defineProperty(P, p[0], { get: function () { return this[p[1]] || 0; }, configurable: true }); });
  })();
})(window);
::END

::class DOMWindow public inherit DOMListeners
::method jsHostNumbers unguarded      /* all else here is text */
  return "innerWidth innerHeight outerWidth outerHeight devicePixelRatio pageXOffset pageYOffset scrollX scrollY screenX screenY length"
::constant module_version "0.1-dev39"
::constant module_lastChanged "2027-01-02"
::method jsHostMethods unguarded  /* all that a page's JavaScript may call here */
  return "alert confirm prompt addEventListener removeEventListener dispatchEvent getComputedStyle scrollTo scrollBy scroll focus blur print stop close open"
::method open unguarded
  /* no second window: the script is told so, as by a blocked pop-up */
  expose browser
  use strict arg address = "", ...
  browser~notice("a script wanted to open a window:" .DOMUtil~cut(.DOMUtil~text(address, ""), 300) || "; none was opened")
  return .JSNull~instance
::method jsHostSet unguarded
  /* window.location = x is a wish to go elsewhere: told, not obeyed. All
     else stays the page's own property */
  expose locationObj
  use strict arg key, value
  if key \== "location" then return .false
  locationObj~assign(value)
  return .true
::method documentValue unguarded
  expose browser locationObj
  use strict arg key
  select
    when key = "cookie" then do
      if browser~transport~identityHash == .nil~identityHash then return ""          /* no network, no cookies */
      return browser~transport~scriptCookies(browser~currentURL)
    end
    when key = "URL" then return browser~currentURL
    when key = "location" then return self~jsHostGet("location")
    otherwise return self~jsWrapper
  end
::method setCookie unguarded
  expose browser
  use strict arg text
  if browser~transport~identityHash \== .nil~identityHash then browser~transport~setScriptCookie(browser~currentURL, text)
  return 1
::method init unguarded
  expose browser document jsWrapper locationObj navigatorObj locationWrapper
  use strict arg browser, document
  jsWrapper = .nil
  locationObj = .DOMLocation~new(browser)
  locationWrapper = .nil
  navigatorObj = .DOMNavigator~new(browser)
::method alert unguarded
  expose browser
  use strict arg text = "", ...
  browser~addAlert(text~string)
  return .nil
::method madeWrapper unguarded
  return self~jsWrapper
/* window.onsubmit = f, or the same as a global function; for some also <body onload="..."> */
::method handlerFor unguarded
  expose browser document
  use strict arg type
  f = self~jsWrapper~jsGet("on" || type)
  if f~isA(.JSObject) then return f
  if wordpos(type, "load error blur focus resize scroll beforeunload unload hashchange message popstate pageshow pagehide") = 0 then return .nil
  body = document~bodyNode
  if body~identityHash == .nil~identityHash then return .nil
  return body~handlerFor(type)
::method dispatchLoad unguarded
  expose browser
  event = .DOMEvent~new("load")
  self~dispatchEventObject(event)
  browser~scriptErrors(event~handlerErrors)
/* there is nobody at the screen to answer: "no", and the host is told */
::method confirm unguarded
  expose browser
  use strict arg text = "", ...
  browser~addAlert("(confirm)" text~string)
  if browser~question("confirm", text~string) then return .true
  return .false
::method prompt unguarded
  expose browser
  use strict arg text = "", ...
  browser~addAlert("(prompt)" text~string)
  browser~question("prompt", text~string)
  return .JSNull~instance
::method scrollTo unguarded
  return .nil
::method scrollBy unguarded
  return .nil
::method scroll unguarded
  return .nil
::method focus unguarded
  return .nil
::method blur unguarded
  return .nil
::method print unguarded
  return .nil
::method stop unguarded
  return .nil
::method close unguarded
  return .nil
::method tell unguarded
  expose browser
  use strict arg text
  if \browser~notices~hasItem(text) then browser~notice(text)
::method wholeAddress unguarded
  expose browser
  use strict arg address
  return .WebUrl~resolve(browser~baseUrlValue, address)
::method partOf unguarded
  use strict arg address, key
  return .DOMLocation~partOf(address, key)
::method browserHere unguarded
  expose browser
  return browser
::method sizeOf unguarded
  /* in points of 8 by 16 a character; 0 for what is not shown */
  expose browser document
  use strict arg element
  wide = browser~viewportWidth * 8
  if element~nodeType = 9 | wordpos(element~tagNameValue, "html body") > 0 then return .array~of(wide, 600)
  if element~rootNode~identityHash \== document~identityHash then return .array~of(0, 0)
  browser~restyle
  node = element
  do while node~identityHash \== .nil~identityHash
    if node~nodeType = 1 then if .BrowserLayout~isNone(node) then return .array~of(0, 0)
    node = node~outerParent
  end
  n = element~textContentValue~space~length
  if element~getAttributeValue("width")~datatype("N") then return .array~of(element~getAttributeValue("width"), max(1, 16 * (element~getAttributeValue("height")~datatype("N") = 0)))
  if n = 0 & wordpos(element~tagNameValue, "input select textarea button img") = 0 then return .array~of(0, 0)
  n = max(n, 10)
  return .array~of(min(wide, n * 8), 16 * ((n * 8 - 1) % wide + 1))
::method getComputedStyle unguarded
  expose browser
  use strict arg el, ...
  if el~isA(.JSHostObject) then el = el~hostObject
  if \el~isA(.DOMElement) then return .nil
  browser~styleOf(el)
  return .JSHostObject~new(.ComputedStyleView~new(el, browser))
::method jsWrapper unguarded
  expose jsWrapper
  if jsWrapper~identityHash == .nil~identityHash then jsWrapper = .JSHostObject~new(self)
  return jsWrapper
::method jsHostGet unguarded
  expose browser document locationObj navigatorObj locationWrapper
  use strict arg key
  select
    when key~left(2) == "on" then do
      e = browser~engineObject                 /* onload = f, without window before it */
      if e~identityHash \== .nil~identityHash then do
        if e~globalValue(key)~identityHash \== .nil~identityHash then return e~globalValue(key)
        if e~interpreter~globalObject~jsHasOwn(key) then return .nil         /* window.onload = f: it is found there */
      end
      if wordpos(key~substr(3), .DOMUtil~HEARD .DOMUtil~WINDOWHEARD) > 0 then return .JSNull~instance
      return .nil
    end
    when key = "document" then return document~jsWrapper
    when wordpos(key, "window self top parent frames") > 0 then return self~jsWrapper
    when key = "innerWidth" | key = "outerWidth" then return browser~viewportWidth * 8
    when key = "innerHeight" | key = "outerHeight" then return 600
    when key = "devicePixelRatio" then return 1
    when wordpos(key, "pageXOffset pageYOffset scrollX scrollY screenX screenY length") > 0 then do
      e = browser~engineObject
      if e~identityHash \== .nil~identityHash then if e~globalValue(key)~identityHash \== .nil~identityHash then return e~globalValue(key)
      return 0
    end
    when key = "frameElement" | key = "opener" then return .JSNull~instance
    when key = "location" then do
      if locationWrapper~identityHash == .nil~identityHash then locationWrapper = .JSHostObject~new(locationObj)
      return locationWrapper
    end
    when key = "navigator" then return .JSHostObject~new(navigatorObj)
    otherwise do                            /* var foo is also window.foo */
      e = browser~engineObject
      if e~identityHash == .nil~identityHash then return .nil
      v = e~globalValue(key)
      if v~identityHash \== .nil~identityHash then return v
      return self~named(key)
    end
  end
/* an element with an id is a global name too, unless something else has that name (HTML standard) */
::method named private unguarded
  expose document names namesAt
  use strict arg key
  if \var("namesAt") then namesAt = -1
  if namesAt \= .DOMNode~moves then do
    names = .stringTable~new
    do el over document~descendants
      id = el~getAttributeValue("id")
      if id \== "" then if \names~hasIndex(id) then names[id] = el
      if wordpos(el~tagNameValue, "form img embed object") > 0 then do
        id = el~getAttributeValue("name")
        if id \== "" then if \names~hasIndex(id) then names[id] = el
      end
    end
    namesAt = .DOMNode~moves
  end
  if \names~hasIndex(key) then return .nil
  return names[key]~jsWrapper

::class ComputedStyleView public
::method jsHostNumbers unguarded      /* all else here is text */
  return ""
::constant module_version "0.1-dev39"
::constant module_lastChanged "2027-01-02"
::method jsHostMethods unguarded
  return "getPropertyValue"
::method init unguarded
  expose element browser computed
  use strict arg element, browser
  computed = element~computed
::method getPropertyValue unguarded
  expose element browser computed
  use strict arg name, ...
  /* a script may keep this; the page may have been styled for drawing since */
  if element~computed~identityHash \== computed~identityHash then computed = browser~styleOf(element)
  if name~left(2) == "--" then do           /* a variable comes from the nearest above */
    node = element
    do while node~identityHash \== .nil~identityHash
      if node~nodeType \= 1 then leave
      if node~computed~hasIndex(name) then return node~computed[name]~strip
      if node~computed~hasIndex(lower(name)) then return node~computed[lower(name)]~strip
      node = node~outerParent
    end
    return ""
  end
  name = lower(name)
  if computed~hasIndex(name) then do
    if name == "color" | name~right(6) == "-color" then return .BrowserLayout~asRgb(computed[name])
    return computed[name]
  end
  parse var name box "-" side                  /* margin-left, when margin alone was given */
  if wordpos(box, "margin padding") > 0 & wordpos(side, "top right bottom left") > 0 then do
    if \computed~hasIndex(box) then return "0px"
    sides = computed[box]
    n = word("1 2 3 4", wordpos(side, "top right bottom left"))
    return word(sides, word("1111 1212 1232 1234", max(1, min(4, sides~words)))~subchar(n))
  end
  if name == "color" then return "rgb(0, 0, 0)"
  if name == "background-color" then return "rgba(0, 0, 0, 0)"
  if name == "display" then return "inline"
  if name == "visibility" then return "visible"
  if name == "opacity" then return "1"
  if name == "position" then return "static"
  return ""
::method jsHostGet unguarded
  use strict arg key
  if key == "getPropertyValue" then return .nil       /* the method, not a property */
  return self~getPropertyValue(.CSSParser~camelToKebab(key))

::class DOMLocation public
::method jsHostNumbers unguarded      /* all else here is text */
  return ""
::constant module_version "0.1-dev39"
::constant module_lastChanged "2027-01-02"
::method jsHostMethods unguarded
  return "reload assign replace toString"
::method init unguarded
  expose browser
  use strict arg browser = .nil
::method jsHostGet unguarded
  expose browser
  use strict arg key
  address = "about:blank"
  if browser~identityHash \== .nil~identityHash then address = browser~currentURL
  return .DOMLocation~partOf(address, key)
::method partOf class unguarded       /* one part of an address, as location and links have it */
  use strict arg address, key
  if key = "href" then return address
  if wordpos(key, "protocol host hostname port pathname search hash origin") = 0 then return .nil
  parse var address way '://' rest                 /* user:secret@ is no part of the host */
  parse var rest place '/'
  if place~pos('@') > 0 then address = way || '://' || rest~substr(place~lastPos('@') + 1)
  u = .WebUrl~parseURL(address)
  web = u["scheme"] \== ""
  parse value u["path"] with path "?" query
  select
    when key = "protocol" then if web then return u["scheme"] || ":"; else return "about:"
    when \web then return ""
    when key = "hostname" then return u["host"]
    when key = "origin" then return .WebUrl~originOf(u)
    when key = "host" then return .WebUrl~originOf(u)~substr(u["scheme"]~length + 4)
    when key = "port" then do
      parse value .WebUrl~originOf(u)~substr(u["scheme"]~length + 4) with . ":" port
      return .JSString~new(port)
    end
    when key = "pathname" then return path
    when key = "search" then if query == "" then return ""; else return "?" || query
    otherwise do
      if address~pos("#") = 0 then return ""
      return address~substr(address~pos("#"))
    end
  end
::method jsHostSet unguarded
  /* a script that sends the page elsewhere is told to the user, not obeyed */
  expose browser
  use strict arg key, value
  if key == "href" then self~assign(value)
  if key == "hash" then do
    value = .DOMUtil~text(value, "undefined", "null")
    if value~left(1) \== "#" then value = "#" || value
    self~assign(value)
  end
  return 1
::method assign unguarded
  expose browser
  use strict arg address, ...
  if browser~identityHash \== .nil~identityHash then do       /* another place on this page is no journey */
    parse value browser~currentURL with here "#" part
    asked = .DOMUtil~text(address, "undefined")
    if asked~left(1) == "#" then asked = here || asked
    parse value .WebUrl~resolve(browser~currentURL, asked) with there "#" place
    if here == there & .DOMUtil~text(address, "undefined")~pos("#") > 0 then do
      if part == place then return .nil
      browser~showAddress(there || "#" || place)
      window = browser~documentNode~window
      event = .DOMEvent~new("hashchange", 0, 0)
      window~dispatchEventObject(event)
      browser~scriptErrors(event~handlerErrors)
      return .nil
    end
  end
  if browser~identityHash \== .nil~identityHash then browser~notice("a script wanted to go to" .DOMUtil~cut(.DOMUtil~text(address, "undefined"), 300))
  return .nil
::method replace unguarded
  use strict arg address, ...
  return self~assign(address)
::method toString unguarded
  return self~jsHostGet("href")
::method reload unguarded
  return .nil

::class DOMNavigator public
::method jsHostNumbers unguarded      /* all else here is text */
  return ""
::constant module_version "0.1-dev39"
::constant module_lastChanged "2027-01-02"
::method jsHostMethods unguarded
  return "sendBeacon javaEnabled"
::method sendBeacon unguarded          /* false: "not queued". Nothing is sent */
  return .false
::method init unguarded
  expose browser
  use strict arg browser
::method javaEnabled unguarded
  return .false
::method jsHostGet unguarded
  expose browser
  use strict arg key
  if key = "userAgent" then return browser~nameHere           /* what its host was told */
  if key = "language" then return "en-GB"
  if key = "cookieEnabled" | key = "onLine" then return .true
  if key = "languages" then return .DOMUtil~jsList(.array~of("en-GB", "en"))
  if key = "appName" then return "Netscape"
  if key = "appVersion" then do
    name = browser~nameHere
    if name~left(8) == "Mozilla/" then return name~substr(9)
    return "5.0"
  end
  if key = "product" then return "Gecko"
  if key = "platform" then return "Linux"
  if key = "vendor" | key = "doNotTrack" then return ""
  if key = "webdriver" then return .true         /* a program is at the wheel, and says so */
  if key = "maxTouchPoints" then return .JSNumber~new(0)
  if key = "hardwareConcurrency" then return .JSNumber~new(1)
  if key = "plugins" | key = "mimeTypes" then return .DOMUtil~jsList(.array~new)
  return .nil

::class BrowserLayout public
::constant module_version "0.1-dev39"
::constant module_lastChanged "2027-01-02"
::method styleOf class unguarded
  use strict arg element, prop, default = ""
  computed = element~computed
  if computed~hasIndex(prop) then return computed[prop]
  return default
::method isBlock class unguarded
  use strict arg element
  display = lower(.BrowserLayout~styleOf(element, "display", "inline"))
  return wordpos(display, "block list-item table flex grid") > 0
::method isNone class unguarded
  use strict arg element
  if wordpos(element~tagNameValue, "head link meta title script style base") > 0 then return 1
  if .BrowserLayout~clippedAway(element) then return 1
  return lower(.BrowserLayout~styleOf(element, "display", "inline")) = "none" | ,
         lower(.BrowserLayout~styleOf(element, "visibility", "visible")) = "hidden"
::method barOf class unguarded
  /* <progress> and <meter> as ten cells and a percentage; no value: an empty bar */
  use strict arg element
  low = 0
  high = element~getAttributeValue("max")
  if \datatype(high, "N") then high = 1
  if element~tagNameValue == "meter" then do
    low = element~getAttributeValue("min")
    if \datatype(low, "N") then low = 0
  end
  value = element~getAttributeValue("value")
  if \datatype(value, "N") | high <= low then return "[..........]"
  share = max(0, min(1, (value - low) / (high - low)))
  cells = (share * 10)~trunc
  return "[" || copies("#", cells) || copies(".", 10 - cells) || "]" (share * 100)~format( , 0) || "%"
::method nameOf class unguarded
  /* what a screen reader would say of a control that shows no words */
  use strict arg element
  do name over .array~of("aria-label", "title", "alt")
    t = .DOMUtil~collapseSpace(element~getAttributeValue(name))
    if t \== "" then return t
  end
  return .DOMUtil~collapseSpace(element~textContentValue)~left(60)~strip
::method holdsBlock class unguarded
  /* <a><h3>Title</h3><p>Text</p></a>: the link is inline, but what is in it has lines of its own */
  use strict arg element, deep
  if deep = 0 then return 0
  if wordpos(element~tagNameValue, "button select svg textarea video audio iframe progress meter") > 0 then return 0
  do c over element~shownChildren
    if c~nodeType \= 1 then iterate
    if .BrowserLayout~isNone(c) then iterate
    if .BrowserLayout~isBlock(c) then return 1
    if .BrowserLayout~holdsBlock(c, deep - 1) then return 1
  end
  return 0
::method clippedAway class unguarded
  /* text kept for screen readers: taken out of the flow and cut to a dot */
  use strict arg element
  if wordpos(word(lower(.BrowserLayout~styleOf(element, "position", "")), 1), "absolute fixed") = 0 then return 0
  w = word(lower(.BrowserLayout~styleOf(element, "width", "")), 1)
  h = word(lower(.BrowserLayout~styleOf(element, "height", "")), 1)
  tiny = wordpos(w, "0 0px 1px") > 0 & wordpos(h, "0 0px 1px") > 0
  return tiny & word(lower(.BrowserLayout~styleOf(element, "overflow", "")) "-", 1) == "hidden"
::method lengthCells class unguarded
  use strict arg value, available
  v = lower(strip(value))
  if v == "" | v = "auto" | v = "none" then return -1
  /* Split numeric prefix from unit suffix. Longest unit first is
     handled naturally here: "1rem" parses as 1 + "rem", never as
     "1r" + "em" (the news-cy.com crash, 22 Dec 2026). Unknown
     units and non-numeric values (calc(), var(), keywords) return
     -1 (auto) instead of raising bad arithmetic conversion. */
  i = 1
  if substr(v, 1, 1) = "-" | substr(v, 1, 1) = "+" then i = 2
  do while i <= length(v)
    c = substr(v, i, 1)
    if datatype(c, "N") | c = "." then i = i + 1
    else leave
  end
  num = left(v, i - 1)
  unit = substr(v, i)
  if \datatype(num, "N") then return -1
  n = num / 1
  select
    when unit == "%" then return trunc(available * n / 100)
    when unit == "px" then return max(0, trunc(n / 8))
    when unit == "em" | unit == "rem" then return max(0, trunc(n * 2))
    when unit == "ch" | unit == "ex" then return max(0, trunc(n))
    when unit == "pt" then return max(0, trunc(n / 6))
    when unit == "pc" then return max(0, trunc(n * 2))
    when unit == "in" then return max(0, trunc(n * 12))
    when unit == "cm" then return max(0, trunc(n * 4.7))
    when unit == "mm" then return max(0, trunc(n * 0.47))
    when unit == "vw" | unit == "vh" | unit == "vmin" | unit == "vmax" then ,
      return max(0, trunc(available * n / 100))
    when unit == "" then return max(0, trunc(n / 8))
    otherwise return -1
  end
::method boxSides class unguarded
  use strict arg element, prop, available
  value = .BrowserLayout~styleOf(element, prop, "")
  sides = .directory~new
  sides["top"] = 0
  sides["right"] = 0
  sides["bottom"] = 0
  sides["left"] = 0
  sides["leftAuto"] = 0
  sides["rightAuto"] = 0
  if value \== "" then do
    words = .DOMUtil~splitWords(value)
    vals = .array~new
    do w over words
      if lower(w) = "auto" then vals~append("auto")
      else vals~append(max(0, .BrowserLayout~lengthCells(w, available)))
    end
    select
      when vals~items = 1 then do
        sides["top"] = vals[1]
        sides["right"] = vals[1]
        sides["bottom"] = vals[1]
        sides["left"] = vals[1]
      end
      when vals~items = 2 then do
        sides["top"] = vals[1]
        sides["bottom"] = vals[1]
        sides["right"] = vals[2]
        sides["left"] = vals[2]
      end
      when vals~items = 3 then do
        sides["top"] = vals[1]
        sides["right"] = vals[2]
        sides["bottom"] = vals[3]
        sides["left"] = vals[2]
      end
      when vals~items >= 4 then do
        sides["top"] = vals[1]
        sides["right"] = vals[2]
        sides["bottom"] = vals[3]
        sides["left"] = vals[4]
      end
      otherwise nop
    end
  end
  do side over .array~of("top", "right", "bottom", "left")
    specific = .BrowserLayout~styleOf(element, prop || "-" || side, "")
    if specific \== "" then do
      if lower(specific) = "auto" then sides[side] = "auto"
      else sides[side] = max(0, .BrowserLayout~lengthCells(specific, available))
    end
  end
  if sides["left"] = "auto" then do
    sides["leftAuto"] = 1
    sides["left"] = 0
  end
  if sides["right"] = "auto" then do
    sides["rightAuto"] = 1
    sides["right"] = 0
  end
  if sides["top"] = "auto" then sides["top"] = 0
  if sides["bottom"] = "auto" then sides["bottom"] = 0
  /* vertical margins in cells are rows, and 1em is about one row */
  if prop = "margin" then do
    sides["top"] = min(sides["top"], 1)
    sides["bottom"] = min(sides["bottom"], 1)
  end
  return sides
::method hasBorder class unguarded
  use strict arg element
  doc = element~ownerDocument
  if doc~identityHash \== .nil~identityHash then if doc~noBorders then return 0
  border = lower(.BrowserLayout~styleOf(element, "border", ""))
  if border \== "", border \= "none", border \= "0" then return 1
  width = lower(.BrowserLayout~styleOf(element, "border-width", ""))
  if width \== "", width \= "0", width \= "none" then return 1
  return 0

::method layoutBlock class unguarded
  use strict arg element, available, lines, ansi, depth
  if .BrowserLayout~isNone(element) then return .nil
  tag = element~tagNameValue
  if tag = "hr" then do
    lines~append(copies("-", available))
    return .nil
  end
  /* a control or a picture is itself, however a style places it: Bootstrap makes
     every field a block, and as an empty box it was not seen */
  if wordpos(tag, "input select button textarea img svg") > 0 then do
    runs = .array~new
    .BrowserLayout~collectInline(element, runs)
    .BrowserLayout~flushInline(runs, element, available, lines, ansi, 0)
    return .nil
  end
  margin = .BrowserLayout~boxSides(element, "margin", available)
  padding = .BrowserLayout~boxSides(element, "padding", available)
  border = .BrowserLayout~hasBorder(element)
  borderCells = 0
  if border then borderCells = 1
  widthCells = .BrowserLayout~lengthCells(.BrowserLayout~styleOf(element, "width", ""), available)
  inner = available - margin["left"] - margin["right"] - padding["left"] - padding["right"] - borderCells * 2
  if widthCells >= 0 then inner = min(inner, widthCells)
  inner = max(4, inner)
  leftPad = margin["left"] + padding["left"] + borderCells
  if margin["leftAuto"], margin["rightAuto"] then ,
    leftPad = max(0, trunc((available - inner) / 2))
  do m = 1 to margin["top"]
    lines~append("")
  end
  startLine = lines~items + 1
  if border then lines~append(copies(" ", leftPad - 1) || "+" || copies("-", inner) || "+")
  do p = 1 to min(padding["top"], 1)
    lines~append("")
  end
  if tag = "table" then .BrowserLayout~layoutTable(element, inner, lines, ansi, leftPad, depth)
  else if tag = "pre" then do
    do line over element~textContentValue~makeArray("0a"x)
      lines~append(copies(" ", leftPad) || left(line, inner))
    end
  end
  else if lower(.BrowserLayout~styleOf(element, "display", "")) = "flex", ,
          lower(.BrowserLayout~styleOf(element, "flex-direction", "row")) \= "column" then ,
    .BrowserLayout~layoutFlexRow(element, inner, lines, ansi, leftPad, depth)
  else .BrowserLayout~layoutChildren(element, inner, lines, ansi, leftPad, depth)
  do p = 1 to min(padding["bottom"], 1)
    lines~append("")
  end
  if border then lines~append(copies(" ", leftPad - 1) || "+" || copies("-", inner) || "+")
  /* side borders and background */
  if border | .BrowserLayout~styleOf(element, "background-color", "") \== "" then do
    do i = startLine to lines~items
      line = lines[i]
      if border, i > startLine, i < lines~items then do
        plain = .BrowserLayout~stripAnsi(line)
        if length(plain) <= leftPad then ,
          lines[i] = copies(" ", leftPad - 1) || "|" || copies(" ", inner) || "|"
        else do
          padded = line || copies(" ", max(0, leftPad + inner - length(plain)))
          lines[i] = .BrowserLayout~overlayPlain(padded, "|", leftPad) || "|"
        end
      end
      if ansi = 1 then lines[i] = .BrowserLayout~ansiWrap(lines[i], element)
    end
  end
  do m = 1 to margin["bottom"]
    lines~append("")
  end
  return .nil

::method layoutFlexRow class unguarded
  use strict arg element, inner, lines, ansi, leftPad, depth
  gap = .BrowserLayout~lengthCells(.BrowserLayout~styleOf(element, "gap", "1em"), inner)
  if gap < 0 then gap = 2
  wrap = lower(.BrowserLayout~styleOf(element, "flex-wrap", "nowrap")) = "wrap"
  items = .array~new
  do child over element~shownChildren
    if child~nodeType = 1, \.BrowserLayout~isNone(child) then items~append(child)
    else if child~nodeType = 3, strip(child~dataValue) \== "" then do
      /* only for this drawing: the page itself has not changed */
      span = .DOMElement~new("span", element~ownerDocument)
      span~holdOnly(.DOMText~new(strip(child~dataValue), element~ownerDocument))
      items~append(span)
    end
  end
  if items~items = 0 then return .nil
  /* column widths: explicit width/flex-basis, else share what remains */
  widths = .array~new
  fixed = 0
  flexible = 0
  do child over items
    w = .BrowserLayout~lengthCells(.BrowserLayout~styleOf(child, "flex-basis", ""), inner)
    if w < 0 then w = .BrowserLayout~lengthCells(.BrowserLayout~styleOf(child, "width", ""), inner)
    if w >= 0 then do
      widths~append(w)
      fixed = fixed + w
    end
    else do
      widths~append(-1)
      flexible = flexible + 1
    end
  end
  share = 0
  if flexible > 0 then share = max(8, trunc((inner - fixed - gap * (items~items - 1)) / flexible))
  do i = 1 to widths~items
    if widths[i] < 0 then widths[i] = share
  end
  /* pack into rows */
  rowStart = 1
  do while rowStart <= items~items
    rowEnd = rowStart
    rowWidth = widths[rowStart]
    do while rowEnd < items~items
      nextWidth = rowWidth + gap + widths[rowEnd + 1]
      if wrap, nextWidth > inner then leave
      rowEnd = rowEnd + 1
      rowWidth = nextWidth
    end
    columns = .array~new
    maxRows = 0
    do i = rowStart to rowEnd
      sub = .array~new
      .BrowserLayout~layoutBlock(items[i], widths[i], sub, ansi, depth + 1)
      do while sub~items > 0, strip(sub[1]) == ""
        sub~delete(1)
      end
      do while sub~items > 0, strip(sub[sub~items]) == ""
        sub~delete(sub~items)
      end
      columns~append(sub)
      if sub~items > maxRows then maxRows = sub~items
    end
    do r = 1 to maxRows
      line = copies(" ", leftPad)
      do c = 1 to columns~items
        cell = ""
        if r <= columns[c]~items then cell = columns[c][r]
        if cell~identityHash == .nil~identityHash then cell = ""
        plain = .BrowserLayout~stripAnsi(cell)
        line = line || cell || copies(" ", max(0, widths[rowStart + c - 1] - length(plain)))
        if c < columns~items then line = line || copies(" ", gap)
      end
      lines~append(strip(line, "T"))
    end
    rowStart = rowEnd + 1
  end
  return .nil
::method layoutChildren class unguarded
  use strict arg element, inner, lines, ansi, leftPad, depth
  inlineRuns = .array~new
  listIndex = 0
  do child over element~shownChildren
    if child~nodeType = 3 then do
      .BrowserLayout~addRun(inlineRuns, child~dataValue, element)
      iterate
    end
    if child~nodeType \= 1 then iterate
    if .BrowserLayout~isNone(child) then iterate
    if child~tagNameValue = "br" then do
      .BrowserLayout~flushInline(inlineRuns, element, inner, lines, ansi, leftPad)
      inlineRuns = .array~new
      iterate
    end
    if .BrowserLayout~isBlock(child) | .BrowserLayout~holdsBlock(child, 4) then do
      .BrowserLayout~flushInline(inlineRuns, element, inner, lines, ansi, leftPad)
      inlineRuns = .array~new
      if child~tagNameValue = "li" then do
        listIndex = listIndex + 1
        marker = "* "
        parent = child~parentNode
        if parent~identityHash \== .nil~identityHash, parent~tagNameValue = "ol" then ,
          marker = listIndex || ". "
        sub = .array~new
        .BrowserLayout~layoutBlock(child, inner - length(marker), sub, ansi, depth + 1)
        first = 1
        do line over sub
          if first, strip(line) \== "" then do
            lines~append(copies(" ", leftPad) || marker || strip(line, "L"))
            first = 0
          end
          else if strip(line) \== "" then ,
            lines~append(copies(" ", leftPad + length(marker)) || strip(line, "L"))
        end
      end
      else do
        sub = .array~new
        .BrowserLayout~layoutBlock(child, inner, sub, ansi, depth + 1)
        do line over sub
          if strip(line) == "" then do
            if lines~items > 0, strip(lines[lines~items]) \== "" then lines~append("")
          end
          else lines~append(copies(" ", leftPad) || line)
        end
      end
    end
    else .BrowserLayout~collectInline(child, inlineRuns)
  end
  .BrowserLayout~flushInline(inlineRuns, element, inner, lines, ansi, leftPad)
  return .nil
::method addRun class unguarded
  use strict arg runs, text, element
  if text == "" then return .nil
  run = .directory~new
  run["text"] = text
  run["element"] = element
  runs~append(run)
  return .nil
::method collectInline class unguarded
  use strict arg element, runs
  tag = element~tagNameValue
  if tag = "img" then do
    alt = element~getAttributeValue("alt")
    if alt == "" then alt = "image"
    .BrowserLayout~addRun(runs, "[img: " || alt || "] ", element)
    return .nil
  end
  if tag = "iframe" | tag = "video" | tag = "audio" then do      /* named, never fetched */
    what = element~getAttributeValue("src")
    if what == "" & tag \= "iframe" then do
      what = element~getAttributeValue("title")
      if what == "" then do c over element~childNodesList
        if c~nodeType = 1 then if c~tagNameValue == "source" then do
          what = c~getAttributeValue("src")
          leave
        end
      end
    end
    what = .DOMUtil~cut(.DOMUtil~collapseSpace(what~translate(" ", xrange("00"x, "1f"x) || "7f"x))~strip, 200)
    kind = tag
    if tag = "iframe" then kind = "frame"
    if what == "" then .BrowserLayout~addRun(runs, "[" kind "] " , element)
    else .BrowserLayout~addRun(runs, "[" kind":" what "] ", element)
    return .nil
  end
  if tag = "progress" | tag = "meter" then do
    .BrowserLayout~addRun(runs, .BrowserLayout~barOf(element) || " ", element)
    return .nil
  end
  if tag = "svg" then do                     /* a drawing: only its name */
    name = element~getAttributeValue("aria-label")
    if element~getAttributeValue("aria-hidden") \== "true" & name \== "" then .BrowserLayout~addRun(runs, "[img: " || name || "] ", element)
    return .nil
  end
  if tag = "input" then do
    type = lower(element~getAttributeValue("type"))
    if type = "hidden" then return .nil
    if type = "checkbox" then do
      if element~isOn then .BrowserLayout~addRun(runs, "[x] ", element)
      else .BrowserLayout~addRun(runs, "[ ] ", element)
    end
    else if type = "radio" then do
      if element~isOn then .BrowserLayout~addRun(runs, "(*) ", element)
      else .BrowserLayout~addRun(runs, "( ) ", element)
    end
    else if type = "submit" | type = "button" | type = "reset" | type = "image" then do
      if type = "image" then label = .BrowserLayout~nameOf(element)
      else label = element~getAttributeValue("value")
      if type = "reset" & label == "" then label = "Reset"
      if label == "" then label = .BrowserLayout~nameOf(element)
      if label == "" then label = "Submit"
      .BrowserLayout~addRun(runs, "[ " || label || " ] ", element)
    end
    else if type = "file" then .BrowserLayout~addRun(runs, "[ file: none can be sent ] ", element)
    else do
      value = element~shownValue
      if type = "password" | element~masked then if value \== "" then value = "********"
      if value == "" then value = element~getAttributeValue("placeholder")
      widthCells = 34
      if type = "search" | element~getAttributeValue("name") = "q" then widthCells = 46
      .BrowserLayout~addRun(runs, "[" || left(value || copies("_", widthCells), widthCells) || "] ", element)
    end
    return .nil
  end
  if tag = "button" then do
    .BrowserLayout~addRun(runs, "[ ", element)
    from = runs~items + 1
    do c over element~shownChildren
      if c~nodeType = 3 then .BrowserLayout~addRun(runs, .DOMUtil~collapseSpace(c~dataValue), element)
      else if c~nodeType = 1 then if \.BrowserLayout~isNone(c) then .BrowserLayout~collectInline(c, runs)
    end
    seen = 0
    do k = from to runs~items until seen
      seen = runs[k]["text"]~strip \== ""
    end
    if \seen then .BrowserLayout~addRun(runs, .BrowserLayout~nameOf(element), element)    /* an icon alone */
    .BrowserLayout~addRun(runs, " ] ", element)
    return .nil
  end
  if tag = "textarea" then do
    value = .DOMUtil~collapseSpace(element~controlValue)
    if value == "" then value = element~getAttributeValue("placeholder")
    .BrowserLayout~addRun(runs, "[" || left(value || copies("_", 46), max(46, min(value~length, 400))) || "] ", element)
    return .nil
  end
  if tag = "select" then do
    chosen = ""
    if element~hasAttributeValue("multiple") then do o over element~optionsList
      if o~isOn then chosen = chosen || copies(", ", chosen \== "") || .DOMUtil~collapseSpace(o~textContentValue)~strip
    end
    else if element~chosenOption~identityHash \== .nil~identityHash then chosen = strip(element~chosenOption~textContentValue)
    .BrowserLayout~addRun(runs, "[" || chosen || " v] ", element)
    return .nil
  end
  do c over element~shownChildren
    if c~nodeType = 3 then .BrowserLayout~addRun(runs, c~dataValue, element)
    else if c~nodeType = 1, \.BrowserLayout~isNone(c) then do
      .BrowserLayout~collectInline(c, runs)
      if c~tagNameValue = "a" then .BrowserLayout~addRun(runs, "  ", c)
    end
  end
  return .nil
::method flushInline class unguarded
  use strict arg runs, element, inner, lines, ansi, leftPad
  if runs~items = 0 then return .nil
  /* word-wrap runs, keeping each word's element for ANSI */
  words = .array~new
  pendingSpace = 0
  do run over runs
    text = run["text"]
    if lower(.BrowserLayout~styleOf(run["element"], "white-space", "")) = "pre" then do
      w = .directory~new
      w["text"] = text
      w["element"] = run["element"]
      words~append(w)
      iterate
    end
    collapsed = .DOMUtil~collapseSpace(text)
    if collapsed == "" then do
      if words~items > 0 then pendingSpace = 1
      iterate
    end
    leadingSpace = left(text, 1) = " " | left(text, 1) = "0a"x | left(text, 1) = "09"x
    trailingSpace = right(text, 1) = " " | right(text, 1) = "0a"x | right(text, 1) = "09"x
    parts = .DOMUtil~splitWords(collapsed)
    do k = 1 to parts~items
      w = .directory~new
      w["text"] = parts[k]
      w["element"] = run["element"]
      w["spaceBefore"] = (k > 1) | leadingSpace | pendingSpace
      words~append(w)
      pendingSpace = 0
    end
    if trailingSpace then pendingSpace = 1
  end
  align = lower(.BrowserLayout~styleOf(element, "text-align", "left"))
  line = ""
  lineWords = .array~new
  lineLen = 0
  do w over words
    wordLen = length(w["text"])
    need = wordLen
    if lineLen > 0, w~hasIndex("spaceBefore"), w["spaceBefore"] then need = need + 1
    if lineLen > 0, lineLen + need > inner then do
      .BrowserLayout~emitLine(lineWords, align, inner, lines, ansi, leftPad)
      lineWords = .array~new
      lineLen = 0
      need = wordLen
    end
    if w["text"] \== "" then do
      if lineLen > 0, w~hasIndex("spaceBefore"), w["spaceBefore"] then do
        space = .directory~new
        space["text"] = " "
        space["element"] = w["element"]
        lineWords~append(space)
        lineLen = lineLen + 1
      end
      lineWords~append(w)
      lineLen = lineLen + wordLen
    end
  end
  if lineWords~items > 0 then .BrowserLayout~emitLine(lineWords, align, inner, lines, ansi, leftPad)
  return .nil
::method emitLine class unguarded
  use strict arg lineWords, align, inner, lines, ansi, leftPad
  text = ""
  plainLen = 0
  do w over lineWords
    plainLen = plainLen + length(w["text"])
    if ansi = 2 then text = text || .BrowserLayout~markWrap(w["text"], w["element"])
    else if ansi then text = text || .BrowserLayout~ansiWrap(w["text"], w["element"])
    else text = text || w["text"]
  end
  pad = 0
  if align = "center" then pad = max(0, trunc((inner - plainLen) / 2))
  if align = "right" then pad = max(0, inner - plainLen)
  lines~append(copies(" ", leftPad + pad) || text)
  return .nil
::method layoutTable class unguarded
  /* the rows of this table, not of one inside it; each cell is laid out like
     a block of its own, so that no words are lost */
  use strict arg table, inner, lines, ansi, leftPad, depth = 0
  rows = .array~new
  parts = .array~of(table)
  do while parts~items > 0
    part = parts[1]
    parts~delete(1)
    ahead = .array~new
    do c over part~shownChildren
      if c~nodeType \= 1 then iterate
      if .BrowserLayout~isNone(c) then iterate
      select
        when c~tagNameValue == "tr" then rows~append(c)
        when wordpos(c~tagNameValue, "thead tbody tfoot form center") > 0 then ahead~append(c)
        when wordpos(c~tagNameValue, "caption") > 0 then .BrowserLayout~layoutBlock(c, inner, lines, ansi, depth + 1)
        otherwise nop
      end
    end
    do i = ahead~items to 1 by -1
      parts~insert(ahead[i], .nil)
    end
  end
  grid = .array~new
  columns = 0
  do row over rows
    cells = .array~new
    do c over row~shownChildren
      if c~nodeType \= 1 then iterate
      if c~tagNameValue \== "td" & c~tagNameValue \== "th" then iterate
      if .BrowserLayout~isNone(c) then iterate
      cells~append(c)
    end
    if cells~items > 0 then grid~append(cells)
    columns = max(columns, cells~items)
  end
  if grid~items = 0 then return .nil
  /* one column: a page laid out with a table */
  if columns = 1 | inner < columns * 7 then do
    do cells over grid
      do c over cells
        sub = .array~new
        .BrowserLayout~layoutChildren(c, inner, sub, ansi, 0, depth + 1)
        do l over sub
          lines~append(copies(" ", leftPad) || l)
        end
      end
    end
    return .nil
  end
  room = inner - (columns - 1) * 3
  wish = .array~new
  total = 0
  do k = 1 to columns
    w = 4
    do cells over grid
      if cells~items \= columns then iterate
      w = max(w, min(room, length(.DOMUtil~collapseSpace(cells[k]~textContentValue)) + 8 * (cells[k]~childNodesList~items > 1)))
    end
    wish[k] = w
    total = total + w
  end
  if total > room then do
    /* narrow columns keep their width, the others share */
    fair = room % columns
    wide = 0
    left_ = room
    do k = 1 to columns
      if wish[k] <= fair then left_ = left_ - wish[k]
      else wide = wide + wish[k]
    end
    do k = 1 to columns
      if wish[k] > fair then wish[k] = max(4, trunc(left_ * wish[k] / wide))
    end
  end
  do cells over grid
    subs = .array~new
    height = 0
    do k = 1 to cells~items
      sub = .array~new
      w = wish[k]
      if cells~items < columns & k = cells~items then do z = k + 1 to columns
        w = w + wish[z] + 3
      end
      .BrowserLayout~layoutChildren(cells[k], w, sub, ansi, 0, depth + 1)
      do while sub~items > 0
        if .BrowserLayout~stripAnsi(sub[sub~items])~strip \== "" then leave
        sub~delete(sub~items)
      end
      subs~append(sub)
      height = max(height, sub~items)
    end
    do r = 1 to height
      out = ""
      do k = 1 to cells~items
        cell = ""
        if r <= subs[k]~items then cell = subs[k][r]
        plain = .BrowserLayout~stripAnsi(cell)
        out = out || cell
        if k < cells~items then out = out || copies(" ", max(0, wish[k] - length(plain))) || " | "
      end
      lines~append(copies(" ", leftPad) || strip(out, "T"))
    end
  end
  return .nil

::method overlayPlain class unguarded
  use strict arg text, ch, plainPos
  plain = 0
  i = 1
  do while i <= length(text)
    if substr(text, i, 1) = "1b"x then do
      j = pos("m", text, i)
      if j = 0 then leave
      i = j + 1
      iterate
    end
    plain = plain + 1
    if plain = plainPos then return left(text, i - 1) || ch || substr(text, i + 1)
    i = i + 1
  end
  return text || copies(" ", max(0, plainPos - plain - 1)) || ch
::method stripAnsi class unguarded
  use strict arg text
  if text~pos("1b"x) = 0 then return text
  out = .MutableBuffer~new
  from = 1
  do forever
    i = text~pos("1b"x, from)
    if i = 0 then leave
    out~append(text~substr(from, i - from))
    j = text~pos("m", i)
    if j = 0 then return out~string
    from = j + 1
  end
  out~append(text~substr(from))
  return out~string
::method markWrap class unguarded
  /* for a screen: the word carries the number of the link or control that it
     belongs to. The numbers are given by RexxmasBrowser~screen. */
  use strict arg text, element
  node = element
  do while node~identityHash \== .nil~identityHash
    if node~nodeType = 1 then if node~markNumber > 0 then ,
      return "1b"x || "[" || node~markNumber || "m" || text || "1b"x || "[0m"
    node = node~outerParent
  end
  return text
::method ansiWrap class unguarded
  use strict arg text, element
  if text == "" then return text
  codes = .array~new
  if lower(.BrowserLayout~styleOf(element, "font-weight", "")) = "bold" then codes~append("1")
  if lower(.BrowserLayout~styleOf(element, "font-style", "")) = "italic" then codes~append("3")
  if pos("underline", lower(.BrowserLayout~styleOf(element, "text-decoration", ""))) > 0 then codes~append("4")
  fg = .BrowserLayout~ansiColor(.BrowserLayout~styleOf(element, "color", ""), 0)
  if fg \== "" then codes~append(fg)
  bg = .BrowserLayout~ansiColor(.BrowserLayout~styleOf(element, "background-color", ""), 1)
  if bg \== "" then codes~append(bg)
  if codes~items = 0 then return text
  return "1b"x || "[" || codes~toString("L", ";") || "m" || text || "1b"x || "[0m"
::method ansiColor class unguarded
  use strict arg value, background
  v = lower(strip(value))
  if v == "" | v = "transparent" | v = "inherit" then return ""
  names = .directory~new
  names["black"] = 0
  names["red"] = 1
  names["green"] = 2
  names["yellow"] = 3
  names["blue"] = 4
  names["magenta"] = 5
  names["purple"] = 5
  names["cyan"] = 6
  names["white"] = 7
  names["gray"] = 8
  names["grey"] = 8
  names["orange"] = 3
  names["pink"] = 5
  names["brown"] = 3
  base = 30
  if background then base = 40
  if names~hasIndex(v) then do
    code = names[v]
    if code >= 8 then return (base + 60 + code - 8)~string
    return (base + code)~string
  end
  rgb = .BrowserLayout~parseColor(v)
  if rgb~identityHash == .nil~identityHash then return ""
  r = trunc(rgb[1] * 5 / 255 + 0.5)
  g = trunc(rgb[2] * 5 / 255 + 0.5)
  b = trunc(rgb[3] * 5 / 255 + 0.5)
  cube = 16 + 36 * r + 6 * g + b
  if background then return "48;5;" || cube
  return "38;5;" || cube
::constant COLOURNAMES "black 000000 silver c0c0c0 gray 808080 grey 808080 white ffffff maroon 800000 red ff0000 purple 800080 fuchsia ff00ff magenta ff00ff green 008000 lime 00ff00 olive 808000 yellow ffff00 navy 000080 blue 0000ff teal 008080 aqua 00ffff cyan 00ffff orange ffa500 pink ffc0cb brown a52a2a gold ffd700 tomato ff6347 crimson dc143c indigo 4b0082 violet ee82ee coral ff7f50 salmon fa8072 khaki f0e68c beige f5f5dc ivory fffff0 lavender e6e6fa turquoise 40e0d0 tan d2b48c chocolate d2691e darkblue 00008b darkgreen 006400 darkred 8b0000 darkgray a9a9a9 darkgrey a9a9a9 lightgray d3d3d3 lightgrey d3d3d3 lightblue add8e6 lightgreen 90ee90 steelblue 4682b4 royalblue 4169e1 slategray 708090 whitesmoke f5f5f5 rebeccapurple 663399"
/* red and #f00 as getComputedStyle says them: rgb(255, 0, 0) */
::method asRgb class unguarded
  use strict arg v
  v = v~strip
  known = wordpos(lower(v), .BrowserLayout~COLOURNAMES)
  if known > 0 & known // 2 = 1 then v = "#" || word(.BrowserLayout~COLOURNAMES, known + 1)
  if lower(v) == "transparent" then return "rgba(0, 0, 0, 0)"
  if left(v, 1) \== "#" then return v
  if \v~substr(2)~datatype("X") then return v
  if v~length = 9 then return "rgba(" || x2d(v~substr(2, 2)) || "," x2d(v~substr(4, 2)) || "," x2d(v~substr(6, 2)) || "," format(x2d(v~substr(8, 2)) / 255, , 3) / 1 || ")"
  rgb = .BrowserLayout~parseColor(v)
  if rgb~identityHash == .nil~identityHash then return v
  return "rgb(" || rgb[1] || "," rgb[2] || "," rgb[3] || ")"
::method parseColor class unguarded
  use strict arg v
  if left(v, 1) = "#" then do
    hex = substr(v, 2)
    if length(hex) = 3 then hex = substr(hex,1,1)||substr(hex,1,1)||substr(hex,2,1)||substr(hex,2,1)||substr(hex,3,1)||substr(hex,3,1)
    if length(hex) >= 6 then return .array~of(x2d(left(hex,2)), x2d(substr(hex,3,2)), x2d(substr(hex,5,2)))
    return .nil
  end
  if left(v, 4) = "rgb(" | left(v, 5) = "rgba(" then do
    inner = substr(v, pos("(", v) + 1)
    inner = left(inner, pos(")", inner) - 1)
    parts = inner~makeArray(",")
    if parts~items >= 3 then return .array~of(parts[1]~strip, parts[2]~strip, parts[3]~strip)
  end
  return .nil

::class OneProfile          /* the same answer for every host */
::method init
  expose profile
  use strict arg profile
  if \profile~isA(.ScriptProfile) then profile = .nil
::method forHost
  expose profile
  use strict arg host
  return profile
::requires "ScriptProfile.cls"
::requires "Rexxmas.cls"
::requires "DOMCSS.cls"

::class PageFetcher public
::constant module_version "0.1-dev39"
::constant module_lastChanged "2027-01-02"
/* fetch() for a page's scripts, with a browser's rules: another origin
   answers only a simple request, and is read only when it says so. */
::method init unguarded
  expose browser
  use strict arg browser
::method fetch unguarded
  expose browser
  use strict arg request
  page = browser~baseUrlValue
  target = .WebUrl~resolve(page, request["url"])
  ask = .directory~new
  ask["url"] = target
  ask["purpose"] = "SCRIPT"
  ask["initiator"] = page
  ask["method"] = request["method"]
  if request["body"]~identityHash \== .nil~identityHash then ask["body"] = request["body"]
  if request["headers"]~hasIndex("content-type") then ask["contentType"] = request["headers"]["content-type"]
  foreign = \.WebUrl~sameOrigin(page, target)
  /* the script's own headers: the transport decides which of them go. A name or a value with a line
     end is none. To another origin they do not go: that would need a question first (preflight) */
  extra = ""
  names = ""
  do name over request["headers"]~allIndexes~sort
    if name~lower == "content-type" then iterate
    value = request["headers"][name]~string
    if verify(name || value, "0a0d00"x, "M") > 0 then iterate
    names = names name~lower
    extra = extra || name~lower || ": " || value || "0a"x
  end
  if foreign then do
    do name over names~makeArray(" ")
      if wordpos(name, "accept accept-language content-language") > 0 then iterate
      if name \== "" then browser~notice("a script's header was not sent to another origin:" name)
    end
  end
  else if extra \== "" then ask["extra"] = extra
  if foreign then do
    simple = wordpos(ask["method"]~upper, "GET HEAD POST") > 0
    if ask["contentType"]~isA(.String) then do
      type = ask["contentType"]~lower
      parse var type type ";" .
      if type \== "" then if wordpos(type, "application/x-www-form-urlencoded multipart/form-data text/plain") = 0 then simple = 0
    end
    if \simple then do; raised = .array~of("another origin answers only a simple request"); raise syntax 98.900 additional (raised); end
  end
  fetched = browser~transport~fetch(ask)
  if fetched["refused"] \== "" then browser~notice("a script's request was" fetched["error"])
  if fetched["error"] \== "" then do; raised = .array~of(fetched["error"]); raise syntax 98.900 additional (raised); end
  if \.WebUrl~sameOrigin(page, fetched["url"]) then do
    allowed = ""
    if fetched["headers"]~hasIndex("access-control-allow-origin") then allowed = fetched["headers"]["access-control-allow-origin"]
    if allowed \== "*" & allowed \== .WebUrl~originOf(.WebUrl~parseURL(page)) then do
      raised = .array~of("the other origin does not let this page read the answer")
      raise syntax 98.900 additional (raised)
    end
  end
  headers = .directory~new
  do name over fetched["headers"]~allIndexes
    if name \== "set-cookie" then headers[name] = fetched["headers"][name]
  end
  response = .directory~new
  response["status"] = fetched["status"]
  response["headers"] = headers
  response["body"] = fetched["body"]
  response["url"] = fetched["url"]
  response["redirected"] = (fetched["url"] \= target)
  return response

::class ModuleResolver public
::constant module_version "0.1-dev39"
::constant module_lastChanged "2027-01-02"
/* Where the modules of a page come from. A name is looked up in the page's import map
   (<script type="importmap">, with scopes), a file is asked for once however many modules name it,
   and a page of HTML in the place of a module is not run as one. */
::method init unguarded
  expose browser had maps mapTexts
  use strict arg browser
  had = .directory~new
  maps = .array~new
  mapTexts = .array~new
::method resolve unguarded
  expose browser had
  use strict arg spec, referrer = ""
  if browser~scriptsOver then return .nil        /* stopped scripts ask for no more modules */
  base = referrer
  if base == "" then base = browser~baseUrlValue
  parse var base base "#"
  address = self~address(spec, base)
  if address == "" then do
    browser~notice("a module named '"spec"' is in no import map of the page")
    return .nil
  end
  if had~hasIndex(address) then return had[address]
  ask = .directory~new
  ask["url"] = address
  ask["purpose"] = "PART"
  ask["initiator"] = browser~baseUrlValue
  fetched = browser~transport~fetch(ask)
  out = .nil
  good = fetched["error"] == ""
  if good then good = fetched["status"] >= 200
  if good then good = fetched["status"] < 300
  if good then do
    type = ""
    if fetched["headers"]~isA(.directory) then type = fetched["headers"]["content-type"]
    if type~identityHash == .nil~identityHash then type = ""
    if lower(type)~pos("text/html") > 0 then browser~notice("a module was not run, its answer is a page of HTML:" address)
    else do
      out = .directory~new
      out["source"] = fetched["body"]
      out["url"] = fetched["url"]
    end
  end
  had[address] = out
  return out
/* The address a name stands for, or "" */
::method address private unguarded
  expose maps
  use strict arg spec, base
  self~readMaps
  full = self~asAddress(spec, base)
  name = full
  if name == "" then name = spec
  /* the scopes first, the longest first; then the map for all */
  do scope over .array~of(.true, .false)
    best = ""
    found = ""
    do one over maps
      if scope then do
        if one["scope"] == "" then iterate
        if one["scope"] \== base then do
          if right(one["scope"], 1) \== "/" then iterate
          if \abbrev(base, one["scope"]) then iterate
        end
      end
      else if one["scope"] \== "" then iterate
      if \one["names"]~hasIndex(name) then do
        /* a name that ends in / stands for all that begins so: the longest counts */
        key = ""
        do k over one["names"]~allIndexes
          if right(k, 1) \== "/" then iterate
          if \abbrev(name, k) then iterate
          if length(k) > length(key) then key = k
        end
        if key == "" then iterate
        to = .WebUrl~resolve(one["names"][key], substr(name, length(key) + 1))
        if \abbrev(to, one["names"][key]) then iterate         /* ../ out of it */
      end
      else to = one["names"][name]
      if length(one["scope"]) >= length(best) then do
        if found \== "" then if one["scope"] == best then iterate   /* the first map that has it */
        best = one["scope"]
        found = to
      end
    end
    if found \== "" then return found
  end
  return full
/* ./x, ../x, /x and https://x as an address; "" for a bare name */
::method asAddress private unguarded
  use strict arg spec, base
  if abbrev(spec, "/") | abbrev(spec, "./") | abbrev(spec, "../") then return .WebUrl~resolve(base, spec)
  scheme = left(spec, max(pos(":", spec) - 1, 0))
  if scheme == "" then return ""
  if \datatype(left(scheme, 1), "M") then return ""
  if verify(lower(scheme), "abcdefghijklmnopqrstuvwxyz0123456789+-.") > 0 then return ""
  return .WebUrl~resolve(base, spec)
/* Each map in the page is read once; one that a script adds later counts for what is asked after it. */
::method readMaps private unguarded
  expose browser maps mapTexts
  do el over browser~documentNode~getElementsNamed("script")
    if lower(strip(el~getAttributeValue("type"))) \== "importmap" then iterate
    text = el~textContentValue
    if mapTexts~hasItem(text) then iterate
    mapTexts~append(text)
    self~readMap(text, browser~baseUrlValue)
  end
::method readMap private unguarded
  expose browser maps
  use strict arg text, base
  signal on syntax name noMap
  top = .JSJsonReader~read(browser~engineObject~interpreter, text)
  signal off syntax
  if \top~isA(.JSObject) then signal noMap
  imports = top~jsGet("imports")
  if imports~isA(.JSObject) then self~keepMap("", imports, base)
  scopes = top~jsGet("scopes")
  if scopes~isA(.JSObject) then do name over scopes~jsKeys
    if scopes~jsGet(name)~isA(.JSObject) then self~keepMap(.WebUrl~resolve(base, name), scopes~jsGet(name), base)
  end
  return
noMap:
  browser~notice("an import map of the page is no good JSON")
  return
::method keepMap private unguarded
  expose maps
  use strict arg scope, names, base
  one = .directory~new
  one["scope"] = scope
  kept = .table~new
  do name over names~jsKeys
    to = names~jsGet(name)
    if \to~isA(.JSString) then iterate
    to = self~asAddress(to~value, base)
    if to == "" then iterate
    key = self~asAddress(name, base)
    if key == "" then key = name
    if right(key, 1) == "/" then if right(to, 1) \== "/" then iterate
    kept[key] = to
  end
  one["names"] = kept
  maps~append(one)

::class OfflineTransport public
::constant module_version "0.1-dev39"
::constant module_lastChanged "2027-01-02"
/* The transport of a browser that was given none. */
::method log unguarded
  return .array~new
::method heldSends unguarded
  return .array~new
::method scriptCookies unguarded
  return ""
::method setScriptCookie unguarded
  return self
::method pageStarted unguarded
  return self
::method arm unguarded
  return self
::method disarm unguarded
  return self
::method fetch unguarded
  use strict arg request
  out = .directory~new
  out["status"] = 0
  out["headers"] = .directory~new
  out["body"] = ""
  out["url"] = request["url"]
  out["error"] = "this browser has no network"
  out["refused"] = "OFFLINE"
  return out

::requires "WebUrl.cls"
::requires "Rexxmas.cls"
::requires "DOMCSS.cls"
