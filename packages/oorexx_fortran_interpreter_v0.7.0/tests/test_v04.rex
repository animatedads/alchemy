/* v0.4 regression: COMPLEX, the refusal turned into behaviour.
   Architecture: Tom Dyer. Tests: Muse (Muse Spark 1.3).
   Exact output assertions; refusals checked by name.
   List-directed complex prints (re,im) with the engine's real
   formatting, e.g. (3.0,4.0). Expected values from Fortran
   semantics; gfortran judge still owed. */
fails = 0
call exact "c-lit-mul", "PROGRAM T|COMPLEX Z,W|Z=(3.0,4.0)|W=Z*Z|WRITE(*,*) Z,W|END", "(3.0,4.0) (-7.0,24.0)/"
call exact "c-mixed", "PROGRAM T|COMPLEX Z|Z=(3.0,4.0)|WRITE(*,*) Z+1,2*Z,Z/2,-Z,1-Z|END", "(4.0,4.0) (6.0,8.0) (1.5,2.0) (-3.0,-4.0) (-2.0,-4.0)/"
call exact "c-div", "PROGRAM T|COMPLEX Z,W|Z=(3.0,4.0)|W=(1.0,2.0)|WRITE(*,*) Z/W|END", "(2.2,-0.4)/"
call exact "c-pow-int", "PROGRAM T|COMPLEX Z|Z=(1.0,1.0)|WRITE(*,*) Z**2,Z**0,Z**(-1)|END", "(0.0,2.0) (1.0,0.0) (0.5,-0.5)/"
call exact "c-intrinsics", "PROGRAM T|COMPLEX Z|Z=(3.0,4.0)|WRITE(*,*) ABS(Z),AIMAG(Z),REAL(Z),CONJG(Z),INT(Z)|END", "5.0 4.0 3.0 (3.0,-4.0) 3/"
call exact "c-cmplx", "PROGRAM T|WRITE(*,*) CMPLX(1,2),CMPLX(2.5),DCMPLX(1,2)|END", "(1.0,2.0) (2.5,0.0) (1.0,2.0)/"
call exact "c-eq-ne", "PROGRAM T|COMPLEX Z|Z=(3.0,4.0)|IF(Z.EQ.(3.0,4.0)) WRITE(*,*) 9|IF(Z.NE.(3.0,4.0)) WRITE(*,*) 8|IF(Z==(3,4)) WRITE(*,*) 7|END", "9/7/"
call exact "c-to-real", "PROGRAM T|COMPLEX Z|REAL X|INTEGER I|Z=(3.7,4.0)|X=Z|I=Z|WRITE(*,*) X,I|END", "3.7 3/"
call exact "c-from-real", "PROGRAM T|COMPLEX Z|Z=2.5|WRITE(*,*) Z|END", "(2.5,0.0)/"
call exact "c-func", "PROGRAM T|COMPLEX F,Z|Z=F((1.0,2.0))|WRITE(*,*) Z|END|COMPLEX FUNCTION F(A)|COMPLEX A|F=A+A|RETURN|END", "(2.0,4.0)/"
call exact "c-array-data", "PROGRAM T|COMPLEX A(2)|DATA A/(1.0,2.0),(3.0,4.0)/|WRITE(*,*) A(1),A(2),SUM(A),PRODUCT(A)|END", "(1.0,2.0) (3.0,4.0) (4.0,6.0) (-5.0,10.0)/"
call exact "c-dot", "PROGRAM T|COMPLEX A(2),B(2)|A(1)=(1.0,1.0)|A(2)=(2.0,0.0)|B(1)=(1.0,0.0)|B(2)=(0.0,1.0)|WRITE(*,*) DOT_PRODUCT(A,B)|END", "(1.0,1.0)/"
call exact "c-param", "PROGRAM T|COMPLEX,PARAMETER :: P=(1.0,2.0)|WRITE(*,*) P+P|END", "(2.0,4.0)/"
call exact "c-data", "PROGRAM T|COMPLEX Z|DATA Z/(5.0,6.0)/|WRITE(*,*) Z|END", "(5.0,6.0)/"
call exact "c-common", "PROGRAM T|COMPLEX Z|COMMON /C/ Z|Z=(1.0,2.0)|CALL S|WRITE(*,*) Z|END|SUBROUTINE S|COMPLEX W|COMMON /C/ W|W=W+(10.0,20.0)|RETURN|END", "(11.0,22.0)/"
call exact "c-equiv", "PROGRAM T|COMPLEX Z,W|EQUIVALENCE (Z,W)|Z=(1.0,2.0)|WRITE(*,*) W|END", "(1.0,2.0)/"
call exact "c-fmt-write", "PROGRAM T|COMPLEX Z|Z=(3.0,4.0)|WRITE(*,'(2F6.2)') Z|END", "  3.00  4.00/"
call exact "c-fmt-read", "PROGRAM T|COMPLEX Z|READ(*,'(2F6.2)') Z|WRITE(*,*) Z|END", "(3.0,4.0)/"
call exact "c-list-read", "PROGRAM T|COMPLEX Z|READ(*,*) Z|WRITE(*,*) Z|END", "(7.0,8.0)/"
call exact "c-unformatted", "PROGRAM T|COMPLEX Z,W|Z=(3.0,4.0)|OPEN(10,FORM='UNFORMATTED')|WRITE(10) Z|REWIND(10)|READ(10) W|WRITE(*,*) W|END", "(3.0,4.0)/"
call exact "c-exp-log-sqrt", "PROGRAM T|WRITE(*,*) EXP((0.0,0.0)),LOG((1.0,0.0)),SQRT((-1.0,0.0)),SIN((0.0,0.0)),COS((0.0,0.0))|END", "(1.0,0.0) (0.0,0.0) (0.0,1.0) (0.0,0.0) (1.0,0.0)/"
call exact "c-implicit", "PROGRAM T|IMPLICIT COMPLEX (Q)|Q=(1.0,1.0)|WRITE(*,*) Q*Q|END", "(0.0,2.0)/"
call exact "c-kinds", "PROGRAM T|DOUBLE COMPLEX D|COMPLEX(KIND=8) E|COMPLEX*16 F|D=(1.0,2.0)|E=D|F=E|WRITE(*,*) F,KIND(D),KIND(E)|END", "(1.0,2.0) 8 8/"
call exact "c-broadcast", "PROGRAM T|COMPLEX A(2)|A=(1.0,1.0)|WRITE(*,*) A(1),A(2)|END", "(1.0,1.0) (1.0,1.0)/"
call exact "c-constructor", "PROGRAM T|COMPLEX A(2)|A=(/(1.0,2.0),(3.0,4.0)/)|WRITE(*,*) A(2)|END", "(3.0,4.0)/"
call exact "c-sub-arg", "PROGRAM T|COMPLEX Z|Z=(1.0,2.0)|CALL S(Z)|WRITE(*,*) Z|END|SUBROUTINE S(A)|COMPLEX A|A=A*2|RETURN|END", "(2.0,4.0)/"
call exact "c-select-refuse-note", "PROGRAM T|COMPLEX Z|Z=(1.0,2.0)|IF(Z.EQ.Z) WRITE(*,*) 1|END", "1/"
call exact "c-fmt-reversion", "PROGRAM T|COMPLEX Z|Z=(3.0,4.0)|WRITE(*,'(F6.2)') Z|END", "  3.00/  4.00/"
call exact "c-data-repeat", "PROGRAM T|COMPLEX A(2)|DATA A/2*(1.0,2.0)/|WRITE(*,*) A(1),A(2)|END", "(1.0,2.0) (1.0,2.0)/"
call refuse "c-lt", "PROGRAM T|COMPLEX Z|Z=(1.0,2.0)|IF(Z.LT.Z) WRITE(*,*) 1|END", "RELATIONAL_NOT_HERE"
call refuse "c-div-zero", "PROGRAM T|COMPLEX Z|Z=(1.0,2.0)/(0.0,0.0)|WRITE(*,*) Z|END", "DIV_ZERO"
call refuse "c-maxval", "PROGRAM T|COMPLEX A(2)|WRITE(*,*) MAXVAL(A)|END", "MAXVAL_NOT_HERE"
call refuse "c-select", "PROGRAM T|COMPLEX Z|Z=(1.0,2.0)|SELECT CASE(Z)|CASE DEFAULT|WRITE(*,*) 1|END SELECT|END", "SELECT_NOT_HERE"
if fails = 0 then say "PASS v04"
else say "FAIL v04" fails
exit fails
exact:
procedure expose fails
use arg name, body, want
src = body~changeStr("|", "0A"x)
e = .FtEngine~new
e~input = "(7.0,8.0)"
if name = "c-fmt-read" then e~input = "  3.00  4.00"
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
