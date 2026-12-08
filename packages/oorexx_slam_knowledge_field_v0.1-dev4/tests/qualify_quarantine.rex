/* Quarantine is diagnostic only; no disputed content can seed weights. */
src=.KnowledgeSource~new('enwiki','2026-11-01',copies('a',64),'https://dumps.wikimedia.org/test','CC-BY-SA-4.0')
tests=0
do chunk over .Array~of(1,7,64,65536)
  r=.WikiExportReader~new('tests/fixtures/quarantine.xml',src,chunk,8388608,16777216,64,.nil,2)
  a=r~next
  call check a~availabilityReason == 'BYTE_MISMATCH' & \a~available & \a~eligible, 'first quarantined'
  call check a~content == '' & a~declaredBytes == '9' & a~decodedBytes == '7' & a~textSha1 == copies('a',31), 'diagnostic metadata only'
  call check a~reference~id == 'enwiki:43495437:629845277', 'identity retained'
  a=r~next
  call check a~availabilityReason == 'BYTE_MISMATCH' & \a~eligible & a~content == '' & a~decodedBytes == '5', 'second quarantined'
  a=r~next
  call check a~availabilityReason == 'PRESENT' & a~eligible & a~content == 'valid', 'valid subsequent content'
  a=r~next
  call check a~availabilityReason == 'MISSING_TEXT' & \a~eligible, 'missing separate'
  call check r~next == .nil & r~complete & r~pages == 4 & r~quarantined == 2 & r~quarantineBudget == 2, 'complete accounting'
end
say tests 'quarantine object assertions passed'
exit 0
check:
  procedure expose tests
  use strict arg ok,label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  tests+=1
  return
::requires 'WikiExport.cls'
