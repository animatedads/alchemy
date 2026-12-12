/* Architecture: Tom Dyer. Engine: ChatGPT. Native concept-valued emphasis.
   No speech recognition, text classification, filesystem or clock here. */
::class ConceptEmphasis public
::method init
  expose store rules
  use strict arg store, supplied
  if \supplied~isA(.Array) then raise syntax 88.900 array('Rules must be an Array')
  if supplied~items>256 then raise syntax 88.900 array('Too many rules')
  rules=.array~new
  do r over supplied;rules~append(r~copy);end
  self~validateRules
::method validateRules private
  expose store rules
  seen=.identityTable~new
  do r over rules
    if \r~isA(.Array) then raise syntax 88.900 array('Rule must be an Array')
    if r~items<>4 then raise syntax 88.900 array('Rule width')
    c=r[1]
    if c==.nil then raise syntax 88.900 array('Rule lacks concept')
    if \sameObject(store~concept(c~id),c) then raise syntax 88.900 array('Noncanonical concept')
    if r[2]=='' | wordpos(r[3],'beat contrast qualify acknowledge')=0 then raise syntax 88.900 array('Invalid emphasis rule')
    if \r[4]~datatype('N') then raise syntax 88.900 array('Invalid gain')
    if r[4]<0 | r[4]>1 then raise syntax 88.900 array('Invalid gain')
    if \seen~hasIndex(c) then seen[c]=.set~new
    if seen[c]~hasItem(r[2]) then raise syntax 88.900 array('Ambiguous duplicate rule')
    seen[c]~put(r[2])
  end
::method plan
  expose store rules
  use strict arg path, authorisations, timeline
  words=path~words
  if words~items>10000 then raise syntax 88.900 array('Chunk too large')
  if words~items<>authorisations~items then raise syntax 88.900 array('Word decisions must align by occurrence')
  out=.array~new;last=0
  do i=1 to words~items
    e=words[i];a=authorisations[i];o=e~observation
    s=e~wordStartMs;z=e~endMs
    if \s~datatype('W') | \z~datatype('W') then raise syntax 88.900 array('Invalid word time')
    if s<last | z<=s | z-s>30000 then raise syntax 88.900 array('Overlapping word occurrences')
    last=z
    if a~items<>6 then raise syntax 88.900 array('Decision width')
    if a[1]<>s | a[2]<>z then raise syntax 88.900 array('Decision time mismatch')
    if a[3]\==0 & a[3]\==1 then raise syntax 88.900 array('Invalid confirmation')
    if a[3]\==1 then iterate
    segment=.nil;purpose=a[4]
    if \purpose~isA(.String) then do
      segment=purpose
      if \segment~sealed then iterate
      purpose=segment~primaryPurpose
    end
    if \a[6]~datatype('W') then raise syntax 88.900 array('Invalid accent clock')
    if a[6]<s | a[6]>=z then raise syntax 88.900 array('Accent outside word')
    c=o~concept
    if c==.nil then iterate
    if \sameObject(c,a[5]) then iterate
    if \sameObject(store~concept(c~id),c) then iterate
    /* A whole word must be inside own speech; never cross a turn boundary. */
    own=1
    t=s
    do while t<z
      role=timeline~roleAt(t)
      if role\=='self' & role\=='overlap' then do;own=0;leave;end
      t=(t%40+1)*40
    end
    if \own then iterate
    do r over rules
      if \sameObject(r[1],c) | r[2]\==purpose then iterate
      item=.directory~new
      item['concept']=c;item['observation']=o;item['startMs']=s;item['endMs']=z
      item['accentMs']=a[6];item['purpose']=purpose;item['segment']=segment;item['cue']=r[3];item['gain']=r[4]
      out~append(item);leave
    end
  end
  return out
::routine sameObject
  use strict arg a,b
  ids=.identityTable~new;ids[a]=1
  return ids~hasIndex(b)
