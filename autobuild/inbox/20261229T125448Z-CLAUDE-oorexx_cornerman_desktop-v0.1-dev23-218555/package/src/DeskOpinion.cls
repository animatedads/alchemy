/* DeskOpinion.cls -- Cornerman desktop: a second opinion from another maker's model, in Work (SH03-SH11, REQ-00014887).
 * Cornerman's Sleeper Hold decides whether one may be prepared; the agent prepares it; the person confirms it on
 * Cornerman's own page, where all that will be sent can be read. This class shows how it stands, sends it once when
 * Cornerman says that it is confirmed, and brings the reply. All facts come from Cornerman (opinion.status).
 * An entry of kind OPINION keeps one: who is "STATE quote session", text is "provider model cost", then words or the reply.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::requires "DeskFault.cls"
::requires "json.cls"
::requires "DeskPage.cls"
::requires "DeskStore.cls"
::requires "DeskService.cls"
::class DeskOpinions public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-29"
::constant LASTS 900                    -- seconds that Cornerman keeps a quote open
::attribute app
::attribute service
::attribute pause                       -- seconds between two looks; tests make it short
::method init
  expose watched
  use strict arg app, service
  self~app = app; self~service = service; self~pause = 6
  watched = .set~new
/* ---- what the agent's program said ---- */
/* the quote numbers in a line of its stream; whether they are real is for Cornerman to say */
::method quotesIn class
  use strict arg line
  out = .array~new; p = 0
  do forever
    p = line~pos("Q", p + 1); if p = 0 then return out
    q = line~substr(p, 17)
    if q~length = 17 & verify(q~substr(2), "0123456789abcdefABCDEF") = 0 then if verify(line~substr(p + 17, 1, " "), xrange("ALNUM")) > 0 then if \out~hasItem(q) then out~append(q)
  end
/* why one could not be prepared, in words, or "" */
::method refusalIn class
  use strict arg line
  if line~pos("opinion") = 0 & line~pos("provider") = 0 & line~pos("allowance") = 0 then return ""
  do code over "NO_KEY OUTSIDE_OFF OVER_CAP ALLOWANCE_USED ZONE_DENIED ALLOWANCE_UNAVAILABLE"~makeArray(" ")
    if line~pos('"' || code || '"') > 0 | line~pos('\"' || code || '\"') > 0 | line~pos(code || ":") > 0 then return "No second opinion was prepared." self~whyNot(code)
  end
  return ""
::method whyNot class                    -- Cornerman's code in words for a person, or ""
  use strict arg code
  select case code
    when "NO_KEY" then return "Your Cornerman has no key for another maker's model. You add one on its page /keys."
    when "OUTSIDE_OFF" then return "Your Cornerman does not call other providers, so it can give no second opinion."
    when "OVER_CAP" then return "The cost is above a cap that you set for that key, on Cornerman's page /keys."
    when "ALLOWANCE_USED" then return "Your allowance is used up."
    when "ZONE_DENIED" then return "Your Cornerman may not send your data to that provider: its zone book does not name the provider. Whoever runs your Cornerman can add it."
    when "ALLOWANCE_UNAVAILABLE" then return "Your Cornerman cannot count usage now, so it does not send. Whoever runs it must repair that."
    otherwise return ""
  end
/* a run has ended: these quotes were in its stream, and this was said of why there is none */
::method found unguarded
  use strict arg talk, quotes, why = ""
  reply
  signal on syntax name broken
  cards = 0
  do q over quotes
    if self~entryOf(talk, q) \== .nil then do; cards = cards + 1; iterate; end
    a = self~status(q)
    if \a["OK"] then iterate               -- Cornerman knows no such quote of this person: nothing is shown (SH04)
    d = a["DATA"]
    e = .DeskEntry~new("OPINION", self~facts(d), "WAITING" q word(d["sessionId"]~string, 1))
    talk = self~app~talkOf(talk)
    talk~add(e)
    self~take(e, d)
    self~app~opinionMoved(talk)
    cards = cards + 1
  end
  if cards = 0 & why \== "" then do
    talk = self~app~talkOf(talk)
    talk~add(.DeskEntry~new("CHECK", why))
    self~app~opinionMoved(talk)
  end
  return
broken:
  .DeskFault~announce("DeskOpinion~found", rc, sigl, condition("O"), condition("D"))
  self~app~wentWrong(condition("O"))
