/* TransportChoice.cls - by which way a session's traffic goes out: direct, or by
   the estate's proxy (oorexx_cornerman_proxy).
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027, lane cornerman-browser.

   The line "proxy FILE" in the rules says that the proxy is used and names a file
   beside the rules. Without the line nothing changes. With it nothing ever goes
   direct: settings that are refused, a class that is missing and a proxy that does not
   answer all mean that no page comes.

   The file holds the user's token, so only its owner may read it. One setting on a line:
     tcp IP:PORT            the proxy's listener, or
     xtp PEER SERVICE
     user NAME
     token TOKEN            from the proxy's bin/newuser.rex
     route NAME             leave by this route of the proxy
     keys on|off            on: the keys of each HTTPS connection are passed back to
                            the proxy, so that what was read can be searched there
                            (Tom Dyer, 31 Dec 2026). off when it is not
                            said (Tom Dyer, 1 Jan 2027, by lane cornerman-proxy)
     xtp-keys FILE          the key file of this end, beside this one
     tcp-clear on|off       on: TCP to another machine, where token and pages go in clear

   ProxyTransport.cls is the proxy package's and is looked for on REXX_PATH.      */

::class ProxySettings public
::constant module_version "0.1-dev33"
::constant module_lastChanged "2027-01-01"
::attribute problem get
::attribute kind get
::attribute user get
::attribute keys get
/* .nil when the rules name no proxy. Read it before the worker becomes its user:
   after that the file is not open to it */
::method forRules class
  use strict arg rules
  if rules~proxyFile == "" then return .nil
  return self~new(rules~proxyFile)
::method init
  expose problem kind one two user token route keys xtpKeys
  use strict arg file
  kind = ""; one = ""; two = ""; user = ""; token = ""; route = ""; keys = 0; xtpKeys = ""
  clear = 0
  problem = self~closed(file)
  if problem \== "" then return
  text = .BrowserFiles~read(file)
  if text~identityHash == .nil~identityHash then do
    problem = "the proxy's settings cannot be read"
    return
  end
  seen = .set~new
  n = 0
  do line over text~changeStr("0d"x, "")~makeArray("0a"x)
    n = n + 1
    parse var line line "#" .
    if line~strip == "" then iterate
    parse var line key value more .
    key = key~lower
    if value == "" | (more \== "" & key \== "xtp") | line~words > 3 then signal wrong
    if seen~hasIndex(key) then signal wrong
    seen~put(key)
    select
      when key == "tcp" then do
        parse var value one ":" two
        if \.WebPolicy~isAddress(one) | \two~datatype("W") then signal wrong
        if two < 1 | two > 65535 | kind \== "" then signal wrong
        kind = "tcp"
      end
      when key == "xtp" then do
        if more == "" | kind \== "" | \self~plain(value) | \self~plain(more) then signal wrong
        kind = "xtp"; one = value; two = more
      end
      when key == "user" then do
        if \self~plain(value) then signal wrong
        user = value
      end
      when key == "token" then do
        if value~pos(":") > 0 then signal wrong
        token = value
      end
      when key == "route" then do
        if \self~plain(value) then signal wrong
        route = value
      end
      when key == "keys" | key == "tcp-clear" then do
        if wordpos(value~lower, "on off") = 0 then signal wrong
        if key == "keys" then keys = value~lower == "on"
        else clear = value~lower == "on"
      end
      when key == "xtp-keys" then do
        if \self~plain(value) | value~left(1) == "." then signal wrong
        xtpKeys = file~left(file~lastPos("/")) || value
      end
      otherwise signal wrong
    end
  end
  if kind == "" then problem = "the proxy's settings name no proxy (tcp or xtp)"
  else if user == "" | token == "" then problem = "the proxy's settings need a user and a token"
  else if kind == "tcp" & one~left(4) \== "127." & \clear then problem = "the proxy is on another machine: use xtp, or say tcp-clear on"
  else if xtpKeys \== "" then problem = self~closed(xtpKeys)
  return
  wrong:                                  /* the line is not repeated: it may hold the token */
  problem = "line" n "of the proxy's settings is not right"
  return
