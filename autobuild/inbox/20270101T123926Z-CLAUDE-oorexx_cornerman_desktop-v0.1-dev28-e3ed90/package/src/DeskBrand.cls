/* DeskBrand.cls -- Cornerman desktop: the person's brands (plugin brand; Claude (Fable 5.2), lane brand-book).
 * A brand is a book: a promise, a voice, claims with their evidence, stories for occasions. The page shows it, checks a text
 * against it and shows the brief for an occasion. It does not change a brand, and a claim is approved on Cornerman's page
 * /approvals only (BD01-BD09, REQ-00018183).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026. */
::requires "DeskFault.cls"
::requires "DeskPage.cls"
::requires "DeskReader.cls"
::class DeskBrand public subclass DeskReader
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-31"
::attribute owner
::attribute view get                   -- LIST  BOOK  CHECK  BRIEF
::attribute view private set
::attribute brands get                 -- the rows of brand.list, or .nil
::attribute brands private set
::attribute book get                   -- the answer of brand.read, or .nil
::attribute book private set
::attribute brief get                  -- the answer of brand.brief, or .nil
::attribute brief private set
::attribute occasion get               -- the number of the occasion that is shown, or 0
::attribute occasion private set
::attribute channel get                -- the number of the channel of the brief; 0 is any
::attribute channel private set
::attribute verdict get                -- the answer of brand.check, or .nil
::attribute verdict private set
::attribute noChannel get              -- a channel in the form that the book does not have, or ""
::attribute noChannel private set
::attribute written get                -- the form as it was sent, so that it can be mended
::attribute written private set
::method init
  use strict arg owner
  self~owner = owner; self~clear
::method clear unguarded
  self~view = "LIST"; self~brands = .nil; self~book = .nil; self~brief = .nil; self~occasion = 0; self~channel = 0; self~verdict = .nil; self~written = ""; self~noChannel = ""
::method say private unguarded
  use strict arg words, tone = "amber"
  self~owner~said = words; self~owner~saidTone = tone
::method ask private unguarded
  use strict arg words, what, calls
  self~owner~askFor(words, "BRAND" what, calls)
::method id private unguarded
  return self~first(self~book, "id")
/* ---- the message box ---- */
::method boxHeight unguarded
  if self~view == "CHECK" then return 200
  return 0
::method boxLabel unguarded
  return "Check it"
::method boxHint unguarded
  return "channel and country may stay empty."
::method refill unguarded
  if self~view \== "CHECK" then do; self~owner~app~fillBox(""); return; end
  t = self~written; if t == "" then t = "channel: " || "0a"x || "country: " || "0a"x || "text: "
  self~owner~app~fillBox(t, .true)
::method go private unguarded
  use strict arg v
  self~view = v; self~refill
/* ---- answers ---- */
::method came unguarded
  use strict arg what, answers
  a = answers[answers~items]; w = what~word(1)
  do x over answers; if \x["OK"] then a = x; end            -- the first call may be the one that failed
  if \a["OK"] then do
    if a["CODE"] == "NO_RULES" & a["AWAY"] \== .nil then self~say("The brands do not answer at the moment. Try it again.")
    else if a["CODE"] == "NO_RULES" then self~say("Your Cornerman does not have the plugin for brands. Your decisions work without it.")
    else self~say(a["WORDS"])
    return
  end
  d = a["DATA"]
  select case w
    when "LIST" then self~brands = self~rows(d, "brands")
    when "BOOK" then do; self~book = d; self~go("BOOK"); end
    when "BRIEF" then self~brief = d
    when "CHECKED" then self~verdict = d
    otherwise nop
  end
/* ---- what the person does ---- */
::method act unguarded
  use strict arg verb, rest
  select case verb
    when "brands" then do; self~clear; self~refill; self~ask("Reading your brands...", "LIST", .array~of(.array~of("brand.list", .directory~new))); end
    when "brandone" then self~read(rest)
    when "brandexample" then self~ask("Putting the example in...", "BOOK", .array~of(.array~of("brand.open", self~args("from", "bikes"))))
    when "brandbook" then if self~book \== .nil then self~read(self~id)
    when "brandcheck" then if self~book \== .nil then do; self~verdict = .nil; self~go("CHECK"); end
    when "brandbrief" then if self~occasionName(rest) \== "" then do; self~channel = 0; self~readBrief(rest); end
    when "brandfor" then if rest~dataType("W") then do; self~channel = rest; self~readBrief(self~occasion); end
    when "brandnew" then self~owner~app~taskFromPage("Help me write down my brand as a book for my Cornerman. Ask me for what you do not know, and make nothing up. I need: a name, the promise in one sentence, who reads us, the tone in a few words, words we never use and better ones, each claim with how we know that it is true and until when, and for each occasion the points in their order. I put it in myself on Cornerman's page. This is what we do:" || "0a0a"x, "READY")
    when "brandwrite" then if self~brief \== .nil & self~book \== .nil then self~owner~app~taskFromPage("Write a text for my brand" self~id "with my Cornerman, for this occasion:" self~occasionName(self~occasion) || self~forWords || ". Call brand_brief first and write only from what it gives. Then call brand_check with your text, mend what it finds, and check again. Show me the text and what the check said. Anything else to know: ", "READY")
    otherwise nop
  end
