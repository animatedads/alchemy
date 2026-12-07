/* Acoustic specialist emits timed phones without consulting words. */
::class SpearPhoneDecoder public
::method init
  expose parameters
  use strict arg model, parents=.nil
  parameters=.array~new
  do p over model~phones
    a=model~parameters(p); d=model~duration(p)
    if d==.nil then raise syntax 93.900 array('Missing phone duration:' p)
    if parents==.nil then parameters~append(.array~of(p,a[1],a[2],d[2],d[3]))
    else do
      if \parents~hasIndex(p) then raise syntax 93.900 array('Missing parent:' p)
      parameters~append(.array~of(p,a[1],a[2],d[2],d[3],parents[p]))
    end
  end
::method decode
  expose parameters
  use strict arg frames
  return SpearPhoneStream(frames,parameters)

::class SpearPhoneLexicon public
::method init
  expose entries
  use strict arg lexicon,counts
  entries=.array~new
  do w over lexicon~allIndexes~sort
    n=0
    if counts~hasIndex(w) then n=counts[w]
    entries~append(.array~of(w,lexicon[w]~copy,n))
  end
::method decode
  expose entries
  use strict arg phones
  return SpearPhoneWords(phones,entries)

::class SpearPhoneFile public
::method header class
  return 'chunk_start_ms'||'09'x||'chunk_end_ms'||'09'x||'start_ms'||'09'x||'end_ms'||'09'x||'phone'
::method read class
  use strict arg path,expectedMs
  numeric digits 18
  a=.SpearFields~readRows(path,self~header)
  if a[2]~items>0 | a[1]~items=0 then raise syntax 93.900 array('Invalid phonetic file')
  groups=.array~new; last=0; group=.nil
  inventory='AA AE AH AO AW AY B CH D DH EH ER EY F G HH IH IY JH K L M N NG OW OY P R S SH T TH UH UW V W Y Z ZH SIL'
  do r over a[1]
    st=r['start_ms']; en=r['end_ms']; cs=r['chunk_start_ms']; ce=r['chunk_end_ms']; ph=r['phone']
    if \datatype(st,'W') | \datatype(en,'W') | \datatype(cs,'W') | \datatype(ce,'W') then raise syntax 93.900 array('Invalid phonetic times')
    if st\=last | en<=st | st<cs | en>ce | ce>expectedMs | wordpos(ph,inventory)=0 then raise syntax 93.900 array('Invalid phone interval')
    if group==.nil then do
      if st\=cs then raise syntax 93.900 array('Chunk not contiguous')
      group=.array~of(cs,ce,.array~new)
      groups~append(group)
    end
    if group[1]\=cs | group[2]\=ce then raise syntax 93.900 array('Chunk boundary mismatch')
    if ph\=='SIL' then group[3]~append(ph)
    last=en
    if en=ce then group=.nil
  end
  if group\==.nil | last\=expectedMs then raise syntax 93.900 array('Incomplete phone stream')
  return groups
::requires 'lib/acoustic.cls'
::requires 'spearphonetic' LIBRARY
