/* OcRecord.cls -- a run written down as changes, so that any step of it can
 *  be looked at without running again, and kept in a file.
 *  Architecture: Tom Dyer, after the KL10 and MVS emulators: journal points to
 *  go back, a freeze to keep.  Code: Claude (Opus 5.6), 2026-12-24.
 *  The journal works as JournalPointedState of kl10_ipl_oorexx does, for one
 *  line of steps without branches; a step is one text, for the memory.
 *
 *  r = engine's result with keepJournal; r["recording"] is an OcRecording:
 *    ~steps       the last step written down
 *    ~at(n)       what .OcEngine~run answers when stopped before step n
 *    ~lineAt(n)   the line of step n
 *    ~events      every read, write, retain, ..: see OcEngine; ~event(i) one
 *    ~eventsBefore(n)  how many of them came before step n
 *    ~final       how the run ended
 *    ~freeze([directory of text])   all of it as text, with its SHA-256
 *  .OcRecording~load(text)  the same recording again, nothing is run. Text
 *    that is incomplete, changed or of another schema is refused.
 *  recording~text is that without the SHA-256, .OcRecording~read(text) reads it:
 *    for a place where another does the hashing, as the parent of a µMI does
 *  recording~confirm(.OcEngine~new)  runs the source again and compares, to the byte
 *
 *  Keys of the journal: "F d" a running function, 1 is the outermost;
 *  "V d k" its variables; "O id" an object alive; "I id k" its ivars;
 *  "H id k" what it keeps; "T id" what is said of it, alive or not. Fields
 *  are parted by "00"x. An object inside a text stands there as its id.
 */
::options digits 60

/* a table of texts at every step. A step is its changes, each "lengths of
   key, old and new value, -1 for none", a blank, and the three */
::class OcJournal public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-26"
::method init unguarded
  expose data steps now
  data = .directory~new; steps = .array~new; now = 0
::method items unguarded
  expose steps
  return steps~items
::method at unguarded
  expose data
  use strict arg k
  return data[k]
::method hasIndex unguarded
  expose data
  use strict arg k
  return data~hasIndex(k)
::method allIndexes unguarded
  expose data
  return data~allIndexes
/* the next step: arrays of key and new value, or key alone when it goes */
::method append unguarded
  expose data steps now
  use strict arg changes
  if now \= steps~items then self~moveTo(steps~items)
  b = .mutableBuffer~new
  do c over changes
    k = c[1]; old = data[k]; new = c[2]
    if old == .nil then do; o = -1; old = ""; end; else o = old~length
    if new == .nil then do; w = -1; new = ""; data~remove(k); end; else do; w = new~length; data[k] = new; end
    b~append(k~length o w "", k, old, new)
  end
  now = now + 1; steps[now] = b~string
/* undo or do again what lies between; from the start when that is nearer */
::method moveTo unguarded
  expose data steps now
  use strict arg n
  if n < now - n then do; data~empty; now = 0; end
  do while now > n; self~apply(steps[now], .false); now = now - 1; end
  do while now < n; now = now + 1; self~apply(steps[now], .true); end
::method apply private unguarded
  expose data
  use strict arg x, forward
  do c over self~taken(x)
    v = c[2]; if forward then v = c[3]
    if v == .nil then data~remove(c[1]); else data[c[1]] = v
  end
::method taken private unguarded
  use strict arg x
  r = .array~new
  do while x \== ""
    parse var x a o w x
    k = x~left(a); p = a + 1; old = .nil; new = .nil
    if o >= 0 then do; old = x~substr(p, o); p = p + o; end
    if w >= 0 then do; new = x~substr(p, w); p = p + w; end
    r~append(.array~of(k, old, new)); x = x~substr(p)
  end
  return r
::method changes unguarded                     /* of a step: arrays of key, old, new */
  expose steps
  use strict arg n
  return self~taken(steps[n])

::class OcRecorder public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-26"
::method init unguarded
  expose journal frames objects marks
  journal = .OcJournal~new
  frames = .array~new; objects = .directory~new; marks = .array~new
::method journal unguarded
  expose journal
  return journal
::method marks unguarded
  expose marks
  return marks
/* the state before a step: shown is as "state" of a result, the innermost
   function first, with ids for objects; seen the objects that may differ */
