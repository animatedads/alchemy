/* SleeperHoldSlots.cls -- Sleeper Hold v0.3: knowledge slots
 *
 *  Architecture: Tom Dyer (knowledge slots: the slotted fact registry of
 *                29 Nov 2026, and theme slots so a conversation cannot lose
 *                its threads)
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-05
 *
 *  Two kinds of slot, one SQLite file (Rexx/SQL backend):
 *
 *    fact slots   FactRegistry.cls and FactGuard.cls, the fact guard of
 *                 29 Nov 2026 (oorexx_sleeperhold_factguard_v0.1), merged in
 *                 unchanged. Tom's schema: slot, fact node, text, reference,
 *                 datum, Admiralty grade, scope, provider/model/version for
 *                 audit only, hash; with status, corroboration by distinct
 *                 reference, supersedes. Injected only on a conflict.
 *
 *    theme slots  ShThemeRegister, below. A theme is a line of work in a
 *                 conversation. Its slot holds: id, name, status, aliases
 *                 with weights, decisions (who decided, and the terms a
 *                 build must carry), artefacts (location, SHA-256, state,
 *                 the names that mean "this artefact"), commitments (owner,
 *                 state, when made), linked fact slots, last touched.
 *
 *  What the gateway does with theme slots, all deterministic code:
 *
 *    before the model sees a message (beforeModel)
 *      RELOAD      a theme the message names, not yet in this session's
 *                  context: its slot is loaded, with artefacts and open
 *                  commitments. Found by alias weight, never by recency.
 *      MATCH       a theme already loaded is named again.
 *      COMMITMENT  the message points at a promise ("you were going to",
 *                  "remind you"): the open commitments of the theme in hand.
 *
 *    after the model replies (afterModel)
 *      DUPLICATE   the reply builds in a theme that already holds an
 *                  artefact, and never names that artefact. The model is
 *                  asked: reuse, extend or supersede?
 *      CONTRADICTS-DECISION
 *                  the reply builds in a theme whose recorded decision
 *                  requires terms the build does not carry.
 *      COMMITMENT-CANDIDATE
 *                  the reply makes a promise in a theme ("I'll", "want me
 *                  to"). Recorded only when the user accepts.
 *
 *  A theme matches text when the weights of its aliases found there add up
 *  to 2 or more. An alias weighs its word count unless the slot says
 *  otherwise (sleeperhold=2). Aliases are taken longest first across all
 *  themes, and each stretch of text counts once.
 */

::requires "FactGuard.cls"
::requires "SleeperHoldContext.cls"

/* ------------------------------------------------------------------ */
::class ShThemeRegister public
::constant module_version "0.3"
::constant module_lastChanged "2026-12-05"
::attribute dbPath get
::attribute loaded get        /* theme ids loaded into this session's context */
::attribute active get        /* the theme in hand: last one matched */
::attribute order get         /* theme ids in id order */

::constant THRESHOLD 2

::method init
  expose dbPath logging hasher session themes order loaded active aliasIndex
  use strict arg dbPath, logging, hasher
  session = .nil
  themes = .table~new
  order = .array~new
  loaded = .set~new
  active = .nil
  aliasIndex = .array~new

::method open
  /* shared: an open Rexx/SQL session on the same file (the fact registry's) */
  expose dbPath logging session owned
  use strict arg shared = .nil
  log = logging~loggerFor(self, "OPEN")
  owned = shared == .nil
  if owned then session = .RexxSqlSqliteSession~open(dbPath)
  else session = shared
  ddl = .array~new
  ddl~append("CREATE TABLE IF NOT EXISTS theme (id TEXT PRIMARY KEY, name TEXT, status TEXT, facts TEXT, touched TEXT, hash TEXT)")
  ddl~append("CREATE TABLE IF NOT EXISTS theme_alias (theme TEXT, alias TEXT, weight INTEGER, PRIMARY KEY (theme, alias))")
  ddl~append("CREATE TABLE IF NOT EXISTS theme_artefact (theme TEXT, id TEXT, location TEXT, sha256 TEXT, state TEXT, names TEXT, PRIMARY KEY (theme, id))")
  ddl~append("CREATE TABLE IF NOT EXISTS theme_decision (theme TEXT, id TEXT, decided_by TEXT, datum TEXT, text TEXT, requires TEXT, PRIMARY KEY (theme, id))")
  ddl~append("CREATE TABLE IF NOT EXISTS theme_commitment (theme TEXT, id TEXT, owner TEXT, state TEXT, made TEXT, text TEXT, PRIMARY KEY (theme, id))")
  ddl~append("CREATE INDEX IF NOT EXISTS theme_alias_alias ON theme_alias(alias)")
  do statement over ddl
    r = session~execute(statement)
    if r~status = "ERROR" then raise syntax 88.900 array("ShThemeRegister DDL failed:" r~message)
  end
  self~readAll
  log~log(.Log~INFO, "opened" dbPath "(Rexx/SQL SQLite):" self~order~items "theme(s) on file")
  return self

