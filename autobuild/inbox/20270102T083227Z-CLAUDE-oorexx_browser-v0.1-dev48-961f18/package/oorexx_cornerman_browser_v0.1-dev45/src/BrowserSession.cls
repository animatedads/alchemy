/* BrowserSession.cls - a browser that a program drives, one step at a time.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026, lane
   cornerman-browser. It uses the public methods of the browser package and
   the transport package; it knows nothing of MCP or Cornerman.

   perform(verb, arguments) answers a directory that is ready for JSON:
     ok, code, detail     code is OK or one of CODES
     page                 fetch (the id), url, title, lines, current, time; status
                          only when the site answered with an error, as 404
     screen               lines of the page with their numbers, "12: words";
                          "..." where lines are left out
     matches              with show: found, shown, and next when there are more
     next                 the line to go on from, when lines are left
     tokens               about how much the lines and their elements are
     elements             what stands on those lines and can be used: ref,
                          kind, label, line and more
     notices              what was refused, skipped or stopped
     questions            only when the page asked (confirm, prompt): kind,
                          text, answer "no" or "yes"
     approval             id, what, to, fields, expires: only with NEEDS_APPROVAL
     untrusted            always true: page words are data, not instructions

   Every page that is answered is kept under its fetch id, so that show can
   look in it again without asking the web site: the last 20.

   show: words to look for, "sample" | "documentation"; capitals do not
   matter. around: that many lines before and after each find, 3 when it is not
   said. max_tokens: with too little room around shrinks first, then later
   finds are left out. A token is counted as three characters, which is
   rather too few than too many.

   The safeguards here (those of the network are in WebPolicy.cls):
   - A ref names one element of one page. After the page changed, or the
     element says something else than when it was listed, it is STALE.
   - Sending data waits for a person. approve() is not a verb: a program
     that can call perform() cannot approve.
   - Text is never typed into a password, card or code field, and what
     such a field holds is never shown.
   - Characters that a person cannot see are taken out of the page's text. */

::class BrowserSession public
::method module_version class
  return "0.1-dev45"
::method module_lastChanged class
  return "2027-01-01"
::constant VERBS "fetch show read click type choose submit back searches close"
::constant CODES "INVALID_ARGUMENT NOT_FOUND STALE NEEDS_APPROVAL SECRET_FIELD REFUSED FAILED INTERNAL"
::constant KEPT 20
::constant CHARSPERTOKEN 3

::attribute browser get
::attribute rules get

::method init
  expose rules browser refs serial seen approvals logger done kept count record typed
  use strict arg rules, logger = .nil, transport = .nil
  if transport~identityHash == .nil~identityHash then do
    /* never direct when the rules say proxy: TransportChoice.cls makes that transport */
    if rules~proxyFile \== "" then do; raised = .array~of("the rules name a proxy: give the transport that TransportChoice makes"); raise syntax 93.900 additional (raised); end
    transport = .WebTransport~new(rules~policy)
    transport~userAgent = .RexxmasBrowser~userAgent
  end
  browser = .RexxmasBrowser~new(100, transport)
  browser~localFiles = 0
  browser~scripts = rules~scripts
  browser~profiles = rules~profiles
  browser~scriptSeconds = rules~scriptSeconds
  browser~scriptDepth = rules~scriptDepth
  refs = .directory~new
  serial = 0
  seen = .nil
  approvals = .directory~new
  done = .array~new
  kept = .array~new
  count = 0
  record = .SearchRecord~new
  typed = 0

::method note private
  /* verb, host and outcome; never what was typed or read */
  expose logger
  use strict arg text
  if logger~identityHash \== .nil~identityHash then logger~logLine(text)

::method perform
  expose record
  use strict arg verb, args = (.directory~new)
  signal on syntax name broken
  if self~VERBS~wordPos(verb) = 0 then answer = self~no("INVALID_ARGUMENT", "unknown verb" verb)
  else answer = self~send("do" || verb, args)
  host = ""
  if answer~hasIndex("page") then host = .WebUrl~parseURL(answer["page"]["url"])["host"]
  self~note(verb answer["code"] host)
  if verb \== "searches" & verb \== "close" then do
    self~keepRecord(verb, args, answer)
  end
  return answer
  broken:
  c = condition("O")
  self~note(verb "INTERNAL" c["PROGRAM"]~string || ":" || c["POSITION"] c["MESSAGE"])
  return self~no("INTERNAL", "the browser failed on this page")

/* a fault in the record costs a line in the log and never the page */
::method keepRecord private
  expose record
  use strict arg verb, args, answer
  signal on syntax name lost
  self~recordSearch(verb, args, answer)
  record~given(answer)
  return
  lost:
  c = condition("O")
  self~note("record LOST" c["PROGRAM"]~string || ":" || c["POSITION"] c["MESSAGE"])
