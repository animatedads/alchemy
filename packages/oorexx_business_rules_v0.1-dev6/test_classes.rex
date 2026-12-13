/* Class resolution regression. Architecture Tom Dyer; implementation ChatGPT. */
count=0
engine=.BusinessRulesEngine~new
l=engine~library
call check engine~register(.NumericDecisionPlugin~new),'numeric plugin'
call check engine~register(.LiteralDecisionPlugin~new),'literal plugin'
call check l~add(.EligibilityRule~new('age','NUMERIC-DECISION','1','WHEN subject.age GE 18 THEN APPROVE ELSE REJECT')),'specialised rule'
call check l~add(.PricingRule~new('price','LITERAL-DECISION','1','ACCEPT')),'pricing rule'
call check l~add(.PricingRule~new('premium','LITERAL-DECISION','1','DECLINE')),'premium rule'
call check l~add(.ConstraintRule~new('mandatory','LITERAL-DECISION','1','ACCEPT')),'constraint rule'
call check l~add(.Rule~new('other','LITERAL-DECISION','1','DECLINE')),'ordinary rule'
call check l~rule('age')~isA(.DecisionRule),'rule subclass'
call check l~rule('age')~isA(.Rule),'native Rule ancestry'
call check l~rule('age')~language=='NUMERIC-DECISION','language independent of class'
call check l~ruleIds~items==5,'library enumeration'
call check l~associate(.Customer,'Age','age'),'base age association'
call check l~associate(.Customer,'Price','price',.true),'explicit overridable slot'
call check l~associate(.Premium,'Price','premium',.false,.true),'explicit replacement'
call check l~associate(.Customer,'Mandatory','mandatory'),'protected default'
call check \l~associate(.Customer,'Age','other'),'duplicate slot rejected'
call check \l~associate(.Customer,'Missing','no-rule'),'unknown rule rejected'
call check \l~associate(.Customer~new(18),'Age','age'),'instance not class'
call check \l~associate(.Customer,'Bad','age',2),'invalid override flag'
call check l~resolveClass(.Customer)~status=='OK','base resolves'
r=l~resolveClass(.Premium)
call check r~status=='OK','premium resolves'
call check r~slot('Age')['CANDIDATES'][1]['STATE']=='INHERITED','inherited evidence'
call check r~slot('Price')['SELECTED']=='premium','selected override'
call check r~slot('Price')['CANDIDATES'][1]['STATE']=='OVERRIDDEN','overridden evidence'
call check r~slot('Price')['CANDIDATES'][2]['STATE']=='LOCAL','local evidence'
call check r~slot('Mandatory')['SELECTED']=='mandatory','mandatory inherited'
call check r~effectiveIds~items==3,'three effective rules'
call check r~slot('Missing')==.nil,'absent slot'
copy=r~slot('Price');copy['CANDIDATES'][1]['STATE']='BROKEN'
call check r~slot('Price')['CANDIDATES'][1]['STATE']=='OVERRIDDEN','defensive resolution copy'
a=l~associations;a[1][3]='other'
call check l~resolveClass(.Premium)~slot('Age')['SELECTED']=='age','defensive association copy'
call check l~resolveClass(.Unrelated)~effectiveIds~items==0,'unrelated no rules'
call check l~resolveClass(.GrandPremium)~slot('Price')['SELECTED']=='premium','transitive ancestry'
call check l~resolveClass(.GrandPremium)~slot('Price')['CANDIDATES'][2]['STATE']=='INHERITED','transitive evidence'
g=r~classGraph
call check g~nodes~hasItem(.Customer) & g~nodes~hasItem(.Premium),'class graph native identities'
call check .RuleClassGraph~new(.EligibilityRule)~nodes~hasItem(.Rule),'rule class graph'
call check l~addToGroup('Finance/Credit','age'),'group membership'
call check l~addToGroup('Compliance/UK','age'),'multiple groups'
call check l~addToGroup('Finance/Pricing','premium'),'another group'
call check \l~addToGroup('Finance/Credit','age'),'no duplicate membership'
call check \l~addToGroup('Finance//Credit','age'),'invalid path'
call check \l~addToGroup('Finance/Credit','missing'),'missing group rule'
call check l~groupPaths~items==3,'group enumeration'
call check l~groupRules('Compliance/UK')[1]=='age','group independent of inheritance'
g=l~groupGraph
call check g['NODES']~items==7,'group graph shared rule node and implicit parents'
call check g['EDGES']~items==6,'group graph memberships and containment'
obj=.Premium~new(18);roots=.directory~new;b=.RuleBindings~new
call check b~declare('subject.age','THIS','age','NUMBER'),'THIS binding'
engine~monitor=.RuleMonitor~new(20)
e=engine~evaluateApplicable(obj,roots,b)
call check e['STATUS']=='OK' & e['RESULTS']~items==3,'evaluate effective rules'
call check e['RESULTS'][1]~value=='APPROVE','native subject getter'
call check \roots~hasIndex('THIS'),'caller roots unchanged'
call check engine~monitor~snapshot['EVENTS']~items==3,'monitor effective evaluations'
roots['THIS']=.Customer~new(17)
call check engine~evaluateApplicable(obj,roots,b)['STATUS']=='ROOT_CONFLICT','subject root conflict'
roots['THIS']=obj
call check engine~evaluateApplicable(obj,roots,b)['STATUS']=='OK','identical supplied subject accepted'
roots=.directory~new
call check l~associate(.BadCustomer,'Mandatory','other',.true,.true),'attempt mandatory override'
r=l~resolveClass(.BadCustomer)
call check r~status=='CONFLICT' & r~slot('Mandatory')['CODE']=='PROTECTED_RULE','mandatory override refused'
call check r~effectiveIds~items==0,'fail closed on conflict'
call check engine~evaluateApplicable(.BadCustomer~new(18),roots,b)['RESULTS']~items==0,'no partial execution'
call check l~associate(.Unmarked,'Price','other'),'unmarked override declaration'
call check l~resolveClass(.Unmarked)~slot('Price')['CODE']=='OVERRIDE_NOT_DECLARED','unmarked override refused'
call check l~associate(.Left,'Review','price',.true),'left inheritance branch'
call check l~associate(.Right,'Review','other',.true),'right inheritance branch'
call check l~resolveClass(.Both)~slot('Review')['CODE']=='AMBIGUOUS_INHERITANCE','incomparable inheritance conflict'
call check l~associate(.Both,'Review','mandatory',.false,.true),'explicit joint specialisation'
call check l~resolveClass(.Both)~slot('Review')['SELECTED']=='mandatory','joint override resolves both'
call check l~resolveClass(.Both)~classGraph~nodes~hasItem(.Right),'mixin graph'
call check l~associate(.Premium,'Extra','age'),'same rule another slot'
call check l~resolveClass(.Premium)~effectiveIds~items==3,'same rule executed only once'
call check engine~evaluateApplicable(.Premium~new(.nil),roots,b)['STATUS']=='RULE_FAILURE','aggregate failure visible'
call check l~resolveObject(.nil)==.nil,'no nil subject'
twin1=.Class~new('Twin')
twin2=.Class~new('Twin')
call check twin1\==twin2 & twin1~id==twin2~id,'same named classes distinct'
call check l~associate(twin1,'TwinSlot','age'),'associate class by identity'
call check l~resolveClass(twin2)~effectiveIds~items==0,'no same-name inheritance'
call check l~resolveClass(twin1)~effectiveIds[1]=='age','exact class identity resolution'
g=l~resolveClass(.Both)~classGraph
edges=g~edges
call check edges~items>0,'class graph inheritance edges'
edge=edges[1];edge[1]=.Unrelated
call check g~edges[1][1]==.Both,'class graph defensive copy'
say 'PASS all' count 'class checks'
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
::class Customer
::attribute age get
::method init
  expose age
  use strict arg age
::class Premium subclass Customer
::class GrandPremium subclass Premium
::class BadCustomer subclass Customer
::class Unmarked subclass Customer
::class Unrelated
::class Left subclass Customer
::class Right mixinclass Customer
::class Both subclass Left inherit Right
