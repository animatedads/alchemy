/* proxy.rex RULESFILE [LOGFILE] - runs one proxy until a signal (TERM, INT). Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse arg file logfile
if file == "" then do
  say "usage: rexx bin/proxy.rex RULESFILE [LOGFILE]"
  exit 2
end
signal on syntax name failed
rules = .ProxyRules~fromFile(file)
if rules~problem \== "" then do
  say "the rules are not usable:" rules~problem
  exit 2
end
server = .ProxyServer~new(rules, .ProxyLog~new(logfile~strip, logfile == ""))
server~listen
say "READY" rules~name
/* ooRexx notices a signal between two clauses: short sleeps, and no waiting for input here */
signal on halt name over
do forever
  call SysSleep 0.5
end
over:
/* a second signal must not break the stopping off halfway */
call on halt name again
server~stop
exit 0
failed:
say "failed:" condition("O")~message
exit 1
again:
return
::requires "ProxyServer.cls"