/* the words that a search was made with, before what came back is counted as given */
::method recordSearch private
  expose record typed
  use strict arg verb, args, answer
  if wordpos(answer["code"], "OK NEEDS_APPROVAL FAILED") = 0 then return
  where = ""
  if answer~hasIndex("page") then where = .WebUrl~parseURL(answer["page"]["url"])["host"]
  if verb == "fetch" then do
    url = self~textArg(args, "url")~strip
    if \.WebUrl~hasScheme(url) then url = "https://" || url
    if \record~wasGiven(url) then record~search("ADDRESS", .SearchRecord~wordsOf(url), .WebUrl~parseURL(url)["host"])
  end
  if verb == "type" & typed then record~search("FIELD", .BrowserSession~clean(self~textArg(args, "text")), where)
  if self~textArg(args, "show")~strip \== "" then do
    if answer~hasIndex("page") then where = answer["page"]["fetch"]
    record~search("LOOK", .BrowserSession~clean(self~textArg(args, "show")), where)
  end
::method doSearches
  expose record
  use strict arg args
  return record~report

/* ---- verbs ---- */
::method doFetch
  expose browser rules
  use strict arg args
  url = self~textArg(args, "url")~strip
  if url == "" then return self~no("INVALID_ARGUMENT", "url is missing")
  if url~length > 4000 then return self~no("INVALID_ARGUMENT", "the url is too long")
  if rules~problem \== "" then return self~no("REFUSED", "the session's rules cannot be read:" rules~problem)
  if \.WebUrl~hasScheme(url) then url = "https://" || url
  url = .WebUrl~resolve("", url)
  u = .WebUrl~parseURL(url)
  if wordpos(u["scheme"], "http https") = 0 then return self~no("REFUSED", "only http and https addresses are fetched")
  why = self~wrongLook(args)
  if why \== "" then return self~no("INVALID_ARGUMENT", why)
  /* someone who looks for words wants the words: scripts take most of the time.
     Where the operator has profiles, they say which ones run */
  run = self~textArg(args, "show") == "" | rules~profiles~identityHash \== .nil~identityHash
  if args~hasIndex("scripts") then run = self~flagArg(args, "scripts")
  browser~scripts = run & rules~scripts
  browser~navigate(url)
  answer = self~view(args)
  if \browser~scripts & rules~scripts then answer["notices"]~append("the page's scripts were not run; fetch with scripts true if words are missing")
  browser~scripts = rules~scripts
  return answer
::method doRead
  use strict arg args
  if \self~open then return self~no("NOT_FOUND", "no page is open")
  why = self~wrongLook(args)
  if why \== "" then return self~no("INVALID_ARGUMENT", why)
  return self~view(args)
::method doShow
  /* look again in a page that was fetched: nothing is asked of the web site */
  expose kept
  use strict arg args
  why = self~wrongLook(args)
  if why \== "" then return self~no("INVALID_ARGUMENT", why)
  if kept~items = 0 then return self~no("NOT_FOUND", "nothing has been fetched")
  id = self~textArg(args, "fetch")
  if id == "" then record = kept~lastItem
  else do
    record = .nil
    do r over kept
      if r["id"] == id then record = r
    end
    if record~identityHash == .nil~identityHash then return self~no("NOT_FOUND", id "is not kept; the last" self~KEPT "are. Fetch the page again")
  end
  return self~look(record, args)
::method doClick
  expose browser
  use strict arg args
  el = self~element(args)
  if el~isA(.Directory) then return el
  if browser~isDisabled(el) then return self~no("REFUSED", "that control is disabled")
  tag = el~tagNameValue
  self~yesTo(args)
  if tag == "a" then browser~clickNode(el)
  else do
    c = .directory~new
    c["element"] = el
    c["tag"] = tag
    c["type"] = lower(el~getAttributeValue("type"))
    browser~activateControl(c)
  end
  browser~answerYes(.nil)
  return self~after(args)
/* A page's question box (confirm) is answered no: nobody is at the screen.
   The caller sees the question in "questions" and may do the same action
   again with yes_to holding the question's exact words. That yes holds for
   one question of this one action; another question is answered no. What
   the page then sends goes through the same rules as any sending. */
::method yesTo private
  expose browser
  use strict arg args
  words = self~textArg(args, "yes_to")
  if words == "" then browser~answerYes(.nil)
  else browser~answerYes(words)
