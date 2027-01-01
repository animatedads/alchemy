/* DeskCases.cls -- Cornerman desktop: complaints, referrals and other cases (plugin cases, effects chat; the model is ChatGPT's).
 * The policy decides which step is open, what is missing and who may take it; nothing of that is decided here (KC01-KC10).
 * Who the person is and in which role stands in memory only, and is taken on trust by Cornerman: the page says so.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026; deadlines and promises (DL01-DL10) 31 Dec 2026. */
::requires "DeskFault.cls"
::requires "DeskPage.cls"
::requires "DeskReader.cls"
::class DeskCases public subclass DeskReader
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-29"
::attribute owner
::attribute view get                   -- LIST  DUE  CASE  POLICIES  POLICY
::attribute view private set
::attribute who get                    -- the person's code, or ""
::attribute who private set
::attribute role get                   -- the role, or ""
::attribute role private set
::attribute policies get               -- name -> the policy's text
::attribute policies private set
::attribute found get                  -- the answer of cases.find, or .nil
::attribute found private set
::attribute ended get                  -- are the finished ones shown?
::attribute ended private set
::attribute one get                    -- the open case: the answer of cases.next, or .nil
::attribute one private set
::attribute all get                    -- the answer of cases.get, or .nil
::attribute all private set
::attribute box get                    -- what the message box is for: WHO  OPEN policy kind  ATTACH  PROMISE  MOVE id  or ""
::attribute box private set
::attribute asking get                 -- a step or an erasing that waits for a second press, or ""
::attribute asking private set
::attribute sent get                   -- a writing call that may not have arrived: .array(words, what, tool, request), or .nil
::attribute sent private set
::attribute examples get               -- the example policies of cases.words, or .nil
::attribute examples private set
::attribute policy get                 -- the name of the policy that is read
::attribute policy private set
::attribute dues get                   -- the last answer of cases.due, or .nil
::attribute dues private set
::attribute dueRows get                -- what is due, of every page fetched so far
::attribute dueRows private set
::attribute tells get                  -- who should be told of what now (cases.reminders); empty when the plugin is too old for it
::attribute tells private set
::attribute moreTells get
::attribute moreTells private set
::method init
  use strict arg owner
  self~owner = owner; self~clear
::method clear unguarded
  self~view = "LIST"; self~who = ""; self~role = ""; self~policies = .stringTable~new; self~found = .nil; self~ended = .false; self~one = .nil; self~all = .nil
  self~box = ""; self~asking = ""; self~sent = .nil; self~examples = .nil; self~policy = ""; self~dues = .nil; self~dueRows = .array~new; self~tells = .array~new; self~moreTells = .false
::method say private unguarded
  use strict arg words, tone = "amber"
  self~owner~said = words; self~owner~saidTone = tone
::method ask private unguarded
  use strict arg words, what, calls
  self~owner~askFor(words, "CASES" what, calls)
::method call private unguarded        -- cases.TOOL with its request
  use strict arg tool, d
  return .array~of("cases." || tool, self~args("request", self~text(d)))
::method with private unguarded        -- a request: names and texts by turns; an empty text is left out
  d = .directory~new
  do i = 1 to arg() by 2; if arg(i + 1) \== "" then d[arg(i)] = .JsonString~new(arg(i + 1)); end
  return d
::method aKey unguarded                    -- a code that was not there before: the moment, to the microsecond, and chance
  t = .DateTime~new~isoDate~translate("", "-:T.", " ")~space(0)
  return "D" || t || "-" || random(10000, 99999)
/* ---- the message box ---- */
::method boxHeight unguarded
  select case self~box~word(1)
    when "WHO" then return 118
    when "OPEN" then return 118
    when "ATTACH" then return 160
    when "PROMISE", "MOVE" then return 118
    otherwise return 0
  end
::method boxLabel unguarded
  select case self~box~word(1)
    when "OPEN" then return "Open it"
    when "ATTACH" then return "Attach it"
    when "PROMISE" then return "Promise it"
    when "MOVE" then return "Move it"
    otherwise return "Go on"
  end
::method boxHint unguarded
  select case self~box~word(1)
    when "WHO" then return "A code for you, such as S-1. No name."
    when "OPEN" then return "A new number of your own. No name."
    when "PROMISE" then return "A code and a day, such as CALLBACK and 2027-01-08."
    when "MOVE" then return "The new day, such as 2027-01-08."
    otherwise return "Codes only: no name, no address, no text."
  end
::method refill unguarded
  select case self~box~word(1)
    when "WHO" then self~owner~app~fillBox("me: ")
    when "OPEN" then self~owner~app~fillBox("case: ")
    when "PROMISE" then do; w = self~mayPromise; self~owner~app~fillBox("what: " || w || "0a"x || "by: ", w \== ""); end
    when "MOVE" then self~owner~app~fillBox("by: ")
    when "ATTACH" then self~owner~app~fillBox("what: " || self~box~word(2) || "0a"x || "sort: " || self~box~word(3) || "0a"x || "system: " || "0a"x || "ref: ", self~box~words > 1)
    otherwise self~owner~app~fillBox("")
  end
::method setBox private unguarded
  use strict arg w
  self~box = w; self~refill
