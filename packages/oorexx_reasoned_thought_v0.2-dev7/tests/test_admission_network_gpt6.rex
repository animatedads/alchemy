/* Integration example: only host-owned approved snapshots become utterances.
 * This test does not change the ThoughtNetwork API or assert transactional admission.
 */
signal on syntax name failedSyntax
checks=0
a=.array~of('w1','g1','imageA','advert','SUPPORT','DOCUMENTARY','ad','','IMAGE_A_DISPLAY','observed')
b=.array~of('w2','g2','imageB','banner','SUPPORT','DOCUMENTARY','banner','','IMAGE_B_DISPLAY','observed')
c=.array~of('w3','g3','relation','hypothetical record','SUPPORT','PROVENANCE','join','','AD_BANNER_RELATION','hypothetical')
gate=.EvidenceAdmissionAudit~new(.array~of(a,b,c))
net=.ThoughtNetwork~new(.EvidenceCombiner~new)
net~propose('ad','Image A displays advert','PROVENANCE','DOCUMENTARY',.array~of('IMAGE_A_DISPLAY'))
net~propose('banner','Image B displays banner','PROVENANCE','DOCUMENTARY',.array~of('IMAGE_B_DISPLAY'))
net~propose('join','Hypothetical relation','PROVENANCE','DOCUMENTARY',.array~of('AD_BANNER_RELATION'))
bad=a~copy; bad[7]='join'; bad[9]='AD_BANNER_RELATION'
call project net,gate,.array~of(b,bad)
call check net~assess('banner')['status']=='UNDETERMINED', 'rejected batch produces no utterances'
call project net,gate,.array~of(a,b)
call check net~assess('ad')['assertible'], 'approved display A admitted'
call check net~assess('banner')['assertible'], 'approved display B admitted'
call check net~assess('join')['status']=='UNDETERMINED', 'no manufactured association'
call project net,gate,.array~of(c)
call check net~assess('join')['settled'], 'hypothetical relation positive control'
say 'ADMISSION NETWORK INTEGRATION PASS ('checks' checks)'
exit 0
project:
 use strict arg net,gate,rows
 audit=gate~audit(rows)
 if \audit['approved'] then return
 do row over audit['records']
   u=.Utterance~new(row[3],row[4])
   u~assert(row[5],row[6],row[7],row[8],row[9],row[10],row[2])
   net~admit(u)
 end
 return
check:
 use strict arg ok, description
 checks+=1
 if ok then do; say 'PASS' description; return; end
 say 'FAIL' description
 exit 1
failedSyntax:
 say 'SYNTAX' rc sigl condition('D')
 exit 2
::requires 'ReasonedThought.cls'
::requires 'EvidenceCombiner.cls'
::requires 'EvidenceAdmissionAudit.cls'
