/* bookie_img.rex -- Pattern SLAM "Bookmaker" for bilevel images (scans, documents)
   v0.1-dev1.  Pattern SLAM architecture: Tom Dyer.  Written by Claude (Opus 5.5).
   Method lineage: JBIG-style pixel-template context modelling (ITU T.82),
   PAQ/lpaq context mixing (Matt Mahoney), binary arithmetic coding.

   Punters are pixel templates over the rows already decoded: quick (4 px),
   JBIG (10 px), wide (16 px), line (19 px) and glyph memory (36 px, remembers
   every letter shape it has seen -- nobody tells it what a letter is).
   A bookie mixes them, a steward corrects the odds, and a row flag covers rows
   identical to the one above. Rexx decimal arithmetic throughout.

   usage:  rexx bookie_img.rex e in.pbm out.bki
           rexx bookie_img.rex d in.bki out.pbm        (P4 binary PBM)          */
numeric digits 20
parse arg mode infile outfile
if outfile='' then do
  say 'usage: rexx bookie_img.rex e|d infile outfile'
  exit 2
end
log=bookieLogger('bookie_img')   /* progress through oorexx_logging (BookieLog.cls) */
eta0=0.02

/* ---- tables ---- */
sq.=0; st.=0
do x=-2047 to 2047
  v=trunc(4096/(1+bi_exp(-x/256)))
  if v<1 then v=1
  if v>4095 then v=4095
  sq.x=v
end
lo=0
do x=-2047 to 2047
  v=sq.x
  do j=lo to v
    st.j=x
  end
  lo=v+1
end
do j=lo to 4095
  st.j=2047
end
do j=0 to 32
  x=(j-16)*128
  if x>2047 then x=2047
  if x<-2047 then x=-2047
  ai.j=sq.x*16
end

/* ---- input ---- */
raw=charin(infile,1,chars(infile)); call stream infile,'c','close'
if mode='e' then do
  /* P4 header: magic, width, height, single whitespace, then packed rows */
  hp=1; tok.=''
  do t=1 to 3
    do forever
      c=substr(raw,hp,1)
      if c='#' then do
        hp=pos(('0a'x),raw,hp)+1
        iterate
      end
      if verify(c,' '||'090a0d'x)=0 then hp+=1
      else leave
    end
    e=verify(raw,' '||'090a0d'x,'M',hp)
    tok.t=substr(raw,hp,e-hp); hp=e
  end
  if tok.1<>'P4' then do
    say 'not a P4 PBM'
    exit 2
  end
  w=tok.2; h=tok.3; dpos=hp+1
  rb=(w+7)%8
  out=.mutablebuffer~new(x2c(right(d2x(w),8,'0'))||x2c(right(d2x(h),8,'0')))
end
else if mode='d' then do
  w=x2d(c2x(substr(raw,1,4))); h=x2d(c2x(substr(raw,5,4)))
  rb=(w+7)%8
  inpos=9; inlen=length(raw); x=0
  do k=1 to 4
    if inpos<=inlen then ch=c2d(substr(raw,inpos,1))
    else ch=255
    inpos+=1; x=x*256+ch
  end
  img=.mutablebuffer~new('P4'||'0a'x||w h||'0a'x)
end
else exit 2

/* ---- state ---- */
NI=5
PP.=32768; NN.=0; lim.1=60; lim.2=255; lim.3=255; lim.4=255; lim.5=255
W.=0.3; A1.=0; TP.=32768; TN.=0
x1=0; x2=4294967295
pad=copies('0',8); blank=copies('0',w+16)
r1=blank; r2=blank; r3=blank; r4=blank; tprev=0; nbits=0
tick=max(1,h%10)

