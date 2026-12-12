/* Real r13938 ooRexx unit suite; fail-closed evidence-only admissions. */
obj = .JdorfxBsfEvidenceService~new
world = .nil
call eq obj~state, '0|UNSEEN|UNSEEN|UNSEEN', 'initial-state'
call eq obj~handle('STATUS', world), 'BLOCKED production admission: UNVERIFIED_EXTERNAL_EVIDENCE', 'blocked-on-empty'
call eq obj~handle('CHECK native',world), 'CHECK native UNSEEN CLAIM_ONLY', 'unknown-gate-status'
h1 = copies('a',64)
h2 = copies('b',64)
call eq obj~handle('RECORD native LOCAL_PASS' h1,world), 'RECORDED native LOCAL_PASS CLAIM_ONLY', 'first-claim'
call eq obj~handle('RECORD native LOCAL_PASS' h1,world), 'DUPLICATE native CLAIM_ONLY', 'same-idempotent'
call eq obj~handle('RECORD native FAIL' h2,world), 'DENIED CONFLICT', 'conflict-rejected'
call eq obj~handle('RECORD bsf FIELD_PASS' h1,world), 'DENIED AUTHORITY_REQUIRED', 'no-unstamped-field'
call eq obj~handle('RECORD bsf LOCAL_PASS 123',world), 'DENIED BAD_DIGEST', 'bad-digest'
call eq obj~handle('RECORD bsf NOT_RUN' h2,world), 'RECORDED bsf NOT_RUN CLAIM_ONLY', 'not-run'
call eq obj~handle('RECORD jdorfx SOURCE_PRESENT' h2,world), 'RECORDED jdorfx SOURCE_PRESENT CLAIM_ONLY', 'source-only'
call eq obj~handle('RECORD jdorfx SOURCE_PRESENT' h2 'extra',world), 'DENIED REQUEST_SHAPE', 'malformed-shape'
call eq obj~handle('STATUS',world), 'BLOCKED production admission: UNVERIFIED_EXTERNAL_EVIDENCE', 'never-promote'
call eq obj~effects('RECORD native LOCAL_PASS' h1), 'NONE', 'no-external-effects'
old = obj~state
other = .JdorfxBsfEvidenceService~new
other~state = old
call eq other~state, old, 'checkpoint-replay'
call eq other~handle('CHECK native',world), 'CHECK native LOCAL_PASS:' || h1 || ' CLAIM_ONLY', 'replay-claim'
call eq other~handle('STATUS',world), 'BLOCKED production admission: UNVERIFIED_EXTERNAL_EVIDENCE', 'replay-not-authority'
say 'PASS ooRexx estate evidence service: 16 assertions, BLOCKED production'
exit 0
eq: procedure
  use arg got, expected, label
  if got \== expected then do
    say 'FAIL' label
    say 'expected=' expected
    say 'actual  =' got
    exit 1
  end
  return
::requires '../src/JdorfxBsfEvidenceService.cls'
