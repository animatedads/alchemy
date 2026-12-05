/* unit.rex -- Sleeper Hold unit checks. Code: Claude (Opus 5.5). Architecture: Tom Dyer. */
fails = 0
/* arithmetic: the system catches the round-2 slip when it is written out */
fails += expectCount('1/2.9 = 52.6%', 1, 'wrong percentage')
fails += expectCount('At s = 1: 1/2.9 = 34.5%, not 52.6%.', 0, 'right percentage')
fails += expectCount('P = 0.045 / 0.140 = 0.3214 (32.1%)', 0, 'chain of equals')
fails += expectCount('odds = (1/19) × 9 × 9 = 81/19, so P = 81/100 = 81%', 0, 'unicode times, three equals')
fails += expectCount('P = 9 / 28 ≈ 32%', 0, 'approximately')
fails += expectCount('0.05s + 0.95(1−f) = 0.9', 0, 'symbolic left side is skipped')
fails += expectCount('s/(2s+1) = 1/3', 0, 'symbolic left side is skipped')
fails += expectCount('40 / 135 = 31.6%', 1, 'wrong bound')
fails += expectCount('1/0 = 5', 0, 'division by zero is skipped')
/* numbers: one value in three spellings */
a = .ShText~numbers('1/3'); b = .ShText~numbers('33.3%'); c = .ShText~numbers('0.333')
fails += expect(a[1] == b[1] & b[1] == c[1], 'number forms agree:' a[1] b[1] c[1])
/* reader: headings, labels, pointers, ids */
lines = .array~of('Verified (recomputed this reply):', '* [C4] Posterior: 32.1%.', 'Calculated: all the numbers above.', -
  'Assumed: the base rate applies; S adds nothing beyond A''s verdict.', 'Not verified in this reply:', '* The PHIA range.', -
  '2. Another section', '* A bullet outside any status heading.')
r = .ShReplyReader~read(lines)
fails += expect(r~items = 4, 'reader found 4 claims (got' r~items || ')')
fails += expect(r[1]~status = 'VERIFIED' & r[1]~id = 'C4', 'verified claim keeps its id')
fails += expect(r[2]~status = 'ASSUMED' & r[3]~status = 'ASSUMED', 'semicolons split an assumed label')
fails += expect(r[4]~status = 'UNVERIFIED', 'not verified heading')
/* relabel and derivation */
w = .ShReplyReader~claimLine('WITHDRAWN', 'It mixed readings. The range [0, 100%] is not a result.')
fails += expect(w~relabel & \w~derivation, 'relabel without derivation')
w = .ShReplyReader~claimLine('WITHDRAWN', 'Mixed: recomputed, 40/135 gives 29.6%, so the range stands.')
fails += expect(w~derivation, 'a derivation is recognised')
if fails = 0 then say 'PASS unit'
else say 'FAIL unit:' fails
exit fails > 0

expectCount: procedure
  use strict arg text, n, what
  got = .ShArithmetic~check(text)~items
  if got = n then return 0
  say 'FAIL arithmetic' what || ': expected' n 'got' got '-' text
  return 1

expect: procedure
  use strict arg ok, what
  if ok then return 0
  say 'FAIL' what
  return 1

::requires "SleeperHold.cls"
