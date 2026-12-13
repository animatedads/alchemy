/* Architecture Tom Dyer; implementation ChatGPT. */
b=.RuleBindings~new
b~declare('age','CUSTOMER','age','NUMBER')
p=.DatalogPlugin~new
e=.BusinessRulesEngine~new
call check e~register(p),'register Datalog'
call check e~register(.LiteralDecisionPlugin~new),'mixed library'
o=.directory~new
o['CUSTOMER']=.Customer~new(18)
s='parent(alice,bob). parent(bob,carol). ancestor(X,Y) :- parent(X,Y). ancestor(X,Z) :- parent(X,Y), ancestor(Y,Z). ?- ancestor(alice,Y).'
v=p~validate(s,b)
call check v~status=='VALID','recursive syntax'
g=p~graph(v)
call check g['NODES']~items==5,'static graph nodes'
call check g['SPANS']['c4'][1]==pos('ancestor(X,Z)',s),'source span'
r=run(s)
call check r~status=='OK','recursive execution'
call check r~value~items==2,'two inferred answers'
call check r~value[1]['Y']=='bob' & r~value[2]['Y']=='carol','transitive relation'
call check r~proof['ANSWERS']~items==2,'proof answer links'
call check r~proof['NODES']~items==5,'deduplicated proof nodes'
call check r~proof['EDGES']~items==4,'proof premises'
do id over r~trace
  call check g['SPANS']~hasIndex(id),'trace ID' id
end
r=run('edge(a,b). edge(b,a). edge(a,b). reach(X,Y) :- edge(X,Y). reach(X,Z) :- reach(X,Y), edge(Y,Z). ?- reach(a,Y).')
call check r~status=='OK' & r~value~items==2,'cyclic fixed point'
r=run('pair(a,a). pair(a,b). ?- pair(X,X).')
call check r~value~items==1 & r~value[1]['X']=='a','repeated variable unification'
r=run('p(a). ?- p(b).')
call check r~status=='OK' & r~value~items==0,'no answer not failure'
r=run('p(a). ?- p(a).')
call check r~value~items==1 & r~value[1]~items==0,'ground query true'
r=run('p(a). ?- p(X).')
call check r~value[1]['X']=='a','variable query'
r=run('external age. eligible(X) :- age(X). ?- eligible(18).')
call check r~status=='OK' & r~value~items==1,'native getter fact'
s='external age. ?- age(X).'
r=run(s)
call check r~value[1]['X']=='18','native integer answer'
o=.directory~new
r=run(s)
call check r~status=='UNKNOWN','missing object distinct from no match'
o['CUSTOMER']=.Customer~new(1.5)
r=run(s)
call check r~status=='ERROR','external domain restriction'
call invalid 'p(X). ?- p(X).','UNSAFE_HEAD'
call invalid 'p(X,Y) :- q(X). ?- p(X,Y).','UNSAFE_HEAD'
call invalid 'p(a). ?- p(a,b).','ARITY_MISMATCH'
call invalid 'external missing. ?- missing(X).','UNBOUND_EXTERNAL'
call invalid 'p(a). ?- p(a). q(b).','TRAILING_TOKEN'
call invalid 'p(). ?- p().','EXPECTED_TERM'
call invalid 'p(a-b). ?- p(X).','EXPECTED_TERM'
call invalid 'p(a). ?- p(a), p(b).','EXPECTED_TOKEN'
v=p~validate('p(a). ?- p(',b)
call check v~status=='INCOMPLETE' & v~expected~hasItem('<variable>'),'incomplete term'
c=p~complete('parent(a,b). ?- par',20,b)
call check c['ITEMS']~hasItem('parent'),'predicate completion'
s='external ag'
c=p~complete(s,s~length+1,b)
call check c['ITEMS']~hasItem('age'),'external vocabulary completion'
s='p(X) '
c=p~complete(s,s~length+1,b)
call check c['ITEMS']~hasItem(':-'),'rule body completion'
s='p(a). ?- p(a'
c=p~complete(s,s~length+1,b)
call check c['ITEMS']~hasItem('<constant>'),'term completion'
r=run('p(a). p(b). ?- p(X).')
call check r~value~items==2,'independent execution'
e~library~add(.Rule~new('literal','LITERAL-DECISION','1','ACCEPT'))
call check e~evaluate('literal',o,b)~value=='ACCEPT','mixed plugin dispatch'
r=run('p(a). p(Ax) :- p(Ax). ?- p(X).')
call check r~status=='OK' & r~value~items==1,'self recursion terminates'
r=run('p(X) :- p(X). ?- p(X).')
call check r~status=='OK' & r~value~items==0,'unseeded recursion'
r=run('p(a,b). ?- p(X,Xx).')
call check r~value[1]['X']=='a' & r~value[1]['Xx']=='b','case-sensitive variable identity'
call invalid 'p(a,b). external p. ?- p(X).','UNBOUND_EXTERNAL'
v=p~validate('p(a).',b)
call check v~status=='INCOMPLETE' & v~expected~hasItem('?-'),'query required'
s=''
do i=1 to 45
  s=s||'edge(n'||i||',n'||(i+1)||'). '
end
s=s||'reach(X,Y) :- edge(X,Y). reach(X,Z) :- reach(X,Y), edge(Y,Z). ?- reach(X,Y).'
r=run(s)
call check r~status=='ERROR' & r~trace[1]=='INFERENCE_LIMIT' & r~value==.nil,'bounded inference no partial answer'
t=p~lex('p(X).')
call check t[3][1]=='VARIABLE' & t[3][3]==3,'source-mapped lexical token'
s='external ag'
c=p~complete(s,s~length+1,b)
call check c['CANDIDATES'][1]['INSERT']=='age','structured completion'
r=run('p(a). ?- p(X).')
call check r~valueKind=='RELATION','typed relational result'
r=run('p(a). p(b). ?- p(X).')
row1=.directory~new
row1['X']='b'
row2=.directory~new
row2['X']='a'
expected=.array~of(row1,row2)
cmp=.DatalogAnswerComparator~new
call check cmp~matches(expected,r~value),'unordered relational comparison'
call check \cmp~matches(.array~of(row1,row1),r~value),'multiplicity mismatch'
call check \cmp~matches(.array~new,r~value),'row count mismatch'
suite=.RuleTestSuite~new
suite~add(.RuleTestCase~new('relations','p(a). p(b). ?- p(X).',.Fixture~new,'OK',expected,cmp))
report=suite~run(e,b)
call check report['PASSED']==1 & report['FAILED']==0,'headless relation test'
say 'Datalog assertions:' count 'PASS'
exit 0
run: procedure expose e o b
  use arg s
  e~library~add(.Rule~new(s,'DATALOG','positive-1',s))
  return e~evaluate(s,o,b)
invalid: procedure expose p b count
  use arg s,code
  v=p~validate(s,b)
  call check v~status=='INVALID' & v~code==code,code v~status v~code
  return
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
::requires 'rule_tests.cls'
::class Fixture
::method makeObjects
  return .directory~new
::class Customer
::attribute age get
::method init
  expose age
  use arg age
