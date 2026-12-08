src=.KnowledgeSource~new('enwiki','2026-11-01',copies('a',64),'https://dumps.wikimedia.org/test','CC-BY-SA-4.0')
tests=0
do chunk over .Array~of(1,7,64,65536)
  r=.WikiExportReader~new('tests/fixtures/current.xml',src,chunk)
  a=r~next
  call check a~isInstanceOf(.WikiArticle), 'article class'
  call check a~reference~source == src, 'original source object'
  call check a~reference~id == 'enwiki:101:9001', 'distinct page and revision id'
  call check a~reference~url == 'https://en.wikipedia.org/w/index.php?oldid=9001', 'revision link'
  call check a~reference~title == 'Naval training & exercises', 'XML decoded title'
  call check a~content~pos('🌊') > 0 & a~content~pos('é') > 0, 'UTF8 numeric entities'
  call check a~content~pos('&lt; literal') > 0, 'exactly one decode'
  call check a~content~pos('[[submarine]] & fleet.') > 0, 'native text'
  call check a~eligible & a~available, 'eligible page'
  call check \r~complete, 'prefix not verified EOF'
  ref=a~reference~withSection('Navigation')
  call check ref~source == src & ref~section == 'Navigation', 'section object'
  call check ref~pageId == a~reference~pageId & ref~revisionId == a~reference~revisionId, 'section identity'
  call check ref~string == 'Naval training & exercises / Navigation', 'printable reference'
  call check a 'x' == 'Naval training & exercises x', 'native string chaining'
  b=r~next
  call check b~redirectTarget == 'Naval training & exercises' & \b~eligible, 'redirect'
  b=r~next
  call check b~namespace == '1' & \b~eligible, 'nonarticle'
  b=r~next
  call check \b~available & \b~eligible & b~content == '', 'deleted'
  b=r~next
  call check b~model == 'json' & \b~eligible, 'other model'
  b=r~next
  call check b~available & \b~eligible & b~content == '', 'empty'
  b=r~next
  call check b~available & b~eligible & b~content == 'main', 'main slot only'
  b=r~next
  call check \b~available & \b~eligible, 'external content unavailable without fetch'
  call check r~next == .nil & r~pages = 8 & r~complete, 'complete EOF'
  call check r~next == .nil, 'stable EOF'
  call check r~peakBuffer <= 8388608+chunk, 'bounded lexical buffer'
end
r=.WikiExportReader~new('tests/fixtures/current.xml',src)
r~next
r~close
call check r~finished & \r~complete, 'early close not complete'
field=.KnowledgeField~new('naval','Naval warfare')
field~addReference(ref)
ent=.KnowledgeEntityRef~new('Q123','Synthetic entity reference')
field~addEntity(ent)
copy=field~references
copy~remove(1)
call check field~references[1] == ref, 'copy collection not mutable internal reference'
call check field~entities[1] == ent, 'native entity'
call check ent~string == 'Synthetic entity reference', 'printable entity'
call check field~string == 'Naval warfare', 'printable field'
w=.KnowledgeLexicalWeight~new(field,'torpedo',40,1000,10,10000,100)
call check w~field == field, 'weight references native field'
call check w~lift > 30, 'distinctive field affinity'
w=.KnowledgeLexicalWeight~new(field,'unknown',0,1000,0,1000,100)
call check w~lift = 1, 'equal unseen estimates'
say tests 'native and streaming assertions passed'
exit 0
check:
  procedure expose tests
  use arg ok,label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  tests+=1
  return
::requires 'WikiExport.cls'
