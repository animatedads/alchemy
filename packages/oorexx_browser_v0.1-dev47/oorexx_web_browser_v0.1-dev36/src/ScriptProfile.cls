/* ScriptProfile.cls - which of a page's JavaScript is put out of action.
   Architecture: Tom Dyer (24 Dec 2026: "create an ability to noop js
   relentlessly, in a profile"). Code: Claude (Opus 5.6), lane cornerman-browser.

   A text file, one rule on a line, # begins a comment after a space:
     profile NAME             the rules below belong to it
     like NAME                all the rules of that profile, given above, too
     script PATTERN names...  scripts at such an address are not fetched and
                              not run; the global names they would have made
                              answer everything with nothing (see ::resource NOOP)
     holds TEXT               a script written in the page that has this text;
                              holds * is all of them
     absent NAMES...          global names that answer everything with nothing
     browser NAME             a function of the browser: matchMedia. What belongs to
                              the page or the navigator itself cannot be replaced;
                              a notice says so
     once NAME                requestAnimationFrame: a frame may not ask for the
                              next one. setInterval: it comes once
     code NAME                every function that the page's scripts call so
     keep PATTERN             run it, whatever the other lines say
     keep-holds TEXT          the same for a script written in the page
     thin NAME                a page that comes out with fewer than 40 words is
                              read again under the profile NAME; none runs all
     site HOST NAME           that host, and the hosts below it, use NAME;
                              * is every other host; the name none is no profile
   PATTERN: * is any text; capitals do not matter. "script *" is all of them.

   The file belongs to the operator. A page or a model cannot name a profile,
   or change one. A mistake in it refuses the whole file.                  */
::class ScriptProfiles public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-24"
::attribute problem get
::attribute sourceText get
::method fromFile class
  use strict arg file
  if \.File~new(file)~exists then do
    out = self~new("")
    out~refuse("the profiles file is missing")
    return out
  end
  s = .stream~new(file)
  s~open("read")
  text = s~charIn(1, s~chars)
  s~close
  return self~new(text)
::method init
  expose profiles sites problem sourceText
  use strict arg text
  sourceText = text
  profiles = .directory~new
  sites = .array~new
  problem = ""
  now = .nil
  n = 0
  do line over text~changeStr("0d"x, "")~makeArray("0a"x)
    n = n + 1
    line = " " || line~translate(" ", "09"x)
    at = line~pos(" #")
    if at > 0 then line = line~left(at - 1)
    line = line~strip
    if line == "" then iterate
    parse var line key rest
    key = key~lower
    rest = rest~strip
    select
      when rest == "" then return self~refuse("line" n || ": a rule is a word and a value")
      when key == "profile" then do
        if \self~goodName(rest) | rest~lower == "none" | profiles~hasIndex(rest) then return self~refuse("line" n || ": bad or second name" rest)
        now = .ScriptProfile~new(rest)
        profiles[rest] = now
      end
      when key == "site" then do
        parse var rest host name extra
        name = name~strip
        if extra~strip \== "" | name == "" | verify(host~lower, "abcdefghijklmnopqrstuvwxyz0123456789.-*:[]") > 0 then return self~refuse("line" n || ": a site rule is: site HOST NAME")
        if name \== "none" & \profiles~hasIndex(name) then return self~refuse("line" n || ": there is no profile" name "above")
        sites~append(.array~of(host~lower, name))
      end
      when now~identityHash == .nil~identityHash then return self~refuse("line" n || ": a profile line comes first")
      when key == "like" then do
        if \profiles~hasIndex(rest) | rest == now~name then return self~refuse("line" n || ": there is no profile" rest "above")
        now~take(profiles[rest])
      end
      when key == "thin" then do
        if rest == "none" then now~setThin(self~class~NOPROFILE)
        else if \profiles~hasIndex(rest) | rest == now~name then return self~refuse("line" n || ": there is no profile" rest "above")
        else now~setThin(profiles[rest])
      end
      when \now~rule(key, rest) then return self~refuse("line" n || ": unknown rule or bad value:" key)
      otherwise nop
    end
  end
::constant NOPROFILE "none"
::method refuse
  expose profiles sites problem
  use strict arg problem
  profiles = .directory~new
  sites = .array~new
  return 0
::method goodName private
  use strict arg name
  return name~length <= 60 & verify(name~lower, "abcdefghijklmnopqrstuvwxyz0123456789._-") = 0
::method named
  expose profiles
  use strict arg name
  return profiles[name]
/* the profile for a host, or .nil: the most exact site line counts */
::method forHost
  expose profiles sites
  use strict arg host
  host = host~lower
  best = -1
  found = .nil
  do s over sites
    if s[1] == "*" then size = 0
    else if host == s[1] | host~right(s[1]~length + 1) == "." || s[1] then size = s[1]~length
    else iterate
    if size > best then do
      best = size
      found = profiles[s[2]]                 /* .nil for none */
    end
  end
  return found

::class ScriptProfile public
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-24"
::constant ONCE "requestAnimationFrame setInterval"
::attribute name get
::attribute scripts get
::attribute holds get
::attribute browserNames get
::attribute onceNames get
::attribute codeNames get
::attribute keeps get
::attribute keepHolds get
::attribute absent get
::attribute thin get          /* .nil, a profile, or none */
::constant FEWWORDS 40
::method init
  expose name scripts holds browserNames onceNames codeNames keeps keepHolds absent thin
  use strict arg name
  keepHolds = .array~new
  absent = .array~new
  thin = .nil
  scripts = .array~new
  holds = .array~new
  browserNames = .array~new
  onceNames = .array~new
  codeNames = .array~new
  keeps = .array~new
