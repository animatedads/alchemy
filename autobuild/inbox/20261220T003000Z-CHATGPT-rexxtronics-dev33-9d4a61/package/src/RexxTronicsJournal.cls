/* Rexx-tronics dev21 Journal Pointed State participant.
 *
 * This adapter deliberately does not own a StateOfNationController.  A caller
 * may register this participant beside Physics or any other journalled domain
 * in one shared controller, giving a coupled simulation one rewind boundary.
 */
::class RexxTronicsJournalParticipant public
::method init
  expose _solver _journal _id _controller _controllerId
  use strict arg solver, componentId='rexxtronics'
  if \solver~initialized then raise syntax 93.900 array('initialized Rexx-tronics transient solver required for journal participation')
  _solver=solver; _id=componentId; _controller=.nil; _controllerId=''
  initial=.directory~new
  initial['checkpoint']=solver~freeze
  _journal=.JournalPointedState~new(initial,'REXXTRONICS:' || componentId)

::method componentId
  expose _id
  return _id

::method journalId
  expose _journal
  return _journal~journalId

::method journalPoint
  expose _journal
  return _journal~journalPoint

::method currentPoint
  expose _journal
  return _journal~journalPoint

/* Capture one coherent electrical safe point.  JournalPointedState retains
 * the old future if the caller has rewound and now advances on another branch.
 */
::method capture
  expose _solver _journal _controller _controllerId
  use strict arg tag='electrical-safe-point', metadata=.nil
  cp=_solver~freeze
  point=_journal~put('checkpoint',cp,tag,metadata)
  if _controller\==.nil then _controller~participantChanged(_controllerId,point,'CHANGE',tag,metadata)
  return point

/* Advance through the existing solver, then publish its safe point. */
::method run
  expose _solver _controller
  use strict arg interval
  if _controller==.nil then raise syntax 93.900 array('RUN requires shared controller registration')
  if \interval~isA(.RexxTronicsRunInterval) then raise syntax 93.900 array('RUN requires typed interval')
  _solver~advance(interval~duration,interval~step)
  return self~capture('intention-run')

::method checkpointAt
  expose _journal
  use strict arg point
  state=_journal~reconstruct(point)
  return state['checkpoint']

/* StateOfNationController participant contract. */

::method journalAttachController
  expose _controller _controllerId
  use strict arg controller, componentId
  _controller=controller; _controllerId=componentId
  return self

::method journalDetachController
  expose _controller _controllerId
  _controller=.nil; _controllerId=''
  return self

::method journalCanMoveTo
  expose _journal
  use strict arg point
  return _journal~journalCanMoveTo(point)

::method journalMoveTo
  expose _solver _journal
  use strict arg point, notify=.true
  if \_journal~journalCanMoveTo(point) then return .false
  state=_journal~reconstruct(point)
  cp=state['checkpoint']
  /* RexxTronicsFreezeCoordinator preflights the complete component identity,
   * kind and schema inventory before mutating component continuation state. */
  _solver~restore(cp)
  p=_journal~journalMoveTo(point,.false)
  return p

::method moveTo
  use strict arg point
  return self~journalMoveTo(point)

::method snapshot
  expose _journal
  return _journal~snapshot

::requires 'RexxTronicsFreeze.cls'
::requires 'JournalPointedState.cls'

::requires 'RexxTronicsIntentions.cls'
