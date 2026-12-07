# SPEAR dev8: acoustic hypotheses for a phonome predictor
Architecture: Tom Dyer. Implementation: ChatGPT. Source-only research; private data excluded.
This is a proposed local interface, not a claim of compatibility with
the separately developed predictor, which has not yet been connected.

## Separation of concerns
SPEAR listens: score the observed sound using a speaker-profile acoustic
expert, 5ms decisions and overlapping 120s contexts. The predictor
anticipates: given a history of canonical phones, propose probable next
canonical phones (or project its word hypotheses to phone continuations).
Neither system owns the other's weights or corpus. Word decoding remains
a separate stage; predictions are never teacher labels.

A candidate event is a time interval, not a 5ms phone. A fast speaker can
span many 5ms decision ticks in a single phone, and no word boundary is
required. Allophone/latent variant ID is retained for acoustic provenance;
the predictor uses the canonical label, independent of speaker and variant.

## Local timed candidate packet (TSV v1)
Run the established rolling decoder with two extra arguments:

    rexx bin/decode_rolling.rex model.tsv SHA256 pcm phones.tsv variants.tsv seams.tsv 3 1.5 hypotheses.tsv 8

No extra args produces the original dev7 outputs. K is 1..40; the export
retains up to K distinct canonical parents with the best local scores,
plus the selected path's canonical parent if outside K. The selected
variant of that parent is preserved. Candidates with unsupported durations
are excluded. There is one candidate group for each committed event,
including SIL, and exactly one selected row per group.

Fields:
- start_ms, end_ms: committed event, absolute, end-exclusive
- evidence_start_ms: acoustic-scored start (normally start_ms)
- canonical: ARPAbet symbol (39 canonical speech phones plus SIL supported)
- variant: opaque local acoustic prototype identifier, not a universal IPA
  allophone identity. Do not interpret this field as a predictor vocabulary.
- acoustic_cost: scaled diagonal-Gaussian phase score; lower is better
- duration_cost: relative squared duration error cost
- variant_cost: acoustic variant prior cost
- event_cost: calibrated event count penalty
- local_cost: sum of those four values; excludes adjacency repeat penalty
- local_delta: local_cost minus local best; nonnegative, not a probability
- local_rank: rank among duration-admissible canonical parents, 1 is best
- selected: 1 for the original dev7 Viterbi path choice (not always rank 1)
- fusion_eligible: 1 only when the arc is acoustically scored for the
  committed interval. A shifted overlap seam has evidence_start_ms different
  from start_ms and is ineligible for predictive re-ranking. A <25ms context
  uses a no-frame SIL placeholder with NA costs and fusion_eligible=0.

The final sub-5ms tick is rounded/clamped to recording duration exactly
as in dev7. The packet preserves the selected path and all overlap
decisions byte-for-byte. It is a **fixed-boundary candidate graph**, not a
full time-variable phone lattice. A predictor cannot recover absent phone
insertions/splits or join boundaries with this packet alone.

## First adapter (local only)
The .SpearHypothesis~rank class method accepts one complete eligible native
candidate array, a directory of canonical symbol to support in [0,1],
a nonnegative weight and a nonnegative cap. It emits ranked candidate
rows, acoustic delta, predictive bonus, and combined delta:

    bonus = min(cap, weight * support)
    fused_cost = acoustic_delta - bonus

Missing support is neutral; SIL receives no support. The predictor must
not introduce new arcs or change time stamps. A score of one is only
maximum support, not a probability. Definitions of normalized support
and scale/weight/cap must be calibrated using development data. There
is no default deployed predictive weight; disabled predictor leaves
the dev7 decoder's path unchanged. Local re-ranking is not a complete
decoder; repeat-phone costs and cross-event search must be included in
joint sequence selection. The adapter never commits a replacement path.
For full inference, maintain a beam of histories and request prediction
per surviving history, score only observed arcs, retain competing paths on
disagreement, and allow abstention/revision before commitment. Do not let
a predictor's anticipated phones become training labels without an
independent supervision rule.

A future richer interface can exchange an absolute time-node lattice,
variable length arcs, explicit silence/unknown, calibrated scores and
model/inventory version. It should recompute hypotheses for rolling
overlaps and maintain history across seams. Prediction should steer
search, not substitute for measured acoustic evidence.

## Qualifications and limits
Synthetic test: support resolves nearby candidates but cannot insert unobserved arcs or overwhelm the configured cap. This source-only publication excludes private recording results, paths, traces, audio and learned weights. Live estate GPU dispatch remains fail-closed.
