/* RexxOS Object Execution v0.2-dev1 -- node runner: provider + executor + standby
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5).

   One process, one event loop, three duties:
     provider  holds resident blocks of the application's ClusterObjects,
               serves READ of committed rounds, commits WRITE (epoch- and
               task-generation fenced), answers PROFILE for the planner
     executor  runs a granted (block, round): if the block lives elsewhere it
               fetches the block's previous state and builds transient replicas
               (counted against MAXOBJ), prefetches the round's remote inputs
               (the internode shuffle), sends the application message to every
               object, and writes the new state back to the block's provider
     standby   SPARE only: keeps the latest checkpoint of adoptable blocks loaded
   While waiting on any reply the runner keeps serving others: no deadlock.
   No catch/finally: runs on interpreters without them.                         */

::requires 'Fabric.cls'
::requires 'Block.cls'
::requires 'Cluster.cls'
::requires 'Dependency.cls'

::class RunnerRuntime public subclass ClusterRuntime
::method init
  expose runner
  use strict arg runner
  self~setSteps(0, 0)
::method peer
  expose runner
  use strict arg id
  return runner~peerOf(id)
::method remoteValue
  expose runner
  use strict arg id
  return runner~remoteValue(id)

/* Heartbeat on its own thread, so a long application method (a deep search)
   does not cost the node its lease. It beats only while the main loop shows
   progress within stallUs: a stopped process goes silent at once, a wedged
   one after stallUs. */
::class Pulse public
::method init
  expose f node last stop stallUs
  use strict arg root, node, stallUs
  f = .LocalFabric~new(root)
  last = time('F'); stop = 0
::method progress unguarded
  expose last
  last = time('F')
::method stop unguarded
  expose stop
  stop = 1
::method start unguarded
  expose f node last stop stallUs
  reply
  numeric digits 20
  do while \stop
    if time('F') - last < stallUs then f~heartbeat(node)
    call SysSleep .2
  end

::class ApplicationRunner public

::method init
  expose f node role cap mu udp log arena blocks standby tasks reqSeq replies root,
         lastBeat lastFence lastStandby table pkg rt ctxReplicas ctxCache ctxMisses pulse inbox lastReadService
  use strict arg node, role, cap, mu, udp, root
  f = .LocalFabric~new(root)
  log = .RunLog~new(node)
  arena = .ObjectArena~new(cap)
  blocks = .directory~new; standby = .directory~new; tasks = .directory~new
  replies = .directory~new; reqSeq = 0; table = .nil; pkg = .nil
  lastBeat = 0; lastFence = 0; lastStandby = 0; lastReadService = 0
  inbox = .queue~new                -- dev3 (ChatGPT): messages wait here in arrival order
  ctxReplicas = .directory~new; ctxCache = .directory~new; ctxMisses = 0
  rt = .RunnerRuntime~new(self)
  .ClusterRuntime~install(rt)
  pulse = .Pulse~new(root, node, 60000000)

::method run
  expose f node role cap mu udp log root arena pulse
  signal on syntax name abort
  pid = SysQueryProcess('PID')
  identity = f~processIdentity(pid)
  f~heartbeat(node)
  pulse~start
  f~publish(root'/registration.'node, role cap mu udp pid identity)
  log~event('REGISTER', role 'maxobj='cap 'mu='mu 'pid='pid)
  do forever
    if f~exists(root'/stop') then leave
    if \self~pump then do
      t = self~nextTask
      if t == .nil then call SysSleep .01
      else if \self~runTask(t) then call SysSleep .01
    end
  end
  pulse~stop
  log~event('PEAK', 'resident='arena~peak 'maxobj='cap)
  log~event('STOP')
  return 0
abort:
  pulse~stop
  msg = condition('O')~message
  if pos('SELF_FENCED', msg) > 0 then do
    log~event('SELF_FENCED', 'lease revoked by manager; stopping without further writes')
    return 9
  end
  log~event('ABORT', msg)
  raise propagate

/* one pass of housekeeping and message handling; 1 if any message arrived.
   Called from the main loop and while waiting for a reply; never from inside
   application code (see serviceReads). */
