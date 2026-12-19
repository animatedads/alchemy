/* xtp_oorexx.rex MODE ROUTE -- the ooRexx end of the cREXX/ooRexx XTP session test, with XTP dev38's XtpSession.
   MODE listen: accept one session on ROUTE, read one message, answer "pong:" and it.
   MODE open:   open ROUTE, send "ping from ooRexx", print the answer.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17 Dec 2026. */
parse arg mode route .
if mode=="listen" then do
  l=.XtpSessionListener~new(route, "queue.transport")
  s=l~accept(20000)
  if s==.nil then do; say "ooRexx: no session"; exit 1; end
  m=s~readMessage(10000)
  say "ooRexx got:" m
  ignore=s~writeMessage("pong:"m)
  ignore=s~close(2000); ignore=l~close
  exit 0
end
s=.XtpSession~open(route, "queue.transport", 3000, "none")
ignore=s~writeMessage("ping from ooRexx é")
say "ooRexx got back:" s~readMessage(10000)
ignore=s~close(2000)
exit 0
::requires "XtpSession.cls"
