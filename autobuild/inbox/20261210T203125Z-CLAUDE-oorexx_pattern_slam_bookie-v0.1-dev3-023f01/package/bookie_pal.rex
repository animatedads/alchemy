/* bookie_pal.rex -- Pattern SLAM "Bookmaker" for palette images (<=64 colours)
   v0.1-dev2 (colour-invariant edge punters).  Pattern SLAM architecture: Tom Dyer.  Written by Claude (Opus 5.5).
   Method lineage: JBIG-style template context modelling, PAQ/lpaq context mixing,
   binary arithmetic coding.

   Each pixel is a short series of bets: same colour as the left neighbour?
   if not, same as the one above? if not, which palette entry (bitwise)?
   Punters are templates over colour indices (4, 10, 16, 19 and 36 pixels; the
   36-pixel glyph memory remembers every shape seen, in any colour context).
   A row flag covers rows identical to the one above. Rexx decimal throughout.

   usage:  rexx bookie_pal.rex e in.ppm[,in2.ppm,...] out.bkp   (P6 PPM, maxval 255)
           rexx bookie_pal.rex d in.bkp out.ppm      (a set writes out.ppm.1, .2 ...)
                                            */
numeric digits 20
parse arg mode infile outfile
if outfile='' then do
  say 'usage: rexx bookie_pal.rex e|d infile outfile'
  exit 2
end
log=bookieLogger('bookie_pal')   /* progress through oorexx_logging (BookieLog.cls) */
eta0=0.02
alpha='abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+-'

/* ---- tables ---- */
sq.=0; st.=0
do x=-2047 to 2047
  v=trunc(4096/(1+bp_exp(-x/256)))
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
do k=0 to 7
  pw.k=2**k
end

/* ---- input: one image, or a set (comma-separated list) sharing one model ---- */
if mode='e' then do
  files=infile; nimg=0
  cmap.=''; ncol=0; palette=''; rows.=''
  do while files<>''
    parse var files f ',' files
    nimg+=1; m=nimg
    raw=charin(f,1,chars(f)); call stream f,'c','close'
    hp=1; tok.=''
    do t=1 to 4
      do forever
        c=substr(raw,hp,1)
        if c='#' then do
          hp=pos('0a'x,raw,hp)+1
          iterate
        end
        if verify(c,' '||'090a0d'x)=0 then hp+=1
        else leave
      end
      e=verify(raw,' '||'090a0d'x,'M',hp)
      tok.t=substr(raw,hp,e-hp); hp=e
    end
    if tok.1<>'P6' | tok.4<>255 then do
      say 'need a P6 PPM with maxval 255:' f
      exit 2
    end
    iw.m=tok.2; ih.m=tok.3; dpos=hp+1
    /* palette in order of first appearance, shared by the set */
    do y=1 to ih.m
      rgb=substr(raw,dpos+(y-1)*iw.m*3,iw.m*3)
      r=.mutablebuffer~new
      do xx=0 to iw.m-1
        px3=substr(rgb,xx*3+1,3)
        if cmap.px3=='' then do
          ncol+=1
          if ncol>64 then do
            say 'more than 64 colours: not a palette image'
            exit 2
          end
          cmap.px3=substr(alpha,ncol,1); palette=palette||px3
        end
        r~append(cmap.px3)
      end
      rows.m.y=r~string
    end
  end
  if nimg>255 then exit 2
  out=.mutablebuffer~new(d2c(nimg))
  do m=1 to nimg
    out~append(x2c(right(d2x(iw.m),8,'0'))||x2c(right(d2x(ih.m),8,'0')))
  end
  out~append(d2c(ncol)||palette)
end
else if mode='d' then do
  raw=charin(infile,1,chars(infile)); call stream infile,'c','close'
  nimg=c2d(left(raw,1)); hp=2
  do m=1 to nimg
    iw.m=x2d(c2x(substr(raw,hp,4))); ih.m=x2d(c2x(substr(raw,hp+4,4))); hp+=8
  end
  ncol=c2d(substr(raw,hp,1)); palette=substr(raw,hp+1,ncol*3)
  do k=1 to ncol
    ic=substr(alpha,k,1); prgb.ic=substr(palette,(k-1)*3+1,3)
  end
  inpos=hp+1+ncol*3; inlen=length(raw); x=0
  do k=1 to 4
    if inpos<=inlen then ch=c2d(substr(raw,inpos,1))
    else ch=255
    inpos+=1; x=x*256+ch
  end
end
else exit 2
nb=1
do while 2**nb<ncol
  nb+=1
end

/* ---- state ---- */
NI=7
PP.=32768; NN.=0; lim.1=60; lim.2=255; lim.3=255; lim.4=255; lim.5=255; lim.6=255; lim.7=120
W.=0.3; A1.=0; TP.=32768; TN.=0
x1=0; x2=4294967295
padc=left(alpha,1); pad=copies(padc,8); tprev=0; nbits=0

do m=1 to nimg
 /* rows restart per image; every punter's memory carries across the set */
 w=iw.m; h=ih.m
 blank=copies(padc,w+16)
 r1=blank; r2=blank; r3=blank; r4=blank
 /* edge maps (colour-blind): e = differs from left, v = differs from above */
 eblank=copies('0',w+16); er1=eblank; er2=eblank; er3=eblank; vr1=eblank
 tick=max(1,h%10)
 if mode='d' then img=.mutablebuffer~new('P6'||'0a'x||w h||'0a'x||'255'||'0a'x)