/* ---- opening ---- */
::method enter unguarded
  self~view = "LIST"; self~asking = ""; self~one = .nil; self~all = .nil
  self~setBox("")
  self~ask("Reading how you work...", "POLICIES", .array~of(self~call("policies", .directory~new)))
::method readList private unguarded
  self~view = "LIST"; self~one = .nil; self~all = .nil; self~asking = ""; self~setBox("")
  if self~role == "" then return
  d = self~with("role", self~role); d["limit"] = 50; if \self~ended then d["notEnded"] = .JSONBoolean~true
  self~ask("Reading the cases...", "FOUND", .array~of(self~call("find", d)))
::method readDue private unguarded     -- from "" is the first page
  use strict arg from
  if self~role == "" then do; self~readList; return; end
  self~view = "DUE"; self~one = .nil; self~all = .nil; self~asking = ""; self~setBox("")
  d = self~with("role", self~role, "from", from); d["limit"] = 50; w = "DUE"
  if from == "" then do; self~dues = .nil; self~dueRows = .array~new; end; else w = "DUEMORE"
  calls = .array~of(self~call("due", d)); if from == "" then do; r = self~with("role", self~role); r["limit"] = 50; calls~append(self~call("reminders", r)); end
  self~ask("Looking what is due...", w, calls)
::method told private unguarded        -- the person says that somebody was told of one reminder (RS02)
  use strict arg id
  do x over self~tells
    if self~first(x, "id") \== id then iterate
    one = .directory~new; one["case"] = .JsonString~new(self~first(x, "case")); one["id"] = .JsonString~new(id)
    d = self~with("by", self~who, "role", self~role); d["reminders"] = .array~of(one)
    self~ask("Writing it down...", "TOLD", .array~of(self~call("reminded", d))); return
  end
::method mayPromise private unguarded  -- the first thing that the policy lets somebody promise, for the form
  p = self~policies[self~first(self~one, "policy")]
  if p \== .nil then do x over self~rows(p, "promises"); if self~first(x, "do") == "MAKE" & self~first(x, "what") \== "" then return self~first(x, "what"); end
  return ""
::method promise private unguarded     -- a promise of the case that is shown, by its id, or .nil
  use strict arg id
  do x over self~rows(self~all, "promises"); if self~first(x, "id") == id then return x; end
  return .nil
::method settle private unguarded
  use strict arg id, what, day = ""
  if self~one == .nil | self~promise(id) == .nil then return
  c = self~first(self~one, "case")
  self~send("Writing it down...", "SETTLED", "settle", self~with("case", c, "by", self~who, "role", self~role, "id", id, "do", what, "due", day), c)
::method readCase private unguarded
  use strict arg id
  self~ask("Reading case" id || "...", "CASE", self~caseCalls(id))
::method caseCalls private unguarded
  use strict arg id
  return .array~of(self~call("next", self~with("case", id, "role", self~role)), self~call("get", self~with("case", id, "role", self~role)))
::method roles unguarded               -- every role that a policy names
  s = .stringTable~new
  do n over self~policies~allIndexes; p = self~policies[n]
    do k over "opens attach steps views"~makeArray(" "); do x over self~rows(p, k)
      do f over "by owner role"~makeArray(" "); if self~first(x, f) \== "" then s[self~first(x, f)] = 1; end
    end; end
  end
  return s~allIndexes~sort
/* ---- answers ---- */
::method came unguarded
  use strict arg what, answers
  a = answers[1]; w = what~word(1)
  if wordPos(w, "OPENED ATTACHED STEPPED ERASED PROMISED SETTLED") > 0 then do; self~wrote(w, a, answers); return; end
  if \a["OK"] then do
    if a["CODE"] == "NO_RULES" & a["AWAY"] \== .nil then self~say("The cases do not answer at the moment. Try it again."); else if a["CODE"] == "NO_RULES" then self~say("Your Cornerman does not have the plugin for cases. Your decisions work without it."); else self~say(self~plainWhy(a["WORDS"]))
    if w == "CASE" then do; self~view = "LIST"; self~one = .nil; end
    return
  end
  d = a["DATA"]
  select case w
    when "POLICIES" then do
      calls = .array~new; do p over self~rows(d, "policies"); calls~append(self~call("policies", self~with("policy", self~first(p, "policy")))); end
      self~policies = .stringTable~new
      if calls~items > 0 then self~ask("Reading how you work...", "TEXTS", calls)
      else self~view = "POLICIES"
    end
    when "TEXTS" then do
      do x over answers; if x["OK"] then if x["DATA"]["text"]~isA(.directory) then self~policies[self~first(x["DATA"], "policy")] = x["DATA"]["text"]; end
      if self~role \== "" & self~who \== "" then self~readList; else if self~who == "" then self~setBox("WHO")
    end
    when "FOUND" then do; self~found = d; if self~first(d, "status") == "INVALID" then self~say(self~invalidOf(d)); end
    when "DUE", "DUEMORE" then if self~first(d, "status") == "INVALID" then self~say(self~invalidOf(d)); else do; self~dues = d; self~dueRows~appendAll(self~rows(d, "due")); if w == "DUE" then do; self~tells = .array~new; self~moreTells = .false; if answers~items > 1 then if answers[2]["OK"] then do; self~tells = self~rows(answers[2]["DATA"], "reminders"); self~moreTells = self~yes(answers[2]["DATA"], "more"); end; end; end
    when "TOLD" then do
      if self~first(d, "status") == "INVALID" then do; self~say("Nothing was changed." self~invalidOf(d)); return; end
      n = self~first(d, "acknowledged"); self~readDue("")
      if n == "1" then self~say("Written down. This reminder does not come again.", "green"); else self~say("This reminder was not open any more. The list is read again.")
    end
    when "CASE" then self~takeCase(answers, 1)
    when "WORDS" then self~examples = d["examples"]
    when "CHECKED", "PUBLISHED" then self~tookPolicy(d)
    otherwise nop
  end
