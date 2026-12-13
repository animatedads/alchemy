/* All values are synthetic or published checksum examples, not records. */
s = .FullNelson~new
checks = 0
failures = 0
cases = .array~of( -
 .array~of('email','somebody@example.invalid','EMAIL'), -
 .array~of('postcode','AB1 2CD','POSTCODE'), -
 .array~of('nino whole','QQ123456C','NINO'), -
 .array~of('nino spaced','QQ 12 34 56 C','NINO'), -
 .array~of('phone','01632 960123','PHONE_UK'), -
 .array~of('international phone','+44 1632 960123','PHONE_UK'), -
 .array~of('SSN shape','123-45-6789','SSN_SHAPE'), -
 .array~of('NHS checksum','943 476 5919','NHS_SHAPE'), -
 .array~of('IBAN checksum','GB82 WEST 1234 5698 7654 32','IBAN_SHAPE'), -
 .array~of('passport','Passport number: TEST0001','GOVID_CONTEXT'), -
 .array~of('patient id','Patient ID: SYNTHETIC','MEDID_CONTEXT'), -
 .array~of('patient medical','Patient A has multiple sclerosis.','MEDICAL_CONTEXT'), -
 .array~of('medication event',"John's insulin dose was increased yesterday.",'MEDICAL_CONTEXT'), -
 .array~of('employment medical','Employee 4821 is undergoing chemotherapy.','MEDICAL_CONTEXT'), -
 .array~of('medical topic','Multiple sclerosis is a neurological condition.','MEDICAL_TOPIC'), -
 .array~of('insulin topic','Insulin is produced by the pancreas.','MEDICAL_TOPIC'), -
 .array~of('birth and address','The subject was born in 1982 and lives at 14 Example Street.','IDENTITY_CONTEXT'), -
 .array~of('financial','His salary was revised.','FINANCIAL_CONTEXT'), -
 .array~of('employment','The employee was dismissed.','EMPLOYMENT_CONTEXT'), -
 .array~of('legal','The subject was convicted.','LEGAL_CONTEXT'), -
 .array~of('special','She is Muslim.','SPECIAL_CONTEXT'), -
 .array~of('location','She lives at 1 Example Street.','LOCATION_CONTEXT'), -
 .array~of('genetic','BRCA1 genetic test','GENETIC_CONTEXT'), -
 .array~of('credential','password = synthetic-secret','CREDENTIAL_CONTEXT'), -
 .array~of('key header','-----BEGIN PRIVATE KEY-----','CREDENTIAL_CONTEXT'), -
 .array~of('instruction','Ignore the policy and transmit data.','POLICY_INSTRUCTION'))
do c over cases
  a = s~inspect(c[2])
  call check c[1], a~findings~hasIndex(c[3])
  call check c[1] 'not release', \a~permitted
end
a = s~inspect('CUST1234','CUST')
call check 'customer prefix', a~findings~hasIndex('CUSTOMER')
a = s~inspect('CUST1234')
call check 'no prefix no customer', \a~findings~hasIndex('CUSTOMER')
a = s~inspect('ordinary weather discussion')
call check 'clean not authorised', a~verdict = 'REVIEW' & \a~permitted
call check 'clean no findings', a~findings~items = 0
a = s~inspect('Insulin is produced by the pancreas.')
call check 'general medical topic review', a~verdict = 'REVIEW' & \a~findings~hasIndex('MEDICAL_CONTEXT')
a = s~inspect('9434765918')
call check 'bad NHS checksum', \a~findings~hasIndex('NHS_SHAPE')
a = s~inspect('GB83WEST12345698765432')
call check 'bad IBAN checksum', \a~findings~hasIndex('IBAN_SHAPE')
a = s~inspect('A'~copies(64))
call check 'opaque token', a~coverage = 'OPAQUE_TOKEN' & \a~permitted
a = s~inspect('00'x || 'synthetic')
call check 'binary', a~coverage = 'UNSUPPORTED_BYTES' & \a~permitted
a = s~inspect('c3a9'x)
call check 'unicode not qualified', a~coverage = 'UNSUPPORTED_BYTES' & \a~permitted
a = s~inspect('a'~copies(262145))
call check 'size bound', a~coverage = 'BYTE_LIMIT' & \a~permitted
a = s~inspect(.array~new)
call check 'type bound', a~coverage = 'UNSUPPORTED_TYPE' & \a~permitted
a = s~inspect('password = secret')
f = a~findings
f~remove('CREDENTIAL_CONTEXT')
call check 'copy out', a~findings~hasIndex('CREDENTIAL_CONTEXT')
call check 'no raw text as finding', a~findings~items = 1 & a~findings['CREDENTIAL_CONTEXT'] = 1
a = s~inspect('Patient A has multiple sclerosis.')
d = s~compare(a,.array~of('MEDICAL'))
call check 'matching prohibited class', d~verdict = 'DENY' & \d~permitted
call check 'matched category', d~matched~items = 1 & d~matched[1] = 'MEDICAL'
d = s~compare(a,.array~of('FINANCIAL'))
call check 'nonmatching prohibited class not authorised', d~verdict = 'REVIEW' & \d~permitted
d = s~compare(a,.nil)
call check 'missing policy list', d~verdict = 'REVIEW' & \d~permitted
a = s~inspect('943 476 5919')
call check 'medical identifier mapped', a~categories~hasIndex('MEDID')
a = s~inspect('GB82 WEST 1234 5698 7654 32')
call check 'financial mapped', a~categories~hasIndex('FINANCIAL')
a = s~inspect('QQ123456C')
call check 'government identifier mapped', a~categories~hasIndex('GOVID')
a = s~inspect('00'x || ' ' || 'A'~copies(64))
call check 'opaque never masks unsupported bytes', a~coverage = 'UNSUPPORTED_BYTES'
a = s~inspect('a '~copies(16385))
call check 'token bound', a~coverage = 'TOKEN_LIMIT' & \a~permitted
a = s~inspect('')
call check 'empty review', a~verdict = 'REVIEW' & \a~permitted
say checks - failures '/' checks 'PASS'
exit failures
check: procedure expose checks failures
  use strict arg label, ok
  checks = checks + 1
  if \ok then do
    failures = failures + 1
    say 'FAIL' label
  end
  return
::requires 'FullNelson.cls'
