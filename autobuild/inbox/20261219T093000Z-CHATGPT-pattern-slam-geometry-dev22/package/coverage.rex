/* Pattern SLAM dev22. Architecture Tom Dyer; implementation ChatGPT.
   PGC4 coverage tiles: colourless sampled fill maps, RGB endpoints, group aliases. */
numeric digits 18
parse arg mode file rest
select
 when mode='encode' then do
  parse var rest w h q files
  if \datatype(w,'W') | \datatype(h,'W') | \datatype(q,'W') then call fail
  if w<1 | h<1 | w>65535 | h>65535 | w*h>2000000 | q<0 | q>63 | words(files)<1 | words(files)>16 then call fail
  call encode file,w,h,q,files
 end
 when mode='decode' then call decode file,rest
 otherwise call fail
end
exit 0
::routine fail
 raise syntax 93.900 array('Invalid PGC2/PGC3/PGC4 stream or invocation')
::routine readfile
 use arg f
 n=stream(f,'c','query size');if \datatype(n,'W') then call fail
 b=charin(f,1,n);call stream f,'c','close';if length(b)<>n then call fail
 return b
::routine writefile
 use arg f,b
 call stream f,'c','open write replace';if charout(f,b)<>0 then call fail
 call stream f,'c','close'
::routine u
 use arg n
 s='';do while n>=128;s=s||d2c(128+n//128);n=n%128;end
 return s||d2c(n)
::routine paint
 use arg mask,a,b
 lut=.array~new(256);t=''
 do i=1 to 64
  v=c2d(substr(mask,i,1));rgb=lut[v+1]
  if rgb==.nil then do
   rgb='';do c=1 to 3
    rgb=rgb||d2c((c2d(substr(a,c,1))*(255-v)+c2d(substr(b,c,1))*v+127)%255)
   end
   lut[v+1]=rgb
  end
  t=t||rgb
 end
 return t
::routine ramp
 use arg id
 s='';do y=0 to 7;do x=0 to 7
  if id<6 then do
   select
    when id=0 then v=x
    when id=1 then v=y
    when id=2 then v=(x+y)%2
    when id=3 then v=(7-x+y)%2
    when id=4 then v=7-x
    otherwise v=7-y
   end
   a=(v*255+3)%7
  end
  else do
   k=id-6;dir=k%60;width=2**((k//60)%15);centre=k//15
   select
    when dir=0 then v=2*x
    when dir=1 then v=2*y
    when dir=2 then v=x+y
    otherwise v=7-x+y
   end
   /* A signed-distance edge with a clipped linear falloff. */
   a=(min(2*width,max(0,v-centre+width))*255+width)%(2*width)
  end
  s=s||d2c(a)
 end;end
 /* Same orientation convention as fitted maps. */
 do i=1 to 64
  a=c2d(substr(s,i,1));if a=127 | a=128 then iterate
  if a>127 then s=translate(s,reverse(xrange()),xrange())
  leave
 end
 return s
::routine tolerance
 use arg t,q
 if q=0 then return 0
 spread=0
 do c=1 to 3
  lo=255;hi=0
  do p=c to 192 by 3
   v=c2d(substr(t,p,1));lo=min(lo,v);hi=max(hi,v)
  end
  spread=max(spread,hi-lo)
 end
 if spread>=80 then return q%4
 if spread>=30 then return q%2
 return q
::routine within
 use arg a,b,tol
 if a==b then return 1
 if tol=0 then return 0
 do i=1 to length(a)
  if abs(c2d(substr(a,i,1))-c2d(substr(b,i,1)))>tol then return 0
 end
 return 1
::routine fit
 use arg t,tol
 best=-1;axis=0;start=0;finish=0
 do c=1 to 3
  lo=256;hi=-1
  do p=c to 192 by 3
   v=c2d(substr(t,p,1));if v<lo then do;lo=v;lp=p-c+1;end
   if v>hi then do;hi=v;hp=p-c+1;end
  end
  if hi-lo>best then do;best=hi-lo;axis=c;start=lp;finish=hp;base=lo;end
 end
 if best=0 then return .nil
 a=substr(t,start,3);b=substr(t,finish,3);mask='';nibbles='';m4=''
 /* Canonical orientation is determined by the first non-midpoint sample. */
 flip=0
 do p=axis to 192 by 3
  v=c2d(substr(t,p,1))-base
  if 2*v=best then iterate
  if 2*v>best then flip=1
  leave
 end
 if flip then do;tmp=a;a=b;b=tmp;end
 do p=axis to 192 by 3
  v=c2d(substr(t,p,1))-base
  if flip then v=best-v
  k=(v*15+best%2)%best;m4=m4||d2c(k*17);nibbles=nibbles||d2x(k)
  mask=mask||d2c((v*255+best%2)%best)
 end
 t4=paint(m4,a,b)
 if within(t,t4,tol) then return .array~of(m4,a,b,t4,x2c(nibbles),4)
 t8=paint(mask,a,b)
 if within(t,t8,tol) then return .array~of(mask,a,b,t8,mask,8)
 return .nil
::routine encode
 use arg file,w,h,q,files
 shapes=.table~new;tiles=.table~new;previous=.array~new;ramps=.table~new;curveMasks=.array~new(246)
 do k=0 to 245
  m=ramp(k);curveMasks[k+1]=m;if ramps[m]==.nil then ramps[m]=k
  m4='';do i=1 to 64;m4=m4||d2c(((c2d(substr(m,i,1))*15+127)%255)*17);end
  if ramps[m4]==.nil then ramps[m4]=k
 end
 next=0;tnext=0;out='PGC4'||d2c(w,2)||d2c(h,2)||d2c(words(files))||d2c(q)
 maps=.array~new(64);alphabet=xrange('00'x,'ff'x)
 do k=0 to q
  m='';step=2*k+1;do v=0 to 255;m=m||d2c(min(255,((v+k)%step)*step));end;maps[k+1]=m
 end
 do f=1 to words(files)
  raw=readfile(word(files,f));if length(raw)<>w*h*3 then call fail
  current=.array~new;counts=.array~of(0,0,0,0,0,0,0,0,0,0,0,0)
  do y=0 to h-1 by 8;do x=0 to w-1 by 8
   rw=min(8,w-x);rh=min(8,h-y);t=''
   do j=0 to rh-1
    row=substr(raw,((y+j)*w+x)*3+1,rw*3);t=t||row||copies(right(row,3),8-rw)
   end
   t=t||copies(right(t,24),8-rh);slot=current~items+1
   tol=tolerance(t,q)
   if f>1 then if within(t,previous[slot],tol) then do
    current~append(previous[slot]);out=out||'01'x;counts[2]+=1;iterate
   end
   c=left(t,3)
   if within(t,copies(c,64),tol) then do
    current~append(copies(c,64));out=out||'00'x||c;counts[1]+=1;iterate
   end
   /* Spatial references use reconstructed neighbours and the current tile budget. */
   cols=(w+7)%8;col=x%8
   if col>0 then if within(t,current[slot-1],tol) then do
    current~append(current[slot-1]);out=out||'08'x;counts[9]+=1;iterate
   end
   if y>0 then if within(t,current[slot-cols],tol) then do
    current~append(current[slot-cols]);out=out||'09'x;counts[10]+=1;iterate
   end
   if y>0 & col>0 then if within(t,current[slot-cols-1],tol) then do
    current~append(current[slot-cols-1]);out=out||'0A'x;counts[11]+=1;iterate
   end
   if y>0 & col+1<cols then if within(t,current[slot-cols+1],tol) then do
    current~append(current[slot-cols+1]);out=out||'0B'x;counts[12]+=1;iterate
   end
   fallback=translate(t,maps[tol+1],alphabet);rec='03'x||fallback;decoded=fallback;kind=4
   id=tiles[fallback];if id\==.nil then do;rec='02'x||u(id);kind=3;end
   shape=.nil;if id==.nil then shape=fit(t,tol)
   if shape\==.nil then do
    mask=shape[1];ab=shape[2]||shape[3];id=shapes[mask];ri=ramps[mask]
    if ri\==.nil then do
     rt=paint(curveMasks[ri+1],shape[2],shape[3]);if \within(t,rt,tol) then ri=.nil
    end
    if ri\==.nil then do;alt='07'x||d2c(ri)||ab;ak=8;end
    else if id\==.nil then do;alt='06'x||u(id)||ab;ak=7;end
    else do
     if shape[6]=4 then do;alt='04'x||shape[5]||ab;ak=5;end
     else do;alt='05'x||shape[5]||ab;ak=6;end
    end
    if length(alt)<length(rec) then do;rec=alt;decoded=shape[4];kind=ak;if ak=8 then decoded=rt;end
   end
   if kind=5 | kind=6 then do;shapes[mask]=next;next+=1;end
   if kind=4 | kind>=5 then do
    /* Register every emitted non-flat definition, even if already present. */
    if tiles[decoded]==.nil then tiles[decoded]=tnext
    tnext+=1
   end
   current~append(decoded);out=out||rec;counts[kind]+=1
  end;end
  previous=current;say 'frame' f 'flat prev tile raw alpha4 alpha8 alias curve left above upper-left upper-right' counts~toString('L',',')
 end
 call writefile file,out;say 'bytes' length(out) 'shapes' next 'tiles' tnext
::routine decode
 use arg file,prefix
 if prefix='' then call fail
 b=readfile(file);version=left(b,4);if version\=='PGC2' & version\=='PGC3' & version\=='PGC4' then call fail
 r=.reader~new(b,5);w=c2d(r~take(2));h=c2d(r~take(2));nf=c2d(r~take(1));q=c2d(r~take(1))
 if w<1 | h<1 | w*h>2000000 | nf<1 | nf>16 | q>63 then call fail
 tiles=.array~new;shapes=.array~new;previous=.array~new;frames=.array~new;curves=.array~new(246)
 do f=1 to nf
  current=.array~new;rows=.array~new(h);do j=1 to h;rows[j]='';end
  do y=0 to h-1 by 8;do x=0 to w-1 by 8
   k=c2d(r~take(1));select
    when k=0 then t=copies(r~take(3),64)
    when k=1 then do;if f=1 then call fail;t=previous[current~items+1];end
    when k=2 then do;id=r~u+1;if id>tiles~items then call fail;t=tiles[id];end
    when k=3 then t=r~take(192)
    when k>=4 & k<=7 then do
     select
      when k=4 then do
       s=c2x(r~take(32));mask='';do i=1 to 64;mask=mask||d2c(x2d(substr(s,i,1))*17);end;shapes~append(mask)
      end
      when k=5 then do;mask=r~take(64);shapes~append(mask);end
      when k=6 then do;id=r~u+1;if id>shapes~items then call fail;mask=shapes[id];end
      otherwise do;id=c2d(r~take(1));if id>245 then call fail;mask=curves[id+1];if mask==.nil then do;mask=ramp(id);curves[id+1]=mask;end;end
     end
     a=r~take(3);b2=r~take(3);t=paint(mask,a,b2)
    end
    when k=8 | k=9 then do
     if version=='PGC2' then call fail
     slot=current~items+1;cols=(w+7)%8
     if k=8 then do;if x=0 then call fail;t=current[slot-1];end
     else do;if y=0 then call fail;t=current[slot-cols];end
    end
    when k=10 | k=11 then do
     if version\=='PGC4' | y=0 then call fail
     slot=current~items+1;cols=(w+7)%8;col=x%8
     if k=10 then do;if col=0 then call fail;t=current[slot-cols-1];end
     else do;if col+1>=cols then call fail;t=current[slot-cols+1];end
    end
    otherwise call fail
   end
   if k>=3 & k<=7 then tiles~append(t)
   current~append(t);rw=min(8,w-x);rh=min(8,h-y)
   do j=0 to rh-1;rows[y+j+1]=rows[y+j+1]||substr(t,j*24+1,rw*3);end
  end;end
  previous=current;raw='';do row over rows;raw=raw||row;end;frames~append(raw)
 end
 if \r~done then call fail
 do f=1 to nf;call writefile prefix||f||'.rgb',frames[f];end
::class reader
::method init
 expose b pos
 use arg b,pos
::method done
 expose b pos
 return pos=length(b)+1
::method take
 expose b pos
 use arg n
 if n<1 | pos+n-1>length(b) then call fail
 s=substr(b,pos,n);pos+=n;return s
::method u
 n=0;m=1
 do i=1 to 5
  x=c2d(self~take(1));n+=(x//128)*m
  if x<128 then do;if i>1 & x=0 then call fail;return n;end
  m*=128
 end
 call fail
