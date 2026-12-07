/* Caption-guided private acoustic training; no supplied caption is treated
   as an independently verified reference. Normalization is frozen before test. */
::class SpearCaption public
::method stamp class
  use strict arg s
  numeric digits 15
  s=changestr(',',s,'.')
  parts=s~makeArray(':')
  if parts~items<2 | parts~items>3 then raise syntax 93.900 array('Invalid WebVTT stamp')
  value=0
  do a over parts
    if \datatype(a,'N') then raise syntax 93.900 array('Invalid WebVTT digits')
    value=value*60+a
  end
  return trunc(value*1000)
::method read class
  use strict arg path
  f=.stream~new(path)
  if f~open('READ')\=='READY:' then raise syntax 93.900 array('Cannot read captions')
  out=.array~new; current=.nil
  do while f~lines>0
    line=strip(f~linein)
    if pos('-->',line)>0 then do
      parse var line a '-->' b
      t=self~stamp(strip(a)); finish=self~stamp(word(strip(b),1))
      if finish<=t then raise syntax 93.900 array('Invalid cue interval')
      if out~items>0 then if t<=out[out~items]['START'] then raise syntax 93.900 array('Unordered cues')
      current=.directory~new; current['START']=t; current['END']=finish; current['RAW']=''
      out~append(current)
    end
    else if line=='' then current=.nil
    else if current\==.nil then current['RAW']=strip(current['RAW'] line)
  end
  f~close
  if out~items=0 then raise syntax 93.900 array('No captions')
  return out
::method normalize class
  use strict arg s
  s=s~lower
  s=changestr('C3AD'x,s,'i')
  s=changestr('E28099'x,s,"'")
  /* Remove formatting tags and bracketed annotations rather than speaking them. */
  clean=''; tag=.false; bracket=.false
  do i=1 to length(s)
    c=substr(s,i,1)
    if c=='<' then tag=.true
    if c=='[' then bracket=.true
    if tag | bracket then do
      if c=='>' then tag=.false
      if c==']' then bracket=.false
      iterate
    end
    /* Comma strictly between digits is a grouping delimiter. */
    if c==',' & i>1 & i<length(s) then do
      if verify(substr(s,i-1,1),'0123456789')=0 & verify(substr(s,i+1,1),'0123456789')=0 then iterate
    end
    if verify(c,"abcdefghijklmnopqrstuvwxyz0123456789'")=0 then clean=clean||c
    else clean=clean||' '
  end
  resultText=''
  do i=1 to words(clean)
    w=strip(word(clean,i),'B',"'")
    if w=='' then iterate
    if verify(w,'0123456789')=0 & length(w)<=6 then do
      if w>=1000 & w<=1999 & length(w)=4 then do
        leftPart=w%100; rightPart=w//100
        w=self~number(leftPart)
        if rightPart=0 then w=w 'hundred'
        else if rightPart<10 then w=w 'oh' self~number(rightPart)
        else w=w self~number(rightPart)
      end
      else w=self~number(w)
    end
    resultText=strip(resultText w)
  end
  return resultText
::method number class
  use strict arg n
  ones='zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen'
  tens='zero ten twenty thirty forty fifty sixty seventy eighty ninety'
  if n<20 then return word(ones,n+1)
  if n<100 then do
    a=word(tens,n%10+1)
    if n//10>0 then a=a self~number(n//10)
    return a
  end
  if n<1000 then do
    a=self~number(n%100) 'hundred'
    if n//100>0 then a=a self~number(n//100)
    return a
  end
  a=self~number(n%1000) 'thousand'
  if n//1000>0 then a=a self~number(n//1000)
  return a
::method dictionary class
  use strict arg path, needed
  f=.stream~new(path)
  if f~open('READ')\=='READY:' then raise syntax 93.900 array('Cannot read pronunciation dictionary')
  out=.directory~new
  do while f~lines>0
    line=strip(f~linein); parse var line w phones
    if w=='' | phones=='' then iterate
    if needed~hasIndex(w) & \out~hasIndex(w) then out[w]=strip(phones)
  end
  f~close
  return out
::method annotate class
  use strict arg cues, dictPath
  needed=.directory~new
  do c over cues
    n=self~normalize(c['RAW']); c['NORM']=n
    do i=1 to words(n); needed[word(n,i)]=1; end
  end
  dict=self~dictionary(dictPath,needed)
  do c over cues
    ph=''; oov=0; n=c['NORM']
    do i=1 to words(n)
      w=word(n,i)
      if dict~hasIndex(w) then ph=strip(ph dict[w])
      else oov+=1
    end
    c['PHONES']=ph; c['OOV']=oov
  end
  return dict
::method groups class
  use strict arg cues, totalMs
  out=.array~new; group=.nil
  do i=1 to cues~items
    c=cues[i]; st=c['START']; en=min(totalMs,c['END'])
    if i<cues~items then en=min(totalMs,cues[i+1]['START'])
    if en<=st | c['OOV']>0 | c['PHONES']=='' then do
      group=.nil
      iterate
    end
    if en-st>12000 then do; group=.nil; iterate; end
    if group\==.nil then if en-group['START']>12000 | st-group['END']>50 | words(group['PHONES'] c['PHONES'])>400 then group=.nil
    if group==.nil then do
      group=.directory~new; group['START']=st; group['END']=en
      group['PHONES']=c['PHONES']; group['NORM']=c['NORM']; group['RAW']=c['RAW']; out~append(group)
    end
    else do
      group['END']=en; group['PHONES']=group['PHONES'] c['PHONES']
      group['NORM']=group['NORM'] c['NORM']; group['RAW']=group['RAW'] c['RAW']
    end
  end
  return out
::requires 'lib/acoustic.cls'
