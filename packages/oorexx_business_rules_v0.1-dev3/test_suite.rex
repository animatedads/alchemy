engine = .BusinessRulesEngine~new
engine~register(.FeelDecisionPlugin~new)
engine~register(.LiteralDecisionPlugin~new)
b = .RuleBindings~new
b~declare('customer.age','CUSTOMER','AGE','NUMBER')
engine~library~add(.Rule~new('age','FEEL','1.5-profile1','if customer.age>=18 then "adult" else "child"'))
engine~library~add(.Rule~new('literal','LITERAL-DECISION','1','ACCEPT'))
s = .RuleTestSuite~new
s~add(.RuleTestCase~new('boundary','age',.Fixture~new(18),'OK','adult'))
s~add(.RuleTestCase~new('below','age',.Fixture~new(17),'OK','child'))
s~add(.RuleTestCase~new('missing','age',.Fixture~new(.nil),'UNKNOWN'))
s~add(.RuleTestCase~new('other language','literal',.Fixture~new(0),'OK','ACCEPT'))
s~add(.RuleTestCase~new('absent rule','absent',.Fixture~new(0),'NO_RULE'))
s~add(.RuleTestCase~new('intentional failure','age',.Fixture~new(18),'OK','child'))
s~add(.RuleTestCase~new('bad fixture','age',.Object~new,'OK','child'))
r = s~run(engine,b)
call check r['PASSED'] == 5 & r['FAILED'] == 2,'summary includes failures'
call check r['CASES'][1]['TRACE'][3] == 'yes','trace evidence'
call check r['CASES'][1]['REVISION'] == '1','revision evidence'
call check r['CASES'][6]['ACTUAL_VALUE'] == 'adult' & \r['CASES'][6]['PASS'],'failure comparison'
call check r['CASES'][7]['ACTUAL_STATUS'] == 'TEST_ERROR','fixture failure'
call check s~run(engine,b)['PASSED'] == 5,'repeatable fixture construction'
say 'PASS all 6 checks'
exit 0
check:
  use strict arg condition,label
  if \condition then do
    say 'FAIL' label
    exit 1
  end
  say 'PASS' label
  return
::requires 'feel_rules.cls'
::requires 'rule_tests.cls'
::requires 'business_rules.cls'
::class Fixture
::attribute age get
::method init
  expose age
  use strict arg age
::method makeObjects
  d = .directory~new
  d~customer = .Customer~new(self~age)
  return d
::class Customer
::attribute age get
::method init
  expose age
  use strict arg age
