/* Local class/interface qualification for the same job object used by GridEmulator. */
job=.ConceptEmphasisJob~new("fixture",1)
if job~compute(1)<>1 | job~report(1)\=="concept-cue" then raise syntax 88.900 array("Grid job interface mismatch")
say "PASS: estate job class binds a canonical concept and emits its timed cue"
exit 0
::requires "ConceptEmphasisJob.cls"
