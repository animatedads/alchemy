/* Standalone ephemeris input contract regression. */
cases = .array~of( -
  .array~of('2026-02-29T12:00:00Z',0,0), -
  .array~of('1900-02-29T12:00:00Z',0,0), -
  .array~of('2026-01-01T24:00:00Z',0,0), -
  .array~of('2026-01-01T00:00:60Z',0,0), -
  .array~of('2026-01-01T00:00:00+00:00',0,0), -
  .array~of('2026-01-01T00:00:00Z',91,0), -
  .array~of('2026-01-01T00:00:00Z',0,-181), -
  .array~of('2026-01-01T00:00:00Z','invalid',0))
do c over cases
  if \rejects(c) then do
    say 'FAIL: invalid input accepted' c[1] c[2] c[3]
    exit 1
  end
end
answer = .MoonsaultEphemeris~sunMoon('2000-02-29T00:00:00Z',90,180)
if answer['status'] \== 'PREDICTION_ONLY' then exit 1
say 'MOONSAULT INPUT VALIDATION PASS: 8 rejections and leap-day boundary'
exit 0
rejects: procedure
  use strict arg c
  signal on syntax name rejected
  answer = .MoonsaultEphemeris~sunMoon(c[1],c[2],c[3])
  signal off syntax
  return .false
rejected:
  return condition('O')~code == '88.900'
::requires 'MoonsaultEphemeris.cls'