do y=1 to h
  if mode='e' then do
    rowidx=rows.m.y
    tbit=(pad||rowidx||pad==r1)
  end
  /* -- row flag -- */
  p=TP.tprev%16
  if p<1 then p=1
  if p>4095 then p=4095
  call bp_code
  if tbit then TP.tprev=TP.tprev+(65536-TP.tprev)%(TN.tprev+1.5)
  else TP.tprev=TP.tprev-TP.tprev%(TN.tprev+1.5)
  if TN.tprev<255 then TN.tprev=TN.tprev+1
  tprev=tbit
  if tbit then do
    cur=r1; ecur=er1; vcur=eblank
  end
  else do
    cur=pad; ecur=copies('0',8); vcur=ecur
    do px=9 to w+8
      k.1=substr(r1,px-1,3)||right(cur,1)
      k.2=substr(r2,px-1,3)||substr(r1,px-2,5)||right(cur,2)
      k.3=substr(r2,px-2,5)||substr(r1,px-3,7)||right(cur,4)
      k.4=substr(r1,px-6,13)||right(cur,6)
      k.5=substr(r4,px-2,5)||substr(r3,px-3,7)||substr(r2,px-4,9)||substr(r1,px-4,9)||right(cur,6)
      k.6=substr(er3,px-2,5)||substr(er2,px-3,7)||substr(er1,px-4,9)||right(ecur,4)||substr(vr1,px-2,5)||right(vcur,3)
      k.7=substr(er1,px-2,5)||substr(vr1,px-2,5)||right(ecur,2)||right(vcur,2)
      lc=right(cur,1); ac=substr(r1,px,1)
      if mode='e' then pc=substr(rowidx,px-8,1)
      /* bet 1: same as left? */
      dec='L'
      if mode='e' then tbit=(pc==lc)
      call bp_bet
      if tbit then pc=lc
      else do
        done=0
        if ac\==lc then do
          /* bet 2: same as above? (only when that is a different colour) */
          dec='A'
          if mode='e' then tbit=(pc==ac)
          call bp_bet
          if tbit then do
            pc=ac; done=1
          end
        end
        if done=0 then do
          /* bet 3: which colour, one bit at a time */
          if mode='e' then iv=pos(pc,alpha)-1
          part=1
          do b=nb-1 to 0 by -1
            dec='I'part
            if mode='e' then tbit=(iv%pw.b)//2
            call bp_bet
            part=part*2+tbit
          end
          pc=substr(alpha,part-pw.nb+1,1)
        end
      end
      cur=cur||pc
      ecur=ecur||(pc\==lc); vcur=vcur||(pc\==ac)
    end
    cur=cur||pad; ecur=ecur||copies('0',8); vcur=vcur||copies('0',8)
  end
  r4=r3; r3=r2; r2=r1; r1=cur
  er3=er2; er2=er1; er1=ecur; vr1=vcur
  if mode='d' then do
    do xx=9 to w+8
      ic=substr(cur,xx,1); img~append(prgb.ic)
    end
  end
  if y//tick=0 then log~log(.Log~INFO, 'bookie_pal' mode 'image' m 'row' y'/'h)
end
 if mode='d' then do
   /* a set decodes to outfile.1 outfile.2 ...; a single image to outfile */
   if nimg=1 then of=outfile
   else of=outfile'.'m
   call stream of,'c','open write replace'
   call charout of,img~string
   call stream of,'c','close'
   say 'bookie_pal d image' m w'x'h '->' of
 end
end

if mode='e' then do
  out~append(d2c(x1%16777216))
  outs=out~string
  call stream outfile,'c','open write replace'
  call charout outfile,outs
  call stream outfile,'c','close'
  say 'bookie_pal e' nimg 'image(s)' ncol 'colours ->' length(outs) 'bytes'
end
exit 0

/* ---- one bet: punters, bookie, steward, coder, pay-out. Decision id in dec.
   Internal routine without PROCEDURE (shares caller state). ---- */
bp_bet:
  ws=dec||k.1
  dot=0
  do j=1 to NI
    key=dec||k.j
    kq.j=key
    pidx=PP.j.key%16
    t.j=st.pidx
    dot=dot+W.ws.j*t.j
  end
  xi=trunc(dot)
  if xi>2047 then xi=2047
  if xi<-2047 then xi=-2047
  pm=sq.xi
  s=xi+2048; alo=s%128; aw=s//128; ahi=alo+1; ak=dec||k.2
  q=((ai.alo+A1.ak.alo)*(128-aw)+(ai.ahi+A1.ak.ahi)*aw)%2048
  p=(pm+3*q)%4
  if p<1 then p=1
  if p>4095 then p=4095
  call bp_code
  bit=tbit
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
    key=kq.j
    p16=PP.j.key; c=NN.j.key
    if bit then p16=p16+(65536-p16)%(c+1.5)
    else p16=p16-p16%(c+1.5)
    if p16<32 then p16=32
    if p16>65504 then p16=65504
    PP.j.key=p16
    if c<lim.j then NN.j.key=c+1
  end
  return

bp_code:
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

bp_exp: procedure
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
