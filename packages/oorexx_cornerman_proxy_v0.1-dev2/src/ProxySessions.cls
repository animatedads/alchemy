/* ProxySessions.cls - who uses the proxy, and what belongs to one use of it.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026, lane cornerman-proxy.

   A user signs in to the proxy as NAME, NAME+LABEL, NAME@ROUTE or NAME+LABEL@ROUTE, with the
   token. Each NAME+LABEL is a session: its own shelf in the cache, its own library of what was
   read, its own HTTPS recordings. Nobody else's search finds it. When it ends, on request or
   after the idle time, all of that is gone. It is held in memory only.                       */

::class SessionBook public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method init
  expose rules cache sessions language log
  use strict arg rules, cache, log
  sessions = .directory~new
  language = .nil
/* the dictionary is big and never changes: one for all sessions */
::method language
  expose language
  if language == .nil then language = .TextExtender~new
  return language
/* directory: session, route; or .nil */
::method enter unguarded
  expose rules
  use strict arg head
  parse value head~get("proxy-authorization") with scheme code .
  if scheme~lower \== "basic" | code == "" then return .nil
  signal on syntax name wrong
  parse value code~decodeBase64 with user ":" token
  parse var user user "@" route
  parse var user user "+" label
  if user == "" | token == "" then return .nil
  if label~length > 40 | label~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-_") > 0 then return .nil
  if route \== "" then if \rules~routes~hasIndex(route) then return .nil
  if \rules~knows(user, token) then return .nil
  d = .directory~new
  d["session"] = self~session(user, label)
  d["route"] = route
  return d
  wrong:
  return .nil
::method session
  expose sessions rules log
  use strict arg user, label
  key = user || "+" || label
  if \sessions~hasIndex(key) then do
    sessions[key] = .ProxySession~new(key, user, label, rules, self)
    log~line("SESSION begins" key)
  end
  s = sessions[key]
  s~touch
  return s
::method end
  expose sessions cache log
  use strict arg key, why = "asked"
  if \sessions~hasIndex(key) then return .false
  s = sessions~remove(key)
  s~end
  dummy = cache~purge(key)
  log~line("SESSION ends" key why)
  return .true
::method sweep unguarded
  expose rules
  now = .ProxyCache~now
  do s over self~all
    s~vault~sweep
    if s~idleSince + rules~number("SESSION-IDLE") * 60 < now then dummy = self~end(s~key, "idle")
  end
::method all
  expose sessions
  return sessions~allItems

::class ProxySession public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute key get unguarded
::attribute user get unguarded
::attribute library get unguarded
::attribute vault get unguarded
::attribute idleSince get unguarded
::attribute journal get unguarded
::method init
  expose key user label library vault idleSince journal
  use strict arg key, user, label, rules, book
  library = .PageLibrary~new(rules, book)
  vault = .TlsVault~new(rules)
  journal = .array~new
  self~touch
::method touch unguarded
  expose idleSince
  idleSince = .ProxyCache~now
/* the last 200 things done, for the user's own page */
::method note
  expose journal
  use strict arg text
  if journal~items >= 200 then journal~delete(1)
  journal~append(time() text)
::method recent
  expose journal
  return journal~copy
::method end unguarded
  expose library vault
  library~end
  vault~end

/* ---- the single place to search what this session has read ---- */
::class PageLibrary public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant LONGEST 300000             /* characters of one page that are read into the index */
::method init
  expose rules book pages order size index waiting working ended serial
  use strict arg rules, book
  pages = .directory~new              /* id -> page */
  order = .queue~new
  size = 0
  index = .nil
  waiting = .queue~new
  working = .false
  ended = .false
  serial = 0
/* Reading a page into the index takes time (about 100 KB of text a second here), so it is done
   by an activity of its own, and a search waits for it. */
::method put
  expose waiting working ended
  use strict arg url, type, body, charset, opened
  if ended then return
  waiting~queue(.array~of(url, type, body, charset, opened))
  if working then return
  working = .true
  self~start("work")
::method next
  expose waiting working ended
  if waiting~items = 0 | ended then do
    working = .false
    return .nil
  end
  return waiting~pull
::method work unguarded
  do forever
    job = self~next
    if job == .nil then return
    self~one(job)
  end
