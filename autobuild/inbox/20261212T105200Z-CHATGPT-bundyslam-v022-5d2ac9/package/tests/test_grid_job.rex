/* BundySlamGridJob deterministic partition/replay interface regression. */
file = '../emulator/bundy_cards.txt'
ignore = stream(file, 'C', 'OPEN READ')
data = charin(file, , chars(file))
ignore = stream(file, 'C', 'CLOSE')
parse var data . ('0a'x) body
j = .BundySlamGridJob~new(body, 5)
n = j~steps
if n < 5 then do; say 'FAIL unexpected step count'; exit 1; end
v = j~zero
/* Intentionally request out of order and then replay a previous prefix. */
if j~compute(4) \= 1 then do; say 'FAIL replay step4'; exit 1; end
if j~compute(2) \= 1 then do; say 'FAIL replay step2'; exit 1; end
do k = 1 to n
  v = j~add(v, j~compute(k))
end
if v \= n then do; say 'FAIL combined steps'; exit 1; end
if pos('BUNDY VERIFIED', j~report(v)) \= 1 then do; say 'FAIL grid report'; exit 1; end
if pos('NOT JES QUALIFIED', j~report(v)) = 0 then do; say 'FAIL evidence tier'; exit 1; end
say 'BUNDY GRID JOB: 5 / 5 PASS steps=' n
exit 0
::requires '../emulator/BundySlamGridJob.cls'
