/* CornermanHost.cls -- dev38: runs one plugin in an MI of its own, for the Cornerman core.
 * Architecture and decision: Tom Dyer (24 Dec 2026, 13:04: "it will need it's own mi").
 * Code: Claude (Opus 5.6), Cornerman chat, 2026-12-24.  Sealed expectations: tests/ownmi/expected.txt OH01-OH08.
 * Started by tools/cornerman_plugin_host.rex.
 *
 *  The host has no key but that of its one link, no plugins.book, no customer list and no door to the outside.  It is told
 *  the plugin's manifest hash by the operator; it loads the plugin with the core's own checks and guard, takes calls from the
 *  core, runs the plugin's method and sends the answer.  It believes the tenant that the core names, and nobody else can call.
 */

::class CmPluginHost public
::constant module_version "0.1-dev43"
::constant module_lastChanged "2026-12-27"
::constant KEEP_SECONDS 900
::constant KEEP_BYTES 33554432
::constant MAX_WAITING 256
::attribute problem get
::attribute wire get
::attribute registry get
::attribute runs get

::method init
  /* cfg: ID MANIFEST PLUGINS DIR ROOT KEY ZONE LISTEN TO, and if wanted ATONCE (1 to 16) */
  expose cfg problem registry sealer capabilities manifest logSink clock atOnce calls byTenant kept keptBytes order running stopping bell wire runs busyTenants
  use strict arg cfg, logSink, clock
  problem = ""
  running = 0
  runs = 0
  stopping = .false
  bell = .EventSemaphore~new
  calls = .array~new
  kept = .directory~new
  order = .queue~new
  keptBytes = 0
  busyTenants = .set~new
  wire = .nil
  do k over .array~of("ID", "MANIFEST", "PLUGINS", "DIR", "ROOT", "KEY", "ZONE", "LISTEN", "TO")
    if cfg[k] == .nil then problem = "the config has no" k~lower
    else if cfg[k] == "" then problem = "the config has no" k~lower
    if problem \== "" then return
  end
  if wordpos(cfg["ZONE"], "US UKEU") = 0 then problem = "zone must be US or UKEU"
  atOnce = 1
  if cfg["ATONCE"] \== .nil then atOnce = cfg["ATONCE"]
  if \datatype(atOnce, "W") then problem = "atonce must be 1 to 16"
  else if atOnce < 1 | atOnce > 16 then problem = "atonce must be 1 to 16"
  if problem \== "" then return
  registry = .CmPluginRegistry~new(cfg["ROOT"], clock, logSink)
  problem = registry~loadPinned(cfg["PLUGINS"], cfg["DIR"], cfg["ID"], cfg["MANIFEST"])
  if problem \== "" then return
  manifest = registry~manifestOf(cfg["ID"])
  ring = .CryptoMacKeyRing~new
  ring~addKey("attribution", .ShKeyVault~randomHex(16))
  sealer = .AlchemyMacSealer~new(ring)
  capabilities = .AlchemyCapabilityAuthority~new(ring)

::method open
  /* .true when the host takes calls */
  expose cfg wire problem atOnce logSink manifest
  key = .CmLinkKey~read(cfg["KEY"])
  if key == "" then do
    problem = "the key of the link is missing or not sound"
    return .false
  end
  wire = .CmWire~new("HOST." || cfg["ID"], "CORE", key, cfg["LISTEN"], cfg["TO"], self)
  key = ""
  if \wire~open then do
    problem = wire~lastError
    return .false
  end
  do atOnce
    self~start("work", .false)
  end
  if manifest~approvals~items > 0 then self~start("work", .true)      /* dev40 (YN11): the list never waits behind a tool */
  logSink~logLine("host: plugin" manifest~id manifest~version "takes calls on" cfg["LISTEN"] "at once" atOnce)
  return .true

::constant LAST_CALLS 10       /* seconds that a call which still runs is given */
::constant LAST_WORD 5         /* seconds for the plugin's own hostStopping */
::method stuck unguarded
  /* dev43 (HS02): .true when hostStopping did not end: its activity would keep this process alive */
  expose stuck
  if \var("STUCK") then return .false
  return stuck

::method lastWord unguarded
  /* dev43 (HS01): on an activity of its own; "" or the error */
  use strict arg cls, done
  signal on any name broken
  cls~hostStopping
  done~post
  return ""
broken:
  o = condition("O")
  done~post
  why = "no message"
  if o~message \== .nil then why = o~message~string
  return o~condition o~code || ":" why~left(200)~translate("?", "0a0d"x)

