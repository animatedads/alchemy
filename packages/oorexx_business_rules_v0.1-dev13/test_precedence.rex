/* Architecture: Tom Dyer. Implementation: ChatGPT. */
count=0
p=.RuleAuthorityProjection~new;resolver=.NormativePrecedenceResolver~new
at='20261214';scope='UK';subject='invoice-1'
a=outcome('pay','8','oblige','pay',at,'PENDING')
b=outcome('stop','2','prohibit','pay',at,'PROHIBITED')
c=outcome('allow','1','permit','pay',at,'PERMITTED')
call check p~addAuthority('LAW','STATUTE','source-L')=='OK','register statute'
call check p~addAuthority('POL','CORPORATE','source-P')=='OK','register policy'
call check p~addAuthority('DEPT','DEPARTMENT','source-D')=='OK','register department'
call check p~addAuthority('LAW','other','ref')=='DUPLICATE','no replacement'
call check p~addAuthority('','kind','ref')=='INVALID_FIELD','empty authority rejected'
call check p~assign(scope,'pay','8','LAW','approval-A')=='OK','assign exact revision'
call check p~assign(scope,'stop','2','POL','approval-B')=='OK','assign prohibition'
call check p~assign(scope,'allow','1','DEPT','approval-C')=='OK','assign permission'
call check p~assign(scope,'bad','1','missing','ref')=='UNKNOWN_AUTHORITY','unknown authority rejected'
call check p~assign(scope,'pay','8','DEPT','ref')=='DUPLICATE','no assignment overwrite'
r=resolver~resolve(p,subject,scope,at,.array~of(a,b,c))
call check r['STATUS']=='CONFLICT','authority label alone does not win'
call check r['CONFLICTS']~items==2,'both conflicts reported'
call check r['EFFECTIVE']~items==0,'no effective set if conflict'
call check r['FINDINGS']~items==3,'all original findings retained'
call check p~grant('g','LAW','POL',scope,'pay',20261201,20261231,'review-G')=='OK','grant explicitly scoped'
call check p~grant('bad','LAW','POL',scope,'pay',20261232,20261231,'ref')=='INVALID_DATE','invalid grant date'
call check p~grant('bad','LAW','POL',scope,'pay',20261231,20261201,'ref')=='INVALID_DATE','reverse date rejected'
call check p~grant('bad','LAW','missing',scope,'pay',20261201,20261231,'ref')=='UNKNOWN_AUTHORITY','unknown grant authority'
call check p~grant('g','LAW','POL',scope,'pay',20261201,20261231,'ref')=='DUPLICATE','no grant overwrite'
r=resolver~resolve(p,subject,scope,at,.array~of(a,b,c))
call check r['STATUS']=='CONFLICT','grant alone is not rule precedence'
call check p~override('o',scope,'pay','8','stop','2','g','statutory payment')=='OK','explicit exact rule override'
call check p~override('o2',scope,'pay','8','stop','2','g','different')=='DUPLICATE','duplicate override rejected'
call check p~override('bad',scope,'pay','7','stop','2','g','reason')=='UNASSIGNED_RULE','stale assignment rejected'
call check p~override('bad',scope,'pay','8','allow','1','g','reason')=='GRANT_MISMATCH','grant cannot exceed authority pair'
call check p~override('bad',scope,'pay','8','stop','2','missing','reason')=='UNKNOWN_GRANT','unknown grant rejected'
call check p~override('bad',scope,'pay','8','pay','8','g','reason')=='SELF_OVERRIDE','self override rejected'
r=resolver~resolve(p,subject,scope,at,.array~of(c,b,a))
call check r['STATUS']=='OK','explicit precedence resolves conflicts'
call check r['EFFECTIVE']~items==2,'two compatible effective rules'
call check r['SUPPRESSED']~items==1,'one suppressed rule'
call check r['SUPPRESSED'][1]~ruleId=='stop','correct suppression'
call check r['FINDINGS']~items==3,'no source result discarded'
call check r['ORIGINAL_CONFLICTS']~items==2,'original conflicts preserved'
call check r['CONFLICTS']~items==0,'no residual conflicts'
call check r['OVERRIDES'][1]['APPLIED'],'override applied'
e=r['OVERRIDES'][1]['EVIDENCE'][1]
call check e['REASON']=='statutory payment','override reason'
call check e['GRANT_EVIDENCE']['REFERENCE']=='review-G','grant provenance'
call check e['WIN_AUTHORITY']['REFERENCE']=='source-L','authority provenance'
call check e['WIN_ASSIGNMENT']['REFERENCE']=='approval-A','rule approval provenance'
call check r['GRAPH']['NODES']~items==3,'graph nodes'
call check r['GRAPH']['EDGES']~items==4,'original, proposed and applied edges'
call check r['SUBJECT']==subject & r['SCOPE']==scope & r['ASOF']==at,'report context'
e['GRANT_EVIDENCE']['REFERENCE']='mutated'
s=p~snapshot;s['AUTHORITIES'][1]['REFERENCE']='mutated'
r=resolver~resolve(p,subject,scope,at,.array~of(a,b,c))
call check r['OVERRIDES'][1]['EVIDENCE'][1]['GRANT_EVIDENCE']['REFERENCE']=='review-G','defensive grant evidence'
call check r['OVERRIDES'][1]['EVIDENCE'][1]['WIN_AUTHORITY']['REFERENCE']=='source-L','defensive authority evidence'
call check r['EFFECTIVE'][1]~ruleId=='allow','stable ordering irrespective input'
call check resolver~resolve(p,subject,'EU',at,.array~of(a,b))['STATUS']=='INDETERMINATE','scope not inferred'
call check resolver~resolve(p,subject,scope,at,.array~of(a,a))['STATUS']=='DUPLICATE_RULE','duplicate findings rejected'
call check resolver~resolve(p,subject,scope,at,.array~of(a,outcome('pay','9','oblige','pay',at,'PENDING')))['STATUS']=='DUPLICATE_RULE','mixed revisions rejected'
call check resolver~resolve(p,subject,scope,'20261232',.array~of(a))['STATUS']=='INVALID_INPUT','invalid asof'
call check resolver~resolve(p,subject,scope,at,.array~of(a,outcome('stop','2','prohibit','pay','20261215','PROHIBITED')))['STATUS']=='INDETERMINATE','different date rejected'
call check resolver~resolve(p,subject,scope,at,.array~of(a,b,.nil))['STATUS']=='INDETERMINATE','unknown blocks precedence'
call check resolver~resolve(p,subject,scope,at,.array~of(a,b,.nil))['SUPPRESSED']~items==0,'no speculative suppression'
call check resolver~resolve(p,subject,scope,at,.array~of(a,outcome('stop','2','prohibit','pay',at,'EXCUSED')))['EXCLUDED']~items==1,'excused excluded'
call check resolver~resolve(p,subject,scope,at,.array~of(a,outcome('stop','2','prohibit','release',at,'PROHIBITED')))['EFFECTIVE']~items==2,'different action not suppressed'
call check resolver~resolve(p,subject,scope,at,.array~of(outcome('pay','8','oblige','release',at,'PENDING'),outcome('stop','2','prohibit','release',at,'PROHIBITED')))['STATUS']=='CONFLICT','grant not transferable to another action'
call check resolver~resolve(p,subject,scope,at,.array~of(a,outcome('stop','2','permit','pay',at,'PROHIBITED')))['STATUS']=='INDETERMINATE','invalid modality state rejected'
call check resolver~resolve(p,subject,scope,at,.array~of(a,outcome('stop','2','unknown','pay',at,'PROHIBITED')))['STATUS']=='INDETERMINATE','invalid modality rejected'
call check resolver~resolve(p,subject,scope,at,.array~of(a,outcome('stop','2','prohibit','',at,'PROHIBITED')))['STATUS']=='INDETERMINATE','empty action rejected'
call check resolver~resolve(p,subject,scope,at,.array~of(a,outcome('stop','2','permit','pay',at,'PERMITTED')))['SUPPRESSED']~items==0,'compatible modalities never overridden'
call check resolver~resolve(p,subject,scope,at,.array~of(a,b,.nil))['ORIGINAL_CONFLICTS']~items==1,'known conflicts remain visible with unknown input'

