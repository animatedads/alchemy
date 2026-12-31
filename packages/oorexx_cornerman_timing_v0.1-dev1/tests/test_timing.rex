/* test_timing.rex -- every timing program runs with 5 calls and ends with status 0, and a refused call ends one with another status.
 *  No limit of time: a build machine can be slower.  Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 2026-12-31. */
parse source . . me
here = .File~new(me)~parentFile~parentFile~absolutePath
x = value("TIMING_CALLS", "5", "ENVIRONMENT")
out = .array~new
address system 'python3 "'here'/run.py"' with output using (out) error using (out)
status = rc
times = 0; ran = 0
do l over out
  say l~left(200)
  if l~abbrev("TIME ") then times = times + 1
  if l~abbrev("== ") then if l~word(l~words) == "0" then ran = ran + 1
end
ok = 1
call check "T01 run.py ends with 0", status = 0, status
call check "T02 ten programs ran", ran = 10, ran
call check "T03 there are 32 figures", times = 32, times
/* the planted fault: a request that is refused */
bad = .array~new
call lineout here"/tests/refused.rex", "c = .Clock~new('refused')"
call lineout here"/tests/refused.rex", "do i = 1 to 4; c~start; c~stop(.false, 0); end"
call lineout here"/tests/refused.rex", "::requires '"here"/Clock.cls'"
call lineout here"/tests/refused.rex"
address system 'rexx "'here'/tests/refused.rex"' with output using (bad) error using (bad)
call check "T04 a refused call stops the program", rc \= 0, rc
call SysFileDelete here"/tests/refused.rex"
if ok then say "ALL PASS"; else say "SOME FAILED"
exit \ok
check: procedure expose ok
  use arg name, good, got
  if good then say name "PASS"
  else do; say name "FAIL" got; ok = 0; end
  return
