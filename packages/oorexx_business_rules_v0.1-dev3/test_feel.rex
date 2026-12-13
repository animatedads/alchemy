b = .RuleBindings~new
b~declare('customer.age','CUSTOMER','age','NUMBER')
p = .FeelDecisionPlugin~new
engine = .BusinessRulesEngine~new
call check engine~register(p),'registration'
s = 'if customer.age>=18 then "Approved with review" else "Declined"'
v = p~validate(s,b)
call check v~status == 'VALID','compact comparison and spaces in string'
call check p~graph(v)['SPANS']['YES'][1] == s~pos('"'),'source span'
call check p~lex(s)[3][2] == '>=','lex operator'
call check engine~library~add(.Rule~new('age',p~language,p~version,s)),'rule registration'
o = .directory~new
o~customer = .Customer~new(18)
call check engine~evaluate('age',o,b)~value == 'Approved with review','true result'
o~customer = .Customer~new(17)
call check engine~evaluate('age',o,b)~value == 'Declined','false result'
o~customer = .Customer~new(.nil)
call check engine~evaluate('age',o,b)~status == 'UNKNOWN','unknown result'
call check p~validate('if customer.age > 1 then "open',b)~status == 'INCOMPLETE','open quote'
call check p~validate('if customer.age > 1e3 then true else false',b)~status == 'INVALID','out of profile exponent'
call check p~validate('if customer.age > 1 then "a\b" else false',b)~status == 'INVALID','out of profile escape'
call check p~validate('if customer.age > 1 then true else false junk',b)~code == 'TRAILING_TOKEN','trailing token'
call check p~validate('if customer.unknown > 1 then true else false',b)~status == 'INVALID','unbound path'
c = p~complete('if cust',8,b)
call check c['ITEMS']~hasItem('customer.age') & c['START'] == 4,'path completion'
c = p~complete('if customer.age >',18,b)
call check c['ITEMS']~hasItem('>=') & c['ITEMS']~hasItem('>'),'operator completion'
c = p~complete('if customer.age > 1 then ',26,b)
call check c['ITEMS']~hasItem('true') & c['ITEMS']~hasItem('<string>'),'literal completion'
call check c['CANDIDATES'][3]['INSERT'] == .nil,'placeholder non insertion'
o~customer = .Customer~new(18)
do op over .array~of('<','<=','=','!=','>=','>')
  rule = .Rule~new(op,p~language,p~version,'if customer.age' op '18 then true else false')
  engine~library~add(rule)
  expected = .array~of('<=','=','>=')~hasItem(op)
  call check engine~evaluate(op,o,b)~value == expected,'comparison' op
end
call check b~declare('customer..bad','CUSTOMER','AGE','NUMBER'),'malformed declared path'
call check p~validate('if customer..bad > 1 then true else false',b)~status == 'INVALID','FEEL path syntax independent of binding'
c = p~complete('if customer.age>=18 then true else false',16,b)
call check c['START'] == 16 & c['LENGTH'] == 2,'adjacent token boundary'
engine~library~add(.Rule~new('empty',p~language,p~version,'if customer.age>=18 then "" else "no"'))
call check engine~evaluate('empty',o,b)~value == '', 'empty string literal'
say 'PASS all 27 checks' 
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
::requires 'business_rules.cls'
::class Customer
::attribute age get
::method init
  expose age
  use strict arg age
