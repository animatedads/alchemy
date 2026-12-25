/* CornermanRemote.cls -- dev38: the core's side of plugins in their own MI (placement OWN_MI).
 * Architecture and decision: Tom Dyer (24 Dec 2026, 13:04: "it will need it's own mi").
 * Code: Claude (Opus 5.6), Cornerman chat, 2026-12-24.  Sealed expectations: tests/ownmi/expected.txt OM01-OM11.
 *
 *  The core loads none of such a plugin's code.  Its surface is CmRemoteSurface: each method hands the checked values to the
 *  plugin's host in the other MI and answers what comes back.  All plugin work of the core runs on one activity, so the call
 *  is made in passes, as a question to an LLM is (CornermanAsk.cls): the first pass sends it, the listener's worker waits
 *  outside every lock, the second pass has the answer.
 *
 *  CmPluginLinks   the operator's file: where each plugin's MI is, and the limits
 *  CmRemoteDesk    the links of this node; the owner's activity settles what came back
 *  CmRemoteSink    what a wire hands in, until the owner's activity takes it
 */

/* ------------------------------------------------------------------ */
::class CmPluginLinks public
/* LINK id=bench to=10.209.4.2:7461 listen=10.209.3.2:7462 [seconds=60]
   LIMIT id=bench [tenant=T...] steps=200000 bytes=65536                  */
::constant module_version "0.1-dev38"
::constant module_lastChanged "2026-12-24"
::attribute problem get
::method init
  expose links limits problem
  use strict arg file
  links = .directory~new
  limits = .directory~new
  problem = ""
  if file == "" then return
  if \.File~new(file)~exists then return
  s = .stream~new(file)
  lines = s~arrayIn
  s~close
  do i = 1 to lines~items while problem == ""
    l = lines[i]~strip
    if l == "" | l~left(1) == "#" then iterate
    f = .directory~new
    do w over l~subword(2)~space~makeArray(" ")
      parse var w k "=" v
      if k == "" | v == "" | f~hasIndex(k) then problem = "line" i || ": a field is not NAME=VALUE, or it is there twice:" w~left(40)
      f[k] = v
    end
    if problem \== "" then leave
    id = f~remove("id")
    if id == .nil then id = ""
    if \.CmPluginManifest~goodId(id) then problem = "line" i || ": id is missing or not a plugin id"
    else select
      when l~word(1) == "LINK" then problem = self~link(i, id, f)
      when l~word(1) == "LIMIT" then problem = self~limit(i, id, f)
      otherwise problem = "line" i || ": must start with LINK or LIMIT"
    end
  end

::method link private
  expose links
  use strict arg i, id, f
  if links~hasIndex(id) then return "line" i || ": a second LINK for" id
  do k over f~allIndexes
    if wordpos(k, "to listen seconds") = 0 then return "line" i || ": a LINK has to, listen and seconds, not" k~left(20)
  end
  do k over .array~of("to", "listen")
    if \f~hasIndex(k) then return "line" i || ": a LINK needs" k "=IP:PORT"
    if \self~place(f[k]) then return "line" i || ":" k "must be an IPv4 address and a port"
  end
  if \f~hasIndex("seconds") then f["seconds"] = 60
  if \datatype(f["seconds"], "W") then return "line" i || ": seconds must be 5 to 300"
  if f["seconds"] < 5 | f["seconds"] > 300 then return "line" i || ": seconds must be 5 to 300"
  links[id] = f
  return ""

::method limit private
  expose limits
  use strict arg i, id, f
  tenant = f~remove("tenant")
  if tenant == .nil then tenant = "*"
  key = id tenant
  if limits~hasIndex(key) then return "line" i || ": a second LIMIT for" key
  do k over f~allIndexes
    if k~verify("abcdefghijklmnopqrstuvwxyz_") > 0 then return "line" i || ": a limit's name is lower-case letters:" k~left(20)
    if \datatype(f[k], "W") then return "line" i || ": a limit is a whole number:" k~left(20)
    if f[k] < 0 then return "line" i || ": a limit is not below 0:" k~left(20)
  end
  limits[key] = f
  return ""

::method place private
  use strict arg v
  parse var v ip ":" port
  parts = ip~makeArray(".")
  if parts~items \= 4 | ip~verify("0123456789.") > 0 then return .false
  do p over parts
    if p == "" | p~length > 3 then return .false
    if p > 255 then return .false
  end
  if \datatype(port, "W") then return .false
  return port >= 1 & port <= 65535

::method linkOf
  expose links
  use strict arg id
  return links[id]

::method limitsOf
  /* the tenant's own numbers before the general ones; a new directory */
  expose limits
  use strict arg id, tenant
  out = .directory~new
  do key over .array~of(id "*", id tenant)
    if limits~hasIndex(key) then do k over limits[key]~allIndexes
      out[k] = limits[key][k]
    end
  end
  return out

