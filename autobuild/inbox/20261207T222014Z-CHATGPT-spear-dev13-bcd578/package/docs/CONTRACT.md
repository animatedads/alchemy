# SPEAR corpus contract 1 — private, experimental

UTF-8 TSV, exact header, one segment per line, LF or CRLF. No literal tab/newline within fields; sanitize or export a lossless JSONL source separately. The header order is fixed and defined by .SpearFields~header.

| Field | Meaning |
|---|---|
| segment_id | Stable unique nonempty segment key |
| source_id | Stable original media ID |
| recording_group | Independent session/episode group, including all alternate edits of that episode |
| source_sha256 | SHA-256 of the bytes named by local_audio_ref |
| local_audio_ref | Local path to the original source bytes, relative to package working directory or absolute; derived audio must retain its independent digest and time mapping in sidecar |
| start_ms, end_ms | Whole milliseconds, half-open range [start,end), on the referenced original media timeline |
| speaker_id | Stable verified reference or pseudonymous speaker label, not guessed from visible face |
| speaker_label_method | How identity was established |
| speaker_label_confidence | Numeric 0..1 |
| speaker_verified | 0/1 reviewer attestation |
| overlapping_speech | 0/1; exclude overlaps from clean dev1 sets |
| transcript_raw | Verbatim utterance text |
| transcript_normalized | Frozen token sequence; use spaces between words, normalize symmetrically before scoring |
| transcript_origin | Human caption / corrected ASR / independent transcript / other provenance |
| transcript_verified | 0/1 independent reference verification; required for dev/test |
| word_alignment_ref, phone_alignment_ref | Optional references to existing local timed alignment sidecars |
| alignment_status | Nonempty status string; do not imply unverified alignment is ground truth |
| split | train, dev, test, excluded |
| usable_for_training | 1 only for approved train segments; 0 otherwise |
| exclusion_reason | Required for excluded rows and train rows not selected |
| asr_permission | approved, pending, denied; dev/test and eligible train require approved, independently established before ingestion |

Use one recording group in one partition, even if binaries differ. The same source hash must never cross train/dev/test. Unseen test speaker IDs must not occur in dev unless enrolled (training) speakers. The validator detects identical or overlapping eligible time intervals on identical bytes. Near-duplicate material and repeated prompts must be identified separately by corpus preparation. Verification is not a declaration of legal consent or correctness.

Only the evaluator should have the full manifest with sealed test references. The training process receives approved train rows only; the test runner receives unlabeled test waveforms and segment IDs only. Do not allow episode names, media paths or identity labels to bias runtime routing. Do not distribute actual personal/source data externally.

Output score TSV:
```text
segment_id<TAB>status<TAB>hypothesis_normalized
```
Status is OK or REJECT. REJECT must have an empty hypothesis. Every test ID must appear once; any missing/duplicate/unknown ID or invalid status invalidates the entire score. Non-test predictions are forbidden. WER is (S+D+I)/N; values above one are valid. WER is a fraction, not a percentage. Tie-breaking for equally good alignments: diagonal before deletion before insertion. Empty reference test utterances are prohibited in dev1.

Class API:
- .SpearCorpus~new~validate(path) => directory errors, rows, training (ID map), testing (ID map), duration (speaker + TAB + split -> ms)
- .SpearCorpus~new~verifySources(validatedReport) => array [verified source count, errors]; checks actual file bytes
- .SpearScorer~new~distance(referenceTokens, hypothesisTokens) => [S,D,I,N,totalEditDistance]
- .SpearScorer~new~score(validatedReport, predictionFile) => directory errors, metrics, detail, speakers
Each speaker aggregate is [S,D,I,N,errorCount,rejectCount]. Metrics include micro_wer, macro_wer, seen_macro_wer, unseen_macro_wer, seen_speakers, unseen_speakers; undefined strata are .nil. No score is emitted for an integrity failure.
