/* CornermanApprovals.cls -- dev40: what waits in a plugin for a person's yes or no.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-25.
 * Sealed expectations: tests/approvals/expected.txt YN01-YN18 (REQ-00015417).
 *
 *  CmApprovalDesk  what was shown to whom, so that only that can be answered, and once.  In memory only: after a restart
 *                  the person loads the page again.
 *  CmPlainSight    strangers' text for a person's eyes: nothing in it can hide or turn the rest around.
 *
 * The plugin gives facts and the core draws the page (CornermanListener.cls).  A thing that cannot be shown whole and
 * soundly is shown as far as it goes, and cannot be approved.
 */

::class CmApprovalDesk public
::constant module_version "0.1-dev42"
::constant module_lastChanged "2026-12-26"
::constant SHOWN_SECONDS 900       /* how old a page may be */
::constant KEEP_SECONDS 3600       /* how long an outcome is kept for the same form */
::constant AHEAD_SECONDS 3600      /* the longest expiry */
::constant MOST 5000               /* things kept */
::constant MOST_ITEMS 20           /* of one plugin on one page */
::constant MOST_FIELDS 200
::constant MOST_VALUE 4000
::constant STATES "SENT DECLINED GONE FAILED"
::constant DECIDED "DONE DECLINED GONE FAILED"      /* dev42: for kind DECIDE */

::method init
  expose clock shown order
  use strict arg clock
  shown = .directory~new
  order = .queue~new

::method taken
  /* a plugin's list, checked and noted as shown: an array of what the page needs, or .nil when it is no such list */
  expose clock shown
  use strict arg account, pluginId, v
  numeric digits 20
  self~expire
  out = .array~new
  if v == .nil then return .nil
  if \v~isA(.MapCollection) then return .nil
  if \v["waiting"]~isA(.Array) then return .nil
  now = clock~now
  used = .set~new
  do x over v["waiting"]
    if out~items >= self~MOST_ITEMS then leave
    d = self~looked(x, now)
    if d["id"] \== "" then do
      if used~hasIndex(d["id"]) then do      /* two things with one id: neither can be meant */
        d["problem"] = "two things here have the same id"
        d["id"] = ""
      end
      else used~put(d["id"])
    end
    if d["gone"] then iterate
    if d["id"] \== "" then do
      key = self~keyOf(account, pluginId, d["id"])
      e = shown[key]
      if e == .nil then e = self~noted(key)
      if e["answer"] \== "" & e["digest"] \== d["digest"] then d["problem"] = "you have answered this already, and it has changed since"
      else do
        e["digest"] = d["digest"]
        e["ends"] = d["ends"]
        e["sound"] = d["problem"] == ""
        e["kind"] = d["kind"]
        e["at"] = now~fullDate
      end
      d["answer"] = e["answer"]
    end
    out~append(d)
  end
  return out

::method claim
  /* a form came: "" and the entry is the caller's, or why nothing goes to the plugin.  RESULT~ENTRY */
  expose clock shown
  use strict arg account, pluginId, id, digest, answer
  numeric digits 20
  out = .directory~new
  out["why"] = ""
  out["first"] = .false
  e = shown[self~keyOf(account, pluginId, id)]
  if e == .nil then out["why"] = "NOT_SHOWN"
  else if e["digest"] \== digest then out["why"] = "CHANGED"
  else if e["answer"] \== "" then do
    if e["answer"] \== answer then out["why"] = "ANSWERED"
  end
  else do
    now = clock~now~fullDate
    if (now - e["at"]) / 1000000 > self~SHOWN_SECONDS then out["why"] = "NOT_SHOWN"
    else if answer == "yes" & \e["sound"] then out["why"] = "UNSOUND"
    else if e["ends"] \== 0 & e["ends"] <= now then out["why"] = "EXPIRED"
    else do
      e["answer"] = answer
      e["at"] = now
      e["request"] = "Y" || .ShKeyVault~randomHex(16)~upper      /* the same for each try of this answer */
      out["first"] = .true
    end
  end
  out["entry"] = e
  return out

::method outcomeOf class
  /* the plugin's answer as STATE and DETAIL; anything else is UNSURE */
  use strict arg v, kind = "SEND"
  out = .directory~new
  out["kind"] = kind
  out["state"] = "UNSURE"
  out["detail"] = ""
  if v == .nil then return out
  if \v~isA(.MapCollection) then return out
  s = v["state"]
  if \s~isA(.String) then return out
  known = .CmApprovalDesk~STATES
  if kind == "DECIDE" then known = .CmApprovalDesk~DECIDED
  if wordpos(s~string, known) = 0 | s~words \= 1 then return out
  out["state"] = s~string
  if v["detail"]~isA(.String) then out["detail"] = .CmPlainSight~line(v["detail"]~string, 300)
  return out