::method close
  expose session owned
  if session <> .nil & owned then session~close
  session = .nil
  return .true

::method theme
  expose themes
  use strict arg id
  return themes[id]

/* ---- storage ------------------------------------------------------ */

::method bind class
  use strict arg value
  return .array~of("TEXT", value)

::method exec private
  expose session
  use strict arg sql, values = (.array~new)
  binds = .array~new
  do v over values
    binds~append(.ShThemeRegister~bind(v))
  end
  r = session~executeBound(sql, binds)
  if r~status = "ERROR" then raise syntax 88.900 array("ShThemeRegister:" r~message "in" sql)
  return r

/* Canonical text of a theme slot, for its hash. Field order is fixed. */
::method canonical
  use strict arg t
  out = t~ID || "|" || t~NAME || "|" || t~STATUS || "|" || t~FACTS
  do a over t~ALIASES
    out = out || "|alias:" || a~ALIAS || "=" || a~WEIGHT
  end
  do a over t~ARTEFACTS
    out = out || "|artefact:" || a~ID || "," || a~LOCATION || "," || a~SHA256 || "," || a~STATE
  end
  do d over t~DECISIONS
    out = out || "|decision:" || d~ID || "," || d~BY || "," || d~DATUM || "," || d~TEXT
  end
  do c over t~COMMITMENTS
    out = out || "|commitment:" || c~ID || "," || c~OWNER || "," || c~STATE || "," || c~TEXT
  end
  return out

/* Write a whole theme slot, replacing what was there. */
::method store
  expose logging hasher themes order
  use strict arg t
  log = logging~loggerFor(self, "STORE")
  id = t~ID
  t~HASH = hasher~digest(self~canonical(t))
  self~exec("DELETE FROM theme_alias WHERE theme = ?", .array~of(id))
  self~exec("DELETE FROM theme_artefact WHERE theme = ?", .array~of(id))
  self~exec("DELETE FROM theme_decision WHERE theme = ?", .array~of(id))
  self~exec("DELETE FROM theme_commitment WHERE theme = ?", .array~of(id))
  self~exec("INSERT OR REPLACE INTO theme (id, name, status, facts, touched, hash) VALUES (?,?,?,?,?,?)", .array~of(id, t~NAME, t~STATUS, t~FACTS, t~TOUCHED, t~HASH))
  do a over t~ALIASES
    self~exec("INSERT OR REPLACE INTO theme_alias (theme, alias, weight) VALUES (?,?,?)", .array~of(id, a~ALIAS, a~WEIGHT))
  end
  do a over t~ARTEFACTS
    self~exec("INSERT INTO theme_artefact (theme, id, location, sha256, state, names) VALUES (?,?,?,?,?,?)", .array~of(id, a~ID, a~LOCATION, a~SHA256, a~STATE, a~NAMES~makeString("L", " & ")))
  end
  do d over t~DECISIONS
    self~exec("INSERT INTO theme_decision (theme, id, decided_by, datum, text, requires) VALUES (?,?,?,?,?,?)", .array~of(id, d~ID, d~BY, d~DATUM, d~TEXT, d~REQUIRES~makeString("L", " & ")))
  end
  do c over t~COMMITMENTS
    self~exec("INSERT INTO theme_commitment (theme, id, owner, state, made, text) VALUES (?,?,?,?,?,?)", .array~of(id, c~ID, c~OWNER, c~STATE, c~MADE, c~TEXT))
  end
  if \themes~hasIndex(id) then do
    order~append(id)
    order = self~sortIds(order)
  end
  themes[id] = t
  self~buildAliasIndex
  log~log(.Log~INFO, id t~NAME "stored:" t~ALIASES~items "aliases," t~ARTEFACTS~items "artefacts," t~DECISIONS~items "decisions," t~COMMITMENTS~items "commitments; hash" t~HASH~left(12) "via" hasher~provider)
  return t~HASH