::method step unguarded
  expose journal frames objects marks
  use strict arg n, line, shown, seen, counts
  /* an entry that is the same array as before is not looked at: the engine
     makes a new one when anything in it is different */
  e = .array~new
  m = shown~items; z = "00"x
  do d = 1 to max(m, frames~items)
    if d > m then do; do k = 1 to frames[d]~items; if k = 1 then e~append(.array~of("F" d, .nil)); else e~append(.array~of("V" d k - 1, .nil)); end; iterate; end
    f = shown[m - d + 1]; now = f[2]~copy; now~insert(f[1] || z || f[3], .nil)
    if frames~hasIndex(d) then was = frames[d]; else was = .array~new
    if \was~hasIndex(1) then e~append(.array~of("F" d, now[1])); else if was[1] \== now[1] then e~append(.array~of("F" d, now[1]))
    do k = 2 to now~items
      v = now[k]; if was~hasIndex(k) then do; if was[k] == v then iterate; if self~alike(was[k], v) then iterate; end
      e~append(.array~of("V" d k - 1, v[1] || z || v[3] || z || v[4] || z || v[2]))
    end
    do k = now~items + 1 to was~items; e~append(.array~of("V" d k - 1, .nil)); end
    frames[d] = now
  end
  do while frames~items > m; frames~delete(frames~items); end
  do o over seen                                       /* id, text, "O" or "", ivars, keeps */
    id = o[1]; was = .nil; if objects~hasIndex(id) then was = objects[id]
    if was == .nil then was = .array~of(id, .nil, "", .array~new, .array~new)
    if was[2] \== o[2] then e~append(.array~of("T" id, o[2]))
    if o[3] == "" then do; o~put(.array~new, 4); o~put(.array~new, 5); if was[3] \== "" then e~append(.array~of("O" id, .nil)); end
    else if was[3] \== o[3] then e~append(.array~of("O" id, o[3]))
    now = o[4]; old = was[4]
    do k = 1 to now~items
      v = now[k]; if old~hasIndex(k) then do; if old[k] == v then iterate; if self~alike(old[k], v) then iterate; end
      e~append(.array~of("I" id k, v[1] || z || v[3] || z || v[4] || z || v[2]))
    end
    do k = now~items + 1 to old~items; e~append(.array~of("I" id k, .nil)); end
    now = o[5]; old = was[5]
    do k = 1 to now~items
      v = now[k]; if old~hasIndex(k) then do; x = old[k]; if x == v then iterate; if x[1] == v[1] then if x[2] == v[2] then iterate; end
      e~append(.array~of("H" id k, v[1] || z || v[2]))
    end
    do k = now~items + 1 to old~items; e~append(.array~of("H" id k, .nil)); end
    if o[3] == "" then objects~remove(id); else objects[id] = o     /* dead: only its text remains */
  end
  self~put(n, line, counts, e)
::method put unguarded
  expose journal marks
  use strict arg n, line, counts, e
  journal~append(e); marks[n] = line counts~toString("L", " ")
::method alike private unguarded
  use strict arg a, b
  if a[2] \== b[2] then return .false; if a[1] \== b[1] then return .false; if a[3] \= b[3] then return .false; return a[4] == b[4]

/* a step as lines: what goes, then what comes */
::method lines class unguarded
  use strict arg n, mark, changes
  b = .array~of("STEP" n mark); put = .array~new; gone = .array~new
  do d over changes
    if d[d~last] == .nil | \d~hasIndex(2) & d~items = 1 then gone~append("D" d[1]); else put~append("P" d[1] || "00"x || .OcRecording~coded(d[d~last]))
  end
  b~appendAll(gone~sort); b~appendAll(put~sort)
  return b
/* an event as a line: its step is the one above, "N" the one below */
::method eventLine class unguarded
  use strict arg next, line, kind, where, old, new, by
  z = "00"x; k = "E"; if next then k = "N"
  if by == "PROGRAM" then by = ""
  return k line || z || kind || z || where || z || old || z || new || z || by
::method event unguarded                        /* its texts are coded already */
  expose events
  use strict arg step, line, kind, where, old, new, by
  z = "00"x
  if \var("events") then events = .array~new
  events~append(events~items + 1 || z || step || z || line || z || kind || z || where || z || old || z || new || z || by)
::method events unguarded
  expose events
  if \var("events") then events = .array~new
  return events
::method count unguarded
  return self~events~items
::method full unguarded
  return .false

