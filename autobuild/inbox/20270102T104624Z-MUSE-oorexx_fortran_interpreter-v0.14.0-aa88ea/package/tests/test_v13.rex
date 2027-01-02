/* v0.13: machine-code CALL surface (Claude point 8).
   Architecture: Tom Dyer. Muse, 1 January 2027.
   addressOf/storageImage/writeStorage over the COMMON
   byte image; runUntilExternal stops at the next external
   CALL/function with argument descriptors; resumeExternal
   supplies answers and continues (replay, like freeze). */
fails = 0
src = "PROGRAM T|COMMON /BLK/ I,A(3)|INTEGER I,A|I=7|A(1)=10|A(2)=20|A(3)=30|" || -
  "CALL EXT(I,A)|WRITE(*,*) I,A(2)|END"
src = src~changeStr("|", "0A"x)
e = .FtEngine~new
r = e~runUntilExternal(src)
call check "stop-outcome", r["outcome"] = "EXTERNAL_CALL"
call check "stop-name", r["external"]["name"] = "EXT"
call check "stop-kind", r["external"]["kind"] = "SUBROUTINE"
args = r["external"]["args"]
call check "arg-count", args~items = 2
call check "arg1-value", args[1]["value"] = 7
call check "arg1-block", args[1]["block"] = "COMMON:BLK"
call check "arg1-offset", args[1]["offset"] = 0
call check "arg1-length", args[1]["length"] = 4
call check "arg2-offset", args[2]["offset"] = 4
call check "arg2-length", args[2]["length"] = 12
/* host writes machine-code results into the image */
img = e~storageImage("COMMON:BLK")
call check "image-length", img~length >= 16
e~writeStorage("COMMON:BLK", 0, "00000063"x)
r2 = e~resumeExternal(.array~of(.nil, .array~of(10, 99, 30)))
call check "resume-outcome", r2["outcome"] = "RETURN"
got = r2["output"]~changeStr("0A"x, "/")
call check "resume-output", got = "99 99/"
/* external function */
src2 = "PROGRAM T|EXTERNAL F|WRITE(*,*) F(3)+1|END"~changeStr("|", "0A"x)
e2 = .FtEngine~new
r3 = e2~runUntilExternal(src2)
call check "func-stop", r3["outcome"] = "EXTERNAL_CALL" & -
  r3["external"]["kind"] = "FUNCTION"
r4 = e2~resumeExternal(.array~new, 41)
call check "func-resume", r4["output"]~changeStr("0A"x, "/") = "42.0/"
/* addressOf a local refuses by name */
src3 = "PROGRAM T|COMMON /B/ I|INTEGER I,J|I=1|J=2|CALL EXT(I)|END"~changeStr("|", "0A"x)
e3 = .FtEngine~new
r5 = e3~runUntilExternal(src3)
d = e3~addressOf("I")
call check "addressof-common", d["offset"] = 0 & d["length"] = 4
signal on user ADDRESS_NOT_HERE name localRefused
d2 = e3~addressOf("J")
call check "addressof-local-refuses", 0
signal off user ADDRESS_NOT_HERE
localDone:
if fails = 0 then say "PASS v13"
else say "FAIL v13" fails
exit fails
localRefused:
call check "addressof-local-refuses", 1
signal localDone
check:
procedure expose fails
use arg name, ok
if \ok then do
  fails = fails + 1
  say "FAIL" name
end
return
::requires "FtEngine.cls"
