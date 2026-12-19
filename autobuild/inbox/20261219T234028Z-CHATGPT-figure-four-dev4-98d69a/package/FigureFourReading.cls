/* Assemble already segmented glyph alternatives into text hypotheses.
   Distances are additive costs, not probabilities. */
::requires 'FigureFourLibrary.cls'

::class FFReading public
::method assemble class
  use strict arg positions, width
  if \width~datatype('W') then raise syntax 93.900 array ('Width must be a whole number')
  if width < 1 | width > 1024 then raise syntax 93.900 array ('Width must be between 1 and 1024')
  seed = .directory~new
  seed['text'] = ''
  seed['distance'] = 0
  seed['evidence'] = .array~new
  paths = .array~of(seed)
  pruned = .false
  do position over positions
    nextPaths = .array~new
    do candidate over position
      valid = self~validateCandidate(candidate)
      do prefix over paths
        path = .directory~new
        path['text'] = prefix['text'] || candidate['text']
        path['distance'] = prefix['distance'] + candidate['distance']
        evidence = prefix['evidence']~copy
        item = .directory~new
        item['id'] = candidate['id']
        item['text'] = candidate['text']
        item['distance'] = candidate['distance']
        item['provenance'] = candidate['provenance']
        evidence~append(item)
        path['evidence'] = evidence
        at = 1
        do while at <= nextPaths~items
          if path['distance'] < nextPaths[at]['distance'] then leave
          at += 1
        end
        if at <= width then do
          nextPaths~append(path)
          do j = nextPaths~items to at+1 by -1
            nextPaths[j] = nextPaths[j-1]
          end
          nextPaths[at] = path
          if nextPaths~items > width then do
            discarded = nextPaths~remove(nextPaths~items)
            pruned = .true
          end
        end
        else pruned = .true
      end
    end
    paths = nextPaths
  end
  output = .directory~new
  output['paths'] = paths
  output['pruned'] = pruned
  output['width'] = width
  return output
::method validateCandidate class
  use strict arg candidate
  if candidate['id'] == .nil | candidate['text'] == .nil | candidate['distance'] == .nil then
    raise syntax 93.900 array ('Candidate requires id, text and distance')
  if candidate['id'] = '' then raise syntax 93.900 array ('Empty candidate identity')
  validated = .FFUnicode~scalars(candidate['text'])
  if \candidate['distance']~datatype('N') then raise syntax 93.900 array ('Invalid distance')
  if candidate['distance'] < 0 then raise syntax 93.900 array ('Negative distance')
  return .true