::method takeCase private unguarded
  use strict arg answers, from
  self~view = "CASE"; self~one = .nil; self~all = .nil
  if answers[from]["OK"] then self~one = answers[from]["DATA"]; else self~say(self~plainWhy(answers[from]["WORDS"]))
  if answers[from + 1]["OK"] then self~all = answers[from + 1]["DATA"]
::method wrote private unguarded       -- a call that changes something: it, then the case as it is now
  use strict arg what, a, answers
  if \a["OK"] then do
    if a["CODE"] == "UNCERTAIN" then self~say("It is not certain that this arrived:" a["WORDS"] "You can send the same again: Cornerman does it once.")
    else do; self~sent = .nil; self~say("Nothing was changed." self~plainWhy(a["WORDS"])); end
    if what \== "OPENED" & what \== "ERASED" & answers~items > 2 then self~takeCase(answers, 2)
    return
  end
  self~sent = .nil; self~asking = ""
  d = a["DATA"]; st = self~first(d, "status")
  if st == "INVALID" then do; self~say("Nothing was changed." self~invalidOf(d)); return; end
  select case what
    when "ERASED" then do; self~readList; self~say("Case" self~first(d, "case") "is erased. Its number is not given again.", "green"); return; end
    when "OPENED" then do
      self~setBox(""); self~say("Case" self~first(d, "case") "is open.", "green")
      if self~first(d, "state") == "" then do; self~readList; self~say("Case" self~first(d, "case") "is open. Your role may not see it.", "green"); return; end
      self~readCase(self~first(d, "case")); return
    end
    when "ATTACHED" then if wordPos(st, "FORBIDDEN RESTRICTED NO_RULE OTHER_ROLE") > 0 then self~say("It was not attached." self~first(d, "inWords")); else do; self~setBox(""); self~say("Attached.", "green"); end
    when "PROMISED", "SETTLED" then do
      if wordPos(st, "PROMISED MOVED KEPT KEPT_LATE CANCELLED") = 0 then self~say("Nothing was changed." self~first(d, "inWords"))
      else do
        self~setBox("")
        select case st
          when "PROMISED" then w = "Promised, by" self~day(self~first(d, "due"))
          when "MOVED" then w = "The promise is moved to" self~day(self~first(d, "due"))
          when "KEPT" then w = "The promise is kept"
          when "KEPT_LATE" then w = "The promise is kept, but late"
          otherwise w = "The promise is cancelled"
        end
        self~say(w || ".", "green")
      end
    end
    otherwise if st == "MOVED" then do
      w = "Done. The case is now:" self~plain(self~first(d, "state to")) || "."; n = self~first(d, "openPromises")
      if n \== "" & n \== "0" then self~say(w self~counted(n, "promise is", "promises are") "still open.", "amber"); else self~say(w, "green")
    end
    else self~say("Nothing was changed." self~first(d, "inWords"))
  end
  self~takeCase(answers, 2)
::method invalidOf private unguarded
  use strict arg d
  t = ""; do v over self~rows(d, "invalid"); t = t "`" || self~first(v, "field") || "`" self~first(v, "problem why") || "."; end
  return t~strip
::method plainWhy private unguarded
  use strict arg t
  if t~caselessPos("the case is in") = 1 then return "The case has moved meanwhile. It is shown as it is now."
  return t
::method plain private unguarded       -- TAKE_UP as "take up"; the code itself stands beside it where it is needed
  use strict arg t
  return t~lower~translate(" ", "_")
::method spoken private unguarded      -- the id of a deadline, TAKEN-UP, as "taken up"
  use strict arg t
  return t~lower~translate("  ", "_-")
::method day private unguarded         -- 2027-01-08T23:59:59Z is the whole day; another time is said
  use strict arg t
  if t~length < 19 | t~substr(12, 8) == "23:59:59" then return t~left(min(10, t~length))
  return t~left(10) "at" t~substr(12, 5) "UTC"
::method big private unguarded
  use strict arg t
  t = self~plain(t); return t~left(1)~upper || t~substr(2)
/* ---- what the person does ---- */
::method send private unguarded        -- a writing call, with a key, so that the same again is done once
  use strict arg words, what, tool, d, id
  d["key"] = .JsonString~new(self~aKey)
  self~sent = .array~of(words, what, tool, d, id)
  self~sendIt
::method sendIt private unguarded
  s = self~sent; calls = .array~of(self~call(s[3], s[4]))
  if s[2] \== "OPENED" & s[2] \== "ERASED" then calls~appendAll(self~caseCalls(s[5]))
  self~ask(s[1], s[2], calls)
