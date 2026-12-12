/* Gopher publication static contract validated by actual ooRexx 5.3.0 r13938 */
root = 'packs/jdorfx-bsf/'
sphere = .json~fromJsonFile(root||'00-sphere.json')
profile = .json~fromJsonFile('profiles/jdorfx-bsf.json')
access = .json~fromJsonFile(root||'01-access-policy.json')
call assert sphere['id'] == 'jdorfx-bsf', 'sphere-id'
call assert sphere['id'] == profile['id'], 'profile-id'
call assert sphere['access_policy'] == access['id'], 'access-id'
call assert sphere['start_here']~items == 4, 'start-here-count'
articles = .directory~new
files = .array~of('jdorfx-bsf.current','jdorfx-bsf.r13938-native','jdorfx-bsf.estate-witness','jdorfx-bsf.remaining-gates')
do id over files
  doc = .json~fromJsonFile(root||'articles/'||id||'.json')
  call assert doc['kind'] == 'article', id'-kind'
  call assert doc['id'] == id, id'-id'
  call assert doc['sphere'] == sphere['id'], id'-sphere'
  call assert doc['invariants']~items > 0, id'-invariants'
  call assert doc['provenance']~items > 0, id'-provenance'
  articles[id] = doc
end
do id over files
  doc = articles[id]
  do rel over doc['related']
    call assert articles~hasIndex(rel), id'-related-'rel
  end
end
say 'PASS ooRexx 5.3 Gopher sphere JSON: four articles and all references'
exit 0
assert: procedure
  use arg verdict, label
  if \verdict then do
    say 'FAIL' label
    exit 1
  end
  return
::requires 'json.cls'
