/* RexxOS Object Execution v0.2-dev1 -- execution manager (runs inside the submitter)
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5).

   The job's main program drives it through ManagerRuntime:
     ClusterArray~new(n, cls)   -> start: discover nodes, ship the job, place blocks
     cells~anyMessage(args)     -> round: profile, plan, grant, wait (with failover)
     cells~digest               -> digest of the final round, read from storage
   Failover and planned movement share one path: bump the owner epoch, restore
   from the last valid checkpoint, re-plan the unfinished round.               */

::requires 'Fabric.cls'
::requires 'Block.cls'
::requires 'Planner.cls'
::requires 'Cluster.cls'

::class ManagerRuntime public subclass ClusterRuntime
::method init
  expose manager
  use strict arg manager
  self~setSteps(0, 0)
::method create
  expose manager
  use strict arg n, cls
  self~setPopulation(n)
  manager~start(n, cls)
::method round
  expose manager
  use strict arg r, name, args
  manager~round(r, name, args)
::method digest
  expose manager
  use strict arg r
  return manager~digest(r)
::method values
  expose manager
  use strict arg r
  return manager~values(r)
::method peer
  raise syntax 93.900 array('the main program addresses the population through its ClusterArray')
::method remoteValue
  raise syntax 93.900 array('the main program addresses the population through its ClusterArray')

::class ExecutionManager public

::method init
  expose f root expected jobPath log nodes blocks assign planner leaseUs pview prev
  use strict arg f, expected, jobPath
  root = f~root
  log = .RunLog~new('MANAGER')
  nodes = .directory~new          -- name -> (role cap mu udp pid identity)
  blocks = .array~new             -- (name first count provider)
  assign = .directory~new         -- 'P.r' -> (node gen)
  pview = .directory~new
  prev = .directory~new
  leaseUs = 3000000

::method start
  expose f root log blocks planner pview jobClass
  use strict arg n, cls
  jobClass = cls                  -- dev5: the job class may declare placement requirements
  self~discover
  lines = f~readLines(self~jobPath)
  f~publishLines(root'/job.rex', lines)
  f~publish(root'/class', cls~id)
  f~publish(root'/population', n)
  log~event('JOB', self~jobPath 'class='cls~id 'population='n)
  self~partition(n)
  self~refreshView
  planner = .Planner~new(blocks, pview)
  do b over blocks
    f~publishOwner(b[1], b[4], 1, 0)
    f~send(b[4], 'MANAGER', 'PROVIDE' b[1] 1 0 b[2] b[3] 'INIT' cls~id)
  end
  do b over blocks
    self~waitFor('provided.'||b[1]'.1')
  end

::method jobPath
  expose jobPath
  return jobPath

::method refreshView              -- the planner's live view (role cap mu udp)
  expose nodes pview
  do n over nodes~allIndexes
    nd = nodes[n]
    pview[n] = .array~of(nd[1], nd[2], nd[3], nd[4])
  end

::method discover
  expose f root expected nodes log
  do attempt = 1 to 1500
    call SysFileTree root'/registration.*', p., 'FO'
    k = 0
    do i = 1 to p.0
      if right(p.i, 4) \= '.tmp' then k = k + 1
    end
    if k >= expected then leave
    call SysSleep .02
  end
  if k < expected then raise syntax 93.900 array('registration timeout:' k 'of' expected)
  do i = 1 to p.0
    name = substr(p.i, lastpos('/', p.i) + 1)
    if right(name, 4) = '.tmp' then iterate
    name = substr(name, length('registration.') + 1)
    parse value f~read(p.i) with role cap mu udp pid identity
    nodes[name] = .array~of(role, cap, mu, udp, pid, identity)
    log~event('NODE', name role 'maxobj='cap 'mu='mu 'udp='udp)
  end

::method partition                -- one block per live node, smallest MAXOBJ first
  expose f root nodes blocks log
  use strict arg n
  order = .array~new
  do nd over nodes~allIndexes
    if nodes[nd][1] == 'LIVE' then order~append(right(nodes[nd][2], 12, '0') nd)
  end
  first = 1; k = 0
  lines = .array~new
  do e over order~sort
    parse var e cap nd
    if first > n then leave
    count = min(cap + 0, n - first + 1)
    k = k + 1
    blocks~append(.array~of('P'k, first, count, nd))
    lines~append('P'k first count)
    log~event('BLOCK', 'P'k 'objects' first'..'first+count-1 'provider='nd 'maxobj='cap+0)
    first = first + count
  end
  if first <= n then raise syntax 93.900 array('insufficient live MAXOBJ for' n 'objects')
  f~publishLines(root'/blocks', lines)

/* wait for a fabric file, watching leases (failover can happen meanwhile) */
::method waitFor
  expose f root
  use strict arg name, seconds=60
  t0 = f~now
  do while \f~exists(root'/'name)
    self~watchLeases
    if f~since(t0) > seconds * 1000000 then raise syntax 93.900 array('timeout waiting for' name)
    call SysSleep .02
  end

