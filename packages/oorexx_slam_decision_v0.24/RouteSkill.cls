/* RouteSkill.cls -- which route answers this request, and can its server take it?
 *
 *  Architecture: Tom Dyer (answers from concepts bound to definitions, never
 *                from option labels; HANG_ON is separate from the answer)
 *  Gate idea:    Gemini
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-21
 *
 *  The question has the shape NVIDIA's routing cookbook sends to Nemotron 3.5
 *  Decision at /v1/systemone: a state holding the request, and one choice
 *  question whose options are route descriptions. Two steps.
 *   1 Read. The request is read into kinds (route_kinds.src); quoted text and
 *     pasted code are payload and are not read. Each route's description is
 *     read into the kinds it names. The request's most demanding kind picks
 *     the route that names it.
 *   2 Gate. When the question names a server for each route (targets, an
 *     addition to NVIDIA's shape), each server is checked against what the
 *     request needs (CapabilityGate). A gated route falls back upward, to the
 *     cheapest server that passes and does at least as much; never downward.
 *     With none left, the answer stays and hang_on is GATED.
 *  HANG_ON: BELOW_THRESHOLD (no kind read), AMBIGUOUS (several routes name
 *  the kind; the more capable is taken), GATED.
 */
::requires "CapabilityGate.cls"

::class RouteKinds public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::attribute kinds get
::attribute ranks get
::attribute namePhrases get

::method init
  expose kinds ranks namePhrases
  use strict arg file
  kinds = .array~new; ranks = .directory~new
  namePhrases = .array~new
  s = .stream~new(file)
  if s~open("read") \= "READY:" then raise syntax 93.900 array("cannot read" file)
  cur = .nil
  do while s~lines > 0
    line = s~linein~strip
    if line == "" then iterate
    if line~left(1) == "#" then iterate
    parse var line tag rest
    select
      when tag == "kind" then do
        parse var rest id opts
        cur = .directory~new
        cur["id"] = id; cur["rank"] = 0; cur["reasoning"] = .false
        cur["ask"] = .array~new
        do w over opts~space~makeArray(" ")
          parse var w k "=" v
          if k == "rank" then cur["rank"] = v
          if k == "reasoning" then cur["reasoning"] = (v == "yes")
        end
        kinds~append(cur)
        ranks[id] = cur["rank"]
      end
      when tag == "ask" then do
        do p over rest~makeArray(";")
          if p~strip \== "" then cur["ask"]~append(p~strip~lower)
        end
      end
      when tag == "name" then do
        do p over rest~makeArray(";")
          if p~strip \== "" then namePhrases~append(.array~of(p~strip~lower, cur["id"]))
        end
      end
      otherwise raise syntax 93.900 array("bad kinds line:" line)
    end
  end
  s~close
  /* longest phrase first, so "code changes" is read before "coding" */
  namePhrases = namePhrases~sortWith(.PhraseLength~new)

/* lower case, punctuation to spaces, apostrophes and hyphens kept, padded */
::method norm class
  use strict arg text
  t = text~string~lower
  t = t~changeStr("’", "'")~changeStr("‘", "'")~changeStr("“", '"')~changeStr("”", '"')
  t = t~translate("", '.,!?;:()[]{}<>/\*=+`"|' || "0a0d09"x)
  return " " || t~space || " "

::method has class
  use strict arg norm, phrase
  if phrase~left(1) == "-" then return norm~pos(phrase) > 0
  return norm~pos(" " || phrase || " ") > 0

/* the kinds a request asks for, from its instruction text */
::method askKinds
  expose kinds
  use strict arg instruction
  n = .RouteKinds~norm(instruction)
  found = .array~new
  do k over kinds
    do p over k["ask"]
      if .RouteKinds~has(n, p) then do
        found~append(k["id"])
        leave
      end
    end
  end
  /* a question about a quantity with two or more numbers in it: arithmetic */
  if found~index("math") == .nil then if self~numbers(n) >= 2 then do
    do q over .array~of("how long", "how many", "how much", "what time", "how far", "how old")
      if n~pos(" " || q || " ") > 0 then do
        found~append("math")
        leave
      end
    end
  end
  return found

::method numbers
  use strict arg n
  c = 0
  do w over n~space~makeArray(" ")
    if w~left(1)~verify("0123456789") = 0 then c = c + 1
  end
  return c

/* the kinds a route's description names */
::method nameKinds
  expose namePhrases
  use strict arg description
  n = .RouteKinds~norm(description)
  found = .array~new
  do pair over namePhrases
    p = pair[1]
    if \.RouteKinds~has(n, p) then iterate
    if found~index(pair[2]) == .nil then found~append(pair[2])
    n = n~changeStr(" " || p || " ", " " || "_"~copies(p~length) || " ")
  end
  return found

::method rank
  expose ranks
  use strict arg id
  r = ranks[id]
  if r == .nil then return 0
  return r

::method reasoning
  expose kinds
  use strict arg id
  do k over kinds
    if k["id"] == id then return k["reasoning"]
  end
  return .false