::method take
  expose scripts holds browserNames onceNames codeNames keeps keepHolds absent thin
  use strict arg other
  keepHolds~appendAll(other~keepHolds)
  absent~appendAll(other~absent)
  if thin~identityHash == .nil~identityHash then thin = other~thin
  scripts~appendAll(other~scripts)
  holds~appendAll(other~holds)
  browserNames~appendAll(other~browserNames)
  onceNames~appendAll(other~onceNames)
  codeNames~appendAll(other~codeNames)
  keeps~appendAll(other~keeps)
::method setThin
  expose thin
  use strict arg thin
::method rule
  expose scripts holds browserNames onceNames codeNames keeps keepHolds absent
  use strict arg key, value
  select
    when key == "script" then do
      parse var value pattern names
      do n over names~makeArray(" ")
        if n~strip \== "" then if \self~jsName(n, 0) then return 0
      end
      scripts~append(.array~of(pattern~lower, names~space))
    end
    when key == "keep" then do
      if value~words \= 1 then return 0
      keeps~append(value~lower)
    end
    when key == "holds" then do
      if value~length < 6 & value \== "*" then return 0             /* shorter ones are everywhere */
      holds~append(value)
    end
    when key == "keep-holds" then do
      if value~length < 6 then return 0
      keepHolds~append(value)
    end
    when key == "absent" then do n over value~space~makeArray(" ")
      if \self~jsName(n, 0) then return 0
      absent~append(n)
    end
    when key == "browser" then do
      if \self~jsName(value, 1) then return 0
      browserNames~append(value)
    end
    when key == "once" then do
      if wordpos(value, self~ONCE) = 0 then return 0
      onceNames~append(value)
    end
    when key == "code" then do
      if \self~jsName(value, 0) | value~length < 4 then return 0    /* packed code calls everything a, b, c */
      codeNames~append(value)
    end
    otherwise return 0
  end
  return 1
::method jsName private
  use strict arg text, dots
  allowed = "abcdefghijklmnopqrstuvwxyz0123456789_$"
  if dots then allowed = allowed || "."
  return verify(text~lower, allowed) = 0 & \text~left(1)~datatype("W")
::method fits class unguarded
  use strict arg pattern, text
  text = text~lower
  parts = pattern~makeArray("*")
  if pattern~right(1) == "*" then parts~append("")
  if parts~items = 1 then return text == pattern
  if text~left(parts[1]~length) \== parts[1] then return 0
  at = parts[1]~length + 1
  do i = 2 to parts~items - 1
    if parts[i] == "" then iterate
    p = text~pos(parts[i], at)
    if p = 0 then return 0
    at = p + parts[i]~length
  end
  last = parts[parts~items]
  if last == "" then return 1
  return text~length - at + 1 >= last~length & text~right(last~length) == last
/* .nil: run it. Else the names it would have made, perhaps none. address is
   "" for a script written in the page. */
::method verdict
  expose scripts holds keeps keepHolds
  use strict arg address, code
  if address \== "" then do
    do k over keeps
      if .ScriptProfile~fits(k, address) then return .nil
    end
    do s over scripts
      if .ScriptProfile~fits(s[1], address) then return s[2]
    end
    return .nil
  end
  do k over keepHolds
    if code~pos(k) > 0 then return .nil
  end
  do h over holds
    if h == "*" then return ""
    if code~pos(h) > 0 then return ""
  end
  return .nil
::method noopSource class unguarded
  return .context~package~resource("NOOP")~toString("L", "0a"x)
::method onceSource class unguarded
  return .context~package~resource("ONCE")~toString("L", "0a"x)

/* The value that stands for what was not run. Call it, or read any property:
   the same value again. As text it is empty, as a number 0, as a list it has
   nothing. A promise is the exception: who waits for it goes on at once,
   or the page would wait for ever. */
::resource NOOP
(function () {
  var A, none = function () {}, prim = function (h) { return h === 'number' ? 0 : ''; };
  function each() { return { next: function () { return { value: undefined, done: true }; } }; }
  function then(f) { if (typeof f === 'function') queueMicrotask(function () { f(undefined); }); return A; }
  A = new Proxy(function () {}, {
    get: function (t, k) {
      if (typeof k === 'symbol') return k === Symbol.toPrimitive ? prim : k === Symbol.iterator ? each : undefined;
      switch (k) {
        case 'then': case 'finally': return then;
        case 'length': case 'size': return 0;
        case 'toString': return function () { return ''; };
        case 'valueOf': return function () { return 0; };
        case 'toJSON': return none;
        case 'prototype': return t.prototype;
        case 'nodeType': return undefined;
        default: return A;
      }
    },
    apply: function () { return A; },
    construct: function () { return A; },
    set: function () { return true; },
    defineProperty: function () { return true; },
    deleteProperty: function () { return true; }
  });
  return A;
})()
::END
::resource ONCE
(function (g, names, paths, noop) {
  var left = [];
  if (names.indexOf('requestAnimationFrame') >= 0) {
    var ask = g.requestAnimationFrame, inside = false;
    g.requestAnimationFrame = function (f) {
      if (inside) return 0;
      return ask(function (t) { inside = true; try { f(t); } finally { inside = false; } });
    };
  }
  if (names.indexOf('setInterval') >= 0) g.setInterval = function () { return setTimeout.apply(g, arguments); };
  paths.forEach(function (p) {
    var way = p.split('.'), last = way.pop(), o = g;
    way.forEach(function (w) { if (o) o = o[w]; });
    if (o) try { o[last] = noop; } catch (e) {}
    if (!o || o[last] !== noop) left.push(p);
  });
  return left.join(' ');
})
::END
