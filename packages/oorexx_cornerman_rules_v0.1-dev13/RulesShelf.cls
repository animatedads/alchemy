/* RulesShelf.cls -- what was compiled once. A release never changes, and most calls
 *  meet the same rules as the call before; to read 60 rules again took 40 ms each time.
 *  The key is always a digest of the whole content, never a name: so nothing has to be
 *  thrown away after a change, and two customers share a thing only when it is the same
 *  to the last character. What is kept is never changed by those who use it: what belongs
 *  to one request lives in RulesJudge.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
::options digits 34
::requires "RulesEndpoint.cls"
::requires "RulesMake.cls"
::requires "RulesBook.cls"
::requires "RulesSay.cls"

::class RulesShelf public
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-24"
::constant most 48
::constant room 4000000
::attribute on class            /* .false: compile each time, for the test that compares */
::attribute found class get
::attribute compiled class get
::method init class
  expose on found compiled kept order sizes
  on = .true; found = 0; compiled = 0; self~clear
::method clear class
  expose kept order sizes
  kept = .directory~new; order = .directory~new; sizes = .directory~new
  do k over .array~of("E", "M", "R"); kept[k] = .directory~new; order[k] = .queue~new; sizes[k] = 0; end

/* the endpoint of a text */
::method endpoint class
  expose on compiled
  use strict arg text
  /* the number of a release is the last thing in its text, and nobody who comes here reads it from
     the endpoint: a release is its draft with a number, and compiles nothing again */
  short = text; p = text~lastPos('"version":"'); if p > 0 then do; parse value text~substr(p + 11) with n '"' rest; if n~datatype("W") & rest == "}" then short = text~left(p + 10); end
  if on then do; key = .RulesBook~digest(short); e = self~take("E", key); if e \== .nil then return e; end
  e = .RulesEndpoint~new(.json~new~fromJson(text)); compiled = compiled + 1
  if on then if e~problems~items = 0 then self~put("E", key, e, text~length)
  return e

/* what RulesMake makes of a definition: an array of the maker and the text.
   The digest of an entry covers the entries before it and each revision */
::method make class
  expose on compiled
  use strict arg book, d, version, branch = ""
  key = ""; if on then key = self~keyOf(book, d, branch)
  if key \== "" then do; k = self~take("M", key); if k \== .nil then return .array~of(k, k~textOf(version)); end
  k = .RulesMake~new(book); t = k~run(d, version, branch); compiled = compiled + 1
  if key \== "" then if k~problems~items = 0 then self~put("M", key, k, t~length)
  return .array~of(k, t)
/* a record of the store, read and found sound. The key is the digest of its bytes as
   they are now: one that was altered is another one, and is looked at afresh.
   .nil when the digest in it is not the right one */
::method record class
  expose on
  use strict arg text, desk
  if on then do; key = .RulesBook~digest(text); x = self~take("R", key); if x \== .nil then return x; end
  x = .RulesSay~read(text); if \x~isA(.Directory) then return .nil
  if desk~seal(x) \== x["digest"] then return .nil
  if on then self~put("R", key, x, text~length)
  return x
/* "" when a group cannot be read: then the maker says why */
::method keyOf class private
  use strict arg book, d, branch
  /* what the maker does not look at does not count: an answer about data protection compiles nothing */
  short = d~copy; do k over .array~of("data", "gateway", "public"); short~remove(k); end
  t = .RulesSay~json(short); if \d["groups"]~isA(.Array) then return ""
  do g over d["groups"]
    b_ = ""; name = g; if g~isA(.Directory) then do; name = g["group"]; if g["branch"] \== .nil then b_ = g["branch"]~string; end
    if name == .nil then return ""
    name = name~string; if branch \== "" then do; w = book~group(name); if w == .nil then return ""; if w["branches"]~hasIndex(branch) then b_ = branch; end
    e = book~head(name, b_); if .RulesBook~isError(e) then return ""
    /* the branch as the maker will name it: main and no branch are the same */
    if b_ == "" then b_ = e["branch"]~string
    t = t || "0A"x || name || "0A"x || b_ || "0A"x || e["entry"]~string || "0A"x || e["digest"]
  end
  return .RulesBook~digest(t)

::method take class private
  expose kept order found
  use strict arg kind, key
  if \kept[kind]~hasIndex(key) then return .nil
  o = order[kind]; o~removeItem(key); o~append(key); found = found + 1
  return kept[kind][key][1]
::method put class private
  expose kept order sizes
  use strict arg kind, key, thing, size
  if size > self~room % 2 then return
  o = order[kind]
  do while o~items > 0
    if o~items < self~most & sizes[kind] + size <= self~room then leave
    k = o~pull; sizes[kind] = sizes[kind] - kept[kind][k][2]; kept[kind]~remove(k)
  end
  kept[kind][key] = .array~of(thing, size); o~append(key); sizes[kind] = sizes[kind] + size
/* how many, and how much text: for the test */
::method holds class
  expose order sizes
  use strict arg kind
  return .array~of(order[kind]~items, sizes[kind])