/* one distributed round: every object of the population receives name(args) */
::method round
  expose f root log blocks assign prev roundArgs roundName activeRound jobClass
  use strict arg r, name, args
  argText = args~makeString('L', ' ')
  activeRound = r; roundName = name; roundArgs = argText
  -- dev5, dependency homing (ChatGPT): requirements are metadata of the job class
  req = ''
  if jobClass~hasMethod('PLACEMENTREQUIREMENTS') then req = jobClass~placementRequirements(name)
  if req == .nil then raise syntax 93.900 array('invalid placement requirements')
  if req \== '' then f~publish(root'/requirements.'r, req)
  log~event('ROUND', r name argText)
  self~plan(r)
  t0 = f~now
  do forever
    self~watchLeases
    done = 1
    do b over blocks
      if f~latestStep(b[1]) < r then do
        done = 0
        a = assign[b[1]'.'r]          -- dev5: a runner refused the grant for want of the dependency
        if a \== .nil then do
          refusal = f~read(root'/dependency-refusal.'||b[1]'.'r'.'a[2])
          if refusal \== .nil then raise syntax 93.900 array('DEPENDENCY_REVOKED' b[1] refusal)
        end
      end
    end
    if done then leave
    if f~since(t0) > 600000000 then raise syntax 93.900 array('round' r 'timed out')
    call SysSleep .02
  end
  do b over blocks
    a = assign[b[1]'.'r]
    if a \== .nil then prev[b[1]] = a[1]
  end
  drop activeRound                -- dev3 (ChatGPT): no round context outside a round
  log~event('ROUND_DONE', r)

::method profiles                 -- ask each provider what its block will read
  expose f root blocks roundName roundArgs
  use strict arg r
  sentTo = .directory~new         -- re-ask if a provider changes while we wait
  t0 = f~now
  do forever
    missing = 0
    do b over blocks
      if f~exists(root'/profile.'||b[1]'.'r) then iterate
      missing = 1
      if sentTo[b[1]] \== b[4] then do
        f~send(b[4], 'MANAGER', 'PROFILE' b[1] r roundName roundArgs)
        sentTo[b[1]] = b[4]
      end
    end
    if \missing then leave
    if f~since(t0) > 120000000 then raise syntax 93.900 array('timeout waiting for profiles of round' r)
    self~watchLeases
    call SysSleep .02
  end
  out = .directory~new
  do b over blocks
    line = f~read(root'/profile.'||b[1]'.'r)
    if line == 'UNKNOWN' then iterate
    prof = .directory~new
    do while line \= ''
      parse var line q c line
      prof[q] = c
    end
    out[b[1]] = prof
  end
  return out

/* plan the round for every block not yet committed, grant changed tasks.
   dev3 (ChatGPT): profiling watches leases and may fence a node and promote a
   spare, so the planner's view is refreshed after the profiles, not before.
   dev4 grant guard: immediately before each grant the chosen node is checked
   against the node table; if it is no longer LIVE the whole round is planned
   again from a fresh view. */
::method plan
  expose f root log blocks assign planner prev roundName roundArgs nodes
  use strict arg r
  do attempt = 1
    profiles = self~profiles(r)
    self~refreshView
    req = f~read(root'/requirements.'r)        -- dev5: capable nodes before cost
    if req == .nil then req = ''
    capabilities = .directory~new
    if req \== '' then do
      capabilities = self~dependencyView(r, req)
      self~refreshView
    end
    plan = planner~plan(r, profiles, prev, req, capabilities)
    out = .array~new
    replan = 0
    do e over plan
      parse value e[1] e[2] e[3] e[4] with P s nd cost
      self~watchLeases           -- may fence a node and plan again from inside;
      if f~latestStep(P) >= s then iterate           -- already committed
      key = P'.'s
      old = assign[key]          -- so the assignment is read after it
      if old \== .nil then if old[1] == nd & nodes[nd][1] \== 'DEAD' then do
        out~append('PLAN' P 'round='s 'exec='nd 'cost='cost e[5])
        iterate
      end
      if nodes[nd][1] \== 'LIVE' then do              -- the grant guard
        log~event('GRANT_GUARD', P 'round='s 'exec='nd 'is' nodes[nd][1]'; planning again')
        replan = 1
        leave
      end
      out~append('PLAN' P 'round='s 'exec='nd 'cost='cost e[5])
      gen = 1
      if old \== .nil then gen = old[2] + 1
      assign[key] = .array~of(nd, gen)
      f~publishTask(P, s, nd, gen)
      f~send(nd, 'MANAGER', 'TASK' P s gen roundName roundArgs)
      if gen > 1 then log~event('REASSIGN', P 'round='s 'from='old[1] 'to='nd 'gen='gen)
    end
    do l over out
      log~event(l)
    end
    old = f~readLines(root'/plan.txt')
    if old == .nil then old = .array~new
    do l over out
      old~append(l)
    end
    f~publishLines(root'/plan.txt', old)
    if \replan then return
    if attempt >= 10 then raise syntax 93.900 array('round' r 'could not be granted to a LIVE node after 10 plans')
  end

