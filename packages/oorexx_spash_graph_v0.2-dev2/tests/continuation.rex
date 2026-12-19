/* Synthetic source-bound continuation regression. */
bins=.array~of(8,1,1)
a=.SpashObservation~new('fixture',0,100,1000,0,400,100,200,bins,10,.nil,'M','F')
b=.SpashObservation~new('fixture',110,100,1000,0,400,100,200,bins,10,.nil,'M','F')
c=.SpashObservation~new('fixture',220,100,1000,0,400,100,200,bins,10,.nil,'M','OTHER')
g=.SpashGraph~new(.86,.78,80)
g~add(a); g~add(b); g~add(c)
edges=g~edges
if edges~items<>1 then do
  say 'FAIL expected one edge, got' edges~items
  exit 1
end
if edges[1]~at('FROM')\==a~id | edges[1]~at('TO')\==b~id then exit 1
/* Public edge records must not modify the graph's stored evidence. */
edges[1]~put('FORGED','TO')
fresh=g~edges
if fresh[1]~at('TO')\==b~id then do
  say 'FAIL caller modified internal edge'
  exit 1
end
say 'PASS detached edge records'
say 'PASS same method and foundation continues'
say 'PASS changed foundation excluded'
d=.SpashObservation~new('fixture',580,200,2000,0,400,100,200,bins,10,.nil,'M','F')
h=.SpashGraph~new(.86,.78,80)
h~add(b); h~add(d)
if h~edges~items<>0 then do
  say 'FAIL changed rate admitted'
  exit 1
end
say 'PASS changed rate excluded'
p=g~bestPath
if p~items<>2 then exit 1
plan=g~replayPlan(p)
if plan~items<>2 then exit 1
say 'PASS admitted path and replay plan'
exit 0
::requires 'SpashGraph.cls'