/* the same, written out as text while the program runs: nothing is kept but
   the text, for a place with little memory. ~text is what freeze gives, less
   the remarks and the SHA-256 */
::class OcWriter public subclass OcRecorder
::constant module_version "0.39"
::constant module_lastChanged "2026-12-26"
::method init unguarded
  expose out most events now pieces size
  use strict arg most = 6000000
  out = .mutableBuffer~new("", 300000); pieces = .array~new; size = 0; events = 0; now = 0
  self~init:super
::method begin unguarded
  expose out
  use strict arg lines
  do x over lines; out~append(x, "0a"x); end
::method put unguarded
  expose out now
  use strict arg n, line, counts, e
  now = n
  do x over .OcRecorder~lines(n, line counts~toString("L", " "), e); out~append(x, "0a"x); end
::method event unguarded
  expose out events now
  use strict arg step, line, kind, where, old, new, by
  events = events + 1; out~append(.OcRecorder~eventLine(step \= now, line, kind, where, old, new, by), "0a"x)
::method count unguarded
  expose events
  return events
::method full unguarded                        /* asked at every step: a buffer that is put away does not double */
  expose out most pieces size
  if out~length > 262144 then do; pieces~append(out~string); size = size + out~length; out~delete(1); end
  return size + out~length > most
::method text unguarded
  expose out pieces size
  if pieces~items = 0 then return out~string
  pieces~append(out~string); size = size + out~length; out~delete(1)
  t = .mutableBuffer~new("", size + 1); do i = 1 to pieces~items; t~append(pieces[i]); pieces[i] = ""; end
  t = t~string; pieces = .array~of(t); return t

::class OcRecording public
::constant module_version "0.39"
::constant module_lastChanged "2026-12-26"
::constant schema "OBJC_RECORDING/2"
::attribute final get unguarded
::attribute meta get unguarded
::method init unguarded
  expose journal marks final about meta
  use strict arg recorder, final, about = (.directory~new), meta = (.directory~new)
  journal = recorder~journal; marks = recorder~marks
/* source, mode, changes: what it was made from */
::method madeFrom unguarded
  expose about
  return about
::method steps unguarded
  expose journal
  return journal~items
::method lineAt unguarded
  expose marks
  use strict arg n
  return marks[n]~word(1)
::method events unguarded
  expose final
  r = .array~new(final["events"]~items); do x over final["events"]; r~append(self~class~split(x)); end
  return r
::method event unguarded
  expose final
  use strict arg i
  return self~class~split(final["events"][i])
::method eventsBefore unguarded
  expose marks
  use strict arg n
  return marks[n]~word(3)
::method at unguarded
  expose journal marks final
  use strict arg n
  if \n~datatype("W") then raise syntax 88.900 array("a step is a whole number")
  if n < 1 | n > journal~items then raise syntax 88.900 array("step" n "is not in this recording of" journal~items)
  journal~moveTo(n); m = marks[n]~makeArray(" ")
  r = .directory~new
  r["outcome"] = "STOPPED"; r["line"] = m[1]; r["what"] = "stopped before step" n; r["value"] = ""
  r["steps"] = n; r["mode"] = final["mode"]
  r["ledger"] = final["ledger"]~section(1, m[2]); r["output"] = final["output"]~left(m[4])
  r["log"] = final["log"]~section(1, m[5]); r["notes"] = final["notes"]~section(1, m[6])
  r["events"] = .array~new; r["trace"] = .array~new
  s = .array~new; z = "00"x
  do d = 1 while journal~hasIndex("F" d)
    parse value journal~at("F" d) with name (z) line
    vars = .array~new
    do k = 1 while journal~hasIndex("V" d k); vars~append(self~shown(journal~at("V" d k))); end
    s~insert(.array~of(name, vars, line), .nil)
  end
  r["state"] = s
  ids = .array~new; do k over journal~allIndexes; if k~left(2) == "O " then ids~append(k~word(2)); end
  objects = .array~new
  do id over ids~sortWith(.OcByNumber~new)
    parse value journal~at("O" id) with cls (z) line (z) count
    iv = .array~new; h = .array~new
    do k = 1 while journal~hasIndex("I" id k); iv~append(self~shown(journal~at("I" id k))); end
    do k = 1 while journal~hasIndex("H" id k); parse value journal~at("H" id k) with a (z) b; h~append(.array~of(a, b)); end
    objects~append(.array~of(id, cls, line, count, iv, h, journal~at("T" id)))
  end
  r["objects"] = objects
  return r
