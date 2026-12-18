/* Rexx-tronics v0.1-dev20
 * Optional join boundary with ooRexx Physical Manufacturing v0.1-dev2.
 *
 * The join retains one authoritative Common Parts PartDefinition object.
 * Rexx-tronics owns electrical behaviour; Physical Manufacturing owns machine
 * interpretation and finite-force motion. Neither copies the part identity.
 */

::class RexxTronicsManufacturedPartBinding public
::attribute electricalBinding get
::attribute physicalProjection get
::attribute definition get
::attribute component get
::attribute instanceId get
::attribute partId get

::method init
  expose electricalBinding physicalProjection definition component instanceId partId
  use strict arg electricalArg, physicalArg
  if electricalArg == .nil | physicalArg == .nil then raise syntax 93.900 array('electrical and physical bindings are required')
  if electricalArg~definition \== physicalArg~definition then raise syntax 93.900 array('electrical and manufacturing projections must retain the same PartDefinition object')
  if electricalArg~instanceId <> physicalArg~instanceId then raise syntax 93.900 array('electrical and manufacturing projections must use the same instance id')
  electricalBinding=electricalArg
  physicalProjection=physicalArg
  definition=electricalArg~definition
  component=electricalArg~component
  instanceId=electricalArg~instanceId
  partId=definition~id

::method authoritySummary
  expose partId instanceId
  d=.directory~new
  d['PART_ID']=partId
  d['INSTANCE_ID']=instanceId
  d['IDENTITY_AUTHORITY']='OOREXX_COMMON_PARTS'
  d['ELECTRICAL_AUTHORITY']='REXXTRONICS'
  d['MACHINE_PHYSICS_AUTHORITY']='OOREXX_PHYSICAL_MANUFACTURING'
  return d


::class RexxTronicsManufacturingBridge public
::method project class
  use strict arg definition, instanceId, mass, sizeX, sizeY, sizeZ, role='PAYLOAD'
  electrical=.RexxTronicsPartsBridge~instantiate(definition,instanceId)
  physical=.MachinePartFactory~project(definition,instanceId,mass,sizeX,sizeY,sizeZ,role)
  return .RexxTronicsManufacturedPartBinding~new(electrical,physical)

::method movingAxisExperiment class
  use strict arg carriageProjection, payloadBindings, kp=800, kd=45, maxForce=80
  p=.array~new
  if payloadBindings <> .nil then do b over payloadBindings
    if b~class == .RexxTronicsManufacturedPartBinding then p~append(b~physicalProjection)
    else p~append(b)
  end
  return .MachinePartFactory~movingAxisExperiment(carriageProjection,p,kp,kd,maxForce)

::requires 'RexxTronicsParts.cls'
::requires 'MachineDynamics.cls'