::method read private unguarded
  use strict arg id
  self~ask("Reading the brand...", "BOOK", .array~of(.array~of("brand.read", self~args("brand", id))))
::method occasionName private unguarded
  use strict arg n
  l = self~list(self~book, "occasions"); if \n~dataType("W") then return ""
  if n < 1 | n > l~items then return ""
  return l[n]~string
::method channelName private unguarded
  use strict arg n
  l = self~rows(self~book, "channels"); if \n~dataType("W") then return ""
  if n < 1 | n > l~items then return ""
  return self~first(l[n], "name")
::method forWords private unguarded
  c = self~channelName(self~channel); if c == "" then return ""
  return ", on the channel" c
::method readBrief private unguarded   -- an occasion is a person's text, so a button carries its number
  use strict arg n
  o = self~occasionName(n); if o == "" then return
  self~occasion = n; self~brief = .nil; self~go("BRIEF")
  d = self~args("brand", self~id, "occasion", o); c = self~channelName(self~channel); if c \== "" then d["channel"] = .JsonString~new(c)
  self~ask("Asking for the brief...", "BRIEF", .array~of(.array~of("brand.brief", d)))
::method pressed unguarded
  use strict arg text
  if self~view \== "CHECK" | self~book == .nil then return
  signal on syntax name odd
  self~written = text; head = ""; body = ""; got = .false
  do l over text~changeStr("0d"x, "")~makeArray("0a"x)      -- everything behind "text:" is the text, whatever it looks like
    if got then do; body = body || "0a"x || l; iterate; end
    if l~strip~caselessPos("text:") = 1 then do; got = .true; body = l~substr(l~pos(":") + 1); iterate; end
    head = head || l || "0a"x
  end
  body = body~strip("B", " " || "0a"x)
  if body == "" then do; self~say("Write or paste your text behind `text:`."); return; end
  f = self~fields(head, "channel country"); d = self~args("brand", self~id, "text", body)
  do k over "channel country"~makeArray(" "); if self~given(f, k) \== "" then d[k] = .JsonString~new(self~given(f, k)); end
  ch = self~given(f, "channel"); self~noChannel = ch; do x over self~rows(self~book, "channels"); if self~first(x, "name")~caselessEquals(ch) then self~noChannel = ""; end
  self~verdict = .nil
  self~ask("Checking the text...", "CHECKED", .array~of(.array~of("brand.check", d)))
  return
odd:
  .DeskFault~announce("DeskBrand~pressed", rc, sigl, condition("O"), condition("D"))
  self~say(condition("A")[1])
/* ---- what the page shows ---- */
::method blocks unguarded
  if self~book == .nil then return self~listBlocks
  select case self~view
    when "CHECK" then return self~checkBlocks
    when "BRIEF" then return self~briefBlocks
    when "BOOK" then return self~bookBlocks
    otherwise return self~listBlocks
  end
::method top private unguarded
  use strict arg here
  B = .DeskBlock; out = .array~of(B~new("LINKS", , , .array~of(.array~of("All decisions", "d list"))))
  if self~book == .nil then out~append(B~new("H1", "Brands"))
  else do
    out[1]~actions~append(.array~of("All brands", "d brands")); out~append(B~new("H1", self~first(self~book, "name")))
    l = .array~new; do w over .array~of("d brandbook|The book", "d brandcheck|Check a text"); parse var w a "|" t; if a == here then a = ""; l~append(.array~of(t, a)); end
    out~append(B~new("LINKS", , , l))
  end
  if self~owner~said \== "" then out~append(B~new("CARD", self~owner~said, self~owner~saidTone))
  return out