::method sortIds
  use strict arg ids
  return ids~sortWith(.ShIdComparator~new)

::method split class
  /* "a & b & c" -> array of lowered, stripped, non-empty parts */
  use strict arg text
  out = .array~new
  do p over text~makeArray("&")
    if p~strip <> "" then out~append(p~strip~lower)
  end
  return out

::method newTheme class
  use strict arg id
  t = .directory~new
  t~ID = id
  t~NAME = ""
  t~STATUS = "open"
  t~FACTS = ""
  t~TOUCHED = ""
  t~HASH = ""
  t~ALIASES = .array~new
  t~ARTEFACTS = .array~new
  t~DECISIONS = .array~new
  t~COMMITMENTS = .array~new
  return t

::method aliasEntry class
  /* "sleeperhold=2" or "fact guard" -> directory ALIAS WEIGHT */
  use strict arg text
  parse var text phrase "=" weight
  a = .directory~new
  a~ALIAS = .ShThemeRegister~normal(phrase)~strip
  if datatype(weight~strip, "W") then a~WEIGHT = weight~strip + 0
  else a~WEIGHT = a~ALIAS~words
  return a

::method artefactEntry class
  use strict arg id, location, sha256, state, names
  a = .directory~new
  a~ID = id
  a~LOCATION = location
  a~SHA256 = sha256~lower
  a~STATE = state
  a~NAMES = .ShThemeRegister~split(names)
  return a

::method decisionEntry class
  use strict arg id, by, datum, text, requires
  d = .directory~new
  d~ID = id
  d~BY = by
  d~DATUM = datum
  d~TEXT = text
  d~REQUIRES = .ShThemeRegister~split(requires)
  return d

::method commitmentEntry class
  use strict arg id, owner, state, made, text
  c = .directory~new
  c~ID = id
  c~OWNER = owner
  c~STATE = state~lower
  c~MADE = made
  c~TEXT = text
  return c

/* themes.src: one theme per paragraph; ALIAS, ARTEFACT, DECISION and
   COMMITMENT may repeat. Fields of ARTEFACT, DECISION, COMMITMENT are
   separated by "|"; lists inside a field by "&".                      */
::method loadSeed
  use strict arg file
  if \.File~new(file)~exists then return 0
  count = 0
  t = .nil
  lines = .stream~new(file)~arrayIn
  lines~append("")
  do line over lines
    if line~strip = "" | line~strip~left(1) = "#" then do
      if t \== .nil then do
        self~store(t)
        count = count + 1
      end
      t = .nil
      iterate
    end
    parse var line key ":" val
    key = key~strip~upper
    val = val~strip
    if key = "THEME" then do
      t = .ShThemeRegister~newTheme(val)
      iterate
    end
    if t == .nil then iterate
    select
      when key = "NAME" then t~NAME = val
      when key = "STATUS" then t~STATUS = val~lower
      when key = "FACTS" then t~FACTS = val
      when key = "TOUCHED" then t~TOUCHED = val
      when key = "ALIAS" then t~ALIASES~append(.ShThemeRegister~aliasEntry(val))
      when key = "ARTEFACT" then do
        parse var val id "|" location "|" sha "|" state "|" names
        t~ARTEFACTS~append(.ShThemeRegister~artefactEntry(id~strip, location~strip, sha~strip, state~strip, names))
      end
      when key = "DECISION" then do
        parse var val id "|" by "|" datum "|" text "|" requires
        t~DECISIONS~append(.ShThemeRegister~decisionEntry(id~strip, by~strip, datum~strip, text~strip, requires))
      end
      when key = "COMMITMENT" then do
        parse var val id "|" owner "|" state "|" made "|" text
        t~COMMITMENTS~append(.ShThemeRegister~commitmentEntry(id~strip, owner~strip, state~strip, made~strip, text~strip))
      end
      otherwise nop
    end
  end
  call stream file, "C", "CLOSE"
  return count

