/* unit_clock.rex -- the grid's clock and the Single Time Service (rexxos_grid_emulator v0.1-dev13).
   Architecture: Tom Dyer (virtual time, considered as part of the Time service, 11 Dec 2026).  Claude (Opus 5.5).
   The clock declares itself as the Time service requires of any "now": a TimeClockInterval with a source id, which
   the Time service's own TimeValidityWindow accepts.  VIRTUAL moves only when the scheduler moves it, never back. */
fails=0
numeric digits 24                /* POSIX seconds have 10 digits, microseconds 17 */
r=.GridClock~new("REAL", "unit")
n=r~now
call check n~isA(.TimeClockInterval), 1, "REAL now is a Time service TimeClockInterval"
call check n~sourceId, "HOST:unit", "REAL source id"
call check n~upper-n~lower, 1, "REAL: one second of uncertainty (time(""T"") truncates)"
call check n~authorityState, "UNVERIFIED", "authority left to the security owner"
v=.GridClock~new("VIRTUAL", "unit", 1765411200, 10000)
call check v~nowT, 1765411200, "VIRTUAL starts at its origin"
call SysSleep 1.2
call check v~nowT, 1765411200, "VIRTUAL does not move with the host clock"
v~advanceTo(v~nowF+2500000)
call check v~nowT, 1765411202, "advanceTo +2.5 s"
call check v~label~strip, "v+    2.500"~strip, "the log label is virtual seconds since origin"
f=v~nowF; v~advanceTo(f-1000000)
call check v~nowF, f, "advanceTo never moves the clock back"
w=v~now
call check w~lower=w~upper, 1, "VIRTUAL now is exact"
/* the Time service's own consumer of a clock interval.  single_time_service v0.10's assess uses RESULT as a
   variable: the message instruction result[...]= drops RESULT, so assess raises 97.1 on its second line.  Reported
   to its owner; shown here, not counted, until the fix lands (then this checks the verdict). */
signal on syntax name assessDefect
a=.TimeValidityWindow~new~assess(1765411000, 1765411300, w)
signal off syntax
call check a["status"], "INSIDE_TIME_WINDOW", "the Time service's TimeValidityWindow judges the grid clock's interval"
call check a["timeCriterionSatisfied"], 0, "an UNVERIFIED clock satisfies no time criterion"
signal afterAssess
assessDefect:
c=condition("O")
say "DEFECT single_time_service v0.10 TimeValidityWindow~assess:" c["CODE"] c["MESSAGE"] "(reported, not counted)"
afterAssess:
signal off syntax
call check .GridClock~new("REAL")~kind, "REAL", "kind REAL"
signal on syntax name badKind
x=.GridClock~new("WALL"); call check 0, 1, "an unknown kind is refused"
badKind:
signal off syntax
if symbol("X")=="LIT" then call check 1, 1, "an unknown kind is refused"
s1=.GridScheduler~new(v, 42); s2=.GridScheduler~new(v, 42)
a1=""; a2=""; do 20; a1=a1 s1~rand(1, 100); a2=a2 s2~rand(1, 100); end
call check a1, a2, "the grid's PRNG: the same seed, the same draws in any thread"
if fails>0 then do; say "FAIL unit_clock" fails; exit 1; end
say "PASS unit_clock"
exit 0
check: procedure expose fails
  use arg got, want, what
  if got==want then say "PASS" what
  else do; say "FAIL" what": got" got "want" want; fails+=1; end
  return
::requires "GridClock.cls"
