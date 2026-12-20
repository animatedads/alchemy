/* Rexx-tronics v0.1-dev20
 * Optional ooRexx Common Parts v0.1-dev10 integration.
 *
 * Common Parts owns reusable part identity, rated/default parameters,
 * material/package/manufacturing metadata, assemblies and provenance.
 * Rexx-tronics owns electrical behaviour and circuit solving.
 *
 * Common Parts dev10's standard bench now contains both electrical and purely
 * mechanical/manufacturing definitions.  Rexx-tronics therefore distinguishes
 * definitions it can instantiate electrically from definitions it merely
 * retains as peer-authority catalogue objects; unsupported families are never
 * silently coerced into electrical components.
 */

::class RexxTronicsPartBinding public
::attribute definition get
::attribute component get
::attribute instanceId get
::attribute catalogPartId get
::attribute family get
::attribute modelGrade get
::attribute provenance get

::method init
  expose definition component instanceId catalogPartId family modelGrade provenance
  use strict arg definitionArg, componentArg, instanceIdArg
  if definitionArg == .nil then raise syntax 93.900 array('part definition must not be nil')
  if componentArg == .nil then raise syntax 93.900 array('instantiated component must not be nil')
  definitionArg~validate
  definition = definitionArg
  component = componentArg
  instanceId = instanceIdArg~string
  catalogPartId = definition~id
  family = definition~family
  modelGrade = definition~modelGrade
  provenance = definition~provenance
  if instanceId = '' then raise syntax 93.900 array('part instance id must not be empty')

::method parameter
  expose definition
  use strict arg name
  return definition~parameter(name)

::method materialToken
  expose definition
  use strict arg role
  return definition~material(role)

::method geometry
  expose definition
  return definition~geometry

::method manufacturing
  expose definition
  return definition~manufacturing

::method authoritySummary
  expose catalogPartId family modelGrade
  d=.directory~new
  d['CATALOG_PART_ID']=catalogPartId
  d['FAMILY']=family
  d['MODEL_GRADE']=modelGrade
  d['IDENTITY_AUTHORITY']='OOREXX_COMMON_PARTS'
  d['BEHAVIOUR_AUTHORITY']='REXXTRONICS'
  return d


/* Projection result for mixed peer catalogues.  Definitions Rexx-tronics does
 * not electrically model remain available unchanged under unsupported rather
 * than causing a broad catalogue projection to fail or being misrepresented.
 */
::class RexxTronicsCatalogProjection public
::attribute bindings get
::attribute unsupported get
::attribute sourceCount get

::method init
  expose bindings unsupported sourceCount
  use strict arg bindingsArg, unsupportedArg, sourceCountArg
  bindings=bindingsArg
  unsupported=unsupportedArg
  sourceCount=sourceCountArg+0

::method bindingCount
  expose bindings
  return bindings~items

::method unsupportedCount
  expose unsupported
  return unsupported~items

::method projectedCount
  return self~bindingCount

::method accountedCount
  return self~bindingCount + self~unsupportedCount

::method complete
  expose sourceCount
  return self~accountedCount = sourceCount


::class RexxTronicsPartsBridge public

::method instantiate class
  use strict arg definition, instanceId
  definition~validate
  self~assertSupportedFamily(definition~family)
  component = self~instantiateComponentDefinition(definition, instanceId)
  return .RexxTronicsPartBinding~new(definition, component, instanceId)

::method normalizeQuantityToken class private
  use strict arg value
  parse var value magnitude unit rest
  /* Units dev4 spells the milliohm token 'mohm'. Common Parts currently writes
     'mOhm'. Preserve the part definition unchanged and normalize only at the
     consumer boundary. */
  if unit == 'mOhm' then return magnitude 'mohm' rest
  return value

