/* SessionRules.cls - the rules of a browsing session, as a text file.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026, lane
   cornerman-browser.
   One setting on a line, # begins a comment. An unknown word or a bad value
   refuses the whole file: a mistyped rule must not open anything. The words
   about the network are WebPolicy.cls's (site, deny, private, effects,
   page-requests, session-requests, body-bytes, session-bytes, timeout).
   Here: scripts on|off, script-seconds N, script-depth N, tokens N (the most in
   one answer, about), approval-minutes N, script-profiles FILE (beside the rules
   file: which scripts are put out of action, see ScriptProfile.cls), proxy FILE
   (beside the rules file: all traffic goes by the estate's proxy, see TransportChoice.cls).  */

::class SessionRules public
::method module_version class
  return "0.1-dev6"
::method module_lastChanged class
  return "2027-01-01"
::attribute policy get
::attribute scripts get
::attribute scriptSeconds get
::attribute scriptDepth get
::attribute maxTokens get
::attribute approvalMinutes get
::attribute problem get
::attribute proxyFile get             /* "" or the file with the proxy's settings */
::attribute profiles get              /* a .ScriptProfiles, or .nil */

::method fromFile class
  use strict arg file
  if \.File~new(file)~exists then return self~new("rules-file-missing yes")
  s = .stream~new(file)
  s~open("read")
  text = s~charIn(1, s~chars)
  s~close
  return self~new(text, file~left(file~lastPos("/")))

::method init
  expose policy scripts scriptSeconds scriptDepth maxTokens approvalMinutes problem profiles proxyFile
  use strict arg text, folder = ""
  profiles = .nil
  proxyFile = ""
  policy = .WebPolicy~new(1)
  scripts = 1
  scriptSeconds = 10
  scriptDepth = 200
  maxTokens = 6000
  approvalMinutes = 10
  problem = ""
  n = 0
  do line over text~changeStr("0d"x, "")~makeArray("0a"x)
    n = n + 1
    parse var line line "#" .
    if line~strip == "" then iterate
    if line~words \= 2 then return self~bad("line" n || ": a setting is a word and a value")
    parse lower var line key value .
    done = policy~setting(key, value)
    if done = -1 then select
      when key == "scripts" then do
        done = wordpos(value, "on off") > 0
        scripts = value == "on"
      end
      when key == "proxy" then do
        parse var line . name .
        done = verify(name~lower, "abcdefghijklmnopqrstuvwxyz0123456789._-") = 0 & name~left(1) \== "." & proxyFile == ""
        if done & folder == "" then return self~bad("line" n || ": proxy is for a rules file only")
        if done then proxyFile = folder || name
      end
      when key == "script-profiles" then do
        /* a plain name, so that the rules cannot read another folder */
        parse var line . name .
        done = verify(name~lower, "abcdefghijklmnopqrstuvwxyz0123456789._-") = 0 & name~left(1) \== "."
        if done then do
          profiles = .ScriptProfiles~fromFile(folder || name)
          if profiles~problem \== "" then return self~bad(name || ":" profiles~problem)
        end
      end
      when wordpos(key, "script-seconds script-depth tokens approval-minutes") > 0 then do
        done = value~datatype("W")
        if done then done = value > 0
        if done then select
          when key == "script-seconds" then scriptSeconds = value
          when key == "script-depth" then scriptDepth = min(value, 400)
          when key == "tokens" then maxTokens = min(value, 100000)
          otherwise approvalMinutes = value
        end
      end
      otherwise return self~bad("line" n || ": unknown setting" key)
    end
    if done = 0 then return self~bad("line" n || ": bad value for" key || ":" value)
  end

::method setProfiles
  expose profiles
  use strict arg profiles
::method bad private
  expose problem policy
  use strict arg problem
  policy = .WebPolicy~new(1)            /* no site at all */
  return 0

::requires "WebPolicy.cls"
::requires "ScriptProfile.cls"