::method looked private
  /* one thing: ID KIND WHAT HOST PLAIN ADDRESS FIELDS UNTIL ENDS DIGEST PROBLEM GONE.  Its texts are ready for a page.
     dev42 (DC01, DC02): kind DECIDE is a yes or no where nothing is sent, so it has no address */
  use strict arg x, now
  numeric digits 20
  d = .directory~new
  do k over .array~of("id", "what", "host", "address", "until", "digest", "problem", "answer")
    d[k] = ""
  end
  d["fields"] = .array~new
  d["kind"] = "SEND"
  d["ends"] = 0
  d["gone"] = .false
  d["open"] = .false
  if \x~isA(.MapCollection) then do
    d["problem"] = "the plugin did not say what it is"
    return d
  end
  d["digest"] = .SHA256~new(.CmJson~canon(x))~digest~lower
  id = textIn(x, "id")
  if id \== "" & id~length <= 64 & id~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-") = 0 then d["id"] = id
  else d["problem"] = "it has no sound id"
  what = textIn(x, "what")
  d["what"] = .CmPlainSight~line(what, 200)
  if what~strip == "" | what~length > 200 then d["problem"] = "the plugin did not say in a few words what it is"
  if x~hasIndex("kind") then do
    k = textIn(x, "kind")
    if k == "DECIDE" then d["kind"] = k
    else if k \== "SEND" then d["problem"] = "the plugin did not say in a known way what a yes would do"
  end
  a = textIn(x, "address")
  d["address"] = .CmPlainSight~text(.CmJson~cut(a, self~MOST_VALUE))
  h = .CmApprovalDesk~hostOf(a)
  if d["problem"]~pos("known way") > 0 then nop      /* what a yes would do is not known, so nothing else matters */
  else if d["kind"] == "DECIDE" then do
    if x~hasIndex("address") then d["problem"] = "it names an address, and a decision sends nothing"
  end
  else if h == "" | a~length > self~MOST_VALUE then d["problem"] = "its address is not a sound web address"
  else do
    d["host"] = h
    d["open"] = a~left(7)~lower == "http://"
  end
  fs = x["fields"]
  if \fs~isA(.Array) then do
    d["problem"] = "the plugin did not say what would be sent"
    if d["kind"] == "DECIDE" then d["problem"] = "the plugin did not say what there is to decide"
  end
  else do
    if fs~items > self~MOST_FIELDS then d["problem"] = "it has more than" self~MOST_FIELDS "fields"
    do i = 1 to min(fs~items, self~MOST_FIELDS)
      f = fs[i]
      e = .directory~new
      e["name"] = ""
      e["value"] = ""
      e["length"] = 0
      good = f~isA(.MapCollection)
      if good then good = f["name"]~isA(.String) & f["value"]~isA(.String)
      if good then do
        n = f["name"]~string
        t = f["value"]~string
        e["name"] = .CmPlainSight~line(n, 500)
        e["value"] = .CmPlainSight~text(.CmJson~cut(t, self~MOST_VALUE * 4))
        e["length"] = charsIn(t)
        if e["length"] > self~MOST_VALUE | n~length > 500 then d["problem"] = "a field is too long to be shown whole"
        if \.CmJson~utf8(n) | \.CmJson~utf8(t) then d["problem"] = "a field is not text"
      end
      else d["problem"] = "a field has no name or no value"
      d["fields"]~append(e)
    end
  end
  ends = .CmApprovalDesk~timeOf(textIn(x, "expires"))
  if ends == .nil then d["problem"] = "it does not say until when it waits"
  else do
    d["ends"] = ends~fullDate
    d["until"] = ends~isoDate~left(16)~translate(" ", "T") "UTC"
    left = (ends~fullDate - now~fullDate) / 1000000
    if left <= 0 then d["gone"] = .true
    if left > self~AHEAD_SECONDS then d["problem"] = "it would wait for more than an hour"
  end
  return d

::method hostOf class
  /* scheme and address as a browser would read them; "" when a person could be misled */
  use strict arg a
  if a == "" | a~verify(xrange("21"x, "7e"x)) > 0 | a~verify('\<>"^`{|}', "M") > 0 then return ""
  parse var a scheme "://" rest
  if wordpos(scheme~lower, "http https") = 0 | a~pos("://") = 0 then return ""
  n = rest~verify("/?#", "M")
  if n > 0 then rest = rest~left(n - 1)
  if rest == "" | rest~length > 260 then return ""
  h = rest~lower
  if h~left(1) == "[" then do
    parse var h "[" six "]" port
    if six~verify("0123456789abcdef:.") > 0 | six~countStr(":") < 2 then return ""
  end
  else do
    parse var h name ":" .
    port = h~substr(name~length + 1)
    if name == "" | name~verify("abcdefghijklmnopqrstuvwxyz0123456789.-_") > 0 | name~left(1) == "." then return ""
  end
  if port \== "" then if port~left(1) \== ":" | \datatype(port~substr(2), "W") | port~length > 6 | port~substr(2)~verify("0123456789") > 0 then return ""
  return h

