/* Rexx-tronics v0.1-dev20
 * Physics World dev14 rotating-vibration -> electrical instrumentation bridge.
 *
 * Physics owns modal mechanics. Rexx-tronics owns the pickup's electrical
 * output and the downstream circuit/instrumentation.  The transfer sensitivity
 * is explicit caller/part data; this bridge does not invent an accelerometer or
 * vibration-probe calibration.
 */

::class VibrationDisplacementObservation public
::attribute timeSeconds get
::attribute displacementMetres get
::attribute velocityMetresPerSecond get
::attribute source get
::attribute cause get

::method init
  expose timeSeconds displacementMetres velocityMetresPerSecond source cause
  numeric digits 50
  use strict arg timeArg, displacementArg, velocityArg, sourceArg=.nil, causeArg=.nil
  timeSeconds=.RexxTronicsUnits~canonical(timeArg,.Units~second,'vibration observation time')
  displacementMetres=.RexxTronicsUnits~canonical(displacementArg,.Units~metre,'vibration displacement')
  velocityMetresPerSecond=.RexxTronicsUnits~canonical(velocityArg,.Units~metre/.Units~second,'vibration velocity')
  source=sourceArg
  cause=causeArg

::method time
  expose timeSeconds
  return .Units~q(timeSeconds,.Units~second)

::method displacement
  expose displacementMetres
  return .Units~q(displacementMetres,.Units~metre)

::method velocity
  expose velocityMetresPerSecond
  return .Units~q(velocityMetresPerSecond,.Units~metre/.Units~second)


::class LinearVibrationVoltagePickup subclass DCVoltageSource public
::attribute sensitivityVoltsPerMetre get
::attribute offsetVolts get
::attribute lastObservation get

::method init
  expose sensitivityVoltsPerMetre offsetVolts lastObservation
  numeric digits 50
  use strict arg idArg, sensitivityArg, offsetArg='0 V'
  sensitivityVoltsPerMetre=.RexxTronicsUnits~canonical(sensitivityArg,.Units~volt/.Units~metre,'vibration pickup sensitivity')
  offsetVolts=.RexxTronicsUnits~canonical(offsetArg,.Units~volt,'vibration pickup offset')
  if sensitivityVoltsPerMetre=0 then raise syntax 93.900 array('vibration pickup sensitivity must be non-zero')
  lastObservation=.nil
  self~init:super(idArg,offsetVolts)

::method sensitivity
  expose sensitivityVoltsPerMetre
  return .Units~q(sensitivityVoltsPerMetre,.Units~volt/.Units~metre)

::method offset
  expose offsetVolts
  return .Units~q(offsetVolts,.Units~volt)

::method applyObservation
  expose sensitivityVoltsPerMetre offsetVolts lastObservation
  use strict arg observation
  if \observation~isA(.VibrationDisplacementObservation) then raise syntax 93.900 array('vibration pickup requires VibrationDisplacementObservation')
  v=offsetVolts+sensitivityVoltsPerMetre*observation~displacementMetres
  self~setVoltage(.Units~q(v,.Units~volt))
  lastObservation=observation
  return self

::method sampleMode
  use strict arg mode, timeArg, causeArg='Physics rotating-vibration observation'
  obs=.VibrationDisplacementObservation~new(timeArg,.Units~q(mode~displacement,.Units~metre),.Units~q(mode~velocity,.Units~metre/.Units~second),mode,causeArg)
  self~applyObservation(obs)
  return obs


::class VibrationElectricalCouplingStep public
::attribute startTimeSeconds get
::attribute endTimeSeconds get
::attribute observation get
::attribute electricalSolution get

::method init
  expose startTimeSeconds endTimeSeconds observation electricalSolution
  use strict arg startArg,endArg,observationArg,solutionArg
  startTimeSeconds=startArg+0
  endTimeSeconds=endArg+0
  observation=observationArg
  electricalSolution=solutionArg

::method startTime
  expose startTimeSeconds
  return .Units~q(startTimeSeconds,.Units~second)