::method pump
  expose f node role lastBeat lastFence lastStandby root pulse inbox
  now = f~now
  pulse~progress
  numeric digits 20
  if now - lastFence > 200000 then do
    if f~exists(root'/fenced.'node) then raise syntax 93.900 array('SELF_FENCED')
    self~checkFences; lastFence = now
  end
  if role == 'SPARE' & now - lastStandby > 300000 then do
    self~refreshStandby; lastStandby = now
  end
  got = 0
  self~collectInbox
  do while inbox~items > 0
    m = inbox~pull
    self~dispatch(m)
    got = 1
  end
  return got

::method collectInbox             -- move arrived messages to the in-memory FIFO
  expose f node inbox
  do m over f~receive(node)
    inbox~queue(m)
  end

/* dev3 (ChatGPT), merged in dev4: inside application loops (object construction,
   profiling, the shuffle and the round's own message) only READs of committed
   state are answered, at most every 100 ms; every other message keeps its place
   in the FIFO for the main loop, so no task or control message is dispatched
   inside a running task. dev5: a CAPABILITY probe is read-only too, and is
   answered here so a planning pass after a failover need not wait for a long task. dev2's Pulse keeps the lease; this also notices a fence. */
::method serviceReads
  expose f node root inbox lastReadService lastFence pulse
  pulse~progress
  numeric digits 20
  now = f~now
  if now - lastFence > 200000 then do
    if f~exists(root'/fenced.'node) then raise syntax 93.900 array('SELF_FENCED')
    lastFence = now
  end
  if now - lastReadService < 100000 then return
  lastReadService = now
  self~collectInbox
  n = inbox~items
  do n
    m = inbox~pull
    kind = word(m[1], 1)
    if kind == 'READ' then self~onRead(m)
    else if kind == 'CAPABILITY' then self~onCapability(m)   -- dev5: read-only probe, answered even mid-task
    else inbox~queue(m)
  end

::method waitPump                 -- pump, sleeping briefly when idle
  if \self~pump then call SysSleep .005

::method jobClass
  expose pkg f root
  use strict arg name
  if pkg == .nil then do
    do while \f~exists(root'/job.rex')
      call SysSleep .02
    end
    src = f~readLines(root'/job.rex')
    -- load the job's classes only: the main program is the submitter's business
    k = 0
    do i = 1 to src~items
      if left(strip(src[i]), 2) == '::' then do; k = i; leave; end
    end
    do i = 1 to k - 1
      src[i] = ''
    end
    pkg = .Package~new(root'/job.rex', src)
  end
  c = pkg~findClass(name)
  if c == .nil then raise syntax 93.900 array('job class not found:' name)
  return c

::method table                    -- blocks: array of (name first count)
  expose table f root rt
  if table == .nil then do
    lines = f~readLines(root'/blocks')
    if lines == .nil then return .nil
    table = .array~new
    do l over lines
      parse var l n first count
      table~append(.array~of(n, first, count))
    end
    rt~setPopulation(f~read(root'/population'))
  end
  return table

::method entry
  use strict arg P
  do b over self~table
    if b[1] == P then return b
  end
  raise syntax 93.900 array('unknown block' P)

::method blockOf
  use strict arg id
  do b over self~table
    if id >= b[2] & id < b[2] + b[3] then return b
  end
  raise syntax 93.900 array('no block owns object' id)

::method newReq
  expose node reqSeq
  reqSeq = reqSeq + 1
  return node'-'reqSeq

/* ------------------------------------------------------------ messages */
::method dispatch
  expose replies
  use strict arg m
  parse value m[1] with kind reqid .
  select
    when kind == 'CAPABILITY' then self~onCapability(m)
    when kind == 'PROVIDE' then self~onProvide(m)
    when kind == 'TASK'    then self~onTask(m)
    when kind == 'PROFILE' then self~onProfile(m)
    when kind == 'READ'    then self~onRead(m)
    when kind == 'WRITE'   then self~onWrite(m)
    when kind == 'READREPLY' | kind == 'READREJECT' | kind == 'WRITEACK' | kind == 'WRITEREJECT' then
      if replies~hasIndex(reqid) then replies[reqid] = m
    otherwise nop
  end

::method onCapability
  expose f root node log
  parse value arg(1)[1] with . key requirements
  ok = .Dependency~available(requirements)
  f~publish(root'/capability.'key'.'node, ok)
  log~event('DEPENDENCY_PROBE', requirements 'available='ok)

