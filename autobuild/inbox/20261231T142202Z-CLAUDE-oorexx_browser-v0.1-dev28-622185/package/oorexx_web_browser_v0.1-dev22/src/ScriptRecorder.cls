/* ScriptRecorder.cls - finds out which scripts of a page a reader can do
   without, by trying. Architecture: Tom Dyer (profiles, 24 Dec 2026). Code:
   Claude (Opus 5.6), lane cornerman-browser.

   The page is loaded twice in full; what differs between the two (a clock, an
   advert) does not count. Then it is loaded with scripts left out, first all,
   then by halves, until it is known which ones must run for the same text,
   links and fields, and the same buttons and fields that react to a click or
   a key. Nothing is asked of the web site again: every answer is kept.

   A script that may clean HTML or look at a form before it is sent is never
   proposed: leaving it out may change nothing that can be seen here, and
   matter. It is tried last, and what it costs stands in a comment.
   This shows what one page needs on one day. A person reads the proposal.   */
::class ScriptRecorder public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::constant GUARDS "DOMPurify sanitizeHtml checkValidity setCustomValidity reportValidity"
::attribute scripts get            /* one directory for each: number address code seconds names */
::attribute fullSeconds get
::attribute leastSeconds get
::attribute runs get
::attribute steady get             /* 0: the page is not twice the same */
::attribute base unguarded         /* a ScriptProfile that holds already, or .nil */
::method init
  expose transport say scripts skipping recording runs steady width
  use strict arg transport, say = .nil
  transport = .KeptTransport~new(transport)
  scripts = .array~new
  skipping = .set~new
  recording = 0
  runs = 0
  steady = 1
  width = 100
  self~base = .nil
::method tell private
  expose say
  use strict arg text
  if say~identityHash \== .nil~identityHash then say~logLine(text)

/* asked by the browser for each script: names to stand in for it, or .nil */
::method verdict unguarded
  expose skipping scripts
  use strict arg number, address, code
  if self~base~identityHash \== .nil~identityHash then do
    v = self~base~verdict(address, code)
    if v~identityHash \== .nil~identityHash then return v
  end
  if \skipping~hasIndex(number) then return .nil
  if scripts~hasIndex(number) then return scripts[number]["names"]
  return ""
::method before unguarded
  expose recording scripts namesBefore started
  use strict arg browser, number, address, code
  if \recording then return
  namesBefore = browser~engineObject~interpreter~globalNames
  started = .DateTime~new
::method after unguarded
  expose recording scripts namesBefore started
  use strict arg browser, number, address, code
  if \recording then return
  d = .directory~new
  d["number"] = number
  d["address"] = address
  d["code"] = code
  d["seconds"] = (.DateTime~new - started)~totalMicroSeconds / 1000000
  made = browser~engineObject~interpreter~globalNames~difference(namesBefore)
  names = .array~new
  do n over made~allIndexes~sort
    if n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_$") = 0 & n~length <= 60 & names~items < 40 then names~append(n)
  end
  d["names"] = names~toString("L", " ")
  d["guard"] = 0
  do g over self~GUARDS~makeArray(" ")
    if code~pos(g) > 0 then d["guard"] = 1
  end
  if code~pos("addEventListener('submit'") + code~pos('addEventListener("submit"') + code~pos(".onsubmit") > 0 then d["guard"] = 1
  d["why"] = ""
  scripts[number] = d

::method load private
  expose transport width runs
  use strict arg url, what
  runs = runs + 1
  b = .RexxmasBrowser~new(width, transport)
  b~recorder = self
  b~localFiles = 0
  t = .DateTime~new
  b~loadURL(url)
  seen = .bag~new
  do line over b~render(0)~makeArray("0a"x)
    if line~strip \== "" then seen~put("text" line~space)
  end
  do l over b~links
    seen~put("link" l["href"])
  end
  do c over b~controls
    seen~put("field" c["tag"] c["type"] c["text"])
    do e over c["element"]~listenerTypes
      if wordpos(e, "click change input submit keydown keyup") > 0 then seen~put("reacts" e || ":" c["tag"] c["text"])
    end
  end
  d = .directory~new
  d["seen"] = seen
  d["seconds"] = (.DateTime~new - t)~totalMicroSeconds / 1000000
  d["status"] = b~lastStatus
  d["stopped"] = b~securityManagerObject~stopped
  d["url"] = b~currentURL
  b~close
  self~tell("load" runs || ":" what || "," d["seconds"]~format(, 1) "seconds," seen~items "things on the page")
  return d

