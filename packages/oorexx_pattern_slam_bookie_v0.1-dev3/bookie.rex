/* bookie.rex -- Pattern SLAM "Bookmaker" coder, v0.1-dev3 (bounded memory: hashed buffer tables)
   Pattern SLAM architecture: Tom Dyer.  This variant written by Claude (Opus 5.5).
   Method lineage: PAQ / lpaq context mixing (Matt Mahoney), binary arithmetic coding.

   Punters (context models) bet on every bit; two bookies (logistic mixers with
   different selectors) weight them by track record; two stewards (APM/SSE stages)
   correct the odds; the arithmetic coder stores only the surprise.
   All arithmetic is Rexx decimal: encoder and decoder agree bit-for-bit anywhere.

   usage:  rexx bookie.rex e infile outfile [key=value ...]
           rexx bookie.rex d infile outfile [key=value ...]
   Options must match between encode and decode (experiment switches only).   */
numeric digits 20
parse arg mode infile outfile opts
if outfile='' then do
  say 'usage: rexx bookie.rex e|d infile outfile [key=value ...]'
  exit 2
end
log=bookieLogger('bookie')   /* progress through oorexx_logging (BookieLog.cls) */
/* defaults = the qualified configuration */
/* a .Directory, not a stem: stem tails would substitute live variables (eta, mlen) */
opt=.directory~new
opt['ETA']=0.015; opt['APM']=1; opt['MIX2']=1; opt['LIM']=255; opt['MLEN']=1; opt['CTX2']=1; opt['DECAY']=1
opt['STRUCT']=1; opt['HASH']=20   /* log2 slots per punter table; 0 = unbounded exact stems (dev2) */
do while opts<>''
  parse var opts kv opts
  parse var kv k '=' v
  opt[upper(k)]=v
end
oEta=opt['ETA']; oApm=opt['APM']; oMix2=opt['MIX2']; oLim=opt['LIM']
oMlen=opt['MLEN']; oCtx2=opt['CTX2']; oDecay=opt['DECAY']; oStruct=opt['STRUCT']; oHash=opt['HASH']

/* ---- tables: squash (logistic) and stretch (logit), 12-bit probability ---- */
sq.=0; st.=0
do x=-2047 to 2047
  v=trunc(4096/(1+bk_exp(-x/256)))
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
do k=0 to 9
  pw.k=2**k
end
/* APM initial curve: 33 buckets across stretch(-2048..2048), 16-bit */
do j=0 to 32
  x=(j-16)*128
  if x>2047 then x=2047
  if x<-2047 then x=-2047
  ai.j=sq.x*16
end

/* ---- input ---- */
raw=charin(infile,1,chars(infile)); call stream infile,'c','close'
if mode='e' then do
  n=length(raw); src=raw
  out=.mutablebuffer~new(x2c(right(d2x(n),8,'0')))
end
else if mode='d' then do
  n=x2d(c2x(left(raw,4))); src=.mutablebuffer~new
  inpos=5; inlen=length(raw)
  x=0
  do k=1 to 4
    if inpos<=inlen then ch=c2d(substr(raw,inpos,1))
    else ch=255
    inpos+=1; x=x*256+ch
  end
end
else exit 2

/* ---- punters ---- */
NC=8
if oCtx2 then NC=11        /* + order-5, word bigram, statement shape */
do j=1 to NC
  lim.j=oLim
end
lim.1=60; lim.2=120           /* low orders stay a little more adaptive */
sbase=NC
if oStruct then do            /* + path punter, key punter (JSON/XML structure) */
  NC=NC+2
  lim.[sbase+1]=oLim; lim.[sbase+2]=oLim
end
jm=NC+1                       /* input: match punter */
NI=NC+1
je=NC+2                       /* input: closing-tag clerk */
if oStruct then NI=NC+2
EP.=49152; EN.=0              /* clerk: P(expected bit right) by position */
stk=.array~new; tagMode=0; tagName=''; closing=0; prevch=''
inStr=0; esc=0; strBuf=''; lastStr=''; sawStr=0; jkey=''
expStr=''; expPos=0; attrBuf=''; aq=''

