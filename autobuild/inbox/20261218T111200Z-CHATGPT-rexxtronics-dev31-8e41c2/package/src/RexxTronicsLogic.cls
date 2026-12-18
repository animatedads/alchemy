/* Rexx-tronics powered digital logic v0.1-dev20.
 *
 * Logic is electrically embedded: package supply pins are real pins, inputs
 * are interpreted from solved voltages, outputs have finite drive resistance,
 * and propagation delay is scheduled on the authoritative SimulationClock.
 * Default HC profile values are qualification parameters, not a datasheet
 * claim for every manufacturer's 74HC device. Exact part definitions may
 * replace them during datasheet ingestion.
 */

::class LogicTransitionEvidence public
::attribute timePs get
::attribute gate get
::attribute previousState get
::attribute newState get
::attribute cause get

::method init
  expose timePs gate previousState newState cause
  numeric digits 50
  use strict arg timeArg, gateArg, previousArg, newArg, causeArg=.nil
  timePs = .RexxTronicsUnits~timePicoseconds(timeArg)
  gate = gateArg + 0
  previousState = previousArg~string~upper
  newState = newArg~string~upper
  cause = causeArg


::class HCLogicProfile public
::attribute vilFraction get
::attribute vihFraction get
::attribute minimumSupplyVolts get
::attribute outputHighResistanceOhms get
::attribute outputLowResistanceOhms get
::attribute inputResistanceOhms get
::attribute highZResistanceOhms get
::attribute propagationDelayPs get

::method init
  expose vilFraction vihFraction minimumSupplyVolts outputHighResistanceOhms outputLowResistanceOhms inputResistanceOhms highZResistanceOhms propagationDelayPs
  numeric digits 50
  use strict arg vilArg=0.30, vihArg=0.70, minimumSupplyArg='2 V', highResistanceArg='50 Ohm', lowResistanceArg='50 Ohm', inputResistanceArg=1000000000000, highZResistanceArg=1000000000000, propagationDelayArg=8000
  vilFraction = .RexxTronicsUnits~ratio(vilArg, 'logic VIL/VCC fraction')
  vihFraction = .RexxTronicsUnits~ratio(vihArg, 'logic VIH/VCC fraction')
  minimumSupplyVolts = .RexxTronicsUnits~canonical(minimumSupplyArg, .Units~volt, 'logic minimum supply')
  outputHighResistanceOhms = .RexxTronicsUnits~canonical(highResistanceArg, .Units~ohm, 'logic high output resistance')
  outputLowResistanceOhms = .RexxTronicsUnits~canonical(lowResistanceArg, .Units~ohm, 'logic low output resistance')
  inputResistanceOhms = .RexxTronicsUnits~canonical(inputResistanceArg, .Units~ohm, 'logic input resistance')
  highZResistanceOhms = .RexxTronicsUnits~canonical(highZResistanceArg, .Units~ohm, 'logic high-Z resistance')
  propagationDelayPs = .RexxTronicsUnits~timePicoseconds(propagationDelayArg)
  if vilFraction < 0 | vihFraction > 1 | vilFraction >= vihFraction then raise syntax 93.900 array('logic threshold fractions must satisfy 0 <= VIL < VIH <= 1')
  if minimumSupplyVolts < 0 then raise syntax 93.900 array('logic minimum supply must not be negative')
  if outputHighResistanceOhms <= 0 | outputLowResistanceOhms <= 0 | inputResistanceOhms <= 0 | highZResistanceOhms <= 0 then raise syntax 93.900 array('logic resistances must be positive')
  if propagationDelayPs <= 0 then raise syntax 93.900 array('logic propagation delay must be positive')

::method propagationDelay
  expose propagationDelayPs
  numeric digits 50
  return .Units~q(propagationDelayPs / .SimTime~PS_PER_S, .Units~second)


::class QuadTwoInputLogicIC subclass ElectricalComponent public
::attribute logicFunction get
::attribute familyName get
::attribute partNumber get
::attribute profile get

