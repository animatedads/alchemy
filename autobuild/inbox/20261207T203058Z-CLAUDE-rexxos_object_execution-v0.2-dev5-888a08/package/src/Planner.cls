/* RexxOS Object Execution v0.2-dev1 -- memory-locality execution planner
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5).

   Per round, per block: route processing to data, or data to processing.
   Each block's provider reports the round's read profile (objects read per
   block, from the application's optional INPUTS method). For every live node X
   the planner prices running the block there:

     X is the provider (processing stays with its data):
        sum over other blocks Q of  reads(Q) * link(X, provider(Q))
     X is not the provider (block state travels to X as transient replicas):
        count * link(provider, X)          -- previous state to X
      + count * link(X, provider)          -- new state back to its provider
      + sum over Q not on X of  reads(Q) * link(X, provider(Q))
      and X must have count free under MAXOBJ for the replicas, else BLOCKED
     + a continuation hop if X differs from the previous round's executor.

   Links: same node 0, same MU = L2 (1), different MU = L3 (4), UDP-only = L4 (6).
   An UNKNOWN profile (no INPUTS method) keeps the block with its data.         */

::class Planner public

::method init
  expose blocks nodes l2 l3 l4 moveCost
  use strict arg blocks, nodes
  -- blocks: array of (name first count provider); nodes: directory -> (role cap mu udp)
  l2 = 1; l3 = 4; l4 = 6; moveCost = 1

::method link
  expose nodes l2 l3 l4
  use strict arg a, b
  if a == b then return 0
  na = nodes[a]; nb = nodes[b]
  if na[4] = 1 | nb[4] = 1 then return l4
  if na[3] == nb[3] then return l2
  return l3

::method providerOf
  expose blocks
  use strict arg name
  do b over blocks
    if b[1] == name then return b[4]
  end
  return .nil

::method free                     -- MAXOBJ headroom for transient replicas
  expose blocks nodes
  use strict arg nd
  used = 0
  do b over blocks
    if b[4] == nd then used = used + b[3]
  end
  return nodes[nd][2] - used

/* plan(round, profiles, prev) -> array of (block round node cost why)
   profiles: directory block -> (directory Q -> reads) or .nil when UNKNOWN
   prev:     directory block -> executor of the previous round            */
::method plan
  expose blocks nodes moveCost
  use strict arg r, profiles, prev, requirements="", eligible=(.directory~new)
  out = .array~new
  do b over blocks
    P = b[1]; count = b[3]; home = b[4]
    prof = profiles[P]
    best = .nil; bestCost = 0; alts = ''
    do nd over nodes~allIndexes~sort
      if nodes[nd][1] \== 'LIVE' then iterate
      if requirements \== '' then do
        if eligible[nd] \== 1 then do
          alts = alts nd':BLOCKED(dependency)'
          iterate
        end
      end
      -- Unknown read locality is not permission to execute on an incapable home.
      -- Keep home when possible; otherwise explicitly price state transfer only.
      if nd \== home & prof == .nil then do
        if requirements == '' | eligible[home] == 1 then iterate
      end
      if nd \== home & self~free(nd) < count then do
        alts = alts nd':BLOCKED(free='self~free(nd)'<'count')'
        iterate
      end
      c = 0
      if prof \== .nil then do q over prof~allIndexes
        if q == P & nd \== home then iterate          -- replicas make own reads local
        c = c + prof[q] * self~link(nd, self~providerOf(q))
      end
      if nd \== home then c = c + count * self~link(home, nd) * 2
      if prev[P] \== .nil then c = c + moveCost * self~link(prev[P], nd)
      alts = alts nd':'c
      if best == .nil then do; best = nd; bestCost = c; end
      else if c < bestCost then do; best = nd; bestCost = c; end
      else if c = bestCost & nd == home then best = nd  -- tie: stay with the data
    end
    if best == .nil then do
      if requirements \== '' then raise syntax 93.900 array('NO_ELIGIBLE_EXECUTOR' P requirements alts)
      raise syntax 93.900 array('no live node can execute' P)
    end
    reads = 'UNKNOWN'
    if prof \== .nil then do
      reads = ''
      do q over prof~allIndexes~sort
        reads = reads q'@'self~providerOf(q)'='prof[q]
      end
    end
    if best == home then how = 'processing-to-data'
    else how = 'data-to-processing(replicas' count 'on' best')'
    why = how 'reads['strip(reads)'] cost['strip(alts)']'
    if requirements \== '' then why = why 'requires='requirements
    if prev[P] \== .nil & prev[P] \== best then why = why 'MOVE' prev[P]'->'best
    out~append(.array~of(P, r, best, bestCost, why))
  end
  return out
