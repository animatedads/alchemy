# Figure Four SLAM

ooRexx OCR geometry foundation. Architecture Tom Dyer, implementation ChatGPT.

## Run

From this directory run `rexx tests/qualify.rex`. Qualified locally with ooRexx 5.3.0 r13938 (64-bit Linux). No native extension is required by this first slice.

## Native objects

FFUnicode validates UTF-8 and slices by zero-based Unicode scalar offsets. It does not implement grapheme segmentation or Unicode normalization.

FFStroke stores a polyline and pen width in crop pixels. FFGlyph stores a text span, bounding box and strokes. FFCrop checks text spans and crop bounds and retains a source reference. Overlapping text spans are allowed for composite representations.

FFGeometry compares glyph centre lines after translation to the bounding box and uniform scaling by its longest side. It samples segments, measures distance to the other polyline set in both directions and ranks candidates. Lower distance is better. The score omits pen width and raster ink evidence. It is not a probability or a character identity verdict. Equal candidates are retained.

## Boundaries

The CAPTCHA exchange proposal is figure-four.stroke-observation/1. Its concrete wire adapter awaits Claude's current export example. Input here is native ooRexx objects. No live CAPTCHA requests are made.

The source crop, transcription and stroke observations must retain provenance. Two agreeing accounts provide provisional evidence. Gold requires independent verification. No automatic promotion is implemented.

Pattern SLAM curve fitting, Apron degradation models and Topic Follower contextual ranking remain integration work. This version does not ingest raster documents, segment text, fit mathematical curves, or perform complete OCR. Synthetic tests exercise the native foundation only.

## Qualification

See tests/qualify.rex and VALIDATION.txt. No third-party image assets or fonts are included.

## Dev2 reference library

FigureFourLibrary.cls adds Ramer–Douglas–Peucker polyline reduction with a pixel tolerance, retaining endpoints and pen width. It also adds an attributed reference index that snapshots geometry on insertion and ranks individual exemplars deterministically. References are candidates and do not certify character identity.

Run `rexx tests/qualify_library.rex` as well as the native test. The reduction produces polylines, with no claim of Pattern SLAM curve fitting or raster OCR qualification.

## Dev3 reading hypotheses

FigureFourReading.cls assembles ordered candidate lists, including those returned by FFReferenceIndex~rank. FFReading~assemble(positions, width) returns bounded paths with text, accumulated geometric distance and per-position evidence. The pruned flag indicates that alternatives were discarded. Width must be 1 through 1024. Empty positions produce no reading; an empty sequence produces one empty reading.

Costs are geometric distances, not probabilities. Equal costs retain input traversal order. Segmentation and explicit spaces are supplied by the caller. Contextual ranking, raster segmentation and image ingestion remain outside this version.

Run `rexx tests/qualify_reading.rex` alongside the earlier tests.


## Dev4 Topic Follower bridge

FigureFourTopic.cls provides an optional bridge to Topic Follower dev7. Supply an independently observed TopicSession, the reading paths and a nonnegative geometry margin. Only single-word paths within the margin of the best visual distance receive contextual scores, and only after a subject or register lock. The returned entries retain the original path, context states and reason. No candidate is observed as training evidence.

The bridge uses Topic Follower's English lexical scoring. It preserves visual distance and does not interpret the word score as a calibrated OCR probability. It requires TopicFollower.cls from the pinned dev7 package on REXX_PATH. The other three test suites can run without Topic Follower. Run `rexx tests/qualify_topic.rex` for the bridge.
