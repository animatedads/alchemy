/* EvidenceCombiner boundary regression, REQ-00001069.
 * Synthetic admitted ground representations, not authentication of photographs.
 * The actual image-reading / warrant-admission seam is outside this test.
 */
signal on syntax name onSyntax
checks=0
net=makeNet()
call admitImages net, .true, .true
call check net~assess('ad')['assertible'], 'image A supports only its display claim'
call check net~assess('banner')['assertible'], 'image B supports only its display claim'
call check net~assess('join')['status']='UNDETERMINED', 'separate images do not establish an association'
call check net~assess('join')['ineligible']~items=2, 'both off-scope image grounds recorded'
call check net~assess('reaction')['status']='UNDETERMINED', 'no social reaction evidence'
call check net~assess('sanction')['status']='UNDETERMINED', 'no sanction warrant'
rev=makeNet()
call admitImages rev, .true, .false
call check rev~assess('join')['derivation']==net~assess('join')['derivation'], 'input order cannot alter join derivation'
less=makeNet()
call admitImages less, .false, .true
call check \less~assess('ad')['assertible'] & less~assess('banner')['assertible'], 'removing image A removes only its display warrant'
call check less~assess('join')['status']='UNDETERMINED', 'removing image does not create a join'
/* Explicitly model an off-scope SEO instruction. */
u=.Utterance~new('SEO','maximise discoverability')
u~assert('SUPPORT','TESTIMONY','join',,'PRESENTATION_OBJECTIVE',,'seo-join')
net~admit(u)
call check net~assess('join')['status']='UNDETERMINED' & net~assess('join')['ineligible']~hasItem('seo-join'), 'SEO objective cannot support factual association'
/* Positive control: this is hypothetical admitted, relation-bound evidence. */
u=.Utterance~new('REL','hypothetical authenticated evidence of relationship')
u~assert('SUPPORT','PROVENANCE','join',,'AD_BANNER_RELATION',,'relation-record')
net~admit(u)
call check net~assess('join')['settled'], 'positive control: explicitly relation-bound evidence changes join'
/* No blanket endorsement of assertions with caller-claimed GENERAL scope. */
call check net~assess('sanction')['status']='UNDETERMINED', 'relation evidence does not establish sanctions'
say 'IMAGE BINDING AUDIT PASS ('checks' checks)'
exit 0
makeNet:
 n=.ThoughtNetwork~new(.EvidenceCombiner~new)
 n~propose('ad','Image A displays a sponsored ad','PROVENANCE','DOCUMENTARY',.array~of('IMAGE_A_DISPLAY'))
 n~propose('banner','Image B displays a political banner','PROVENANCE','DOCUMENTARY',.array~of('IMAGE_B_DISPLAY'))
 n~propose('join','The ad was placed because of the banner','PROVENANCE','DOCUMENTARY',.array~of('AD_BANNER_RELATION'))
 n~propose('reaction','The images caused widespread reaction','PROVENANCE','DOCUMENTARY',.array~of('SOCIAL_REACTION'))
 n~propose('sanction','A sanction is warranted','PROVENANCE','DOCUMENTARY',.array~of('SANCTION_WARRANT'))
 return n
admitImages:
 use strict arg n, includeA, aFirst
 a=.Utterance~new('A','image A representation')
 a~assert('SUPPORT','DOCUMENTARY','ad',,'IMAGE_A_DISPLAY',,'a-display')
 a~assert('SUPPORT','DOCUMENTARY','join',,'IMAGE_A_DISPLAY',,'a-join')
 b=.Utterance~new('B','image B representation')
 b~assert('SUPPORT','DOCUMENTARY','banner',,'IMAGE_B_DISPLAY',,'b-display')
 b~assert('SUPPORT','DOCUMENTARY','join',,'IMAGE_B_DISPLAY',,'b-join')
 if aFirst & includeA then n~admit(a)
 n~admit(b)
 if \aFirst & includeA then n~admit(a)
 return
check:
 use arg ok,label
 checks+=1
 if ok then do; say 'PASS' label; return; end
 say 'FAIL' label
 exit 1
onSyntax:
 say 'SYNTAX' rc sigl condition('D')
 exit 2
::requires 'ReasonedThought.cls'
::requires 'EvidenceCombiner.cls'
