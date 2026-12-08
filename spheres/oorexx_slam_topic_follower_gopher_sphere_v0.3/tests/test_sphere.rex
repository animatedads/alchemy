parse source . . me
root = filespec('location',me)'..'
sid = 'slam-topic-follower'
pack = root'/packs/'sid
fails = 0
s = .json~fromJsonFile(pack'/00-sphere.json')
p = .json~fromJsonFile(pack'/01-access-policy.json')
profile = .json~fromJsonFile(root'/profiles/'sid'.json')
m = .json~fromJsonFile(root'/SOURCE_MANIFEST.json')
c = .json~fromJsonFile(pack'/corpora/'sid'.continuity.json')
call check s['id'] == sid & s['kind'] == 'sphere','sphere identity'
call check p['id'] == s['access_policy'],'policy'
do rule over p['rules']
  call check \rule['actions']~hasItem('write'),'read-only'
end
call check profile['packs']~hasItem('packs/'sid),'profile'
call check c['records']~items >= 8,'continuity'
sections = .set~new
do sec over s['sections']; sections~put(sec['id']); end
pins = .set~new
do src over m['sources']~allItems
  pins~put(src['artifact'] src['sha256'])
end
call SysFileTree pack'/articles/*.json','files.','FO'
arts = .directory~new
do i=1 to files.0
  a = .json~fromJsonFile(files.i)
  arts[a['id']] = a
end
call check arts~items == 7,'seven articles'
do a over arts~allItems
  call check a['sphere'] == sid & a['kind'] == 'article','article identity'
  call check sections~hasIndex(a['section']),'article section'
  call check a['summary']~length > 150 & a['invariants']~items > 0,'article substance'
  do pr over a['provenance']
    call check pins~hasIndex(pr['artifact'] pr['sha256']),'source pin'
    call check pr['sha256']~length == 64 & verify(pr['sha256'],'0123456789abcdef') == 0,'sha256'
  end
  do rel over a['related']; call check arts~hasIndex(rel),'related article'; end
end
do id over s['start_here']; call check arts~hasIndex(id),'start article'; end
say 'TOPIC_FOLLOWER_SPHERE' arts~items 'articles' c['records']~items 'continuity records' pins~items 'pins' fails 'failed'
exit (fails > 0)
check:
  use strict arg ok,label
  if \ok then do
    say 'FAIL:' label
    fails += 1
  end
  return
::requires 'json.cls'