::method listBlocks private unguarded
  B = .DeskBlock; out = self~top(""); if self~brands == .nil then return out
  out~append(B~new("PARA", "A brand is kept as a book: what you promise, how you speak, what you may say and how you know it, and what you tell on which occasion."))
  do x over self~brands
    out~append(B~new("CARD", self~counted(self~first(x, "claims"), "claim", "claims") || "," self~counted(self~first(x, "stories"), "story", "stories") || ".", , .array~of(.array~of("Open", "d brandone" self~first(x, "id"), .false)), self~first(x, "name")))
  end
  l = .array~of(.array~of("Make one on Cornerman's page", "page plugin/brand/", .true), .array~of("Prepare one with my agent", "d brandnew", .false), .array~of("Put the example in", "d brandexample", .false))
  t = "Another brand"; if self~brands~items = 0 then t = "No brand yet"
  out~append(B~new("CARD", "The example is a shop that does not exist. Your agent can ask you for what a book needs; you put it in yourself.", , l, t))
  return out
::method bookBlocks private unguarded
  B = .DeskBlock; k = self~book; out = self~top("d brandbook")
  p = self~list(k, "problems")
  if p~items > 0 then do; t = ""; do x over p; t = t || "0a"x || "-" x~string; end; out~append(B~new("CARD", t~substr(2), "amber", , "To be mended")); end
  out~append(B~new("H2", "Promise")); out~append(B~new("PARA", self~first(k, "promise")))
  if self~first(k, "audience") \== "" then out~append(B~new("PARA", "**Readers:**" self~first(k, "audience")))
  t = ""; do x over self~list(k, "tone"); t = t || ", " || x~string; end; if t \== "" then out~append(B~new("PARA", "**Tone:**" t~substr(3) || "."))
  o = self~list(k, "occasions")
  if o~items > 0 then do; l = .array~new; do i = 1 to o~items; l~append(.array~of(o[i]~string, "d brandbrief" i, .false)); end; out~append(B~new("CARD", "Each shows what to say, what may be said, and what not.", "steel", l, "What do you want to write?")); end
  c = self~rows(k, "claims")
  if c~items > 0 then do; out~append(B~new("H2", "What may be said")); do x over c; out~append(self~claimBlock(x)); end; end
  w = self~rows(k, "words")
  if w~items > 0 then do
    out~append(B~new("H2", "Words")); never = ""; watch = ""
    do x over w
      select case self~first(x, "rule")~lower
        when "never" then never = never || ", " || self~first(x, "word")
        when "watch" then watch = watch || ", " || self~first(x, "word")
        when "instead" then out~append(B~new("POINT", "Not" self~first(x, "word") || ", but" self~first(x, "instead") || "."))
        otherwise nop
      end
    end
    if never \== "" then out~append(B~new("POINT", "Never:" never~substr(3) || "."))
    if watch \== "" then out~append(B~new("POINT", "Only with a claim behind it:" watch~substr(3) || "."))
  end
  s = self~rows(k, "stories")
  if s~items > 0 then do
    out~append(B~new("H2", "Stories"))
    do x over s
      t = ""; do y over self~list(x, "beats"); t = t || "- " || y~string || "0a"x; end
      if self~first(x, "ask") \== "" then t = t || "**Asks:**" self~first(x, "ask")
      b1 = B~new("CARD", t~strip("T", "0a"x), , , self~first(x, "title occasion")); u = self~first(x, "occasion"); if self~first(x, "channel") \== "" then u = u || "," self~first(x, "channel"); b1~state = u; out~append(b1)
    end
  end
  h = self~rows(k, "channels")
  if h~items > 0 then do
    out~append(B~new("H2", "Channels"))
    do x over h; t = self~first(x, "name") || ":"; m = self~first(x, "most"); if m \== "" & m \== "0" then t = t "at most" m "characters"; else t = t "no limit"; if self~first(x, "must") \== "" then t = t || ", always with `" || self~first(x, "must") || "`"; out~append(B~new("POINT", t || ".")); end
  end
  out~append(B~new("LINKS", , , .array~of(.array~of("Change it on Cornerman's page", "page plugin/brand/"), .array~of("Read it again", "d brandbook"))))
  return out
::method claimBlock private unguarded
  use strict arg x
  st = self~first(x, "state"); tone = "red"; a = .array~new
  if st == "APPROVED" then tone = "green"
  if st == "DRAFT" then do; tone = "amber"; a = .array~of(.array~of("Read it and answer", "page approvals", .true)); end
  t = "How you know:" self~first(x, "evidence"); if t~right(1) \== "." then t = t || "."
  if self~first(x, "until") \== "" then t = t "Good until" self~first(x, "until") || "."
  if self~first(x, "places") \== "" & st \== "APPROVED" then t = t "Only for" self~first(x, "places") || "."
  if self~first(x, "now") \== "" then do; n = self~first(x, "now"); t = t n~left(1)~upper || n~substr(2) || "."; end
  b1 = .DeskBlock~new("CARD", t, tone, a, self~first(x, "text")); b1~state = st~left(1) || st~substr(2)~lower
  return b1