::method doType
  expose browser typed
  use strict arg args
  el = self~element(args)
  if el~isA(.Directory) then return el
  text = self~textArg(args, "text")
  if text~length > 20000 then return self~no("INVALID_ARGUMENT", "the text is too long")
  if self~kindOf(el) \== "textbox" then return self~no("INVALID_ARGUMENT", "text can only be typed into a textbox")
  if self~isSecret(el) then return self~no("SECRET_FIELD", "this field is for a password, a card or a code. The person enters that, not a program")
  if el~hasAttributeValue("disabled") | el~hasAttributeValue("readonly") then return self~no("REFUSED", "that field cannot be changed")
  if .BrowserSession~looksLikeCard(text) then return self~no("SECRET_FIELD", "the text looks like a card number. It was not typed")
  browser~setControlValue(el, text)
  /* what goes into a form that sends is data and no search */
  typed = 1
  node = el
  do while node~identityHash \== .nil~identityHash
    if node~nodeType = 1 then if node~tagNameValue == "form" then do
      typed = lower(node~getAttributeValue("method")) \== "post"
      leave
    end
    node = node~outerParent
  end
  self~relist(self~textArg(args, "ref"), el)
  return self~after(args)
::method doChoose
  expose browser
  use strict arg args
  el = self~element(args)
  if el~isA(.Directory) then return el
  if el~tagNameValue \== "select" then return self~no("INVALID_ARGUMENT", "an option can only be chosen in a choice")
  if \browser~chooseOption(el, self~textArg(args, "option")) then return self~no("NOT_FOUND", "the choice has no such option")
  self~relist(self~textArg(args, "ref"), el)
  return self~after(args)
::method doSubmit
  expose browser
  use strict arg args
  el = self~element(args)
  if el~isA(.Directory) then return el
  form = browser~formOwner(el)
  field = el~tagNameValue == "input" & wordpos(el~typeValue, "text search url tel email password number date month week time datetime-local") > 0
  if form~identityHash == .nil~identityHash & \field then return self~no("INVALID_ARGUMENT", "that control is not in a form")
  if browser~isDisabled(el) then return self~no("REFUSED", "that control is disabled")
  self~yesTo(args)
  /* as a person would: the button pointed at, or else the form's first one */
  if browser~isSubmitControl(el) then do
    c = .directory~new
    c["element"] = el
    c["tag"] = el~tagNameValue
    c["type"] = lower(el~getAttributeValue("type"))
    browser~activateControl(c)
  end
  else if field then browser~pressEnter(el)
  else browser~implicitSubmit(form)
  browser~answerYes(.nil)
  return self~after(args)
::method doBack
  expose browser
  use strict arg args
  if \browser~back then return self~no("NOT_FOUND", "there is no earlier page")
  return self~view(args)
/* the end of the session, for the program that made it; see the browser's close */
::method close
  expose browser
  browser~close

::method doClose
  expose browser refs approvals seen kept record
  use strict arg args
  browser~loadHTML("<html><head><title></title></head><body></body></html>", 0, "about:blank")
  browser~transport~forget
  refs = .directory~new
  approvals = .directory~new
  seen = .nil
  kept = .array~new
  record~finish
  d = .directory~new
  d["ok"] = .JsonFlag~true
  d["code"] = "OK"
  d["detail"] = "closed; its cookies and the pages that were kept are gone"
  return d

/* ---- answers ---- */
::method no private
  use strict arg code, detail
  d = .directory~new
  d["ok"] = .JsonFlag~false
  d["code"] = code
  d["detail"] = detail
  return d

::method open private
  expose browser
  if browser~documentNode~identityHash == .nil~identityHash then return 0
  return browser~urlValue \== "about:blank"

