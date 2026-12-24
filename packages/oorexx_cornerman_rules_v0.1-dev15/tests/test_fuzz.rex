/* test_fuzz.rex -- 60 rounds of damaged input. Architecture: Tom Dyer. Code:
 *  Claude (Opus 5.6), 2026-12-23. */
address system "rexx tests/fuzz.rex tests/cases.jsonl examples/approval.dmn 60"
exit rc
