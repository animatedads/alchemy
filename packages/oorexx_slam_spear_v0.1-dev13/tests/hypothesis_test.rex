numeric digits 18
n=0
pcmA=copies(copies('1027'x,2)||copies('F0D8'x,2),800)
pcmB=copies(copies('1027'x,16)||copies('F0D8'x,16),100)
pcm=pcmA||pcmB
obs=SpearRollingObserve(pcm,.array~of(.array~of('AA',0,200),.array~of('B',200,400)))
params=.array~new
do row over obs
  fitted=SpearTemporalFit(.array~of(row),1)[1]
  g=.array~new
  do j=1 to 3
    q=fitted[6][j]; g~append(.array~of(q[2],q[3]))
  end
  params~append(.array~of(row[1]||'.01',row[1],fitted[3],fitted[4],1,g))
end
plain=SpearTemporalDecode(pcm,params,3,1.5)
hyp=SpearTemporalHypotheses(pcm,params,3,1.5,2)
call check plain~items=hyp~items,'same path size'
do i=1 to plain~items
  do j=1 to 4
    if plain[i][j]\==hyp[i][j] then exit 1
  end
  alts=hyp[i][5]; call check alts~items=2,'both canonical alternatives retained'
  call check alts[1][8]=0 & alts[2][8]>=0,'deltas nonnegative and sorted'
  do a over alts
    if abs(a[3]+a[4]+a[5]+a[6]-a[7])>0.0001 then exit 1
    if a[10]=1 & (a[1]\==hyp[i][1] | a[2]\==hyp[i][2]) then exit 1
  end
  call check alts[1][10]+alts[2][10]=1,'one selected arc'
end
call check 1,'native path and score decomposition parity'
limited=SpearTemporalHypotheses(pcm,params,3,1.5,1)
call check limited~items=hyp~items,'bounded candidate export preserves path'
/* Identical acoustics, 1-tick duration, negative diagnostic event
   penalty: the repeat cost forces alternating labels. The selected
   path can fall outside the best local canonical alternative. */
tiny=SpearRollingObserve(pcmA,.array~of(.array~of('AA',0,5)))[1]
fit=SpearTemporalFit(.array~of(tiny),1)[1]
g=.array~new
do j=1 to 3
  q=fit[6][j]; g~append(.array~of(q[2],q[3]))
end
equal=.array~of(.array~of('AA.01','AA',1,4,1,g),.array~of('B.01','B',1,4,1,g))
outside=0
do seg over SpearTemporalHypotheses(pcmA,equal,1,-2,1)
  if seg[5]~items=2 then do
    if seg[5][1][9]\=1 | seg[5][2][9]\=2 | seg[5][2][10]\=1 then exit 1
    outside+=1
  end
end
call check outside>0,'selected path retained even outside local top K'
/* Ambiguous pair: these are synthetic costs, not measured posterior. */
arcs=.array~of(.array~of('T.01','T',2,0,0,1.5,3.5,0,1,1),.array~of('D.01','D',2.3,0,0,1.5,3.8,.3,2,0),.array~of('AA.01','AA',12,0,0,1.5,13.5,10,3,0))
support=.directory~new; support['D']=1; support['AA']=1; support['SIL']=1; support['B']=1
r=.SpearHypothesis~rank(arcs,support,0,1)
call check r[1][1][2]=='T' & r[1][3]=0,'zero predictor weight preserves local score ranking'
r=.SpearHypothesis~rank(arcs,support,1,1)
call check r[1][1][2]=='D' & r[1][4]=-.7,'predictor can resolve closely matched evidence'
call check r[3][1][2]=='AA' & r[3][4]=9,'strong acoustic disagreement stays expensive'
call check r~items=3,'prediction cannot insert unsupported candidates'
r=.SpearHypothesis~rank(arcs,support,100,.2)
call check r[1][1][2]=='T' & r[2][3]=.2,'cap constrains an overconfident predictor'
r=.SpearHypothesis~rank(arcs,.directory~new,1,1)
call check r[1][1][2]=='T' & r[2][3]=0,'no prediction is neutral'
sil=.array~of(.array~of('T.01','T',2,0,0,1.5,3.5,0,1,1),.array~of('SIL.01','SIL',2.1,0,0,1.5,3.6,.1,2,0))
r=.SpearHypothesis~rank(sil,support,1,1)
call check r[1][1][2]=='T' & r[2][3]=0,'language support never creates silence'
signal on syntax name badSupport
bad=.directory~new; bad['D']=1.1
r=.SpearHypothesis~rank(arcs,bad,1,1)
say 'FAIL invalid prediction accepted'; exit 1
badSupport:
signal off syntax
call check 1,'invalid predictor support rejected'
signal on syntax name badArc
r=.SpearHypothesis~rank(.array~of(arcs[1],arcs[1]),support,1,1)
say 'FAIL duplicate arc accepted'; exit 1
badArc:
signal off syntax
call check 1,'duplicate canonical arc fails closed'
say n 'hypothesis checks passed'
exit 0
check:
use arg ok,label
if \ok then do; say 'FAIL' label; exit 1; end
say 'PASS' label; n+=1
return
::requires 'lib/hypothesis.cls'
::requires 'speartemporal' LIBRARY
