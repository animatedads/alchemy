/* bookmaker.rex -- Pattern SLAM "Bookmaker" front end, v0.1-dev1
   Pattern SLAM architecture: Tom Dyer (selector byte: Tom's idea).
   Written by Claude (Opus 5.5).

   Byte 1 of every .bkm file is the form book: which bookie ran the book.
     T  bookie.rex      text, source, JSON, XML -- any bytes
     B  bookie_img.rex  bilevel scans and documents (P4 PBM)
     P  bookie_pal.rex  palette images, <=64 colours, one image or a set (P6 PPM)
     S  stored          every bookie lost to the raw bytes
   The stewards read the entrant's header to pick the bookie; if the bookie
   cannot beat the raw bytes, the file is stored.

   usage:  rexx bookmaker.rex e out.bkm in1[,in2,...]
           rexx bookmaker.rex d in.bkm out                                     */
parse arg mode f1 f2
if f2='' then do
  say 'usage: rexx bookmaker.rex e out.bkm in1[,in2,...] | d in.bkm out'
  exit 2
end
parse source . . me
here=filespec('location',me)

if mode='e' then do
  outfile=f1; inlist=f2
  parse var inlist first ',' more
  head=charin(first,1,2); call stream first,'c','close'
  rawsize=0; rest=inlist
  do while rest<>''
    parse var rest f ',' rest
    rawsize+=chars(f)
    call stream f,'c','close'
  end
  tmp=outfile'.payload'
  strat='T'
  if head='P4' then strat='B'
  if head='P6' then strat='P'
  if more<>'' then do
    if strat<>'P' then do
      say 'a set is only supported for palette images (P6)'
      exit 2
    end
  end
  rc=bm_run(strat,'e',inlist,tmp)
  if rc<>0 then do
    if strat='P' then do
      /* too many colours for the palette bookie: the text bookie takes it */
      if more<>'' then exit 2
      strat='T'
      rc=bm_run(strat,'e',inlist,tmp)
    end
    if rc<>0 then do
      say 'bookie' strat 'failed, rc='rc
      exit 2
    end
  end
  payload=charin(tmp,1,chars(tmp)); call stream tmp,'c','close'
  call sysFileDelete tmp
  if length(payload)>=rawsize then do
    if more<>'' then exit 2
    strat='S'
    payload=charin(first,1,chars(first)); call stream first,'c','close'
  end
  call stream outfile,'c','open write replace'
  call charout outfile,strat||payload
  call stream outfile,'c','close'
  say 'bookmaker e: bookie' strat 'took the book,' rawsize '->' length(payload)+1 'bytes'
  exit 0
end

if mode='d' then do
  infile=f1; outfile=f2
  blob=charin(infile,1,chars(infile)); call stream infile,'c','close'
  strat=left(blob,1)
  if strat='S' then do
    call stream outfile,'c','open write replace'
    call charout outfile,substr(blob,2)
    call stream outfile,'c','close'
    say 'bookmaker d: stored ->' outfile
    exit 0
  end
  tmp=outfile'.payload'
  call stream tmp,'c','open write replace'
  call charout tmp,substr(blob,2)
  call stream tmp,'c','close'
  rc=bm_run(strat,'d',tmp,outfile)
  call sysFileDelete tmp
  if rc<>0 then do
    say 'bookie' strat 'failed to decode, rc='rc
    exit 2
  end
  say 'bookmaker d: bookie' strat '->' outfile
  exit 0
end
exit 2

bm_run: procedure expose here
  use arg strat, md, src, dst
  select
    when strat='T' then prog='bookie.rex'
    when strat='B' then prog='bookie_img.rex'
    when strat='P' then prog='bookie_pal.rex'
    otherwise return 9
  end
  address system 'rexx' here||prog md src dst '>/dev/null 2>&1'
  return rc
