/* Independent coverage fixtures and loss bounds. Architecture Tom Dyer; ChatGPT. */
numeric digits 18
w=17;h=19;raw=''
do y=0 to h-1;do x=0 to w-1
 select
  when x<8 then do;v=(x*255+3)%7;rgb=d2c(v)||d2c(v)||d2c(v);end
  when x<16 then do;v=((x*13+y*29)//16)*17;rgb=d2c(v)||d2c(v)||d2c(v);end
  otherwise rgb=d2c((y*19)//256)||d2c((y*41)//256)||d2c((y*67)//256)
 end
 raw=raw||rgb
end;end
inv=translate(raw,reverse(xrange()),xrange())
call writefile 'a.rgb',raw;call writefile 'b.rgb',inv
checks=0
do q over .array~of(0,6,24)
 address system 'rexx coverage.rex encode test.pgc2' w h q 'a.rgb b.rgb b.rgb'
 if rc<>0 then exit 1
 address system 'rexx coverage.rex decode test.pgc2 out-'
 if rc<>0 then exit 1
 s=readfile('test.pgc2');if c2d(substr(s,11,1))<>7 then do;say 'analytic ramp not selected';exit 1;end
 do f=1 to 3
  a=raw;if f>1 then a=inv
  b=readfile('out-'||f||'.rgb');if length(a)<>length(b) then exit 1
  do y=0 to h-1 by 8;do x=0 to w-1 by 8
   spread=0;err=0
   do c=1 to 3
    lo=255;hi=0
    do yy=y to min(y+7,h-1);do xx=x to min(x+7,w-1)
     p=(yy*w+xx)*3+c;v=c2d(substr(a,p,1));lo=min(lo,v);hi=max(hi,v)
     err=max(err,abs(v-c2d(substr(b,p,1))))
    end;end
    spread=max(spread,hi-lo)
   end
   tol=q;if spread>=80 then tol=q%4;else if spread>=30 then tol=q%2
   if err>tol then do;say 'bound failed' f q x y err tol;exit 1;end
   checks+=1
  end;end
 end
end
/* Validate all strict prefixes of a small analytic-only stream. */
g='PGC2'||'000800080100'x||'0700000000FFFFFF'x
call writefile 'tiny.pgc2',g
address system 'rexx coverage.rex decode tiny.pgc2 tiny-'
if rc<>0 then exit 1
expected='';do y=1 to 8;do x=0 to 7;v=(x*255+3)%7;expected=expected||copies(d2c(v),3);end;end
if readfile('tiny-1.rgb')\==expected then exit 1
bad=0
do k=0 to length(g)-1
 call writefile 'bad.pgc2',left(g,k)
 address system 'rexx coverage.rex decode bad.pgc2 rejected- > /dev/null 2>&1'
 if rc=0 then exit 1
 bad+=1
end
/* Unknown opcode, first-frame previous, invalid shape/curve aliases, trailing data. */
do s over .array~of(left(g,10)||'FF'x,left(g,10)||'01'x,left(g,10)||'0600'x||'000000FFFFFF'x,left(g,10)||'07FF'x||'000000FFFFFF'x,g||'00'x)
 call writefile 'bad.pgc2',s
 address system 'rexx coverage.rex decode bad.pgc2 rejected- > /dev/null 2>&1'
 if rc=0 then exit 1
 bad+=1
end
if stream('rejected-1.rgb','c','query exists')<>'' then exit 1
/* Independent spatial reference witness, including legacy version rejection. */
tile='';do i=0 to 63;tile=tile||copies(d2c(i),3);end
head='PGC3'||'001000100100'x
spatial=head||'03'x||tile||'080908'x
call writefile 'spatial.pgc3',spatial
address system 'rexx coverage.rex decode spatial.pgc3 spatial-out-'
if rc<>0 then exit 1
expected='';do y=0 to 7;row=substr(tile,y*24+1,24);expected=expected||row||row;end
expected=expected||expected
if readfile('spatial-out-1.rgb')\==expected then exit 1
do s over .array~of('PGC2'||substr(spatial,5),head||'08'x,head||'09'x)
 call writefile 'bad.pgc2',s
 address system 'rexx coverage.rex decode bad.pgc2 rejected- > /dev/null 2>&1'
 if rc=0 then exit 1
 bad+=1
end
/* PGC2 remains readable. */
call writefile 'legacy.pgc2','PGC2'||'000800080100'x||'03'x||tile
address system 'rexx coverage.rex decode legacy.pgc2 legacy-out-'
if rc<>0 then exit 1
if readfile('legacy-out-1.rgb')\==tile then exit 1
/* PGC4 diagonal references, including left/right edge rejection. */
head='PGC4'||'002000100100'x
a='';b2='';c='';d=''
do i=0 to 63
 a=a||copies(d2c(i),3);b2=b2||copies(d2c(i+64),3)
 c=c||copies(d2c(i+128),3);d=d||copies(d2c(i+192),3)
end
call writefile 'diagonal.pgc4',head||'03'x||a||'03'x||b2||'03'x||c||'03'x||d||'0B0A0B0A'x
address system 'rexx coverage.rex decode diagonal.pgc4 diagonal-out-'
if rc<>0 then exit 1
expected=''
do y=0 to 7
 off=y*24+1
 expected=expected||substr(a,off,24)||substr(b2,off,24)||substr(c,off,24)||substr(d,off,24)
end
do y=0 to 7
 off=y*24+1
 expected=expected||substr(b2,off,24)||substr(a,off,24)||substr(d,off,24)||substr(c,off,24)
end
if readfile('diagonal-out-1.rgb')\==expected then exit 1
call writefile 'diagonal.rgb',expected
address system 'rexx coverage.rex encode diagonal-encoded.pgc4 32 16 0 diagonal.rgb > diagonal.log'
if rc<>0 then exit 1
if pos(',2,2',readfile('diagonal.log'))=0 then do;say 'diagonal encoder witness missing';exit 1;end
address system 'rexx coverage.rex decode diagonal-encoded.pgc4 diagonal-rt-'
if rc<>0 then exit 1
if readfile('diagonal-rt-1.rgb')\==expected then exit 1
do s over .array~of(head||'0A'x,head||'0B'x,'PGC3'||'002000100100'x||'0B'x)
 call writefile 'bad.pgc2',s
 address system 'rexx coverage.rex decode bad.pgc2 rejected- > /dev/null 2>&1'
 if rc=0 then exit 1
 bad+=1
end
say 'PASS: local error checks' checks 'malformed rejections' bad
exit 0
::routine writefile
 use arg f,b
 call stream f,'c','open write replace';if charout(f,b)<>0 then exit 1
 call stream f,'c','close'
::routine readfile
 use arg f
 n=stream(f,'c','query size');if \datatype(n,'W') then exit 1
 b=charin(f,1,n);call stream f,'c','close';return b
