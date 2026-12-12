/* Synthetic object seam, not an ASR or visual qualification. */
count=0
battle=.C~new('battle');betrothal=.C~new('betrothal');fake=.C~new('battle')
store=.Store~new(battle,betrothal)
p=.ConceptEmphasis~new(store,.array~of(.array~of(battle,'INFORMATION','qualify',.6),.array~of(betrothal,'INFORMATION','acknowledge',.3)))
a=.array~of(.array~of(0,400,1,'INFORMATION',battle,240))
turn=.Role~new('self')
do c over .array~of(battle,betrothal)
  a[1][5]=c
  o=.Obs~new(c);path=.Path~new(.Event~new(o))
  r=p~plan(path,a,turn)
  call check r~items=1
  call check r[1]['accentMs']=240
  ids=.identityTable~new;ids[c]=1;call check ids~hasIndex(r[1]['concept'])
  ids=.identityTable~new;ids[o]=1;call check ids~hasIndex(r[1]['observation'])
  if c==battle then call check r[1]['cue']=='qualify'
  else call check r[1]['cue']=='acknowledge'
end
do c over .array~of(.nil,fake)
  call check p~plan(.Path~new(.Event~new(.Obs~new(c))),a,turn)~items=0
end
a[1][5]=battle
path=.Path~new(.Event~new(.Obs~new(battle)))
call check p~plan(path,.array~of(.array~of(0,400,0,'INFORMATION',battle,240)),turn)~items=0
call check p~plan(path,.array~of(.array~of(0,400,1,'APOLOGY',battle,240)),turn)~items=0
do role over .array~of('other','silence','uncertain','partial')
  call check p~plan(path,a,.Role~new(role))~items=0
end
call check p~plan(path,a,.Role~new('overlap'))~items=1
call check p~plan(path,.array~of(.array~of(0,400,1,'INFORMATION',betrothal,240)),turn)~items=0
seg=.TestSegment~new(1)
a[1][4]=seg
r=p~plan(path,a,turn)
call check r~items=1
call check r[1]['segment']==seg
a[1][4]=.TestSegment~new(0)
call check p~plan(path,a,turn)~items=0
say 'PASS' count 'concept emphasis checks'
exit 0
check:
  use strict arg truth
  if \truth then raise syntax 88.900 array('Assertion' count+1)
  count+=1
  return
::requires 'EmphasisFold.cls'
::requires 'ConceptEmphasis.cls'
::class TestSegment
::attribute sealed get
::method init
  expose sealed
  use strict arg sealed
::method primaryPurpose
  return 'INFORMATION'
