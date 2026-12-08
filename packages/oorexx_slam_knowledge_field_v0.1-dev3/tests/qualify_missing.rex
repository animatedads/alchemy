/* Synthetic coverage of the documented lost-revision export dialect. */
src=.KnowledgeSource~new('enwiki','2026-11-01',copies('a',64),'https://dumps.wikimedia.org/test','CC-BY-SA-4.0')
tests=0
do chunk over .Array~of(1,7,64,65536)
  r=.WikiExportReader~new('tests/fixtures/missing.xml',src,chunk)
  a=r~next
  call check a~availabilityReason == 'MISSING_TEXT' & \a~available & \a~eligible, 'lost unavailable'
  call check a~content == '' & a~declaredBytes == '123' & a~textSha1 == copies('a',31), 'text metadata carried'
  call check a~reference~id == 'enwiki:1:11', 'original identity'
  a=r~next
  call check a~availabilityReason == 'PRESENT' & a~available & \a~eligible, 'genuine empty'
  a=r~next
  call check a~availabilityReason == 'PRESENT' & a~eligible & a~content~length == 7, 'exact UTF8 byte check'
  call check a~declaredBytes == '0007', 'preserve exact descriptor'
  a=r~next
  call check a~availabilityReason == 'MISSING_TEXT' & \a~available, 'hex descriptor'
  a=r~next
  call check a~availabilityReason == 'DELETED' & \a~available, 'deleted separate'
  a=r~next
  call check a~availabilityReason == 'EXTERNAL' & \a~available, 'external separate'
  call check r~next == .nil & r~complete & r~pages == 6, 'complete EOF'
end
say tests 'missing-text dialect assertions passed'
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
