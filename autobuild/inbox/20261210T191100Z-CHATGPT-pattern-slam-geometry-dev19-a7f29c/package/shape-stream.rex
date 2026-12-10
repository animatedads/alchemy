/* Pattern SLAM dev19. Architecture Tom Dyer; implementation ChatGPT.
   PGS2: shared colourless shapes and split occurrence streams. */
numeric digits 18
parse arg mode file rest
select
 when mode='pack' then call pack file,rest
 when mode='unpack' then call unpack file,rest
 otherwise raise syntax 93.900 array ('Invalid invocation or I/O failure')
end
exit 0
::routine load
 use arg f
 n=stream(f,'c','query size');if \datatype(n,'W') then raise syntax 93.900 array ('Invalid invocation or I/O failure')
 b=charin(f,1,n);call stream f,'c','close';if length(b)<>n then raise syntax 93.900 array ('Invalid invocation or I/O failure')
 return b
::routine save
 use arg f,b
 call stream f,'c','open write replace';if charout(f,b)<>0 then raise syntax 93.900 array ('Invalid invocation or I/O failure')
 call stream f,'c','close'
::routine u
 use arg n
 if n<0 | n>=34359738368 then raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream')
 s='';do while n>=128;s=s||d2c(128+n//128);n=n%128;end
 return s||d2c(n)
::routine z
 use arg n
 if n<0 then return -2*n-1
 return 2*n
::routine uz
 use arg n
 if n//2=1 then return -(n%2)-1
 return n%2
::routine entry
 use arg r
 f=c2d(r~take(1));w=r~u;h=r~u
 if f>5 | w<1 | h<1 then raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream')
 d=d2c(f)||u(w)||u(h)
 if f=0 then do
  n=r~u;d=d||u(n);do j=1 to n;d=d||u(r~u)||u(r~u)||u(r~u);end
 end
 return d
::routine pack
 use arg file,files
 if words(files)<1 then raise syntax 93.900 array ('Invalid invocation or I/O failure')
 g=.array~new;ids=.table~new;pal=.array~new;colors=.table~new;frames=.array~new
 do i=1 to words(files)
  b=load(word(files,i));if left(b,4)\=='PGC1' then raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream')
  r=.reader~new(b,5);w=r~u;h=r~u;bg=r~take(3);nd=r~u;no=r~u
  a='';do j=1 to nd
   d=entry(r);id=ids[d];if id==.nil then do;id=g~items;ids[d]=id;g~append(d);end
   a=a||u(id)
  end
  si='';sx='';sy='';sc='';dx='';dy='';px=0;py=0
  do j=1 to no
   id=r~u;x=r~u;y=r~u;c=r~take(3);if id>=nd | x>=w | y>=h then raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream')
   k=colors[c];if k==.nil then do;k=pal~items;colors[c]=k;pal~append(c);end
   si=si||u(id);sx=sx||u(x);sy=sy||u(y);sc=sc||u(k)
   dx=dx||u(z(x-px));dy=dy||u(z(y-py));px=x;py=y
  end
  if r~pos<>length(b)+1 then raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream')
  flags=0;if length(dx)<length(sx) then do;sx=dx;flags+=1;end
  if length(dy)<length(sy) then do;sy=dy;flags+=2;end
  frames~append(u(w)||u(h)||bg||u(nd)||u(no)||a||d2c(flags)||u(length(si))||si||u(length(sx))||sx||u(length(sy))||sy||sc)
 end
 b='PGS2'||u(frames~items)||u(g~items)||u(pal~items)
 do d over g;b=b||d;end
 do c over pal;b=b||c;end
 do f over frames;b=b||f;end
 call save file,b;say 'frames' frames~items 'shapes' g~items 'colours' pal~items 'bytes' length(b)
::routine unpack
 use arg file,prefix
 if prefix='' then raise syntax 93.900 array ('Invalid invocation or I/O failure')
 b=load(file);if left(b,4)\=='PGS2' then raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream')
 r=.reader~new(b,5);nf=r~u;ng=r~u;np=r~u;g=.array~new;pal=.array~new;frames=.array~new
 do j=1 to ng;g~append(entry(r));end
 do j=1 to np;pal~append(r~take(3));end
 do i=1 to nf
  w=r~u;h=r~u;bg=r~take(3);nd=r~u;no=r~u
  if w<1 | h<1 | w*h>10000000 | nd>no then raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream')
  d='PGC1'||u(w)||u(h)||bg||u(nd)||u(no)
  do j=1 to nd;id=r~u+1;if id>ng then raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream');d=d||g[id];end
  f=c2d(r~take(1));if f>3 then raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream')
  si=.reader~new(r~take(r~u),1);sx=.reader~new(r~take(r~u),1);sy=.reader~new(r~take(r~u),1);px=0;py=0
  do j=1 to no
   id=si~u;x=sx~u;y=sy~u;k=r~u+1
   if f//2=1 then x=px+uz(x)
   if f>=2 then y=py+uz(y)
   if id>=nd | x<0 | x>=w | y<0 | y>=h | k>np then raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream')
   d=d||u(id)||u(x)||u(y)||pal[k];px=x;py=y
  end
  if \si~done | \sx~done | \sy~done then raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream')
  frames~append(d)
 end
 if \r~done then raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream')
 do i=1 to frames~items;call save prefix||i||'.pgc',frames[i];end
 say 'unpacked' nf
::class reader
::attribute pos
::method init
 expose b pos
 use arg b,pos
::method done
 expose b pos
 return pos=length(b)+1
::method take
 expose b pos
 use arg n
 if n<0 | pos+n-1>length(b) then raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream')
 if n=0 then return ''
 s=substr(b,pos,n);pos+=n;return s
::method u
 n=0;m=1
 do i=1 to 5
  x=c2d(self~take(1));n+=(x//128)*m;if x<128 then do
   if i>1 & x=0 then raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream')
   return n
  end
  m*=128
 end
 raise syntax 93.900 array ('Invalid PGS2 or PGC1 stream')