::method checkBlocks private unguarded
  B = .DeskBlock; out = self~top("d brandcheck"); v = self~verdict
  if v == .nil then do
    c = ""; do x over self~rows(self~book, "channels"); c = c || ", " || self~first(x, "name"); end; if c \== "" then c = "The channels of this brand:" c~substr(3) || "."
    out~append(B~new("CARD", strip("Paste your text below, behind `text:`. It may have several lines. A country has two letters, such as GB." c), "steel", , "Does it fit the brand?")); return out
  end
  f = self~rows(v, "findings")
  own = self~first(v, "where") \== ""                         -- brand dev2 says itself what it checked; dev1 was silent (REQ-00018193)
  if self~noChannel \== "" & \own then out~append(B~new("CARD", "So no length and no line that must be there was checked. Is it written as in the book?", "amber", , "This brand has no channel" self~noChannel))
  if f~items = 0 & (own | self~noChannel == "") then out~append(B~new("CARD", "Nothing was found in these" self~first(v, "characters") "characters.", "green", , "It fits, as far as this check can tell"))
  else if f~items = 0 then out~append(B~new("SOFT", "Nothing else was found."))
  else out~append(B~new("H2", self~counted(f~items, "thing to look at", "things to look at")))
  do x over f
    tone = "amber"; if wordPos(self~first(x, "kind"), "NEVER DRAFT MISSING REFUSED WITHDRAWN LONG TOO_LONG") > 0 then tone = "red"
    t = self~first(x, "quote"); if t == "" then t = "The whole text"
    out~append(B~new("CARD", self~first(x, "about"), tone, , t))
  end
  if own & \self~hasKind(f, "NO_CHANNEL") then out~append(B~new("SOFT", self~first(v, "where")))
  out~append(B~new("SOFT", self~first(v, "note") "Your text still stands below: mend it and check it again."))
  return out
::method hasKind private unguarded
  use strict arg f, kind
  do x over f; if self~first(x, "kind") == kind then return .true; end
  return .false
::method briefBlocks private unguarded
  B = .DeskBlock; out = self~top(""); r = self~brief
  out~append(B~new("H2", "To write for:" self~occasionName(self~occasion)))
  h = self~rows(self~book, "channels")
  if h~items > 0 then do; l = .array~of(.array~of("Any channel", "d brandfor 0")); if self~channel = 0 then l[1][2] = ""; do i = 1 to h~items; a = "d brandfor" i; if i = self~channel then a = ""; l~append(.array~of(self~first(h[i], "name"), a)); end; out~append(B~new("LINKS", , , l)); end
  if r == .nil then return out
  s = r["story"]
  if s~isA(.directory) then do
    do y over self~list(s, "beats"); out~append(B~new("POINT", y~string)); end
    if self~first(s, "ask") \== "" then out~append(B~new("PARA", "**Ask the reader:**" self~first(s, "ask")))
  end
  c = self~list(r, "claims"); t = ""; do x over c; if x~isA(.directory) then w = self~first(x, "text"); else w = x~string; t = t || "- " || w || "0a"x; end
  if t \== "" then out~append(B~new("CARD", t~strip("T", "0a"x), "green", , "You may say")); else out~append(B~new("CARD", "No claim is approved for this. Tell the points without one.", "amber", , "You may say"))
  t = ""; do x over self~rows(r, "doNotSay"); t = t || "- " || self~first(x, "text") "(" || self~first(x, "why") || ")" || "0a"x; end
  if t \== "" then out~append(B~new("CARD", t~strip("T", "0a"x), "red", , "Do not say"))
  m = r["limits"]
  if m~isA(.directory) then do; t = ""; n = self~first(m, "most"); if n \== "" & n \== "0" then t = "At most" n "characters."; if self~first(m, "must") \== "" then t = t "This line must be there: `" || self~first(m, "must") || "`."; if t~strip \== "" then out~append(B~new("PARA", t~strip)); end
  out~append(B~new("LINKS", , , .array~of(.array~of("Let my agent write it", "d brandwrite"), .array~of("Check a text", "d brandcheck"))))
  return out