/* dev5, dependency homing (ChatGPT): a fresh probe per planning attempt, bounded
   wait. Local proof: no production capability inventory or admission lease. */
::method dependencyView
  expose f root nodes log probeSequence
  use strict arg r, req
  if \var('probeSequence') then probeSequence = 0
  probeSequence = probeSequence + 1
  key = r'.'probeSequence
  pending = .array~new
  do nd over nodes~allIndexes~sort
    if nodes[nd][1] \== 'LIVE' then iterate
    pending~append(nd)
    f~send(nd, 'MANAGER', 'CAPABILITY' key req)
  end
  out = .directory~new
  t0 = f~now
  do nd over pending
    file = root'/capability.'key'.'nd
    do while \f~exists(file)
      if f~since(t0) > 10000000 then raise syntax 93.900 array('CAPABILITY_PROBE_TIMEOUT' nd)
      call SysSleep .01
    end
    out[nd] = f~read(file)
    log~event('CAPABILITY', nd req 'available='out[nd])
  end
  return out

::method watchLeases
  expose f nodes leaseUs
  do n over nodes~allIndexes
    nd = nodes[n]
    if nd[1] == 'DEAD' then iterate
    if \f~alive(nd[5], nd[6]) then do
      self~declareDead(n, 'process exited')
      iterate
    end
    age = f~beatAge(n)
    if age \== .nil then if age > leaseUs then self~declareDead(n, 'lease expired age='age%1000'ms')
  end

::method declareDead
  expose f root nodes blocks assign log activeRound
  use strict arg n, why
  nodes[n][1] = 'DEAD'
  f~publish(root'/fenced.'n, why)               -- a resumed process reads this and stops
  log~event('FENCED', n why)
  do b over blocks
    if b[4] \== n then iterate
    P = b[1]
    own = f~owner(P)
    r = f~latestStep(P)
    target = self~chooseProvider(b[3])
    if target == .nil then raise syntax 93.900 array('no node can adopt' P b[3] 'objects')
    epoch = own[2] + 1
    f~publishOwner(P, target, epoch, r)       -- the fence: epoch bump with resume point
    f~send(target, 'MANAGER', 'PROVIDE' P epoch r b[2] b[3] 'RESTORE' f~read(root'/class'))
    log~event('PROMOTE', P 'to='target 'epoch='epoch 'resume='r 'was='n)
    b[4] = target
    if nodes[target][1] == 'SPARE' then nodes[target][1] = 'LIVE'
    self~waitFor('provided.'P'.'epoch)
  end
  -- re-plan the round in flight, but only once its tasks have been granted:
  -- initial profiling may precede grants, and the outer plan sees the new
  -- provider (dev3, ChatGPT). Committed blocks are skipped.
  if var('activeRound') then do
    granted = 0
    do k over assign~allIndexes
      parse var k . '.' s
      if s = activeRound then granted = 1
    end
    if granted then self~plan(activeRound)
  end

::method chooseProvider           -- smallest spare that fits, else a live node with room
  expose nodes blocks
  use strict arg count
  best = .nil
  do n over nodes~allIndexes~sort
    nd = nodes[n]
    if nd[1] \== 'SPARE' | nd[2] < count then iterate
    if best == .nil then best = n
    else if nd[2] < nodes[best][2] then best = n
  end
  if best \== .nil then return best
  do n over nodes~allIndexes~sort
    nd = nodes[n]
    if nd[1] \== 'LIVE' then iterate
    used = 0
    do b over blocks
      if b[4] == n then used = used + b[3]
    end
    if nd[2] - used >= count then return n
  end
  return .nil

::method values                   -- final values in id order, read from storage
  expose f blocks
  use strict arg r
  all = .array~new
  do b over blocks
    v = f~loadCheckpoint(b[1], r)
    if v == .nil then raise syntax 93.900 array('checkpoint missing' b[1] 'round' r)
    do one over v
      all~append(one)
    end
  end
  return all

::method digest
  expose f root blocks log
  use strict arg r
  all = .array~new
  do b over blocks
    v = f~loadCheckpoint(b[1], r)
    if v == .nil then raise syntax 93.900 array('checkpoint missing' b[1] 'round' r)
    do nd over v
      all~append(nd)
    end
    own = f~owner(b[1])
    log~event('FINAL', b[1] 'provider='own[1] 'epoch='own[2] 'objects='||b[3])
  end
  d = .Digest~of(1, all)
  log~event('RESULT', 'rounds='r 'digest='d 'objects='all~items)
  f~publish(root'/result', d)
  return d