/* ------------------------------------------------------------------ */
::class CmRemoteSink public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2026-12-24"
::method init
  expose came
  came = .queue~new
::method arrived
  expose came
  use strict arg o
  if came~items < 1024 then came~queue(.array~of("ANSWER", o))
::method notSent
  expose came
  use strict arg o, why
  came~queue(.array~of("NOTSENT", o))
::method collect
  expose came
  if came~items = 0 then return .nil
  return came~pull

/* ------------------------------------------------------------------ */
::class CmRemoteDesk public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2026-12-24"
::constant MAX_OPEN 64
::attribute links get
::attribute zone
::method init
  expose links secrets logSink wires sinks open zone running
  use strict arg links, secrets, logSink
  wires = .directory~new
  sinks = .directory~new
  open = .directory~new
  zone = ""
  running = .false

::method problemOf
  /* OM03: "" when this node can reach the plugin's MI, else why not; the key itself is never named */
  expose links secrets
  use strict arg id
  if links~problem \== "" then return "the file of plugin links is not sound:" links~problem
  if links~linkOf(id) == .nil then return "this node has no link to the plugin's own MI"
  if .CmLinkKey~read(secrets || .File~separator || "link-" || id || ".key") == "" then return "the key of the link is missing or not sound"
  return ""

::method openLinks
  /* the listener is up: from now on calls can leave.  ids: the plugins that are placed so */
  expose links secrets wires sinks logSink running
  use strict arg ids
  running = .true
  do id over ids
    if wires~hasIndex(id) then iterate
    if self~problemOf(id) \== "" then iterate
    l = links~linkOf(id)
    sinks[id] = .CmRemoteSink~new
    w = .CmWire~new("CORE", "HOST." || id, .CmLinkKey~read(secrets || .File~separator || "link-" || id || ".key"), l["listen"], l["to"], sinks[id])
    if w~open then do
      wires[id] = w
      logSink~logLine("plugins:" id "link open, listening on" l["listen"] "for" l["to"])
    end
    else logSink~logLine("plugins:" id "link NOT open:" w~lastError)
  end

::method closeLinks
  expose wires running
  running = .false
  do id over wires~allIndexes
    wires[id]~stop
  end
  wires~empty

::method send
  /* one call; d: the desk's note of it.  "" or why it cannot go */
  expose links wires open zone logSink
  use strict arg m, tool, method, tenant, account, requestId, values, d
  numeric digits 20
  id = m~id
  if \wires~hasIndex(id) then return "the plugin's own MI is not connected"
  n = 0
  do k over open~allIndexes
    if k~word(1) == id then n = n + 1
  end
  if n >= self~MAX_OPEN then return "too many calls to this plugin wait"
  c = .directory~new
  c["schema"] = "cornerman.plugin.call/1"
  c["id"] = d["id"]
  c["plugin"] = id
  c["version"] = m~version
  c["manifest"] = m~sha256
  c["tool"] = tool
  c["method"] = method
  c["zone"] = zone
  c["tenant"] = tenant
  c["account"] = account
  c["requestId"] = requestId
  c["args"] = values
  c["limits"] = links~limitsOf(id, tenant)
  c["seconds"] = links~linkOf(id)["seconds"]
  d["t0"] = .DateTime~new~fullDate
  open[id d["id"]] = d
  x = wires[id]~post(c)
  return ""

::method surfaceFor
  use strict arg m
  return .CmRemoteSurface~made(m)

::method seconds
  expose links
  use strict arg id
  l = links~linkOf(id)
  if l == .nil then return 60
  return l["seconds"]

::method settle
  /* the owner's activity: take what came in; answers how many calls ended */
  expose sinks open logSink
  numeric digits 20
  n = 0
  do id over sinks~allIndexes
    do forever
      e = sinks[id]~collect
      if e == .nil then leave
      cid = self~textAt(e[2], "id")
      d = open~remove(id cid)
      if d == .nil then do
        /* OM10: unknown, repeated, too old, or of another plugin */
        if e[1] == "ANSWER" then logSink~logLine("plugins:" id "an answer that no call waits for is dropped:" cid~left(12)~translate(copies("?", 256)))
        iterate
      end
      n = n + 1
      if e[1] == "NOTSENT" then x = self~close(d, "NONE", "the plugin's own MI does not answer")
      else self~take(id, d, e[2])
    end
  end
  /* a call without an answer is forgotten after an hour; its caller has long been told */
  now = .DateTime~new~fullDate
  do k over open~allIndexes
    if (now - open[k]["t0"]) / 1000000 > 3600 then open~remove(k)
  end
  return n

::method textAt private
  use strict arg o, k
  if \o~isA(.directory) then return ""
  v = o[k]
  if v == .nil then return ""
  if \v~isA(.String) then return ""
  return v~string