do y=1 to h
  if mode='e' then do
    rowbytes=substr(raw,dpos+(y-1)*rb,rb)
    rowbits=left(x2b(c2x(rowbytes)),w)
    same=(pad||rowbits||pad==r1)
    tbit=same
  end
  /* -- row flag: same as the row above? -- */
  p=TP.tprev%16
  if p<1 then p=1
  if p>4095 then p=4095
  call bi_code
  if tbit then TP.tprev=TP.tprev+(65536-TP.tprev)%(TN.tprev+1.5)
  else TP.tprev=TP.tprev-TP.tprev%(TN.tprev+1.5)
  if TN.tprev<255 then TN.tprev=TN.tprev+1
  tprev=tbit
  if tbit then do
    cur=r1
  end
  else do
    cur=pad
    do px=9 to w+8
      /* -- the punters read the neighbourhood -- */
      k.1=substr(r1,px-1,3)||right(cur,1)
      k.2=substr(r2,px-1,3)||substr(r1,px-2,5)||right(cur,2)
      k.3=substr(r2,px-2,5)||substr(r1,px-3,7)||right(cur,4)
      k.4=substr(r1,px-6,13)||right(cur,6)
      k.5=substr(r4,px-2,5)||substr(r3,px-3,7)||substr(r2,px-4,9)||substr(r1,px-4,9)||right(cur,6)
      ws=k.1
      dot=0
      do j=1 to NI
        key=k.j
        pidx=PP.j.key%16
        t.j=st.pidx
        dot=dot+W.ws.j*t.j
      end
      xi=trunc(dot)
      if xi>2047 then xi=2047
      if xi<-2047 then xi=-2047
      pm=sq.xi
      /* -- steward on the JBIG context -- */
      s=xi+2048; alo=s%128; aw=s//128; ahi=alo+1; ak=k.2
      q=((ai.alo+A1.ak.alo)*(128-aw)+(ai.ahi+A1.ak.ahi)*aw)%2048
      p=(pm+3*q)%4
      if p<1 then p=1
      if p>4095 then p=4095
      if mode='e' then tbit=substr(rowbits,px-8,1)
      call bi_code
      bit=tbit
      /* -- pay out -- */
      nbits+=1
      eta=eta0*(1+60000/(nbits+20000))/2
      err=bit-pm/4096
      do j=1 to NI
        W.ws.j=W.ws.j+eta*err*t.j/256
      end
      g=bit*65536
      A1.ak.alo=A1.ak.alo+(g-(ai.alo+A1.ak.alo))%64
      A1.ak.ahi=A1.ak.ahi+(g-(ai.ahi+A1.ak.ahi))%64
      do j=1 to NI
        key=k.j
        p16=PP.j.key; c=NN.j.key
        if bit then p16=p16+(65536-p16)%(c+1.5)
        else p16=p16-p16%(c+1.5)
        if p16<32 then p16=32
        if p16>65504 then p16=65504
        PP.j.key=p16
        if c<lim.j then NN.j.key=c+1
      end
      cur=cur||bit
    end
    cur=cur||pad
  end
  r4=r3; r3=r2; r2=r1; r1=cur
  if mode='d' then do
    bits=substr(cur,9,w)
    bits=left(bits,rb*8,'0')
    img~append(x2c(b2x(bits)))
  end
  if y//tick=0 then log~log(.Log~INFO, 'bookie_img' mode 'row' y'/'h)
end

if mode='e' then do
  out~append(d2c(x1%16777216))
  outs=out~string
end
else outs=img~string
call stream outfile,'c','open write replace'
call charout outfile,outs
call stream outfile,'c','close'
say 'bookie_img' mode w'x'h '->' length(outs) 'bytes'
exit 0

/* ---- shared coder step: codes tbit (encode) or sets tbit (decode) at P(1)=p/4096.
   Internal routine without PROCEDURE: uses caller's x1 x2 x out raw inpos inlen. */
bi_code:
  xmid=x1+((x2-x1)%4096)*p
  if mode='e' then do
    if tbit then x2=xmid
    else x1=xmid+1
  end
  else do
    if x<=xmid then do
      tbit=1; x2=xmid
    end
    else do
      tbit=0; x1=xmid+1
    end
  end
  do while x1%16777216=x2%16777216
    if mode='e' then out~append(d2c(x2%16777216))
    x1=(x1//16777216)*256
    x2=(x2//16777216)*256+255
    if mode='d' then do
      if inpos<=inlen then ch=c2d(substr(raw,inpos,1))
      else ch=255
      inpos+=1; x=(x//16777216)*256+ch
    end
  end
  return

bi_exp: procedure
  use arg a
  numeric digits 20
  neg=(a<0); a=abs(a)
  s=1; term=1
  do k=1 to 80
    term=term*a/k; s=s+term
    if term<1e-18 then leave
  end
  if neg then return 1/s
  return s

::requires "BookieLog.cls"
