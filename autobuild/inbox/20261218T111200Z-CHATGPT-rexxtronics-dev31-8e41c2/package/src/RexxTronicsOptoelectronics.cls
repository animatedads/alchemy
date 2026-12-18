/* Rexx-tronics optoelectronic devices v0.1-dev20.
 *
 * Electrical behaviour remains Rexx-tronics authority.  Optical propagation
 * remains Physics World authority.  Transfer functions are explicit data;
 * this module does not invent a universal laser slope efficiency or detector
 * responsivity.
 */

::class CurrentOpticalPowerPoint public
::attribute currentAmps get
::attribute opticalPowerWatts get

::method init
  expose currentAmps opticalPowerWatts
  numeric digits 50
  use strict arg currentArg, powerArg
  currentAmps = .RexxTronicsUnits~canonical(currentArg, .Units~ampere, 'laser emission current')
  opticalPowerWatts = .RexxTronicsUnits~canonical(powerArg, .Units~watt, 'laser optical power')
  if currentAmps < 0 then raise syntax 93.900 array('laser emission current must not be negative')
  if opticalPowerWatts < 0 then raise syntax 93.900 array('laser optical power must not be negative')

::method current
  expose currentAmps
  return .Units~q(currentAmps, .Units~ampere)

::method opticalPower
  expose opticalPowerWatts
  return .Units~q(opticalPowerWatts, .Units~watt)


::class CurrentOpticalPowerCurve public
::attribute points get
::attribute belowRangePolicy get
::attribute aboveRangePolicy get

::method init
  expose points belowRangePolicy aboveRangePolicy
  use strict arg pointsArg, belowPolicy='ERROR', abovePolicy='ERROR'
  if pointsArg~items < 2 then raise syntax 93.900 array('current-optical-power curve requires at least two points')
  points = .array~new
  previous = .nil
  do p over pointsArg
    if \p~isA(.CurrentOpticalPowerPoint) then raise syntax 93.900 array('laser curve entries must be CurrentOpticalPowerPoint objects')
    if previous <> .nil then do
      if p~currentAmps <= previous then raise syntax 93.900 array('laser curve currents must be strictly increasing')
    end
    points~append(p)
    previous = p~currentAmps
  end
  belowRangePolicy = self~validatePolicy(belowPolicy)
  aboveRangePolicy = self~validatePolicy(abovePolicy)

::method validatePolicy private
  use strict arg value
  p = value~string~upper
  if p <> 'ERROR' & p <> 'CLAMP' then raise syntax 93.900 array('laser curve range policy must be ERROR or CLAMP')
  return p

::method opticalPowerWattsFor
  expose points belowRangePolicy aboveRangePolicy
  numeric digits 50
  use strict arg currentArg
  x = .RexxTronicsUnits~canonical(currentArg, .Units~ampere, 'laser drive current')
  if x < 0 then raise syntax 93.900 array('laser drive current must not be negative')
  first = points[1]
  last = points[points~items]
  if x < first~currentAmps then do
    if belowRangePolicy = 'CLAMP' then return first~opticalPowerWatts
    raise syntax 93.900 array('laser current below calibrated emission curve')
  end
  if x > last~currentAmps then do
    if aboveRangePolicy = 'CLAMP' then return last~opticalPowerWatts
    raise syntax 93.900 array('laser current above calibrated emission curve')
  end
  if x = first~currentAmps then return first~opticalPowerWatts
  do i = 2 to points~items
    hi = points[i]
    lo = points[i-1]
    if x = hi~currentAmps then return hi~opticalPowerWatts
    if x < hi~currentAmps then do
      f = (x - lo~currentAmps) / (hi~currentAmps - lo~currentAmps)
      return lo~opticalPowerWatts + f * (hi~opticalPowerWatts - lo~opticalPowerWatts)
    end
  end
  return last~opticalPowerWatts

::method opticalPowerFor
  use strict arg currentArg
  return .Units~q(self~opticalPowerWattsFor(currentArg), .Units~watt)

::method containsPoint
  expose points
  numeric digits 50
  use strict arg currentArg, powerArg, toleranceArg='0.000000000001 W'
  targetI = .RexxTronicsUnits~canonical(currentArg, .Units~ampere, 'laser reference current')
  targetP = .RexxTronicsUnits~canonical(powerArg, .Units~watt, 'laser reference optical power')
  tol = .RexxTronicsUnits~canonical(toleranceArg, .Units~watt, 'laser reference tolerance')
  do p over points
    if p~currentAmps = targetI then return abs(p~opticalPowerWatts-targetP) <= tol
  end
  return .false


/* Two-terminal emitting junction model.  It models the electrically active
 * emitter junction only.  Package monitor-photodiode pins, when present on an
 * exact laser part, require a separate explicit electrical specification.
 */
::class CalibratedLaserDiode subclass Diode public
::attribute emissionCurve get
::attribute wavelengthMetres get
::attribute sourceDefinition get

::method init
  expose emissionCurve wavelengthMetres sourceDefinition
  use strict arg idArg, forwardVoltageArg, onResistanceArg, curveArg, wavelengthArg, offResistanceArg=1000000000000, sourceDefinitionArg=.nil
  if \curveArg~isA(.CurrentOpticalPowerCurve) then raise syntax 93.900 array('laser diode requires CurrentOpticalPowerCurve')
  emissionCurve = curveArg
  wavelengthMetres = .RexxTronicsUnits~canonical(wavelengthArg, .Units~metre, 'laser wavelength')
  if wavelengthMetres <= 0 then raise syntax 93.900 array('laser wavelength must be positive')
  sourceDefinition = sourceDefinitionArg
  self~init:super(idArg, forwardVoltageArg, onResistanceArg, offResistanceArg)