::method shown private unguarded
  expose journal
  use strict arg x
  parse var x name "00"x has "00"x type "00"x text
  return .array~of(name, self~filled(text), has = 1, type)
/* the ids in a text become what is said of those objects at that step */
::method filled private unguarded
  expose journal
  use strict arg x
  if x~pos("01"x) = 0 then return x
  r = .mutableBuffer~new
  do while x~pos("01"x) > 0
    parse var x before "01"x id "02"x x
    r~append(before)
    if id == "=" then r~append("01"x); else r~append(journal~at("T" id))
  end
  return r~append(x)~string

/* ---- kept in a file ---- */
::method freeze unguarded
  expose meta
  use strict arg more = .nil
  if more == .nil then more = meta
  t = self~text
  do k over more~allIndexes~sort
    if k~words \= 1 | self~coded(k) \== k then raise syntax 88.900 array("the name of a remark is one word:" k)
    t = t || "META" k self~coded(more[k]) || "0a"x
  end
  return t || "SHA256" self~class~digest(t) || "0a"x
/* all of it but the remarks and the SHA-256: what .OcWriter writes */
::method text unguarded
  expose journal marks final about
  b = self~class~beginning(about); ev = final["events"]; i = 1; z = "00"x
  do n = 0 to journal~items
    if n > 0 then b~appendAll(.OcRecorder~lines(n, marks[n], journal~changes(n)))
    do i = i to ev~items
      parse value ev[i] with . (z) step (z) line (z) kind (z) where (z) old (z) new (z) by
      if step > n then if marks~hasIndex(n + 1) then if i > self~before(n + 1) then leave
      b~append(.OcRecorder~eventLine(step \= n, line, kind, where, old, new, by))
    end
  end
  self~class~ending(b, final)
  return b~toString("L", "0a"x) || "0a"x
::method before private unguarded
  expose marks
  use strict arg n
  return marks[n]~word(3)
::method beginning class unguarded
  use strict arg about
  b = .array~of(self~schema, "ENGINE" .OcRecorder~module_version, "ASKED" about["mode"] about["until"] about["setUp"] about["calls"], "SOURCE" self~coded(about["source"]))
  if about["input"] \== "" then b~append("INPUT" self~coded(about["input"]))
  if about~hasIndex("clock") then if about["clock"] \== "" then b~append("CLOCK" about["clock"])
  if about~hasIndex("hosts") then if about["hosts"] \== "" then b~append("HOSTS" self~coded(about["hosts"]))
  do c over about["changes"]; b~append("CHANGE" self~fields(c)); end
  do c over about["faults"]; b~append("FAULT" self~fields(c)); end
  return b
/* an engine asked for the same as this was made from */
::method prepare unguarded
  expose about final
  use strict arg e
  if about["setUp"] == "hook" then raise syntax 88.900 array("it was made with a hook or a dummy that cannot be written down")
  if about["until"] > 0 then e~stopAt = about["until"]
  if about~hasIndex("engine") then do; parse value about["engine"] with big "." small .; if big = 0 & small~datatype("W") then if small < 28 then e~apartTexts = .true; end
  e~keepCalls = about["calls"] = 1; e~input = about["input"]; if about~hasIndex("clock") then e~clockStart = about["clock"]; if final~hasIndex("readings") then e~clockReadings = final["readings"]
  if about~hasIndex("hosts") then e~hosts = about["hosts"]; if final~hasIndex("programs") then e~programAnswers = final["programs"]; if final~hasIndex("web") then e~webAnswers = final["web"]
  do c over about["changes"]; e~change(c[1], c[2], c[3], c[4]); end
  do c over about["faults"]; e~fault(c); end
/* the source run again gives the same file, to the byte */
::method confirm unguarded
  expose about meta
  use strict arg e                                      /* a new .OcEngine */
  e~keepJournal = .true; self~prepare(e)
  m = about["mode"]; if m == "auto" then m = ""
  if self~library~items = 0 then return e~run(about["source"], m)["recording"]~text == self~text
  e~playLibrary(self~library); r = e~run(about["source"], m)["recording"]       /* another provider says so in its lines */
  return r~library~items = self~library~items & self~unshared(r~text) == self~unshared(self~text)
