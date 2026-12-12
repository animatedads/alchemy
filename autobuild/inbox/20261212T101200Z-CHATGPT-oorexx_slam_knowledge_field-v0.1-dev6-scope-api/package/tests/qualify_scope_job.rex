data=''
do i=1 to 40
  data||='0'||'0a'x||'3'||'0a'x
end
do rows over .Array~of(1,3,7,80)
  j=.ScopeJob~new(data,rows)
  total=j~zero
  do step=1 to j~steps
    total=j~add(total,j~compute(step))
  end
  if j~report(total) \== 'verified=40 excluded=40' then exit 1
end
say 'ScopeJob deterministic reduction: 4/4 PASS'
exit 0
::requires 'tests/ScopeJob.cls'
