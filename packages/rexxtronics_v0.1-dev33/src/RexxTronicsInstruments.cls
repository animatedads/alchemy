/* Rexx-tronics renderer-neutral electrical instrumentation v0.1-dev25.
 * Instruments are simulation objects.  Renderers observe their typed state;
 * they do not own measurement truth or movement continuation state.
 */

::class MeterMovementFreezeState public
::method init
  expose _position _velocity _reading
  use strict arg position,velocity,reading
  _position=position; _velocity=velocity; _reading=reading
::method position; expose _position; return _position
::method velocity; expose _velocity; return _velocity
::method reading; expose _reading; return _reading

/* A finite-input-resistance voltmeter with a damped normalized movement.
 * The two terminals are electrically real: connecting the meter loads the
 * circuit.  movementPosition is 0..1 of full scale and is renderer-neutral.
 */
::class VoltageMeter subclass Resistor public
::attribute fullScaleVolts get
::attribute naturalFrequencyHz get
::attribute dampingRatio get
::attribute movementPosition get
::attribute movementVelocity get
::attribute readingVolts get

::method init
  expose fullScaleVolts naturalFrequencyHz dampingRatio movementPosition movementVelocity readingVolts
  use strict arg idArg, fullScaleArg, inputResistanceArg='10 MOhm', naturalFrequencyArg=2, dampingArg=0.75
  self~init:super(idArg,inputResistanceArg,0,1000000000,'VOLTAGE_METER')
  fullScaleVolts=.RexxTronicsUnits~canonical(fullScaleArg,.Units~volt,'meter full scale')
  if fullScaleVolts<=0 then raise syntax 93.900 array('meter full scale must be positive')
  naturalFrequencyHz=naturalFrequencyArg+0
  dampingRatio=dampingArg+0
  if naturalFrequencyHz<=0 then raise syntax 93.900 array('meter natural frequency must be positive')
  if dampingRatio<0 then raise syntax 93.900 array('meter damping ratio must not be negative')
  movementPosition=0; movementVelocity=0; readingVolts=0

::method inputResistance
  expose resistanceOhms
  return .Units~q(resistanceOhms,.Units~ohm)

::method reading
  expose readingVolts
  return .Units~q(readingVolts,.Units~volt)

::method indicatedVoltage
  expose movementPosition fullScaleVolts
  return .Units~q(movementPosition*fullScaleVolts,.Units~volt)

::method normalizedIndication
  expose movementPosition
  return movementPosition

::method sample private
  expose readingVolts
  use strict arg solution
  readingVolts=solution~voltage(self~pin('A')~net)-solution~voltage(self~pin('B')~net)
  return readingVolts

::method dcUpdate
  expose movementPosition movementVelocity fullScaleVolts
  use strict arg solution
  self~dcUpdate:super(solution)
  v=self~sample(solution)
  target=abs(v)/fullScaleVolts
  if target>1 then target=1
  movementPosition=target; movementVelocity=0
  return .true

::method transientUpdate
  expose movementPosition movementVelocity fullScaleVolts naturalFrequencyHz dampingRatio
  numeric digits 50
  use strict arg solution,deltaSeconds,timePs
  /* Preserve the resistor's electrical current/power update without invoking
   * this class's DC snap-to-target behaviour. */
  resistance=self~resistanceOhms
  va=solution~voltage(self~pin('A')~net); vb=solution~voltage(self~pin('B')~net)
  i=(va-vb)/resistance; p=i*i*resistance
  solution~setCurrent(self,i); solution~setPower(self,p)
  v=self~sample(solution)
  target=abs(v)/fullScaleVolts; if target>1 then target=1
  omega=2*.MeterMath~pi*naturalFrequencyHz
  acceleration=omega*omega*(target-movementPosition)-2*dampingRatio*omega*movementVelocity
  movementVelocity=movementVelocity+acceleration*deltaSeconds
  movementPosition=movementPosition+movementVelocity*deltaSeconds
  if movementPosition<0 then movementPosition=0
  if movementPosition>1 then movementPosition=1
  return .true

::method checkpointSchema
  return 'rexxtronics.instrument.voltmeter/0.1'
::method exportContinuationState
  expose movementPosition movementVelocity readingVolts
  return .MeterMovementFreezeState~new(movementPosition,movementVelocity,readingVolts)
::method restoreContinuationState
  expose movementPosition movementVelocity readingVolts
  use strict arg state
  if state==.nil then raise syntax 93.900 array('voltage meter continuation state required',self~id)
  movementPosition=state~position; movementVelocity=state~velocity; readingVolts=state~reading
  return self

::class MeterMath public
::method pi class
  return 3.1415926535897932384626433832795028841971693993751

::requires 'RexxTronicsDC.cls'
