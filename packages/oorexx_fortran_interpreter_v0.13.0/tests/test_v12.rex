/* v0.12: FCVS refusal frontier. Architecture: Tom Dyer.
   Muse (Muse Spark 1.3). Written before the fixes. */
fails = 0
call exact "complex-intrinsics", -
  "PROGRAM T|COMPLEX Z|Z=(3.0,4.0)|WRITE(*,*) CABS(Z)|END", "5.0/"
call exact "double-intrinsics", -
  "PROGRAM T|WRITE(*,*) DPROD(2.0,3.0),DMAX1(2.5D0,3.5D0)|END", "6.0 3.5/"
call exact "do-terminal-assign", -
  "PROGRAM T|INTEGER S|S=0|DO 10 I=1,3|10 S=S+I|WRITE(*,*) S|END", "6/"
call exact "stmt-func-after-decl", -
  "PROGRAM T|LOGICAL L|IFON01(IDON01)=32767|WRITE(*,*) IFON01(3)|END", "32767/"
call exact "alternate-return", -
  "PROGRAM T|CALL S(*20)|WRITE(*,*) 'ONE'|GO TO 30|20 WRITE(*,*) 'TWO'|30 END|" || -
  "SUBROUTINE S(*)|RETURN 1|END", "TWO/"
call exact "assign-goto", -
  "PROGRAM T|ASSIGN 20 TO I|GO TO I,(10,20)|10 WRITE(*,*) 'TEN'|GO TO 30|" || -
  "20 WRITE(*,*) 'TWENTY'|30 END", "TWENTY/"
call exact "direct-access", -
  "PROGRAM T|OPEN(7,ACCESS='DIRECT',RECL=4,FORM='UNFORMATTED')|" || -
  "WRITE(7,REC=2) 42|READ(7,REC=2) I|WRITE(*,*) I|END", "42/"
call exact "common-array-views", -
  "PROGRAM T|COMMON A(4)|INTEGER A|A(1)=5|A(2)=5|A(3)=5|A(4)=5|CALL S|" || -
  "WRITE(*,*) A(1)*A(2)*A(3)*A(4)|END|SUBROUTINE S|COMMON B(15)|INTEGER B|B(1)=5|END", "625/"
call exact "equiv-common", -
  "PROGRAM T|INTEGER A,B|EQUIVALENCE (A,B)|COMMON /BLK/A|A=1|B=5|CALL S|" || -
  "WRITE(*,*) A,B|END|SUBROUTINE S|INTEGER C|COMMON /BLK/C|C=C+1|END", "6 6/"
call exact "dummy-procedure", -
  "PROGRAM T|EXTERNAL G|WRITE(*,*) F(G,5)|END|INTEGER FUNCTION F(NINT,X)|" || -
  "INTEGER X|F=NINT(X)+1|END|INTEGER FUNCTION G(X)|INTEGER X|G=X+1|END", "7/"
call exact "sequence-association", -
  "PROGRAM T|DIMENSION A(4)|A(1)=1|A(2)=10|A(3)=100|A(4)=1000|" || -
  "WRITE(*,*) F(A(1))|END|REAL FUNCTION F(B)|REAL B(2,2)|" || -
  "F=B(1,1)+B(2,1)+B(1,2)+B(2,2)|END", "1111.0/"
call exact "inquire-modelled-file", -
  "PROGRAM T|LOGICAL L|CHARACTER*10 C|OPEN(7,FILE='scratch1',ACCESS='SEQUENTIAL',FORM='FORMATTED')|" || -
  "INQUIRE(UNIT=7,OPENED=L,ACCESS=C)|WRITE(*,*) L,C|END", "T SEQUENTIAL/"
call exact "read-end-label", -
  "PROGRAM T|READ(*,*,END=20) I|WRITE(*,*) 'DATA'|GO TO 30|20 WRITE(*,*) 'EOF'|30 END", "EOF/"
if fails = 0 then say "PASS v12"
else say "FAIL v12" fails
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
