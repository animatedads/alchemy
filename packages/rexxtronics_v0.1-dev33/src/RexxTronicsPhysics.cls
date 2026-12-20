/* Rexx-tronics <-> ooRexx Physics World optical adapter v0.1-dev20.
 *
 * Optional peer integration.  Rexx-tronics owns electrical state and sensor
 * transfer characteristics.  Physics World owns geometry, optical media,
 * reflection/refraction/occlusion and photometry.
 *
 * This adapter intentionally consumes Physics' public OpticalBeamProbe and
 * Photometry surfaces.  It does not duplicate ray tracing.
 */

::class PhysicsIlluminanceEvidence public
::attribute reading get
::attribute sourceIntensityCandela get
::attribute baselineIlluminanceLux get
::attribute transmissionValue get
::attribute receivedIlluminanceLux get
::attribute distanceMetres get
::attribute sensorWidthMetres get
::attribute sensorHeightMetres get
::attribute wavelengthNm get

::method init
  expose reading sourceIntensityCandela baselineIlluminanceLux transmissionValue receivedIlluminanceLux distanceMetres sensorWidthMetres sensorHeightMetres wavelengthNm
  numeric digits 50
  use strict arg readingArg, intensityArg, baselineArg, transmissionArg, receivedArg, distanceArg, widthArg, heightArg, wavelengthArg
  reading = readingArg
  sourceIntensityCandela = intensityArg + 0
  baselineIlluminanceLux = baselineArg + 0
  transmissionValue = transmissionArg + 0
  receivedIlluminanceLux = receivedArg + 0
  distanceMetres = distanceArg + 0
  sensorWidthMetres = widthArg + 0
  sensorHeightMetres = heightArg + 0
  wavelengthNm = wavelengthArg + 0

::method sourceIntensity
  expose sourceIntensityCandela
  return .Units~q(sourceIntensityCandela, .Units~candela)

::method baselineIlluminance
  expose baselineIlluminanceLux
  return .Units~q(baselineIlluminanceLux, .Units~lux)

::method transmission
  expose transmissionValue
  return .Units~q(transmissionValue, .Units~one)

::method receivedIlluminance
  expose receivedIlluminanceLux
  return .Units~q(receivedIlluminanceLux, .Units~lux)

::method distance
  expose distanceMetres
  return .Units~q(distanceMetres, .Units~metre)

::method sensorWidth
  expose sensorWidthMetres
  return .Units~q(sensorWidthMetres, .Units~metre)

::method sensorHeight
  expose sensorHeightMetres
  return .Units~q(sensorHeightMetres, .Units~metre)


/* Converts one Physics OpticalBeamProbe sample into a typed Rexx-tronics
 * illuminance observation.
 *
 * The Physics probe supplies geometric/material transmission for the central
 * source-to-sensor ray.  Physics Photometry supplies the exact rectangular
 * solid-angle baseline for an isotropic point source.  Their product is the
 * accepted illuminance for this adapter.
 *
 * This is deliberately not claimed to be an aperture-integrated multi-ray or
 * spectral radiometric solver.  A richer Physics source model can later emit
 * IlluminanceObservation directly without changing PhotoResistor.
 */
::class PhysicsBeamIlluminanceAdapter public
::attribute probe get
::attribute intensitySource get
::attribute name get

::method init
  expose probe intensitySource name
  use strict arg probeArg, intensitySourceArg, nameArg='PhysicsBeamIlluminanceAdapter'
  probe = probeArg
  intensitySource = intensitySourceArg
  name = nameArg~string

::method currentIntensity
  expose intensitySource
  if intensitySource~hasMethod('LUMINOUSINTENSITY') then return intensitySource~luminousIntensity
  return .RexxTronicsUnits~typed(intensitySource, .Units~candela, 'Physics optical source luminous intensity')

::method sample
  expose probe intensitySource name
  numeric digits 50
  use strict arg timeArg=.nil, causeArg=.nil

  intensity = self~currentIntensity
  cd = intensity~in(.Units~candela)

  reading = probe~sample
  sourcePoint = reading~sourcePoint
  targetPoint = reading~targetPoint
  distance = (targetPoint - sourcePoint)~norm
  if distance <= 0 then raise syntax 93.900 array('Physics optical source and sensor must have non-zero separation')

  shape = probe~sensor~shape
  if \shape~hasMethod('WIDTH') | \shape~hasMethod('HEIGHT') then -
      raise syntax 93.900 array('PhysicsBeamIlluminanceAdapter requires a rectangular Physics sensor shape')
  width = shape~width
  height = shape~height

  baseline = .Photometry~isotropicRectangleAverageIlluminance(cd, width, height, distance)
  transmission = reading~transmission
  if transmission < 0 | transmission > 1 then -
      raise syntax 93.900 array('Physics optical transmission must be within 0..1')
  received = baseline * transmission

  evidence = .PhysicsIlluminanceEvidence~new(reading, cd, baseline, transmission, received, distance, width, height, probe~wavelengthNm)
  if causeArg == .nil then cause = 'Physics optical propagation'
  else cause = causeArg
  return .IlluminanceObservation~new(.Units~q(received, .Units~lux), timeArg, cause, intensitySource, evidence)