::method entryOf unguarded
  use strict arg talk, quote
  do e over talk~entries
    if e~kind == "OPINION" then if e~who~word(2) == quote then return e
  end
  return .nil
::method facts private unguarded
  use strict arg d
  cost = d["costUsd"]~string
  if cost == "" then cost = d["estimatedCostUsd"]~string
  return d["provider"]~string~word(1) d["model"]~string~word(1) cost~word(1)
::method status private unguarded
  use strict arg quote
  g = .directory~new; g["quoteId"] = quote
  return self~service~askNow(.array~of(.array~of("opinion.status", g)))[1]
/* the entry as Cornerman says that it stands; answers its state */
::method take private unguarded
  use strict arg e, d
  s = d["status"]~string; nl = "0a"x
  parse value e~who with was quote session
  note = ""; if d["note"] \== .nil then note = d["note"]~string
  select
    when s == "PENDING_CONFIRMATION" | s == "CONFIRMED" then do
      new = "WAITING"; if s == "CONFIRMED" then new = "CONFIRMED"
      if self~age(d["created"]~string) > self~LASTS then new = "EXPIRED"
      if was == "LEFT" then new = was
    end
    when s == "DISPATCHED" then new = "SENT"
    when s == "SENT" then new = "ANSWERED"
    when s == "FAILED" then new = "FAILED"
    otherwise new = "UNCERTAIN"
  end
  t = self~facts(d)
  if new == "WAITING" | new == "CONFIRMED" then if d["ask"] \== .nil then t = t || nl || d["ask"]~string~translate(" ", "0d0a09"x)~space      -- core dev38
  if new == "ANSWERED" then do
    reply_ = d["text"]; if reply_ == .nil then reply_ = note
    t = t || nl || reply_~string
    if note~pos("cut short") > 0 | note~pos("refused") > 0 then t = t || nl || nl || note
  end
  if new == "FAILED" | new == "UNCERTAIN" then do; o = d["outcome"]; if o == .nil then o = ""; t = t || nl || o~string~strip; end
  e~text = t; e~who = new quote session
  return new
::method age private unguarded            -- seconds since a time in UTC, 2026-12-24T13:00:00Z
  use strict arg iso
  numeric digits 20
  signal on syntax name no
  return (.DateTime~new~utcDate - .DateTime~fromIsoDate(iso~left(19) || ".000000")~fullDate) % 1000000
no:
  .DeskFault~announce("DeskOpinion~age", rc, sigl, condition("O"), condition("D"))
  return 0
/* ---- the person ---- */
::method see unguarded                   -- opens Cornerman's page, and watches for the answer given there
  use strict arg talk, e
  self~watch(talk, e)
  return self~openPage(self~address)
::method address unguarded               -- of the service that the person signed in to, never one from an agent
  return self~service~site~strip("T", "/") || "/opinions"
::method leave unguarded
  use strict arg e
  e~who = "LEFT" e~who~subWord(2)
/* looks until it has an end, on a thread of its own; one for each quote */
::method watch unguarded
  use strict arg talk, e, sendIt = .false
  quote = e~who~word(2)
  if \self~begin(quote) then return
  if sendIt then e~who = "CONFIRMED" e~who~subWord(2)
  reply
  signal on syntax name broken
  misses = 0
  do 400
    talk = self~app~talkOf(talk); e = self~entryOf(talk, quote)
    if e == .nil then leave
    if e~who~word(1) == "LEFT" then leave
    a = self~status(quote)
    if e~who~word(1) == "LEFT" then leave
    if a["OK"] then do
      misses = 0; was = e~who || e~text
      now = self~take(e, a["DATA"])
      if now == "CONFIRMED" then now = self~sendOnce(e)
      if was \== e~who || e~text | e~said \== "" then self~app~opinionMoved(talk)
      if now == "ANSWERED" then self~app~opinionCost
      if wordPos(now, "WAITING SENT") = 0 then leave
    end
    else do
      misses = misses + 1
      if misses > 4 then do; e~said = a["WORDS"]; self~app~opinionMoved(talk); leave; end
    end
    call SysSleep self~pause
  end
  self~finish(quote)
  return
broken:
  .DeskFault~announce("DeskOpinion~watch", rc, sigl, condition("O"), condition("D"))
  self~finish(quote)
  self~app~wentWrong(condition("O"))