/* punter tables: one number per slot = check*2**24 + count*2**16 + p16.
   Hashed punters use 2**oHash slots each; the check byte detects a collision
   and the slot starts afresh. Orders 0 and 1 stay exact (small). */
S.=32768
if oHash>0 then do
  /* hashed punters: one MutableBuffer of 4-byte records each, updated in place
     (2**20 slots = 4 MB per punter); a stem entry costs ~300+ bytes, a record 4 */
  SIZE=2**oHash; hx=2
  do j=hx+1 to NC
    TBL.j=.mutablebuffer~new(copies('00'x,4*SIZE))
  end
end
else do
  SIZE=0; hx=NC
end
W.=0.3; V.=0.3                /* bookie 1 and bookie 2 weights */
MP.=49152; MN.=0              /* match punter: P(expected bit right) by length */
/* bounded tables in MutableBuffers (4-byte records, updated in place), so the
   live object count stays small and constant whatever the file size:
   match table 2**18 slots (1 MB), order-1 punter 64K records (256 KB),
   order-1 APM 64K x 33 records (8.4 MB, deltas stored +2**31) */
MTB=.mutablebuffer~new(copies('00'x,4*262144))
O1B=.mutablebuffer~new(copies('00008000'x,65536))
A2B=.mutablebuffer~new(copies('80000000'x,65536*33))
A1.=0                         /* order-0 APM deltas (small, stem) */
kind.='S'                     /* S exact stem, O order-1 buffer, H hashed buffer */
if oHash>0 then do j=2 to NC
  if j=2 then kind.j='O'
  else kind.j='H'
end
x1=0; x2=4294967295
recent=copies('00'x,8); curw=''; prevw=''; prev2w=''; curLine=''; prevLine=''
indent=0; firstw=''; inLead=1
mptr=0; mlen=0
wordchars='abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.!?'
tick=max(1,n%10); nbits=0; eta=oEta

