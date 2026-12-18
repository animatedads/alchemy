/* Architecture: Tom Dyer. Implementation: ChatGPT. */
count=0
e=.BusinessRulesEngine~new;l=e~library;b=.RuleBindings~new;o=.directory~new
p=.NormativeRulePlugin~new
call check e~register(p),'plugin registered'
call check e~register(.FeelDecisionPlugin~new),'FEEL coexists'
call check b~declare('clock.today','CLOCK','value','NUMBER'),'clock binding'
call check b~declare('invoice.approved','INVOICE','approved','NUMBER'),'condition binding'
call check b~declare('invoice.hold','INVOICE','hold','NUMBER'),'exception binding'
call check b~declare('invoice.paid','INVOICE','paid','NUMBER'),'observation binding'
s='oblige pay from 20260101 until 20261231 asof clock.today when invoice.approved unless invoice.hold by 20261215 observed invoice.paid'
v=p~validate(s,b)
call check v~status=='VALID','valid obligation'
call check p~validate('oblige ',b)~status=='INCOMPLETE','incomplete action'
call check p~validate(s||' extra',b)~status=='INVALID','trailing token'
call check p~validate(s~changeStr('20260101','20260230'),b)~status=='INVALID','invalid calendar date'
call check p~validate(s~changeStr('20260101','20270101'),b)~code=='REVERSED_WINDOW','reversed effective dates'
call check p~validate(s~changeStr('20261215','20270101'),b)~code=='DEADLINE_OUTSIDE_WINDOW','deadline after window'
call check p~validate(s~changeStr('20261215','20251231'),b)~code=='DEADLINE_OUTSIDE_WINDOW','deadline before window'
call check p~validate(s~changeStr('invoice.approved','invoice.unbound'),b)~status=='INVALID','unknown binding'
call check p~validate(s~changeStr('pay','"pay"'),b)~status=='INVALID','action is identifier'
call check p~validate('permit release from 20260229',b)~status=='INVALID','nonleap date rejected'
call check p~validate('permit release from 20280229',b)~status=='INCOMPLETE','leap date accepted'
c=p~complete('ob',3,b)
call check c['ITEMS']~items==1 & c['ITEMS'][1]=='oblige','modality completion'
c=p~complete('oblige pay from ',17,b)
call check c['ITEMS'][1]=='<date>' & c['CANDIDATES'][1]['INSERT']==.nil,'date placeholder'
pre='oblige pay from 20260101 until 20261231 asof clock.today when invoice.a'
c=p~complete(pre,pre~length+1,b)
call check c['ITEMS'][1]=='invoice.approved','object path completion'
g=p~graph(v)
call check g['NODES']~items==7,'seven graph nodes'
span=g['SPANS']['DEADLINE']
call check s~substr(span[1],span[2])=='by 20261215','deadline source span'
call check p~graph(p~validate('oblige',b))==.nil,'invalid graph not fabricated'
call check l~add(.ObligationRule~new('pay','NORMATIVE','snapshot-1',s,'8')),'obligation stored'
q='prohibit release from 20260101 until 20261231 asof clock.today when always unless invoice.hold observed invoice.paid'
call check l~add(.ProhibitionRule~new('release','NORMATIVE','snapshot-1',q)),'prohibition stored'
q='permit review from 20260101 until 20261231 asof clock.today when always unless never'
call check l~add(.Rule~new('review','NORMATIVE','snapshot-1',q)),'permission stored'
o['CLOCK']=.Clock~new(20261215);o['INVOICE']=.Invoice~new(1,0,0)
r=e~evaluate('pay',o,b)
call check r~status=='OK' & r~value~state=='PENDING','inclusive deadline pending'
call check r~value~applicable & \r~value~violation,'pending not violation'
call check r~revision=='8','revision evidence'
call check r~value~due==20261215 & r~value~asOf==20261215,'date evidence'
call check r~trace~hasItem('OBSERVED') & r~trace~hasItem('OUTCOME'),'visited trace'
o['CLOCK']=.Clock~new(20261216)
r=e~evaluate('pay',o,b)
call check r~status=='OK' & r~value~state=='VIOLATED' & r~value~violation,'overdue is finding not error'
o['INVOICE']=.Invoice~new(1,0,20261215)
call check e~evaluate('pay',o,b)~value~state=='FULFILLED','paid on deadline'
o['INVOICE']=.Invoice~new(1,0,20261216)
call check e~evaluate('pay',o,b)~value~state=='VIOLATED','late performance remains violation'
o['INVOICE']=.Invoice~new(1,0,20251231)
call check e~evaluate('pay',o,b)~value~state=='VIOLATED','pre-window observation not fulfillment'
o['INVOICE']=.Invoice~new(0,.nil,.nil)
r=e~evaluate('pay',o,b)
call check r~value~state=='NOT_APPLICABLE' & \r~value~applicable,'condition false'
call check \r~trace~hasItem('EXCEPTION') & \r~trace~hasItem('OBSERVED'),'short circuit condition'
o['INVOICE']=.Invoice~new(1,1,.nil)
r=e~evaluate('pay',o,b)
call check r~value~state=='EXCUSED' & \r~value~applicable,'exception applies'
call check \r~trace~hasItem('OBSERVED'),'short circuit exception'
o['INVOICE']=.Invoice~new(1,0,.nil)
call check e~evaluate('pay',o,b)~status=='UNKNOWN','missing observation not nonperformance'
o['INVOICE']=.Invoice~new(1,0,20261217)
call check e~evaluate('pay',o,b)~trace~hasItem('FUTURE_OBSERVATION'),'future evidence rejected'
o['INVOICE']=.Invoice~new(1,0,20261131)
call check e~evaluate('pay',o,b)~trace~hasItem('INVALID_OBSERVATION_DATE'),'bad evidence date'
o['INVOICE']=.Invoice~new(2,0,0)
call check e~evaluate('pay',o,b)~trace~hasItem('INVALID_FLAG'),'invalid flag'
o['CLOCK']=.Clock~new(20261301)
call check e~evaluate('pay',o,b)~trace~hasItem('INVALID_ASOF'),'invalid asof'
o['CLOCK']=.Clock~new(20270101)
r=e~evaluate('pay',o,b)
call check r~value~state=='INACTIVE' & \r~value~applicable,'outside effective window'
call check \r~trace~hasItem('CONDITION'),'inactive does not read condition'
o['CLOCK']=.Clock~new(20260101);o['INVOICE']=.Invoice~new(1,0,0)
call check e~evaluate('release',o,b)~value~state=='PROHIBITED','unperformed prohibited action'
o['INVOICE']=.Invoice~new(1,0,20260101)
call check e~evaluate('release',o,b)~value~state=='VIOLATED','prohibited action observed'
call check e~evaluate('review',o,b)~value~state=='PERMITTED','explicit permission'
call check b~declarePath('pay.violation','RULE:pay',.array~of('value','violation'),'NUMBER'),'cross-language finding binding'
call check l~add(.Rule~new('escalate','FEEL','1.5-profile1','if pay.violation = 1 then "escalate" else "routine"')),'consumer added'
call check l~dependsOn('escalate','pay'),'dependency registered'
o['CLOCK']=.Clock~new(20261216);o['INVOICE']=.Invoice~new(1,0,0)
e~monitor=.RuleMonitor~new(10)
r=e~evaluatePlan(.array~of('escalate'),o,b)
call check r['STATUS']=='OK','violation does not block plan'
call check r['RESULTS']['escalate']~value=='escalate','FEEL consumes normative finding'
call check e~monitor~snapshot['EVENTS']~items==2,'monitor records both stages'
ms=e~monitor~snapshot
call check ms['EVENTS'][1]['FINDING']['STATE']=='VIOLATED','monitor exposes finding state'
call check ms['EVENTS'][1]['FINDING']['VIOLATION']==1,'monitor exposes violation flag'
ms['EVENTS'][1]['FINDING']['STATE']='changed'
call check e~monitor~snapshot['EVENTS'][1]['FINDING']['STATE']=='VIOLATED','finding snapshot copied'
call check \ms['EVENTS'][2]~hasIndex('FINDING'),'ordinary result unchanged'
o['INVOICE']=.Invoice~new(1,0,.nil)
r=e~evaluatePlan(.array~of('escalate'),o,b)
call check r['RESULTS']['escalate']~status=='BLOCKED','unknown blocks dependent'
say 'PASS all' count 'normative checks'
exit 0
check:
  use strict arg condition,label
  if \condition then do
    say 'FAIL' label;exit 1
  end
  count+=1;say 'PASS' label;return
::requires 'normative_rules.cls'
::class Clock
::attribute value get
::method init
  expose value
  use strict arg value
::class Invoice
::attribute approved get
::attribute hold get
::attribute paid get
::method init
  expose approved hold paid
  use strict arg approved,hold,paid