::method onProvide
  expose f node role cap log arena blocks standby root rt
  parse value arg(1)[1] with . P epoch resume first count mode className
  own = f~owner(P)
  if own == .nil then return
  if own[1] \== node | own[2] \= epoch then do
    log~event('PROVIDE_IGNORED', P 'epoch='epoch 'owner='own[1] own[2])
    return
  end
  if arena~used + count > cap then do
    log~event('PROVIDE_REFUSED', P 'count='count 'used='arena~used 'maxobj='cap)
    f~publish(root'/refused.'P'.'epoch, node)
    return
  end
  self~table
  cls = self~jobClass(className)
  arena~reserve(count)
  objs = self~createObjects(cls, first, count)
  b = .Block~new(P, first, count, epoch, objs)
  if mode == 'INIT' then do
    values = .array~new(count)
    do k = 1 to count
      values[k] = objs[k]~valueAt(0)
      if values[k] == .nil then raise syntax 93.900 array('object' first+k-1 'set no initial value')
    end
    f~writeCheckpoint(P, first, epoch, 0, values)
    b~committed = 0
    source = 'init'
  end
  else do
    source = ''
    sb = standby[P]
    if sb \== .nil then if sb[1] = resume then do
      b~install(resume, sb[2]); source = 'standby'
    end
    if source == '' then do
      values = f~loadCheckpoint(P, resume)
      if values == .nil then raise syntax 93.900 array('no checkpoint for' P 'round' resume)
      b~install(resume, values); source = 'storage'
    end
    if resume > 0 then b~forget(0)
    b~committed = resume
    standby~remove(P)
  end
  blocks[P] = b
  f~publish(root'/state.'P, epoch b~committed)
  f~publish(root'/provided.'P'.'epoch, node b~committed)
  if role == 'SPARE' then do
    role = 'LIVE'
    log~event('PROMOTED', 'now LIVE')
  end
  log~event('PROVIDE', P 'epoch='epoch 'round='||b~committed 'objects='count 'source='source 'resident='arena~used'/'cap)

::method createObjects            -- application objects, registered by identity
  expose rt
  use strict arg cls, first, count
  save = .array~of(rt~readStep, rt~writeStep)
  rt~setSteps(0, 0)               -- init writes the initial (round 0) state
  objs = .array~new(count)
  do k = 1 to count
    o = cls~new(first + k - 1)
    o~clusterBind(first + k - 1)
    objs[k] = o
    self~serviceReads             -- dev4: READs only, throttled inside
  end
  rt~setSteps(save[1], save[2])
  return objs

::method onTask
  expose tasks log
  parse value arg(1)[1] with . P s gen name args
  key = P'.'s
  t = tasks[key]
  if t \== .nil then if t['GEN'] >= gen then return
  t = .directory~new
  t['P'] = P; t['STEP'] = s; t['GEN'] = gen; t['STATE'] = 'NEW'
  t['NAME'] = name; t['ARGS'] = args
  tasks[key] = t
  log~event('TASK', P 'round='s 'gen='gen 'message='name args)

/* planner support: which blocks will this block's objects read this round? */
::method onProfile
  expose f blocks root rt log
  parse value arg(1)[1] with . P s name args
  b = blocks[P]
  if b == .nil then return
  if \b~objects[1]~hasMethod('INPUTS') then do
    f~publish(root'/profile.'P'.'s, 'UNKNOWN')
    return
  end
  save = .array~of(rt~readStep, rt~writeStep)
  rt~setSteps(s - 1, s)
  counts = .directory~new
  argv = self~argArray(args)
  do o over b~objects
    self~serviceReads
    do r over o~sendWith('INPUTS', argv)
      q = self~blockOf(r~id)[1]
      if counts~hasIndex(q) then counts[q] = counts[q] + 1
      else counts[q] = 1
    end
  end
  rt~setSteps(save[1], save[2])
  out = .array~new
  do q over counts~allIndexes~sort
    out~append(q counts[q])
  end
  f~publish(root'/profile.'P'.'s, out~makeString('L', ' '))
  log~event('PROFILE', P 'round='s out~makeString('L', ' '))

::method argArray
  use strict arg args
  out = .array~new
  do w over args~makearray(' ')
    if w \== '' then out~append(w)
  end
  return out

