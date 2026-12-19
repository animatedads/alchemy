/* Independent expected replies; actual GridWorld and accepted engine. */
parse arg requests expected
svc=.ImapScopedMembershipService~new
cache=.directory~new
do i=1 to 16
  request=linein(requests); want=linein(expected)
  w=.GridWorld~new(.false,"r"||i,cache)
  actual=svc~handle(request,w)
  if actual\==want then do; say "FAIL" i actual "expected" want; exit 1; end
  if wordpos(i,"8 9 10 11 13 14 15 16")>0 then do
    if w~writes~items<>0 then do; say "FAIL no-op wrote a version" i; exit 1; end
  end
  else if w~writes~items<>1 then do; say "FAIL expected one version" i; exit 1; end
  do x over w~writes; cache[x[1]]=x[2]; end
  /* Fresh service on every command; restoration must not couple scopes. */
  restored=svc~state; svc=.ImapScopedMembershipService~new; svc~state=restored
end
call stream requests,"c","close"; call stream expected,"c","close"
if cache~items<>3 | svc~state\=="IMAP-SCOPED/1 111" then exit 1
say "PASS 16 independent expected replies and three object scopes"
exit 0
::requires "ImapScopedMembershipService.cls"
::requires "GridService.cls"