::method act unguarded
  use strict arg verb, rest
  select case verb
    when "cases" then self~enter
    when "caselist" then self~readList
    when "casedue" then self~readDue("")
    when "casetold" then self~told(rest)
    when "casenextdue" then if self~first(self~dues, "next") \== "" then self~readDue(self~first(self~dues, "next"))
    when "casepromise" then if self~one \== .nil then do; self~asking = ""; self~setBox("PROMISE"); end
    when "casekept" then self~settle(rest, "KEEP")
    when "casemove" then if self~promise(rest) \== .nil then do; self~asking = ""; self~setBox("MOVE" rest); end
    when "casecancel" then if self~promise(rest) \== .nil then self~asking = "CANCEL" rest
    when "casecancelyes" then if self~asking == "CANCEL" rest then self~settle(rest, "CANCEL")
    when "caserole" then do; self~role = rest; if self~who == "" then self~setBox("WHO"); else self~readList; end
    when "casewho" then do; self~found = .nil; self~role = ""; self~who = ""; self~view = "LIST"; self~one = .nil; self~setBox("WHO"); end
    when "caseended" then do; self~ended = \self~ended; self~readList; end
    when "caseone" then self~readCase(rest)
    when "casenew" then do; self~view = "LIST"; self~setBox("OPEN" rest); end
    when "caseno" then do; self~asking = ""; self~setBox(""); end
    when "caseattach" then self~setBox(strip("ATTACH" rest))
    when "caseagain" then if self~sent \== .nil then self~sendIt
    when "casestep" then if self~one \== .nil then do
      do x over self~rows(self~one, "open"); if self~first(x, "do") \== rest then iterate
        if self~isEnd(self~first(x, "to")) & self~asking \== "STEP" rest then do; self~asking = "STEP" rest; return; end
        id = self~first(self~one, "case")
        self~send("Taking the step...", "STEPPED", "step", self~with("case", id, "by", self~who, "role", self~role, "do", rest, "ifState", self~first(self~one, "state")), id); return
      end
    end
    when "caseerase" then self~asking = "ERASE"
    when "caseeraseyes" then if self~asking == "ERASE" & self~one \== .nil then do
      id = self~first(self~one, "case"); self~sent = .nil
      self~ask("Erasing...", "ERASED", .array~of(self~call("erase", self~with("case", id, "by", self~who, "role", self~role))))
    end
    when "casepolicies" then do; self~view = "POLICIES"; self~setBox(""); if self~examples == .nil then self~ask("Reading the examples...", "WORDS", .array~of(.array~of("cases.words", .directory~new))); end
    when "casepolicy" then do; self~view = "POLICY"; self~policy = rest; end
    when "caseexample" then if self~examples~isA(.directory) then do
      t = self~first(self~examples, rest); if t == "" then return
      if self~who == "" then do; self~say("Say who you are first: it stands in the history of the policy."); self~view = "LIST"; self~setBox("WHO"); return; end
      d = self~with("by", self~who); d["policy"] = .JSON~new~fromJSON(t)
      self~ask("Putting it in...", "PUBLISHED", .array~of(self~call("policy_put", d)))
    end
    when "casepolicynew" then self~owner~app~taskFromPage(self~policyTask, "READY")
    otherwise nop
  end
::method isEnd private unguarded
  use strict arg state
  p = self~policies[self~first(self~one, "policy")]; if p == .nil then return .true                    -- not known: ask rather than not
  do x over self~list(p, "ends"); if x~string == state then return .true; end
  return .false
::method pressed unguarded
  use strict arg text
  signal on syntax name odd
  select case self~box~word(1)
    when "WHO" then do
      f = self~fields(text, "me"); v = self~given(f, "me")~upper
      if \self~isCode(v) then do; self~say("A code of letters, digits, _ . or -, such as S-1. No name."); return; end
      self~who = v; self~setBox(""); if self~role \== "" then self~readList
    end
    when "OPEN" then do
      f = self~fields(text, "case"); v = self~given(f, "case")~upper
      if \self~isCode(v) then do; self~say("Give the case a new number first, such as K-1024."); return; end
      parse value self~box with . policy kind
      self~send("Opening the case...", "OPENED", "open", self~with("case", v, "policy", policy, "kind", kind, "by", self~who, "role", self~role), v)
    end
    when "ATTACH" then if self~one \== .nil then do
      f = self~fields(text, "what sort system ref"); id = self~first(self~one, "case")
      do k over "what sort system ref"~makeArray(" "); if self~given(f, k) == "" then do; self~say("`" || k || "` is empty."); return; end; end
      d = self~with("case", id, "by", self~who, "role", self~role)
      do k over "what sort system ref"~makeArray(" "); d[k] = .JsonString~new(self~given(f, k)~upper); end
      d["id"] = .JsonString~new(self~aKey)
      self~send("Attaching...", "ATTACHED", "attach", d, id)
    end
    when "PROMISE" then if self~one \== .nil then do
      f = self~fields(text, "what by"); id = self~first(self~one, "case")
      do k over "what by"~makeArray(" "); if self~given(f, k) == "" then do; self~say("`" || k || "` is empty."); return; end; end
      self~send("Writing it down...", "PROMISED", "promise", self~with("case", id, "by", self~who, "role", self~role, "id", self~aKey, "what", self~given(f, "what")~upper, "due", self~given(f, "by")), id)
    end
    when "MOVE" then do
      f = self~fields(text, "by"); if self~given(f, "by") == "" then do; self~say("`by` is empty."); return; end
      self~settle(self~box~subWord(2), "MOVE", self~given(f, "by"))
    end
    otherwise nop
  end
  return