/* ------------------------------------------------------------ provider */
::method onRead
  expose f node blocks
  m = arg(1)
  parse value m[1] with . reqid Q step from
  b = blocks[Q]
  if b == .nil then do
    f~send(from, node, 'READREJECT' reqid Q 'NOTPROVIDER')
    return
  end
  if step > b~committed then do
    b~pending~append(m)
    return
  end
  self~serveRead(b, m)

::method serveRead
  expose f node
  use strict arg b, m
  parse value m[1] with . reqid Q step from
  if \self~ensureStep(b, step) then do
    f~send(from, node, 'READREJECT' reqid Q 'NOROUND')
    return
  end
  out = .array~new
  do k = 2 to m~items
    id = m[k]
    out~append(id b~valueAt(id, step))
  end
  f~send(from, node, 'READREPLY' reqid Q step b~epoch, out)

::method ensureStep               -- a committed round may need loading from storage
  expose f
  use strict arg b, step
  if b~hasStep(step) then return 1
  if step > b~committed then return 0
  values = f~loadCheckpoint(b~name, step)
  if values == .nil then return 0
  b~install(step, values)
  return 1

::method servePending
  use strict arg b
  keep = .array~new
  do m over b~pending
    parse value m[1] with . . . step .
    if step <= b~committed then self~serveRead(b, m)
    else keep~append(m)
  end
  b~pending~empty
  do m over keep
    b~pending~append(m)
  end

::method onWrite
  expose f node
  m = arg(1)
  parse value m[1] with . reqid P s gen from
  values = .array~new
  do k = 2 to m~items
    values~append(m[k])
  end
  r = self~commit(P, s, gen, from, values)
  if r == 'ACK' then f~send(from, node, 'WRITEACK' reqid P s)
  else f~send(from, node, 'WRITEREJECT' reqid P s r)

::method commit                   -- ACK or a rejection reason
  expose f node blocks log root
  use strict arg P, s, gen, from, values
  b = blocks[P]
  if b == .nil then return 'NOTPROVIDER'
  own = f~owner(P)
  if own[1] \== node | own[2] \= b~epoch then do
    self~dropBlock(P, 'epoch' own[2] 'owner' own[1])
    return 'FENCED'
  end
  g = f~taskGrant(P, s)
  if g[1] \== from | g[2] \= gen then return 'STALE_TASK'
  if s <= b~committed then return 'ACK'           -- idempotent duplicate
  if s \= b~committed + 1 then return 'ORDER'
  if values~items \= b~count then return 'SHAPE'
  b~install(s, values)
  f~writeCheckpoint(P, b~first, b~epoch, s, values)
  b~committed = s
  f~publish(root'/state.'P, b~epoch s)
  log~event('COMMIT', P 'round='s 'epoch='||b~epoch 'from='from)
  self~servePending(b)
  return 'ACK'

::method checkFences
  expose f node blocks
  do P over blocks~allIndexes
    own = f~owner(P)
    b = blocks[P]
    if own[1] \== node | own[2] \= b~epoch then self~dropBlock(P, 'epoch' own[2] 'owner' own[1])
  end

::method dropBlock
  expose blocks arena log
  use strict arg P, why
  b = blocks[P]
  if b == .nil then return
  arena~release(b~count)
  blocks~remove(P)
  log~event('FENCED_BLOCK', P 'released' b~count 'objects;' why)

::method refreshStandby           -- adoptable blocks, smallest first, within MAXOBJ
  expose f node cap standby log root
  t = self~table
  if t == .nil then return
  order = .array~new
  do b over t
    order~append(right(b[3], 12, '0') b[1])
  end
  room = cap
  do e over order~sort
    parse var e count P
    count = count + 0
    if count > room then iterate
    room = room - count
    own = f~owner(P)
    if own == .nil then iterate
    if own[1] == node then iterate
    latest = f~latestStep(P)
    if latest < 0 then iterate
    sb = standby[P]
    if sb \== .nil then if sb[1] >= latest then iterate
    values = f~loadCheckpoint(P, latest)
    if values == .nil then iterate
    standby[P] = .array~of(latest, values)
    f~publish(root'/ack.'node'.'P, own[2] latest)
    log~event('STANDBY', P 'round='latest 'epoch='own[2])
  end

