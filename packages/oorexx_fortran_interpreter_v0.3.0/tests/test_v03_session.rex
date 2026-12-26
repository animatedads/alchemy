/* v0.3: Bench hooks still work - journal stepping with copied
   snapshots, fault injection, modelled units.
   Architecture: Tom Dyer. Tests: Muse (Muse Spark 1.3). */
fails = 0
src = "PROGRAM T" || "0A"x || "INTEGER I" || "0A"x || -
  "DO I=1,3" || "0A"x || "WRITE(*,*) I" || "0A"x || "END DO" || "0A"x || "END"
s = .FtSession~new(src)
final = s~finish
if final["outcome"] \= "RETURN" then fails = fails + 1
early = s~goTo(2)
if early["vars"]["I"] = final["vars"]["I"] then do
  /* snapshot at step 2 must not show the final loop value */
  fails = fails + 1
  say "FAIL journal snapshot shares live vars"
end
/* fault injection: failDiv refuses a division that would succeed */
src2 = "PROGRAM T" || "0A"x || "INTEGER I" || "0A"x || "I=6/2" || "0A"x || "END"
e = .FtEngine~new
e~failDiv = .true
r = e~run(src2)
if r["outcome"] \= "REFUSE" | r["what"] \= "DIV_ZERO" then fails = fails + 1
e2 = .FtEngine~new
e2~failBounds = .true
src3 = "PROGRAM T" || "0A"x || "INTEGER A(3)" || "0A"x || "A(1)=1" || "0A"x || "END"
r2 = e2~run(src3)
if r2["outcome"] \= "REFUSE" | r2["what"] \= "BOUNDS" then fails = fails + 1
if fails = 0 then say "PASS v03-session"
else say "FAIL v03-session" fails
exit fails
::requires "FtSession.cls"