odd:
  .DeskFault~announce("DeskCases~pressed", rc, sigl, condition("O"), condition("D"))
  self~say(condition("A")[1])
::method isCode private unguarded
  use strict arg v
  return v \== "" & v~length <= 64 & v~verify(xrange("UPPER") || xrange("DIGIT") || "_.-") = 0
::method tookPolicy private unguarded
  use strict arg d
  st = self~first(d, "status")
  if wordPos(st, "PUBLISHED UNCHANGED") > 0 then do
    self~enter; self~say("The policy" self~first(d, "policy") "is in, version" self~first(d, "version") || ".", "green")
  end
  else self~say(self~class~problemsOf(d))
::method problemsOf class              -- why a policy was not published, for a card
  use strict arg d
  t = ""; do k over .array~of("invalid", "problems"); v = d[k]; if \v~isA(.array) then iterate
    do x over v; w = x~string
      if x~isA(.directory) then do; w = ""; do f over .array~of("field", "inWords", "problem", "message", "why"); if x[f] \== .nil then w = w x[f]~string; end; if w == "" then w = .JSON~new~toJSON(x)~changeStr("0a"x, ""); end
      t = t w~strip~strip("T", ".") || "."
    end
  end
  return strip("It was not published." t)
::method policyTask private unguarded
  nl = "0a"x
  return "Help me write down how we work on a kind of case, as a policy for my Cornerman. Read cases_words first. Ask me who may do what, what must be there before each step, who may see what, and how a case ends. Then suggest the policy so that I can put it in. This is what we do:" || nl || nl
/* ---- what the page shows ---- */
::method blocks unguarded
  select case self~view
    when "CASE" then return self~caseBlocks
    when "DUE" then return self~dueBlocks
    when "POLICIES" then return self~policiesBlocks
    when "POLICY" then return self~policyBlocks
    otherwise return self~listBlocks
  end
::method top private unguarded
  use strict arg here
  B = .DeskBlock; out = .array~of(B~new("LINKS", , , .array~of(.array~of("All decisions", "d list"))))
  l = .array~new; do w over .array~of("d caselist|Cases", "d casedue|What is due", "d casepolicies|How you work"); parse var w a "|" t; if a == here then a = ""; l~append(.array~of(t, a)); end
  out~append(B~new("H1", "Cases")); out~append(B~new("LINKS", , , l))
  if self~owner~said \== "" then out~append(B~new("CARD", self~owner~said, self~owner~saidTone))
  if self~sent \== .nil & self~owner~busy == "" then out~append(B~new("CARD", "Cornerman does the same call only once, also when it did arrive the first time.", "amber", .array~of(.array~of("Send the same again", "d caseagain", .true))))
  return out
::method listBlocks private unguarded
  B = .DeskBlock; out = self~top("d caselist")
  if self~policies~items = 0 then return out
  if self~who == "" then do
    out~append(B~new("PARA", "Complaints, referrals and other cases. Your own policy says which step is open, what is missing, who may take it and who may see it."))
    out~append(B~new("CARD", "Write a code for you below. It stands in the history of each case. A code, not your name.", "steel", , "Who are you?"))
    return out
  end
  if self~role == "" then do
    l = .array~new; do r over self~roles; l~append(.array~of(self~big(r), "d caserole" r, .false)); end
    out~append(B~new("CARD", "Cornerman takes this on trust: it cannot check which role you have.", "steel", l, "In which role do you work," self~who || "?"))
    return out
  end
  out~append(B~new("PARA", "You are `" || self~who || "`, in the role `" || self~role || "`."))
  l = .array~of(.array~of("Somebody else, or another role", "d casewho"))
  w = "Show the finished ones too"; if self~ended then w = "Hide the finished ones"
  l~append(.array~of(w, "d caseended")); out~append(B~new("LINKS", , , l))
  if self~box~word(1) == "OPEN" then do
    parse value self~box with . policy kind
    out~append(B~new("CARD", "Write its number below. What it is about is attached afterwards, as a reference.", "steel", .array~of(.array~of("Not now", "d caseno", .false)), "A new case:" self~plain(kind) || ", by" policy)); return out
  end
  hidden = 0; rows = self~rows(self~found, "cases")
  do c over rows
    if self~yes(c, "restricted") then do; hidden = hidden + 1; iterate; end
    id = self~first(c, "case"); t = self~big(self~first(c, "kind")) || "." "Since" self~first(c, "updated opened")~left(10) || "."
    pr = self~first(c, "priority"); if pr \== "NORMAL" & pr \== "" then t = t "Priority" pr~lower || "."
    if self~first(c, "ownerRole") \== "" then t = t "With:" self~plain(self~first(c, "ownerRole")) || "."
    b1 = B~new("CARD", t, , .array~of(.array~of("Open", "d caseone" id, .false)), id); b1~state = self~big(self~first(c, "state")); if pr == "URGENT" then b1~stateTone = "red"
    out~append(b1)
  end
  if self~found \== .nil & rows~items - hidden = 0 then out~append(B~new("CARD", "No case waits that this role may see.", "green"))
  if hidden > 0 then out~append(B~new("SOFT", self~counted(hidden, "case is", "cases are") "there that this role may not see."))
  if rows~items >= 50 then out~append(B~new("SOFT", "These are the 50 that have waited longest."))      -- not by "more" of dev2, which tells of a case that the role may not see
  l = .array~new
  do n over self~policies~allIndexes~sort; do o over self~rows(self~policies[n], "opens")
    k = self~first(o, "kind"); r = self~first(o, "by"); if k == "" | (r \== "" & r \== self~role) then iterate
    l~append(.array~of(self~big(k), "d casenew" n k, .false))
  end; end
  if l~items > 0 then out~append(B~new("CARD", "", , l, "Open a new case"))
  return out
