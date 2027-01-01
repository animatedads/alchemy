/* v0.9: units as devices, host clock, freeze/thaw.
   Architecture: Tom Dyer; Claude's points 5-7, REQ-00015825.
   Muse (Muse Spark 1.3). Written before the code. */
fails = 0
/* device: host registers a named record store; OPEN FILE=
   names the device, never a host path */
dev = .FtMemoryDevice~new("10" || "0A"x || "32" || "0A"x)
e = .FtEngine~new
e~registerDevice("cards", dev)
src = "PROGRAM T|INTEGER A,B|OPEN(UNIT=7,FILE='cards')|READ(7,*) A|READ(7,*) B|WRITE(7,*) A+B|CLOSE(7)|WRITE(*,*) A+B|END"~changeStr("|", "0A"x)
r = e~run(src)
got = r["output"]~changeStr("0A"x, "/")
if got \= "42/" then do
  fails = fails + 1; say "FAIL device-read" r["outcome"] "["got"]" r["what"]
end
if dev~content~pos("42") = 0 then do
  fails = fails + 1; say "FAIL device-writeback ["dev~content"]"
end
/* unregistered device name refuses, no host path is opened */
r = .FtEngine~new~run("PROGRAM T|OPEN(UNIT=7,FILE='/etc/passwd')|END"~changeStr("|", "0A"x))
if r["outcome"] \= "REFUSE" | r["what"]~abbrev("OPEN_DEVICE_NOT_HERE") = 0 then do
  fails = fails + 1; say "FAIL device-unregistered" r["outcome"] r["what"]
end
/* host clock: deterministic by default, host may set it */
call exact "clock-default", -
  "PROGRAM T|CHARACTER*8 D|CHARACTER*10 T|CALL DATE_AND_TIME(D,T)|WRITE(*,*) D|END", "20260101/"
e2 = .FtEngine~new
e2~clock = .FtFixedClock~new(2026, 12, 28, 7, 30, 15, 250)
r = e2~run("PROGRAM T|INTEGER V(8)|CALL DATE_AND_TIME(VALUES=V)|WRITE(*,*) V(1),V(2),V(3),V(5),V(6),V(7),V(8)|END"~changeStr("|", "0A"x))
got = r["output"]~changeStr("0A"x, "/")
if got \= "2026 12 28 7 30 15 250/" then do
  fails = fails + 1; say "FAIL clock-values" r["outcome"] "["got"]" r["what"]
end
r = e2~run("PROGRAM T|INTEGER C,R|CALL SYSTEM_CLOCK(C,R)|WRITE(*,*) C,R|END"~changeStr("|", "0A"x))
got = r["output"]~changeStr("0A"x, "/")
if got~word(2) \= "1000/" then do
  fails = fails + 1; say "FAIL system-clock" r["outcome"] "["got"]" r["what"]
end
/* freeze/thaw: stop mid-program, freeze to a string, thaw
   into a fresh engine, resume to the same answer */
prog = "PROGRAM T|INTEGER I,S|S=0|DO I=1,10|S=S+I|END DO|WRITE(*,*) S|END"~changeStr("|", "0A"x)
e3 = .FtEngine~new
e3~stopAt = 12
r = e3~run(prog)
if r["outcome"] \= "STOPPED" then do
  fails = fails + 1; say "FAIL freeze-stop" r["outcome"] r["what"]
end
frozen = e3~freeze
e4 = .FtEngine~new
e4~thaw(frozen)
r = e4~resumeRun
got = r["output"]~changeStr("0A"x, "/")
if r["outcome"] \= "RETURN" | got \= "55/" then do
  fails = fails + 1; say "FAIL freeze-resume" r["outcome"] "["got"]" r["what"]
end
/* corrupted freeze refuses by name */
e5 = .FtEngine~new
signal on user FREEZE_NOT_HERE name thawFault
e5~thaw("not a freeze")
fails = fails + 1; say "FAIL thaw-corrupt accepted"
signal off user FREEZE_NOT_HERE
thawFault:
if fails = 0 then say "PASS v09"
else say "FAIL v09" fails
exit fails
exact:
procedure expose fails
use arg name, body, want
src = body~changeStr("|", "0A"x)
r = .FtEngine~new~run(src)
got = r["output"]~changeStr("0A"x, "/")
if r["outcome"] \= "RETURN" | got \= want then do
  fails = fails + 1
  say "FAIL" name r["outcome"] "["got"] want ["want"]" r["what"]
end
return
::requires "FtEngine.cls"
