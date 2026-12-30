/* RunPl1Maths.cls - the routines of rxmath that the PL/I interpreter calls, in ooRexx: a µMI has no native library.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 30 December 2026.
 * They are used at every place, so a run is the same everywhere.  Worked out with 40 digits, then rounded to the digits asked.
 * No files, no ::requires.  An answer that is no number says that there is none. */
::routine rxCalcSqrt
  use arg x,d
  if x<0 then return "nan"
  return benchRound(benchSqrt(x),d)
::routine rxCalcExp
  use arg x,d
  return benchRound(benchExp(x),d)
::routine rxCalcLog
  use arg x,d
  if x<=0 then return "nan"
  return benchRound(benchLn(x),d)
::routine rxCalcLog10
  use arg x,d
  if x<=0 then return "nan"
  numeric digits 40
  return benchRound(benchLn(x)/2.30258509299404568401799145468436420760110148862877,d)
::routine rxCalcPower
  use arg x,y,d
  if y=0 then return 1
  if x=0 then do; if y>0 then return 0; return "+infinity"; end
  if x<0 then return "nan"
  numeric digits 40
  return benchRound(benchExp(y*benchLn(x)),d)
::routine rxCalcSin
  use arg x,d,unit
  return benchRound(benchSinCos(x,unit,0),d)
::routine rxCalcCos
  use arg x,d,unit
  return benchRound(benchSinCos(x,unit,1),d)
::routine rxCalcTan
  use arg x,d,unit
  numeric digits 40
  c=benchSinCos(x,unit,1)
  if c=0 then return "+infinity"
  return benchRound(benchSinCos(x,unit,0)/c,d)
::routine rxCalcArcTan
  use arg x,d,unit
  numeric digits 40
  a=benchAtan(x)
  if unit=="D" then a=a*180/3.14159265358979323846264338327950288419716939937510
  return benchRound(a,d)
::routine rxCalcArcSin
  use arg x,d,unit
  numeric digits 40
  if abs(x)=1 then a=x*1.57079632679489661923132169163975144209858469968755
  else a=benchAtan(x/benchSqrt(1-x*x))
  if unit=="D" then a=a*180/3.14159265358979323846264338327950288419716939937510
  return benchRound(a,d)
::routine rxCalcArcCos
  use arg x,d,unit
  numeric digits 40
  if abs(x)=1 then a=x*1.57079632679489661923132169163975144209858469968755
  else a=benchAtan(x/benchSqrt(1-x*x))
  a=1.57079632679489661923132169163975144209858469968755-a
  if unit=="D" then a=a*180/3.14159265358979323846264338327950288419716939937510
  return benchRound(a,d)
::routine benchRound
  use arg v,d
  if \v~datatype("N") then return v
  numeric digits d
  return v+0
::routine benchSqrt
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
::routine benchExp
  use arg x
  if x>709.8 then return "+infinity"             /* as with 8 bytes */
  if x<-745.2 then return 0
  numeric digits 45
  l2=0.69314718055994530941723212145817656807550013436026
  k=trunc(x/l2); r=x-k*l2; s=1; t=1
  do i=1 to 80 until abs(t)<1E-44; t=t*r/i; s=s+t; end
  return s*2**k
::routine benchLn
  use arg x
  numeric digits 45
  parse value format(x,,,,0) with m "E" e
  if e=="" then e=0
  k=0
  do while m>1.4; m=m/2; k=k+1; end
  y=(m-1)/(m+1); y2=y*y; s=0; t=y
  do i=1 to 200 by 2 until abs(t)<1E-46; s=s+t/i; t=t*y2; end
  return 2*s+k*0.69314718055994530941723212145817656807550013436026+e*2.30258509299404568401799145468436420760110148862877
::routine benchSinCos                            /* turn 0 sine, 1 cosine */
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
::routine benchNear                              /* the whole number next to it */
  use arg v
  if v<0 then return -trunc(0.5-v)
  return trunc(v+0.5)
::routine benchAtan
  use arg x
  numeric digits 45
  if x<0 then return -benchAtan(-x)
  if x>1 then return 1.57079632679489661923132169163975144209858469968755-benchAtan(1/x)
  do 2; x=x/(1+benchSqrt(1+x*x)); end
  s=0; t=x; x2=x*x
  do i=1 to 200 by 2 until abs(t)<1E-46; s=s+t/i; t=-t*x2; end
  return 4*s