do i=1 to n
  /* -- context keys for this byte -- */
  col=length(curLine)
  ck.1=''
  ck.2=right(recent,1)
  ck.3=right(recent,2)
  ck.4=right(recent,3)
  ck.5=right(recent,4)
  ck.6=right(recent,6)
  ck.7=right(prevw,10)'|'right(curw,12)
  ck.8=substr(prevLine,col+1,1)'|'right(recent,1)'|'min(col,12)
  if oCtx2 then do
    ck.9=right(recent,5)
    ck.10=right(prev2w,8)'|'right(prevw,8)'|'right(curw,8)
    ck.11=indent'|'left(firstw,10)'|'right(recent,1)
  end
  if oStruct then do
    depth=stk~items; top=''; par=''
    if depth>0 then top=stk[depth]
    if depth>1 then par=stk[depth-1]
    ck.[sbase+1]=par'/'top'|'jkey'|'right(recent,2)
    ck.[sbase+2]=top'|'jkey'|'right(recent,4)
    if expPos>0 then eexp=c2d(substr(expStr,expPos,1))
    else eexp=-1
    eb=min(expPos,15)
  end
  else eexp=-1
  c1=right(recent,1)
  if oHash>0 then do j=hx+1 to NC
    hb.j=bk_hash(ck.j,j)
  end

  if mlen>0 then mexp=c2d(src~substr(mptr,1))
  else mexp=-1
  if oMlen then mb=min(mlen,31)
  else mb=min(mlen,15)

  /* weight set for bookie 1: how many order contexts have form, and match state */
  hits=0
  do j=2 to 6
    if kind.j='S' then do
      k0='1|'ck.j; v=S.j.k0; cb=0
    end
    else if kind.j='O' then do
      v=c2d(O1B~substr((c2d(ck.2)*256+1)*4+1,4)); cb=0
    end
    else do
      idx=((hb.j+40503)*2654435761)//4294967291
      k0=(idx//SIZE)*4+1; v=c2d(TBL.j~substr(k0,4)); cb=(idx%SIZE)//255+1
    end
    if v%16777216=cb then do
      if (v%65536)//256>0 then hits+=1
    end
  end
  if mlen=0 then wset=hits
  else if mlen<16 then wset=hits+6
  else wset=hits+12

  if mode='e' then cv=c2d(src~substr(i,1))
  c0=1
  do b=1 to 8
    /* -- the punters place their bets -- */
    dot=0; dot2=0
    do j=1 to NC
      if kind.j='S' then do
        key=c0'|'ck.j; ckb.j=0
        v=S.j.key
      end
      else if kind.j='O' then do
        key=(c2d(ck.2)*256+c0)*4+1; ckb.j=0
        v=c2d(O1B~substr(key,4))
      end
      else do
        idx=((hb.j+c0*40503)*2654435761)//4294967291
        key=(idx//SIZE)*4+1; ckb.j=(idx%SIZE)//255+1
        v=c2d(TBL.j~substr(key,4))
      end
      kk.j=key; keep.j=1
      if v%16777216<>ckb.j then do
        /* collision: an established slot keeps its place, the newcomer bets evens */
        if (v%65536)//256>=3 then keep.j=0
        v=ckb.j*16777216+32768
      end
      vv.j=v
      pidx=(v//65536)%16
      t.j=st.pidx
      dot=dot+W.wset.j*t.j
      if oMix2 then dot2=dot2+V.c0.j*t.j
    end
    j=jm
    t.j=0; mbit=-1
    if mexp>=0 then do
      if (256+mexp)%pw.[9-b]=c0 then do
        mbit=(mexp%pw.[8-b])//2
        pidx=MP.mb%16
        if mbit=1 then t.j=st.pidx
        else t.j=-st.pidx
      end
    end
    dot=dot+W.wset.j*t.j
    if oMix2 then dot2=dot2+V.c0.j*t.j
    ebit=-1
    if oStruct then do
      /* closing-tag clerk: knows the element stack */
      t.je=0
      if eexp>=0 then do
        if (256+eexp)%pw.[9-b]=c0 then do
          ebit=(eexp%pw.[8-b])//2
          pidx=EP.eb%16
          if ebit=1 then t.je=st.pidx
          else t.je=-st.pidx
        end
      end
      dot=dot+W.wset.je*t.je
      if oMix2 then dot2=dot2+V.c0.je*t.je
    end
    if oMix2 then do
      xa=trunc(dot); xb=trunc(dot2)
      if xa>2047 then xa=2047
      if xa<-2047 then xa=-2047
      if xb>2047 then xb=2047
      if xb<-2047 then xb=-2047
      pa=sq.xa; pb=sq.xb
      xi=(xa+xb)%2
    end
    else do
      xi=trunc(dot)
      if xi>2047 then xi=2047
      if xi<-2047 then xi=-2047
    end
    p=sq.xi

    /* -- the stewards adjust the odds (APM / SSE) -- */
    if oApm then do
      s=xi+2048
      alo=s%128; aw=s//128; ahi=alo+1
      q1=((ai.alo+A1.c0.alo)*(128-aw)+(ai.ahi+A1.c0.ahi)*aw)%2048
      ak=((c2d(c1)*256+c0)*33+alo)*4+1
      a2lo=c2d(A2B~substr(ak,4))-2147483648; a2hi=c2d(A2B~substr(ak+4,4))-2147483648
      q2=((ai.alo+a2lo)*(128-aw)+(ai.ahi+a2hi)*aw)%2048
      pf=(2*p+q1+q2*5)%8
      if pf<1 then pf=1
      if pf>4095 then pf=4095
    end
    else pf=p

    /* -- settle the bet with the arithmetic coder -- */
    xmid=x1+((x2-x1)%4096)*pf
    if mode='e' then do
      bit=(cv%pw.[8-b])//2
      if bit=1 then x2=xmid
      else x1=xmid+1
    end
    else do
      if x<=xmid then do
        bit=1; x2=xmid
      end
      else do
        bit=0; x1=xmid+1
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

    /* -- pay out: bookies reweight, stewards and punters learn -- */
    nbits+=1
    if oDecay then eta=oEta*(1+60000/(nbits+20000))/2
    if oMix2 then do
      err=bit-pa/4096; err2=bit-pb/4096
      do j=1 to NI
        W.wset.j=W.wset.j+eta*err*t.j/256
        V.c0.j=V.c0.j+eta*err2*t.j/256
      end
    end
    else do
      err=bit-p/4096
      do j=1 to NI
        W.wset.j=W.wset.j+eta*err*t.j/256
      end
    end
    if oApm then do
      g=bit*65536
      A1.c0.alo=A1.c0.alo+(g-(ai.alo+A1.c0.alo))%64
      A1.c0.ahi=A1.c0.ahi+(g-(ai.ahi+A1.c0.ahi))%64
      a2lo=a2lo+(g-(ai.alo+a2lo))%64; a2hi=a2hi+(g-(ai.ahi+a2hi))%64
      A2B~overlay(d2c(a2lo+2147483648,4)||d2c(a2hi+2147483648,4),ak)
    end
    do j=1 to NC
      v=vv.j; p16=v//65536; c=(v%65536)//256
      if bit=1 then p16=p16+(65536-p16)%(c+1.5)
      else p16=p16-p16%(c+1.5)
      if p16<32 then p16=32
      if p16>65504 then p16=65504
      if c<lim.j then c=c+1
      if keep.j then do
        key=kk.j
        if kind.j='S' then S.j.key=c*65536+p16
        else if kind.j='O' then O1B~overlay(d2c(c*65536+p16,4),key)
        else TBL.j~overlay(d2c(ckb.j*16777216+c*65536+p16,4),key)
      end
    end
    if mbit>=0 then do
      q=MP.mb
      if mbit=bit then q=q+(65536-q)%(MN.mb+1.5)
      else q=q-q%(MN.mb+1.5)
      if q<32 then q=32
      if q>65504 then q=65504
      MP.mb=q
      if MN.mb<255 then MN.mb=MN.mb+1
    end
    else mexp=-1
    if ebit>=0 then do
      q=EP.eb
      if ebit=bit then q=q+(65536-q)%(EN.eb+1.5)
      else q=q-q%(EN.eb+1.5)
      if q<32 then q=32
      if q>65504 then q=65504
      EP.eb=q
      if EN.eb<255 then EN.eb=EN.eb+1
    end
    else eexp=-1
    c0=c0*2+bit
  end

  /* -- byte complete: update histories -- */
  cv=c0-256; ch=d2c(cv)
  if mode='d' then src~append(ch)
  if mlen>0 then do
    if mexp=cv then do
      mlen+=1; mptr+=1
    end
    else mlen=0
  end
  recent=right(recent||ch,8)
  if i>=5 then do
    mkey=right(recent,5)
    mslot=((c2d(left(mkey,4))*2654435761+c2d(right(mkey,1))*40503)//4294967291)//262144*4+1
    if mlen=0 then do
      cand=c2d(MTB~substr(mslot,4))
      mhit=0
      if cand>5 then do
        if src~substr(cand-5,5)==mkey then mhit=1     /* hashed: verify the 5 bytes */
      end
      if mhit then do
        mptr=cand; mlen=1
        if oMlen then do
          /* measure how long the match really is (5 bytes are certain) */
          mlen=5
          do while mlen<32
            if mptr-1-mlen<1 then leave
            if src~substr(mptr-1-mlen,1)<>src~substr(i-mlen,1) then leave
            mlen+=1
          end
        end
      end
    end
    MTB~overlay(d2c(i+1,4),mslot)
  end
  if verify(ch,wordchars)=0 then curw=curw||ch
  else do
    if curw<>'' then do
      prev2w=prevw; prevw=curw
      if firstw='' then firstw=curw
    end
    curw=''
  end
  if ch='0a'x then do
    prevLine=curLine; curLine=''; indent=0; firstw=''; inLead=1
  end
  else do
    curLine=curLine||ch
    if inLead then do
      if ch=' ' then indent+=1
      else inLead=0
    end
  end
  if oStruct then do
    /* -- clerk's expectation moves on, or is dropped -- */
    if expPos>0 then do
      if substr(expStr,expPos,1)==ch then do
        expPos+=1
        if expPos>length(expStr) then expPos=0
      end
      else expPos=0
    end
    /* -- XML: element stack -- */
    if tagMode=1 then do
      if ch='/' then do
        if tagName='' then do
          closing=1
          if stk~items>0 then do
            expStr=stk[stk~items]'>'; expPos=1
          end
        end
        else do
          /* <name/> : push now, the '/>' pops it */
          if verify(left(tagName,1),'?!')>0 then stk~append(tagName)
          tagMode=2
        end
      end
      else if verify(ch,' >'||'090a0d'x,'M')>0 then do
        if closing then do
          if stk~items>0 then stk~delete(stk~items)
        end
        else if tagName<>'' then do
          if verify(left(tagName,1),'?!')>0 then stk~append(tagName)
        end
        tagMode=2
        if ch='>' then tagMode=0
      end
      else if length(tagName)<24 then tagName=tagName||ch
    end
    else if tagMode=2 then do
      /* inside a tag: the attribute name is the key */
      if aq<>'' then do
        if ch==aq then aq=''
      end
      else if ch='"' | ch="'" then aq=ch
      else if ch='=' then jkey=attrBuf
      else if verify(ch,' /'||'090a0d'x)=0 then attrBuf=''
      else if ch<>'>' then do
        if length(attrBuf)<24 then attrBuf=attrBuf||ch
      end
      if aq='' & ch='>' then do
        jkey=''
        if prevch='/' then do
          if closing=0 then do
            if tagName<>'' then do
              if stk~items>0 then stk~delete(stk~items)
            end
          end
        end
        tagMode=0
      end
    end
    else if inStr then do
      /* -- JSON: string body -- */
      if esc then esc=0
      else if ch='\' then esc=1
      else if ch='"' then do
        inStr=0; lastStr=strBuf; sawStr=1
      end
      else if length(strBuf)<24 then strBuf=strBuf||ch
    end
    else do
      select
        when ch='<' then do
          tagMode=1; tagName=''; closing=0; attrBuf=''; aq=''
        end
        when ch='"' then do
          inStr=1; strBuf=''
        end
        when ch=':' then do
          if sawStr then jkey=lastStr
          sawStr=0
        end
        when ch='{' then do
          stk~append(jkey); sawStr=0
        end
        when ch='[' then do
          stk~append(jkey'[]'); sawStr=0
        end
        when ch='}' | ch=']' then do
          if stk~items>0 then stk~delete(stk~items)
          sawStr=0
        end
        when verify(ch,' '||'090a0d'x)=0 then nop
        otherwise sawStr=0
      end
    end
    prevch=ch
  end
  if i//tick=0 then log~log(.Log~INFO, 'bookie' mode i'/'n)
end

if mode='e' then do
  out~append(d2c(x1%16777216))
  result_bytes=out~string
end
else result_bytes=src~string
call stream outfile,'c','open write replace'
call charout outfile,result_bytes
call stream outfile,'c','close'
say 'bookie' mode n 'bytes ->' length(result_bytes) 'bytes'
exit 0

bk_hash: procedure
  /* context string -> 32-bit hash, 4 bytes at a time; Rexx decimal, deterministic */
  use arg s, salt
  h=length(s)*7919+salt*104729
  do k=1 to length(s) by 4
    h=(h*16777619+c2d(substr(s,k,4)))//4294967291
  end
  /* final avalanche: a multiply modulo the prime spreads high bits into the low
     bits that pick the slot (without it, short contexts lost their first byte) */
  return (h*2246822519)//4294967291

bk_exp: procedure
  /* e**a by series; Rexx decimal, deterministic */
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
