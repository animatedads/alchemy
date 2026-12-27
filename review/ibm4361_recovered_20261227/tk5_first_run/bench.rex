/* what can this interpreter do: SR/BCT/ST/L loop on a fast core. Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
c=.core~new
/* 0100 A 1,0(0,2) ; 0104 ST 1,4(0,2) ; 0108 LR 3,1 ; 010A BCT 4,100 ; */
c~load(x2d(100),"5A102000"x||"50102004"x||"1831"x||"46400100"x); c~load(x2d(2000),"00000001"x)
c~set(2,x2d(2000)); c~set(4,100000000)
n=200000; t=time("E"); c~run(x2d(100),n); e=time("E"); say n "instructions" e "s" format(n/e,,0) "per second; R1="c~get(1)
::class core
::method init
  expose mem r ops cache
  mem=.mutablebuffer~new(copies("00"x,16777216)); r=.array~new(16); do i=1 to 16; r[i]=0; end
  cache=.array~new; 
::method load; expose mem; use arg a,s; mem~overlay(s,a+1)
::method set; expose r; use arg i,v; r[i+1]=v
::method get; expose r; use arg i; return r[i+1]
::method decode
  expose mem
  use arg ia
  b=mem~substr(ia+1,6); op=b~subchar(1)~c2x; x=b~c2x; d=.array~new
  d[1]=op; d[2]=x2d(x~subchar(3))+1; d[3]=x2d(x~subchar(4))+1; d[4]=x2d(x~subchar(5))+1; d[5]=x2d(x~substr(6,3))
  d[6]=ia+2; if b~subchar(1)~c2d>63 then d[6]=ia+4
  return d
::method run
  expose mem r cache
  numeric digits 20
  use arg ia,n
  cc=0
  do n
    d=cache[ia+1]
    if d==.nil then do; d=self~decode(ia); cache[ia+1]=d; end
    nia=d[6]
    select case d[1]
      when "5A" then do
        ea=d[5]; if d[3]\=1 then ea=ea+r[d[3]]; if d[4]\=1 then ea=ea+r[d[4]]
        v=r[d[2]]+mem~substr(ea//16777216+1,4)~c2d(4)
        if v>2147483647 then do; v=v-4294967296; cc=3; end; else if v<-2147483648 then do; v=v+4294967296; cc=3; end
        else if v=0 then cc=0; else if v<0 then cc=1; else cc=2
        r[d[2]]=v
      end
      when "50" then do
        ea=d[5]; if d[3]\=1 then ea=ea+r[d[3]]; if d[4]\=1 then ea=ea+r[d[4]]
        ea=ea//16777216; mem~overlay(d2c(r[d[2]],4),ea+1); 
      end
      when "18" then r[d[2]]=r[d[3]]
      when "46" then do
        v=r[d[2]]-1; r[d[2]]=v
        if v\=0 then do; nia=d[5]; if d[3]\=1 then nia=nia+r[d[3]]; if d[4]\=1 then nia=nia+r[d[4]]; end
      end
    end
    ia=nia
  end
