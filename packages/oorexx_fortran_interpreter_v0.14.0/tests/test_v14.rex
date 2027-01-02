/* v0.14: refusal frontier 2. Architecture: Tom Dyer.
   Muse, 2 January 2027. */
fails = 0
call exact "implied-do-read", -
  "PROGRAM T|INTEGER A(5)|OPEN(8)|WRITE(8,*) 1,2,3,4,5|REWIND 8|" || -
  "READ(8,*) (A(I),I=1,5)|WRITE(*,*) A(1),A(5)|END", "1 5/"
call exact "char-element-substring", -
  "PROGRAM T|CHARACTER A1(2,2)*6|A1(1,2)='ABCDEF'|A1(1,2)(2:4)='XYZ'|" || -
  "WRITE(*,*) A1(1,2),A1(1,2)(1:3)|END", "AXYZEF AXY/"
call exact "data-repeat-parameter", -
  "PROGRAM T|PARAMETER (N=3)|INTEGER A(3)|DATA A /N*7/|WRITE(*,*) A(3)|END", "7/"
call exact "logical-dot-t", -
  "PROGRAM T|LOGICAL L|CHARACTER S*2|S='.T'|READ(S,'(L2)') L|WRITE(*,*) L|END", "T/"
call exact "tanh-large", -
  "PROGRAM T|WRITE(*,*) TANH(400.0)|END", "1.0/"
call exact "dimension-expr-bound", -
  "PROGRAM T|INTEGER N|N=3|CALL S(N)|END|SUBROUTINE S(M)|INTEGER M|" || -
  "DIMENSION A((2*M-1))|A(5)=9|WRITE(*,*) A(5)|END", "9.0/"
call exact "nested-format-slash", -
  "PROGRAM T|WRITE(*,'(I1,2(/I1))') 1,2,3|END", "1/2/3/"
call exact "internal-array-element", -
  "PROGRAM T|CHARACTER B(2)*10|B(2)='   42     '|READ(B(2),'(I5)') I|" || -
  "WRITE(*,*) I|END", "42/"
call exact "scale-factor", -
  "PROGRAM T|CHARACTER S*20|S=' 13.1234  1312.34   '|" || -
  "READ(S,'(F9.5,1X,2PF7.4)') A,B|WRITE(*,*) A,B|" || -
  "WRITE(*,'(2PF7.2)') 1.5|END", "13.1234 13.1234/ 150.00/"
call exact "a-width-target", -
  "PROGRAM T|CHARACTER S*10,A*4,B*1|S='2.1 TEST  '|READ(S,'(1X,A,A)') A,B|" || -
  "WRITE(*,*) A,B|END", ".1 T E/"
if fails = 0 then say "PASS v14"
else say "FAIL v14" fails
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
