/* Architecture Tom Dyer; implementation ChatGPT. */
count=0
e=.BusinessRulesEngine~new
l=e~library
call check e~register(.FeelExpressionPlugin~new),'FEEL registered'
call check e~register(.DatalogPlugin~new),'Datalog registered'
call check e~register(.LiteralDecisionPlugin~new),'literal registered'
b=.RuleBindings~new
o=.directory~new
e~monitor=.RuleMonitor~new(100)
call check b~declare('input.age','INPUT','age','NUMBER'),'native input'
call check b~declare('age','RULE:age','value','NUMBER'),'FEEL result binding'
call check b~declarePath('answer.count','RULE:infer',.array~of('value','items'),'NUMBER'),'Datalog collection result binding'
call check l~add(.Rule~new('age','FEEL','1.5-profile2','input.age + 1','7')),'upstream rule'
call check l~add(.Rule~new('infer','DATALOG','positive-1','external age. eligible(X) :- age(X). ?- eligible(X).','4')),'inference rule'
call check l~add(.Rule~new('final','FEEL','1.5-profile2','if answer.count > 0 then "approve" else "refer"','3')),'downstream rule'
call check l~add(.Rule~new('other','LITERAL-DECISION','1','ACCEPT')),'independent branch'
call check l~dependsOn('infer','age'),'first edge'
call check l~dependsOn('final','infer'),'second edge'
call check \l~dependsOn('final','infer'),'duplicate rejected'
call check \l~dependsOn('age','age'),'self edge rejected'
call check \l~dependsOn('age','missing'),'unknown prerequisite rejected'
call check \l~dependsOn('missing','age'),'unknown consumer rejected'
p=l~dependencyPlan(.array~of('final','age','final'))
call check p~status=='OK','transitive plan'
call check p~order~items==3,'deduplicated diamond closure'
call check p~order[1]=='age' & p~order[2]=='infer' & p~order[3]=='final','topological ordering'
call check p~prerequisites('final')[1]=='infer','direct dependency only'
g=p~graph
call check g['NODES']~items==3 & g['EDGES']~items==2,'graph closure'
call check l~dependencyGraph['NODES']~items==4,'full library graph includes isolated rule'
copy=p~order;copy[1]='fake'
call check p~order[1]=='age','order defensive copy'
copy=l~prerequisites('infer');copy[1]='fake'
call check l~prerequisites('infer')[1]=='age','dependency defensive copy'
copy=p~graph;copy['EDGES'][1][1]='fake'
call check p~graph['EDGES'][1][1]\=='fake','graph defensive copy'
o['INPUT']=.Subject~new(20)
r=e~evaluatePlan(.array~of('final','other'),o,b)
call check r['STATUS']=='OK','cross-language plan completed'
call check r['RESULTS']['age']~value==21,'FEEL numeric result'
call check r['RESULTS']['infer']~value[1]['X']==21,'Datalog receives actual upstream numeric result'
call check r['RESULTS']['final']~value=='approve','FEEL consumes relational count'
call check r['RESULTS']['other']~value=='ACCEPT','independent branch'
call check r['RESULTS']['age']~revision=='7','revision evidence retained'
call check r['ORDER'][1]=='age' & r['ORDER'][2]=='infer' & r['ORDER'][3]=='final','deterministic ready order'
call check o~allIndexes~items==1,'no caller mutation'
call check e~monitor~snapshot['EVENTS']~items==4,'one monitor event per rule'
o['INPUT']=.Subject~new(.nil)
r=e~evaluatePlan(.array~of('final','other'),o,b)
call check r['STATUS']=='RULE_FAILURE','aggregate failure'
call check r['RESULTS']['age']~status=='UNKNOWN','missing upstream'
call check r['RESULTS']['infer']~status=='BLOCKED','direct dependent blocked'
call check r['RESULTS']['final']~status=='BLOCKED','transitive dependent blocked'
call check r['RESULTS']['final']~trace[1]=='infer','blocking evidence'
call check r['RESULTS']['other']~status=='OK','independent branch still runs'
call check e~monitor~snapshot['EVENTS']~items==8,'blocked monitor records'
call check e~monitor~snapshot['EVENTS'][6]['STATUS']=='BLOCKED','monitor blocked status'
call check l~add(.Rule~new('bad','FEEL','1.5-profile2','1 +')),'invalid rule stored'
call check l~add(.Rule~new('absent','MISSING','1','anything')),'unknown plugin rule stored'
r=e~evaluatePlan(.array~of('other','bad','absent'),o,b)
call check r['STATUS']=='INVALID_PLAN','definition preflight rejects whole plan'
call check r['RESULTS']~items==0 & r['ORDER']~items==0,'no partial run'
call check r['DIAGNOSTICS']['absent']=='NO_PLUGIN' & r['DIAGNOSTICS']~hasIndex('bad'),'all preflight diagnostics'
call check e~monitor~snapshot['EVENTS']~items==8,'no events on preflight failure'
r=e~evaluatePlan(.array~of('not-present'),o,b)
call check r['STATUS']=='UNKNOWN_RULE' & r['PLAN']~missing[1]=='not-present','missing target evidence'
call check e~evaluatePlan('final',o,b)['STATUS']=='INVALID_TARGETS','invalid target type'
call check e~evaluatePlan(.array~of('final'),.Object~new,b)['STATUS']=='INVALID_ROOTS','invalid roots'
o['RULE:age']=.Object~new
call check e~evaluatePlan(.array~of('final'),o,b)['STATUS']=='ROOT_CONFLICT','reserved root collision'
o~remove('RULE:age')
call check l~dependsOn('age','final'),'cycle edge stored for editor inspection'
p=l~dependencyPlan(.array~of('final','other'))
call check p~status=='CYCLE','cycle detected'
call check p~order~items==0,'no partial order published'
call check p~residual~items==3,'cycle residual excludes independent rule'
call check p~graph['EDGES']~items==3,'cyclic graph still inspectable'
r=e~evaluatePlan(.array~of('final','other'),o,b)
call check r['STATUS']=='CYCLE' & r['RESULTS']~items==0,'cycle preflight blocks all execution'
call check e~monitor~snapshot['EVENTS']~items==8,'no monitoring events on cycle'
call check e~evaluatePlan(.array~of('other'),o,b)['STATUS']=='OK','unrelated cycle does not block isolated target'
call check e~evaluatePlan(.array~new,o,b)['STATUS']=='OK','empty plan'
call check l~removeDependency('age','final'),'remove cycle edge'
call check \l~removeDependency('age','final'),'missing edge removal rejected'
call check l~dependencyPlan(.array~of('final'))~status=='OK','new plan after repair'
call check p~status=='CYCLE','prior plan remains snapshot'
/* Class planning deliberately excludes superseded or non-applicable class rules. */
call check l~add(.Rule~new('base','LITERAL-DECISION','1','DECLINE')),'base rule'
call check l~add(.Rule~new('special','LITERAL-DECISION','1','ACCEPT')),'special rule'
call check l~associate(.Subject,'Decision','base',.true),'base class slot'
call check l~associate(.PremiumSubject,'Decision','special',.false,.true),'class replacement'
call check l~dependsOn('special','base'),'attempt dependency on overridden rule'
obj=.PremiumSubject~new(20);o['INPUT']=obj
before=e~monitor~snapshot['EVENTS']~items
r=e~evaluateApplicable(obj,o,b)
call check r['STATUS']=='CLASS_RULE_NOT_EFFECTIVE' & r['BLOCKED_RULE']=='base','overridden prerequisite rejected'
call check r['RESULTS']~items==0,'no class evaluation on invalid dependency'
call check e~monitor~snapshot['EVENTS']~items==before,'no events on class preflight rejection'
call check l~removeDependency('special','base'),'repair class dependency'
call check l~dependsOn('special','final'),'unassociated helper allowed'
r=e~evaluateApplicable(obj,o,b)
call check r['STATUS']=='OK' & r['RESULTS']~items==1,'class selected results only'
call check r['RESULTS'][1]~ruleId=='special','effective class result preserved'
call check r['PLAN_REPORT']['RESULTS']~items==4,'helper results separately inspectable'
call check r['PLAN_REPORT']['RESULTS']['final']~value=='approve','class plan runs language chain'
call check \o~hasIndex('THIS'),'class plan caller roots unchanged'
say 'PASS all' count 'dependency checks'
exit 0
check:
  use strict arg condition,label
  if \condition then do
    say 'FAIL' label
    exit 1
  end
  count+=1
  say 'PASS' label
  return
::requires 'business_rules.cls'
::requires 'feel_expression.cls'
::requires 'datalog_rules.cls'
::class Subject
::attribute age get
::method init
  expose age
  use strict arg age

::class PremiumSubject subclass Subject