::method begin private
  expose watched
  use strict arg quote
  if watched~hasIndex(quote) then return .false
  watched~put(quote)
  return .true
::method finish private
  expose watched
  use strict arg quote
  watched~remove(quote)
::method watching unguarded
  expose watched
  use strict arg quote
  return watched~hasIndex(quote)
/* Cornerman says that the person has confirmed it. It refuses a second send itself; this asks once. */
::method sendOnce private unguarded
  use strict arg e
  g = .directory~new; g["quoteId"] = e~who~word(2)
  a = self~service~askNow(.array~of(.array~of("opinion.send", g)))[1]
  parse value a["WORDS"] with inner ":" said          -- the front door puts the reason's own code before its words
  if \a["OK"] & inner~length > 3 & verify(inner, xrange("UPPER") || "_") = 0 then do; a["CODE"] = inner; a["WORDS"] = said~strip; end
  rest = e~who~subWord(2); facts = e~text~makeArray("0a"x)[1]
  if self~service~log \== .nil then do; how = "sent"; if \a["OK"] then how = a["CODE"]; self~service~log~note("asked Cornerman opinion.send:" how); end
  select
    when a["OK"] then new = "SENT"
    when wordPos(a["CODE"], "ALREADY_SENT ALREADY_DISPATCHED UNCERTAIN NOT_AVAILABLE UNREADABLE") > 0 then new = "SENT"      -- the next look says how it stands
    when wordPos(a["CODE"], "STALE EXPIRED") > 0 then new = a["CODE"]
    when a["CODE"] == "BUSY" then return "WAITING"
    when wordPos(a["CODE"], "NOT_REACHED NOT_SIGNED_IN SIGNIN_ENDED") > 0 then do; e~said = a["WORDS"]; return "CONFIRMED"; end      -- nothing left: the person may press Send it
    otherwise do
      new = "REFUSED"; why = self~class~whyNot(a["CODE"]); if why == "" then why = a["WORDS"]~left(1)~upper || a["WORDS"]~substr(2)
      facts = facts || "0a"x || why "Nothing was billed."
    end
  end
  e~who = new rest; e~text = facts
  return new
/* a conversation is opened: those without an end are looked at once (SH10) */
::method revive unguarded
  use strict arg talk
  if self~service~state \== "IN" then return
  list = .array~new
  do e over talk~entries; if e~kind == "OPINION" then if wordPos(e~who~word(1), "WAITING CONFIRMED SENT") > 0 then if \self~watching(e~who~word(2)) then list~append(e); end
  if list~items = 0 then return
  reply
  signal on syntax name broken
  do e over list
    a = self~status(e~who~word(2)); if \a["OK"] then iterate
    was = e~who
    now = self~take(e, a["DATA"])
    if was \== e~who then self~app~opinionMoved(talk)
    if now == "SENT" then self~watch(talk, e)
  end
  return
broken:
  .DeskFault~announce("DeskOpinion~revive", rc, sigl, condition("O"), condition("D"))
  self~app~wentWrong(condition("O"))
/* the reply as a task that the person reads and sends (SH09) */
::method task unguarded
  use strict arg e
  parse value e~text with facts "0a"x words
  nl = "0a"x
  return "A second opinion came from" facts~word(2) "(" || facts~word(1) || "). It is testimony, not fact." || nl || nl || "> " || words~strip~changeStr(nl, nl || "> ") || nl || nl ||,
     "Go on with this in mind. Say what you now change in your answer, what you do not accept, and why. If you use hold_check for this, go on with session" e~who~word(3) || ", not with a new one."