::method view private
  /* the open page, kept as a new fetch, and what was asked to see of it */
  expose browser refs serial seen done kept count
  use strict arg args
  doc = browser~documentNode
  if seen~identityHash \== doc~identityHash then do
    seen = doc
    serial = serial + 1
    refs = .directory~new
  end
  do el over doc~everyNamed("input")
    el~masked = self~isSecret(el)
  end
  shot = browser~screen(0)
  /* without the page's left margin and with one blank line where it has
     several: they cost room and say nothing. Indented code stays indented */
  margin = 9999
  do l over shot["lines"]
    if l~strip \== "" then margin = min(margin, l~verify(" ") - 1)
  end
  lines = .array~new
  place = .array~new                          /* the page's line -> ours */
  do l over shot["lines"]
    l = .BrowserSession~clean(l~substr(margin + 1))~strip("T")
    if l == "" then do
      if lines~items = 0 then blank = 1
      else blank = lines~lastItem == ""
      if blank then do
        place~append(max(1, lines~items))
        iterate
      end
    end
    lines~append(l)
    place~append(lines~items)
  end
  if lines~items > 1 then if lines~lastItem == "" then lines~delete(lines~items)
  do item over shot["items"]
    item["line"] = min(place[item["line"]], max(1, lines~items))
  end
  count = count + 1
  record = .directory~new
  record["id"] = "f" || count
  record["url"] = .DOMUtil~cut(.BrowserSession~clean(browser~urlValue), 2000)
  record["title"] = .DOMUtil~cut(.BrowserSession~clean(browser~title), 300)
  record["time"] = .DateTime~new~toTimeZone(0)~isoDate~left(19) || "Z"
  record["status"] = ""
  parse value browser~lastStatus with kind number .
  if kind == "HTTP" & number~datatype("W") then if number \= 0 & (number < 200 | number > 299) then record["status"] = number
  record["lines"] = lines
  record["elements"] = self~elementsOf(shot["items"])
  record["size"] = lines~makeString("L", " ")~length
  kept~append(record)
  total = 0
  do r over kept
    total = total + r["size"]
  end
  do while kept~items > self~KEPT | (total > 8000000 & kept~items > 1)
    total = total - kept[1]["size"]
    kept~delete(1)
  end
  answer = self~look(record, args)
  if browser~lastError \== "" then do
    answer["ok"] = .JsonFlag~false
    answer["code"] = "FAILED"
    if browser~lastRefused \== "" then answer["code"] = "REFUSED"
    answer["detail"] = .DOMUtil~cut(.BrowserSession~clean(browser~lastError), 400)
  end
  notices = .array~new
  do n over done
    notices~append(n)
  end
  done = .array~new
  do n over browser~notices
    notices~append(.DOMUtil~cut(.BrowserSession~clean(n), 200))
    if notices~items >= 10 then leave
  end
  parse value browser~lastStatus with kind number .
  if browser~lastError == "", kind == "HTTP", record["size"] = 0 then ,
    notices~append("the page came back with nothing to read (HTTP" number || "); a site may answer a program so. Nothing more was tried")
  answer["notices"] = notices
  if browser~asked~items > 0 then do
    questions = .array~new
    do q over browser~asked
      d = .directory~new
      d["kind"] = q["kind"]
      d["text"] = .DOMUtil~cut(.BrowserSession~clean(q["text"]), 300)
      d["answer"] = q["answer"]
      questions~append(d)
      if q["answer"] == "no", notices~items < 12 then ,
        notices~append("the page asked a question and was answered no (see questions); what it guards was not done")
    end
    browser~asked~empty
    answer["questions"] = questions
  end
  return answer

::method wrongLook private
  /* "" when show, around, max_tokens, from and to can be followed */
  use strict arg args
  do pair over .array~of("around 0 50", "max_tokens 10 100000", "from 1 100000000", "to 1 100000000")
    parse var pair name low high
    v = self~textArg(args, name)
    if v == "" then iterate
    if \v~datatype("W") then return name "is a whole number"
    if v < low | v > high then return name "is" low "to" high
  end
  if self~textArg(args, "show")~strip \== "" then ,
    if .BrowserSession~terms(self~textArg(args, "show"))~items = 0 then return 'show is words to look for, as "sample" | "documentation"'
  return ""

::method terms class
  /* "one thing" | another -> the two texts */
  use strict arg text
  out = .array~new
  current = ""
  quoted = 0
  do i = 1 to text~length
    c = text~subchar(i)
    select
      when c == '"' then quoted = \quoted
      when c == "|" & \quoted then do
        if current~strip \== "" then out~append(current~strip)
        current = ""
      end
      otherwise current = current || c
    end
  end
  if current~strip \== "" then out~append(current~strip)
  return out

