/* ProxyRules.cls - what one proxy does, as a text file.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026, lane cornerman-proxy.
   One setting on a line, # begins a comment. An unknown word or a bad value refuses the
   whole file: a mistyped rule must not open anything. docs/RULES.md lists the settings. */

::class ProxyRules public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant NUMBERS "CACHE-DEFAULT CACHE-BYTES CACHE-ITEM CACHE-MOST PREFETCH PREFETCH-HOLD SEARCH-BYTES CAPTURE-BYTES KEY-WAIT SESSION-IDLE TIMEOUT TUNNEL-IDLE BODY-BYTES CONNECTIONS"
::constant SWITCHES "TCP-CLEAR XTP-CLEAR STRIP SEARCH"
::attribute problem get
::attribute listeners get           /* arrays: "tcp", host, port or "xtp", peer, service */
::attribute xtpKeys get
::attribute xtpPeers get            /* lines for the XTP route table: name, layer, carrier, address, interface */
::attribute exitAddress get
::attribute trackers get
::attribute parameters get
::attribute cachePeriods get        /* arrays: host pattern, type, seconds */
::attribute routes get
::attribute plugins get
::attribute name get
::attribute folder get

::method fromFile class
  use strict arg file
  if \.File~new(file)~exists then return self~new("rules-file-missing yes")
  s = .stream~new(file)
  s~open("read")
  text = ""
  if s~chars > 0 then text = s~charIn(1, s~chars)
  s~close
  return self~new(text, file~left(file~lastPos("/")))

::method init
  expose problem listeners xtpKeys xtpPeers included exitAddress trackers trackersOff parameters cachePeriods routes routesFor plugins name folder users private ports numbers switches prefetchOff captureOff
  use strict arg text, folder = ""
  problem = ""
  name = "cornerman-proxy"
  listeners = .array~new
  xtpKeys = ""
  xtpPeers = .array~new
  included = .set~new
  exitAddress = ""
  trackers = .set~new
  trackersOff = .array~new
  parameters = .set~new
  cachePeriods = .array~new
  routes = .directory~new
  routes["direct"] = .array~of("direct")
  routesFor = .array~new
  plugins = .array~new
  users = .directory~new
  private = .set~new
  ports = .set~of(443)
  prefetchOff = .array~new
  captureOff = .array~new
  numbers = .directory~new
  /* the own periods: a page whose server says nothing is held 300 s; nothing longer than a week */
  numbers["CACHE-DEFAULT"] = 300
  numbers["CACHE-BYTES"] = 64000000
  numbers["CACHE-ITEM"] = 4000000
  numbers["CACHE-MOST"] = 604800
  numbers["PREFETCH"] = 5
  numbers["PREFETCH-HOLD"] = 120
  numbers["SEARCH-BYTES"] = 8000000
  numbers["CAPTURE-BYTES"] = 8000000
  numbers["KEY-WAIT"] = 60
  numbers["SESSION-IDLE"] = 60
  numbers["TIMEOUT"] = 20
  numbers["TUNNEL-IDLE"] = 300
  numbers["BODY-BYTES"] = 8000000
  numbers["CONNECTIONS"] = 200
  switches = .directory~new
  switches["TCP-CLEAR"] = .false
  switches["XTP-CLEAR"] = .false
  switches["STRIP"] = .true
  switches["SEARCH"] = .true
  self~lines(text, "")
/* name=value does as well as name value: the form that a service layer's --conf writes */
::method lines private
  expose problem
  use strict arg text, where
  n = 0
  do line over text~changeStr("0d"x, "")~makeArray("0a"x)
    n = n + 1
    parse var line line "#" .
    if line~strip == "" then iterate
    parse value line~space with key value
    if key~pos("=") > 0 then parse value line~space with key "=" value
    if \self~take(key~lower, value~strip) then do
      if problem == "" then problem = where || "line" n || ": not a setting this proxy takes:" key~left(40)~strip
      return
    end
  end