/* the calls of libraries, as .ConnectorCodec~decode reads them */
::method library unguarded
  expose final
  if final~hasIndex("library") then return final["library"]; return .array~new
::method unshared private unguarded
  use strict arg t
  b = .mutableBuffer~new; do l over t~makeArray("0a"x); if l~left(8) \== "LIBRARY " then b~append(l, "0a"x); end; return b~string
/* the state a fault or a refusal left, which no step has */
::method ending class unguarded
  use strict arg b, final
  do x over final["log"]; b~append("LOG" self~coded(x)); end
  do x over final["notes"]; b~append("NOTE" self~fields(x)); end
  if final~hasIndex("library") then do x over final["library"]; b~append("LIBRARY" x); end
  if final~hasIndex("web") then do x over final["web"]; b~append("WEB" x); end
  if final~hasIndex("programs") then do x over final["programs"]; b~append("PROGRAM" x); end
  if final~hasIndex("readings") then b~append("READINGS" final["readings"])
  self~lastLines(b, final)
  b~append("MODE" final["mode"])
  do k over .array~of("outcome", "value", "line", "steps", "code", "name", "reason", "what", "output")
    if final~hasIndex(k) then b~append("END" k self~coded(final[k]))
  end
::method lastLines class private unguarded
  use strict arg b, final
  if final~hasIndex("state") then do f over final["state"]; b~append("LAST F" self~fields(.array~of(f[1], f[3]))); do v over f[2]; b~append("LAST V" self~fields(v)); end; end
  if final~hasIndex("objects") then do o over final["objects"]      /* a file says nothing of what there was none of */
    b~append("LAST O" self~fields(.array~of(o[1], o[2], o[3], o[4], o[7])))
    do v over o[5]; b~append("LAST I" self~fields(v)); end
    do h over o[6]; b~append("LAST H" self~fields(h)); end
  end
::method fields class unguarded
  use strict arg x
  r = .mutableBuffer~new; do i = 1 to x~items; if i > 1 then r~append("00"x); r~append(self~coded(x[i])); end
  return r~string
/* a line stays a line, and the field mark stays ours */
::method coded unguarded
  forward to (self~class)
