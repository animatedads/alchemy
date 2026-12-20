/* Explicit comparison of two voltage observations. Context is supplied by the
 * experiment coordinator; this class does not infer or certify provenance.
 */
::class RexxTronicsMeasurementContext public
::attribute methodName get
::attribute startPs get
::attribute endPs get
::attribute excitation get
::attribute solver get
::attribute baseline get
::method init
  expose methodName startPs endPs excitation solver baseline
  use strict arg methodArg,startArg,endArg,excitationArg,solverArg,baselineArg
  methodName=methodArg~string
  startPs=.RexxTronicsUnits~timePicoseconds(startArg)
  endPs=.RexxTronicsUnits~timePicoseconds(endArg)
  excitation=excitationArg~string
  solver=solverArg~string
  baseline=baselineArg
  if methodName='' | excitation='' | solver='' | baseline==.nil then -
    raise syntax 93.900 array('comparison context requires method, excitation, solver and baseline')
  if startPs<0 | endPs<startPs then -
    raise syntax 93.900 array('invalid measurement window')
::method matches
  expose methodName startPs endPs excitation solver baseline
  use strict arg other
  if \other~isA(.RexxTronicsMeasurementContext) then return .false
  return methodName==other~methodName & startPs=other~startPs & endPs=other~endPs & -
    excitation==other~excitation & solver==other~solver & baseline==other~baseline

::class RexxTronicsVoltageComparison public
::attribute reference get
::attribute candidate get
::attribute delta get
::attribute context get
::method init
  expose reference candidate delta context
  numeric digits 50
  use strict arg referenceArg,candidateArg,contextArg
  reference=referenceArg; candidate=candidateArg
  delta=.Units~q(candidate~in(.Units~volt)-reference~in(.Units~volt),.Units~volt)
  context=contextArg

::class RexxTronicsVoltageComparator public
::method compare class
  numeric digits 50
  use strict arg reference,candidate,referenceContext,candidateContext
  if \referenceContext~isA(.RexxTronicsMeasurementContext) then -
    raise syntax 93.900 array('typed measurement context required')
  if \referenceContext~matches(candidateContext) then -
    raise syntax 93.900 array('measurement contexts differ')
  if \reference~isA(.RexxTronicsExperimentObservation) | -
     \candidate~isA(.RexxTronicsExperimentObservation) then -
    raise syntax 93.900 array('experiment observations required')
  a=reference~value; b=candidate~value
  if \a~isA(.UnitQuantity) | \b~isA(.UnitQuantity) then -
    raise syntax 93.900 array('typed voltage quantities required')
  /* Units rejects incompatible dimensions before a result is constructed. */
  va=a~in(.Units~volt); vb=b~in(.Units~volt)
  return .RexxTronicsVoltageComparison~new(a,b,referenceContext)

::requires 'RexxTronicsIntentions.cls'
