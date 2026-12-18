/* Moonsault UTC input contract: reject invalid dates and unsupported epochs.
 * Each call runs in a separate activation with a local SYNTAX trap.
 */
numeric digits 20
bad = .array~of(-1,4102444800,'1.5','2026-02-29T12:00:00Z', -
  '2000-02-30T00:00:00Z','2026-11-21T15:44:60Z', -
  '2026-11-21T15:44:59+00:00','2026-11-21T24:00:00Z')
do stamp over bad
  if \rejects(stamp) then do
    say 'FAIL accepted invalid UTC:' stamp
    exit 2
  end
end
do stamp over .array~of(0,951782400,4102444799,'2000-02-29T00:00:00Z')
  if rejects(stamp) then do
    say 'FAIL rejected valid UTC:' stamp
    exit 2
  end
end
say 'MOONSAULT UTC VALIDATION PASS: 8 rejected, 4 accepted'
exit 0

rejects: procedure
  use strict arg stamp
  signal on syntax name rejected
  prediction=.MoonsaultEphemeris~sunMoon(stamp,0,0)
  return .false
rejected:
  return .true
::requires 'MoonsaultEphemeris.cls'
