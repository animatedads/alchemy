src=.KnowledgeSource~new('enwiki','2026-11-01',copies('a',64),'https://dumps.wikimedia.org/test','CC-BY-SA-4.0','BZIP2_SHA256')
ref=.KnowledgeReference~new(src,'101','9001','Naval training','History')
store=.ConceptStore~new('tests/fixtures/concepts.words')
if \store~loadSynsetMap('tests/fixtures/wn_map.words') then exit 1
rd=.FixtureReader~new(store)
id='sha256:'copies('b',64)
r=.BostonReading~fromJson('{"id":"'id'","entities":{"E03":{"name":"Example"}}}',rd)
entity=.BostonRef~new('entity','E03',id)
individual=.KnowledgeEntityRef~new('Q123','Example','Q124','INDIVIDUAL')
classref=.KnowledgeEntityRef~new('Q234','Example class','','CLASS')
b=.KnowledgeBostonBridge~new
tests=0
l=b~candidateDenotes(r,entity,individual,ref,'qualification',2.5)
call check l~isInstanceOf(.BostonLink), 'native link'
call check l~from == entity, 'native entity identity'
call check l~to~kind == 'wikidata' & l~to~id == 'Q123', 'original QID'
call check l~to~field('resolved') == 'Q124', 'resolved QID separate'
call check l~status == 'candidate', 'not accepted'
call check l~extra['score_kind'] == 'uncalibrated-lift', 'weight label'
a=l~extra['source']
call check a~isInstanceOf(.ExternalRef), 'native evidence'
call check a~kind == 'wikipedia' & a~id == 'enwiki', 'source kind'
call check a~field('pageid') == '101' & a~field('revision') == '9001', 'source identity'
call check a~field('section') == 'History', 'section'
call check a~field('source_sha256') == src~digest, 'source digest'
call check a~field('digest_kind') == 'BZIP2_SHA256', 'digest kind'
call check a~field('license') == 'CC-BY-SA-4.0', 'license'
c=.KnowledgeConceptLink~new(ref,'submarine','04354832-n',store)
m=b~candidateMatches(classref,c,'qualification','ILI',3)
call check m~to == store~concept('submarine'), 'native concept identity'
call check m~from~id == 'Q234' & m~status == 'candidate', 'class candidate'
call check m~extra['via'] == 'ILI', 'candidate origin'
call check r~links~items == 0, 'no implicit mutation'
call check r~addLink(l) & r~addLink(m), 'explicit attach'
r2=.BostonReading~fromJson(r~toJson,rd)
call check r2~links~items == 2 & r2~id == id, 'native reading roundtrip'
call check r2~links[1]~from~reading == id, 'scoped reading identity'
call check r2~links[1]~to~id == 'Q123' & r2~links[1]~to~field('resolved') == 'Q124', 'QID roundtrip'
call check r2~links[1]~extra['source']~field('section') == 'History', 'source roundtrip'
call check r2~links[2]~to == c~concept, 'concept identity roundtrip'
call check r2~links[2]~status == 'candidate', 'not promoted by reload'
call check .json~fromJson(entity~fullJson)['reading'] == id, 'fully scoped outside reading'
bad=.BostonRef~new('entity','E03','sha256:'copies('c',64))
call check rejects(b,'candidateDenotes',.array~of(r,bad,individual,ref,'qualification')), 'cross-reading refusal'
bad=.BostonRef~new('entity','E99',id)
call check rejects(b,'candidateDenotes',.array~of(r,bad,individual,ref,'qualification')), 'unknown reading entity refusal'
call check rejects(b,'candidateDenotes',.array~of(r,entity,classref,ref,'qualification')), 'class not individual'
call check rejects(b,'candidateMatches',.array~of(individual,c,'qualification')), 'individual not class'
bad=.KnowledgeConceptLink~new(ref,'submarine','00000001-n',store)
call check rejects(b,'candidateMatches',.array~of(classref,bad,'qualification')), 'conflicting dual key'
call check rejects(b,'candidateMatches',.array~of(classref,c,'qualification','ILI',0)), 'invalid score'
numericSection=ref~withSection('001')
call check rejects(b,'articleRef',.array~of(numericSection)), 'v0.47 non-exact section refused'
call check numericSection~section == '001', 'original evidence preserved'
say tests 'native Boston bridge checks passed'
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
rejects:
  procedure
  use arg target,msg,args
  signal on syntax name caught
  x=target~sendWith(msg,args)
  return .false
caught:
  return .true
::requires 'KnowledgeBostonBridge.cls'
::requires 'json.cls'
::class FixtureReader
::attribute cs get
::method init
  expose cs
  use strict arg cs
