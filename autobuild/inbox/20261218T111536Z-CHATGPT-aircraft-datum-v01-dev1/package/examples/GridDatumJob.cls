/* Synthetic estate job. The first envelope line is an upstream digest assertion.
   The host admission wrapper computes the digest for real datasets.
   The Grid job checks the assertion and exercises the shared admission class. */
::class GridDatumJob public
::method module_version class
  return '0.1'
::method module_lastChanged class
  return '2026-12-18'
::method init
  expose rows perStep
  use strict arg data, perStep
  if \datatype(perStep,'W') then raise syntax 88.900 array('invalid step size')
  if perStep<1 | perStep>10000 then raise syntax 88.900 array('step size bounds')
  lines=data~makeArray('0a'x)
  if lines~items<4 then raise syntax 88.900 array('envelope too short')
  body=''
  do i=3 to lines~items
    if lines[i]\=='' then body=body||lines[i]||'0a'x
  end
  rows=.AircraftDatumAdmission~admit(lines[2],lines[1],body)
::method steps
  expose rows perStep
  return (rows~items-1+perStep-1)%perStep
::method zero
  return '0'
::method add
  use strict arg a,b
  return a+b
::method compute
  expose rows perStep
  use strict arg k
  return min(perStep,rows~items-1-(k-1)*perStep)
::method report
  use strict arg n
  return 'rows='n
::requires 'AircraftDatumAdmission.cls'
