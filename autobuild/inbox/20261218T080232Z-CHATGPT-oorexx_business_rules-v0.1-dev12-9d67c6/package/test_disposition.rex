/* Architecture: Tom Dyer. Implementation: ChatGPT. */
count=0
engine=.BusinessRulesEngine~new
call check engine~register(.NormativeRulePlugin~new),'register'
call check engine~library~add(.ObligationRule~new('pay','NORMATIVE','snapshot-1','oblige pay from 20260101 until 20261231 asof clock.today when always unless never by 20261215 observed invoice.paid','8')),'rule'
b=.RuleBindings~new
call check b~declare('clock.today','CLOCK','value','NUMBER'),'clock'
call check b~declare('invoice.paid','INVOICE','value','NUMBER'),'invoice'
o=.directory~new;o['CLOCK']=.Value~new(20261214);o['INVOICE']=.Value~new(0)
r=engine~evaluate('pay',o,b)
l=.ObligationLedger~new;a=.ObligationDispositionAuthority~new
call check l~issue('one','A',r)=='OK','issue one'
call check l~issue('two','A',r)=='OK','issue two'
call check l~issue('three','A',r)=='OK','issue three'
call check a~grant('g','A','one','pay','8','pay','WAIVE','reviewer',20261201,20270131,'decision-42')=='OK','grant'
call check a~grant('g','A','one','pay','8','pay','WAIVE','reviewer',20261201,20270131,'decision-42')=='DUPLICATE','duplicate grant'
call check a~grant('bad','A','one','pay','8','pay','DELETE','reviewer',20261201,20270131,'ref')=='INVALID_KIND','invalid kind'
call check a~grant('bad','A','one','pay','8','pay','WAIVE','reviewer',20260230,20270131,'ref')=='INVALID_DATE','invalid date'
call check l~dispose('one',20261214,'WAIVE','intruder','g',a)=='UNAUTHORISED','actor mismatch'
call check l~dispose('two',20261214,'WAIVE','reviewer','g',a)=='UNAUTHORISED','id mismatch'
call check l~dispose('one',20261214,'CANCEL','reviewer','g',a)=='UNAUTHORISED','kind mismatch'
call check l~dispose('one',20270201,'WAIVE','reviewer','g',a)=='UNAUTHORISED','expired grant'
call check l~dispose('one',20261214,'WAIVE','reviewer','g',.nil)=='UNAUTHORISED','missing projection'
call check l~dispose('one',20261214,'WAIVE','reviewer','g',a)=='OK','waive'
call check l~instance('one')~state=='WAIVED','waived state'
call check l~instance('one')~dispositionEvidence=='decision-42','evidence'
call check l~advance('one',20261216)=='TERMINAL','no aging disposed instance'
call check l~observe('one',20261216,20261215)=='TERMINAL','no observation after disposition'
call check l~dispose('one',20261214,'WAIVE','reviewer','g',a)=='TERMINAL','no repeated disposition'
call check a~grant('c','A','two','pay','8','pay','CANCEL','reviewer',20261201,20270131,'decision-43')=='OK','cancel grant'
call check l~advance('two',20270101)=='OK','overdue'
call check l~dispose('two',20261215,'CANCEL','reviewer','c',a)=='OUT_OF_ORDER','no rewind'
call check l~dispose('two',20270101,'CANCEL','reviewer','c',a)=='OK','cancel overdue'
call check l~instance('two')~state=='CANCELLED_OVERDUE' & l~instance('two')~violation,'retain violation'
call check l~observe('three',20261215,20261215)=='OK','fulfil'
call check a~grant('t','A','three','pay','8','pay','CANCEL','reviewer',20261201,20270131,'decision-44')=='OK','third grant'
call check l~dispose('three',20261216,'CANCEL','reviewer','t',a)=='ALREADY_PERFORMED','cannot cancel performed'
cp=l~checkpoint
call check cp[1]=='OBLIGATION-LEDGER/2','new checkpoint version'
copy=.ObligationLedger~new
call check copy~restore(cp)=='OK','replay'
call check copy~instance('two')~state=='CANCELLED_OVERDUE','replay state'
call check copy~instance('one')~dispositionEvidence=='decision-42','replay evidence'
g=copy~historyGraph
found=.false
do k over g['DETAILS']~allIndexes
  d=g['DETAILS'][k]
  if d['EVIDENCE']=='decision-43' then found=.true
end
call check found,'graph evidence'
bad=cp~copy;bad[1]='OBLIGATION-LEDGER/1'
call check copy~restore(bad)=='INVALID_CHECKPOINT','reject downgrade'
call check copy~instance('one')~state=='WAIVED','failed restore preserves state'
say 'PASS all' count 'disposition checks'
exit 0
check:
  use strict arg condition,label
  if \condition then do
    say 'FAIL' label;exit 1
  end
  count+=1;say 'PASS' label;return
::requires 'obligation_ledger.cls'
::class Value
::attribute value get
::method init
  expose value
  use strict arg value
