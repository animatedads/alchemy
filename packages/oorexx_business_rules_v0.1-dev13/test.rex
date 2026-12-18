/* Native ooRexx test runner. */
engine = .BusinessRulesEngine~new
p = .NumericDecisionPlugin~new
b = .RuleBindings~new
call check engine~register(p), 'register'
call check \engine~register(p), 'duplicate plugin'
call check b~declare('customer.age','CUSTOMER','AGE','NUMBER'), 'declare'
call check \b~declare('customer.age','CUSTOMER','OTHER','NUMBER'), 'no rebind'
r = .Rule~new('age','numeric-decision','1','WHEN customer.age GE 18 THEN APPROVE ELSE REJECT')
call check engine~library~add(r), 'add'
call check \engine~library~add(r), 'duplicate rule'
v = p~validate(r~definition,b)
call check v~status == 'VALID', 'valid'
call check p~validate('WHEN',b)~status == 'INCOMPLETE', 'incomplete'
call check p~validate('WHEN customer.secret',b)~status == 'INVALID', 'undeclared property'
call check p~validate('WHEN customer.age GE hello',b)~start == 22, 'diagnostic span'
call check p~validate(r~definition || ' EXTRA',b)~code == 'TRAILING_TOKEN', 'trailing'
c = p~complete('WHEN cust',10,b)
call check c['ITEMS']~hasItem('customer.age') & c['START'] == 6 & c['LENGTH'] == 4, 'path completion'
c = p~complete('WHEN customer.age G',20,b)
call check c['ITEMS']~items == 2 & c['ITEMS']~hasItem('GE') & c['ITEMS']~hasItem('GT'), 'operator completion'
c = p~complete('WHEN customer.age GE 18 THEN APPROVE ELSE REJECT',19,b)
call check c['START'] == 19 & c['LENGTH'] == 2, 'mid-token replacement'
call check p~graph(v)~nodes~items == 4 & p~graph(v)~edges~items == 3, 'graph'
objects = .directory~new
objects~customer = .Customer~new(18)
res = engine~evaluate('age',objects,b)
call check res~status == 'OK' & res~value == 'APPROVE' & res~trace[3] == 'yes', 'boundary true'
objects~customer = .Customer~new(17)
res = engine~evaluate('age',objects,b)
call check res~value == 'REJECT' & res~trace[3] == 'no', 'false'
objects~customer = .Customer~new(.nil)
call check engine~evaluate('age',objects,b)~status == 'UNKNOWN', 'nil'
objects~customer = .Customer~new('abc')
call check engine~evaluate('age',objects,b)~status == 'ERROR', 'wrong type'
objects~customer = .Object~new
call check engine~evaluate('age',objects,b)~status == 'ERROR', 'no method'
objects~remove('CUSTOMER')
call check engine~evaluate('age',objects,b)~status == 'UNKNOWN', 'absent object'
call check engine~library~add(.Rule~new('wrong','numeric-decision','2',r~definition)), 'other version'
call check engine~evaluate('wrong',objects,b)~status == 'ERROR', 'version routing'
call check engine~library~add(.Rule~new('invalid','numeric-decision','1','WHEN customer.secret GE 1 THEN YES ELSE NO')), 'invalid stored for editing'
call check engine~evaluate('invalid',objects,b)~status == 'INVALID', 'invalid never executes'
call check engine~register(.LiteralDecisionPlugin~new), 'second language'
call check engine~library~add(.Rule~new('literal','literal-decision','1','ACCEPT')), 'mixed library'
call check engine~evaluate('literal',objects,b)~value == 'ACCEPT', 'independent dispatch'
q = engine~plugin('literal-decision','1')
call check q~complete('DEC',4,b)['ITEMS']~hasItem('DECLINE'), 'second grammar completion'
call check p~describe['KEYWORDS']~hasItem('WHEN'), 'language description'
engine~monitor = .RuleMonitor~new(2)
engine~evaluate('age',objects,b)
engine~evaluate('invalid',objects,b)
engine~evaluate('literal',objects,b)
snap = engine~monitor~snapshot
call check snap['EVENTS']~items == 2 & snap['DROPPED'] == 1, 'bounded monitor'
call check snap['EVENTS'][1]['STATUS'] == 'INVALID' & snap['EVENTS'][2]['RULE'] == 'literal', 'monitor evidence'
snap['EVENTS'][2]['TRACE'][1] = 'modified'
call check engine~monitor~snapshot['EVENTS'][2]['TRACE'][1] == 'decision', 'snapshot independence'
call check \engine~register(.Object~new), 'incomplete plugin rejected'
call check p~validate('WHEN' || '0a'x || 'customer.age GE 18 THEN APPROVE ELSE REJECT',b)~status == 'VALID', 'multiline'
call check p~complete('WHEN customer.age GE 18 ',25,b)['ITEMS']~hasItem('THEN'), 'next keyword'
call check p~complete('WHEN customer.age GE 18',0,b) == .nil, 'invalid cursor'
objects~customer = .Customer~new(18)
do op over .array~of('LT','LE','EQ','NE','GE','GT')
  call check engine~library~add(.Rule~new('op'||op,'numeric-decision','1','WHEN customer.age' op '18 THEN YES ELSE NO')), 'operator rule' op
  expected = 'NO'
  if .array~of('LE','EQ','GE')~hasItem(op) then expected = 'YES'
  call check engine~evaluate('op'||op,objects,b)~value == expected, 'comparison' op
end
say 'PASS all 49 checks' 
exit 0
check:
  use strict arg condition, label
  if \condition then do
    say 'FAIL' label
    exit 1
  end
  say 'PASS' label
  return
::requires 'business_rules.cls'
::class Customer
::attribute age get
::method init
  expose age
  use strict arg age
