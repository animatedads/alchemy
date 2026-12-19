/* Figure Four SLAM. Native observation objects. */
::class FFUnicode public
::method scalars class
  use strict arg s
  out = .array~new
  i = 1
  do while i <= s~length
    b = s~substr(i,1)~c2d
    select
      when b < 128 then n = 1
      when b >= 194 & b <= 223 then n = 2
      when b >= 224 & b <= 239 then n = 3
      when b >= 240 & b <= 244 then n = 4
      otherwise raise syntax 93.900 array ('Invalid UTF-8 lead byte')
    end
    if i+n-1 > s~length then raise syntax 93.900 array ('Truncated UTF-8')
    do j = 1 to n-1
      c = s~substr(i+j,1)~c2d
      if c < 128 | c > 191 then raise syntax 93.900 array ('Invalid UTF-8 continuation')
    end
    if n > 1 then do
      c = s~substr(i+1,1)~c2d
      if (b = 224 & c < 160) | (b = 237 & c > 159) | (b = 240 & c < 144) | (b = 244 & c > 143) then
        raise syntax 93.900 array ('Non-scalar or overlong UTF-8')
    end
    out~append(s~substr(i,n))
    i += n
  end
  return out
::method slice class
  use strict arg s, start, count
  a = self~scalars(s)
  if \start~datatype('W') | \count~datatype('W') then raise syntax 93.900 array ('Invalid scalar span')
  if start < 0 | count < 0 | start+count > a~items then raise syntax 93.900 array ('Scalar span out of range')
  result = ''
  do i = start+1 to start+count
    result ||= a[i]
  end
  return result

::class FFStroke public
::attribute points get
::attribute width get
::method init
  expose points width
  use strict arg p, w
  if \w~datatype('N') then raise syntax 93.900 array ('Invalid pen width')
  if w <= 0 then raise syntax 93.900 array ('Pen width must be positive')
  if p~items < 1 then raise syntax 93.900 array ('Empty stroke')
  points = .array~new
  do pair over p
    if pair~items \= 2 then raise syntax 93.900 array ('Point needs two coordinates')
    if \pair[1]~datatype('N') | \pair[2]~datatype('N') then raise syntax 93.900 array ('Invalid coordinate')
    points~append(.array~of(pair[1],pair[2]))
  end
  width = w
::method validateBounds
  expose points
  use strict arg w,h
  do p over points
    if p[1] < 0 | p[1] > w | p[2] < 0 | p[2] > h then return .false
  end
  return .true

::class FFGlyph public
::attribute text get
::attribute start get
::attribute span get
::attribute bounds get
::attribute strokes get
::method init
  expose text start span bounds strokes
  use strict arg t, offset, length, box, lines
  call validateSpan offset, length
  if .FFUnicode~scalars(t)~items \= length then raise syntax 93.900 array ('Glyph text length mismatch')
  if box~items \= 4 then raise syntax 93.900 array ('Bounds require x y width height')
  do v over box
    if \v~datatype('N') then raise syntax 93.900 array ('Invalid bounds')
  end
  if box[1] < 0 | box[2] < 0 | box[3] <= 0 | box[4] <= 0 then raise syntax 93.900 array ('Invalid bounds extent')
  bounds = box~copy
  strokes = lines~copy
  text = t
  start = offset
  span = length
::method validateCrop
  expose bounds strokes text start span
  use strict arg transcription, w, h
  if .FFUnicode~slice(transcription,start,span) \= text then return .false
  if bounds[1]+bounds[3] > w | bounds[2]+bounds[4] > h then return .false
  do stroke over strokes
    if \stroke~isA(.FFStroke) then return .false
    if \stroke~validateBounds(w,h) then return .false
  end
  return .true

::routine validateSpan
  use strict arg offset, length
  if \offset~datatype('W') | \length~datatype('W') then raise syntax 93.900 array ('Invalid span')
  if offset < 0 | length <= 0 then raise syntax 93.900 array ('Invalid span extent')