::method dueBlocks private unguarded
  B = .DeskBlock; out = self~top("d casedue"); if self~dues == .nil then return out
  out~append(B~new("PARA", "Deadlines of your policies and promises that somebody made, as far as the role `" || self~role || "` may see them. Days end at midnight UTC."))
  if self~tells~items > 0 then do
    out~append(B~new("H2", "Tell these people")); out~append(B~new("SOFT", "By your policy they should know this now. Cornerman tells nobody: you do, in your own way."))
    do x over self~tells
      if self~first(x, "sort") == "PROMISE" then t = "the promise" self~spoken(self~first(x, "what")); else t = "the deadline" self~spoken(self~first(x, "what item"))
      w = "is due on"; if self~yes(x, "overdue") then w = "is late. It was due on"
      b1 = B~new("CARD", "For the role" self~plain(self~first(x, "to")) || ":" t w self~day(self~first(x, "due")) || ".", "steel", .array~of(.array~of("I have told them", "d casetold" self~first(x, "id"), .true), .array~of("Open", "d caseone" self~first(x, "case"), .false)), self~first(x, "case"))
      if self~yes(x, "overdue") then b1~tone = "red"
      out~append(b1)
    end
    if self~moreTells then out~append(B~new("SOFT", "There are more. They come when these are done."))
  end
  parts = .array~of(.array~of("Late", "red", .array~new), .array~of("Today", "amber", .array~new), .array~of("Later", "", .array~new))
  today = self~first(self~dues, "asOf")~left(10)
  do x over self~dueRows
    when1 = self~first(x, "due"); n = 3; if self~yes(x, "overdue") then n = 1; else if when1~left(10) == today then n = 2
    if self~first(x, "sort") == "PROMISE" then t = "Promised:" self~spoken(self~first(x, "what")); else t = "Deadline:" self~spoken(self~first(x, "id"))
    t = t || ", by" self~day(when1) || "."
    if self~first(x, "ownerRole") \== "" then t = t "With:" self~plain(self~first(x, "ownerRole")) || "."
    b1 = B~new("CARD", t || self~unsure(x), parts[n][2], .array~of(.array~of("Open", "d caseone" self~first(x, "case"), .false)), self~first(x, "case"))
    if self~first(x, "caseState") \== "" then b1~state = self~big(self~first(x, "caseState"))
    parts[n][3]~append(b1)
  end
  do p over parts; if p[3]~items > 0 then do; out~append(B~new("H2", p[1])); out~appendAll(p[3]); end; end
  if self~dueRows~items = 0 then out~append(B~new("CARD", "Nothing is due that this role may see.", "green"))
  if self~yes(self~dues, "more") & self~first(self~dues, "next") \== "" then out~append(B~new("LINKS", , , .array~of(.array~of("Show more", "d casenextdue"))))
  return out
::method unsure private unguarded      -- a working day later than the last holiday that the policy names
  use strict arg x
  if self~yes(x, "beyondHolidays") then return " The policy names no holidays that late, so this day may move."
  return ""
::method termBlocks private unguarded  -- the deadlines and promises of the open case
  B = .DeskBlock; out = .array~new; l = self~rows(self~all, "deadlines"); p = self~rows(self~all, "promises")
  if l~items + p~items = 0 then return out
  out~append(B~new("H2", "Deadlines and promises"))
  do x over l
    t = self~spoken(self~first(x, "deadline")); st = self~first(x, "state"); w = self~plain(st)
    select case st; when "RUNNING" then w = "still running"; when "OVERDUE" then w = "**late**"; when "MET" then w = "met"; when "MISSED" then w = "missed"; otherwise nop; end
    out~append(B~new("POINT", t~left(1)~upper || t~substr(2) || ", by" self~day(self~first(x, "due")) || ":" w || "." || self~unsure(x)))
  end
  do x over p
    id = self~first(x, "id"); st = self~first(x, "state"); t = "By" self~day(self~first(x, "due")) || ", promised by" self~first(x, "by") || "."
    if self~first(x, "moved") \== "" & self~first(x, "moved") \== "0" then t = t "It was moved; the first day was" self~day(self~first(x, "firstDue")) || "."
    a = .array~new; tone = ""
    if wordPos(st, "OPEN OVERDUE") > 0 then a = .array~of(.array~of("Kept", "d casekept" id, .true), .array~of("Another day...", "d casemove" id, .false), .array~of("Cancel...", "d casecancel" id, .false))
    if self~yes(x, "overdue") | st == "OVERDUE" then tone = "red"
    if self~asking == "CANCEL" id then do; t = "Cancel this promise? Its history stays."; tone = "amber"; a = .array~of(.array~of("Cancel it", "d casecancelyes" id, .true), .array~of("Not now", "d caseno", .false)); end
    b1 = B~new("CARD", t || self~unsure(x), tone, a, self~big(self~spoken(self~first(x, "what")))); w = st; if st == "OVERDUE" then w = "LATE"; b1~state = self~big(w)
    out~append(b1)
  end
  return out
