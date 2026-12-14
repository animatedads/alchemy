/* CaptchaPolicy.cls -- how fiendish the games are, decided by policy on the
 * server.
 *
 * Architecture: Tom Dyer (14 Dec 2026: "Our game settings should be
 * designed so that users can decide by policy how fiendish they are, server
 * side."). Coding: Claude (Opus 5.5).
 *
 * A policy is a level (gentle, standard, fiendish) and optional overrides:
 *   "fiendish"   "gentle;cave.beam=30"   "standard;library=road cave;road.seconds=50"
 * Every setting has a floor and a ceiling; a value outside is clamped and
 * the clamp is reported (notes), so no policy can make a game unsolvable or
 * free. The page never chooses: the server reads the policy of the site the
 * challenge is for (sites.book), or the server's default.
 */

::options digits 20

::class CaptchaPolicy public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"
::attribute name get
::attribute notes get

/* key -> "min max standard gentle fiendish" (library: words, not numbers) */
::method table class
  t = .directory~new
  t["road.lanes"]       = "1 5 4 3 4"
  t["road.swamp"]       = "0 4 3 2 3"
  t["road.seconds"]     = "15 90 40 60 30"
  t["road.dashMax"]     = "0.02 0.3 0.10 0.14 0.07"
  t["road.dashMin"]     = "0.005 0.2 0.03 0.05 0.02"
  t["road.frameMax"]    = "0.02 0.5 0.15 0.25 0.08"
  t["road.chunkMs"]     = "250 2000 1000 1000 500"
  t["road.minSeconds"]  = "0 60 0 0 0"
  t["road.minSpreadMs"] = "0 70 0 0 30"
  t["guitar.minSpreadMs"] = "0 150 0 0 0"
  t["results.scores"]   = "0 1 0 1 0"
  t["frames.lookaheadMs"] = "250 2000 500 1000 250"
  t["guitar.beatMs"]    = "300 1000 500 700 400"
  t["guitar.cueMs"]     = "300 2000 1000 1500 700"
  t["guitar.passShare"] = "0.5 1 0.75 0.6 0.85"
  t["guitar.dwellMs"]   = "60 300 120 120 150"
  t["cave.seconds"]     = "8 40 15 20 15"
  t["cave.needSeconds"] = "1 30 6 4 9"
  t["cave.minLookMs"]   = "20 200 60 40 80"
  t["cave.torchSpeed"]  = "60 2000 240 320 180"
  t["cave.beam"]        = "12 32 24 28 20"
  t["cave.fishSpeed"]   = "0.3 3 1 0.8 1.3"
  t["cave.onRadius"]    = "6 30 16 20 12"
  t["wait.free"]        = "0 10 1 2 0"
  t["wait.seconds"]     = "0 600 10 5 20"
  t["wait.maxSeconds"]  = "0 3600 300 120 600"
  return t

::method levels class
  return "standard gentle fiendish"

::method libraryDefault class
  use strict arg level
  if level = "gentle" then return "road guitar cave"
  return "road guitar cave"

::method games class
  return "road guitar cave simon"

/* spec: "level[;key=value...]". Raises syntax 88.900 on an unknown level,
 * key or game, or a value that is not a number. */
::method init
  expose name values notes
  use strict arg spec = "standard"
  spec = spec~strip
  if spec = "" then spec = "standard"
  parts = spec~makeArray(";")
  name = parts[1]~strip~lower
  col = self~class~levels~wordpos(name)
  if col = 0 then raise syntax 88.900 array("unknown level" name || "; levels:" self~class~levels)
  values = .directory~new
  notes = .array~new
  table = self~class~table
  do key over table~allIndexes
    values[key] = table[key]~word(2 + col)
  end
  values["library"] = self~class~libraryDefault(name)
  do i = 2 to parts~items
    item = parts[i]~strip
    if item = "" then iterate
    parse var item key "=" value
    key = key~strip
    value = value~strip
    if key = "library" then do
      words = ""
      do w over value~space~makeArray(" ")
        w = w~lower
        if self~class~games~wordpos(w) = 0 then raise syntax 88.900 array("unknown game" w || "; games:" self~class~games)
        if words~wordpos(w) = 0 then words = (words w)~strip
      end
      if words = "" then raise syntax 88.900 array("the library needs at least one game")
      values["library"] = words
      iterate
    end
    if \table~hasIndex(key) then raise syntax 88.900 array("unknown setting" key)
    if \value~datatype("N") then raise syntax 88.900 array(key "needs a number, not" value)
    parse value table[key] with lo hi .
    if value < lo then do
      notes~append(key value "raised to" lo)
      value = lo
    end
    if value > hi then do
      notes~append(key value "lowered to" hi)
      value = hi
    end
    values[key] = value
  end
  /* settings that depend on each other */
  if values["road.dashMin"] > values["road.dashMax"] then do
    notes~append("road.dashMin lowered to road.dashMax")
    values["road.dashMin"] = values["road.dashMax"]
  end
  if values["cave.needSeconds"] > values["cave.seconds"] * 0.8 then do
    v = trunc(values["cave.seconds"] * 0.8, 1)
    notes~append("cave.needSeconds lowered to" v "(80% of the dive)")
    values["cave.needSeconds"] = v
  end
  if values["road.lanes"] + values["road.swamp"] = 0 then values["road.lanes"] = 1
  values["guitar.beatMs"] = max(300, (values["guitar.beatMs"] + 50) % 100 * 100)   /* whole ticks */
  if values["wait.maxSeconds"] < values["wait.seconds"] then values["wait.maxSeconds"] = values["wait.seconds"]

::method get
  expose values
  use strict arg key
  return values[key]

/* The policy written back as level plus the settings that differ from it. */
::method spec
  expose name values
  base = .CaptchaPolicy~new(name)
  out = name
  do key over values~allIndexes~sort
    if values[key] \= base~get(key) then out ||= ";" || key || "=" || values[key]
  end
  return out

/* Everything, for /captcha/policies and the operator. */
::method describe
  expose name values notes
  d = .directory~new
  d["level"] = name
  d["spec"] = self~spec
  s = .directory~new
  do key over values~allIndexes
    s[key] = values[key]
  end
  d["settings"] = s
  if notes~items > 0 then d["notes"] = notes
  return d
