/* v0.3 regression: silently-wrong cases found by probing v0.2.0.
   Architecture: Tom Dyer. Tests: Muse (Muse Spark 1.3).
   Exact output assertions; refusals checked by name. */
fails = 0
call exact "intdiv", "PROGRAM T|INTEGER I|I=7/2|WRITE(*,*) I|END", "3/"
call exact "intdiv-neg", "PROGRAM T|WRITE(*,*) -7/2|END", "-3/"
call exact "realdiv", "PROGRAM T|REAL X|X=7.0/2|WRITE(*,*) X|END", "3.5/"
call exact "and-or-not", "PROGRAM T|INTEGER I|I=1|IF(I.EQ.1.OR.I.EQ.2) WRITE(*,*) 9|IF(I.EQ.1.AND.I.EQ.2) WRITE(*,*) 8|IF(.NOT.(I.EQ.2)) WRITE(*,*) 7|END", "9/7/"
call exact "rel-symbols", "PROGRAM T|INTEGER I|I=2|IF(I<3.AND.I>=2.AND.I/=4) WRITE(*,*) 9|END", "9/"
call exact "elseif3", "PROGRAM T|INTEGER I|I=3|IF(I.EQ.1) THEN|WRITE(*,*) 1|ELSEIF(I.EQ.2) THEN|WRITE(*,*) 2|ELSE|WRITE(*,*) 3|END IF|END", "3/"
call exact "after-inner", "PROGRAM T|INTEGER I,J,S|S=0|DO I=1,3|DO J=1,3|S=S+1|END DO|S=S+100|END DO|WRITE(*,*) S|END", "309/"
call exact "nested-label", "PROGRAM T|INTEGER I,J,S|S=0|DO 10 I=1,3|DO 20 J=1,3|S=S+1|20 CONTINUE|10 CONTINUE|WRITE(*,*) S|END", "9/"
call exact "do-after", "PROGRAM T|INTEGER I|DO I=1,3|END DO|WRITE(*,*) I|END", "4/"
call exact "do-zero-trip", "PROGRAM T|INTEGER I,S|S=0|DO I=5,3|S=S+1|END DO|WRITE(*,*) S,I|END", "0 5/"
call exact "read-twice", "PROGRAM T|INTEGER I,J|READ(*,*) I|READ(*,*) J|WRITE(*,*) I,J|END", "11 22/"
call exact "case-range-list", "PROGRAM T|INTEGER I|I=3|SELECT CASE(I)|CASE(1,3:5)|WRITE(*,*) 9|CASE DEFAULT|WRITE(*,*) 0|END SELECT|END", "9/"
call exact "concat-pad", "PROGRAM T|CHARACTER*5 S|S='AB'|WRITE(*,*) '['//S//']'|END", "[AB   ]/"
call exact "len-trim", "PROGRAM T|CHARACTER*10 S|S='ABC'|WRITE(*,*) LEN(S),LEN_TRIM(S),TRIM(S)//'X'|END", "10 3 ABCX/"
call exact "substring", "PROGRAM T|CHARACTER*10 S|S='ABCDEF'|S(2:4)='XYZ'|WRITE(*,*) S|END", "AXYZEF    /"
call exact "decl-init", "PROGRAM T|INTEGER :: I=5, J=6|WRITE(*,*) I+J|END", "11/"
call exact "dimension", "PROGRAM T|INTEGER A|DIMENSION A(3)|A(2)=7|WRITE(*,*) A(2)|END", "7/"
call exact "data-repeat", "PROGRAM T|INTEGER A(3)|DATA A/3*7/|WRITE(*,*) A|END", "7 7 7/"
call exact "hex-bin-oct", "PROGRAM T|WRITE(*,*) Z'FF',B'101',O'17'|END", "255 5 15/"
call exact "intrinsics", "PROGRAM T|WRITE(*,*) NINT(2.6),INT(-2.9),FLOOR(-1.5),CEILING(-1.5),MODULO(-7,3),MOD(-7,3)|END", "3 -2 -2 -1 2 -1/"
call exact "lower-bound", "PROGRAM T|INTEGER A(0:2)|A(0)=7|A(2)=9|WRITE(*,*) A(0),A(2),LBOUND(A,1),UBOUND(A,1)|END", "7 9 0 2/"
call exact "whole-array", "PROGRAM T|INTEGER A(3),B(3)|A=7|B=(/1,2,3/)|WRITE(*,*) A(1),B(3),SUM(B),PRODUCT(B)|END", "7 3 6 6/"
call exact "implied-do", "PROGRAM T|INTEGER A(3),I|DO I=1,3|A(I)=I*10|END DO|WRITE(*,*) (A(I),I=1,3)|END", "10 20 30/"
call exact "section", "PROGRAM T|INTEGER A(4),I|DO I=1,4|A(I)=I|END DO|WRITE(*,*) SUM(A(2:3)),A(2:3)|END", "5 2 3/"
call exact "fmt-repeat", "PROGRAM T|WRITE(*,'(3I5)') 1,2,3|END", "    1    2    3/"
call exact "fmt-reversion", "PROGRAM T|WRITE(*,'(I3)') 1,2,3|END", "  1/  2/  3/"
call exact "fmt-group", "PROGRAM T|WRITE(*,'(2(I3,A))') 1,'X',2,'Y'|END", "  1X  2Y/"
call exact "common-alias", "PROGRAM T|INTEGER A,B|COMMON /C/ A,B|A=7|CALL S|WRITE(*,*) A|END|SUBROUTINE S|INTEGER X,Y|COMMON /C/ X,Y|X=9|RETURN|END", "9/"
call exact "case-insens", "program t|integer i|i=5|write(*,*) I|end", "5/"
call exact "param-multi", "PROGRAM T|PARAMETER (N=3,M=4)|WRITE(*,*) N*M|END", "12/"
call exact "array-arg", "PROGRAM T|INTEGER A(3)|A(1)=1|A(2)=7|A(3)=3|CALL S(A)|WRITE(*,*) A|END|SUBROUTINE S(B)|INTEGER B(3)|B(2)=9|RETURN|END", "1 9 3/"
call exact "continuation", "PROGRAM T|INTEGER I|I=1+&|2|WRITE(*,*) I|END", "3/"
call exact "bang-semi-string", "PROGRAM T|WRITE(*,*) 'A!B;C'|END", "A!B;C/"
call exact "size-shape", "PROGRAM T|INTEGER A(3,4)|WRITE(*,*) SIZE(A),SHAPE(A)|END", "12 3 4/"
call exact "logical-print", "PROGRAM T|LOGICAL L|L=.TRUE.|WRITE(*,*) L,.FALSE.|END", "T F/"
call exact "recursion", "PROGRAM T|INTEGER F|WRITE(*,*) F(5)|END|RECURSIVE INTEGER FUNCTION F(N) RESULT(R)|INTEGER N,R|IF(N.LE.1) THEN|R=1|ELSE|R=N*F(N-1)|END IF|RETURN|END", "120/"
call exact "local-clobber", "PROGRAM T|INTEGER I|I=7|CALL S|WRITE(*,*) I|END|SUBROUTINE S|INTEGER I|I=9|WRITE(*,*) I|RETURN|END", "9/7/"
call exact "stmt-fn", "PROGRAM T|INTEGER F,X|F(X)=X*2|WRITE(*,*) F(21)|END", "42/"
call exact "bit-signed", "PROGRAM T|WRITE(*,*) NOT(0),IAND(-1,255),ISHFT(1,31),BTEST(8,3)|END", "-1 255 -2147483648 T/"
call exact "internal-write", "PROGRAM T|CHARACTER*10 S|WRITE(S,'(I5)') 42|WRITE(*,*) '['//TRIM(S)//']'|END", "[   42]/"
call exact "save-count", "PROGRAM T|CALL S|CALL S|CALL S|END|SUBROUTINE S|INTEGER N|SAVE N|DATA N/0/|N=N+1|WRITE(*,*) N|RETURN|END", "1/2/3/"
call exact "implicit-rule", "PROGRAM T|IMPLICIT INTEGER (A-Z)|X=2.9|WRITE(*,*) X|END", "2/"
call exact "kind8", "PROGRAM T|INTEGER(8) I|I=3000000000|WRITE(*,*) I|END", "3000000000/"
call exact "sqrt-prec", "PROGRAM T|REAL X|X=SQRT(2.0)|WRITE(*,'(F10.6)') X|END", "  1.414214/"
call exact "exp-log", "PROGRAM T|WRITE(*,'(F10.6)') EXP(1.0),LOG(EXP(1.0))|END", "  2.718282/  1.000000/"
call exact "sin-cos", "PROGRAM T|WRITE(*,'(F10.6)') SIN(0.5),COS(0.5)|END", "  0.479426/  0.877583/"
call exact "unformatted-real", "PROGRAM T|REAL X,Y|X=1.5|WRITE(10) X|REWIND(10)|READ(10) Y|WRITE(*,*) Y|END", "1.5/"
call exact "formatted-read", "PROGRAM T|INTEGER I|REAL X|READ(*,'(I5,F5.1)') I,X|WRITE(*,*) I,X|END", "42 1.5/"
call refuse "bounds", "PROGRAM T|INTEGER A(3)|A(9)=7|END", "BOUNDS"
call refuse "implicit-none", "PROGRAM T|IMPLICIT NONE|INTEGER I|J=5|END", "UNDECLARED"
call refuse "param-assign", "PROGRAM T|PARAMETER (N=3)|N=4|END", "PARAMETER_ASSIGN"
call refuse "unknown-call", "PROGRAM T|CALL NOSUCH|END", "UNKNOWN_SUBROUTINE"
call refuse "unknown-fn", "PROGRAM T|INTEGER I|I=NOSUCH(3)|END", "UNKNOWN_FUNCTION"
call refuse "allocate", "PROGRAM T|ALLOCATE(A(3))|END", "ALLOCATE_NOT_HERE"
/* v0.5: MODULE behaves now (test_v05); an unknown one refuses */
call refuse "module-unknown", "PROGRAM T|USE NOSUCH|WRITE(*,*) 9|END", "UNKNOWN_MODULE"
/* v0.9: FILE= names a host-registered device; unregistered refuses */
/* v0.12: a plain file name is a modelled in-memory file;
   a host path still refuses */
