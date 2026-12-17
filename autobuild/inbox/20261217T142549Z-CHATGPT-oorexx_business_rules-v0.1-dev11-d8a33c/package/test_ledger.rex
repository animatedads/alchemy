/* Architecture: Tom Dyer. Implementation: ChatGPT. */
count=0
engine=.BusinessRulesEngine~new;lib=engine~library;b=.RuleBindings~new;o=.directory~new
call check engine~register(.NormativeRulePlugin~new),'normative registered'
call check b~declare('clock.today','CLOCK','value','NUMBER'),'clock binding'
call check b~declare('invoice.paid','INVOICE','value','NUMBER'),'observation binding'
s='oblige pay from 20260101 until 20261231 asof clock.today when always unless never by 20261215 observed invoice.paid'
call check lib~add(.ObligationRule~new('pay','NORMATIVE','snapshot-1',s,'8')),'rule added'
call check lib~add(.ProhibitionRule~new('stop','NORMATIVE','snapshot-1','prohibit pay from 20260101 until 20261231 asof clock.today when always unless never observed invoice.paid','2')),'prohibition added'
call check lib~add(.Rule~new('allow','NORMATIVE','snapshot-1','permit pay from 20260101 until 20261231 asof clock.today when always unless never')),'permission added'
call check lib~add(.Rule~new('excused','NORMATIVE','snapshot-1','permit pay from 20260101 until 20261231 asof clock.today when always unless clock.flag')),'excused rule added'
call check b~declare('clock.flag','CLOCK','flag','NUMBER'),'exception binding'
o['CLOCK']=.Value~new(20261214);o['INVOICE']=.Value~new(0)
r=engine~evaluate('pay',o,b)
call check r~value~state=='PENDING','pending result'
ledger=.ObligationLedger~new
call check ledger~issue('invoice-1','invoice A',r)=='OK','issue instance'
call check ledger~issue('invoice-1','invoice A',r)=='DUPLICATE','duplicate issuance idempotent'
call check ledger~issue('invoice-1','invoice B',r)=='ID_CONFLICT','conflicting identity rejected'
call check ledger~issue('','invoice A',r)=='INVALID_FIELD','empty identity rejected'
call check ledger~issue('invoice-2','invoice B',engine~evaluate('allow',o,b))=='INVALID_FINDING','permission does not issue'
call check ledger~instance('invoice-1')~revision=='8','origin revision recorded'
call check ledger~instance('invoice-1')~subject=='invoice A','subject recorded'
call check ledger~advance('invoice-1',20261215)=='OK','advance to due date'
call check ledger~instance('invoice-1')~state=='PENDING','inclusive deadline'
call check ledger~advance('invoice-1',20261215)=='DUPLICATE','duplicate tick no change'
call check ledger~advance('invoice-1',20261214)=='OUT_OF_ORDER','cannot rewind'
call check ledger~advance('invoice-1',20261232)=='INVALID_DATE','invalid date rejected'
call check ledger~advance('missing',20261215)=='NOT_FOUND','unknown id rejected'
old=ledger~instance('invoice-1')
call check ledger~advance('invoice-1',20270101)=='OK','advance after rule expires'
o['CLOCK']=.Value~new(20270101)
call check engine~evaluate('pay',o,b)~value~state=='INACTIVE','source rule expired'
call check ledger~instance('invoice-1')~state=='OVERDUE','instance survives expiration'
call check ledger~instance('invoice-1')~violation,'overdue violation'
call check old~state=='PENDING','old instance remains immutable'
call check ledger~observe('invoice-1',20270101,20270102)=='INVALID_DATE','future evidence rejected'
call check ledger~observe('invoice-1',20270101,20261213)=='INVALID_DATE','pre-issue evidence rejected'
call check ledger~observe('invoice-1',20270101,20261220)=='OK','late performance recorded'
call check ledger~instance('invoice-1')~state=='LATE_FULFILLED','late performance retains violation'
call check ledger~instance('invoice-1')~performed==20261220,'actual performance date retained'
call check ledger~observe('invoice-1',20270101,20261220)=='DUPLICATE','duplicate observation'
call check ledger~observe('invoice-1',20270101,20261215)=='ALREADY_PERFORMED','no silent correction'
call check ledger~advance('invoice-1',20270102)=='OK','terminal state can be aged'
call check ledger~instance('invoice-1')~state=='LATE_FULFILLED','terminal outcome stable'
call check ledger~issue('invoice-2','invoice B',r)=='OK','second instance from independent occurrence'
call check ledger~advance('invoice-2',20270101)=='OK','second overdue'
call check ledger~observe('invoice-2',20270101,20261215)=='OK','late-arriving timely evidence'
call check ledger~instance('invoice-2')~state=='FULFILLED','timely performance reconciles current state'
call check ledger~history~items==8,'event history count'
snap=ledger~snapshot;snap['INSTANCES'][1]['STATE']='bad';snap['EVENTS'][1]='bad'
call check ledger~snapshot['INSTANCES'][1]['STATE']=='LATE_FULFILLED','snapshot defensively copied'
call check ledger~history[1]~word(1)=='ISSUE','history defensively copied'
g=ledger~historyGraph
call check g['NODES']~items==8,'history graph event nodes'
call check g['EDGES']~items==6,'separate instance chains'
call check g['DETAILS']['event-1']['RULE']=='pay','history graph rule provenance'
call check g['DETAILS']['event-1']['REVISION']=='8','history graph revision'
call check g['DETAILS']['event-4']['PERFORMED']==20261220,'history graph observation evidence'
cp=ledger~checkpoint
copy=.ObligationLedger~new
call check copy~restore(cp)=='OK','restore replay'
call check copy~instance('invoice-1')~state=='LATE_FULFILLED','replay late state'
call check copy~instance('invoice-2')~state=='FULFILLED','replay timely state'
call check copy~instance('invoice-1')~revision=='8','replay source revision'
call check copy~checkpoint~items==cp~items,'replay count'
bad=cp~copy;bad[3]='ADVANCE GG 20261215'
call check copy~restore(bad)=='INVALID_CHECKPOINT','bad hex rejected'
call check copy~instance('invoice-2')~state=='FULFILLED','failed restore leaves state intact'
bad=cp~copy;bad[bad~items]='END 1'
call check copy~restore(bad)=='INVALID_CHECKPOINT','truncation detected'
bad=cp~copy;bad[3]='ADVANCE ' 'missing'~c2x 20261215
call check copy~restore(bad)=='INVALID_CHECKPOINT','invalid replay rejected'
bad=cp~copy;bad[2]=bad[2]||' '
call check copy~restore(bad)=='INVALID_CHECKPOINT','noncanonical form rejected'
call check copy~restore(.array~of('OBLIGATION-LEDGER/1','END 0'))=='OK','empty checkpoint restores'
call check copy~ids~items==0,'empty replaces ledger'
/* Local checkpoint file round trip, no implicit overwrite. */
f=SysTempFileName('ledger-test-??????.tmp');adapter=.ObligationCheckpointFile~new
call check adapter~saveNew(ledger,f)=='OK','checkpoint saved to file'
call check adapter~saveNew(copy,f)=='EXISTS','existing checkpoint not overwritten'
call check adapter~load(copy,f)=='OK','checkpoint reload into new ledger'
call check copy~instance('invoice-1')~state=='LATE_FULFILLED','file restart late state'
call check copy~instance('invoice-2')~state=='FULFILLED','file restart timely state'
call check SysFileDelete(f)==0,'checkpoint test cleanup'
call check adapter~load(copy,f)=='NOT_FOUND','missing checkpoint distinguished'
f=SysTempFileName('ledger-test-??????.tmp');stream=.stream~new(f)
stream~open('WRITE REPLACE');stream~charout('OBLIGATION-LEDGER/1'||'0a'x||'END 0');stream~close
call check adapter~load(copy,f)=='INVALID_CHECKPOINT','missing terminal newline rejected'
call check copy~ids~items==2,'invalid file preserves previous state'
call check SysFileDelete(f)==0,'malformed file cleanup'
/* Different native result modalities, same subject supplied by caller. */
o['CLOCK']=.Value~new(20261214)
a=engine~evaluate('pay',o,b);p=engine~evaluate('stop',o,b);q=engine~evaluate('allow',o,b)
conf=.NormativeConflictReport~new
report=conf~examine(.array~of(a,p,q))
call check report['STATUS']=='CONFLICT','contradictory normative rules reported'
call check report['CONFLICTS']~items==2,'two clashes'
call check report['CONFLICTS'][1]['LEFT']=='pay' & report['CONFLICTS'][1]['RIGHT']=='stop','source identities'
call check report['CONFLICTS'][1]['LEFT_REVISION']=='8','source revision'
call check conf~examine(.array~of(a,q))['STATUS']=='OK','obligation permission compatible'
call check conf~examine(.array~of(engine~evaluate('excused',o,b),p))['STATUS']=='OK','excused permission ignored'
o['CLOCK']=.Value~new(20261215)
call check conf~examine(.array~of(a,engine~evaluate('stop',o,b)))['STATUS']=='INDETERMINATE','different evaluation dates unresolved'
o['INVOICE']=.Value~new(.nil)
call check conf~examine(.array~of(q,engine~evaluate('stop',o,b)))['STATUS']=='INDETERMINATE','missing evidence unresolved'
say 'PASS all' count 'ledger checks'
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
::method flag
  return 1
