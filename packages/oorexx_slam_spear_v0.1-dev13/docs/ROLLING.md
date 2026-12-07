# SPEAR dev7: rolling recording context
Architecture: Tom Dyer. Implementation: ChatGPT. Source-only research; private data excluded.

The Architect identified fixed short chunks as an artificial start/exit
constraint, particularly for continuous fast speech. This implementation
keeps 5 ms decision cells (with 15 ms spectral observation and local
derivatives, not a 5 ms FFT), but fits and decodes over 120-second audio
context windows displaced 100 seconds. Adjacent windows overlap 20 seconds.
These are bounded rolling blocks, not a single unbounded global Viterbi.

## Learner
Existing manifest validation and all source/sidecar SHA checks apply.
Absolute phone intervals from the same original PCM are sorted; overlap
or duplicate starts fail closed. Train windows at source offsets
0, 100000, 200000 ... ms. The first owns [0,110000); the next owns
[110000,210000), and so on, with the final ownership extending to end.
An interval is owned by the window containing its midpoint; the entire
interval must fit that context; exactly-one ownership and interval/frame
totals are checked. Features include surrounding audio rather than being
reset at weak caption segment boundaries. The current training target
is still the existing weak teacher label and timing, not independently
verified allophones or a new free-search forced alignment.
The 120-second bounded byte read composes the existing validated audio
slice API. Moment packets (internal to the fit only) use three states,
each 32-bit LE count plus 28 LE IEEE754 binary64 means and 28 M2 values.
Width, finite values, moment positivity, support and total count are
checked. No pointer or object identity crosses the native boundary.
Stored models remain validated textual TSV (TEMPORAL.md).

## Recognition and overlap selection
The 5 ms semi-Markov decoder operates in each context; first and last
context edges are provisional. For each overlap select internal
boundaries within +/-4 s of overlap centre, prefer exact timestamp and
matching canonical phones on both sides. Next preference is both
canonical neighbours within 20 ms, then one matching neighbour, then
any nearby boundary. If no such seam exists a deterministic <=600 ms
fallback may adjust a boundary, provided the first retained interval
has positive duration. Every seam is logged with both timestamps, rank
and shift. Failure to find a valid path is explicit, not silent loss.
Commit left intervals before selected seam; retain right intervals from
the selected seam, and validate full coverage. The canonical stream is
still independent of English vocabulary and has absolute source times.
The lexical stage processes the committed blocks, not the provisional
window edges. Detailed allophone candidate codes are preserved in a
separate sidecar. No overlapping phone is double counted.

This is not continuous posterior message passing between Viterbi windows
and does not preserve a lattice: hard within-window paths are reconciled
using overlap agreement. A future cross-window lattice would remove
this remaining approximation. No actual audio was exported to a third
party or live estate GPU node. CPU native kernels are qualified; the
estate GPU classes retain their previous fail-closed zonal boundary.

## Commands
  sh native/build_temporal.sh
  rexx tests/temporal_test.rex
  rexx tests/rolling_test.rex
  rexx bin/train_rolling.rex approvedTrainManifest freshOutputDir
  rexx bin/decode_rolling.rex model.tsv EXPECTED_SHA256 pcm phones.tsv variants.tsv seams.tsv 3 1.5
  rexx bin/phones_to_words.rex frozenLexiconDir phones.tsv durationMs words.tsv

Select penalties on a separate development set before scoring held-out recordings. Compare short versus rolling contexts using identical approved data.