/* ------------------------------------------------------------ executor */
::method nextTask
  expose tasks
  best = .nil
  do key over tasks~allIndexes
    t = tasks[key]
    if t['STATE'] \== 'NEW' then iterate
    if best == .nil then best = t
    else if t['STEP'] < best['STEP'] then best = t
    else if t['STEP'] = best['STEP'] & t['P'] << best['P'] then best = t
  end
  return best

::method isLocal
  expose f node blocks
  use strict arg q
  own = f~owner(q)
  if own == .nil then return 0
  return own[1] == node & blocks~hasIndex(q)

/* run one granted (block, round). 0 = not runnable yet, 1 = handled */
::method runTask
  expose f node cap log arena blocks rt ctxReplicas ctxCache ctxMisses root
  use strict arg t
  P = t['P']; s = t['STEP']; e = self~entry(P)
  first = e[2]; count = e[3]
  argv = self~argArray(t['ARGS'])
  if self~superseded(t) then do
    t['STATE'] = 'DROPPED'
    log~event('TASK_DROPPED', P 'round='s 'gen='t['GEN'] 'superseded before start')
    return 1
  end
  requirements = f~read(root'/requirements.'s)
  if requirements \== .nil then if \.Dependency~available(requirements) then do
    f~publish(root'/dependency-refusal.'P'.'s'.'t['GEN'], node requirements)
    t['STATE'] = 'DROPPED'
    log~event('DEPENDENCY_REFUSED', P 'round='s requirements)
    return 1
  end
  local = self~isLocal(P)
  replicated = 0
  if local then do
    b = blocks[P]
    if b~committed < s - 1 then return 0
    if \self~ensureStep(b, s - 1) then return 0
    objs = b~objects
  end
  else do
    -- data to processing: the block's previous state comes here as replicas
    if arena~used + count > cap then do
      log~event('NO_ROOM', P 'round='s 'needs' count 'used='arena~used 'maxobj='cap)
      return 0
    end
    ids = .array~new(count)
    do k = 1 to count
      ids[k] = first + k - 1
    end
    vals = self~fetch(P, ids, s - 1, t)
    if vals == .nil then return self~abandon(t, 0)
    arena~reserve(count)
    replicated = count
    objs = self~createObjects(self~jobClass(f~read(root'/class')), first, count)
    do o over objs
      o~setValue(s - 1, vals[o~id])
      if s - 1 \= 0 then o~dropRound(0)
      ctxReplicas[o~id] = o
    end
  end
  t['STATE'] = 'RUNNING'
  rt~setSteps(s - 1, s)
  ctxCache = .directory~new; ctxMisses = 0
  -- the internode shuffle: prefetch every remote input the objects declare
  prefetched = 0
  if objs[1]~hasMethod('INPUTS') then do
    need = .directory~new
    seen = .directory~new
    do o over objs
      self~serviceReads
      do r over o~sendWith('INPUTS', argv)
        if \r~isA(.RemoteRef) then iterate
        id = r~id
        if seen~hasIndex(id) then iterate
        seen[id] = 1
        q = self~blockOf(id)[1]
        if \need~hasIndex(q) then need[q] = .array~new
        need[q]~append(id)
      end
    end
    do q over need~allIndexes
      got = self~fetch(q, need[q], s - 1, t)
      if got == .nil then return self~abandon(t, replicated)
      do id over got~allIndexes
        ctxCache[id] = got[id]
      end
      prefetched = prefetched + need[q]~items
    end
  end
  -- the application's own message, sent to every object of the block
  name = t['NAME']
  if requirements \== .nil then if \.Dependency~available(requirements) then do
    f~publish(root'/dependency-refusal.'P'.'s'.'t['GEN'], node requirements)
    log~event('DEPENDENCY_REFUSED', P 'round='s requirements)
    return self~abandon(t, replicated)
  end
  started = f~now
  values = .array~new(count)
  do k = 1 to count
    o = objs[k]
    drop result
    o~sendWith(name, argv)
    if var('result') then o~setValue(s, result)
    v = o~valueAt(s)
    if v == .nil then raise syntax 93.900 array('object' o~id 'set no value in round' s)
    values[k] = v
    self~serviceReads             -- dev4: was a full pump in dev2 (re-entrant dispatch)
  end
  misses = ctxMisses
  if replicated > 0 then do
    arena~release(replicated)
    ctxReplicas = .directory~new
  end
  ctxCache = .directory~new
  log~event('COMPUTED', P 'round='s 'objects='count 'replicas='replicated 'shuffled='prefetched 'onDemand='misses 'secs='format(f~since(started) / 1000000,,2))
  r = self~writeBack(t, values)
  if r == 'ACK' then do
    t['STATE'] = 'DONE'
    log~event('DONE', P 'round='s 'gen='t['GEN'])
  end
  else do
    if local then if blocks~hasIndex(P) then blocks[P]~forget(s)
    t['STATE'] = 'DROPPED'
    log~event('TASK_DROPPED', P 'round='s 'gen='t['GEN'] r)
  end
  return 1