/* Rebuild the cache from the database: a later session sees what an
   earlier one stored.                                                 */
::method readAll
  expose themes order
  themes = .table~new
  ids = .array~new
  r = self~exec("SELECT id, name, status, facts, touched, hash FROM theme")
  do row over r~rows
    t = .ShThemeRegister~newTheme(row["ID"])
    t~NAME = row["NAME"]
    t~STATUS = row["STATUS"]
    t~FACTS = row["FACTS"]
    t~TOUCHED = row["TOUCHED"]
    t~HASH = row["HASH"]
    themes[t~ID] = t
    ids~append(t~ID)
  end
  r = self~exec("SELECT theme, alias, weight FROM theme_alias")
  do row over r~rows
    a = .directory~new
    a~ALIAS = row["ALIAS"]
    a~WEIGHT = row["WEIGHT"] + 0
    themes[row["THEME"]]~ALIASES~append(a)
  end
  r = self~exec("SELECT theme, id, location, sha256, state, names FROM theme_artefact ORDER BY id")
  do row over r~rows
    themes[row["THEME"]]~ARTEFACTS~append(.ShThemeRegister~artefactEntry(row["ID"], row["LOCATION"], row["SHA256"], row["STATE"], row["NAMES"]))
  end
  r = self~exec("SELECT theme, id, decided_by, datum, text, requires FROM theme_decision ORDER BY id")
  do row over r~rows
    themes[row["THEME"]]~DECISIONS~append(.ShThemeRegister~decisionEntry(row["ID"], row["DECIDED_BY"], row["DATUM"], row["TEXT"], row["REQUIRES"]))
  end
  r = self~exec("SELECT theme, id, owner, state, made, text FROM theme_commitment ORDER BY id")
  do row over r~rows
    themes[row["THEME"]]~COMMITMENTS~append(.ShThemeRegister~commitmentEntry(row["ID"], row["OWNER"], row["STATE"], row["MADE"], row["TEXT"]))
  end
  order = self~sortIds(ids)
  self~buildAliasIndex
  return order~items

/* Add one entry to an existing theme (the MCP slot.store route). */
::method add
  expose themes
  use strict arg themeId, kind, entry
  t = themes[themeId]
  if t == .nil then raise syntax 88.900 array("no theme" themeId)
  select
    when kind~upper = "ALIAS" then t~ALIASES~append(entry)
    when kind~upper = "ARTEFACT" then t~ARTEFACTS~append(entry)
    when kind~upper = "DECISION" then t~DECISIONS~append(entry)
    when kind~upper = "COMMITMENT" then t~COMMITMENTS~append(entry)
    otherwise raise syntax 88.900 array("unknown slot entry kind" kind)
  end
  return self~store(t)

::method setCommitment
  expose themes
  use strict arg themeId, commitmentId, state
  t = themes[themeId]
  if t == .nil then return .false
  do c over t~COMMITMENTS
    if c~ID = commitmentId then do
      c~STATE = state~lower
      self~store(t)
      return .true
    end
  end
  return .false

/* ---- matching ----------------------------------------------------- */

::method normal class
  use strict arg text
  return .FactClaimScanner~normalise(text)~lower~translate(" ", "09"x)

::method buildAliasIndex private
  /* every alias of every theme, longest first */
  expose themes aliasIndex
  all = .array~new
  do id over themes~allIndexes
    do a over themes[id]~ALIASES
      e = .directory~new
      e~THEME = id
      e~ALIAS = a~ALIAS
      e~WEIGHT = a~WEIGHT
      all~append(e)
    end
  end
  aliasIndex = all~sortWith(.ShAliasLengthComparator~new)

::method findAll class
  /* positions of phrase in lowered text, on word boundaries */
  use strict arg lowered, phrase
  found = .array~new
  letters = "abcdefghijklmnopqrstuvwxyz0123456789_"
  start = 1
  do forever
    pos = lowered~pos(phrase, start)
    if pos = 0 then leave
    before = " "
    if pos > 1 then before = lowered~subchar(pos - 1)
    afterPos = pos + phrase~length
    after = " "
    if afterPos <= lowered~length then after = lowered~subchar(afterPos)
    if before~verify(letters) <> 0 & after~verify(letters) <> 0 then found~append(pos)
    start = pos + 1
  end
  return found