::method instantiateComponentDefinition class private
  use strict arg definition, instanceId
  family=definition~family
  select
    when family='RESISTOR' then return .Resistor~new(instanceId,definition~parameter('RESISTANCE'),definition~parameter('TOLERANCE'),definition~parameter('POWER'))
    when family='CAPACITOR' then return .Capacitor~new(instanceId,definition~parameter('CAPACITANCE'))
    when family='DIODE' then return .Diode~new(instanceId,definition~parameter('FORWARD_VOLTAGE_MODEL'),definition~parameter('ON_RESISTANCE_MODEL'),definition~parameter('OFF_RESISTANCE_MODEL'))
    when family='ZENER' then return .ZenerDiode~new(instanceId,definition~parameter('BREAKDOWN_MODEL'),definition~parameter('FORWARD_VOLTAGE_MODEL'),definition~parameter('ON_RESISTANCE_MODEL'),definition~parameter('REVERSE_RESISTANCE_MODEL'))
    when family='LED' then return .LED~new(instanceId,definition~parameter('FORWARD_VOLTAGE_MODEL'),definition~parameter('ON_RESISTANCE_MODEL'),definition~parameter('LIGHT_THRESHOLD'),.nil,definition~parameter('WAVELENGTH'))
    when family='INDUCTOR' then return .Inductor~new(instanceId,definition~parameter('INDUCTANCE'),definition~parameter('INITIAL_CURRENT'))
    when family='POTENTIOMETER' then return .Potentiometer~new(instanceId,definition~parameter('RESISTANCE'),definition~parameter('POSITION'))
    when family='SWITCH' then return .Switch~new(instanceId,definition~parameter('CLOSED'),self~normalizeQuantityToken(definition~parameter('CLOSED_RESISTANCE')),definition~parameter('OPEN_RESISTANCE'))
    when family='BJT' then return .BipolarJunctionTransistor~new(instanceId,definition~parameter('POLARITY'),definition~parameter('BETA_MODEL'),definition~parameter('FORWARD_VOLTAGE_MODEL'),definition~parameter('BASE_ON_RESISTANCE_MODEL'),definition~parameter('SATURATION_VOLTAGE_MODEL'),definition~parameter('SATURATION_RESISTANCE_MODEL'),definition~parameter('OFF_RESISTANCE_MODEL'))
    when family='SEVEN_SEGMENT_DISPLAY' then return .SevenSegmentDisplay~new(instanceId,definition~parameter('COMMON_TYPE'),definition~parameter('FORWARD_VOLTAGE_MODEL'),definition~parameter('SEGMENT_RESISTANCE_MODEL'),definition~parameter('LIGHT_THRESHOLD'),definition~parameter('OFF_RESISTANCE_MODEL'))
    otherwise raise syntax 93.900 array('Common Parts family not yet mapped into Rexx-tronics: ' || family)
  end

::method instantiateComponent class
  use strict arg definition, instanceId
  return self~instantiate(definition, instanceId)~component

::method supportedFamilies class
  return .array~of('RESISTOR','CAPACITOR','DIODE','ZENER','LED','INDUCTOR','POTENTIOMETER','SWITCH','BJT','SEVEN_SEGMENT_DISPLAY')

::method canInstantiateFamily class
  use strict arg familyArg
  family=familyArg~string~upper
  do candidate over self~supportedFamilies
    if family = candidate then return .true
  end
  return .false

::method canInstantiate class
  use strict arg definition
  if definition == .nil then return .false
  return self~canInstantiateFamily(definition~family)

::method assertSupportedFamily class
  use strict arg familyArg
  if self~canInstantiateFamily(familyArg) then return .true
  raise syntax 93.900 array('Common Parts family not yet mapped into Rexx-tronics: ' || familyArg)

/* Project any caller-supplied directory of PartDefinition objects without
 * losing unsupported peer definitions.  This is the preferred boundary for
 * mixed Parts dev10 catalogues and assemblies. */