::method coded class unguarded
  use strict arg x
  x = x~string
  if x~verify("\" || "000a0d"x, "M") = 0 then return x
  return x~changeStr("\", "\\")~changeStr("00"x, "\0")~changeStr("0a"x, "\n")~changeStr("0d"x, "\r")
::method plain class unguarded
  use strict arg x
  if x~pos("\") = 0 then return x
  r = .mutableBuffer~new
  do while x~pos("\") > 0
    parse var x before "\" +1 c +1 x
    r~append(before)
    select case c
      when "\" then r~append("\"); when "0" then r~append("00"x); when "n" then r~append("0a"x); when "r" then r~append("0d"x)
      otherwise self~bad("\" || c "in a text")
    end
  end
  return r~append(x)~string
::method bad class unguarded
  use strict arg what
  raise syntax 88.900 array("not a whole recording:" what)
::method digest class unguarded
  use strict arg t
  out = .array~new
  signal on any name none
  address system "sha256sum" with input using (t) output using (out)
  if out~items > 0 then if out[1]~word(1)~length = 64 then return out[1]~word(1)
none:
  signal off any
  raise syntax 88.900 array("a recording is kept with its SHA-256, and sha256sum does not answer here")
::method split class unguarded
  use strict arg x
  r = .array~new
  do forever
    p = x~pos("00"x); if p = 0 then leave
    r~append(self~plain(x~left(p - 1))); x = x~substr(p + 1)
  end
  r~append(self~plain(x)); return r

/* text from .OcWriter or ~text, whose hash its reader has seen to */
::method read class unguarded
  use strict arg text
  return self~load(text || "SHA256 -", .true)
::method load class unguarded
  use strict arg text, unhashed = .false
  p = text~lastPos("0a"x || "SHA256 ")
  if p = 0 then self~bad("it has no SHA-256")
  body = text~left(p); if \unhashed then if text~substr(p + 1) \== "SHA256" self~digest(body) || "0a"x then self~bad("its SHA-256 is not that of its text")
  lines = body~makeArray("0a"x)
  if lines[1] \== self~schema then self~bad("the schema is" lines[1])
  f = .directory~new; about = .directory~new; about["changes"] = .array~new; about["faults"] = .array~new; about["input"] = ""; meta = .directory~new
  do k over .array~of("log", "notes", "ledger", "events", "trace"); f[k] = .array~new; end
  rec = .OcRecorder~new; j = rec~journal; edit = .nil; n = 0; id = 0; z = "00"x
  do i = 2 to lines~items
    parse value lines[i] with k rest
    if edit \== .nil & k \== "P" & k \== "D" then do; j~append(edit); edit = .nil; end
    select case k
      when "P" then do
        if edit == .nil then self~bad("line" i "belongs to no step")
        parse var rest key "00"x value; edit~append(.array~of(key, self~plain(value)))
      end
      when "D" then do; if edit == .nil then self~bad("line" i "belongs to no step"); edit~append(.array~of(rest, .nil)); end
      when "STEP" then do
        n = n + 1; if rest~word(1) \== n | rest~words \= 7 then self~bad("step" n "is not in its place")
        rec~marks[n] = rest~subWord(2); edit = .array~new
      end
      when "E", "N" then do
        parse var rest line (z) kind (z) where (z) old (z) new (z) by
        if by == "" then by = "PROGRAM"
        id = id + 1; step = n; if k == "N" then step = n + 1
        f["events"]~append(id || z || step || z || line || z || kind || z || where || z || old || z || new || z || by)
        if kind == "WRITE" then f["ledger"]~append(.array~of(f["ledger"]~items + 1, step, line, self~plain(where), self~plain(old), self~plain(new), by))
      end
      when "FAULT" then about["faults"]~append(self~split(rest))
      when "NOTE" then f["notes"]~append(self~split(rest))
      when "LOG" then f["log"]~append(self~plain(rest))
      when "LIBRARY" then do; if \f~hasIndex("library") then f["library"] = .array~new; f["library"]~append(rest); end
      when "END" then do; parse var rest key value; f[key] = self~plain(value); end
      when "MODE" then f["mode"] = rest
      when "ASKED" then do; parse var rest m u s calls; if calls == "" then self~bad(lines[i]); about["mode"] = m; about["until"] = u; about["setUp"] = s; about["calls"] = calls; end
      when "SOURCE" then about["source"] = self~plain(rest)
      when "INPUT" then about["input"] = self~plain(rest)
      when "CLOCK" then about["clock"] = rest
      when "WEB" then do; if \f~hasIndex("web") then f["web"] = .array~new; f["web"]~append(rest); end
      when "PROGRAM" then do; if \f~hasIndex("programs") then f["programs"] = .array~new; f["programs"]~append(rest); end
      when "HOSTS" then about["hosts"] = self~plain(rest)
      when "READINGS" then f["readings"] = rest
      when "CHANGE" then about["changes"]~append(self~split(rest))
      when "META" then do; parse var rest key value; meta[key] = self~plain(value); end
      when "ENGINE" then about["engine"] = rest
      when "LAST" then self~lastState(f, rest)
      otherwise self~bad("line" i "begins with" k)
    end
  end
  if edit \== .nil then j~append(edit)
  do k over .array~of("outcome", "steps", "output", "mode"); if \f~hasIndex(k) then self~bad("no" k); end
  do k over .array~of("source", "mode", "engine"); if \about~hasIndex(k) then self~bad("no" k); end
  r = self~new(rec, f, about, meta); f["recording"] = r
  return r
::method lastState class private unguarded
  use strict arg f, rest
  parse var rest k x; x = self~split(x)
  if k == "F" then do; if \f~hasIndex("state") then f["state"] = .array~new; f["state"]~append(.array~of(x[1], .array~new, x[2])); end
  if k == "O" then do; if \f~hasIndex("objects") then f["objects"] = .array~new; f["objects"]~append(.array~of(x[1], x[2], x[3], x[4], .array~new, .array~new, x[5])); end
  if k == "V" then f["state"]~lastItem[2]~append(.array~of(x[1], x[2], x[3] = 1, x[4]))
  if k == "I" then f["objects"]~lastItem[5]~append(.array~of(x[1], x[2], x[3] = 1, x[4]))
  if k == "H" then f["objects"]~lastItem[6]~append(x)

::class OcByNumber mixinclass Comparator
::constant module_version "0.39"
::constant module_lastChanged "2026-12-26"
::method compare unguarded
  use strict arg a, b
  return (a - b)~sign
