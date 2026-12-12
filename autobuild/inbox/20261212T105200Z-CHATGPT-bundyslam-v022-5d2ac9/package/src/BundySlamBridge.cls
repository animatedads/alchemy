/* BundySlam -> existing SlamStore schema (shape, instance, edge, prior).
 * Fail closed on missing provenance hash. Does not assign TESTED or PROVED.
 * Contract checked against SlamStore.cls on animatedads/alchemy main,
 * 2026-10-30: unitInsert, markerId, shapeId, instanceInsert, edgeAdd.
 */
::class BundySlamBridge public
::method ingest
  use strict arg deck, store, sha256
  /* The canonical text is the UNIQUE identity in SlamStore.shape.  Using
     different family values with the same canon silently aliases dialects.
     Refuse an unrecognised dialect rather than train the wrong language. */
  dialect = deck~profile
  if dialect \== 'MVS-3.8J' & dialect \== 'zOS-modern' then ,
    raise syntax 93.900 array('BundySlam bridge: unsupported JCL dialect ' || dialect)
  identity = 'BUNDY.JCL.' || dialect
  hash = translate(strip(sha256))
  if length(hash) \= 64 | \datatype(hash, 'X') then ,
    raise syntax 93.900 array('BundySlam requires the exact 64-hex SHA-256 of source bytes')
  src = deck~source
  /* Source bytes are preserved in deck; store only deterministic shapes,
     card position and scoped bindings, never private data-card contents. */
  sig = 'BUNDY.JCL.0.2.2|' || dialect || '|' || hash
  uid = store~unitInsert(src, 'JCL-DECK', 'BundySlam', 'PHYSICAL', 1, sig)
  if uid == 0 then return 0
  prev = store~markerId(identity || '.CARDS', 'START')
  do c over deck~cards
    kind = c['KIND']
    canon = identity || '.CARD.' || kind
    node = store~shapeId('JCL_CARD', dialect, canon)
    binding = 'CARD=' || c['INDEX'] || ';JOB=' || c['JOB'] || ,
      ';STEP=' || c['STEP'] || ';DD=' || c['DD'] || ,
      ';COL72=' || c2x(c['COL72']) || ';BYTES=' || c['LENGTH']
    iid = store~instanceInsert(uid, 0, c['INDEX'], node, c['INDEX'], 1, binding, '')
    store~edgeAdd(prev, node)
    prev = node
  end
  store~edgeAdd(prev, store~markerId(identity || '.CARDS', 'END'))
  prev = store~markerId(identity || '.STATEMENTS', 'START')
  n = 0
  do st over deck~statements
    n += 1
    canon = identity || '.STATEMENT.' || st['OP']
    node = store~shapeId('JCL_STATEMENT', dialect, canon)
    firstCard = st['CARDS'][1]
    binding = 'NAME=' || st['NAME'] || ';STEP=' || st['STEP'] || ,
      ';DD=' || st['DD'] || ';FIRST_CARD=' || firstCard || ,
      ';CARD_COUNT=' || st['CARDS']~items
    iid = store~instanceInsert(uid, 0, deck~cards~items + n, node, firstCard, 1, binding, '')
    store~edgeAdd(prev, node)
    prev = node
  end
  store~edgeAdd(prev, store~markerId(identity || '.STATEMENTS', 'END'))
  return uid
