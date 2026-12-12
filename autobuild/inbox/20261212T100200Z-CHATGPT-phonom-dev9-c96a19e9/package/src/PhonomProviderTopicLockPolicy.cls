/* Architecture Tom Dyer; implementation ChatGPT.
   Reuse Topic Follower's native independent-cue lock, not a second tracker. */
::class PhonomProviderTopicLockPolicy subclass PhonomTopicLockPolicy public
::method init
  use strict arg
  self~init:super
::method assess
  use strict arg session
  if \session~isA(.TopicSession) then raise syntax 93.900 array('Expected TopicSession')
  if \session~hasMethod('CONTEXT') then raise syntax 93.900 array('Provider lock requires Topic Follower dev4 or later')
  ctx = session~context('subject')
  state = 'UNLOCKED'
  node = .nil
  if ctx~state == 'LOCKED' & ctx~node \== .nil then do
    state = 'LOCKED'
    node = ctx~node
  end
  return .PhonomTopicLock~new(state,node,ctx~node,ctx~probability,ctx~margin,ctx~evidence)
::requires 'PhonomTopicPredictor.cls'
