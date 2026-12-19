/* Optional bridge to Topic Follower dev7. Only an independently acquired
   session is used. Candidate readings never update the session. */
::requires 'FigureFourReading.cls'
::requires 'TopicFollower.cls'

::class FFTopicBridge public
::method rank class
  use strict arg paths, session, margin
  if \session~isA(.TopicSession) then raise syntax 93.900 array ('Expected TopicSession')
  if \margin~datatype('N') then raise syntax 93.900 array ('Invalid geometry margin')
  if margin < 0 then raise syntax 93.900 array ('Negative geometry margin')
  subject = session~context('subject')~state
  register = session~context('register')~state
  locked = subject == 'LOCKED' | register == 'LOCKED'
  ranked = .array~new
  if paths~items = 0 then return ranked
  best = paths[1]['distance']
  do path over paths
    if path['distance'] < best then best = path['distance']
  end
  do path over paths
    entry = .directory~new
    entry['path'] = path
    entry['subjectState'] = subject
    entry['registerState'] = register
    entry['wordScore'] = .nil
    entry['eligible'] = .false
    entry['reason'] = 'NO_LOCK'
    if locked then do
      entry['reason'] = 'OUTSIDE_GEOMETRY_MARGIN'
      if path['distance'] <= best + margin then do
        entry['reason'] = 'NOT_SINGLE_WORD'
        token = path['text']
        if words(token) = 1 & token == strip(token) then do
          entry['wordScore'] = session~wordScore(token~lower)
          entry['eligible'] = .true
          entry['reason'] = 'LOCKED_CONTEXT'
        end
      end
    end
    pos = 1
    do while pos <= ranked~items
      if self~precedes(entry,ranked[pos]) then leave
      pos += 1
    end
    ranked~append(entry)
    do j = ranked~items to pos+1 by -1
      ranked[j] = ranked[j-1]
    end
    ranked[pos] = entry
  end
  return ranked
::method precedes class
  use strict arg a,b
  /* Eligible candidates form the bounded context comparison group.
     Outside it, retain the visual ordering. */
  if a['eligible'] \= b['eligible'] then return a['eligible']
  if a['eligible'] then do
    if a['wordScore'] > b['wordScore'] then return .true
    if a['wordScore'] < b['wordScore'] then return .false
  end
  return a['path']['distance'] < b['path']['distance']