::class PhraseLength
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::method compare
  use strict arg a, b
  return sign(b[1]~length - a[1]~length)


/* what one request needs: kinds, modalities, tools, structured output,
   live data, and a size estimate (characters / 4; an estimate, said so) */
::class RequestNeeds public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"

::method read class
  use strict arg state, kinds
  d = .directory~new
  d["images"] = 0; d["videos"] = 0; d["audio"] = 0; d["documents"] = 0; d["video_seconds"] = 0
  d["media_bytes"] = 0; d["media_unsized"] = 0
  all = ""; instr = ""
  if state~hasIndex("request") then do
    instr = state["request"]~string
    all = instr
  end
  if state~hasIndex("messages") then if state["messages"]~isA(.Array) then do
    do m over state["messages"]
      if \m~isA(.Directory) then iterate
      c = m~at("content")
      txt = .RequestNeeds~partsText(c, d)
      all = all txt
      if m~at("role")~string~lower == "user" then instr = txt
    end
  end
  if state~hasIndex("attachments") then if state["attachments"]~isA(.Array) then do
    do a over state["attachments"]
      if a~isA(.Directory) then call countMedia d, a~at("type")~string~lower, a~at("seconds"), a~at("bytes")
    end
  end
  ins = "text"
  if d["images"] > 0 then ins = ins "image"
  if d["videos"] > 0 then ins = ins "video"
  if d["audio"] > 0 then ins = ins "audio"
  if d["documents"] > 0 then ins = ins "document"
  d["in"] = ins

  d["instruction"] = .RequestNeeds~instruction(instr)
  d["kinds"] = kinds~askKinds(d["instruction"])
  top = 0
  do k over d["kinds"]
    top = max(top, kinds~rank(k))
  end
  d["top"] = top

  tools = .false
  if state~hasIndex("tools") then if state["tools"]~isA(.Array) then tools = state["tools"]~items > 0
  d["tools"] = tools
  st = .false
  if state~hasIndex("response_format") then do
    rf = state["response_format"]
    if rf~isA(.Directory) then st = wordpos(rf~at("type")~string~lower, "json_schema json_object") > 0
  end
  d["structured"] = st
  n = .RouteKinds~norm(d["instruction"])
  live = .false
  do p over .array~of("latest", "today", "today's", "right now", "current price", "this week's", "news", "search the web", "look up online")
    if .RouteKinds~has(n, p) then live = .true
  end
  d["live"] = live

  d["in_tokens"] = (all~length + 3) % 4
  d["text_bytes"] = all~strip~length
  out = 0
  if state~hasIndex("max_tokens") then out = state["max_tokens"]
  else do
    w = n~pos("-word")
    if w > 0 then do
      lead = n~left(w - 1)~word(n~left(w - 1)~words)
      if datatype(lead, "W") then out = lead * 2
    end
  end
  d["out_tokens"] = out
  return d


/* an OpenAI-style content: a string, or parts; media parts are counted */
::method partsText class
  use strict arg c, d
  if c == .nil then return ""
  if c~isA(.String) then return c
  if \c~isA(.Array) then return ""
  t = ""
  do p over c
    if \p~isA(.Directory) then iterate
    ty = p~at("type")~string~lower
    if ty == "text" | ty == "input_text" then t = t p~at("text")~string
    else call countMedia d, ty, p~at("seconds"), p~at("bytes")
  end
  return t~strip

/* the words that ask: quoted text and pasted payload removed */
::method instruction class
  use strict arg text
  t = text~changeStr("“", '"')~changeStr("”", '"')
  p = t~pos(":" || "0a"x)
  if p > 0 then t = t~left(p)
  p = t~pos("0a0a"x)
  if p > 0 then t = t~left(p - 1)
  out = ""
  inq = .false
  do i = 1 to t~length
    c = t~substr(i, 1)
    if c == '"' then do
      inq = \inq
      out = out || " "
    end
    else if \inq then out = out || c
  end
  return out~space


::class RouteSkill public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::attribute kinds get
::attribute gate get

::method init
  expose kinds gate
  use strict arg kindsFile, manifestFile
  kinds = .RouteKinds~new(kindsFile)
  gate = .CapabilityGate~new(.CapabilityManifest~new(manifestFile))

/* question: a choice question (criteria: key -> route description; targets,
   optional: key -> "server [thinking]"). Answers a Directory: pick (key),
   code (hang_on or ""), why, needs, gate (key -> outcome, or .nil). */