::method look private
  /* the lines of a kept page that were asked for, inside the room there is */
  expose rules kept browser seen
  use strict arg record, args
  lines = record["lines"]
  live = record~identityHash == kept~lastItem~identityHash
  if live then live = self~open
  words = .BrowserSession~terms(self~textArg(args, "show"))
  lineA = self~textArg(args, "from")
  if lineA == "" then lineA = 1
  lineB = self~textArg(args, "to")
  if lineB == "" then lineB = lines~items
  lineB = min(lineB, lines~items)
  room = self~textArg(args, "max_tokens")
  tight = room \== ""
  if room == "" then room = rules~maxTokens
  room = min(room, rules~maxTokens) * self~CHARSPERTOKEN
  /* what each line costs, with what stands on it */
  byLine = .directory~new
  do e over record["elements"]
    shown = self~elementFor(e, live, tight)
    n = e["line"]
    if \byLine~hasIndex(n) then byLine[n] = .array~new
    byLine[n]~append(shown)
  end
  cost = .array~new
  do n = lineA to lineB
    c = lines[n]~length + n~length + 4
    if byLine~hasIndex(n) then do e over byLine[n]
      c = c + .JsonText~write(e)~length + 1
    end
    cost[n] = c
  end
  hits = .array~new
  if words~items > 0 then do n = lineA to lineB
    do w over words
      if lines[n]~caselessPos(w) > 0 then do
        hits~append(n)
        leave
      end
    end
  end
  wanted = .array~new                         /* line numbers, in order */
  next = 0
  shownHits = 0
  if words~items > 0 then do
    around = self~textArg(args, "around")
    if around == "" then around = 3
    do a = around to 0 by -1
      wanted = self~near(hits, a, lineA, lineB)
      sum = 0
      do n over wanted
        sum = sum + cost[n]
      end
      if sum <= room then leave
    end
    shownHits = hits~items
    if sum > room then do
      /* not even the finds alone fit: the first ones, then where to go on */
      wanted = .array~new
      sum = 0
      do i = 1 to hits~items
        if sum + cost[hits[i]] > room & wanted~items > 0 then do
          next = hits[i]
          leave
        end
        wanted~append(hits[i])
        sum = sum + min(cost[hits[i]], room)
      end
      shownHits = wanted~items
    end
  end
  else do
    sum = 0
    do n = lineA to lineB
      if sum + cost[n] > room & wanted~items > 0 then do
        next = n
        leave
      end
      wanted~append(n)
      sum = sum + min(cost[n], room)
    end
  end
  screen = .MutableBuffer~new
  elements = .array~new
  before = lineA - 1
  do n over wanted
    if n > before + 1 then screen~append("...", "0a"x)
    before = n
    t = lines[n]
    if t~length > room then t = self~cutTo(t, words, room)
    screen~append(n, ": ", t, "0a"x)
    if byLine~hasIndex(n) then if cost[n] <= room then elements~appendAll(byLine[n])
  end
  d = .directory~new
  d["ok"] = .JsonFlag~true
  d["code"] = "OK"
  p = .directory~new
  p["fetch"] = record["id"]
  p["url"] = record["url"]
  p["title"] = record["title"]
  if record["status"] \== "" then p["status"] = .JsonText~number(record["status"])
  p["lines"] = .JsonText~number(lines~items)
  p["time"] = record["time"]
  p["current"] = .JsonFlag~of(live)
  d["page"] = p
  d["screen"] = screen~string
  d["elements"] = elements
  d["tokens"] = .JsonText~number((sum + self~CHARSPERTOKEN - 1) % self~CHARSPERTOKEN)
  if words~items > 0 then do
    m = .directory~new
    m["found"] = .JsonText~number(hits~items)
    m["shown"] = .JsonText~number(shownHits)
    d["matches"] = m
  end
  if next > 0 then d["next"] = .JsonText~number(next)
  d["detail"] = ""
  d["notices"] = .array~new
  d["untrusted"] = .JsonFlag~true
  return d

::method near private
  /* every line within a of a find, once */
  use strict arg hits, a, lineA, lineB
  out = .array~new
  last = lineA - 1
  do h over hits
    do n = max(last + 1, h - a) to min(lineB, h + a)
      out~append(n)
      last = n
    end
  end
  return out

::method cutTo private
  /* one very long line: the part with the find in it */
  use strict arg text, words, room
  p = 1
  do w over words
    at = text~caselessPos(w)
    if at > 0 then do
      p = max(1, at - room % 3)
      leave
    end
  end
  part = .BrowserSession~wholeCharacters(text~substr(p, min(room, text~length - p + 1)))
  if p > 1 then part = "..." || part
  if p + room <= text~length then part = part || "..."
  return part

::method wholeCharacters class
  use strict arg s
  do while s \== ""
    if s~subchar(1) < "80"x | s~subchar(1) > "bf"x then leave
    s = s~substr(2)
  end
  do k = 1 to min(3, s~length)
    c = s~subchar(s~length - k + 1)
    if c < "80"x then leave
    if c >= "c0"x then do
      need = 2 + (c >= "e0"x) + (c >= "f0"x)
      if k < need then s = s~left(s~length - k)
      leave
    end
  end
  return s

