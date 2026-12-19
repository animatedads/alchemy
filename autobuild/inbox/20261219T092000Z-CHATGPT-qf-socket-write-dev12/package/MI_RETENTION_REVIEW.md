# MI queue retention — review-only integration

Architecture Tom Dyer. Implementation ChatGPT. Base accepted Queue Fabric dev7
blob bde6cbd1329f34c0bf49ce3252964695577c2602. This review branch is not a
versioned release or an Autobuild submission.

Actual manager changes:
* Every manager retains only a recent 256-event/128 KiB weighted window by
  default. The existing traffic() and authorisedTraffic() return the retained
  window, not unlimited history. Evictions and omitted events are observable
  through trafficStatistics(). Weighted bytes are not physical heap charges.
* Trusted bootstrap can pass an optional eighth argument:
  .QueueMiRetentionPolicy~new('STANDALONE', 256, 131072, 1024, 1024).
  In this explicitly selected mode the manager never appends traffic.log,
  never replays it, and does not synchronously call a collector or enqueue its
  own diagnostic backlog. Existing traffic.log or a protected store is
  refused, not deleted; a verified archive/migration or fresh root is required.
  The legacy durable append/verification path is unchanged when no MI policy
  is supplied, so legacy log size and legacy recovery peak remain unbounded.
* New transfer receipts are refused at the admitted count/identity budget
  before mutation. Existing duplicates retain their prior semantics even at
  capacity. No age-based purge. Recovery refuses an undersized receipt budget,
  rather than losing dedup evidence. A receiver reaching its limit requires
  an authoritative replay-horizon/epoch protocol or safe expansion; this
  containment is not indefinite receiver service.
* MF_CONSUMER is explicitly refused until a real canonical Memory Fabric
  host allocation/lease adapter is available; no dummy reservation or
  standalone fallback. No collector or actual MF integration is claimed.
  Existing role/zoning and protected audit requirements are not replaced.

Not fixed: journal segment compaction or streaming journal replay; queue
payload/transport memory accounting, root RAM filesystem budgeting, receipt
durable replay horizon, protected log migration, live Instrumentation Mesh
collector, exact MF admission, native socket deadlines/revision compatibility.
The actual package remains dev7 in the review branch, and the source change
does not modify any wire/record format. Do not deploy this branch.

Local component qualification (exact r13196 Linux debug DEB):
the embedded QueueTrafficWindow and QueueMiRetentionPolicy block SHA256
127fa111e088d8ec4717e47c61b3cd1b770910d29554597bd5ef5ca59f5e358a, 11/11 component assertions at 3000 and 300000 observations,
peak 16796 and 19868 KiB. Actual integrated regression still NOT_RUN
locally: no direct repository access in container. Run on a private copy of
the exact review commit with the accepted Alchemy Objects 0.8 dependency:

  work=$(mktemp -d)
  export REXX_PATH="<review-package>/src:<accepted-alchemy-objects>/src:<ooRexx-bin>"
  /usr/bin/time -f 'RSS_KiB=%M' rexx <review-package>/tests/test_queue_mi_retention.rex "$work" 3000

Repeat with fresh root for 30000 and 300000, measure heap and files separately.
Run accepted core/compatibility/protected journal suite and real Grid F14
sender memory fixture against the unmodified review source, not production.
No live estate changes. Requests REQ-00009025, REQ-00009049, REQ-00009057,
REQ-00009059, REQ-00009061.
