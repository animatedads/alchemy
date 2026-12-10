/* make_story_data.rex - Boston Crab's stories as job data for the grid     */
/* (v0.52). Architecture: Tom Dyer. Code: Claude (Opus 5.5).                */
/* usage: rexx grid/make_story_data.rex <out file> <story folder> ...       */
/* Run in the package folder after compile.rex. Writes Storage Fabric pins, */
/* not bytes, for grid/BostonReadJob.cls: the store (grid/BostonStorage.cls)*/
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
o~lineout('##BOSTON-STORAGE## generation' generation 'store' storeNode)
do role over .BostonStore~vocabularyRoles
  call pin role, .BostonStore~objectId('vocabulary', , role)
end
n = 0
do d over dirs~subWords
  nm = d
  if nm == '.' then nm = 'root'
  store~publishStory(d, nm)
  o~lineout('##BOSTON-STORY##' nm)
  call pin 'story', .BostonStore~objectId('story', nm, 'story')
  call pin 'cast', .BostonStore~objectId('story', nm, 'cast')
  n += 1
end
o~close
say 'wrote' n 'stories to' out 'as Storage Fabric pins (crypto:' store~verifier~provider')'
exit 0
pin:
  use arg role, oid
  ref = store~ref(oid)
  if ref == .nil then return
  o~lineout('##PIN##' role oid ref~digest)
  return
::requires 'grid/BostonReadJob.cls'
