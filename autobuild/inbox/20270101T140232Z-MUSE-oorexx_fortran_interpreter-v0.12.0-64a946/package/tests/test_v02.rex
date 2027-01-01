/* v0.2 regression: silently-wrong and crashing cases from v0.1.
   Architecture: Tom Dyer. Tests: Muse (Muse Spark 1.3). */
fails = 0
call check "select", "PROGRAM T|INTEGER I|I=2|SELECT CASE(I)|CASE(1)|WRITE(*,*) 10|CASE(2)|WRITE(*,*) 20|CASE DEFAULT|WRITE(*,*) 30|END SELECT|END", "RETURN", "20"
call check "double", "PROGRAM T|DOUBLE PRECISION X|X=1.5D0|WRITE(*,*) X*2|END", "RETURN", "3"
call check "logical", "PROGRAM T|LOGICAL L|L=.TRUE.|IF(L) WRITE(*,*) 7|END", "RETURN", "7"
call check "2d", "PROGRAM T|INTEGER A(2,3)|A(2,3)=9|WRITE(*,*) A(2,3)|END", "RETURN", "9"
/* v0.4: COMPLEX stopped refusing and started behaving (test_v04) */
call check "complex-works", "PROGRAM T|COMPLEX Z|Z=(1.0,2.0)|WRITE(*,*) Z|END", "RETURN", "(1.0,2.0)"
call check "save", "PROGRAM T|CALL S|CALL S|END|SUBROUTINE S|INTEGER N|SAVE N|DATA N/0/|N=N+1|WRITE(*,*) N|RETURN|END", "RETURN", "2"
call check "cycle", "PROGRAM T|INTEGER I,S|S=0|DO 10 I=1,5|IF(I.EQ.3) CYCLE|S=S+I|10 CONTINUE|WRITE(*,*) S|END", "RETURN", "12"
call check "exit", "PROGRAM T|INTEGER I|DO 10 I=1,9|IF(I.GT.3) EXIT|10 CONTINUE|WRITE(*,*) I|END", "RETURN", "4"
call check "divzero", "PROGRAM T|INTEGER I|I=1/0|END", "REFUSE", ""
call check "overflow", "PROGRAM T|INTEGER I|I=2147483647|I=I+1|END", "REFUSE", ""
if fails = 0 then say "PASS v02"
else say "FAIL v02" fails
exit fails
check:
procedure expose fails
use arg name, body, wantOutcome, wantText
src = body~changeStr("|", "0A"x)
r = .FtEngine~new~run(src)
ok = r["outcome"] = wantOutcome
if wantText \= "" & r["output"]~pos(wantText) = 0 then ok = 0
if \ok then do
  fails = fails + 1
  say "FAIL" name r["outcome"] "[" || r["output"] || "]" r["what"]
end
return
::requires "FtEngine.cls"
