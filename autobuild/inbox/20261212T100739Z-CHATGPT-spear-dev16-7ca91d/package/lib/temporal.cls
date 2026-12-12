/* Typed temporal model store and validation. Model is acoustic only. */
::class SpearTemporalModel public
::method header class
  return space('variant parent intervals total_intervals duration_mean duration_variance frames onset_frames onset_mean onset_variance body_frames body_mean body_variance release_frames release_mean release_variance all_frames all_mean all_variance',1,'09'x)
::method load class
  use strict arg path,states
  numeric digits 18
  if states\=1 & states\=3 then raise syntax 93.900 array('Invalid temporal state count')
  a=.SpearFields~readRows(path,self~header)
  if a[2]~items>0 | a[1]~items=0 | a[1]~items>160 then raise syntax 93.900 array('Invalid temporal pack')
  params=.array~new; seen=.directory~new; totals=.directory~new; sums=.directory~new; inventory='AA AE AH AO AW AY B CH D DH EH ER EY F G HH IH IY JH K L M N NG OW OY P R S SH T TH UH UW V W Y Z ZH SIL'
  do r over a[1]
    id=r['variant']; ph=r['parent']
    if seen~hasIndex(id) | wordpos(ph,inventory)=0 | id=='' then raise syntax 93.900 array('Bad variant identity')
    seen[id]=1
    do k over .array~of('intervals','total_intervals','frames','onset_frames','body_frames','release_frames','all_frames')
      if \datatype(r[k],'W') | r[k]<0 then raise syntax 93.900 array('Invalid model count')
    end
    if r['intervals']<1 | r['total_intervals']<r['intervals'] | r['frames']<r['intervals'] then raise syntax 93.900 array('Invalid interval support')
    if r['onset_frames']+r['body_frames']+r['release_frames']\=r['frames'] | r['all_frames']\=r['frames'] then raise syntax 93.900 array('Inconsistent temporal moments')
    if \datatype(r['duration_mean'],'N') | \datatype(r['duration_variance'],'N') then raise syntax 93.900 array('Invalid duration')
    if r['duration_mean']<1 | r['duration_mean']>120 | r['duration_variance']<4 then raise syntax 93.900 array('Duration outside envelope')
    if \totals~hasIndex(ph) then do; totals[ph]=r['total_intervals']; sums[ph]=0; end
    if totals[ph]\=r['total_intervals'] then raise syntax 93.900 array('Parent total mismatch')
    sums[ph]+=r['intervals']
    gauss=.array~new
    do q over .array~of('onset','body','release','all')
      mu=.array~new; v=.array~new
      if words(r[q||'_mean'])\=28 | words(r[q||'_variance'])\=28 then raise syntax 93.900 array('Invalid temporal dimension')
      do i=1 to 28
        x=word(r[q||'_mean'],i); y=word(r[q||'_variance'],i)
        if \datatype(x,'N') | \datatype(y,'N') then raise syntax 93.900 array('Invalid temporal scalar')
        if abs(x)>1e9 | y>1e9 | y<0.08 | (i<=14 & y<0.5) then raise syntax 93.900 array('Invalid variance')
        mu~append(x); v~append(y)
      end
      gauss~append(.array~of(mu,v))
    end
    if states=1 then g=.array~of(gauss[4],gauss[4],gauss[4])
    else g=.array~of(gauss[1],gauss[2],gauss[3])
    params~append(.array~of(id,ph,r['duration_mean'],r['duration_variance'],r['intervals']/r['total_intervals'],g))
  end
  do ph over totals~allIndexes
    if totals[ph]\=sums[ph] then raise syntax 93.900 array('Incomplete parent support')
  end
  if totals~items<2 then raise syntax 93.900 array('Too few canonical labels')
  return params
::requires 'lib/phonetic.cls'
::requires 'speartemporal' LIBRARY