::method caseBlocks private unguarded
  B = .DeskBlock; out = self~top(""); c = self~one; if c == .nil then return out
  id = self~first(c, "case"); out~append(B~new("H2", "Case" id))
  if self~first(c, "status") == "RESTRICTED" then return out~~append(B~new("CARD", self~first(c, "inWords"), "amber"))
  t = self~big(self~first(c, "kind")) || ", opened on" self~first(c, "opened")~left(10) || ", by" self~first(c, "policy") "version" self~first(c, "policyVersion") || ". It is now: **" || self~plain(self~first(c, "state")) || "**."
  if self~yes(c, "ended") then t = t "It is finished."
  out~append(B~new("PARA", t))
  if self~box~word(1) == "ATTACH" then do
    out~append(B~new("CARD", "Say where it is: `system`, such as CRM, and `ref`, its number there. `sort` is a code of your own, such as LETTER; the policy may ask for a certain one.", "steel", .array~of(.array~of("Not now", "d caseno", .false)), "Attach a reference")); return out
  end
  if self~box~word(1) == "PROMISE" then return out~~append(B~new("CARD", "`what` is a code, such as CALLBACK. `by` is the last day, or a day and a time such as 2027-01-08T14:00:00Z. The policy says who may promise what, and for how long.", "steel", .array~of(.array~of("Not now", "d caseno", .false)), "Promise something"))
  if self~box~word(1) == "MOVE" then return out~~append(B~new("CARD", "Write the new day below. The first day stays in the history.", "steel", .array~of(.array~of("Not now", "d caseno", .false)), "Move a promise"))
  if self~asking == "ERASE" then return out~~append(B~new("CARD", "Everything in case" id "is gone then, its history too. It cannot be brought back. The number is not given again.", "red", .array~of(.array~of("Erase case" id "for good", "d caseeraseyes", .true), .array~of("Leave it", "d caseno", .false)), "Erase this case?"))
  open = self~rows(c, "open")
  if open~items > 0 then do
    out~append(B~new("H2", "What you can do now"))
    do x over open
      do1 = self~first(x, "do"); to = self~first(x, "to")
      if self~asking == "STEP" do1 then out~append(B~new("CARD", "The case is finished then, as:" self~plain(to) || ".", "amber", .array~of(.array~of(self~big(do1), "d casestep" do1, .true), .array~of("Not yet", "d caseno", .false)), "End this case?"))
      else do; dots = ""; if self~isEnd(to) then dots = "..."; out~append(B~new("CARD", "It is then:" self~plain(to) || ".", "steel", .array~of(.array~of(self~big(do1) || dots, "d casestep" do1, .true)))); end
    end
  end
  blocked = self~rows(c, "blocked")
  if blocked~items > 0 then do
    out~append(B~new("H2", "Waits for something"))
    do x over blocked
      l = .array~new; t = ""
      do m over self~rows(x, "missing"); w = self~first(m, "what"); s = self~first(m, "sort"); y = self~plain(w); if s \== "" then y = y "(" || self~plain(s) || ")"; t = t || "," y; l~append(.array~of("Attach" y || "...", strip("d caseattach" w s), .false)); end
      out~append(B~new("CARD", "Missing:" t~substr(3) || ". It is then:" self~plain(self~first(x, "to")) || ".", "", l, self~big(self~first(x, "do"))))
    end
  end
  do x over self~rows(c, "othersMay"); r = ""; do y over self~list(x, "roles"); r = r || "," self~plain(y~string); end; out~append(B~new("POINT", self~big(self~first(x, "do")) || ": that is for" r~substr(3) || ".")); end
  a = self~all
  if a \== .nil then do
    out~appendAll(self~termBlocks)
    out~append(B~new("H2", "Attached")); rows = self~rows(a, "attached")
    if rows~items = 0 then out~append(B~new("SOFT", "Nothing yet."))
    do x over rows; s = self~first(x, "sort"); if s \== "" then s = " (" || self~plain(s) || ")"; out~append(B~new("POINT", self~big(self~first(x, "what")) || s || ": `" || strip(self~first(x, "system") self~first(x, "ref")) || "`")); end
    n = self~first(a, "notShown"); if n \== "" & n \== "0" then out~append(B~new("SOFT", self~counted(n, "thing is", "things are") "there that your role may not see."))
    out~append(B~new("H2", "History"))
    if a["chainWhole"] \== .nil then if \self~yes(a, "chainWhole") then out~append(B~new("CARD", "An entry was changed afterwards, or one is missing. Do not rely on this history.", "red", , "The chain of this history does not fit"))
    h = self~rows(a, "history")
    do i = h~items to max(1, h~items - 14) by -1
      x = h[i]; t = self~first(x, "at")~left(16)~translate(" ", "T") || ":"; w = self~first(x, "do"); if w == "" then w = self~first(x, "what"); t = t self~plain(w)
      if self~first(x, "attached") \== "" then do y over rows; if self~first(y, "id") == self~first(x, "attached") then t = t self~plain(self~first(y, "what")); end
      if self~first(x, "promise") \== "" & self~first(x, "due") \== "" then t = t || ", for" self~day(self~first(x, "due"))
      if self~first(x, "to") \== "" & self~first(x, "to") \== self~first(x, "from") then t = t || ", now" self~plain(self~first(x, "to"))
      out~append(B~new("POINT", t || ", by" self~first(x, "by") "as" self~plain(self~first(x, "role")) || "."))
    end
  end
  out~append(B~new("LINKS", , , .array~of(.array~of("Attach something", "d caseattach"), .array~of("Promise something", "d casepromise"), .array~of("Read it again", "d caseone" id), .array~of("Erase it...", "d caseerase"))))
  return out