::method init
  expose logicFunction familyName partNumber profile gateDefs outputStates desiredStates generations transitionTables lastOutputCurrents clockBound
  numeric digits 50
  use strict arg idArg, functionArg, partNumberArg, pinDefs, gateDefinitions, profileArg=.nil
  self~init:super(idArg, 'LOGIC_IC')
  logicFunction = functionArg~string~upper
  if logicFunction <> 'NAND' & logicFunction <> 'NOR' then raise syntax 93.900 array('supported quad logic functions are NAND and NOR')
  familyName = '74HC'
  partNumber = partNumberArg~string~upper
  if profileArg == .nil then profile = .HCLogicProfile~new
  else profile = profileArg
  do def over pinDefs
    self~definePin(def[1], def[2], def[3], def[4])
  end
  gateDefs = gateDefinitions
  if gateDefs~items <> 4 then raise syntax 93.900 array('quad logic IC requires exactly four gate definitions')
  outputStates = .array~new(4)
  desiredStates = .array~new(4)
  generations = .array~new(4)
  transitionTables = .array~new(4)
  lastOutputCurrents = .array~new(4)
  do i = 1 to 4
    outputStates[i] = 'HIGH_Z'
    desiredStates[i] = 'HIGH_Z'
    generations[i] = 0
    transitionTables[i] = .array~new
    lastOutputCurrents[i] = 0
  end
  clockBound = .nil

::method vcc
  return self~pin('VCC')

::method groundPin
  return self~pin('GND')

::method gateDefinition private
  expose gateDefs
  use strict arg gateNo
  n = gateNo + 0
  if n < 1 | n > gateDefs~items then raise syntax 93.900 array('gate number must be 1..4')
  return gateDefs[n]

::method inputA
  use strict arg gateNo
  d = self~gateDefinition(gateNo)
  return self~pin(d[1])

::method inputB
  use strict arg gateNo
  d = self~gateDefinition(gateNo)
  return self~pin(d[2])

::method output
  use strict arg gateNo
  d = self~gateDefinition(gateNo)
  return self~pin(d[3])

::method outputState
  expose outputStates
  use strict arg gateNo
  return outputStates[gateNo]

::method desiredOutputState
  expose desiredStates
  use strict arg gateNo
  return desiredStates[gateNo]

::method outputTransitions
  expose transitionTables
  use strict arg gateNo
  return transitionTables[gateNo]~copy

::method outputCurrent
  expose lastOutputCurrents
  use strict arg gateNo
  return .Units~q(lastOutputCurrents[gateNo], .Units~ampere)

::method inputIsFloating private
  use strict arg pin
  if pin~net == .nil then return .true
  useful = 0
  do p over pin~net~participants
    if p == pin then iterate
    if p~electricalType~upper <> 'DIGITAL_INPUT' then useful += 1
  end
  return useful = 0

::method supplyVolts private
  use strict arg solution
  vg = solution~voltage(self~groundPin~net)
  vv = solution~voltage(self~vcc~net)
  if vg == .nil | vv == .nil then return .nil
  return vv - vg

::method inputState private
  expose profile
  numeric digits 50
  use strict arg solution, pin
  if self~inputIsFloating(pin) then return 'UNDEFINED'
  vg = solution~voltage(self~groundPin~net)
  vv = solution~voltage(self~vcc~net)
  vi = solution~voltage(pin~net)
  if vg == .nil | vv == .nil | vi == .nil then return 'UNDEFINED'
  vdd = vv - vg
  if vdd < profile~minimumSupplyVolts then return 'UNPOWERED'
  lowLimit = vg + profile~vilFraction * vdd
  highLimit = vg + profile~vihFraction * vdd
  if vi <= lowLimit then return 'LOW'
  if vi >= highLimit then return 'HIGH'
  return 'UNDEFINED'

