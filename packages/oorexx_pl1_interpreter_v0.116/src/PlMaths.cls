/* PlMaths.cls - the routines of rxmath that the PL/I interpreter calls, in ooRexx, so that
 * PL/I runs where there is no native library (a micro-MI) and gives the same digits everywhere.
 * Architecture: Tom Dyer.
 * Code: Claude (Opus 5.6), Bench chat, 30 December 2026: this is src/RunPl1Maths.cls of
 *       packages/oorexx_cornerman_bench_v0.1-dev9, taken with that chat's word (REQ-00017257).
 * Changed here by Claude (Fable 5.2), lane rexxmas-pl1, 30 December 2026: each routine is PUBLIC,
 *       so that PlArith.cls and PlBuiltins.cls can require this file; and in benchRound the
 *       number is brought to the digits in force by v/1 where the Bench adds zero, which the
 *       lint of this package does not let through. The value is the same.
 * Worked out with 40 digits, then rounded to the digits asked. No files, no ::requires.
 * An answer that is no number says that there is none. */
::routine rxCalcSqrt public
  use arg x,d
  if x<0 then return "nan"
  return benchRound(benchSqrt(x),d)
::routine rxCalcExp public
  use arg x,d
  return benchRound(benchExp(x),d)
::routine rxCalcLog public
  use arg x,d
  if x<=0 then return "nan"
  return benchRound(benchLn(x),d)
::routine rxCalcLog10 public
  use arg x,d
  if x<=0 then return "nan"
  numeric digits 40
  return benchRound(benchLn(x)/2.30258509299404568401799145468436420760110148862877,d)
::routine rxCalcPower public
  use arg x,y,d
  if y=0 then return 1
  if x=0 then do; if y>0 then return 0; return "+infinity"; end
  if x<0 then return "nan"
  numeric digits 40
  return benchRound(benchExp(y*benchLn(x)),d)
::routine rxCalcSin public
  use arg x,d,unit
  return benchRound(benchSinCos(x,unit,0),d)
::routine rxCalcCos public
  use arg x,d,unit
  return benchRound(benchSinCos(x,unit,1),d)
::routine rxCalcTan public
  use arg x,d,unit
  numeric digits 40
  c=benchSinCos(x,unit,1)
  if c=0 then return "+infinity"
  return benchRound(benchSinCos(x,unit,0)/c,d)
::routine rxCalcArcTan public
  use arg x,d,unit
  numeric digits 40
  a=benchAtan(x)
  if unit=="D" then a=a*180/3.14159265358979323846264338327950288419716939937510
  return benchRound(a,d)
::routine rxCalcArcSin public
  use arg x,d,unit
  numeric digits 40
  if abs(x)=1 then a=x*1.57079632679489661923132169163975144209858469968755
  else a=benchAtan(x/benchSqrt(1-x*x))
  if unit=="D" then a=a*180/3.14159265358979323846264338327950288419716939937510
  return benchRound(a,d)
::routine rxCalcArcCos public
  use arg x,d,unit
  numeric digits 40
  if abs(x)=1 then a=x*1.57079632679489661923132169163975144209858469968755
  else a=benchAtan(x/benchSqrt(1-x*x))
  a=1.57079632679489661923132169163975144209858469968755-a
  if unit=="D" then a=a*180/3.14159265358979323846264338327950288419716939937510
  return benchRound(a,d)
::routine benchRound public
  use arg v,d
  if \v~datatype("N") then return v
  numeric digits d
  return v/1
::routine benchSqrt public
  use arg x
  if x=0 then return 0
  numeric digits 45
  parse value format(x,,,,0) with m "E" e        /* m times ten to the e, e made even */
  if e=="" then e=0
  if e//2\=0 then do; m=m*10; e=e-1; end
  g=(m+10)/6
  do 40
    n=(g+m/g)/2
    if abs(n-g)<1E-42 then leave
    g=n
  end
  return n*(1"E"||(e%2))
::routine benchExp public
  use arg x
  if x>709.8 then return "+infinity"             /* as with 8 bytes */
  if x<-745.2 then return 0
  numeric digits 45
  l2=0.69314718055994530941723212145817656807550013436026
  k=trunc(x/l2); r=x-k*l2; s=1; t=1
  do i=1 to 80 until abs(t)<1E-44; t=t*r/i; s=s+t; end
  return s*2**k
::routine benchLn public
  use arg x
  numeric digits 45
  parse value format(x,,,,0) with m "E" e
  if e=="" then e=0
  k=0
  do while m>1.4; m=m/2; k=k+1; end
  y=(m-1)/(m+1); y2=y*y; s=0; t=y
  do i=1 to 200 by 2 until abs(t)<1E-46; s=s+t/i; t=t*y2; end
  return 2*s+k*0.69314718055994530941723212145817656807550013436026+e*2.30258509299404568401799145468436420760110148862877
::routine benchSinCos public   /* turn 0 sine, 1 cosine */
  use arg x,unit,turn
  numeric digits 60
  pi=3.14159265358979323846264338327950288419716939937510582097494
  if unit=="D" then do; q=benchNear(x/90); r=(x-q*90)*pi/180; end
  else do; q=benchNear(x/(pi/2)); r=x-q*(pi/2); end
  q=((q+turn)//4+4)//4
  if q//2=0 then do; t=r; i=1; end
  else do; t=1; i=0; end
  s=0
  do while abs(t)>1E-48; s=s+t; t=-t*r*r/((i+1)*(i+2)); i=i+2; end
  if q>=2 then s=-s
  return s
::routine benchNear public   /* the whole number next to it */
  use arg v
  if v<0 then return -trunc(0.5-v)
  return trunc(v+0.5)
::routine benchAtan public
  use arg x
  numeric digits 45
  if x<0 then return -benchAtan(-x)
  if x>1 then return 1.57079632679489661923132169163975144209858469968755-benchAtan(1/x)
  do 2; x=x/(1+benchSqrt(1+x*x)); end
  s=0; t=x; x2=x*x
  do i=1 to 200 by 2 until abs(t)<1E-46; s=s+t/i; t=-t*x2; end
  return 4*s
