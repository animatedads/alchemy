/* cornerman.rex ADDRESS [LABEL] - the Cornerman browser session through the proxy's XTP listener. Code: Claude (Opus 5.6). */
parse arg address label .
port = value("B",, "ENVIRONMENT")
w = value("W",, "ENVIRONMENT")
if label == "" then label = "cornerman"
problem = .XtpAccess~keys(w || "/xtp.keys")
if problem \== "" then do
  say problem
  exit 1
end
rules = .SessionRules~new("site *" || "0a"x || "private 127.0.0.1:" || port || "0a"x || "private 127.0.0.1:" || port + 1)
t = .ProxyTransport~new(.ProxyPlace~xtp("PROXYA", "web.proxy", "tom", value("TOKEN",, "ENVIRONMENT"), label), rules~policy)
s = .BrowserSession~new(rules, .nil, t)
args = .directory~new
args["url"] = address
r = s~perform("fetch", args)
say "== cornerman" r["code"] r["detail"] "proxy:" t~lastAnswer
do l over r["screen"]
  say l
end
t~hangUp
exit 0
::requires "BrowserSession.cls"
::requires "ProxyTransport.cls"
