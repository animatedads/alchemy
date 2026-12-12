/* An actual estate-emulator job executing the SAME Wgs84Trajectory class as the
   command-line adapter. Inputs are synthetic source-bound flight rows only.
   Job contract is the grid's init(data,rows), steps, zero, add, compute, report.
   The grid (not this class) enforces zoning, placement, fencing and failover.
   Architecture Tom Dyer. Code ChatGPT GPT-6, 2026-12-12. */
::class GridAircraftJob public
::method module_version class
  return '0.2'
::method module_lastChanged class
  return '2026-12-12'
::method init
  expose samples perStep
  use strict arg data, perStep
  if \datatype(perStep,'W') then raise syntax 88.900 array('rows per step not integer')
  if perStep<1 | perStep>10000 then raise syntax 88.900 array('rows per step out of bounds')
  ignore=.Wgs84Trajectory~installMath
  samples=.array~new
  lastFlight=''; lastUtc=0
  closed=.directory~new
  do line over data~makeArray('0a'x)
    line=line~strip('T','0d'x)
    if line=='' then iterate
    fields=line~makeArray('09'x)
    if fields~items\=5 then raise syntax 88.900 array('emulator flight row arity')
    if \.Wgs84Trajectory~validId(fields[1]) then raise syntax 88.900 array('emulator invalid flight ID')
    if \datatype(fields[2],'N') then raise syntax 88.900 array('emulator UTC not numeric')
    if \.Wgs84Trajectory~validGeo(fields[3],fields[4],fields[5]) then raise syntax 88.900 array('emulator WGS84 coordinate invalid')
    if lastFlight\=='' & fields[1]\==lastFlight then closed[translate(lastFlight)]=1
    if closed~hasIndex(translate(fields[1])) then raise syntax 88.900 array('emulator flight case collision or noncontiguous ID')
    if lastFlight==fields[1] then if fields[2]<=lastUtc then raise syntax 88.900 array('emulator non-increasing UTC')
    samples~append(fields)
    lastFlight=fields[1]; lastUtc=fields[2]
    if samples~items>100000 then raise syntax 88.900 array('emulator input exceeds bound')
  end
  if samples~items<2 then raise syntax 88.900 array('emulator needs two or more points')
::method steps
  expose samples perStep
  return (samples~items+perStep-1)%perStep
::method zero
  return '0 0'
::method add
  use strict arg a,b
  numeric digits 24
  return (word(a,1)+word(b,1)) (word(a,2)+word(b,2))
::method compute
  expose samples perStep
  use strict arg k
  numeric digits 24
  rows=0; checksum=0
  do i=(k-1)*perStep+1 to min(k*perStep,samples~items)
    f=samples[i]
    xyz=.Wgs84Trajectory~ecef(f[3],f[4],f[5])
    /* Integer aggregate is replay-safe, avoids transporting coordinates. */
    checksum+=trunc((xyz[1]+xyz[2]+xyz[3])/1000)
    rows+=1
  end
  return rows checksum
::method report
  use strict arg v
  return 'rows='word(v,1) 'checksum='word(v,2)
::requires 'Wgs84Trajectory.cls'