::class FFCrop public
::attribute id get
::attribute transcription get
::attribute glyphs get
::attribute provenance get
::method init
  expose id transcription glyphs provenance
  use strict arg cropId, w, h, t, gs, source
  if \w~datatype('W') | \h~datatype('W') then raise syntax 93.900 array ('Invalid crop dimensions')
  if w <= 0 | h <= 0 then raise syntax 93.900 array ('Invalid crop extent')
  validated = .FFUnicode~scalars(t)
  do g over gs
    if \g~isA(.FFGlyph) then raise syntax 93.900 array ('Expected glyph observation')
    if \g~validateCrop(t,w,h) then raise syntax 93.900 array ('Glyph outside crop or inconsistent text')
  end
  id = cropId
  transcription = t
  glyphs = gs~copy
  provenance = source

::class FFGeometry public
/* Distances use bbox-relative coordinates divided by the longest side.
   Both directed distances are retained. This is shape evidence only. */
::method segments class
  use strict arg glyph
  b = glyph~bounds
  scale = max(b[3],b[4])
  segmentList = .array~new
  do stroke over glyph~strokes
    pts = stroke~points
    previous = .array~of((pts[1][1]-b[1])/scale,(pts[1][2]-b[2])/scale)
    if pts~items = 1 then segmentList~append(.array~of(previous,previous))
    do i = 2 to pts~items
      current = .array~of((pts[i][1]-b[1])/scale,(pts[i][2]-b[2])/scale)
      segmentList~append(.array~of(previous,current))
      previous = current
    end
  end
  return segmentList
::method distanceSquared class
  use strict arg p,a,b
  dx = b[1]-a[1]; dy = b[2]-a[2]
  den = dx*dx+dy*dy
  if den = 0 then t = 0
  else t = max(0,min(1,((p[1]-a[1])*dx+(p[2]-a[2])*dy)/den))
  ex = p[1]-(a[1]+t*dx); ey = p[2]-(a[2]+t*dy)
  return ex*ex+ey*ey
::method directed class
  use strict arg srcSegs,dstSegs
  if srcSegs~items = 0 | dstSegs~items = 0 then raise syntax 93.900 array ('Geometry requires ink')
  total = 0; weight = 0
  do seg over srcSegs
    a = seg[1]; b = seg[2]
    dx = b[1]-a[1]; dy = b[2]-a[2]
    distance = self~root(dx*dx+dy*dy)
    steps = max(1,min(64,trunc(distance/0.02+0.999999999)))
    do i = 1 to steps
      t = (i-0.5)/steps
      p = .array~of(a[1]+t*dx,a[2]+t*dy)
      best = 1e30
      do target over dstSegs
        best = min(best,self~distanceSquared(p,target[1],target[2]))
      end
      if distance = 0 then portion = 1
      else portion = distance/steps
      total += best*portion
      weight += portion
    end
  end
  return self~root(total/weight)
::method compare class
  use strict arg a,b
  sa = self~segments(a); sb = self~segments(b)
  ab = self~directed(sa,sb); ba = self~directed(sb,sa)
  evidence = .directory~new
  evidence['observedToReference'] = ab
  evidence['referenceToObserved'] = ba
  evidence['distance'] = (ab+ba)/2
  return evidence
::method rank class
  use strict arg observed, definitions
  results = .array~new
  do definition over definitions
    evidence = self~compare(observed,definition)
    evidence['definition'] = definition
    evidence['text'] = definition~text
    /* Stable insertion preserves ties and all alternatives. */
    pos = 1
    do while pos <= results~items
      if evidence['distance'] < results[pos]['distance'] then leave
      pos += 1
    end
    results~append(evidence)
    do j = results~items to pos+1 by -1
      results[j] = results[j-1]
    end
    results[pos] = evidence
  end
  return results

::method root class
  use strict arg x
  if x = 0 then return 0
  y = 1
  if x > 1 then y = x
  do i = 1 to 50
    nextY = (y+x/y)/2
    if nextY = y then return nextY
    y = nextY
  end
  return y