::method plain private
  use strict arg word
  return word~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-") = 0
/* "" when the file is there and open to its owner only */
::method closed private
  use strict arg file
  name = file~substr(file~lastPos("/") + 1)
  call SysFileTree file, "found.", "F"
  if found.0 \= 1 then return "there is no file" name
  rights = ""
  do w over found.1~space~makeArray(" ")
    if w~length >= 10 then if w~verify("-rwxsStTl.+") = 0 then do
      rights = w
      leave
    end
  end
  if rights == "" then return "the rights of" name "cannot be seen"
  if rights~substr(5, 6) \== "------" then return name "is open to others: chmod 600 it"
  return ""
/* in the process that talks to the proxy, while it may still read the key file */
::method installKeys
  expose problem kind xtpKeys
  if problem \== "" | kind \== "xtp" | xtpKeys == "" then return
  signal on syntax name failed
  said = self~theirs("XtpAccess")~keys(xtpKeys)
  if said \== "" then problem = "the XTP keys are refused"
  return
  failed:
  problem = "XTP cannot be used here:" condition("O")["MESSAGE"]
::method theirs private                 /* a class of the proxy's package */
  expose package
  use strict arg name
  if \var("package") then package = .context~package~loadPackage("ProxyTransport.cls")
  return package~findClass(name)
/* A session of the proxy is one account's: what it reads is searched and kept apart.
   The name says nothing about the account. */
::method label class
  use strict arg account
  if account == "" then return ""
  return "b" || .BrowserFiles~digest("cornerman-browser" account)~left(24)
::method transport
  expose problem kind one two user token route keys
  use strict arg policy, account
  if problem \== "" then return .NoTransport~new(policy, problem)
  signal on syntax name failed
  place = self~theirs("ProxyPlace")
  label = .ProxySettings~label(account)
  if kind == "xtp" then place = place~xtp(one, two, user, token, label, route)
  else place = place~tcp(one, two, user, token, label, route)
  t = self~theirs("ProxyTransport")~new(place, policy)
  if keys then t~passKeys = .true
  else t~passKeys = .false
  return t
  failed:
  return .NoTransport~new(policy, "ProxyTransport.cls cannot be used:" condition("O")["MESSAGE"])
/* for the log: no token */
::method describe
  expose kind one two user route keys
  use strict arg account = ""
  who = user
  label = .ProxySettings~label(account)
  if label \== "" then who = who || "+" || label
  if route \== "" then who = who || "@" || route
  return "by the proxy" kind one two "as" who || "; HTTPS keys passed back:" word("no yes", keys + 1)

::class TransportChoice public
::constant module_version "0.1-dev33"
::constant module_lastChanged "2027-01-01"
::method make class
  use strict arg rules, settings, userAgent, account = ""
  if rules~proxyFile == "" then t = .WebTransport~new(rules~policy)
  else if settings~identityHash == .nil~identityHash then t = .NoTransport~new(rules~policy, "the proxy's settings were not read")
  else t = settings~transport(rules~policy, account)
  t~userAgent = userAgent
  return t
/* lets go of connections that wait to be used again */
::method done class
  use strict arg transport
  if transport~hasMethod("hangUp") then transport~hangUp

/* the rules are asked as always; what they allow does not leave */
::class NoTransport public subclass WebTransport
::method module_version class unguarded
  return "0.1-dev1"
::method module_lastChanged class unguarded
  return "2027-01-01"
::method init
  expose why
  use strict arg policy, why
  self~init:super(policy)
::method viaPlain private unguarded
  expose why
  use strict arg outcome, url, ip, method, reqBody, headers
  outcome["error"] = "no way out:" why
::method viaTls private unguarded
  expose why
  use strict arg outcome, url, ip, method, reqBody, headers
  outcome["error"] = "no way out:" why

::requires "WebTransport.cls"
::requires "WebPolicy.cls"
::requires "BrowserFiles.cls"
