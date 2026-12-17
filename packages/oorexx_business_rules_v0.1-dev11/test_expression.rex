b=.RuleBindings~new
b~declare('customer.age','CUSTOMER','age','NUMBER')
b~declare('customer.debt','CUSTOMER','debt','NUMBER')
p=.FeelExpressionPlugin~new
e=.BusinessRulesEngine~new
call check e~register(p),'register expression profile'
o=.directory~new
o~customer=.Customer~new(18,4)
call value '1+2*3','OK',7
call value '(1+2)*3','OK',9
call value '8-3-2','OK',3
call value '8/2/2','OK',2
call value 'abs(-4)+2','OK',6
call value 'if customer.age >= 18 and customer.debt < 5 then "yes" else "no"','OK','yes'
call value 'if true then if false then 1 else 2 else 3','OK',2
call value 'if false then 1/0 else 8','OK',8
call value 'false and (1/0=0)','OK',.false
call value 'true or (1/0=0)','OK',.true
call value 'false or true and false','OK',.false
call value 'not(false)','OK',.true
call value '"ABC" = "abc"','OK',.false
call value '1 = 1.0','OK',.true
call value '1/0','ERROR',.nil
call value 'true+1','INVALID',.nil
call value 'if 1 then 2 else 3','INVALID',.nil
call value 'if true then 2 else "3"','INVALID',.nil
call value 'abs(true)','INVALID',.nil
call value 'customer.bad','INVALID',.nil
call value '2 ** 3','INVALID',.nil
call value '1 < 2 < 3','INVALID',.nil
call value copies('(',34)||'1'||copies(')',34),'INVALID',.nil
v=p~validate('if customer.age >= 18 and ',b)
call check v~status=='INCOMPLETE' & v~expected~hasItem('customer.age'),'incomplete conditional'
s='if customer.age >= 18 then 1 else 2'
v=p~validate(s,b)
g=p~graph(v)
call check g['NODES']~items==6 & g['EDGES']~items==5,'graph tree'
call value s,'OK',1
r=e~evaluate(s,o,b)
do id over r~trace
  call check g['SPANS']~hasIndex(id),'trace graph alignment' id
end
call check r~trace~items==5,'branch trace excludes unvisited branch'
c=p~complete('if customer.age >= 18 th',25,b)
call check c['ITEMS']~hasItem('then'),'conditional keyword completion'
c=p~complete('1 + cust',9,b)
call check c['ITEMS']~hasItem('customer.age'),'nested operand completion'
c=p~complete('abs(1 ',7,b)
call check c['ITEMS']~hasItem(')'),'closing parenthesis completion'
s2='if customer.age >= 18 and '
c=p~complete(s2,s2~length+1,b)
call check c['ITEMS']~hasItem('customer.debt'),'boolean continuation allows comparison operand'
s2='true and customer.debt '
c=p~complete(s2,s2~length+1,b)
call check c['ITEMS']~hasItem('<'),'boolean comparison continuation'
c=p~complete('1 + ',5,b)
call check \c['ITEMS']~hasItem('true') & c['ITEMS']~hasItem('<decimal>'),'completion rejects impossible scalar types'
c=p~complete('if 1 ',6,b)
call check c['ITEMS']~hasItem('>=') & \c['ITEMS']~hasItem('then'),'numeric condition continuation'
c=p~complete('if true then 2 else ',21,b)
call check c['ITEMS']~hasItem('<decimal>') & \c['ITEMS']~hasItem('false'),'conditional branch completion'
call value '"1"','OK','1'
call check e~evaluate('"1"',o,b)~valueKind=='STRING','typed string result'
call value '1','OK',1
call check e~evaluate('1',o,b)~valueKind=='NUMBER','typed number result'
call value 'true','OK',.true
call check e~evaluate('true',o,b)~valueKind=='BOOLEAN','typed Boolean result'
v=p~validate('(1 + 2) * 3',b)
call check v~root~start==1 & v~root~length==11,'parenthesised source extent'
o~customer=.Customer~new(.nil,4)
call value 'customer.age+2','UNKNOWN',.nil
say 'PASS expression suite'
exit 0
value:
 use strict arg s, status, expected
 e~library~add(.Rule~new(s,p~language,p~version,s))
 r=e~evaluate(s,o,b)
 if r~status \== status | r~value \== expected then say 'actual' r~status r~value 'expected' status expected
 call check r~status==status & r~value==expected,s
 return
check:
 use strict arg ok,label
 if \ok then do
   say 'FAIL' label
   exit 1
 end
 say 'PASS' label
 return
::requires 'feel_expression.cls'
::requires 'business_rules.cls'
::class Customer
::attribute age get
::attribute debt get
::method init
 expose age debt
 use strict arg age,debt
