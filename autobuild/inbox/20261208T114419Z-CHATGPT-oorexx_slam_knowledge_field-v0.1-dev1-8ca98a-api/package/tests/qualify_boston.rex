src=.KnowledgeSource~new('enwiki','2026-11-01',copies('a',64),'https://dumps.wikimedia.org/test','CC-BY-SA-4.0')
ref=.KnowledgeReference~new(src,'101','9001','Naval training')
store=.ConceptStore~new('tests/fixtures/concepts.words')
if \store~loadSynsetMap('tests/fixtures/wn_map.words') then exit 1
store2=.ConceptStore~new('tests/fixtures/concepts.words')
store2~loadSynsetMap('tests/fixtures/wn_map.words')
tests=0
link=.KnowledgeConceptLink~new(ref,'submarine','04354832-n',store)
call check link~status == 'RESOLVED', 'resolved'
call check link~concept == store~concept('submarine'), 'native identity'
call check link~concept == store~concept('oewn:04354832-n'), 'synset identity'
call check link~concept~isInstanceOf(.Concept), 'native Concept class'
call check link~reference == ref, 'provenance identity'
call check link~resolve(store2)~concept == store2~concept('submarine'), 'cross-store resolution'
call check link~resolve(store2)~concept \== link~concept, 'no foreign instance reuse'
call check .KnowledgeConceptLink~new(ref,'military','',store)~concept == store~concept('military'), 'hand concept'
call check .KnowledgeConceptLink~new(ref,'submarine','00975014-n',store)~status == 'CONFLICT', 'mismatch'
call check .KnowledgeConceptLink~new(ref,'submarine','00000001-n',store)~status == 'CONFLICT', 'known name wrong unknown synset'
call check .KnowledgeConceptLink~new(ref,'absent','04354832-n',store)~status == 'CONFLICT', 'known synset wrong name'
call check .KnowledgeConceptLink~new(ref,'absent','00000001-n',store)~status == 'UNRESOLVED', 'unknown'
call check .KnowledgeConceptLink~new(ref,'submarine','',store)~status == 'CONFLICT', 'truncated synset'
call check .KnowledgeConceptLink~new(ref,'submarine','04354832-n')~concept == .nil, 'no store'
field=.KnowledgeField~new('naval','Naval warfare')~~addReference(ref)~~addConcept(link)
call check field~concepts[1] == link, 'native link'
call check field~concepts[1]~concept == store~concept('submarine'), 'field retains original instance'
say tests 'Boston Crab checks passed'
exit 0
check:
  procedure expose tests
  use arg ok, label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  tests+=1
  return
::requires 'KnowledgeField.cls'
::requires 'reader.cls'