::method decide
  expose kinds gate
  use strict arg state, question
  needs = .RequestNeeds~read(state, kinds)
  crit = question["criteria"]
  keys = crit~allIndexes~sort
  covers = .directory~new; level = .directory~new
  do k over keys
    c = kinds~nameKinds(crit[k]~string)
    covers[k] = c
    lv = 0
    do x over c
      lv = max(lv, kinds~rank(x))
    end
    level[k] = lv
  end

  /* step 1: the most demanding kind the request shows, and the routes naming it */
  code = ""; base = ""; covering = .array~new
  if needs["kinds"]~items > 0 then do
    byRank = needs["kinds"]~sortWith(.KindRank~new(kinds))
    do kd over byRank
      covering = .array~new
      do k over keys
        if covers[k]~index(kd) \== .nil then covering~append(k)
      end
      if covering~items > 0 then do
        needs["kind"] = kd
        leave
      end
    end
  end
  targets = question~at("targets")
  if \targets~isA(.Directory) then targets = .nil
  if covering~items = 0 then do
    code = "BELOW_THRESHOLD"
    base = self~mostCapable(keys, level, targets)
  end
  else if covering~items > 1 then do
    code = "AMBIGUOUS"
    base = self~mostCapable(covering, level, targets)
  end
  else base = covering[1]

  why = self~reading(needs, base, covers[base], code)

  /* step 2: the gate */
  outcomes = .nil
  pick = base
  if targets == .nil then why = why "| no gate: the question names no server for its routes (targets)"
  else do
    tenant = .nil
    if state~hasIndex("tenant") then if state["tenant"]~isA(.Directory) then tenant = .GateTenant~new(state["tenant"])
    probes = .ProbeCache~fromArray(state~at("probes"))
    outcomes = .directory~new
    do k over keys
      t = targets[k]
      if t == .nil then do
        o = .directory~new
        o["state"] = "NOT_SHOWN"; o["reasons"] = .array~of("NOT_SHOWN: no server named for route" k)
        o["cost"] = 999999; o["thinking"] = .false; o["deploy"] = ""
        outcomes[k] = o
      end
      else outcomes[k] = gate~check(needs, t~string, tenant, probes)
    end
    if outcomes[base]["state"] == "ALLOWED" then why = why "| gate: server" outcomes[base]["deploy"] "ALLOWED"
    else do
      first = outcomes[base]["reasons"][1]
      alt = self~fallback(base, keys, level, outcomes)
      if alt == "" then do
        code = "GATED"
        why = why "| gate:" base "is" outcomes[base]["state"] "(" || first || "); no route upward passes"
      end
      else do
        pick = alt
        why = why "| gate:" base "is" outcomes[base]["state"] "(" || first || "); fell back upward to" alt "(server" outcomes[alt]["deploy"] "ALLOWED)"
      end
    end
  end
  out = .directory~new
  out["pick"] = pick; out["code"] = code; out["why"] = why
  out["needs"] = needs; out["gate"] = outcomes
  return out

/* upward only: at least the base's level, thinking kept, cheapest that passes */
::method fallback
  use strict arg base, keys, level, outcomes
  best = ""; bestCost = 0
  do k over keys
    if k == base then iterate
    o = outcomes[k]
    if o["state"] \== "ALLOWED" then iterate
    if level[k] < level[base] then iterate
    if outcomes[base]["thinking"] & \o["thinking"] then iterate
    if best == "" | o["cost"] < bestCost then do
      best = k; bestCost = o["cost"]
    end
  end
  return best

::method mostCapable
  use strict arg keys, level, targets
  best = ""; bl = -1
  do k over keys
    if level[k] > bl then do
      best = k; bl = level[k]
    end
  end
  return best

::method reading
  use strict arg needs, base, cov, code
  r = "request reads as"
  if needs["kinds"]~items = 0 then r = r "no kind"
  else r = r needs["kinds"]~makeString("L", "+")
  if needs~hasIndex("kind") then r = r "(most demanding:" needs["kind"] || ")"
  r = r "; needs" needs["in"]
  if needs["tools"] then r = r "+tools"
  if needs["structured"] then r = r "+structured"
  if needs["live"] then r = r "+live data"
  r = r "; about" needs["in_tokens"] "tokens in," needs["out_tokens"] "out (estimate)"
  r = r "|" base "names" cov~makeString("L", "+")
  if code == "BELOW_THRESHOLD" then r = r "(no route names a kind read; the most capable is taken)"
  if code == "AMBIGUOUS" then r = r "(several routes name it; the most capable is taken)"
  return r


::class KindRank public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::method init
  expose kinds
  use strict arg kinds
::method compare
  expose kinds
  use strict arg a, b
  return sign(kinds~rank(b) - kinds~rank(a))

/* count one media part or attachment into the needs */
::routine countMedia
  use arg d, t, secs, bytes
  if wordpos(t, "image image_url input_image video video_url input_video audio input_audio file input_file document pdf") > 0 then do
    if bytes \== .nil, datatype(bytes, "W") then d["media_bytes"] = d["media_bytes"] + bytes
    else d["media_unsized"] = d["media_unsized"] + 1
  end
  select
    when wordpos(t, "image image_url input_image") > 0 then d["images"] = d["images"] + 1
    when wordpos(t, "video video_url input_video") > 0 then do
      d["videos"] = d["videos"] + 1
      if secs \== .nil then if datatype(secs, "N") then d["video_seconds"] = max(d["video_seconds"], secs)
    end
    when wordpos(t, "audio input_audio") > 0 then d["audio"] = d["audio"] + 1
    when wordpos(t, "file input_file document pdf") > 0 then d["documents"] = d["documents"] + 1
    otherwise nop
  end
  return