::method has class
  use strict arg lowered, phrase
  return .ShThemeRegister~findAll(lowered, phrase)~items > 0

::method weigh
  /* table: theme id -> alias weight found in the text */
  expose aliasIndex
  use strict arg text
  masked = .ShThemeRegister~normal(text)
  weights = .table~new
  do e over aliasIndex
    hits = .ShThemeRegister~findAll(masked, e~ALIAS)
    if hits~items = 0 then iterate
    do pos over hits
      masked = masked~overlay(" "~copies(e~ALIAS~length), pos)
    end
    w = 0
    if weights~hasIndex(e~THEME) then w = weights[e~THEME]
    weights[e~THEME] = w + e~WEIGHT * hits~items
  end
  return weights

::method matching
  /* theme ids whose weight reaches the threshold, in id order */
  use strict arg text
  weights = self~weigh(text)
  out = .array~new
  do id over self~order
    if weights~hasIndex(id) then if weights[id] >= self~THRESHOLD then out~append(id)
  end
  return out

::method openCommitments
  expose themes
  use strict arg id
  out = .array~new
  do c over themes[id]~COMMITMENTS
    if c~STATE = "open" then out~append(c)
  end
  return out

::method ids class
  use strict arg items
  if items~items = 0 then return "none"
  out = ""
  do i over items
    out = out || "," || i~ID
  end
  return out~substr(2)

::method event class
  use strict arg kind, theme, detail = ""
  e = .directory~new
  e~KIND = kind
  e~THEME = theme
  e~DETAIL = detail
  e~LINE = (kind theme detail)~strip
  return e

::constant CUES "you were going to|you said you would|you said you'd|you promised|remind you|you offered to|as you offered|you owe me|where is the code"
::constant PROMISES "i'll|i will|want me to|shall i|i can write|i can build"
::constant BUILDS "add|adds|added|build|builds|built|building|implement|implements|implemented|introduce|introduces|introduced|extend|extends|extended|create|creates|created|write|writes|wrote|new class|new file|new package|new registry"

::method anyOf class
  use strict arg lowered, list
  do phrase over list~makeArray("|")
    if .ShThemeRegister~has(lowered, phrase) then return .true
  end
  return .false

::method beforeModel
  /* events for a user message, before the model sees it */
  expose themes loaded active logging
  use strict arg text
  log = logging~loggerFor(self, "BEFOREMODEL")
  events = .array~new
  weights = self~weigh(text)
  matched = self~matching(text)
  best = 0
  do id over matched
    if loaded~hasIndex(id) then events~append(.ShThemeRegister~event("MATCH", id))
    else do
      loaded~put(id)
      events~append(.ShThemeRegister~event("RELOAD", id, "artefacts=" || .ShThemeRegister~ids(themes[id]~ARTEFACTS) "commitments=" || .ShThemeRegister~ids(self~openCommitments(id))))
    end
    if weights[id] > best then do
      best = weights[id]
      active = id
    end
  end
  if .ShThemeRegister~anyOf(.ShThemeRegister~normal(text), self~CUES) then do
    scope = matched
    if scope~items = 0 & active \== .nil then scope = .array~of(active)
    do id over scope
      do c over self~openCommitments(id)
        events~append(.ShThemeRegister~event("COMMITMENT", id, c~ID))
      end
    end
  end
  do e over events
    log~log(.Log~INFO, e~LINE)
  end
  if events~items = 0 then log~log(.Log~INFO, "no theme named")
  return events

::method paragraphs class
  use strict arg text
  out = .array~new
  cur = ""
  do line over text~makeArray("0a"x)
    if line~strip = "" then do
      if cur~strip <> "" then out~append(cur)
      cur = ""
    end
    else cur = cur line
  end
  if cur~strip <> "" then out~append(cur)
  return out

