/* Architecture Tom Dyer; implementation ChatGPT. */
b=.RuleBindings~new
e=.BusinessRulesEngine~new
p=.DatalogRelationPlugin~new
call check e~register(p),'register relation profile'
call check e~register(.DatalogPlugin~new),'old profile retained'
call check e~register(.FeelExpressionPlugin~new),'FEEL profile retained'
root=.Entity~new('holding',100)
a=.Entity~new('subsidiary',20)
z=.Entity~new('division',4)
root~child=a
a~child=z
z~child=root
rows=.array~of(root,a,z,root)
org=.Organisation~new(rows)
o=.directory~new
o['ORG']=org
o['ROOT']=root
chain=.array~of('child','balance')
call check b~declarePath('customer.child.balance','ROOT',chain,'NUMBER'),'nested scalar declaration'
chain[1]='mutate'
cols=.array~of(.array~of('identity'),.array~of('child','identity'))
cc=.array~of('members')
call check b~declareRelation('owns','ORG',cc,cols),'native relationship declaration'
cc[1]='mutate'
cols[2][1]='mutate'
call check b~relationArity('owns')==2,'arity published'
call check b~relationNames~hasItem('owns'),'relation vocabulary'
call check \b~paths~hasItem('owns'),'scalar vocabulary remains separate'
call check \b~declare('owns','ROOT','balance','NUMBER'),'duplicate across binding kinds'
call check \b~declareRelation('customer.child.balance','ORG',cc,cols),'reverse duplicate'
call check \b~declarePath('bad','ROOT',.array~of('a b'),'NUMBER'),'reject invalid getter chain'
call check \b~declareRelation('bad','ORG',.array~new,.array~new),'reject zero columns'
call check b~examine('customer.child.balance',o)[2]=='20','nested examination, declaration copy'
copy=b~binding('customer.child.balance')
copy[2][1]='mutate'
call check b~examine('customer.child.balance',o)[2]=='20','binding snapshot copy'
e~library~add(.Rule~new('nested','FEEL','1.5-profile2','customer.child.balance + 1'))
r=e~evaluate('nested',o,b)
call check r~status=='OK' & r~value=='21','FEEL nested scalar execution'
s='external owns. controls(X,Y) :- owns(X,Y). controls(X,Z) :- controls(X,Y), owns(Y,Z). ?- controls(holding,Y).'
v=p~validate(s,b)
call check v~status=='VALID','relation arity in parser'
call check p~graph(v)['SPANS']~hasIndex('c1'),'static external source span'
r=run(s)
call check r~status=='OK','native network evaluation'
call check r~value~items==3,'cyclic native network fixed point'
values=.set~new
do row over r~value
  values~put(row['Y'])
end
call check values~hasIndex('division') & values~hasIndex('subsidiary') & values~hasIndex('holding'),'transitive native relationships'
call check r~proof['ANSWERS']~items==3,'proof links'
call check r~proof['NODES']~items==12,'duplicate input facts eliminated'
call check root~calls==0 & a~calls==0 & z~calls==0,'no undeclared mutation invoked'
v=p~validate('external owns. ?- owns(X).',b)
call check v~status=='INVALID' & v~code=='ARITY_MISMATCH','relation arity enforcement'
v=.DatalogPlugin~new~validate(s,b)
call check v~status=='INVALID' & v~code=='UNBOUND_EXTERNAL','old profile cannot select new relation'
s='external ow'
c=p~complete(s,s~length+1,b)
call check c['ITEMS']~hasItem('owns'),'completion uses declared relation'
o['ORG']=.Organisation~new(.array~new)
r=run('external owns. ?- owns(X,Y).')
call check r~status=='OK' & r~value~items==0,'empty collection is not unknown'
o~remove('ORG')
r=run('external owns. ?- owns(X,Y).')
call check r~status=='UNKNOWN','missing collection root'
o['ORG']=.Organisation~new('not an array')
r=run('external owns. ?- owns(X,Y).')
call check r~status=='ERROR' & r~trace[2]=='RELATION_NOT_ARRAY','wrong collection type'
sparse=.array~new
sparse[2]=root
o['ORG']=.Organisation~new(sparse)
r=run('external owns. ?- owns(X,Y).')
call check r~status=='UNKNOWN' & r~trace[2]=='MISSING_ROW','sparse array not silently skipped'
a~child=.nil
o['ORG']=.Organisation~new(rows)
r=run('external owns. ?- owns(X,Y).')
call check r~status=='UNKNOWN' & r~value==.nil & r~proof['NODES']~items==0,'nil relationship no partial external facts'
a~child=z
z~identity='Invalid:atom'
r=run('external owns. ?- owns(X,Y).')
call check r~status=='ERROR' & r~trace[2]=='EXTERNAL_DOMAIN' & r~proof['NODES']~items==0,'reject out-of-domain atom before insertion'
z~identity='division'
call check b~declareRelation('values','VALUES',.array~new,.array~of(.array~new)),'direct array of scalars'
o['VALUES']=.array~of('alpha','beta','alpha')
r=run('external values. ?- values(X).')
call check r~status=='OK' & r~value~items==2,'direct scalar array projection'
call check b~declareRelation('missing','ORG',.array~of('members'),.array~of(.array~of('notAMethod'))),'missing getter allowed at declaration'
r=run('external missing. ?- missing(X).')
call check r~status=='ERROR' & r~trace[2]=='MISSING_METHOD','missing getter diagnosed'
call check b~declareRelation('explode','ORG',.array~of('members'),.array~of(.array~of('explode'))),'throwing getter declared'
r=run('external explode. ?- explode(X).')
call check r~status=='ERROR' & r~trace[2]=='EXAMINATION_FAILED','getter condition diagnosed'
large=.array~new
do i=1 to 2049
  large~append('x')
end
o['VALUES']=large
r=run('external values. ?- values(X).')
call check r~status=='ERROR' & r~trace[2]=='RELATION_LIMIT','collection row limit before projection'
say 'Relation assertions:' count 'PASS'
exit 0
run: procedure expose e o b
  use arg s
  e~library~add(.Rule~new(s,'DATALOG','positive-2',s))
  return e~evaluate(s,o,b)
check: procedure expose count
  use arg ok,label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  if count=='COUNT' then count=0
  count+=1
  say 'PASS' label
  return
::requires 'datalog_rules.cls'
::requires 'feel_expression.cls'
::class Entity
::attribute identity
::attribute balance get
::attribute child
::attribute calls get
::method init
  expose identity balance child calls
  use strict arg identity,balance
  child=.nil
  calls=0
::method mutate
  expose calls
  calls+=1
  return self
::method explode
  raise syntax 93.900 array('test getter failure')
::class Organisation
::attribute members get
::method init
  expose members
  use strict arg members