::method timeOf class
  /* YYYY-MM-DDTHH:MM:SSZ, or .nil */
  use strict arg t
  if t~length \= 20 | t~right(1) \== "Z" then return .nil
  signal on syntax name none
  return .DateTime~fromIsoDate(t~left(19) || ".000000")
none:
  return .nil

::method keyOf private
  use strict arg account, pluginId, id
  return account || "|" || pluginId || "|" || id

::method noted private
  expose shown order clock
  use strict arg key
  e = .directory~new
  e["answer"] = ""
  e["digest"] = ""
  e["outcome"] = .nil
  e["at"] = clock~now~fullDate
  e["request"] = ""
  e["kind"] = "SEND"
  shown[key] = e
  order~queue(.array~of(key, e))
  do while order~items > self~MOST
    p = order~pull
    if shown[p[1]] == p[2] then x = shown~remove(p[1])
  end
  return e

::method expire private
  expose shown order clock
  numeric digits 20
  now = clock~now~fullDate
  do order~items      /* one look at each: a page that is loaded again makes its entry young again */
    p = order~pull
    if shown[p[1]] \== p[2] then iterate
    if (now - p[2]["at"]) / 1000000 > self~KEEP_SECONDS then x = shown~remove(p[1])
    else order~queue(p)
  end

::method forget
  /* a purged account leaves the memory too */
  expose shown
  use strict arg account
  do k over shown~allIndexes
    if k~left(account~length + 1) == account || "|" then x = shown~remove(k)
  end

/* ---------------------------------------------------------------------- */
::class CmPlainSight public
::constant module_version "0.1-dev40"
::constant module_lastChanged "2026-12-25"

::method line class
  /* one line of at most max bytes */
  use strict arg t, max
  cutAt = ""
  if t~length > max then cutAt = " [...]"
  return self~text(.CmJson~cut(t, max))~changeStr("0a"x, " [new line] ") || cutAt

::method text class
  /* every character that a person would not see, or that changes the order of others, as [U+....]; new lines stay */
  use strict arg t
  if \.CmJson~utf8(t) then return "[" || t~length "bytes that are not text]"
  odd = xrange("00"x, "09"x) || xrange("0b"x, "1f"x) || xrange("7f"x, "ff"x)
  i = t~verify(odd, "M")
  if i = 0 then return t
  out = .MutableBuffer~new
  from = 1
  do while i > 0
    b = t~subchar(i)~c2d
    select
      when b < 128 then n = 1
      when b < 224 then n = 2
      when b < 240 then n = 3
      otherwise n = 4
    end
    cp = b
    if n = 2 then cp = b - 192
    if n = 3 then cp = b - 224
    if n = 4 then cp = b - 240
    do j = 1 to n - 1
      cp = cp * 64 + t~subchar(i + j)~c2d - 128
    end
    if self~hides(cp) then do
      out~append(t~substr(from, i - from), "[U+" || right(cp~d2x, max(4, cp~d2x~length), "0") || "]")
      from = i + n
    end
    i = t~verify(odd, "M", i + n)
  end
  out~append(t~substr(from))
  return out~string

::method hides class private
  use strict arg cp
  select
    when cp < 32 | (cp >= 127 & cp < 161) | cp = 173 then return .true                        /* control, no-break space, soft hyphen */
    when cp = 847 | cp = 1564 | cp = 4447 | cp = 4448 | cp = 6068 | cp = 6069 then return .true  /* joiners and empty letters */
    when cp >= 6155 & cp <= 6159 then return .true
    when cp >= 8192 & cp <= 8207 then return .true                                             /* spaces of other widths, zero width, marks of direction */
    when cp >= 8232 & cp <= 8239 then return .true                                             /* line separators, embeddings, overrides */
    when cp >= 8287 & cp <= 8303 then return .true                                             /* invisible operators, isolates */
    when cp = 5760 | cp = 10240 | cp = 12288 | cp = 12644 | cp = 65440 | cp = 65279 then return .true   /* blanks */
    when cp >= 65024 & cp <= 65039 then return .true                                           /* variation selectors */
    when cp >= 65520 & cp <= 65535 then return .true
    when cp >= 57344 & cp <= 63743 then return .true                                           /* private use */
    when cp >= 119155 & cp <= 119162 then return .true
    when cp >= 917504 then return .true                                                        /* tags, more selectors, private use */
    otherwise return .false
  end

::routine charsIn
  /* characters of UTF-8 text: its bytes without those that go on with one */
  use strict arg t
  return t~length - t~translate(copies("80"x, 64), xrange("80"x, "bf"x))~countStr("80"x)

::routine textIn
  use strict arg x, k
  v = x[k]
  if v == .nil then return ""
  if \v~isA(.String) then return ""
  return v~string

::requires "CornermanPlugins.cls"
::requires "SleeperHoldVault.cls"
::requires "crypto.cls"
