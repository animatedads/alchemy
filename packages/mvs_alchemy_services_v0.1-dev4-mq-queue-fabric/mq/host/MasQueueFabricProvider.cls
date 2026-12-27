/* MasQueueFabricProvider.cls - Queue Fabric behind the MAS queue provider
 * interface, and behind the MQ personality.
 *
 * ChatGPT's MAS design left MasMemoryQueueProvider in memory and said the
 * production packages bind behind the provider interface. This is that
 * binding: no queue manager is manufactured here. ObjectQueueManager
 * (oorexx_queue_fabric v0.9-dev15) keeps the messages, journals them
 * durably under storeRoot, and does delivery. This class only translates:
 * MAS/MQ names, bytes and reason codes on one side, Queue Fabric
 * principals, grants and persistent puts on the other.
 *
 * Architecture: Tom Dyer. Code: Muse.
 */
::class MasQueueFabricProvider public
::method init public
  expose qm principal known maxDepths namesFile
  use strict arg storeRoot, principalArg = 'MAS'
  principal = principalArg
  known = .directory~new
  maxDepths = .directory~new
  qm = .ObjectQueueManager~new(storeRoot, .QueueGraphPayloadCodec~new, 'admin')
  /* The manager recovers queues from its journal but does not list
     them, so defined names are kept beside the journal. That is what
     lets MQOPEN refuse an undefined queue with 2085 after a restart,
     instead of adopting anything it is asked for. */
  namesFile = storeRoot || '/mas-queues.txt'
  if SysFileExists(namesFile) then do
    s = .stream~new(namesFile)
    do while s~lines > 0
      parse value s~lineIn with nm md
      if nm <> '' then do; known[nm] = .true; maxDepths[nm] = md + 0; end
    end
    s~close
  end

::attribute principal get

::method _key private
  use strict arg name
  return name~string~strip~translate

::method define public
  /* DEFINE QLOCAL: permanent queue, grants for the MAS principal.
     Returns .true if created, .false if it already existed. */
  expose qm principal known maxDepths namesFile
  use strict arg name, maxDepth = 0
  key = self~_key(name)
  if known~hasIndex(key) then return .false
  r = qm~createQueue(key, 'PERMANENT', 'MAS', maxDepth, 'admin')
  created = r~ok
  if \r~ok & r~code <> 'QUEUE_EXISTS' then
    raise syntax 88.900 array('MAS_QF_DEFINE:' r~code ':' r~detail)
  do action over .array~of(.QueueAccess~PUT, .QueueAccess~GET, .QueueAccess~BROWSE)
    g = qm~grant(key, principal, action, 'admin')
    if \g~ok & g~code <> 'GRANT_EXISTS' then
      raise syntax 88.900 array('MAS_QF_GRANT:' g~code ':' g~detail)
  end
  known[key] = .true
  maxDepths[key] = maxDepth
  s = .stream~new(namesFile)
  s~open('write append')
  s~lineOut(key maxDepth)
  s~close
  return created

::method exists public
  expose known
  use strict arg name
  return known~hasIndex(self~_key(name))

::method delete public
  expose qm known maxDepths namesFile
  use strict arg name
  key = self~_key(name)
  r = qm~deleteQueue(key, 'admin')
  if r~ok then do
    known~remove(key)
    if maxDepths~hasIndex(key) then maxDepths~remove(key)
    s = .stream~new(namesFile)
    s~open('write replace')
    do nm over known~allIndexes
      s~lineOut(nm maxDepths[nm])
    end
    s~close
  end
  return r~ok

::method list public
  expose known
  return known~allIndexes~sort

::method maxDepth public
  expose maxDepths
  use strict arg name
  key = self~_key(name)
  if maxDepths~hasIndex(key) then return maxDepths[key]
  return 0

/* ---- MAS provider interface: put(name,payload)->depth,
        get(name)->payload or .nil, depth(name) ---- */
::method put public
  expose qm principal
  use strict arg name, payload
  self~define(name)
  opts = .table~new
  opts['persistent'] = .true
  r = qm~put(self~_key(name), payload, opts, principal)
  if \r~ok then raise syntax 88.900 array('MAS_QF_PUT:' r~code ':' r~detail)
  return self~depth(name)

::method get public
  expose qm principal
  use strict arg name
  self~define(name)
  r = qm~get(self~_key(name), principal)
  if \r~ok then do
    if r~code == 'QUEUE_EMPTY' then return .nil
    raise syntax 88.900 array('MAS_QF_GET:' r~code ':' r~detail)
  end
  return r~value~payload

::method browse public
  expose qm principal
  use strict arg name
  self~define(name)
  r = qm~browse(self~_key(name), principal)
  if \r~ok then do
    if r~code == 'QUEUE_EMPTY' then return .nil
    raise syntax 88.900 array('MAS_QF_BROWSE:' r~code ':' r~detail)
  end
  return r~value~payload

::method depth public
  expose qm principal
  use strict arg name
  self~define(name)
  r = qm~depth(self~_key(name), principal)
  if \r~ok then raise syntax 88.900 array('MAS_QF_DEPTH:' r~code ':' r~detail)
  return r~value['total']

::requires 'ObjectQueueFabric.cls'