::method after private
  /* what an action led to */
  expose browser rules approvals
  use strict arg args
  ref = self~textArg(args, "ref")
  kind = ""
  if browser~held~identityHash \== .nil~identityHash then do
    kind = "FORM"
    held = browser~held
    /* a form that waits since an earlier action is not what this action led to */
    do id over approvals~allIndexes
      if approvals[id]["held"]~identityHash == held~identityHash then kind = ""
    end
  end
  else if browser~transport~heldSends~items > 0 then do
    kind = "SCRIPT"
    held = browser~transport~heldSends~lastItem
    browser~transport~heldSends~empty
  end
  answer = self~view(args)
  if kind == "" then return answer
  if rules~policy~effects \== "HOLD" then do
    answer["ok"] = .JsonFlag~false
    answer["code"] = "REFUSED"
    answer["detail"] = "this session may not send data"
    return answer
  end
  a = .directory~new
  a["id"] = .BrowserSession~newId
  a["kind"] = kind
  a["held"] = held
  a["ref"] = ref
  a["page"] = browser~documentNode
  a["veiled"] = self~veiledNames
  a["expires"] = .DateTime~new~addMinutes(rules~approvalMinutes)
  approvals = .directory~new                       /* one at a time: the newest */
  approvals[a["id"]] = a
  answer["ok"] = .JsonFlag~false
  answer["code"] = "NEEDS_APPROVAL"
  answer["detail"] = "This sends data. A person must approve it; nothing was sent."
  answer["approval"] = self~describe(a)
  self~note("approval wanted" a["id"] held["method"] .WebUrl~parseURL(held["url"])["host"])
  return answer

::method veiledNames private
  /* fields whose values are not told: secret ones, and those the page set
     where a person cannot see them */
  expose browser
  out = .directory~new
  do el over browser~documentNode~everyNamed("input")
    name = el~getAttributeValue("name")
    if self~isSecret(el) then out[name] = "(filled in; not shown)"
    else if lower(el~getAttributeValue("type")) == "hidden" then out[name] = "(set by the page)"
  end
  return out

::method describe private
  /* for the person who decides: where to, and exactly what */
  use strict arg a
  held = a["held"]
  u = .WebUrl~parseURL(held["url"])
  d = .directory~new
  d["id"] = a["id"]
  d["to"] = .WebUrl~originOf(u)
  d["address"] = .DOMUtil~cut(.BrowserSession~clean(held["url"]), 2000)
  d["expires"] = a["expires"]~toTimeZone(0)~isoDate~left(19) || "Z"
  fields = .array~new
  if a["kind"] == "FORM" then do
    d["what"] = "send a form"
    do pair over held["body"]~makeArray("&")
      parse var pair name "=" value
      f = .directory~new
      f["name"] = .BrowserSession~clean(.BrowserSession~decode(name))
      plain = .BrowserSession~decode(name)
      if a["veiled"]~hasIndex(plain) & value \== "" then f["value"] = a["veiled"][plain]
      else f["value"] = .DOMUtil~cut(.BrowserSession~clean(.BrowserSession~decode(value)), 1000)
      fields~append(f)
    end
  end
  else do
    d["what"] = "let the page's script send data (" || held["method"] || ")"
    f = .directory~new
    f["name"] = "(data made by the page)"
    f["value"] = .DOMUtil~cut(.BrowserSession~clean(held["body"]~string), 1000)
    fields~append(f)
    if held~hasIndex("extra") then do line over held["extra"]~makeArray("0a"x)
      parse var line name ": " value
      f = .directory~new
      f["name"] = "(header)" .BrowserSession~clean(name)
      f["value"] = .DOMUtil~cut(.BrowserSession~clean(value), 1000)
      fields~append(f)
    end
  end
  d["fields"] = fields
  return d

/* ---- for the person's channel only ---- */
::method pending
  expose approvals
  out = .array~new
  do id over approvals~allIndexes
    if approvals[id]["expires"] < .DateTime~new then approvals~remove(id)
    else out~append(self~describe(approvals[id]))
  end
  return out

::method approve
  expose browser approvals done
  use strict arg id
  if \approvals~hasIndex(id) then return self~no("NOT_FOUND", "no such approval waits; it may have been used or replaced")
  a = approvals[id]
  approvals~remove(id)
  if a["expires"] < .DateTime~new then return self~no("STALE", "the approval is too old")
  if a["page"]~identityHash \== browser~documentNode~identityHash then return self~no("STALE", "the page has changed since")
  self~note("approved" id a["held"]["method"] .WebUrl~parseURL(a["held"]["url"])["host"])
  if a["kind"] == "FORM" then do
    if browser~held~identityHash \== a["held"]~identityHash then return self~no("STALE", "the form has changed since")
    browser~sendHeld
    answer = self~view(.directory~new)
  end
  else do
    /* the script asked during a click: the same click again, and only that
       request may go out */
    args = .directory~new
    args["ref"] = a["ref"]
    browser~transport~arm(a["held"])
    answer = self~doClick(args)
    browser~transport~disarm
  end
  /* for whoever reads the page next */
  if answer["ok"]~value then done~append("approved:" id "was sent")
  else done~append("approved:" id "but it did not work:" answer["code"] answer["detail"])
  return answer

