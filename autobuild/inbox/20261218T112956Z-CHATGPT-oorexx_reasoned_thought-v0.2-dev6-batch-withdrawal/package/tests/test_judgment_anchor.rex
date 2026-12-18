/* PUBLIC MAH jurisdiction-neutral source-binding regression. No personal cases. */
signal on syntax name onSyntax
checks=0
j=.JudgmentReasoningLedger~new
j~record('CA_PROOF','CA_JUDICIAL_FINDING','APPLIED_STANDARD','37,81','Appellate court found excessive proof threshold')
j~record('CA_NO_DUTY','CA_LEGAL_RULE','CORROBORATION','86','Corroboration is not required in all cases')
j~record('CA_VS_CRED','CA_JUDICIAL_FINDING','PROPOSITION_IDENTITY','88','Credibility differs from claim sufficiency')
j~record('CA_OMISSION','CA_JUDICIAL_FINDING','OMITTED_EVIDENCE','93','Appellate court noted omitted favourable testimony')
j~record('CA_REVISION','CA_OUTCOME','DISPOSITION','99,104','Appeal allowed and remade')
a=.JudgmentAnchorAudit~new('https://caselaw.nationalarchives.gov.uk/ewca/civ/2023/216','CALLER_ASSERTED_NOT_AUTHENTICATED')
a~paragraph('37','the UT was in substance imposing a high threshold of proof')
a~paragraph('86','there is no requirement that the applicant must adduce corroborative evidence')
a~paragraph('88','reliability is not the same thing as credibility')
a~paragraph('93','This was a material omission')
a~bind('B37','CA_PROOF','37','high threshold of proof')
a~bind('B86','CA_NO_DUTY','86','corroborative evidence')
a~bind('B88','CA_VS_CRED','88','credibility')
a~bind('B93','CA_OMISSION','93','material omission')
r=a~auditLedger(j)
call chk r['classification']='EXCERPT_BOUND_NOT_AUTHENTICATED','Verified excerpt lookup never becomes source authentication'
call chk r['matched']=4 & r['rejected']=0 & r['unresolved']=0,'Four scoped MAH excerpts match cited paragraphs'
call chk r['sourceAuthenticated']=.false & r['validatedTruth']=.false,'No source-identity or underlying truth promotion'
call chk r['judgmentOutcomeDetermined']=.false,'Published appellate outcome is not computed from excerpt matches'
call chk r['details'][1]['id']='B37','Stable ordering by binding identifier'
call chk r['details'][1]['semanticWarrantValidated']=.false,'Anchor presence is not claim meaning verification'

bad=.JudgmentAnchorAudit~new
bad~paragraph('37','high threshold of proof')
bad~paragraph('86','corroborative evidence')
bad~bind('MISATTRIBUTED','CA_PROOF','86','corroborative evidence')
bad~bind('WRONG_WORDS','CA_NO_DUTY','86','high threshold of proof')
x=bad~auditLedger(j)
call chk x['classification']='BINDING_REJECTED','Wrong-node citation and absent quote rejected'
call chk x['rejected']=2,'Two independent reasons reported'
call chk x['details'][1]['status']='CITATION_NOT_DECLARED_FOR_NODE','Paragraph substitution specifically diagnosed'
call chk x['details'][2]['status']='ANCHOR_NOT_IN_SUPPLIED_EXCERPT','Incorrect excerpt specifically diagnosed'

missing=.JudgmentAnchorAudit~new
missing~bind('UNSUPPLIED','CA_REVISION','99','one conclusion')
y=missing~auditLedger(j)
call chk y['classification']='INCOMPLETE_SOURCE_SNAPSHOT','No paragraph supplied means UNKNOWN not disproved'
call chk y['unresolved']=1 & y['rejected']=0,'Source silence never becomes evidence of absence'
call chk missing~quoteCheck('99','one conclusion')='SOURCE_PARAGRAPH_NOT_SUPPLIED','Direct missing-source status retains epistemic scope'

/* An audit result is detached: changing the returned item cannot modify source. */
r['details'][1]['status']='FABRICATED'
call chk a~auditLedger(j)['details'][1]['status']='EXCERPT_MATCH_ONLY','Audit result mutation cannot rewrite admitted binding'
/* The public ledger snapshots also cannot modify internal actor/cite history. */
n=j~node('CA_PROOF'); n['cite']='86'
call chk a~auditLedger(j)['rejected']=0,'Caller mutation of ledger snapshot cannot rewrite source'
call chk a~quoteCheck('88','high threshold of proof')='ANCHOR_NOT_IN_SUPPLIED_EXCERPT','No cross-paragraph accidental match'
call chk .JudgmentAnchorAudit~new~auditLedger(j)['classification']='NO_BINDINGS','No links cannot manufacture a good audit'
say 'JUDGMENT ANCHOR AUDIT:' checks 'PASS, 0 FAIL'
exit 0
chk: procedure expose checks
  use arg ok,label
  checks+=1
  if ok==1 | ok==.true then do; say 'PASS' label; return; end
  say 'FAIL' label; exit 1
onSyntax:
  say 'SYNTAX rc='||rc 'line' sigl ':' condition('D')
  exit 2
::requires 'JudgmentAnchorAudit.cls'
::requires 'JudgmentReasoningLedger.cls'