::method abandon
  expose arena ctxReplicas ctxCache log
  use strict arg t, replicated
  if replicated > 0 then arena~release(replicated)
  ctxReplicas = .directory~new; ctxCache = .directory~new
  t['STATE'] = 'DROPPED'
  log~event('TASK_DROPPED', t['P'] 'round='t['STEP'] 'superseded while fetching')
  return 1

::method superseded               -- has the manager re-granted this task elsewhere?
  expose f node root
  use strict arg t
  g = f~taskGrant(t['P'], t['STEP'])
  return g[1] \== node | g[2] \= t['GEN']

/* fetch ids of block q at a committed round; serves others while waiting.
   Returns directory id -> value, or .nil if task t was superseded meanwhile. */
::method fetch
  expose f node blocks replies log
  use strict arg q, ids, step, t=.nil
  do attempt = 1
    if t \== .nil then if self~superseded(t) then return .nil
    if self~isLocal(q) then do
      b = blocks[q]
      if b~committed >= step then if self~ensureStep(b, step) then do
        out = .directory~new
        do id over ids
          out[id] = b~valueAt(id, step)
        end
        return out
      end
      self~waitPump
      iterate
    end
    own = f~owner(q)
    reqid = self~newReq
    replies[reqid] = 0
    f~send(own[1], node, 'READ' reqid q step node, ids)
    t0 = f~now
    do while replies[reqid] == 0 & f~since(t0) < 1500000
      self~waitPump
    end
    m = replies[reqid]
    replies~remove(reqid)
    if m \== 0 then do
      parse value m[1] with kind .
      if kind == 'READREPLY' then do
        out = .directory~new
        do k = 2 to m~items
          parse value m[k] with id v
          out[id] = v
        end
        return out
      end
    end
    log~event('READ_RETRY', q 'round='step 'provider was' own[1])
    call SysSleep .1
  end

/* on-demand read of one remote object (an input INPUTS did not declare) */
::method remoteValue
  expose ctxCache ctxMisses rt
  use strict arg id
  if ctxCache~hasIndex(id) then return ctxCache[id]
  ctxMisses = ctxMisses + 1
  got = self~fetch(self~blockOf(id)[1], .array~of(id), rt~readStep)
  ctxCache[id] = got[id]
  return got[id]

/* resolve an object id for application code: replica, resident, or remote */
::method peerOf
  expose ctxReplicas blocks rt
  use strict arg id
  if ctxReplicas~hasIndex(id) then return ctxReplicas[id]
  do P over blocks~allIndexes
    b = blocks[P]
    if b~contains(id) then do
      if b~committed >= rt~readStep then if self~ensureStep(b, rt~readStep) then return b~object(id)
      leave
    end
  end
  return .RemoteRef~new(id)

::method writeBack                -- ACK, or the final rejection reason
  expose f node replies log
  use strict arg t, values
  P = t['P']; s = t['STEP']
  do attempt = 1
    if self~superseded(t) then return 'STALE_TASK'
    if self~isLocal(P) then r = self~commit(P, s, t['GEN'], node, values)
    else do
      own = f~owner(P)
      reqid = self~newReq
      replies[reqid] = 0
      f~send(own[1], node, 'WRITE' reqid P s t['GEN'] node, values)
      t0 = f~now
      do while replies[reqid] == 0 & f~since(t0) < 1500000
        self~waitPump
      end
      m = replies[reqid]
      replies~remove(reqid)
      if m == 0 then r = 'TIMEOUT'
      else do
        parse value m[1] with kind . . . why
        if kind == 'WRITEACK' then r = 'ACK'
        else r = why
      end
    end
    if r == 'ACK' | r == 'STALE_TASK' then return r
    log~event('WRITE_RETRY', P 'round='s r)
    call SysSleep .1
  end