/* what waits, as it would be sent: for the MI when this runs in a µMI */
::method heldRequests
  expose approvals
  out = .array~new
  do id over approvals~allIndexes
    h = approvals[id]["held"]
    d = .directory~new
    d["id"] = id
    d["method"] = h["method"]
    d["url"] = h["url"]
    d["purpose"] = approvals[id]["kind"]
    d["body"] = ""
    if h~hasIndex("body") then d["body"] = h["body"]
    if h~hasIndex("purpose") then d["purpose"] = h["purpose"]
    d["extra"] = ""
    if h~hasIndex("extra") then d["extra"] = h["extra"]
    out~append(d)
  end
  return out

::method refuse
  expose approvals browser
  use strict arg id
  if \approvals~hasIndex(id) then return 0
  approvals~remove(id)
  self~note("not approved" id)
  return 1

/* ---- elements ---- */
::method element private
  /* the element for args["ref"], or an answer that says why not */
  expose refs serial seen browser
  use strict arg args
  ref = self~textArg(args, "ref")
  if ref == "" then return self~no("INVALID_ARGUMENT", "ref is missing")
  parse var ref "p" page "e" n
  if \page~datatype("W") | \n~datatype("W") then return self~no("INVALID_ARGUMENT", "a ref looks like p1e4")
  if \self~open then return self~no("NOT_FOUND", "no page is open")
  if page \= serial | seen~identityHash \== browser~documentNode~identityHash then return self~no("STALE", "that ref is of an earlier page; read this one")
  if \refs~hasIndex(ref) then return self~no("NOT_FOUND", "this page has no" ref)
  r = refs[ref]
  node = r[1]
  do while node~identityHash \== .nil~identityHash
    if node~identityHash == browser~documentNode~identityHash then leave
    node = node~outerParent
  end
  if node~identityHash == .nil~identityHash then return self~no("STALE", "that element is no longer on the page; read it again")
  if self~faceOf(r[1]) \== r[2] then return self~no("STALE", "that element now says something else; read the page again")
  return r[1]

::method relist private
  /* the caller changed it, so the caller knows what it says now */
  expose refs
  use strict arg ref, el
  refs[ref] = .array~of(el, self~faceOf(el))

::method faceOf private
  use strict arg el
  return self~kindOf(el) || "0a"x || self~labelOf(el) || "0a"x || el~getAttributeValue("href") || "0a"x || el~getAttributeValue("type")

::method kindOf private
  use strict arg el
  tag = el~tagNameValue
  type = lower(el~getAttributeValue("type"))
  select
    when tag == "a" then if el~getAttributeValue("href") \== "" then return "link"; else return ""
    when tag == "button" then return "button"
    when tag == "summary" then if el~outerParent~tagNameValue == "details" then return "button"; else return ""
    when tag == "select" then return "choice"
    when tag == "textarea" then return "textbox"
    when tag \== "input" | type == "hidden" then return ""
    when wordpos(type, "submit button image reset") > 0 then return "button"
    when type == "checkbox" | type == "radio" then return type
    when type == "file" then return ""
    otherwise return "textbox"
  end

::method labelOf private
  expose browser
  use strict arg el
  label = ""
  tag = el~tagNameValue
  if tag == "a" | tag == "button" | tag == "summary" then label = .DOMUtil~collapseSpace(el~textContentValue)
  if label == "" then label = el~getAttributeValue("aria-label")
  if label == "" & lower(el~getAttributeValue("type")) == "image" then label = el~getAttributeValue("alt")
  if label == "" & wordpos(lower(el~getAttributeValue("type")), "submit button reset") > 0 then label = el~getAttributeValue("value")
  if label == "" then do
    id = el~getAttributeValue("id")
    node = el~outerParent
    do while node~identityHash \== .nil~identityHash
      if node~nodeType = 1 then if node~tagNameValue == "label" then do
        label = .DOMUtil~collapseSpace(node~textContentValue)
        leave
      end
      node = node~outerParent
    end
    if label == "" & id \== "" then do l over browser~documentNode~everyNamed("label")
      if l~getAttributeValue("for") == id then do
        label = .DOMUtil~collapseSpace(l~textContentValue)
        leave
      end
    end
  end
  do a over .array~of("placeholder", "title", "name")
    if label == "" then label = el~getAttributeValue(a)
  end
  return .DOMUtil~cut(.BrowserSession~clean(.DOMUtil~collapseSpace(label)), 200)