::method one private unguarded
  use strict arg job
  signal on syntax name failed
  body = job[3]
  if wordpos(job[4], "iso-8859-1 windows-1252 latin1") > 0 then body = latinToUtf8(body)
  if job[2] == "text/html" | job[2] == "application/xhtml+xml" then w = .PageReader~words(body)
  else do
    w = .directory~new
    w["title"] = ""
    w["text"] = body~changeStr("0d"x, "")
  end
  text = w["text"]~left(min(w["text"]~length, self~LONGEST))
  if w["title"] \== "" then text = w["title"] || "0a0a"x || text
  if text~strip == "" then return
  self~keep(job[1], w["title"], text, job[5])
  failed:
  return
::method engine private
  expose index book
  if index == .nil then index = .TextIndex~new(book~language~language)
  return index
::method keep private
  expose rules pages order size index ended serial
  use strict arg url, title, text, opened
  if ended then return
  do id over order
    p = pages[id]
    if p["url"] == url then if p["text"] == text then do
      p["at"] = .ProxyCache~now
      p["times"] = p["times"] + 1
      return
    end
  end
  dummy = self~engine
  serial = serial + 1
  p = .directory~new
  p["id"] = serial
  p["url"] = url
  p["title"] = title
  p["text"] = text
  p["at"] = .ProxyCache~now
  p["opened"] = opened
  p["times"] = 1
  p["doc"] = index~add(text)
  pages[serial] = p
  order~queue(serial)
  size = size + text~length
  do while size > rules~number("SEARCH-BYTES") & order~items > 1
    old = pages~remove(order~pull)
    size = size - old["text"]~length
    shared = .false
    do q over pages~allItems
      if q["doc"] = old["doc"] then shared = .true
    end
    if \shared then dummy = index~remove(old["text"])
  end
::method busy
  expose waiting working
  return working | waiting~items > 0
::method items
  expose pages
  return pages~items
::method page
  expose pages
  use strict arg id
  if \id~datatype("W") then return .nil
  if \pages~hasIndex(id % 1) then return .nil
  return pages[id % 1]
/* directory: problem, or found (array of page, rank, snippet as array of before, hit, after), of, pending.
   The question is in the text extender's language; plain words without quotes mean all of them. */
::method search unguarded
  use strict arg question, most = 20, wait = 10
  do i = 1 to wait * 20 while self~busy
    call SysSleep 0.05
  end
  return self~answerTo(question, most)
::method answerTo private
  expose book pages index waiting working
  use strict arg question, most
  d = .directory~new
  d["problem"] = ""
  d["found"] = .array~new
  d["of"] = pages~items
  d["matches"] = 0
  d["pending"] = waiting~items + working
  d["argument"] = self~class~asArgument(question)
  signal on syntax name wrong
  argument = book~language~argument(d["argument"])
  if index == .nil then return d
  hits = index~search(argument)
  list = .array~new
  do p over pages~allItems
    if \hits~hasIndex(p["doc"]) then iterate
    r = index~rank(p["text"], argument)
    list~append((1000000 - trunc(r * 1000000))~right(8, "0") (999999999 - p["id"])~right(10, "0") p["id"])
  end
  d["matches"] = list~items
  do l over list~sort
    if d["found"]~items >= most then leave
    p = pages[l~word(3) % 1]
    h = .directory~new
    h["page"] = p
    h["rank"] = format((1000000 - l~word(1)) / 1000000, , 2)
    h["parts"] = self~snippet(p["text"], argument)
    d["found"]~append(h)
  end
  return d
  wrong:
  d["problem"] = condition("O")~message
  return d
/* the page's text with the finds between two marks */
::method marked
  expose book index
  use strict arg page, question, before, after
  signal on syntax name wrong
  return index~highlight(page["text"], book~language~argument(self~class~asArgument(question)), before, after)
  wrong:
  return page["text"]
::method snippet private
  expose index
  use strict arg text, argument
  spans = index~spans(text, argument)
  if spans~items = 0 then return .array~of(text~left(160)~translate(" ", "0a"x), "", "")
  parse value spans[1] with a b
  from = max(1, a - 90)
  before = text~substr(from, a - from)
  /* not from the middle of a character or a word */
  if from > 1 then do
    p = before~pos(" ")
    if p > 0 then before = before~substr(p + 1)
  end
  after = text~substr(b + 1, min(140, max(0, text~length - b)))
  if b + 140 < text~length then do
    p = after~lastPos(" ")
    if p > 0 then after = after~left(p)
  end
  nl = "0a"x
  return .array~of(before~translate(" ", nl), text~substr(a, b - a + 1)~translate(" ", nl), after~translate(" ", nl))
