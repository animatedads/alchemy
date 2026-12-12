/* Renderer-neutral snapshot contract: neither native Windows nor Wire owns behaviour. */
::class RcRendererProjection public
::method snapshot class
  use strict arg tree, renderer
  if renderer <> 'windows' & renderer <> 'wire' then raise syntax 88.900 array('unknown renderer')
  envelope=.directory~new
  envelope['schema']='alchemy.ui.renderer.snapshot/1'
  envelope['renderer']=renderer
  envelope['root']=tree~toData
  return envelope
::method dispatch class
  use strict arg tree, targetUid, eventName, payload
  node=tree~findUid(targetUid)
  if node==.nil then raise syntax 88.900 array('target not found')
  return node~emit(eventName,payload)
::requires 'RcExecutableTree.cls'
