/* Rexx-tronics v0.1-dev20
 * Optional ooRexx Materials v0.1-dev5 integration.
 *
 * Materials owns reusable substance/property data. Rexx-tronics consumes
 * those properties only where an explicit electrical model needs them.
 */

::class RexxTronicsMaterialRoleBinding public
::attribute partDefinition get
::attribute role get
::attribute catalogToken get
::attribute materialDefinition get

::method init
  expose partDefinition role catalogToken materialDefinition
  use strict arg partArg, roleArg, materialArg
  partArg~validate
  materialArg~validate
  token = partArg~material(roleArg)
  if token == .nil then raise syntax 93.900 array('part has no material role ' || roleArg)
  partDefinition = partArg
  role = roleArg~string~upper
  catalogToken = token
  materialDefinition = materialArg

::method authoritySummary
  expose partDefinition role catalogToken materialDefinition
  d=.directory~new
  d['PART_ID']=partDefinition~id
  d['ROLE']=role
  d['PART_MATERIAL_TOKEN']=catalogToken
  d['MATERIAL_ID']=materialDefinition~id
  d['PART_AUTHORITY']='OOREXX_COMMON_PARTS'
  d['MATERIAL_AUTHORITY']='OOREXX_MATERIALS'
  d['ELECTRICAL_BEHAVIOUR_AUTHORITY']='REXXTRONICS'
  return d


::class RexxTronicsMaterialResolver public
/* Materials dev5 and Parts dev10 now share exact material IDs for most roles.
 * Resolve those IDs directly first.  A small alias bridge remains only for
 * older peer definitions.  Unknown names still fail closed; no broader family
 * substitution is performed: the explicit legacy token copper-alloy maps only to Materials' CU-ALLOY-GENERIC, never to C110 copper. */
::method tryResolveToken class
  use strict arg tokenArg
  if tokenArg == .nil then return .nil
  token = tokenArg~string
  direct = .CommonMaterials~byId(token)
  if direct <> .nil then return direct
  key = token~upper
  select
    when key = 'COPPER' then return .CommonMaterials~copper
    when key = 'SILICON' then return .CommonMaterials~silicon
    when key = 'FERRITE-GENERIC' then return .CommonMaterials~ferrite
    when key = 'EPOXY' then return .CommonMaterials~epoxy
    when key = 'CARBON-COMPOSITION' then return .CommonMaterials~carbonComposition
    when key = 'COPPER-ALLOY' then return .CommonMaterials~copperAlloy
    when key = 'POLYMER-GENERIC' then return .nil
    otherwise return .nil
  end

::method resolveToken class
  use strict arg tokenArg
  m=self~tryResolveToken(tokenArg)
  if m == .nil then raise syntax 93.900 array('no explicit Common Materials mapping for token ' || tokenArg)
  return m

::method bindPartRole class
  use strict arg partDefinition, role
  token=partDefinition~material(role)
  if token == .nil then raise syntax 93.900 array('part has no material role ' || role)
  return .RexxTronicsMaterialRoleBinding~new(partDefinition, role, self~resolveToken(token))

::method bindAllPartRoles class
  use strict arg partDefinition
  partDefinition~validate
  out=.directory~new
  do role over partDefinition~materials
    token=partDefinition~materials[role]
    if token == .nil | token = '' then iterate
    out[role]=.RexxTronicsMaterialRoleBinding~new(partDefinition,role,self~resolveToken(token))
  end
  return out

::method unresolvedPartRoles class
  use strict arg partDefinition
  missing=.array~new
  do role over partDefinition~materials
    token=partDefinition~materials[role]
    if token == .nil | token = '' then iterate
    if self~tryResolveToken(token) == .nil then missing~append(role || '=' || token)
  end
  return missing


::class MaterialResistiveConductor subclass TwoTerminalComponent public
::attribute materialDefinition get
::attribute lengthMetres get
::attribute areaSquareMetres get
::attribute resistivityOhmMetres get
::attribute resistanceOhms get
::attribute lastCurrentAmps get
::attribute lastPowerWatts get

::method init
  expose materialDefinition lengthMetres areaSquareMetres resistivityOhmMetres resistanceOhms lastCurrentAmps lastPowerWatts
  numeric digits 50
  use strict arg idArg, materialArg, lengthArg, areaArg
  materialArg~validate
  if \materialArg~hasProperty('ELECTRICAL_RESISTIVITY') then raise syntax 93.900 array('material ' || materialArg~id || ' has no ELECTRICAL_RESISTIVITY property')
  lengthMetres = .RexxTronicsUnits~canonical(lengthArg, .Units~metre, 'conductor length')
  areaSquareMetres = .RexxTronicsUnits~canonical(areaArg, .Units~squareMetre, 'conductor cross-sectional area')
  if lengthMetres <= 0 | areaSquareMetres <= 0 then raise syntax 93.900 array('conductor length and area must be positive')
  resistivityOhmMetres = .RexxTronicsUnits~canonical(materialArg~quantity('ELECTRICAL_RESISTIVITY'), .Units~ohm * .Units~metre, 'material electrical resistivity')
  if resistivityOhmMetres <= 0 then raise syntax 93.900 array('electrical resistivity must be positive')
  resistanceOhms = resistivityOhmMetres * lengthMetres / areaSquareMetres
  materialDefinition = materialArg
  lastCurrentAmps = 0
  lastPowerWatts = 0
  self~init:super(idArg, 'MATERIAL_CONDUCTOR', 'A', 'B')

::method material
  expose materialDefinition
  return materialDefinition

::method length
  expose lengthMetres
  return .Units~q(lengthMetres, .Units~metre)

::method area
  expose areaSquareMetres
  return .Units~q(areaSquareMetres, .Units~squareMetre)

::method resistivity
  expose resistivityOhmMetres
  return .Units~q(resistivityOhmMetres, .Units~ohm * .Units~metre)

::method resistance
  expose resistanceOhms
  return .Units~q(resistanceOhms, .Units~ohm)

::method current
  expose lastCurrentAmps
  return .Units~q(lastCurrentAmps, .Units~ampere)

::method power
  expose lastPowerWatts
  return .Units~q(lastPowerWatts, .Units~watt)

::method dcStamp
  expose resistanceOhms
  use strict arg context
  context~stampConductance(self~pin('A'), self~pin('B'), 1 / resistanceOhms)
  return .true

::method dcUpdate
  expose resistanceOhms lastCurrentAmps lastPowerWatts
  numeric digits 50
  use strict arg solution
  va=solution~voltage(self~pin('A')~net)
  vb=solution~voltage(self~pin('B')~net)
  lastCurrentAmps=(va-vb)/resistanceOhms
  lastPowerWatts=lastCurrentAmps*lastCurrentAmps*resistanceOhms
  solution~setCurrent(self,lastCurrentAmps)
  solution~setPower(self,lastPowerWatts)
  return .true

::requires 'RexxTronicsDC.cls'
::requires 'MaterialsCatalog.cls'