::method gateInputs
  use strict arg solution, gateNo
  return .array~of(self~inputState(solution, self~inputA(gateNo)), self~inputState(solution, self~inputB(gateNo)))

::method evaluateGate private
  expose logicFunction profile
  numeric digits 50
  use strict arg solution, gateNo
  vdd = self~supplyVolts(solution)
  if vdd == .nil then return 'HIGH_Z'
  if vdd < profile~minimumSupplyVolts then return 'HIGH_Z'
  ins = self~gateInputs(solution, gateNo)
  a = ins[1]
  b = ins[2]
  if a = 'UNPOWERED' | b = 'UNPOWERED' then return 'HIGH_Z'
  if logicFunction = 'NAND' then do
    if a = 'LOW' | b = 'LOW' then return 'HIGH'
    if a = 'HIGH' & b = 'HIGH' then return 'LOW'
    return 'UNDEFINED'
  end
  if a = 'HIGH' | b = 'HIGH' then return 'LOW'
  if a = 'LOW' & b = 'LOW' then return 'HIGH'
  return 'UNDEFINED'

::method stampInputLeakage private
  expose profile gateDefs
  use strict arg context
  seen = .directory~new
  g = 1 / profile~inputResistanceOhms
  do d over gateDefs
    do pinName over .array~of(d[1], d[2])
      key = pinName~upper
      if seen~hasIndex(key) then iterate
      seen[key] = .true
      context~stampConductance(self~pin(pinName), self~groundPin, g)
    end
  end
  return .true

::method stampOutputs private
  expose outputStates profile
  use strict arg context
  do i = 1 to 4
    y = self~output(i)
    state = outputStates[i]
    select
      when state = 'HIGH' then context~stampConductance(y, self~vcc, 1 / profile~outputHighResistanceOhms)
      when state = 'LOW' then context~stampConductance(y, self~groundPin, 1 / profile~outputLowResistanceOhms)
      otherwise context~stampConductance(y, self~groundPin, 1 / profile~highZResistanceOhms)
    end
  end
  return .true

::method dcStamp
  use strict arg context
  self~stampInputLeakage(context)
  self~stampOutputs(context)
  return .true

::method dcNeedsResolve
  expose outputStates desiredStates generations
  use strict arg solution
  changed = .false
  do i = 1 to 4
    desired = self~evaluateGate(solution, i)
    desiredStates[i] = desired
    if outputStates[i] <> desired then do
      generations[i] += 1
      outputStates[i] = desired
      changed = .true
    end
  end
  return changed

::method updateOutputCurrents private
  expose outputStates lastOutputCurrents profile
  numeric digits 50
  use strict arg solution
  vv = solution~voltage(self~vcc~net)
  vg = solution~voltage(self~groundPin~net)
  do i = 1 to 4
    vy = solution~voltage(self~output(i)~net)
    state = outputStates[i]
    select
      when state = 'HIGH' then lastOutputCurrents[i] = (vv - vy) / profile~outputHighResistanceOhms
      when state = 'LOW' then lastOutputCurrents[i] = (vy - vg) / profile~outputLowResistanceOhms
      otherwise lastOutputCurrents[i] = (vy - vg) / profile~highZResistanceOhms
    end
  end
  return .true

::method dcUpdate
  use strict arg solution
  self~updateOutputCurrents(solution)
  return .true

::method checkpointSchema
 return 'rexxtronics.quad-logic-state/0.1'
::method exportContinuationState
 expose outputStates desiredStates generations transitionTables lastOutputCurrents
 d=.directory~new
 d['outputStates']=outputStates~copy;d['desiredStates']=desiredStates~copy;d['generations']=generations~copy
 tables=.array~new
 do i=1 to transitionTables~items
   tables[i]=transitionTables[i]~copy
 end
 d['transitionTables']=tables;d['lastOutputCurrents']=lastOutputCurrents~copy
 return .RexxTronicsMapFreezeState~new(d)