::method wavelength
  expose wavelengthMetres
  return .Units~q(wavelengthMetres, .Units~metre)

::method opticalPower
  expose emissionCurve
  current = self~current~in(.Units~ampere)
  if current < 0 then current = 0
  return emissionCurve~opticalPowerFor(.Units~q(current,.Units~ampere))

::method emitting
  return self~opticalPower~in(.Units~watt) > 0


::class OpticalPowerObservation public
::attribute opticalPowerWatts get
::attribute wavelengthMetres get
::attribute timePs get
::attribute cause get
::attribute source get
::attribute evidence get

::method init
  expose opticalPowerWatts wavelengthMetres timePs cause source evidence
  numeric digits 50
  use strict arg powerArg, wavelengthArg=.nil, timeArg=.nil, causeArg=.nil, sourceArg=.nil, evidenceArg=.nil
  opticalPowerWatts = .RexxTronicsUnits~canonical(powerArg, .Units~watt, 'optical power observation')
  if opticalPowerWatts < 0 then raise syntax 93.900 array('optical power must not be negative')
  if wavelengthArg == .nil then wavelengthMetres = .nil
  else wavelengthMetres = .RexxTronicsUnits~canonical(wavelengthArg, .Units~metre, 'optical observation wavelength')
  if timeArg == .nil then timePs = .nil
  else timePs = .RexxTronicsUnits~timePicoseconds(timeArg)
  cause = causeArg
  source = sourceArg
  evidence = evidenceArg

::method opticalPower
  expose opticalPowerWatts
  return .Units~q(opticalPowerWatts,.Units~watt)

::method wavelength
  expose wavelengthMetres
  if wavelengthMetres == .nil then return .nil
  return .Units~q(wavelengthMetres,.Units~metre)

::method time
  expose timePs
  if timePs == .nil then return .nil
  return .Units~q(timePs/.SimTime~PS_PER_S,.Units~second)


/* Photodiode-like electrical receiver with explicit A/W responsivity.
 * Positive photocurrent is stamped CATHODE -> ANODE.  Spectral response is not
 * inferred: a wavelength-independent responsivity is used only because the
 * caller supplied it as the accepted reduced-order model.
 */
::class PhotodiodeCurrentSensor subclass TwoTerminalComponent public
::attribute responsivityAmpsPerWatt get
::attribute darkCurrentAmps get
::attribute receivedPowerWatts get
::attribute lastObservation get
::attribute lastCurrentAmps get

::method init
  expose responsivityAmpsPerWatt darkCurrentAmps receivedPowerWatts lastObservation lastCurrentAmps
  numeric digits 50
  use strict arg idArg, responsivityArg, darkCurrentArg='0 A', initialPowerArg='0 W'
  self~init:super(idArg,'PHOTODIODE_SENSOR','CATHODE','ANODE')
  responsivityAmpsPerWatt = .RexxTronicsUnits~canonical(responsivityArg, .Units~ampere/.Units~watt, 'photodiode responsivity')
  darkCurrentAmps = .RexxTronicsUnits~canonical(darkCurrentArg, .Units~ampere, 'photodiode dark current')
  receivedPowerWatts = .RexxTronicsUnits~canonical(initialPowerArg, .Units~watt, 'photodiode initial optical power')
  if responsivityAmpsPerWatt < 0 | darkCurrentAmps < 0 | receivedPowerWatts < 0 then raise syntax 93.900 array('photodiode parameters must not be negative')
  lastObservation = .nil
  lastCurrentAmps = darkCurrentAmps + responsivityAmpsPerWatt*receivedPowerWatts

::method cathode; return self~pin('CATHODE')
::method anode; return self~pin('ANODE')

::method responsivity
  expose responsivityAmpsPerWatt
  return .Units~q(responsivityAmpsPerWatt,.Units~ampere/.Units~watt)

::method receivedOpticalPower
  expose receivedPowerWatts
  return .Units~q(receivedPowerWatts,.Units~watt)

::method photocurrent
  expose darkCurrentAmps responsivityAmpsPerWatt receivedPowerWatts
  return .Units~q(darkCurrentAmps + responsivityAmpsPerWatt*receivedPowerWatts,.Units~ampere)

::method current
  expose lastCurrentAmps
  return .Units~q(lastCurrentAmps,.Units~ampere)

::method applyObservation
  expose receivedPowerWatts lastObservation
  use strict arg observation
  if \observation~hasMethod('OPTICALPOWER') then raise syntax 93.900 array('photodiode observation must provide opticalPower')
  receivedPowerWatts = .RexxTronicsUnits~canonical(observation~opticalPower,.Units~watt,'photodiode received optical power')
  if receivedPowerWatts < 0 then raise syntax 93.900 array('photodiode received power must not be negative')
  lastObservation = observation
  return self

::method dcStamp
  expose darkCurrentAmps responsivityAmpsPerWatt receivedPowerWatts
  use strict arg context
  amps = darkCurrentAmps + responsivityAmpsPerWatt*receivedPowerWatts
  context~stampCurrent(self~cathode,self~anode,amps)
  return .true

::method dcUpdate
  expose darkCurrentAmps responsivityAmpsPerWatt receivedPowerWatts lastCurrentAmps
  use strict arg solution
  lastCurrentAmps = darkCurrentAmps + responsivityAmpsPerWatt*receivedPowerWatts
  solution~setCurrent(self,lastCurrentAmps)
  vc=solution~voltage(self~cathode~net); va=solution~voltage(self~anode~net)
  solution~setPower(self,(vc-va)*lastCurrentAmps)
  return .true

::requires 'RexxTronicsDC.cls'
::requires 'RexxTronicsTime.cls'
