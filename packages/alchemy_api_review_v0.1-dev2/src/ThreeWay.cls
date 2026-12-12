/* Architecture Tom Dyer. Review service ChatGPT. One batch per instance. */
::class ThreeWay public
::method init
  self~state='NEW 0 0 0 0 0 0 -'
::attribute state get
  expose phase expected unchanged shared lonly ronly conflicts last
  return phase expected unchanged shared lonly ronly conflicts last
::attribute state set
  expose phase expected unchanged shared lonly ronly conflicts last
  numeric digits 15
  use strict arg s
  if words(s)<>8 | space(s)\==s then raise syntax 93.900 array('REVIEW_FORMAT')
  parse var s mode size u both l r c key
  if wordpos(mode,'NEW OPEN DONE')=0 then raise syntax 93.900 array('REVIEW_MODE')
  do i=2 to 7
    n=word(s,i)
    if length(n)>9 | verify(n,'0123456789')>0 then raise syntax 93.900 array('REVIEW_COUNT')
    if (n+0)\==n then raise syntax 93.900 array('REVIEW_COUNT')
  end
  count=u+both+l+r+c
  if (mode=='NEW')<>(size=0) | count>size | (mode=='DONE' & count<>size) then raise syntax 93.900 array('REVIEW_SIZE')
  if (key=='-')<>(count=0) then raise syntax 93.900 array('REVIEW_KEY')
  if key\=='-' then do
    if length(key)>2048 | length(key)//2<>0 | verify(key,'0123456789ABCDEF')>0 then raise syntax 93.900 array('REVIEW_HEX')
    if \self~validPath(x2c(key)) then raise syntax 93.900 array('REVIEW_PATH')
  end
  parse var s phase expected unchanged shared lonly ronly conflicts last
::method effects
  use strict arg request
  return 'NONE'
::method validPath private
  use strict arg p
  if p=='' | length(p)>1024 | strip(p)\==p | pos('\',p)>0 then return 0
  q='/'p'/'
  if pos('//',q)>0 | pos('/./',q)>0 | pos('/../',q)>0 then return 0
  return verify(p,xrange('00'x,'1F'x)||'7F'x,'M')=0
::method digest private
  use strict arg d
  return d=='-' | (length(d)==64 & verify(d,'0123456789ABCDEF')=0)
::method handle
  expose phase expected unchanged shared lonly ronly conflicts last
  numeric digits 15
  use strict arg request, world
  count=unchanged+shared+lonly+ronly+conflicts
  totals=unchanged shared lonly ronly conflicts
  if request=='STATUS' then return phase count expected totals
  if phase=='DONE' then return 'CLOSED'
  parse var request verb a b c path
  if phase=='NEW' then do
    if verb\=='BEGIN' | request\==('BEGIN' a) | length(a)>9 | a=='' then return 'INVALID'
    if verify(a,'0123456789')>0 | left(a,1)=='0' then return 'INVALID'
    expected=a
    phase='OPEN'
    return 'OPEN' expected
  end
  if request=='END' then do
    if count<>expected then return 'INCOMPLETE' count expected
    phase='DONE'
    if conflicts>0 then return 'REVIEW' totals
    return 'COMPLETE' totals
  end
  if count>=expected then return 'FULL'
  if verb\=='FILE' | \self~validPath(path) then return 'INVALID'
  if request\==('FILE' a b c path) then return 'INVALID'
  if last\=='-' then if path<<=x2c(last) then return 'ORDER'
  a=translate(a)
  b=translate(b)
  c=translate(c)
  if \self~digest(a) | \self~digest(b) | \self~digest(c) | (a=='-' & b=='-' & c=='-') then return 'INVALID'
  last=c2x(path)
  select
    when a==b & b==c then do
      unchanged+=1
      return 'UNCHANGED'
    end
    when b==c then do
      shared+=1
      return 'SHARED'
    end
    when a==c then do
      lonly+=1
      return 'LEFT'
    end
    when a==b then do
      ronly+=1
      return 'RIGHT'
    end
    otherwise
      conflicts+=1
      return 'CONFLICT'
  end