::method take private
  /* OM08: nothing of an answer is used before its shape is right */
  expose logSink
  use strict arg id, d, a
  why = ""
  state = self~textAt(a, "state")
  if self~textAt(a, "schema") \== "cornerman.plugin.answer/1" then why = "schema"
  else if wordpos(state, "OK FAILED REFUSED") = 0 then why = "state"
  meters = .array~new
  if why == "" then if state == "OK" then do
    ms = a["meters"]
    if ms == .nil then ms = .array~new
    if \ms~isA(.Array) then why = "meters"
    else if ms~items > 64 then why = "meters"
    else do x over ms while why == ""
      if \x~isA(.Array) then why = "meters"
      else if x~items \= 2 then why = "meters"
      else if \x[1]~isA(.String) | \x[2]~isA(.String) then why = "meters"
      else if \datatype(x[2], "W") then why = "meters"
      else meters~append(.array~of(x[1]~string, x[2] + 0))
    end
  end
  value = self~textAt(a, "value")
  if why == "" then if state == "OK" then if value == "" | value~length > .CmPluginAnswer~LIMIT then why = "value"
  if why \== "" then do
    logSink~logLine("plugins:" id "an answer was not in order:" why)
    d["ok"] = .false
    d["code"] = "INTERNAL"
    d["text"] = "ANSWER_REFUSED" why
    return self~close(d, "ANSWERED", "")
  end
  if state == "OK" then do
    d["ok"] = .true
    d["value"] = value
    d["meters"] = meters
    return self~close(d, "ANSWERED", "")
  end
  if state == "REFUSED" then logSink~logLine("plugins:" id "the host refused a call:" self~textAt(a, "code")~left(40))
  d["ok"] = .false
  d["code"] = self~textAt(a, "code")~left(64)~strip
  if d["code"] == "" then d["code"] = "INTERNAL"
  if state == "REFUSED" then d["code"] = "PLUGIN_UNAVAILABLE"
  d["text"] = self~textAt(a, "detail")~left(2000)~strip
  if \.CmJson~utf8(d["code"]) | \.CmJson~utf8(d["text"]) then do
    d["code"] = "INTERNAL"
    d["text"] = ""
  end
  return self~close(d, "ANSWERED", "")

::method close private
  use strict arg d, state, detail
  d["state"] = state
  d["detail"] = detail
  d["flag"]~finish
  return .true

/* ------------------------------------------------------------------ */
::class CmLinkKey public
/* secrets/link-ID.key: 64 hex digits, made by the operator; the same file on both sides */
::constant module_version "0.1-dev38"
::constant module_lastChanged "2026-12-24"
::method read class
  use strict arg file
  if \.File~new(file)~exists then return ""
  s = .stream~new(file)
  k = s~lineIn~strip~lower
  s~close
  if k~length \= 64 | k~verify("0123456789abcdef") > 0 then return ""
  if k == copies("0", 64) then return ""
  return k

/* ------------------------------------------------------------------ */
::class CmRemoteSurface public subclass CmPluginSurface
/* the surface of a plugin that runs elsewhere: made for each plugin with the methods that its manifest names */
::method module_version class
  return "0.1-dev40"
::method module_lastChanged class
  return "2026-12-25"

::method made class
  /* a class with one PROTECTED method for each method of the manifest */
  use strict arg m
  cls = self~subclass(m~surface)      /* the role policy knows a surface by its class name */
  do t over m~everyCall
    meth = .Method~new(t["method"], .array~of('return self~carry("' || t["method"] || '", arg(1, "A"))'))
    meth~setProtected
    cls~define(t["method"], meth)
  end
  return cls

::method init
  expose mine
  use strict arg sealer, capabilities, binding
  mine = binding
  self~init:super(sealer, capabilities, binding)

::method carry private
  expose mine
  use strict arg method, values
  rid = ""
  if values~items >= 2 then rid = values[values~items - 1]
  d = mine~remoteCall(method, rid, values)
  if d["state"] \== "ANSWERED" then return self~failed("PLUGIN_UNAVAILABLE", d["detail"])
  if \d["ok"] then return self~failed(d["code"], d["text"])
  /* OM08: read and written again here, so that only sound JSON of allowed types goes on */
  signal on syntax name refused
  v = .CmPluginAnswer~decode(d["value"])
  text = .CmPluginAnswer~encode(v)
  signal off syntax
  c = mine~contextFor(values)
  do x over d["meters"]
    if \c~meter(x[1], x[2]) then x = c~log("a meter that the manifest does not have was not counted:" x[1]~left(40))
  end
  return self~ok(v)
refused:
  return self~failed("INTERNAL", "ANSWER_REFUSED the answer is not JSON of the allowed kind")

::requires "CornermanPlugins.cls"
::requires "CornermanWire.cls"