::method afterModel
  /* events for a model reply */
  expose themes logging
  use strict arg text
  log = logging~loggerFor(self, "AFTERMODEL")
  whole = .ShThemeRegister~normal(text)
  built = .set~new
  promised = .set~new
  do p over .ShThemeRegister~paragraphs(text)
    lp = .ShThemeRegister~normal(p)
    isBuild = .ShThemeRegister~anyOf(lp, self~BUILDS)
    isPromise = .ShThemeRegister~anyOf(lp, self~PROMISES)
    if \isBuild & \isPromise then iterate
    do id over self~matching(p)
      if isBuild then built~put(id)
      if isPromise then promised~put(id)
    end
  end
  events = .array~new
  do id over self~order
    t = themes[id]
    if built~hasIndex(id) then do
      do a over t~ARTEFACTS
        named = .false
        do n over a~NAMES
          if .ShThemeRegister~has(whole, n) then named = .true
        end
        if \named then events~append(.ShThemeRegister~event("DUPLICATE", id, a~ID))
      end
      do d over t~DECISIONS
        missing = ""
        do term over d~REQUIRES
          if \.ShThemeRegister~has(whole, term) then missing = missing || "," || term
        end
        if missing <> "" then events~append(.ShThemeRegister~event("CONTRADICTS-DECISION", id, d~ID "missing=" || missing~substr(2)))
      end
    end
    if promised~hasIndex(id) then events~append(.ShThemeRegister~event("COMMITMENT-CANDIDATE", id))
  end
  do e over events
    log~log(.Log~INFO, e~LINE)
  end
  if events~items = 0 then log~log(.Log~INFO, "no build or promise against a registered theme")
  return events

/* ---- blocks for the context builder -------------------------------- */

::method reloadLines
  expose themes
  use strict arg id
  t = themes[id]
  out = .array~new
  out~append("THEME" id || ":" t~NAME "(status" t~STATUS || ", last touched" t~TOUCHED || ", slot hash" t~HASH~left(12) || ")")
  do d over t~DECISIONS
    out~append("  Decision" d~ID "(" || d~BY || "," d~DATUM || "):" d~TEXT)
  end
  do a over t~ARTEFACTS
    out~append("  Artefact" a~ID || ":" a~LOCATION "sha256" a~SHA256~left(12) "(" || a~STATE || ")")
  end
  do c over self~openCommitments(id)
    out~append("  Open commitment" c~ID "(" || c~OWNER || ", made" c~MADE || "):" c~TEXT)
  end
  if t~FACTS <> "" then out~append("  Fact slots:" t~FACTS)
  if t~ARTEFACTS~items > 0 then out~append("  Before building anything in this theme, say whether you reuse, extend or supersede the artefacts above.")
  return out

::method indexLines
  /* the whole register, one line per theme: the cached slot index */
  expose themes
  out = .array~new
  do id over self~order
    t = themes[id]
    out~append(id t~STATUS || ":" t~NAME "| artefacts" t~ARTEFACTS~items "| open commitments" self~openCommitments(id)~items)
  end
  return out

::method systemItem
  /* the challenge text for a reply event */
  expose themes
  use strict arg e
  t = themes[e~THEME]
  select
    when e~KIND = "DUPLICATE" then do
      do a over t~ARTEFACTS
        if a~ID = e~DETAIL then return "This reply builds in theme" e~THEME "(" || t~NAME || "), which already holds artefact" a~ID || ":" a~LOCATION "sha256" a~SHA256~left(12) "(" || a~STATE || "). Say whether you reuse, extend or supersede it, before building."
      end
    end
    when e~KIND = "CONTRADICTS-DECISION" then do
      parse value e~DETAIL with did " missing=" missing
      do d over t~DECISIONS
        if d~ID = did then return "Decision" did "(" || d~BY || "," d~DATUM || "):" d~TEXT "Your build does not carry:" missing~changeStr(",", ", ") || ". Conform to the decision, or state the change for" d~BY "to decide."
      end
    end
    when e~KIND = "COMMITMENT-CANDIDATE" then return "You offered further work in theme" e~THEME "(" || t~NAME || "). It is recorded as a commitment when the user accepts."
    otherwise nop
  end
  return ""