::method projectDefinitions class
  use strict arg definitions
  bindings=.directory~new
  unsupported=.directory~new
  sourceCount=0
  do key over definitions
    sourceCount+=1
    definition=definitions[key]
    if self~canInstantiate(definition) then bindings[key]=self~instantiate(definition,key)
    else unsupported[key]=definition
  end
  return .RexxTronicsCatalogProjection~new(bindings,unsupported,sourceCount)

/* Explicit electrical-only bench construction.  Kept independent of
 * CommonParts~standardBenchSet because Parts dev10 mixes mechanical definitions
 * into that set and, in the supplied archive, currently contains an upstream
 * metricBolt construction defect before the mixed directory can be returned.
 * No Common Parts source is patched here. */
::method standardElectricalDefinitions class
  d=.directory~new
  d['R_1K_5_025W']=.CommonParts~resistor('1 kohm','5','0.25 W','R-1K-5-025W')
  d['R_10K_5_025W']=.CommonParts~resistor('10 kohm','5','0.25 W','R-10K-5-025W')
  d['C_100NF_50V']=.CommonParts~capacitor('100 nF','50 V','FR4-GENERIC','C-100NF-50V')
  d['C_10UF_25V']=.CommonParts~capacitor('10 uF','25 V','electrolytic','C-10UF-25V')
  d['1N4148']=.CommonParts~diode1N4148
  d['1N4007']=.CommonParts~diode1N4007
  d['LED_RED_5MM']=.CommonParts~ledRed5mm
  d['ZENER_5V1']=.CommonParts~zener5V1
  d['L_10MH']=.CommonParts~inductor('10 mH','0.1 A','L-10MH')
  d['POT_10K']=.CommonParts~potentiometer('10 kOhm',0.5,'POT-10K')
  d['SW_SPST']=.CommonParts~switchSPST(.false,'SW-SPST')
  d['2N2222']=.CommonParts~transistor2N2222
  d['7SEG_RED_CC']=.CommonParts~sevenSegmentRed
  return d

::method standardBenchBindings class
  return self~projectDefinitions(self~standardElectricalDefinitions)~bindings

::method standardElectricalProjection class
  return self~projectDefinitions(self~standardElectricalDefinitions)

::requires 'PartsCatalog.cls'

/* Laser parts need more behavioural evidence than the catalogue alone carries.
 * The Common Parts reference gives one optical operating point and package
 * metadata; an explicit current->optical-power curve plus an electrical slope
 * resistance are therefore required before Rexx-tronics will instantiate the
 * emitting junction.  The catalogue's third terminal is intentionally not
 * guessed into a monitor-photodiode pinout.
 */
::class RexxTronicsCatalogLaserFactory public
::method bindDiode class
  use strict arg definition, instanceId, emissionCurve, onResistanceArg, offResistanceArg=1000000000000
  definition~validate
  if definition~family <> 'LASER_DIODE' then raise syntax 93.900 array('laser binding requires LASER_DIODE part definition')
  if \emissionCurve~isA(.CurrentOpticalPowerCurve) then raise syntax 93.900 array('catalog laser binding requires CurrentOpticalPowerCurve')
  refCurrent=definition~parameter('DRIVE_CURRENT_REFERENCE')
  refPower=definition~parameter('OPTICAL_OUTPUT_REFERENCE')
  if \emissionCurve~containsPoint(refCurrent,refPower) then -
    raise syntax 93.900 array('laser emission curve must contain the catalogue reference current/output point')
  wavelength=definition~parameter('NOMINAL_WAVELENGTH')
  parse var wavelength magnitude unit rest
  if unit~upper='NM' then wavelength=.Units~q(magnitude,.Units~nanometre)
  component=.CalibratedLaserDiode~new(instanceId,definition~parameter('FORWARD_VOLTAGE_REFERENCE'),onResistanceArg,emissionCurve,wavelength,offResistanceArg,definition)
  return .RexxTronicsPartBinding~new(definition,component,instanceId)

::requires 'RexxTronicsOptoelectronics.cls'
