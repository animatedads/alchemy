/* RexxOS Object Execution v0.2-dev1 -- the application-facing layer
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5).

   What a job author sees:
     ClusterObject  mixin: inherit it, and the object is registered with the
                    memory manager. Gives  id, value, value=, peer(id), peers(ids),
                    population.  value reads the previous round; value= writes
                    the current round (bulk-synchronous: every object sees the
                    same, complete previous state, wherever it is executing).
     ClusterArray   holds the population. Any message sent to it that it does not
                    understand is sent to every element, as one distributed round.
   The same script runs unchanged in one process (LocalRuntime, the reference)
   or across nodes (RunnerRuntime on each node, ManagerRuntime in the submitter). */

::class ClusterObject public mixinclass Object
::method clusterBind              -- framework only: identity assigned at creation
  expose clusterId
  use strict arg clusterId
::method id
  expose clusterId
  return clusterId
::method value
  expose hist
  if \var('hist') then return .nil
  return hist[.ClusterRuntime~current~readStep]
::method 'value='
  expose hist
  use strict arg v
  if \var('hist') then hist = .directory~new
  hist[.ClusterRuntime~current~writeStep] = v
::method valueAt                  -- framework: committed value of a round
  expose hist
  use strict arg step
  if \var('hist') then return .nil
  return hist[step]
::method setValue                 -- framework: install a committed value
  expose hist
  use strict arg step, v
  if \var('hist') then hist = .directory~new
  hist[step] = v
::method dropRound                -- framework: forget scratch/old rounds
  expose hist
  use strict arg step
  if var('hist') then hist~remove(step)
::method peer
  use strict arg id
  return .ClusterRuntime~current~peer(id)
::method peers
  use strict arg ids
  out = .array~new(ids~items)
  do i = 1 to ids~items
    out[i] = .ClusterRuntime~current~peer(ids[i])
  end
  return out
::method population
  return .ClusterRuntime~current~population

/* A reference to an object resident on another node. Code holding it just
   sends ~value; the runtime serves it from the round's shuffle, or fetches it. */
::class RemoteRef public
::method init
  expose id
  use strict arg id
::method id
  expose id
  return id
::method value
  expose id
  return .ClusterRuntime~current~remoteValue(id)
::method unknown
  expose id
  use arg name
  raise syntax 93.900 array('remote object' id 'only exposes id and value; message' name 'needs the object resident')

::class ClusterRuntime public
::method current class
  return .environment~clusterRuntimeCurrent
::method install class
  use strict arg rt
  .environment~clusterRuntimeCurrent = rt
  .environment~ClusterObject = .ClusterObject
  .environment~ClusterArray = .ClusterArray
  .environment~RemoteRef = .RemoteRef
::method readStep
  expose readStep
  return readStep
::method writeStep
  expose writeStep
  return writeStep
::method setSteps
  expose readStep writeStep
  use strict arg readStep, writeStep
::method population
  expose population
  return population
::method setPopulation
  expose population
  use strict arg population

/* Single process: the reference execution of the same script. */
::class LocalRuntime public subclass ClusterRuntime
::method init
  expose objects
  objects = .array~new
::method create
  expose objects
  use strict arg n, cls
  self~setPopulation(n)
  self~setSteps(0, 0)
  objects = .array~new(n)
  do i = 1 to n
    o = cls~new(i)
    o~clusterBind(i)
    objects[i] = o
  end
::method peer
  expose objects
  use strict arg id
  return objects[id]
::method remoteValue
  use strict arg id
  raise syntax 93.900 array('no remote objects in a single process')
::method round
  expose objects
  use strict arg r, name, args
  self~setSteps(r - 1, r)
  do o over objects
    drop result
    o~sendWith(name, args)        -- a method may return the new value or set self~value
    if var('result') then o~setValue(r, result)
    if o~valueAt(r) == .nil then raise syntax 93.900 array('object' o~id 'set no value in round' r)
  end
::method values
  expose objects
  use strict arg r
  values = .array~new(objects~items)
  do i = 1 to objects~items
    values[i] = objects[i]~valueAt(r)
  end
  return values
::method digest
  use strict arg r
  return .Digest~of(1, self~values(r))

/* The population. Unknown messages become distributed rounds. */
::class ClusterArray public
::method init
  expose rt round
  use strict arg n, cls
  rt = .ClusterRuntime~current
  rt~create(n, cls)
  round = 0
::method unknown
  expose rt round
  use arg name, args
  round = round + 1
  rt~round(round, name, args)
::method digest
  expose rt round
  return rt~digest(round)
::method values                   -- every object's value after the last round, in id order
  expose rt round
  return rt~values(round)
::method rounds
  expose round
  return round

::requires 'Fabric.cls'
