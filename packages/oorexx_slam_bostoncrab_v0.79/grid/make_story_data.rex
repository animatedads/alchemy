/* make_story_data.rex - Boston Crab's stories as job data for the grid     */
/* (v0.54). Architecture: Tom Dyer. Code: Claude (Opus 5.5).                */
/* usage: rexx grid/make_story_data.rex <out file> <story folder> ...       */
/* Run in the package folder after compile.rex. Writes Storage Fabric pins, */
/* not bytes, one row a story (v0.54), for grid/BostonReadJob.cls: the store (grid/BostonStorage.cls)*/
/* publishes the compiled vocabulary and each folder's story.txt and        */
/* cast.words under object ids with the SHA-256 it works out, and each pin  */
/* written here is a ref that store holds. Folder '.' is the story "root". */
parse arg out dirs
call bostonFastCrypto
generation = 'boston-'.BostonReadJob~module_version
storeNode = 'boston-store'
store = .BostonStore~new(storeNode, directory())~publishVocabulary
o = .Stream~new(out)~~open('write replace')
/* the grid emulator drops a data file's first line (a CSV header) */
o~lineout('# Boston Crab job data for grid/BostonReadJob.cls, made by grid/make_story_data.rex; this first line is not read')
/* one row a story, with everything it needs: the grid splits rows among
   a job's parts (v0.54) */
vocab = ''
do role over .BostonStore~vocabularyRoles
  vocab = vocab pin(role, .BostonStore~objectId('vocabulary', , role))
end
n = 0
do d over dirs~subWords
  nm = d
  if nm == '.' then nm = 'root'
  store~publishStory(d, nm)
  row = '##BOSTON-STORY##' nm 'generation='generation 'store='storeNode vocab~strip
  row = row pin('story', .BostonStore~objectId('story', nm, 'story'))
  row = row pin('cast', .BostonStore~objectId('story', nm, 'cast'))
  o~lineout(row~strip)
  n += 1
end
o~close
say 'wrote' n 'stories to' out 'as Storage Fabric pins, one row a story (crypto:' store~verifier~provider')'
exit 0
pin:
  use arg role, oid
  ref = store~ref(oid)
  if ref == .nil then return ''
  return role'='oid'@'ref~digest
::requires 'grid/BostonReadJob.cls'
