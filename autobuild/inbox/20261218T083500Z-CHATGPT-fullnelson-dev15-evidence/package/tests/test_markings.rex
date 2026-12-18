/* Synthetic marking evidence and geographic ceilings; no real classified data. */
s=.FullNelson~new; checks=0; failures=0
cases=.array~of( -
 .array~of('UKEO','MARK_UK_EYES_ONLY','GB'), -
 .array~of('SECRET - UK EYES ONLY','MARK_UK_EYES_ONLY','GB'), -
 .array~of('FIVEYEO','MARK_FIVE_EYES','AU CA GB NZ US'), -
 .array~of('SECRET//FVEY','MARK_FIVE_EYES','AU CA GB NZ US'), -
 .array~of('UKEO'||'0a'x||'FVEY','MARK_UK_EYES_ONLY','GB'), -
 .array~of('SECRET//UKEO//AUSTEO','MARK_UK_EYES_ONLY',''), -
 .array~of('AUSTEO','MARK_AU_EYES_ONLY','AU'), -
 .array~of('NZEO','MARK_NZ_EYES_ONLY','NZ'), -
 .array~of('CANADIAN EYES ONLY','MARK_CA_EYES_ONLY','CA'), -
 .array~of('US EYES ONLY','MARK_US_EYES_ONLY','US'), -
 .array~of('SECRET//NOFORN','MARK_NOFORN',''), -
 .array~of('SECRET//REL TO USA, FVEY','MARK_REL_TO',''), -
 .array~of('SECRET//FVEY//ORCON','MARK_ORCON',''), -
 .array~of('SECRET//FVEY//UNRECOGNISED','MARK_UNKNOWN',''), -
 .array~of('CLASSIFICATION: UNKNOWN LABEL','MARK_UNKNOWN',''), -
 .array~of('UK OFFICIAL-SENSITIVE','MARK_OFFICIAL_SENSITIVE',''), -
 .array~of('CONFIDENTIAL','MARK_CONFIDENTIAL',''), -
 .array~of('RESTRICTED','MARK_RESTRICTED',''), -
 .array~of('PROTECTED B','MARK_PROTECTED_B',''), -
 .array~of('CUI','MARK_CUI',''), -
 .array~of('RESTREINT UE/EU RESTRICTED','MARK_EU_RESTRICTED',''), -
 .array~of('CONFIDENTIEL UE','MARK_EU_CONFIDENTIAL',''), -
 .array~of('COSMIC TOP SECRET','MARK_NATO_TOP_SECRET',''), -
 .array~of('VS-VERTRAULICH','MARK_DE_CONFIDENTIAL',''), -
 .array~of('SECRET DEFENSE','MARK_FR_SECRET_LEGACY',''), -
 .array~of('RISERVATO','MARK_IT_RESTRICTED',''), -
 .array~of('SECRETO','MARK_ES_SECRET_CANDIDATE',''))
do c over cases
 a=s~inspect(c[1]); call check c[2] 'finding',a~findings~hasIndex(c[2])
 call check c[2] 'category',a~categories~hasIndex('SECURITY_MARKING')
 call check c[2] 'ceiling',a~countryCeiling~makeString('L',' ')==c[3]
 call check c[2] 'no release',\a~permitted
 call check c[2] 'policy restriction',s~compare(a,.array~of('SECURITY_MARKING'))~verdict=='DENY'
end
a=s~inspect('FIVEYEO'); do country over .array~of('DE','FR','IE','PL','NL','ES','IT'); call check 'exclude European country',\a~countryCeiling~hasItem(country); end
a=s~inspectSegments(.array~of('FVEY','UKEO')); call check 'segment intersection',a~countryCeiling~makeString('L',' ')=='GB'
a=s~inspectSegments(.array~of('FVEY',.nil)); call check 'partial coverage ceiling',a~countryCeiling~items=0
call check 'unknown bytes ceiling',s~inspect('FVEY'||'0a80'x)~countryCeiling~items=0
call check 'ordinary prose',\s~inspect('The official confirmed the confidential discussion.')~categories~hasIndex('SECURITY_MARKING')
call check 'no substring',\s~inspect('XUKEOX')~categories~hasIndex('SECURITY_MARKING')
call check 'no marks no inferred scope',s~inspect('Hello')~countryCeiling~items=0
call check 'unclassified no permit',\s~inspect('UNCLASSIFIED')~permitted
say checks-failures '/' checks 'MARKING AND CEILING PASS'
exit failures
check: procedure expose checks failures
 use strict arg label,ok
 checks+=1
 if \ok then do; failures+=1; say 'FAIL' label; end
 return
::requires 'FullNelson.cls'
