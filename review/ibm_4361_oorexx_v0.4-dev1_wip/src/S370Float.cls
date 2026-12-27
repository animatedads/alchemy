/* S370Float.cls - hexadecimal floating point of the System/370: short, long, extended.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026. */
::options digits 80
::class S370Float public
::constant module_version "0.4-dev11"
::constant module_lastChanged "2026-12-27"
/* a number is sign, characteristic and fraction as an integer of n hexadecimal digits */
::method open class private
  use arg s,n
  b=s~subchar(1)~c2d; h=s~substr(2,7); if s~length=16 then h=h||s~substr(10,7); if n=6 then h=s~substr(2,3)
  return .array~of(b%128,b//128,h~c2d)
::method close class private
  use arg s,e,x,n
  h=d2c(x,n%2); r=d2c(s*128+(e//128),1)||h~left(min(7,n%2)); if n=28 then r=r||d2c(s*128+((e+114)//128),1)||h~right(7)
  return r
::method pack class private                                /* range of the characteristic, then the bytes */
  use arg s,e,x,n,cc,pm
  if e>127 then return .array~of(self~close(s,e,x,n),cc,12)
  if e<0 then do; if pm%2//2 then return .array~of(self~close(s,e+128,x,n),cc,13); if cc>=0 then cc=0; return .array~of(copies("00"x,max(4,n%2+n%14)),cc,0); end
  return .array~of(self~close(s,e,x,n),cc,0)
::method do class
  use arg op,a,b,pm
  k=op~right(1); short=op~left(1)="3" | op~left(1)="7"; n=14; if short then n=6
  select case op
    when "25" then do                                      /* extended to long, rounded */
      p=self~open(b,28); x=(p[3]+8*16**13)%16**14; e=p[2]; if x>=16**14 then do; x=x%16; e=e+1; end; return self~pack(p[1],e,x,14,-1,pm)
    end
    when "35" then do; p=self~open(b,14); x=(p[3]+8*16**7)%16**8; e=p[2]; if x>=16**6 then do; x=x%16; e=e+1; end; return self~pack(p[1],e,x,6,-1,pm); end
    when "24","34" then do
      p=self~open(b,n); x=p[3]*8; e=p[2]; if x=0 then return .array~of(copies("00"x,4+4*(n=14)),-1,0)
      do while x<16**n; x=x*16; e=e-1; end; return self~pack(p[1],e,x%16,n,-1,pm)
    end
    when "36","37" then return self~add(self~open(a,28),self~open(b,28),op="37",28,1,0,pm)
    when "26" then return self~times(self~open(a,28),self~open(b,28),28,28,pm)
    when "27","67" then return self~times(self~open(a,14),self~open(b,14),14,28,pm)
    otherwise nop
  end
  p=self~open(a,n); q=self~open(b,n)
  select case k
    when "9" then return self~add(p,q,1,n,1,1,pm)
    when "A","B" then return self~add(p,q,k="B",n,1,0,pm)
    when "E","F" then return self~add(p,q,k="F",n,0,0,pm)
    when "C" then return self~times(p,q,n,14,pm)
    otherwise do                                           /* divide */
      if q[3]=0 then return .array~of("",-1,15)
      if p[3]=0 then return .array~of(copies("00"x,4+4*(n=14)),-1,0)
      x=p[3]; e=p[2]; do while x<16**(n-1); x=x*16; e=e-1; end; y=q[3]; g=q[2]; do while y<16**(n-1); y=y*16; g=g-1; end
      e=e-g+64; if x>=y then do; z=x*16**(n-1)%y; e=e+1; end; else z=x*16**n%y
      return self~pack(p[1]\=q[1],e,z,n,-1,pm)
    end
  end
::method add class private
  use arg p,q,minus,n,normal,compare,pm
  s=p[1]; e=p[2]; x=p[3]*16; t=q[1]; if minus then t=1-t; g=q[2]; y=q[3]*16    /* one guard digit */
  if e<g then do; x=x%16**(min(g-e,n+2)); e=g; end; else if g<e then y=y%16**(min(e-g,n+2))
  if s then x=-x; if t then y=-y; z=x+y; s=z<0; z=abs(z)
  if z=0 then cc=0; else cc=2-s
  if compare then return .array~of("",cc,0)
  if z>=16**(n+1) then do; z=z%16; e=e+1; end
  if normal then do
    if z=0 then do; if pm//2 then return .array~of(self~close(0,e,0,n),0,14); return .array~of(copies("00"x,max(4,n%2+n%14)),0,0); end
    do while z<16**n; z=z*16; e=e-1; end
  end
  else if z%16=0 then do; if z=0 then do; if pm//2 then return .array~of(self~close(0,e,0,n),0,14); return .array~of(copies("00"x,max(4,n%2+n%14)),0,0); end; end
  return self~pack(s,e,z%16,n,cc,pm)
::method times class private
  use arg p,q,n,m,pm
  x=p[3]; y=q[3]; if x=0 | y=0 then return .array~of(copies("00"x,m%2+m%14),-1,0)
  e=p[2]+q[2]-64; do while x<16**(n-1); x=x*16; e=e-1; end; do while y<16**(n-1); y=y*16; e=e-1; end
  z=x*y; if z<16**(2*n-1) then do; z=z*16; e=e-1; end
  if 2*n>m then z=z%16**(2*n-m); else z=z*16**(m-2*n)
  return self~pack(p[1]\=q[1],e,z,m,-1,pm)