::method tellPlugin private unguarded
  expose registry manifest logSink stuck running told
  if var("TOLD") then return
  told = .true
  cls = registry~surfaceClass(manifest~id)
  if cls == .nil then return
  if \cls~hasMethod("HOSTSTOPPING") then return      /* HS03 */
  do self~LAST_CALLS * 20 while running > 0
    call SysSleep .05
  end
  done = .EventSemaphore~new
  m = self~start("lastWord", cls, done)
  if \done~wait(self~LAST_WORD) then do
    stuck = .true
    logSink~logLine("host: the plugin's hostStopping did not end in" self~LAST_WORD "seconds")
    return
  end
  why = m~result
  if why == "" then logSink~logLine("host: the plugin was told that the host stops")
  else logSink~logLine("host: the plugin's hostStopping failed:" why)

::method close unguarded
  expose stopping wire bell
  stopping = .true
  bell~post
  self~tellPlugin
  if wire \== .nil then wire~stop
  bell~post

/* ---- what the wire hands in ---- */
::method arrived
  expose calls kept bell cfg manifest logSink clock
  use strict arg c
  numeric digits 20
  why = self~refusal(c)
  if why \== "" then do
    logSink~logLine("host: a call was refused:" why)
    if c~isA(.directory) then if self~text(c, "id") \== "" then self~answer(c["id"], "REFUSED", why, "", .array~new)
    return
  end
  self~expire
  id = c["id"]
  digest = self~digestOf(c)
  if kept~hasIndex(id) then do      /* OH05 */
    k = kept[id]
    if k["digest"] \== digest then do
      logSink~logLine("host: a call was refused: ID_USED_TWICE")
      return self~answer(id, "REFUSED", "ID_USED_TWICE", "", .array~new)
    end
    if k["answer"] \== .nil then x = self~wire~post(k["answer"])
    return      /* it still runs: its one answer is enough */
  end
  if calls~items >= self~MAX_WAITING then return self~answer(id, "REFUSED", "BUSY", "", .array~new)
  k = .directory~new
  k["digest"] = digest
  k["answer"] = .nil
  k["at"] = .DateTime~new~fullDate
  k["bytes"] = 0
  kept[id] = k
  c["came"] = k["at"]
  calls~append(c)
  bell~post

::method notSent unguarded
  /* the answer stays kept: the core asks again if anybody still wants it */
  expose logSink
  use strict arg o, why
  logSink~logLine("host: an answer could not be handed over")

::method refusal private
  /* OH04: "" or why no plugin code runs for this */
  expose cfg manifest
  use strict arg c
  if \c~isA(.directory) then return "NOT_A_CALL"
  if self~text(c, "schema") \== "cornerman.plugin.call/1" then return "SCHEMA"
  id = self~text(c, "id")
  if id == "" | id~length > 64 | id~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789") > 0 then return "ID"
  if self~text(c, "plugin") \== manifest~id then return "PLUGIN"
  if self~text(c, "manifest") \== manifest~sha256 then return "MANIFEST"
  if self~text(c, "zone") \== cfg["ZONE"] then return "ZONE"
  if \.CmPluginStore~safeTenant(self~text(c, "tenant")) then return "TENANT"
  if self~text(c, "account") == "" then return "ACCOUNT"
  if \c["args"]~isA(.Array) then return "ARGS"
  do i = 1 to c["args"]~items
    v = c["args"][i]
    if v \== .nil then if \v~isA(.String) then return "ARGS"
  end
  if \c["limits"]~isA(.directory) then return "LIMITS"
  if \datatype(self~text(c, "seconds"), "W") then return "SECONDS"
  do t over manifest~everyCall
    if t["method"] == self~text(c, "method") & t["name"] == self~text(c, "tool") then return ""
  end
  return "TOOL"

::method text private
  use strict arg c, k
  v = c[k]
  if v == .nil then return ""
  if \v~isA(.String) then return ""
  return v~string

::method digestOf private
  use strict arg c
  t = c["tool"] || "0a"x || c["method"] || "0a"x || c["tenant"] || "0a"x || c["account"] || "0a"x || self~text(c, "requestId")
  do i = 1 to c["args"]~items
    v = c["args"][i]
    if v == .nil then t = t || "0a"x || "-"
    else t = t || "0a"x || v~length v
  end
  return .SHA256~new(t)~digest~lower

::method expire private
  expose kept keptBytes order
  numeric digits 20
  now = .DateTime~new~fullDate
  do while order~items > 0
    e = order~peek
    if (now - e[2]) / 1000000 < self~KEEP_SECONDS & keptBytes <= self~KEEP_BYTES then leave
    x = order~pull
    k = kept~remove(e[1])
    if k \== .nil then keptBytes = keptBytes - k["bytes"]
  end

