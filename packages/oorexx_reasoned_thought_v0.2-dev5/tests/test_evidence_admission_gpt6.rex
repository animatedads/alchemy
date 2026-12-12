/* Synthetic trusted-grant qualification; no source authentication claimed. */
signal on syntax name failedSyntax
checks=0
a=.array~of('w1','g1','imageA','advert','SUPPORT','DOCUMENTARY','ad','','IMAGE_A_DISPLAY','observed')
b=.array~of('w2','g2','imageB','banner','SUPPORT','DOCUMENTARY','banner','','IMAGE_B_DISPLAY','observed')
c=.array~of('w3','g3','relation','hypothetical record','SUPPORT','PROVENANCE','join','','AD_BANNER_RELATION','hypothetical')
trusted=.array~of(a,b,c)
gate=.EvidenceAdmissionAudit~new(trusted)
rep=gate~audit(.array~of(a,b))
call check rep['approved'] & rep['records']~items=2, 'two exact grants admitted'
call check rep['status']=='MATCHED_TRUSTED_GRANTS', 'no truth verdict'
/* Mutate each bound field independently. No partial admission. */
do n=1 to 10
  altered=a~copy
  altered[n]='different'
  if n=5 then altered[n]='REBUT'
  if n=6 then altered[n]='PROVENANCE'
  if n=8 then altered[n]='other-ground'
  rep=gate~audit(.array~of(b,altered))
  call check \rep['approved'] & rep['records']~items=0, 'mutation denied field' n
end
altered=a~copy; altered[7]='join'; altered[9]='AD_BANNER_RELATION'
rep=gate~audit(.array~of(altered))
call check \rep['approved'], 'image cannot warrant relation'
altered=a~copy; altered[9]='GENERAL'
rep=gate~audit(.array~of(altered))
call check \rep['approved'] & rep['status']=='INVALID_RECORD', 'GENERAL refused'
altered=a~copy; altered[9]=' general '
rep=gate~audit(.array~of(altered))
call check \rep['approved'], 'GENERAL spelling variants refused'
rep=gate~audit(.array~of(a,a))
call check \rep['approved'] & rep['status']=='DUPLICATE_RECORD', 'duplicate grant denied'
rep=gate~audit(.array~new)
call check \rep['approved'], 'empty batch denied'
rep=gate~audit(.array~of(.array~of('bad')))
call check \rep['approved'], 'malformed row denied'
rep=gate~audit(.array~of(c))
call check rep['approved'], 'explicit hypothetical relation grant matched'
/* Grant inputs and returned arrays cannot mutate the private snapshot. */
a[6]='PROVENANCE'
rep=gate~audit(.array~of(a))
call check \rep['approved'], 'original grant mutation denied'
a[6]='DOCUMENTARY'
rep=gate~audit(.array~of(a)); rep['records'][1][6]='PROVENANCE'
rep=gate~audit(.array~of(a))
call check rep['approved'] & rep['records'][1][6]=='DOCUMENTARY', 'returned record mutation isolated'
rev=gate~audit(.array~of(b,a))
call check rev['approved'] & rev['records']~items=2, 'batch order does not affect approval'
say 'EVIDENCE ADMISSION AUDIT PASS ('checks' checks)'
exit 0
check:
 use strict arg ok, description
 checks+=1
 if ok then do; say 'PASS' description; return; end
 say 'FAIL' description
 exit 1
failedSyntax:
 say 'SYNTAX' rc sigl condition('D')
 exit 2
::requires 'EvidenceAdmissionAudit.cls'