::method restoreContinuationState
 expose outputStates desiredStates generations transitionTables lastOutputCurrents
 use strict arg state
 d=state~values;outputStates=d['outputStates']~copy;desiredStates=d['desiredStates']~copy;generations=d['generations']~copy
 transitionTables=.array~new;tables=d['transitionTables']
 do i=1 to tables~items
   transitionTables[i]=tables[i]~copy
 end
 lastOutputCurrents=d['lastOutputCurrents']~copy
 return self

::method transientBindClock
  expose clockBound
  use strict arg clock
  clockBound = clock
  return self

::method transientInitialize
  expose outputStates desiredStates generations transitionTables clockBound
  use strict arg solution
  self~updateOutputCurrents(solution)
  do i = 1 to 4
    desiredStates[i] = outputStates[i]
    generations[i] += 1
    transitionTables[i] = .array~new
    if clockBound <> .nil then transitionTables[i]~append(.LogicTransitionEvidence~new(clockBound~nowPs, i, outputStates[i], outputStates[i], 'transient initial state'))
  end
  return .true

::method transientNeedsResolve
  expose outputStates desiredStates generations profile clockBound
  numeric digits 50
  use strict arg solution, deltaSeconds, timePs
  if clockBound == .nil then raise syntax 93.900 array('logic IC transient use requires SimulationClock binding')
  do i = 1 to 4
    desired = self~evaluateGate(solution, i)
    if desired <> desiredStates[i] then do
      desiredStates[i] = desired
      generations[i] += 1
      generation = generations[i]
      if desired <> outputStates[i] then do
        atPs = timePs + profile~propagationDelayPs
        args = .array~of(i, desired, generation, 'propagation from solved input state')
        clockBound~scheduleAt(atPs, self, 'commitOutputState', args, self~partNumber || ' propagation')
      end
    end
  end
  return .false

::method commitOutputState
  expose outputStates desiredStates generations transitionTables clockBound
  use strict arg gateNo, newState, generation, cause=.nil
  if generation <> generations[gateNo] then return .false
  if newState <> desiredStates[gateNo] then return .false
  previous = outputStates[gateNo]
  if previous = newState then return .false
  outputStates[gateNo] = newState
  whenPs = 0
  if clockBound <> .nil then whenPs = clockBound~nowPs
  transitionTables[gateNo]~append(.LogicTransitionEvidence~new(whenPs, gateNo, previous, newState, cause))
  return .true

::method transientStamp
  use strict arg context, deltaSeconds, timePs
  return self~dcStamp(context)

::method transientUpdate
  use strict arg solution, deltaSeconds, timePs
  self~updateOutputCurrents(solution)
  return .true

::method electricalPathPeers
  expose outputStates
  use strict arg pin
  if pin == self~vcc then do
    peers = .array~new
    do i = 1 to 4
      if outputStates[i] = 'HIGH' then peers~append(self~output(i))
    end
    return peers
  end
  if pin == self~groundPin then do
    peers = .array~new
    do i = 1 to 4
      if outputStates[i] = 'LOW' then peers~append(self~output(i))
    end
    return peers
  end
  do i = 1 to 4
    if pin == self~output(i) then do
      if outputStates[i] = 'HIGH' then return .array~of(self~vcc)
      if outputStates[i] = 'LOW' then return .array~of(self~groundPin)
      return .array~new
    end
  end
  return .array~new