/* ---- the work ---- */
::method next private
  /* OH08: the first call whose tenant has none running */
  expose calls busyTenants bell
  use strict arg lists
  do i = 1 to calls~items
    c = calls[i]
    if self~isList(c) \= lists then iterate
    if lists then do
      calls~delete(i)
      return c
    end
    if busyTenants~hasIndex(c["tenant"]) then iterate
    calls~delete(i)
    busyTenants~put(c["tenant"])
    return c
  end
  if \lists then bell~reset
  return .nil

::method isList private
  expose manifest
  use strict arg c
  if manifest~approvals~items = 0 then return .false
  return c["tool"] == manifest~approvals[1]["name"]

::method done private
  expose busyTenants bell kept keptBytes order runs
  use strict arg c, a
  numeric digits 20
  if \self~isList(c) then busyTenants~remove(c["tenant"])
  runs = runs + 1
  k = kept[c["id"]]
  if k \== .nil then do
    k["answer"] = a
    k["at"] = .DateTime~new~fullDate
    k["bytes"] = a["value"]~length + 500
    keptBytes = keptBytes + k["bytes"]
    order~queue(.array~of(c["id"], k["at"]))
  end
  bell~post
  x = self~wire~post(a)

::method work unguarded
  expose stopping bell logSink
  use strict arg lists
  do while \stopping
    c = self~next(lists)
    if c == .nil then do
      if lists then x = .EventSemaphore~new~wait(.1)      /* its own small wait: the bell belongs to the others */
      else x = bell~wait(.5)
      iterate
    end
    self~counting(1)
    a = self~run(c)
    self~done(c, a)
    self~counting(-1)
  end

::method counting private
  expose running
  use strict arg n
  running = running + n

::method run private unguarded
  /* one method of the plugin */
  expose registry manifest sealer capabilities logSink runs
  use strict arg c
  numeric digits 20
  if (.DateTime~new~fullDate - c["came"]) / 1000000 > c["seconds"] then return self~made(c["id"], "REFUSED", "TOO_LATE", "", .array~new)
  acc = .directory~new
  acc["TENANT"] = c["tenant"]
  acc["ACCOUNT"] = c["account"]
  rid = c["requestId"]
  signal on any name broken
  registry~beginFacts(rid)
  registry~setLimits(manifest~id, c["tenant"], c["limits"])
  surface = registry~surfaceClass(manifest~id)~new(sealer, capabilities, .CmPluginBinding~new(registry, manifest, acc))
  r = surface~sendWith(c["method"], c["args"])
  facts = registry~takeFacts(rid)
  signal off any
  if \r~isA(.directory) then return self~failure(c, "INTERNAL", "ANSWER_REFUSED no result")
  if r["ok"] \== .true then return self~failure(c, r["code"], r["detail"])
  v = r["value"]
  text = ""
  if v \== .nil then if v~isA(.MapCollection) then if v["cornerman/json"] \== .nil then text = v["cornerman/json"]
  if text == "" then return self~failure(c, "INTERNAL", "ANSWER_REFUSED not made with ok")
  ms = .array~new
  do f over facts      /* by the manifest's own names: the core makes the fact's name itself */
    do n over manifest~meters
      if .CmPluginRegistry~factName(manifest~id, n) == f[1] then ms~append(.array~of(n, f[2]~string))
    end
  end
  return self~made(c["id"], "OK", "OK", text, ms)
broken:
  signal off any
  o = condition("O")
  x = registry~takeFacts(rid)
  where = ""
  if o~position \== .nil then where = "line" o~position
  logSink~logLine("host: plugin" manifest~id "tool" c["tool"] "ended with an error" o~code where || ":" o~message~string~left(200)~translate("?", "0a0d"x))
  return self~failure(c, "INTERNAL", "the plugin ended with an error")

::method failure private unguarded
  use strict arg c, code, detail
  a = self~made(c["id"], "FAILED", code~string, "", .array~new)
  if detail \== .nil then a["detail"] = detail~string
  return a

::method made private unguarded
  use strict arg id, state, code, value, meters
  a = .directory~new
  a["schema"] = "cornerman.plugin.answer/1"
  a["id"] = id
  a["state"] = state
  a["code"] = code
  a["detail"] = ""
  a["value"] = value
  a["meters"] = meters
  return a

::method answer private
  use strict arg id, state, code, value, meters
  return self~wire~post(self~made(id, state, code, value, meters))

::requires "CornermanRemote.cls"
::requires "SleeperHoldVault.cls"       /* the one source of random bytes (ES07) */
