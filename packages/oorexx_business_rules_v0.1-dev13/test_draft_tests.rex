/* Architecture Tom Dyer. Implementation ChatGPT. */
n=0;b=.RuleBindings~new
call check b~declare('age','CUSTOMER','age','NUMBER'),'binding'
s=.RuleEditorSession~new(.NumericDecisionPlugin~new,b,'WHEN age GE 18 THEN YES ELSE NO')
suite=.RuleTestSuite~new
suite~add(.RuleTestCase~new('adult','draft',.AgeFixture~new(21),'OK','YES'))
suite~add(.RuleTestCase~new('child','draft',.AgeFixture~new(12),'OK','NO'))
r=s~runTests(0,'draft',suite)
call check r['STATUS']=='COMPLETE','complete'
call check r['TESTS']['PASSED']==2 & r['TESTS']['FAILED']==0,'both outcomes'
call check r['TESTS']['CASES'][1]['REVISION']=='0','draft revision'
call check s~revision==0 & s~source=='WHEN age GE 18 THEN YES ELSE NO','no mutation'
call check s~edit(0,1,4,'IF')=='OK','edit'
r=s~runTests(0,'draft',suite)
call check r['STATUS']=='STALE' & r['TESTS']==.nil,'stale blocked'
r=s~runTests(1,'draft',suite)
call check r['STATUS']=='INVALID_DRAFT' & r['TESTS']==.nil,'invalid blocked'
call check s~edit(1,1,2,'WHEN')=='OK','repair'
r=s~runTests(2,'draft',suite)
call check r['STATUS']=='COMPLETE' & r['TESTS']['CASES'][1]['REVISION']=='2','new revision tested'
call check s~runTests(2,'',suite)['STATUS']=='INVALID_INPUT','empty id'
call check s~runTests(2,'draft',.nil)['STATUS']=='INVALID_INPUT','bad suite'
say 'PASS all' n 'draft test checks'
exit 0
check:
  use strict arg ok,label
  if \ok then do
    say 'FAIL' label;exit 1
  end
  n+=1;say 'PASS' label;return
::requires 'rule_editor_session.cls'
::class AgeFixture
::method init
  expose age
  use strict arg age
::method makeObjects
  expose age
  o=.directory~new;o['CUSTOMER']=.AgeValue~new(age);return o
::class AgeValue
::attribute age get
::method init
  expose age
  use strict arg age