::method take private
  expose listeners xtpKeys xtpPeers included exitAddress trackers trackersOff parameters cachePeriods routes routesFor plugins name folder users private ports numbers switches prefetchOff captureOff problem
  use strict arg key, value
  parse var value one two three four five six
  count = value~words
  up = key~upper
  if wordpos(up, self~numbers) > 0 then do
    if count \= 1 | \one~datatype("W") then return .false
    if one < 0 | one > 999999999 then return .false
    numbers[up] = one % 1
    return .true
  end
  if wordpos(up, self~switches) > 0 then do
    at = wordpos(value~lower, "off no on yes")
    if at = 0 then return .false
    switches[up] = at > 2
    return .true
  end
  select
    when key == "name" then do
      if count \= 1 | \.WebPolicy~goodHost(one~lower) then return .false
      name = one~lower
    end
    when key == "tcp" then do
      parse var one host ":" port
      if count \= 1 | \.WebPolicy~isAddress(host) | \self~goodPort(port) then return .false
      listeners~append(.array~of("tcp", host, port))
    end
    when key == "xtp" then do
      if count \= 2 then return .false
      listeners~append(.array~of("xtp", one, two))
    end
    when key == "xtp-keys" then do
      if count \= 1 then return .false
      xtpKeys = self~beside(one)
    end
    /* an MI's own wire: XTP level 2 to its management unit, as the grid numbers it. MI 10.209.N.2 has
       its service interface at 02:52:53:00:00:NN, and the other end is 02:52:53:01:00:NN. */
    when key == "xtp-wire" then do
      parse var one "10.209." net "." host
      if count \= 2 | \.WebPolicy~isAddress(one) | host \== "2" | \self~goodNic(two) then return .false
      xtpPeers~append(.array~of("mu", 2, "l2", "02:52:53:01:00:" || net~d2x(2)~lower, two))
    end
    when key == "xtp-peer" then do
      if \self~goodName(one) then return .false
      select
        when two three == "3 raw36" & count = 4 then if \.WebPolicy~isAddress(four) then return .false
        when two three == "4 udp" & count = 4 then do
          parse var four ip ":" port
          if \.WebPolicy~isAddress(ip) | \self~goodPort(port) then return .false
        end
        otherwise return .false
      end
      xtpPeers~append(.array~of(one, two, three, four, ""))
    end
    /* what only the owner may see, users and tokens, in a file of its own */
    when key == "include" then do
      if count \= 1 then return .false
      file = self~beside(one)
      if included~hasIndex(file) | included~items >= 8 then return .false
      included~put(file)
      if \.File~new(file)~exists then do
        problem = "the included file is not there:" file
        return .false
      end
      s = .stream~new(file)
      s~open("read")
      more = ""
      if s~chars > 0 then more = s~charIn(1, s~chars)
      s~close
      self~lines(more, file || ", ")
      return problem == ""
    end
    when key == "user" then do
      if count \= 2 | \self~goodName(one) then return .false
      if two~length \= 64 | \two~datatype("X") then return .false
      users[one] = two~lower
    end
    when key == "private" then do
      parse var one ip ":" port
      if count \= 1 | \.WebPolicy~isAddress(ip) | \self~goodPort(port) then return .false
      private~put(one)
    end
    when key == "connect-port" then do
      if count \= 1 | \self~goodPort(one) then return .false
      ports~put(one % 1)
    end
    when key == "exit-address" then do
      if count \= 1 | \.WebPolicy~isAddress(one) then return .false
      exitAddress = one
    end
    when key == "route" then do
      if \self~goodName(one) | one == "direct" then return .false
      parse var two kind
      select
        when kind == "direct" & count = 2 then routes[one] = .array~of("direct")
        when kind == "tcp" & count = 5 then do
          parse var three host ":" port
          if \.WebPolicy~isAddress(host) | \self~goodPort(port) then return .false
          routes[one] = .array~of("tcp", host, port, four, five)
        end
        when kind == "xtp" & count = 6 then routes[one] = .array~of("xtp", three, four, five, six~strip)
        otherwise return .false
      end
    end
    when key == "route-for" then do
      if count \= 2 | \self~goodPattern(one) then return .false
      if \routes~hasIndex(two) then do
        problem = "route-for" one two || ": there is no route" two "above it"
        return .false
      end
      routesFor~append(.array~of(one~lower, two))
    end
    when key == "trackers" then do
      if count \= 1 then return .false
      file = self~beside(one)
      if \.File~new(file)~exists then do
        problem = "the list of trackers is not there:" file
        return .false
      end
      s = .stream~new(file)
      s~open("read")
      do while s~lines > 0
        parse lower value s~lineIn with host "#" .
        host = host~strip
        if host == "" then iterate
        if \.WebPolicy~goodHost(host) then do
          problem = "not a host in" file || ":" host
          return .false
        end
        trackers~put(host)
      end
      s~close
    end
    when key == "tracker" then do
      if count \= 1 | \.WebPolicy~goodHost(one~lower) then return .false
      trackers~put(one~lower)
    end
    when key == "tracker-off" then do
      if count \= 1 | \self~goodPattern(one) then return .false
      trackersOff~append(one~lower)
    end
    when key == "strip-parameter" then do
      if count = 0 then return .false
      do w over value~lower~subWords
        parameters~put(w)
      end
    end
    when key == "cache" then do
      if count \= 3 | \self~goodPattern(one) | \three~datatype("W") then return .false
      if three < 0 | (two \== "*" & two~pos("/") = 0) then return .false
      cachePeriods~append(.array~of(one~lower, two~lower, three % 1))
    end
    when key == "prefetch-off" then do
      if count \= 1 | \self~goodPattern(one) then return .false
      prefetchOff~append(one~lower)
    end
    when key == "no-capture" then do
      if count \= 1 | \self~goodPattern(one) then return .false
      captureOff~append(one~lower)
    end
    when key == "interrogator" then do
      if count \= 2 then return .false
      plugins~append(.array~of(self~beside(one), two))
    end
    otherwise return .false
  end
  return .true

