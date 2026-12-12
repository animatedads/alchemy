/* Fixed digests are fixtures, not a production digest implementation. */
src=.KnowledgeSource~new('enwiki','2026-11-01',copies('a',64),'https://dumps.wikimedia.org/test','CC-BY-SA-4.0')
tests=0
do chunk over .Array~of(1,7,64,65536)
  provider=.ScopeFixtureDigest~new
  g=.WikiRevisionGate~new(provider)
  r=.WikiExportReader~new('tests/fixtures/scoped.xml',src,chunk,8388608,16777216,64,.nil,0,g)
  a=r~next
  call check a~availabilityReason == 'OUT_OF_SCOPE' & \a~eligible & a~content == '' & \a~verifiedOriginal,'excluded record'
  call check a~decodedBytes == '3' & a~declaredBytes == '5' & provider~calls == 0,'counts without hash'
  a=r~next
  call check a~eligible & a~verifiedOriginal & a~content == 'abc','verified article'
  a=r~next
  call check \a~eligible & a~verifiedOriginal & a~redirectTarget == 'Fixture 2','verified redirect'
  a=r~next
  call check a~availabilityReason == 'MISSING_TEXT' & \a~eligible & \a~verifiedOriginal,'missing'
  call check r~next == .nil & r~complete & r~pages == 4 & provider~calls == 2,'complete'
end
call rejects 'tests/fixtures/scoped_bad.xml',g,0
call rejects 'tests/fixtures/scoped.xml',.nil,0
call rejects 'tests/fixtures/scoped.xml',g,1
say tests 'scoped reader assertions passed'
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
rejects:
  procedure expose tests src
  use strict arg file,gate,budget
  signal on syntax name caught
  r=.WikiExportReader~new(file,src,64,8388608,16777216,64,.nil,budget,gate)
  a=r~next
  signal off syntax
  say 'FAIL expected scoped rejection'
  exit 1
caught:
  signal off syntax
  tests+=1
  return
::requires 'WikiExport.cls'
::class ScopeFixtureDigest
::attribute calls get
::method init
  expose calls
  calls=0
::method digestHex
  expose calls
  use strict arg content
  calls+=1
  if content == 'abc' then return 'a9993e364706816aba3e25717850c26c9cd0d89d'
  if content == 'xyz' then return '66b27417d37e024c46526c2f6d358a754fc552f3'
  raise syntax 93.900 array('Unexpected fixture text')
