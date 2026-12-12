/* Structural verification uses estate ooRexx JSON, not a Python parser. */
parse arg root
if root=='' then exit 64
file=root'/packs/website-publisher/00-sphere.json'
sphere=load(file)
if sphere['id']\='website-publisher' | sphere['version']\='0.3' then raise syntax 93.900 additional('SPHERE_ID_VERSION')
ids=.array~of('publisher.start','publisher.editor','publisher.storage','publisher.authority', -
 'publisher.qualification','publisher.backlog','publisher.rasenfalcon-handoff', -
 'publisher.preview-pipeline','publisher.native-r13938')
if sphere['start_here']~items\=ids~items then raise syntax 93.900 additional('START_HERE_COUNT')
do id over ids
  if sphere['start_here']~hasItem(id)==0 then raise syntax 93.900 additional('ARTICLE_NOT_LINKED')
  article=load(root'/packs/website-publisher/articles/'id'.json')
  if article['id']\=id | article['sphere']\='website-publisher' then raise syntax 93.900 additional('ARTICLE_ID')
  if article['invariants']~items=0 | article['provenance']~items=0 then raise syntax 93.900 additional('ARTICLE_EMPTY')
end
profile=load(root'/profiles/website-publisher.json')
if profile['packs']~items=0 then raise syntax 93.900 additional('MISSING_PROFILE_PACK')
say 'PASS ooRexx Publisher Gopher sphere v0.3: 9 linked articles'
exit 0
load: procedure
 use strict arg file
 if \SysFileExists(file) then raise syntax 93.900 additional('MISSING:'file)
 call stream file,'C','OPEN READ'
 bytes=charin(file,1,chars(file));call stream file,'C','CLOSE'
 return .json~fromJSON(bytes)
::requires 'json.cls'
