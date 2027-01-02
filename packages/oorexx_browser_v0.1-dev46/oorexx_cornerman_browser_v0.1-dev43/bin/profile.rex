/* profile.rex - which scripts of a page can be left out. For the operator.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026, lane
   cornerman-browser.
   rexx profile.rex RULESFILE NAME ADDRESS [PROFILESFILE LIKE]
   Loads the page many times, asking the site once, and writes a proposal for
   the profiles file to standard output and its steps to standard error. Read
   it, put it into the file, and see README. The rules file says which sites
   may be asked. With PROFILESFILE and LIKE, what the profile LIKE in that file
   leaves out is out already.                                              */
parse arg rulesFile name address profilesFile like .
if address == "" then do
  .stderr~lineout("rexx profile.rex RULESFILE NAME ADDRESS [PROFILESFILE LIKE]")
  exit 2
end
rules = .SessionRules~fromFile(rulesFile)
if rules~problem \== "" then do
  .stderr~lineout("the rules file is refused:" rules~problem)
  exit 2
end
settings = .ProxySettings~forRules(rules)
if settings~identityHash \== .nil~identityHash then settings~installKeys
transport = .TransportChoice~make(rules, settings, .RexxmasBrowser~userAgent)
r = .ScriptRecorder~new(transport, .BrowserLog~new("", 1))
if like \== "" then do
  all = .ScriptProfiles~fromFile(profilesFile)
  if all~problem \== "" | all~named(like)~identityHash == .nil~identityHash then do
    .stderr~lineout("no profile" like "there:" all~problem)
    exit 2
  end
  r~base = all~named(like)
end
if \r~record(address) then exit 1
host = .WebUrl~parseURL(address)["host"]
do line over r~proposal(name, host, like)
  say line
end
exit 0
::requires "TransportChoice.cls"
::requires "BrowserSession.cls"
::requires "BrowserLog.cls"
::requires "WebTransport.cls"
::requires "WebUrl.cls"
::requires "ScriptRecorder.cls"