::class IC74HC00 subclass QuadTwoInputLogicIC public
::method init
  use strict arg idArg, profileArg=.nil
  defs = .array~of(.array~of(1,'1A','INPUT','DIGITAL_INPUT'), .array~of(2,'1B','INPUT','DIGITAL_INPUT'), .array~of(3,'1Y','OUTPUT','DIGITAL_OUTPUT'), .array~of(4,'2A','INPUT','DIGITAL_INPUT'), .array~of(5,'2B','INPUT','DIGITAL_INPUT'), .array~of(6,'2Y','OUTPUT','DIGITAL_OUTPUT'), .array~of(7,'GND','POWER','POWER_IN'), .array~of(8,'3Y','OUTPUT','DIGITAL_OUTPUT'), .array~of(9,'3A','INPUT','DIGITAL_INPUT'), .array~of(10,'3B','INPUT','DIGITAL_INPUT'), .array~of(11,'4Y','OUTPUT','DIGITAL_OUTPUT'), .array~of(12,'4A','INPUT','DIGITAL_INPUT'), .array~of(13,'4B','INPUT','DIGITAL_INPUT'), .array~of(14,'VCC','POWER','POWER_IN'))
  gates = .array~of(.array~of('1A','1B','1Y'), .array~of('2A','2B','2Y'), .array~of('3A','3B','3Y'), .array~of('4A','4B','4Y'))
  self~init:super(idArg, 'NAND', '74HC00', defs, gates, profileArg)


::class IC74HC02 subclass QuadTwoInputLogicIC public
::method init
  use strict arg idArg, profileArg=.nil
  defs = .array~of(.array~of(1,'1Y','OUTPUT','DIGITAL_OUTPUT'), .array~of(2,'1A','INPUT','DIGITAL_INPUT'), .array~of(3,'1B','INPUT','DIGITAL_INPUT'), .array~of(4,'2Y','OUTPUT','DIGITAL_OUTPUT'), .array~of(5,'2A','INPUT','DIGITAL_INPUT'), .array~of(6,'2B','INPUT','DIGITAL_INPUT'), .array~of(7,'GND','POWER','POWER_IN'), .array~of(8,'3A','INPUT','DIGITAL_INPUT'), .array~of(9,'3B','INPUT','DIGITAL_INPUT'), .array~of(10,'3Y','OUTPUT','DIGITAL_OUTPUT'), .array~of(11,'4A','INPUT','DIGITAL_INPUT'), .array~of(12,'4B','INPUT','DIGITAL_INPUT'), .array~of(13,'4Y','OUTPUT','DIGITAL_OUTPUT'), .array~of(14,'VCC','POWER','POWER_IN'))
  gates = .array~of(.array~of('1A','1B','1Y'), .array~of('2A','2B','2Y'), .array~of('3A','3B','3Y'), .array~of('4A','4B','4Y'))
  self~init:super(idArg, 'NOR', '74HC02', defs, gates, profileArg)


::class LogicLevelSource subclass DCVoltageSource public
::attribute logicState get
::attribute lowVolts get
::attribute highVolts get

::method init
  expose logicState lowVolts highVolts
  use strict arg idArg, stateArg='LOW', lowArg='0 V', highArg='5 V'
  lowVolts = .RexxTronicsUnits~canonical(lowArg, .Units~volt, 'logic source low voltage')
  highVolts = .RexxTronicsUnits~canonical(highArg, .Units~volt, 'logic source high voltage')
  if highVolts <= lowVolts then raise syntax 93.900 array('logic source HIGH voltage must exceed LOW voltage')
  state = stateArg~string~upper
  if state <> 'LOW' & state <> 'HIGH' then raise syntax 93.900 array('logic source state must be LOW or HIGH')
  logicState = state
  initial = lowVolts
  if state = 'HIGH' then initial = highVolts
  self~init:super(idArg, initial)

::method setState
  expose logicState lowVolts highVolts
  use strict arg stateArg
  state = stateArg~string~upper
  if state <> 'LOW' & state <> 'HIGH' then raise syntax 93.900 array('logic source state must be LOW or HIGH')
  logicState = state
  if state = 'HIGH' then self~setVoltage(highVolts)
  else self~setVoltage(lowVolts)
  return self

::method high
  return self~setState('HIGH')

::method low
  return self~setState('LOW')

::requires 'RexxTronicsDC.cls'
::requires 'RexxTronicsTime.cls'
