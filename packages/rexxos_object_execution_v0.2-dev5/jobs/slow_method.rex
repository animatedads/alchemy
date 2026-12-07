/* slow_method.rex [seconds] -- one healthy method that works for several seconds.
   A regression job for the lease: the method runs longer than the 3 s lease with
   no message loop of its own. dev2's Pulse heartbeat thread must keep the node's
   lease, so a spare is never promoted and the job finishes on its first node
   (dev3 review, REQ-00006067, finding A: on dev3 the same job cascaded through
   every spare). The work is real arithmetic, not a sleep.
   Architecture: Tom Dyer. Code: Claude (Opus 5.5), dev4.                      */
parse arg seconds .
if seconds = '' then seconds = 5
workers = .ClusterArray~new(2, .Worker)
workers~work(seconds)
say 'rounds' workers~rounds 'digest' workers~digest

::class Worker inherit ClusterObject

::method init
  use strict arg id
  self~value = id

::method work                     -- spin for the given seconds, then a fixed answer
  use strict arg seconds
  t0 = time('E')
  n = 0
  do while time('E') - t0 < seconds
    n = (n * 31 + 7) // 1000003
  end
  self~value = self~value * 1000 + 1