::method policiesBlocks private unguarded
  B = .DeskBlock; out = self~top("d casepolicies")
  out~append(B~new("PARA", "A policy says how you work on one kind of case. Cornerman does not publish one that cannot work, such as a state without a way to an end."))
  do n over self~policies~allIndexes~sort; p = self~policies[n]
    out~append(B~new("CARD", self~counted(self~rows(p, "steps")~items, "step", "steps") || ". A case ends as:" self~words(self~list(p, "ends")) || ".", , .array~of(.array~of("Read it", "d casepolicy" n, .false)), self~first(p, "title name")))
  end
  if self~policies~items = 0 & self~owner~busy == "" then out~append(B~new("CARD", "Tell your agent how you work. It asks what is missing and suggests a policy. You put it in, or not.", , .array~of(.array~of("Write one with my agent", "d casepolicynew", .true)), "No policy yet"))
  else out~append(B~new("LINKS", , , .array~of(.array~of("Write one with my agent", "d casepolicynew"))))
  if self~examples~isA(.directory) then do
    l = .array~new; do n over self~examples~allIndexes~sort; if self~policies[n] == .nil then l~append(.array~of(self~big(n), "d caseexample" n, .false)); end
    if l~items > 0 then out~append(B~new("CARD", "They are nobody's real way of working. Put one in to try it.", , l, "Examples"))
  end
  return out
::method words private unguarded
  use strict arg l
  t = ""; do x over l; t = t || "," self~plain(x~string); end; return t~substr(3)
::method policyBlocks private unguarded
  B = .DeskBlock; out = self~top(""); p = self~policies[self~policy]; if p == .nil then return out
  out~append(B~new("H2", self~first(p, "title name")))
  return out~~appendAll(self~class~sentences(p, self))
::method anyRole class private
  use strict arg x
  if x["by"] == .nil then return "Anybody"
  return x["by"]~string~lower~translate(" ", "_")~strip
::method sentences class              -- a policy as a person reads it; DeskPut shows a suggested one with the same words
  use strict arg p, reader = .nil
  B = .DeskBlock; out = .array~new
  if p["steps"]~isA(.array) then do s over p["steps"]
    if \s~isA(.directory) then iterate
    by = self~anyRole(s); t = by~left(1)~upper || by~substr(2) "may `" || s["do"] || "`"
    if s["kind"] \== .nil then t = t "on" s["kind"]~string~lower~translate(" ", "_")
    if s["from"] \== .nil then t = t "from" s["from"]~string~lower~translate(" ", "_")
    t = t "to" s["to"]~string~lower~translate(" ", "_")
    if s["needs"]~isA(.array) then if s["needs"]~items > 0 then do; n = ""; do x over s["needs"]; if \x~isA(.directory) then iterate; w = x["what"]~string~lower; if x["sort"] \== .nil then w = w "(" || x["sort"]~string~lower || ")"; n = n || ", " || w; end; t = t || ", once there is" n~substr(3); end
    out~append(B~new("POINT", t || "."))
  end
  if p["attach"]~isA(.array) then do s over p["attach"]
    if \s~isA(.directory) then iterate
    may = "may attach"; if s["allow"] \== .nil then if s["allow"]~isA(.JSONBoolean) then if \s["allow"]~value then may = "may not attach"
    w = "anything"; if s["what"] \== .nil then w = s["what"]~string~lower; by = self~anyRole(s); t = by~left(1)~upper || by~substr(2) may w; if s["kind"] \== .nil then t = t "to" s["kind"]~string~lower~translate(" ", "_")
    out~append(B~new("POINT", t || "."))
  end
  if p["views"]~isA(.array) then do s over p["views"]
    if \s~isA(.directory) then iterate
    r = "Everybody"; if s["role"] \== .nil then r = s["role"]~string~lower~translate(" ", "_"); t = r~left(1)~upper || r~substr(2) "sees up to" s["upTo"]~string~lower
    if s["above"]~string == "SHELL" then t = t || ", and learns that there is more"; out~append(B~new("POINT", t || "."))
  end
  return out