/* what a person types: words, or the text extender's own language when there is a quote in it */
::method asArgument class unguarded
  use strict arg question
  q = question~translate(" ", xrange("00"x, "1f"x))~strip
  if q~pos('"') > 0 | q == "" then return q
  out = ""
  do w over q~subWords
    if out \== "" then out = out '& '
    out = out || '"' || w~changeStr("%", "")~changeStr("_", " ")~strip || '"'
  end
  return out~space
::method end
  expose pages order index waiting ended size
  ended = .true
  pages = .directory~new
  order = .queue~new
  waiting = .queue~new
  index = .nil
  size = 0

/* ---- HTTPS recordings, and the keys that their own browser passes back ---- */
::class TlsVault public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant LABELS "CLIENT_RANDOM CLIENT_HANDSHAKE_TRAFFIC_SECRET SERVER_HANDSHAKE_TRAFFIC_SECRET CLIENT_TRAFFIC_SECRET_0 SERVER_TRAFFIC_SECRET_0"
::method init
  expose rules keys ready
  use strict arg rules
  keys = .directory~new               /* client random -> directory of labels, "at" */
  ready = .directory~new              /* client random -> recording that is finished */
/* lines of the NSS key log form; answers how many connections they are for, or -1 */
::method takeKeys
  expose keys
  use strict arg text
  seen = .set~new
  do line over text~changeStr("0d"x, "")~makeArray("0a"x)
    if line~strip == "" | line~left(1) == "#" then iterate
    if line~words \= 3 then return -1
    parse var line name random secret
    if random~length \= 64 | \random~datatype("X") | \secret~datatype("X") | secret~length > 128 then return -1
    /* exporter and early secrets are not needed, so they are not kept */
    if wordpos(name, self~LABELS) = 0 then iterate
    random = random~lower
    if \keys~hasIndex(random) then do
      if keys~items >= 500 then return -1
      keys[random] = .directory~new
      keys[random]["AT"] = .ProxyCache~now
    end
    keys[random][name] = secret
    seen~put(random)
  end
  return seen~items
::method finished
  expose ready
  use strict arg recording
  recording~at = .ProxyCache~now
  if recording~random \== "" then ready[recording~random] = recording
/* recordings that have their keys, taken out together with them */
::method matched
  expose keys ready
  out = .array~new
  do r over ready~allIndexes
    if \keys~hasIndex(r) then iterate
    out~append(.array~of(ready~remove(r), keys~remove(r)))
  end
  return out
/* no key came in time: what was recorded is thrown away unread. A key without a recording too. */
::method sweep
  expose rules keys ready
  now = .ProxyCache~now
  do r over ready~allIndexes
    if ready[r]~at + rules~number("KEY-WAIT") < now then ready~remove(r)
  end
  do r over keys~allIndexes
    if keys[r]["AT"] + rules~number("TUNNEL-IDLE") + rules~number("KEY-WAIT") < now then keys~remove(r)
  end
::method waiting
  expose ready
  return ready~items
::method end
  expose keys ready
  keys = .directory~new
  ready = .directory~new

::class TlsRecording public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute url get unguarded            /* https://host:port/ */
::attribute at unguarded
::attribute route get unguarded
::method init
  expose url route most up down upOver downOver
  use strict arg url, route, most
  up = .MutableBuffer~new
  down = .MutableBuffer~new
  upOver = .false
  downOver = .false
::method sent unguarded
  expose most up upOver
  use strict arg bytes
  if upOver then return
  if up~length + bytes~length > most then upOver = .true
  else up~append(bytes)
::method came unguarded
  expose most down downOver
  use strict arg bytes
  if downOver then return
  if down~length + bytes~length > most then downOver = .true
  else down~append(bytes)
::method random unguarded
  expose up
  return .TlsTranscript~hello(up~string)
::method open unguarded
  expose up down
  use strict arg keys
  return .TlsTranscript~new(up~string, down~string, keys)

::routine latinToUtf8 public
  use strict arg text
  if text~verify(xrange("80"x, "ff"x), "M") = 0 then return text
  out = .MutableBuffer~new
  at = 1
  do forever
    p = text~verify(xrange("80"x, "ff"x), "M", at)
    if p = 0 then leave
    out~append(text~substr(at, p - at), .HtmlEntities~byNumber(text~substr(p, 1)~c2d))
    at = p + 1
  end
  out~append(text~substr(at))
  return out~string
::requires "TlsOpen.cls"
::requires "ProxyCache.cls"
::requires "PageReader.cls"
::requires "TextExtender.cls"