::method record
  expose transport scripts skipping recording steady always sometimes fullSeconds leastSeconds risky riskySeconds allOut
  use strict arg url
  recording = 1
  first = self~load(url, "in full")
  recording = 0
  if first["status"]~word(2) \== "200" then return self~failed(first["status"])
  if first["stopped"] then self~tell("the page's scripts used up their time: what comes late is not in this")
  second = self~load(url, "in full again")
  fullSeconds = second["seconds"]               /* both sides with the scripts read and the answers kept */
  always = first["seen"]~intersection(second["seen"])
  sometimes = first["seen"]~union(second["seen"])
  steady = always~items = first["seen"]~items & always~items = second["seen"]~items
  if \steady then self~tell("the page is not twice the same:" sometimes~items - 2 * always~items "things differ and do not count")
  may = .array~new
  do s over scripts
    if \s["guard"] then may~append(s["number"])
    else s["why"] = ""
  end
  leastSeconds = fullSeconds
  self~try(url, may)
  proposed = .set~new~~putAll(skipping)
  proposedSeconds = leastSeconds
  guarded = .array~new
  do s over scripts
    if s["guard"] then guarded~append(s["number"])
  end
  if guarded~items > 0 then self~tell("now the scripts that are not proposed whatever comes out:" guarded~items)
  self~try(url, guarded)
  risky = skipping~difference(proposed)
  skipping = proposed
  riskySeconds = leastSeconds
  leastSeconds = proposedSeconds
  /* and what the page is with none of them, for a person to look at */
  allOut = ""
  if skipping~items < scripts~items then do
    keep = skipping
    skipping = .set~new
    do s over scripts
      skipping~put(s["number"])
    end
    none = self~load(url, "with no script at all")
    skipping = keep
    allOut = .array~of(none["seconds"], self~words(always~difference(none["seen"])), self~words(none["seen"]~difference(sometimes)))
  end
  return 1
/* what a reader sees of it, at most ten lines */
::method words private
  use strict arg things
  out = .array~new
  do t over things~allItems~sort
    if t~word(1) == "text" & out~items < 10 then out~append(.DOMUtil~cut(t~subword(2), 100))
  end
  return out
::method failed private
  use strict arg why
  self~tell("the page did not load:" why)
  return 0
/* leaves out as much of the list as it can */
::method try private
  expose skipping scripts leastSeconds
  use strict arg url, list
  if list~items = 0 then return
  do n over list
    skipping~put(n)
  end
  seen = self~load(url, "without" skipping~items "scripts")
  lost = self~difference(seen["seen"])
  if seen["stopped"] & lost == "" then lost = "the scripts used up their time"
  if lost == "" then do
    leastSeconds = seen["seconds"]
    return
  end
  do n over list
    skipping~remove(n)
  end
  if list~items = 1 then do
    scripts[list[1]]["why"] = lost
    self~tell("script" list[1] "must run:" lost)
    return
  end
  half = list~items % 2
  self~try(url, list~section(1, half))
  self~try(url, list~section(half + 1))
/* "" when the page is the same, else the first difference in words */
::method difference private
  expose always sometimes
  use strict arg seen
  gone = always~difference(seen)
  new = seen~difference(sometimes)
  if gone~items + new~items = 0 then return ""
  out = ""
  if gone~items > 0 then out = gone~items "missing, such as" .DOMUtil~cut(gone~allItems~sort[1], 70)
  if new~items > 0 then do
    if out \== "" then out = out || ";"
    out = strip(out new~items "that the full page does not have, such as" .DOMUtil~cut(new~allItems~sort[1], 70))
  end
  return out
::method leftOut
  expose skipping scripts
  out = .array~new
  do s over scripts
    if skipping~hasIndex(s["number"]) then out~append(s)
  end
  return out