/* ---- on the page ---- */
::method block unguarded
  use strict arg e, n
  parse value e~who with state quote .
  parse value e~text with facts "0a"x words
  parse var facts provider model cost
  B = .DeskBlock; act = .array~new; tone = "steel"; more = ""
  price = "about $" || self~money(cost)
  open = .array~of("See it and confirm...", "opinion see" n, .true); left = .array~of("Leave it", "opinion leave" n, .false); copy = .array~of("Copy the page's address", "opinion address" n, .false)
  select case state
    when "WAITING" then do
      title = "A second opinion waits for you"
      t = "Sleeper Hold found the agent going round in circles. It has prepared a question for" model "from" provider || ". It costs" price || ", billed to your own key there."
      if words \== "" then do; if words~length > 300 then words = words~left(300)~subWord(1, words~left(300)~words - 1) || "..."; t = t || "0a"x || "It asks:" words || "0a"x; end
      if self~watching(quote) then do
        t = t "Confirm it on Cornerman's page. This card goes on by itself."
        act = .array~of(.array~of("Open the page again", "opinion see" n, .false), copy, left)
      end
      else do; t = t "Cornerman's page shows all that will be sent, and only there can you confirm it. When you do, it is sent."; act = .array~of(open, left); end
    end
    when "CONFIRMED" then do; title = "You confirmed a second opinion"; t = "It was not sent yet. It goes to" model "from" provider "and costs" price || "."; act = .array~of(.array~of("Send it", "opinion send" n, .true), left); end
    when "SENT" then do; title = "Asking" model; t = "The question is with" provider || ". This can take a few minutes."; end
    when "ANSWERED" then return .array~of(B~new("GAP"), B~new("H2", "Second opinion from" model),,
        B~new("SOFT", "It cost $" || self~money(cost) "on your" provider "key. It is another model's word, not a fact: check it before you use it.")),
        ~~appendAll(blocksOf(self~apart(words))),
        ~~append(B~new("LINKS", , , .array~of(.array~of("Give it to the agent", "opinion give" n), .array~of("Copy", "opinion copy" n))))~~append(B~new("GAP"))
    when "LEFT" then return .array~of(B~new("SOFT", "You left the second opinion from" model || ". Nothing was sent."))
    when "EXPIRED" then return .array~of(B~new("SOFT", "The second opinion from" model "was not confirmed within 15 minutes. Nothing was sent. The agent can prepare a new one.", "amber"))
    when "STALE" then return .array~of(B~new("SOFT", "The agent went on after the second opinion was prepared, so it was not sent. The agent can prepare a new one.", "amber"))
    when "FAILED" then do; tone = "red"; title = "No second opinion came"
      if words~startsWith("NOT_SENT") then t = "Nothing reached" provider || ", and nothing was billed."; else t = provider "refused the question (" || words || "). Cornerman recorded no cost."
      t = t "The agent can prepare a new one."; end
    when "UNCERTAIN" then do; tone = "amber"; title = "It is not certain what became of it"; t = "The question may have reached" provider "and may have been billed, but no whole answer came. It is not sent again. Your account at" provider "shows what was billed."; end
    otherwise do; tone = "amber"; title = "The second opinion was not sent"; t = words; end
  end
  if e~said \== "" then t = t "Cornerman could not be asked how it stands:" e~said
  return .array~of(B~new("CARD", t, tone, act, title))
::method apart private unguarded         -- a reply comes as one point to a line: each stays a line of its own
  use strict arg t
  out = ""; code = .false; was = ""
  do l over t~makeArray("0a"x)
    if l~startsWith("```") then code = \code
    same = wordPos(l~word(1), "- * |") > 0 & wordPos(was~word(1), "- * |") > 0 | l~left(1) == "|"          -- a list or a table holds together
    if \code & l~strip \== "" & was~strip \== "" & \same & \l~startsWith("```") then out = out || "0a"x
    out = out || l || "0a"x; was = l
  end
  return out~strip("B", "0a"x)
::method money private unguarded
  use strict arg x
  if \datatype(x, "N") then return "?"
  if x < 0.01 then return format(x, , 4)~strip
  return format(x, , 2)~strip
/* ---- the person's browser ---- */
::method openPage unguarded
  use strict arg url
  if \url~startsWith("https://") | verify(url, xrange("ALNUM") || ":/.-_") > 0 then return .false
  os = .RexxInfo~platform~upper
  signal on syntax name no
  select
    when os~pos("WINDOWS") > 0 then address system "rundll32 url.dll,FileProtocolHandler" url
    when os~pos("DARWIN") > 0 | os~pos("MAC") > 0 then address system "open '"url"'" with output stem o. error stem e.
    otherwise do
      address system "command -v xdg-open" with output stem o. error stem e.
      if rc \= 0 then return .false
      address system "(" || .DeskStart~line("xdg-open '"url"' >/dev/null 2>&1") || ") &"
    end
  end
  return .true
no:
  .DeskFault~announce("DeskOpinion~openPage", rc, sigl, condition("O"), condition("D"))
  return .false
::requires "DeskStart.cls"