/* ------------------------------------------------------------------ */
::class ShIdComparator public
/* TH2 before TH10: compare the letter prefix, then the number */
::method compare
  use strict arg a, b
  pa = a~strip("T", "0123456789")
  pb = b~strip("T", "0123456789")
  if pa <> pb then return pa~compareTo(pb)
  na = a~substr(pa~length + 1)
  nb = b~substr(pb~length + 1)
  if \datatype(na, "W") | \datatype(nb, "W") then return a~compareTo(b)
  return sign(na - nb)

::class ShAliasLengthComparator public
::method compare
  use strict arg a, b
  if a~ALIAS~length <> b~ALIAS~length then return sign(b~ALIAS~length - a~ALIAS~length)
  return a~ALIAS~compareTo(b~ALIAS)

/* ------------------------------------------------------------------ */
::class ShSlots public
/* One store for both kinds of slot: open, seed, close. The MCP service
   and the drivers use this.                                            */
::attribute registry get       /* FactRegistry: fact slots */
::attribute guard get          /* FactGuard over the registry */
::attribute themes get         /* ShThemeRegister: theme slots */
::attribute logging get
::attribute hasher get

::method init
  expose registry guard themes logging hasher
  use strict arg dbPath, logFile = "", echo = .true, bridge = ""
  logging = .ShSlotLogging~new(logFile, echo)
  hasher = .FactHasher~new(bridge)
  registry = .FactRegistry~new(dbPath, logging, hasher)~open
  themes = .ShThemeRegister~new(dbPath, logging, hasher)~open(registry~session)
  guard = .FactGuard~new(registry, logging)

::method seed
  /* fact slots, fact aliases and theme slots from a folder, when present */
  expose registry themes
  use strict arg folder
  n = .directory~new
  n~FACTS = 0
  n~ALIASES = 0
  n~THEMES = 0
  if .File~new(folder || "fact_slots.txt")~exists then n~FACTS = registry~loadSeed(folder || "fact_slots.txt")
  if .File~new(folder || "fact_aliases.txt")~exists then n~ALIASES = registry~loadAliases(folder || "fact_aliases.txt")
  if .File~new(folder || "themes.src")~exists then n~THEMES = themes~loadSeed(folder || "themes.src")
  return n

::method storeFact
  /* The one door for a new fact slot (the MCP slot.store route). Tom's
     schema fields, plus VIA: how the fact was checked. P1: a model's reply
     is testimony; VIA MODEL is refused, however confident the reply.
     Answers "" when stored, else the reason it was refused.             */
  expose registry
  use strict arg fact
  do k over .array~of("SLOT", "SUBJECT", "PREDICATE", "OBJECT", "TEXT", "REFERENCE", "DATUM", "GRADE", "SCOPE", "VIA")
    if \fact~hasIndex(k) then return "missing" k
    if fact[k]~strip = "" then return "missing" k
  end
  via = fact["VIA"]~upper
  if wordpos(via, "MODEL TESTIMONY CLAIM") > 0 then return "a model reply is testimony, not a fact (P1)"
  if wordpos(via, "TOOL SOURCE HUMAN") = 0 then return "VIA must be TOOL, SOURCE or HUMAN"
  g = fact["GRADE"]~upper
  if length(g) <> 2 | verify(g~left(1), "ABCDEF") > 0 | verify(g~right(1), "123456") > 0 then return "GRADE must be an Admiralty grade, A1 to F6"
  do k over .array~of("STATUS", "SUPERSEDES", "PROVIDER", "MODEL", "VERSION")
    if \fact~hasIndex(k) then fact[k] = ""
  end
  if fact["STATUS"] = "" then fact["STATUS"] = "verified"
  registry~register(fact)
  return ""

::method close
  expose registry themes logging
  themes~close
  registry~close
  logging~close
  return .true

/* ------------------------------------------------------------------ */
::class ShSlotLogging public subclass FactGuardLogging
/* The fact guard's oorexx_logging service, with rules for the theme
   register's logged methods added.                                     */
::method init
  use strict arg logFile = "", echo = .true
  self~init:super(logFile, echo)
  n = 0
  do name over .array~of("OPEN", "STORE", "BEFOREMODEL", "AFTERMODEL")
    n = n + 1
    rule = .LogRule~new("sh-theme-" || n, "sleeper-hold", "SHTHEMEREGISTER", name, .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("progress"), .nil)
    self~service~addRule(rule)
  end