/* the proposal as profile text: all is out but what must run */
::method proposal
  expose scripts skipping runs fullSeconds leastSeconds steady risky riskySeconds allOut
  use strict arg name, host, like = ""
  out = .array~new
  out~append("# Proposed by ScriptRecorder on" .DateTime~new~isoDate~left(10) "from" runs "loads of a page of" host || ".")
  out~append("# In full" fullSeconds~format(, 1) "seconds. The same text, links, fields and reactions with" skipping~items "of" scripts~items "scripts left out:" leastSeconds~format(, 1) "seconds.")
  if risky~items > 0 then out~append("#" risky~items "more would change nothing either and leave" riskySeconds~format(, 1) "seconds, but may clean HTML or look at a form before it is sent: see DECIDE.")
  if allOut~isA(.Array) then do
    out~append("# With no script at all" allOut[1]~format(, 1) "seconds. If what goes is nothing to you, take out the keep lines.")
    do t over allOut[2]
      out~append("#   gone:" t)
    end
    do t over allOut[3]
      out~append("#   new: " t)
    end
  end
  if \steady then out~append("# The page is not twice the same: look at it yourself.")
  out~append("profile" name)
  if like \== "" then out~append("like" like)
  out~append("script *")
  out~append("holds *")
  absent = .set~new
  do s over scripts
    if skipping~hasIndex(s["number"]) then do
      do n over s["names"]~space~makeArray(" ")
        if n \== "" then absent~put(n)
      end
      iterate
    end
    why = s["why"]
    if risky~hasIndex(s["number"]) then why = "DECIDE: changes nothing seen, but may clean HTML or look at a form"
    if why == "" then why = "it was not tried"
    why = why~translate(" ", xrange("00"x, "1f"x))
    if s["address"] \== "" then out~append("keep" .ScriptRecorder~general(s["address"]) "  #" why)
    else do
      mark = .ScriptRecorder~mark(s["code"])
      if mark == "" then out~append("# a script in the page that no line can name must run:" .DOMUtil~cut(s["code"]~translate(" ", xrange("00"x, "1f"x))~space, 50))
      else out~append("keep-holds" mark "  #" why)
    end
  end
  if absent~items > 0 then out~append("absent" absent~allIndexes~sort~toString("L", " "))
  out~append("site" host name)
  return out
/* An address without its version: digits and hashes in a file's name change
   with every release. */
::method general class unguarded
  use strict arg address
  parse var address address "?"
  parse var address address "#"
  slash = address~lastPos("/")
  dir = address~left(slash)
  file = address~substr(slash + 1)
  out = ""
  do part over file~changeStr("-", " - ")~changeStr(".", " . ")~makeArray(" ")
    if part~length >= 6 & part~verify("0123456789", "M") > 0 & part~verify("0123456789abcdefABCDEF") = 0 then part = "*"
    else if part~length >= 16 & part~verify("0123456789", "M") > 0 then part = "*"
    out = out || part
  end
  return dir || out || "*"
/* the first words of a script that a line can hold and that say enough */
::method mark class unguarded
  use strict arg code
  do line over code~translate("0a"x, "0d"x)~makeArray("0a"x)
    line = line~strip
    if line~pos("#") + line~pos("09"x) > 0 | line~left(2) == "//" | line~left(2) == "/*" then iterate
    if line~length < 20 then iterate
    return line~left(min(70, line~length))~strip
  end
  return ""

/* a transport that keeps every answer to a GET and sends nothing else */
::class KeptTransport public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-24"
::attribute kept
::method init unguarded
  expose real kept
  use strict arg real
  kept = .directory~new
::method fetch unguarded
  expose real kept
  use strict arg request
  method = "GET"
  if request~hasIndex("method") then method = request["method"]
  if method \== "GET" then return self~nothing(request["url"])
  if \kept~hasIndex(request["url"]) then kept[request["url"]] = real~fetch(request)
  return kept[request["url"]]
::method fetchAll unguarded
  expose real kept
  use strict arg requests
  ask = .array~new
  do r over requests
    if \kept~hasIndex(r["url"]) then ask~append(r)
  end
  if ask~items > 0 then do
    answers = real~fetchAll(ask)
    do i = 1 to ask~items
      kept[ask[i]["url"]] = answers[i]
    end
  end
  out = .array~new
  do r over requests
    out~append(kept[r["url"]])
  end
  return out
::method nothing private unguarded
  use strict arg url
  d = .directory~new
  d["status"] = 0
  d["headers"] = .directory~new
  d["body"] = ""
  d["url"] = url
  d["error"] = "not sent while recording"
  d["refused"] = "RECORDING"
  return d
::method unknown unguarded
  expose real
  use strict arg name, args
  return real~sendWith(name, args)

::requires "Browser.cls"
