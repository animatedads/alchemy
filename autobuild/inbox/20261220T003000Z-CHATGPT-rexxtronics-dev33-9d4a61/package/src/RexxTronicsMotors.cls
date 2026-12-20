/* Rexx-tronics v0.1-dev20
 * Common Parts -> Rexx-tronics -> Physics brushed-DC motor integration.
 *
 * Common Parts owns reusable motor identity and catalogue ratings.
 * Rexx-tronics owns the terminal electrical network. Physics owns reciprocal
 * torque/back-EMF conversion and rotor mechanics.
 *
 * The supplied generic DC-motor definition provides nominal voltage, stall
 * current and no-load speed but not a winding inductance or torque/back-EMF
 * constant.  This bridge therefore derives only the effective stalled
 * armature resistance R=Vnom/Istall.  Motor constant and optional inductance
 * remain explicit caller inputs; no no-load-current/drag assumptions are
 * silently used to invent them.
 */

::class CatalogBrushedDCMotorBinding public
::attribute definition get
::attribute instanceId get
::attribute transducer get
::attribute armatureResistance get
::attribute armatureInductor get
::attribute backEmfSource get
::attribute driveBridge get
::attribute effectiveResistanceOhms get
::attribute nominalVoltageVolts get
::attribute stallCurrentAmps get
::attribute installed get

::method init
  expose definition instanceId transducer armatureResistance armatureInductor backEmfSource driveBridge effectiveResistanceOhms nominalVoltageVolts stallCurrentAmps installed resistanceEvidence
  numeric digits 50
  use strict arg definitionArg, instanceIdArg, transducerArg, armatureInductanceArg=.nil, resistanceOverrideArg=.nil
  definitionArg~validate
  if definitionArg~family <> 'DC_MOTOR' then raise syntax 93.900 array('CatalogBrushedDCMotorBinding requires a DC_MOTOR PartDefinition')
  if \transducerArg~hasMethod('BACKEMFQUANTITY') | \transducerArg~hasMethod('APPLYDRIVE') then -
      raise syntax 93.900 array('catalog DC motor requires a reciprocal Physics rotary electromechanical transducer')

  definition=definitionArg
  instanceId=instanceIdArg~string
  if instanceId='' then raise syntax 93.900 array('motor instance id must not be empty')
  transducer=transducerArg

  nominalVoltageVolts=.RexxTronicsUnits~canonical(definition~parameter('NOMINAL_VOLTAGE'),.Units~volt,'motor nominal voltage')
  stallCurrentAmps=.RexxTronicsUnits~canonical(definition~parameter('STALL_CURRENT'),.Units~ampere,'motor stall current')
  if nominalVoltageVolts<=0 | stallCurrentAmps<=0 then raise syntax 93.900 array('motor nominal voltage and stall current must be positive')

  if resistanceOverrideArg == .nil then do
    effectiveResistanceOhms=nominalVoltageVolts/stallCurrentAmps
    resistanceEvidence='DERIVED_EFFECTIVE_STALL_R=VNOM/ISTALL'
  end
  else do
    effectiveResistanceOhms=.RexxTronicsUnits~canonical(resistanceOverrideArg,.Units~ohm,'motor effective armature resistance')
    if effectiveResistanceOhms<=0 then raise syntax 93.900 array('motor effective armature resistance must be positive')
    resistanceEvidence='EXPLICIT_CALLER_MODEL'
  end

  armatureResistance=.Resistor~new(instanceId||'.RW',.Units~q(effectiveResistanceOhms,.Units~ohm))
  if armatureInductanceArg == .nil then armatureInductor=.nil
  else do
    l=.RexxTronicsUnits~canonical(armatureInductanceArg,.Units~henry,'motor armature inductance')
    if l<=0 then raise syntax 93.900 array('motor armature inductance must be positive when supplied')
    armatureInductor=.Inductor~new(instanceId||'.LW',.Units~q(l,.Units~henry),'0 A')
  end
  backEmfSource=.PhysicsBackEmfSource~new(instanceId||'.EMF',transducer)
  driveBridge=.PhysicsElectromechanicalDriveBridge~new(backEmfSource)
  installed=.false

::method nominalVoltage
  expose nominalVoltageVolts
  return .Units~q(nominalVoltageVolts,.Units~volt)

::method stallCurrent
  expose stallCurrentAmps
  return .Units~q(stallCurrentAmps,.Units~ampere)

::method effectiveArmatureResistance
  expose effectiveResistanceOhms
  return .Units~q(effectiveResistanceOhms,.Units~ohm)

::method resistanceEvidence
  expose resistanceEvidence
  return resistanceEvidence

::method install
  expose instanceId armatureResistance armatureInductor backEmfSource installed
  use strict arg circuit, positiveNet='VCC', negativeNet='GND'
  if installed then raise syntax 93.900 array('catalog motor binding already installed')
  circuit~add(armatureResistance)
  if armatureInductor <> .nil then circuit~add(armatureInductor)
  circuit~add(backEmfSource)

  circuit~connect(positiveNet,armatureResistance~pin('A'))
  if armatureInductor == .nil then do
    circuit~connect(instanceId||'_R_EMF',.array~of(armatureResistance~pin('B'),backEmfSource~positive))
  end
  else do
    circuit~connect(instanceId||'_R_L',.array~of(armatureResistance~pin('B'),armatureInductor~pin('A')))
    circuit~connect(instanceId||'_L_EMF',.array~of(armatureInductor~pin('B'),backEmfSource~positive))
  end
  circuit~connect(negativeNet,backEmfSource~negative)
  installed=.true
  return self

::method currentFrom
  expose backEmfSource
  use strict arg solution
  return solution~currentQuantity(backEmfSource)

::method authoritySummary
  expose definition instanceId resistanceEvidence
  d=.directory~new
  d['PART_ID']=definition~id
  d['INSTANCE_ID']=instanceId
  d['PART_AUTHORITY']='OOREXX_COMMON_PARTS'
  d['ELECTRICAL_AUTHORITY']='REXXTRONICS'
  d['ELECTROMECHANICAL_AND_MECHANICS_AUTHORITY']='OOREXX_PHYSICS_WORLD'
  d['ARMATURE_RESISTANCE_MODEL']=resistanceEvidence
  d['MOTOR_CONSTANT_MODEL']='EXPLICIT_CALLER_INPUT'
  return d


::class RexxTronicsCatalogMotorFactory public
::method bindBrushedDC class
  use strict arg definition, instanceId, rotorState, statorFrame, axisLocal, motorConstantArg, armatureInductanceArg=.nil, reactionState=.nil, resistanceOverrideArg=.nil
  definition~validate
  if definition~family <> 'DC_MOTOR' then raise syntax 93.900 array('bindBrushedDC requires a DC_MOTOR PartDefinition')
  k=.RexxTronicsUnits~typed(motorConstantArg,.Units~newton*.Units~metre/.Units~ampere,'motor torque/back-EMF constant')
  transducer=.RotaryElectromechanicalTransducer~new(instanceId||'.CONVERTER',rotorState,statorFrame,axisLocal,k,reactionState)
  return .CatalogBrushedDCMotorBinding~new(definition,instanceId,transducer,armatureInductanceArg,resistanceOverrideArg)

::requires 'RexxTronicsElectromechanics.cls'
::requires 'PartsCatalog.cls'