::method goodPort private
  use strict arg p
  if \p~datatype("W") then return .false
  return p >= 1 & p <= 65535
::method goodNic private
  use strict arg n
  return n \== "" & n~length <= 15 & n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-") = 0
::method goodName private
  use strict arg n
  return n \== "" & n~length <= 40 & n~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-_") = 0
::method goodPattern private
  use strict arg p
  return p == "*" | .WebPolicy~goodHost(p~strip("L", "=")~lower)
::method beside private
  expose folder
  use strict arg file
  if file~left(1) == "/" then return file
  return folder || file

::method number unguarded
  expose numbers
  use strict arg which
  return numbers[which]
::method switch unguarded
  expose switches
  use strict arg which
  return switches[which]
::method covered private unguarded
  use strict arg list, host
  do p over list
    if .WebPolicy~covers(p, host) then return .true
  end
  return .false
::method mayPrefetch unguarded
  expose prefetchOff
  use strict arg host
  return \self~covered(prefetchOff, host)
::method mayCapture unguarded
  expose captureOff
  use strict arg host
  return \self~covered(captureOff, host)
::method isPrivateAllowed unguarded
  expose private
  use strict arg ip, port
  return private~hasIndex(ip || ":" || port)
::method mayConnect unguarded
  expose ports
  use strict arg port
  return ports~hasIndex(port % 1)
/* the listed name that covers this host, or "" */
::method trackerOf unguarded
  expose trackers trackersOff
  use strict arg host
  if self~covered(trackersOff, host) then return ""
  rest = host
  do while rest~pos(".") > 0
    if trackers~hasIndex(rest) then return rest
    parse var rest . "." rest
  end
  return ""
/* our own period for this answer in seconds, or "" when we have none */
::method ownPeriod unguarded
  expose cachePeriods
  use strict arg host, type
  do c over cachePeriods
    if \.WebPolicy~covers(c[1], host) then iterate
    if c[2] \== "*" then if c[2] \== type then iterate
    return c[3]
  end
  return ""
::method routeFor unguarded
  expose routesFor
  use strict arg host
  do r over routesFor
    if .WebPolicy~covers(r[1], host) then return r[2]
  end
  return "direct"
/* user names and tokens: the file holds sha256(user:token), and a token is 128 random
   bits (bin/newuser.rex), so the hash tells nothing about it */
::method knows unguarded
  expose users
  use strict arg user, token
  if \users~hasIndex(user) then return .false
  return .TlsNative~sha256(user || ":" || token) == users[user]
::method hasUsers unguarded
  expose users
  return users~items > 0
::requires "WebPolicy.cls"
::requires "TlsOpen.cls"
