/* Architecture Tom Dyer; implementation ChatGPT. Headless test consumer. */
::requires 'business_rules.cls'
::class RuleTestCase public
::attribute name get
::attribute ruleId get
::attribute expectedStatus get
::attribute expectedValue get
::attribute fixture get
::attribute comparator get
::method init
  expose name ruleId expectedStatus expectedValue fixture comparator
  use strict arg name, ruleId, fixture, expectedStatus, expectedValue = .nil, comparator = .nil
::class RuleTestSuite public
::method init
  expose cases
  cases = .array~new
::method add
  expose cases
  use strict arg test
  cases~append(test)
::method run
  expose cases
  use strict arg engine,bindings
  report = .directory~new
  report['PASSED'] = 0
  report['FAILED'] = 0
  report['CASES'] = .array~new
  do test over cases
    outcome = self~runCase(test,engine,bindings)
    report['CASES']~append(outcome)
    if outcome['PASS'] then report['PASSED'] += 1
    else report['FAILED'] += 1
  end
  return report
::method runCase private
  use strict arg test,engine,bindings
  r = .directory~new
  r['NAME'] = test~name
  r['RULE'] = test~ruleId
  r['EXPECTED_STATUS'] = test~expectedStatus
  r['EXPECTED_VALUE'] = test~expectedValue
  r['ACTUAL_STATUS'] = 'FIXTURE_ERROR'
  r['ACTUAL_VALUE'] = .nil
  r['TRACE'] = .array~new
  r['PASS'] = .false
  signal on syntax name failed
  /* Fixture must construct fresh objects. This is a caller contract, not isolation. */
  objects = test~fixture~makeObjects
  outcome = engine~evaluate(test~ruleId,objects,bindings)
  if outcome == .nil then r['ACTUAL_STATUS'] = 'NO_RULE'
  else do
    r['ACTUAL_STATUS'] = outcome~status
    r['ACTUAL_VALUE'] = outcome~value
    r['TRACE'] = outcome~trace~copy
    r['REVISION'] = outcome~revision
  end
  if r['ACTUAL_STATUS'] == test~expectedStatus then do
    if test~comparator == .nil then r['PASS'] = r['ACTUAL_VALUE'] == test~expectedValue
    else r['PASS'] = test~comparator~matches(test~expectedValue,r['ACTUAL_VALUE']) == .true
  end
  return r
failed:
  r['ACTUAL_STATUS'] = 'TEST_ERROR'
  return r
