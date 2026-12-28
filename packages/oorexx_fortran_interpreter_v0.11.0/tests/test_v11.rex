/* v0.11: FCVS FAIL fixes. Architecture: Tom Dyer.
   Muse (Muse Spark 1.3). Written before the fixes;
   each case is a failing FCVS program reduced. */
fails = 0
/* FM109: Fw.0 keeps the decimal point */
call exact "f-format-point", -
  "PROGRAM T|WRITE(*,10) 3.0,-15.0|10 FORMAT(F5.0,F6.0)|END", "   3.  -15./"
/* FM363/FM308: MAX1/MIN1 return integer */
call exact "max1-integer", -
  "PROGRAM T|WRITE(*,*) MAX1(2.3,4.4)/5,MIN1(-2.2,-3.8)|END", "0 -3/"
/* FM364: AMAX0 returns real, division is real */
call exact "amax0-real", -
  "PROGRAM T|WRITE(*,*) AMAX0(2,3)/12|END", "0.25/"
/* FM377: SINH of a tiny argument */
call exact "sinh-tiny", -
  "PROGRAM T|IF (SINH(1.0E-34) .GT. 0.9E-34) WRITE(*,*) 'YES'|END", "YES/"
/* FM352: large real comparison needs full precision */
call exact "big-real-compare", -
  "PROGRAM T|REAL A,B|A=1.0001E17|B=1.0001E18|IF (A .LT. B) WRITE(*,*) 'YES'|END", "YES/"
/* FM300: logical IF with GO TO */
call exact "logical-if-goto", -
  "PROGRAM T|IF (.TRUE.) GO TO 20|WRITE(*,*) 'NO'|20 WRITE(*,*) 'YES'|END", "YES/"
/* FM102: COMMON character array declared after COMMON */
call exact "common-char-array", -
  "PROGRAM T|COMMON C(4)|CHARACTER*1 C,D|DIMENSION D(4)|" || -
  "DATA D/'A','B','C','D'/|WRITE(95,10) 7,D|REWIND 95|READ(95,10) I,C|" || -
  "WRITE(*,*) I,C(1),C(2),C(3),C(4)|10 FORMAT(I3,4A1)|END", "7 A B C D/"
if fails = 0 then say "PASS v11"
else say "FAIL v11" fails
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
