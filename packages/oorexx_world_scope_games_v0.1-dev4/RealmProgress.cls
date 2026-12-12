/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2.
   Game-specific checkpoint adapter for the common GameSaveService.
   Progress checkpoint, not a complete running-world restoration. */
::requires 'RealmGame.cls'
::requires 'Persistence.cls'

::class RealmProgress public
::method init
  expose session
  use strict arg session
::method saveState
  expose session
  use strict arg state,id
  snapshots=session~progress
  state~put(id,'schema','REALM-PROGRESS1')
  do npc over session~progressIds
    point=session~definitionPoint(npc)
    state~put(id,npc||'.x',point[1])
    state~put(id,npc||'.y',point[2])
    saved=snapshots[npc]
    state~put(id,npc||'.present',saved\==.nil)
    if saved\==.nil then do
      do key over .array~of('GREETED','QUESTDONE','VISITS')
        state~put(id,npc||'.'||key,saved[key])
      end
    end
  end
::method restoreState
  expose session
  use strict arg state,id
  if state~get(id,'schema')\=='REALM-PROGRESS1' then raise syntax 93.900 array('Wrong progress schema')
  snapshots=.directory~new
  /* Validate everything before changing the journal. */
  do npc over session~progressIds
    point=session~definitionPoint(npc)
    if state~get(id,npc||'.x')\==point[1] | state~get(id,npc||'.y')\==point[2] then raise syntax 93.900 array('World definition mismatch')
    present=state~get(id,npc||'.present')
    if present\==.true & present\==.false then raise syntax 93.900 array('Invalid presence flag')
    if \present then iterate
    greeted=state~get(id,npc||'.GREETED')
    quest=state~get(id,npc||'.QUESTDONE')
    visits=state~get(id,npc||'.VISITS')
    if greeted\==.true & greeted\==.false then raise syntax 93.900 array('Invalid greeted flag')
    if quest\==.true & quest\==.false then raise syntax 93.900 array('Invalid quest flag')
    if visits==.nil then raise syntax 93.900 array('Missing visits')
    if \visits~datatype('W') | visits<0 then raise syntax 93.900 array('Invalid visits')
    if (quest & \greeted) | (greeted & visits=0) then raise syntax 93.900 array('Inconsistent quest state')
    snapshot=.directory~new
    snapshot['GREETED']=greeted; snapshot['QUESTDONE']=quest; snapshot['VISITS']=visits
    snapshots[npc]=snapshot
  end
  session~restoreProgress(snapshots)
