/* Bounded polyline simplification and an attributed glyph reference index. */
::requires 'FigureFour.cls'

::class FFPolylineFit public
/* Ramer-Douglas-Peucker in crop pixels. Retains original stroke width. */
::method simplify class
  use strict arg stroke, tolerance
  if \stroke~isA(.FFStroke) then raise syntax 93.900 array ('Expected stroke')
  if \tolerance~datatype('N') then raise syntax 93.900 array ('Invalid tolerance')
  if tolerance < 0 then raise syntax 93.900 array ('Negative tolerance')
  pts = stroke~points
  n = pts~items
  if n <= 2 then return .FFStroke~new(pts,stroke~width)
  keep = .array~new(n)
  keep[1] = .true
  keep[n] = .true
  pending = .array~of(.array~of(1,n))
  limit = tolerance*tolerance
  do while pending~items > 0
    top = pending~items
    interval = pending[top]
    removed = pending~remove(top)
    first = interval[1]; last = interval[2]
    far = 0; split = 0
    do j = first+1 to last-1
      d = .FFGeometry~distanceSquared(pts[j],pts[first],pts[last])
      if d > far then do
        far = d
        split = j
      end
    end
    if far > limit then do
      keep[split] = .true
      pending~append(.array~of(first,split))
      pending~append(.array~of(split,last))
    end
  end
  reduced = .array~new
  do j = 1 to n
    if keep~hasIndex(j) then reduced~append(pts[j])
  end
  return .FFStroke~new(reduced,stroke~width)
::method glyph class
  use strict arg glyph,tolerance
  lines = .array~new
  do stroke over glyph~strokes
    lines~append(self~simplify(stroke,tolerance))
  end
  return .FFGlyph~new(glyph~text,glyph~start,glyph~span,glyph~bounds,lines)

::class FFReferenceIndex public
::attribute size get
::method init
  expose entries size
  entries = .directory~new
  size = 0
/* Each reference has a unique identifier and a provenance reference.
   Adding it records a candidate. The caller owns qualification authority. */
::method add
  expose entries size
  use strict arg id,glyph,provenance
  if id = '' | provenance = '' then raise syntax 93.900 array ('Reference identity and provenance required')
  if \glyph~isA(.FFGlyph) then raise syntax 93.900 array ('Expected glyph')
  if glyph~strokes~items = 0 then raise syntax 93.900 array ('Reference has no strokes')
  if entries~hasIndex(id) then raise syntax 93.900 array ('Duplicate reference identity')
  item = .directory~new
  item['id'] = id
  item['glyph'] = self~snapshot(glyph)
  item['provenance'] = provenance
  entries[id] = item
  size += 1
::method snapshot
  use strict arg glyph
  lines = .array~new
  do stroke over glyph~strokes
    if \stroke~isA(.FFStroke) then raise syntax 93.900 array ('Expected stroke')
    lines~append(.FFStroke~new(stroke~points,stroke~width))
  end
  return .FFGlyph~new(glyph~text,glyph~start,glyph~span,glyph~bounds,lines)
::method rank
  expose entries
  use strict arg observed
  ranked = .array~new
  do id over entries~allIndexes
    item = entries[id]
    evidence = .FFGeometry~compare(observed,item['glyph'])
    evidence['id'] = id
    evidence['text'] = item['glyph']~text
    evidence['provenance'] = item['provenance']
    pos = 1
    do while pos <= ranked~items
      old = ranked[pos]
      if evidence['distance'] < old['distance'] then leave
      if evidence['distance'] = old['distance'] & id < old['id'] then leave
      pos += 1
    end
    ranked~append(evidence)
    do j = ranked~items to pos+1 by -1
      ranked[j] = ranked[j-1]
    end
    ranked[pos] = evidence
  end
  return ranked

