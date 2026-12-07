/* The existing bounded media slice remains the byte reader; compose two
   slices for 120s contexts. No audio leaves the local workspace. */
::class SpearRollingAudio public
::method slice class
  use strict arg path,st,en
  numeric digits 20
  if \datatype(st,'W') | \datatype(en,'W') | st<0 | en<=st | en-st>120000 then raise syntax 93.900 array('Rolling context bounds')
  if en-st<=60000 then return .SpearAudio~slice(path,st,en)
  split=st+60000
  if en-split<25 then split=en-25
  return .SpearAudio~slice(path,st,split)||.SpearAudio~slice(path,split,en)

/* Context-boundary agreement, independent of words and captions.
   Paths contain {variant,parent,start,end} arrays, in source ms. */
::class SpearRollingSeam public
::method choose class
  use strict arg leftPath,leftFrom,rightPath,overlapStart,overlapEnd
  numeric digits 18
  if overlapEnd-overlapStart<1000 then raise syntax 93.900 array('Rolling overlap too small')
  middle=(overlapStart+overlapEnd)/2
  lo=middle-4000; hi=middle+4000
  index=.directory~new
  do j=2 to rightPath~items
    t=rightPath[j][3]
    if t>=lo-1000 & t<=hi+1000 then index[t]=j
  end
  best=1E30; chosen=.nil
  do i=max(2,leftFrom+1) to leftPath~items
    a=leftPath[i][3]
    if a<lo | a>hi then iterate
    do delta=-20 to 20 by 5
      b=a+delta
      if \index~hasIndex(b) then iterate
      j=index[b]
      if rightPath[j][4]<=a then iterate
      lmatch=(leftPath[i-1][2]==rightPath[j-1][2])
      rmatch=(leftPath[i][2]==rightPath[j][2])
      rank=3
      if lmatch & rmatch then do
        rank=1
        if delta=0 then rank=0
      end
      else if lmatch | rmatch then rank=2
      score=rank*100000+abs(a-middle)*2+abs(delta)
      if score<best then do; best=score; chosen=.array~of(i,j,a,b,rank); end
    end
  end
  if chosen\==.nil then return chosen
  /* Rare fallback: choose the closest pair of internal boundaries
     around the overlap midpoint. Never truncate an interval to <=0. */
  do i=max(2,leftFrom+1) to leftPath~items
    a=leftPath[i][3]
    if a<lo | a>hi then iterate
    do b over index~allIndexes~sort
      j=index[b]
      if abs(a-b)>600 | rightPath[j][4]<=a then iterate
      score=abs(a-b)*100+abs(a-middle)+abs(b-middle)
      if score<best then do; best=score; chosen=.array~of(i,j,a,b,4); end
    end
  end
  if chosen==.nil then raise syntax 93.900 array('No valid rolling seam')
  return chosen
::requires 'lib/temporal.cls'