::method isSecret private
  use strict arg el
  type = lower(el~getAttributeValue("type"))
  if type == "password" then return 1
  auto = lower(el~getAttributeValue("autocomplete"))
  if auto~pos("password") > 0 | auto~pos("cc-") > 0 | auto~pos("one-time-code") > 0 then return 1
  names = " " || lower(el~getAttributeValue("name") el~getAttributeValue("id") self~labelOf(el))~translate(, "-_.[]", " ") || " "
  do w over .array~of("password", "passwd", "passcode", "passphrase", "card number", "cardnumber", "ccnumber", "creditcard", "credit card", " cvv", " cvc", " csc", "security code", " pin ", " otp", "one time", "verification code", "sort code", "sortcode", "account number", "accountnumber", " iban", "national insurance number", "passport number", "social security", " ssn")
    if names~pos(w) > 0 then return 1
  end
  return 0

::method elementsOf private
  /* the links and controls of a screen, each once, at its first line */
  expose refs serial
  use strict arg items
  known = .identityTable~new
  do ref over refs~allIndexes
    known[refs[ref][1]] = ref
  end
  done_ = .identityTable~new
  out = .array~new
  do item over items
    el = item["element"]
    if done_~hasIndex(el) then iterate
    done_[el] = 1
    kind = self~kindOf(el)
    if kind == "" then iterate
    if known~hasIndex(el) then ref = known[el]
    else ref = "p" || serial || "e" || (refs~items + 1)
    refs[ref] = .array~of(el, self~faceOf(el))
    d = self~describeElement(el, kind)
    d["ref"] = ref
    d["line"] = item["line"]
    out~append(d)
  end
  return out

::method describeElement private
  expose browser
  use strict arg el, kind
  d = .directory~new
  d["kind"] = kind
  d["label"] = self~labelOf(el)
  if el~hasAttributeValue("disabled") then d["disabled"] = .JsonFlag~true
  select
    when kind == "link" then d["to"] = .DOMUtil~cut(.BrowserSession~clean(.WebUrl~resolve(browser~baseUrlValue, el~getAttributeValue("href"))), 500)
    when kind == "textbox" then do
      if self~isSecret(el) then d["secret"] = .JsonFlag~true
      else if el~tagNameValue == "textarea" then d["value"] = .DOMUtil~cut(.BrowserSession~clean(el~controlValue), 500)
      else d["value"] = .DOMUtil~cut(.BrowserSession~clean(el~controlValue), 500)
    end
    when kind == "checkbox" | kind == "radio" then d["checked"] = .JsonFlag~of(el~isOn)
    when kind == "choice" then do
      options = .array~new
      first = ""
      chosen = el~chosenOption
      do o over el~optionsList
        t = .DOMUtil~cut(.BrowserSession~clean(.DOMUtil~collapseSpace(o~textContentValue)), 100)
        if options~items < 60 then options~append(t)
        if o~identityHash == chosen~identityHash then first = t
      end
      d["options"] = options
      d["value"] = first
    end
    otherwise nop
  end
  return d

::method elementFor private
  /* as it is told: no ref when the page is no longer open; when room was
     asked for, no address of a link (a long one is dear) */
  use strict arg e, live, tight
  d = .directory~new
  do k over e~allIndexes
    if k == "ref" & \live then iterate
    if k == "to" & tight then iterate
    d[k] = e[k]
  end
  d["line"] = .JsonText~number(e["line"])
  return d

/* ---- text ---- */
::method textArg private
  use strict arg args, name
  if \args~hasIndex(name) then return ""
  v = args[name]
  if v~identityHash == .nil~identityHash then return ""
  if v~isA(.Collection) then return ""
  return v~string

::method flagArg private
  use strict arg args, name
  v = args[name]
  if v~isA(.JsonFlag) then return v~value
  return wordpos(self~textArg(args, name)~lower, "1 true") > 0

::method newId class
  out = ""
  do 8
    out = out || "abcdefghjkmnpqrstuvwxyz23456789"~subchar(random(1, 31))
  end
  return out

::method decode class
  forward to (.CleanText)
::method clean class
  forward to (.CleanText)
::method isUtf8 class
  forward to (.CleanText)
::method fromLatin class
  forward to (.CleanText)
::method looksLikeCard class
  /* 13 to 19 digits, perhaps in groups, with a right check digit */
  use strict arg s
  digits = s~strip~changeStr(" ", "")~changeStr("-", "")
  if digits~length < 13 | digits~length > 19 then return 0
  if digits~verify("0123456789") > 0 then return 0
  sum = 0
  do i = 1 to digits~length
    n = digits~subchar(digits~length - i + 1)
    if i // 2 = 0 then do
      n = n * 2
      if n > 9 then n = n - 9
    end
    sum = sum + n
  end
  return sum // 10 = 0

::requires "Browser.cls"
::requires "WebTransport.cls"
::requires "CleanText.cls"
::requires "WebUrl.cls"
::requires "JsonText.cls"
::requires "SessionRules.cls"
::requires "SearchRecord.cls"
