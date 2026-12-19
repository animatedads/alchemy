/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::requires 'CratePlaySession.cls'
::class CrateReplayJournal public
::attribute complete get
::attribute session get
::method init
  expose session frames capacity complete
  use strict arg capacity=10000
  if \capacity~datatype('W') then raise syntax 98.900 array('Invalid frame capacity')
  if capacity<1 then raise syntax 98.900 array('Frame capacity must be positive')
  session=.CratePlaySession~new
  frames=.array~new
  complete=.true

/* Apply one simulation tick after its ordered input. Copy caller-owned input. */
::method frame
  expose session frames capacity complete
  use strict arg keys
  if \keys~isA(.Array) then raise syntax 98.900 array('Expected an array of keys')
  if keys~items>64 then raise syntax 98.900 array('Too many keys in frame')
  copy=.array~new
  do key over keys
    if \key~datatype('W') then raise syntax 98.900 array('Expected an integer key')
    copy~append(key)
  end
  if complete then do
    if frames~items<capacity then frames~append(copy)
    else complete=.false
  end
  do key over copy
    session~handleKey(key)
  end
  session~advance

/* Reconstruct a fresh session. Refuse incomplete recordings. */
::method replay
  expose frames complete
  if \complete then raise syntax 98.900 array('Replay journal is incomplete')
  restored=.CratePlaySession~new
  do keys over frames
    do key over keys
      restored~handleKey(key)
    end
    restored~advance
  end
  return restored

::method frameCount
  expose frames
  return frames~items
