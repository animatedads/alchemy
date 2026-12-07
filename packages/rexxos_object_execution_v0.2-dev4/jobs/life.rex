/* life.rex -- an ordinary ooRexx program.
   Cluster-specific parts: Cell inherits ClusterObject, and the cells live in a
   ClusterArray. Nothing here knows about nodes, blocks, placement or failover.
   Run alone:        rexx local.rex jobs/life.rex
   Run on a cluster: rexx submit.rex <fabric> jobs/life.rex                    */
cells = .ClusterArray~new(10100, .Cell)
do step = 1 to 5
  cells~advance(step)
end
say 'rounds' cells~rounds 'digest' cells~digest

::class Cell inherit ClusterObject

::method init
  use strict arg id
  self~value = (id * 7919) // 1000003

::method inputs                   -- which cells this cell reads (optional: lets
  use strict arg step             -- the planner see the data before it runs)
  n = self~population
  i = self~id
  if step <= 2 then ids = .array~of(i, (i + n - 2) // n + 1, i // n + 1)
  else do
    ids = .array~of(i)
    do k = 1 to 4
      ids~append((i * 37 + k * 1009) // n + 1)
    end
  end
  return self~peers(ids)

::method advance
  use strict arg step
  acc = self~value * 3 + step
  do other over self~inputs(step)
    acc = acc + other~value
  end
  self~value = acc // 1000003
