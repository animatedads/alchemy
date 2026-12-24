n=0
do plan over .array~of("read 1 ERR 4;read 1 CAP 1","open 1 CAP 3","read 2 ERR 0","read 0 EOF 0","poll 1 TIMEOUT 1","write 1 EOF 0","open 1 TYPO 0","read X ERR 4")
  ok=refuses(plan)
  if \ok then do; say "FAIL" plan; exit 1; end
  n=n+1
end
e=.IoEnvironment~new("read 1 ERR 4;read 2 CAP 1;poll 1 TIMEOUT 0")
if e~plan("read",2)\=="CAP 1" then exit 1
say n+1 "plan validation assertions passed"
exit 0
::routine refuses
  use arg plan
  signal on syntax name refused
  e=.IoEnvironment~new(plan)
  return .false
  refused:
  return faultFrom(condition("O"))~code=="IO_TEST_PLAN"
::requires "IoEnvironment.cls"
