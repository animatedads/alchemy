/* RexxOS Object Execution v0.2-dev1 -- resident memory: arena, objects, blocks, log
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5). */

/* RunLog: single logging entry point. Adapter seam for oorexx_logging, which is
   not available to this build; replace the body of ~event to bind it. */
::class RunLog public
::method init
  expose node
  use strict arg node
::method event
  expose node
  use arg kind, detail=''
  say time('L') node kind detail

/* ObjectArena: MAXOBJ counts managed resident objects on this node. Values fetched
   from other nodes for a computation are transient inputs, not resident objects. */
::class ObjectArena public
::method init
  expose limit used peak
  use strict arg limit
  used = 0; peak = 0
::method reserve
  expose limit used peak
  use strict arg n
  if used + n > limit then raise syntax 93.900 array('MAXOBJ exceeded:' used '+' n '>' limit)
  used = used + n
  peak = max(peak, used)
::method release
  expose used
  use strict arg n
  used = max(0, used - n)
::method used
  expose used
  return used
::method peak
  expose peak
  return peak
::method limit
  expose limit
  return limit

/* Block: a memory-fabric block of logical objects [first, first+count-1],
   resident on exactly one provider at one owner epoch. The objects are the
   application's own ClusterObject instances. */
::class Block public
::method init
  expose name first count epoch committed objects pending
  use strict arg name, first, count, epoch, objects
  committed = -1
  pending = .array~new
::attribute name get
::attribute first get
::attribute count get
::attribute epoch get
::attribute committed
::attribute pending get
::attribute objects get
::method contains
  expose first count
  use strict arg id
  return id >= first & id < first + count
::method object
  expose objects first
  use strict arg id
  return objects[id - first + 1]
::method hasStep
  expose objects
  use strict arg step
  return objects[1]~valueAt(step) \== .nil
::method valueAt
  expose objects first
  use strict arg id, step
  return objects[id - first + 1]~valueAt(step)
::method install                  -- values array for a step
  expose objects
  use strict arg step, values
  do k = 1 to values~items
    objects[k]~setValue(step, values[k])
  end
::method forget
  expose objects
  use strict arg step
  do o over objects
    o~dropRound(step)
  end