::method sampleAndApply
  use strict arg photoResistor, timeArg=.nil, causeArg=.nil
  observation = self~sample(timeArg, causeArg)
  photoResistor~applyObservation(observation)
  return observation

::method applyAt
  use strict arg photoResistor, when, causeArg=.nil
  return self~sampleAndApply(photoResistor, when, causeArg)

::method scheduleSample
  numeric digits 50
  use strict arg clock, when, photoResistor, causeArg=.nil
  atPs = .RexxTronicsUnits~timePicoseconds(when)
  instant = .SimInstant~new(atPs)
  args = .array~of(photoResistor, instant, causeArg)
  return clock~scheduleAt(instant, self, 'APPLYAT', args, causeArg)

::requires 'RexxTronicsPhysical.cls'
::requires 'RexxTronicsSensors.cls'
::requires 'Coupling.cls'

/* Radiometric laser boundary. Physics owns central-ray geometry/material
 * transmission. Rexx-tronics owns electrical emission and receiver transfer.
 * Aperture/beam-overlap is intentionally an explicit capture fraction because
 * Physics dev16 does not yet solve finite Gaussian beam diameter/divergence.
 */
::class PhysicsCollimatedLaserEvidence public
::attribute reading get
::attribute emittedPowerWatts get
::attribute transmissionValue get
::attribute captureFractionValue get
::attribute receivedPowerWatts get
::attribute wavelengthNm get

::method init
  expose reading emittedPowerWatts transmissionValue captureFractionValue receivedPowerWatts wavelengthNm
  numeric digits 50
  use strict arg readingArg, emittedArg, transmissionArg, captureArg, receivedArg, wavelengthArg
  reading=readingArg; emittedPowerWatts=emittedArg+0; transmissionValue=transmissionArg+0
  captureFractionValue=captureArg+0; receivedPowerWatts=receivedArg+0; wavelengthNm=wavelengthArg+0

::method emittedPower
  expose emittedPowerWatts
  return .Units~q(emittedPowerWatts,.Units~watt)
::method transmission
  expose transmissionValue
  return .Units~q(transmissionValue,.Units~one)
::method captureFraction
  expose captureFractionValue
  return .Units~q(captureFractionValue,.Units~one)
::method receivedPower
  expose receivedPowerWatts
  return .Units~q(receivedPowerWatts,.Units~watt)

::class PhysicsCollimatedLaserAdapter public
::attribute probe get
::attribute laserSource get
::attribute captureFractionValue get
::attribute wavelengthToleranceNm get
::attribute name get

::method init
  expose probe laserSource captureFractionValue wavelengthToleranceNm name
  numeric digits 50
  use strict arg probeArg, laserSourceArg, captureFractionArg=1, wavelengthToleranceArg='1 nm', nameArg='PhysicsCollimatedLaserAdapter'
  if \laserSourceArg~hasMethod('OPTICALPOWER') | \laserSourceArg~hasMethod('WAVELENGTH') then -
    raise syntax 93.900 array('laser source must provide opticalPower and wavelength')
  probe=probeArg; laserSource=laserSourceArg
  captureFractionValue=.RexxTronicsUnits~ratio(captureFractionArg,'laser sensor capture fraction')
  if captureFractionValue<0 | captureFractionValue>1 then raise syntax 93.900 array('laser capture fraction must be within 0..1')
  toleranceInput=wavelengthToleranceArg
  if \toleranceInput~isA(.UnitQuantity) then do
    text=toleranceInput~string
    parse var text magnitude unit rest
    if unit~upper='NM' then toleranceInput=.Units~q(magnitude,.Units~nanometre)
  end
  wavelengthToleranceNm=.RexxTronicsUnits~canonical(toleranceInput,.Units~metre,'laser wavelength tolerance')*1000000000
  if wavelengthToleranceNm<0 then raise syntax 93.900 array('laser wavelength tolerance must not be negative')
  name=nameArg~string

::method sample
  expose probe laserSource captureFractionValue wavelengthToleranceNm name
  numeric digits 50
  use strict arg timeArg=.nil, causeArg=.nil
  sourceWavelengthM=laserSource~wavelength~in(.Units~metre)
  sourceWavelengthNm=sourceWavelengthM*1000000000
  if abs(sourceWavelengthNm-probe~wavelengthNm)>wavelengthToleranceNm then -
    raise syntax 93.900 array('Physics laser probe wavelength does not match electrical source wavelength')
  emitted=laserSource~opticalPower~in(.Units~watt)
  reading=probe~sample
  transmission=reading~transmission
  if transmission<0 | transmission>1 then raise syntax 93.900 array('Physics optical transmission must be within 0..1')
  received=emitted*transmission*captureFractionValue
  evidence=.PhysicsCollimatedLaserEvidence~new(reading,emitted,transmission,captureFractionValue,received,probe~wavelengthNm)
  if causeArg==.nil then cause='Physics collimated laser propagation'
  else cause=causeArg
  return .OpticalPowerObservation~new(.Units~q(received,.Units~watt),laserSource~wavelength,timeArg,cause,laserSource,evidence)

::method sampleAndApply
  use strict arg detector,timeArg=.nil,causeArg=.nil
  observation=self~sample(timeArg,causeArg)
  detector~applyObservation(observation)
  return observation

::requires 'RexxTronicsOptoelectronics.cls'