call check resolver~resolve(p,subject,scope,20270101,.array~of(outcome('pay','8','oblige','pay',20270101,'PENDING'),outcome('stop','2','prohibit','pay',20270101,'PROHIBITED')))['STATUS']=='CONFLICT','grant expired'
call check resolver~resolve(p,subject,scope,20261201,.array~of(outcome('pay','8','oblige','pay',20261201,'PENDING'),outcome('stop','2','prohibit','pay',20261201,'PROHIBITED')))['STATUS']=='OK','inclusive grant start'
call check resolver~resolve(p,subject,scope,20261231,.array~of(outcome('pay','8','oblige','pay',20261231,'PENDING'),outcome('stop','2','prohibit','pay',20261231,'PROHIBITED')))['STATUS']=='OK','inclusive grant end'
call check p~assign(scope,'pay','9','LAW','new approval')=='OK','new revision assigned independently'
call check resolver~resolve(p,subject,scope,at,.array~of(outcome('pay','9','oblige','pay',at,'PENDING'),b))['STATUS']=='CONFLICT','old override does not transfer to revision'
call check p~grant('g2','POL','DEPT',scope,'pay',20261201,20261231,'review-G2')=='OK','second authority grant'
call check p~override('o2',scope,'stop','2','allow','1','g2','policy exception')=='OK','second override'
r=resolver~resolve(p,subject,scope,at,.array~of(a,b,c))
call check r['STATUS']=='OK' & r['EFFECTIVE']~items==2,'defeated rule cannot suppress downstream'
call check r['SUPPRESSED']~items==1,'no implicit transitive override'
call check r['OVERRIDES']~items==2,'both proposed edges retained'
call check r['OVERRIDES'][1]['APPLIED'] + r['OVERRIDES'][2]['APPLIED']==1,'only surviving edge applied'
call check p~grant('g3','POL','LAW',scope,'pay',20261201,20261231,'review-G3')=='OK','reverse grant registered for diagnosis'
call check p~override('reverse',scope,'stop','2','pay','8','g3','reverse')=='OK','cycle editable'
r=resolver~resolve(p,subject,scope,at,.array~of(a,b,c))
call check r['STATUS']=='PRECEDENCE_CYCLE','cycle rejected'
call check r['CYCLE']~items==3,'residual includes downstream blocked node'
call check r['SUPPRESSED']~items==0 & r['EFFECTIVE']~items==0,'cycle no suppression or result'
call check resolver~resolve(p,subject,scope,at,.array~new)['STATUS']=='OK','empty well-defined'
/* Real engine result integration, not just fixture results. */
engine=.BusinessRulesEngine~new;call check engine~register(.NormativeRulePlugin~new),'native plugin'
lib=engine~library;bindings=.RuleBindings~new;objects=.directory~new
call check bindings~declare('clock.today','CLOCK','value','NUMBER'),'native clock binding'
call check bindings~declare('invoice.paid','INVOICE','value','NUMBER'),'native observation binding'
objects['CLOCK']=.Value~new(at);objects['INVOICE']=.Value~new(0)
call check lib~add(.Rule~new('real-pay','NORMATIVE','snapshot-1','oblige pay from 20260101 until 20261231 asof clock.today when always unless never by 20261215 observed invoice.paid','1')),'real obligation'
call check lib~add(.Rule~new('real-stop','NORMATIVE','snapshot-1','prohibit pay from 20260101 until 20261231 asof clock.today when always unless never observed invoice.paid','1')),'real prohibition'
call check p~assign(scope,'real-pay','1','LAW','review')=='OK','real assignment'
call check p~assign(scope,'real-stop','1','POL','review')=='OK','real assignment 2'
call check p~override('real',scope,'real-pay','1','real-stop','1','g','reviewed conflict')=='OK','real override'
r=resolver~resolve(p,subject,scope,at,.array~of(engine~evaluate('real-pay',objects,bindings),engine~evaluate('real-stop',objects,bindings)))
call check r['STATUS']=='OK' & r['EFFECTIVE'][1]~value~state=='PENDING','native results resolved'
ledger=.ObligationLedger~new
call check ledger~issue('occ',subject,r['EFFECTIVE'][1])=='OK','selected obligation can be issued explicitly'
call check ledger~instance('occ')~ruleId=='real-pay','ledger origin retained'
say 'PASS all' count 'precedence checks'
exit 0
outcome:
  procedure
  use strict arg id,rev,modality,action,at,state
  rule=.Rule~new(id,'NORMATIVE','snapshot-1','fixture',rev)
  f=.NormativeFinding~new(modality,action,state,at,'20260101','20271231','20261215',0)
  return .NormativeResult~new(rule,'OK',f,.array~new)
check:
  use strict arg condition,label
  if \condition then do
    say 'FAIL' label;exit 1
  end
  count+=1;say 'PASS' label;return
::requires 'normative_precedence.cls'
::class Value
::attribute value get
::method init
  expose value
  use strict arg value