::method endTime
  expose endTimeSeconds
  return .Units~q(endTimeSeconds,.Units~second)


/* One-way physical observation co-simulation.  The pickup is assumed not to
 * load the mechanical system. Physics advances to t+dt, the end-step physical
 * observation updates the electrical source, and the persistent electrical
 * solver advances to the same timestamp.  This is sufficient for sensors and
 * instrumentation; a bidirectional actuator belongs at the electromechanical
 * bridge instead. */
::class RotatingVibrationElectricalCoupler public
::attribute vibrationSystem get
::attribute mode get
::attribute pickup get
::attribute circuit get
::attribute clock get
::attribute electricalStepper get
::attribute nominalStep get
::attribute stepCount get

::method init
  expose vibrationSystem mode pickup circuit clock electricalStepper nominalStep stepCount initialized
  use strict arg vibrationSystemArg, modeArg, pickupArg, circuitArg, clockArg, nominalStepArg
  vibrationSystem=vibrationSystemArg
  mode=modeArg
  pickup=pickupArg
  circuit=circuitArg
  clock=clockArg
  nominalStep=.RexxTronicsUnits~typed(nominalStepArg,.Units~second,'vibration coupling timestep')
  if nominalStep~canonicalValue<=0 then raise syntax 93.900 array('vibration coupling timestep must be positive')
  electricalStepper=circuit~newTransientStepper(clock)
  stepCount=0
  initialized=.false

::method assertAligned private
  expose vibrationSystem clock electricalStepper initialized
  p=.RexxTronicsUnits~timePicoseconds(.Units~q(vibrationSystem~time,.Units~second))
  if clock~nowPs<>p then raise syntax 93.900 array('Physics vibration time and Rexx-tronics SimulationClock are not aligned')
  if initialized & electricalStepper~currentPs<>clock~nowPs then raise syntax 93.900 array('vibration electrical transient history is not aligned')
  return .true

::method begin
  expose vibrationSystem mode pickup electricalStepper nominalStep initialized
  if initialized then return electricalStepper~lastSolution
  self~assertAligned
  pickup~sampleMode(mode,.Units~q(vibrationSystem~time,.Units~second),'initial Physics vibration state')
  initial=electricalStepper~begin(nominalStep)
  initialized=.true
  return initial

::method step
  expose vibrationSystem mode pickup electricalStepper nominalStep stepCount initialized
  numeric digits 50
  use strict arg worldForce=.nil, deltaTime=.nil
  if deltaTime==.nil then dt=nominalStep
  else dt=.RexxTronicsUnits~typed(deltaTime,.Units~second,'vibration coupling timestep')
  dtSeconds=dt~in(.Units~second)
  if dtSeconds<=0 then raise syntax 93.900 array('vibration coupling timestep must be positive')
  if \initialized then self~begin
  self~assertAligned
  start=vibrationSystem~time
  if worldForce<>.nil then mode~applyWorldForce(worldForce)
  vibrationSystem~step(dtSeconds)
  obs=pickup~sampleMode(mode,.Units~q(vibrationSystem~time,.Units~second))
  solution=electricalStepper~step(dt)
  self~assertAligned
  stepCount+=1
  return .VibrationElectricalCouplingStep~new(start,vibrationSystem~time,obs,solution)

::method runFor
  expose nominalStep
  numeric digits 50
  use strict arg duration
  remainingPs=.RexxTronicsUnits~timePicoseconds(duration)
  if remainingPs<=0 then raise syntax 93.900 array('vibration coupling duration must be positive')
  stepPs=.RexxTronicsUnits~timePicoseconds(nominalStep)
  last=.nil
  do while remainingPs>0
    actualPs=stepPs
    if actualPs>remainingPs then actualPs=remainingPs
    last=self~step(.nil,.Units~q(actualPs / .SimTime~PS_PER_S,.Units~second))
    remainingPs-=actualPs
  end
  return last

::method result
  expose electricalStepper
  return electricalStepper~result

::requires 'RexxTronicsDC.cls'
::requires 'RexxTronicsTime.cls'
::requires 'RotatingVibration.cls'
