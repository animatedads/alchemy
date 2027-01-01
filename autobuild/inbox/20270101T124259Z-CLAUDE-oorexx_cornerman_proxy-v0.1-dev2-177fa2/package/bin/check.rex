/* check.rex RULESFILE - looks at everything that the proxy needs, and opens no listener. For a service MI, which runs it
   before the proxy. One line for each thing; the last is PROXY CHECK PASS or PROXY CHECK FAIL. No token or key is shown.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027. */
parse arg file .
.local~bad = 0
signal on syntax name broken
rules = .ProxyRules~fromFile(file)
call tell "rules", file rules~problem, rules~problem == ""
if .bad > 0 then call ending
call tell "users", "at least one", rules~hasUsers
call tell "listeners", rules~listeners~items, rules~listeners~items > 0
call tell "OpenSSL", "a hash and a random number", .TlsNative~sha256("abc")~left(8) == "ba7816bf" & .TlsNative~random(16)~length = 16
call tell "certificates", .WebTransport~new~caFile, .File~new(.WebTransport~new~caFile)~exists
if rules~switch("SEARCH") then do
  x = .TextExtender~new
  i = .TextIndex~new(x~language)
  dummy = i~add("The mice ate the ledger.")
  call tell "dictionary", "finds mice by mouse", i~search(x~argument('"mouse"'))~items = 1
end
xtp = .false
do l over rules~listeners
  if l[1] == "xtp" then xtp = .true
end
if xtp then do
  p = .XtpAccess~routes(rules~xtpPeers, "/tmp/" || rules~name || ".xtp-routes")
  call tell "XTP routes", rules~xtpPeers~items p, p == ""
  p = ""
  if rules~xtpKeys \== "" then p = .XtpAccess~keys(rules~xtpKeys)
  call tell "XTP keys", p, p == ""
  call tell "XTP library", "loads", .XtpAccess~package \== .nil
end
call ending
broken:
call tell "program", condition("O")~message, 0
call ending
tell: procedure
  use arg what, detail, good
  say "PROXY CHECK" word("FAIL ok", 1 + (good == 1)) what || ":" detail
  if \good then .local~bad = .bad + 1
  return
ending:
  say "PROXY CHECK" word("PASS FAIL", 1 + (.bad > 0))
  exit .bad > 0
::requires "ProxyServer.cls"