call refuse "open-file", "PROGRAM T|OPEN(10,FILE='/etc/passwd')|END", "OPEN_DEVICE_NOT_HERE:/etc/passwd"
/* v0.4: COMPLEX behaves now; ordering it still refuses by name */
call refuse "complex-lt", "PROGRAM T|COMPLEX Z|Z=(1.0,2.0)|IF(Z.LT.Z) WRITE(*,*) 1|END", "RELATIONAL_NOT_HERE"
call refuse "div-in-do", "PROGRAM T|INTEGER I,J|DO I=1,3|J=1/0|END DO|WRITE(*,*) 9|END", "DIV_ZERO"
call refuse "undefined-var", "PROGRAM T|WRITE(*,*) QQQ|END", "UNDEFINED_VARIABLE"
call refuse "unknown-stmt", "PROGRAM T|FROBNICATE THE LOT|END", "UNKNOWN_STATEMENT"
call exact "fmt-slash", "PROGRAM T|WRITE(*,'(I3,/,I3)') 1,2|END", "  1/  2/"
call exact "backspace", "PROGRAM T|INTEGER I,J|WRITE(10) 42|WRITE(10) 43|REWIND(10)|READ(10) I|BACKSPACE(10)|READ(10) J|WRITE(*,*) I,J|END", "42 42/"
call exact "matrix-data", "PROGRAM T|INTEGER A(2,2)|DATA A/1,2,3,4/|WRITE(*,*) A(1,1),A(2,1),A(1,2),A(2,2)|END", "1 2 3 4/"
call exact "char-fn", "PROGRAM T|CHARACTER*5 F|WRITE(*,*) F()|END|CHARACTER*5 FUNCTION F()|F='HELLO'|RETURN|END", "HELLO/"
if fails = 0 then say "PASS v03"
else say "FAIL v03" fails
exit fails
exact:
procedure expose fails
use arg name, body, want
src = body~changeStr("|", "0A"x)
e = .FtEngine~new
e~input = "   42  1.5"
if name = "read-twice" then e~input = "11 22"
r = e~run(src)
got = r["output"]~changeStr("0A"x, "/")
if r["outcome"] \= "RETURN" | got \= want then do
  fails = fails + 1
  say "FAIL" name r["outcome"] "["got"] want ["want"]" r["what"]
end
return
refuse:
procedure expose fails
use arg name, body, wantWhat
src = body~changeStr("|", "0A"x)
r = .FtEngine~new~run(src)
if r["outcome"] \= "REFUSE" | r["what"]~abbrev(wantWhat) = 0 then do
  fails = fails + 1
  say "FAIL" name r["outcome"] r["what"] "want" wantWhat
end
return
::requires "FtEngine.cls"
