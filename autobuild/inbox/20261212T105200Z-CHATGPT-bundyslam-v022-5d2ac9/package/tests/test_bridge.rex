/* Test against the documented current SlamStore interface with a spy.
 * This is an interface test, not a test of an actual SQLite database. */
d = .BundySlam~new('MVS-3.8J', 'fixture')
d~feedCard('//J JOB CLASS=A,')
d~feedCard('//             MSGCLASS=A')
d~feedCard('//S EXEC PGM=IEFBR14')
d~finish
store = .SpyStore~new
hash = copies('A',64)
uid = .BundySlamBridge~new~ingest(d,store,hash)
call ok 'unit inserted', uid == 1
call ok 'all card and statement instances', store~instances~items == 5
call ok '3 card instances before 2 statement instances', store~instances[4]['LINE'] == 1
call ok 'card and statement edges', store~edges~items == 7
call ok 'continuation recognised as shape', store~shapeNames~hasIndex('BUNDY.JCL.MVS-3.8J.CARD.CONTINUATION')
call ok 'statement JOB retained as shape', store~shapeNames~hasIndex('BUNDY.JCL.MVS-3.8J.STATEMENT.JOB')
call ok 'no claim of TESTED', store~lessons == 0
call ok 'hash included in immutable signature', pos(hash, store~signature) > 0
call ok 'repeat signature recognised', .BundySlamBridge~new~ingest(d,store,hash) == 0
/* One store, identical deck and hash, two dialects: shapes and prior edges
   may NOT be shared because the SQLite shape.canon column is globally unique. */
z = .BundySlam~new('zOS-modern', 'fixture')
z~feedCard('//J JOB CLASS=A,')
z~feedCard('//             MSGCLASS=A')
z~feedCard('//S EXEC PGM=IEFBR14')
z~finish
uidZ = .BundySlamBridge~new~ingest(z,store,hash)
call ok 'different dialect is a separate unit', uidZ \== 0
call ok 'modern card shapes have separate canons', store~shapeNames~hasIndex('BUNDY.JCL.zOS-modern.CARD.CONTINUATION')
call ok 'modern statement shapes have separate canons', store~shapeNames~hasIndex('BUNDY.JCL.zOS-modern.STATEMENT.JOB')
call ok 'legacy card shapes persist separately', store~shapeNames~hasIndex('BUNDY.JCL.MVS-3.8J.CARD.CONTINUATION')
call ok 'legacy and modern marker starts isolated', store~markers~hasIndex('BUNDY.JCL.MVS-3.8J.CARDS/START') & store~markers~hasIndex('BUNDY.JCL.zOS-modern.CARDS/START')
call ok 'two complete units have separate signatures', store~signatures~items == 2
call ok 'modern and legacy each have isolated physical cards', store~instances~items == 10
call ok 'ingesting modern duplicate is idempotent', .BundySlamBridge~new~ingest(z,store,hash) == 0
call ok 'only PRIOR tier, still no TESTED claims', store~lessons == 0
call ok 'no legacy generic canon remains', \store~shapeNames~hasIndex('BUNDY.CARD.CONTINUATION')
say 'BUNDY-SLAM BRIDGE: 19 / 19 PASS'
exit 0
ok: procedure
  parse arg what, yes
  if \yes then do
    say 'FAIL:' what
    exit 1
  end
  return
::class SpyStore public
::attribute instances get
::attribute edges get
::attribute shapeNames get
::attribute signature get
::attribute lessons get
::attribute markers get
::attribute signatures get
::method init
  expose instances edges shapeNames signature lessons markers signatures
  instances = .array~new
  edges = .array~new
  shapeNames = .directory~new
  signature = ''
  lessons = 0
  markers = .directory~new
  signatures = .directory~new
::method unitInsert
  expose signature signatures
  use arg path, kind, owner, selector, line, sig
  if signatures~hasIndex(sig) then return 0
  signatures[sig] = .true
  signature = sig
  return signatures~items
::method markerId
  expose markers
  use arg context, side
  key = context || '/' || side
  markers[key] = .true
  return key
::method shapeId
  expose shapeNames
  use arg kind, family, canonical
  shapeNames[canonical] = .true
  return canonical
::method instanceInsert
  expose instances
  use arg uid, parent, sequence, node, line, repeat, binding, consts
  e = .directory~new
  e['LINE'] = line
  e['NODE'] = node
  e['BINDING'] = binding
  instances~append(e)
  return instances~items
::method edgeAdd
  expose edges
  use arg prev, next, n = 1
  edges~append(prev || ' -> ' || next)
::requires '../src/BundySlam.cls'
::requires '../src/BundySlamBridge.cls'
