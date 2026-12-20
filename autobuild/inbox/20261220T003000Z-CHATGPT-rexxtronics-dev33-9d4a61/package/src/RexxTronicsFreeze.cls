/* Rexx-tronics dev20 coherent in-memory continuation checkpoint. */
::class RexxTronicsCheckpoint public
::method init
 expose _schema _time _solverState _componentStates _componentSchemas _componentKinds
 use strict arg schema,timePs,solverState,componentStates,componentSchemas,componentKinds
 _schema=schema;_time=timePs;_solverState=solverState;_componentStates=componentStates;_componentSchemas=componentSchemas;_componentKinds=componentKinds
::method schema; expose _schema; return _schema
::method timePs; expose _time; return _time
::method solverState; expose _solverState; return _solverState
::method componentStates; expose _componentStates; return _componentStates~copy
::method componentSchemas; expose _componentSchemas; return _componentSchemas~copy
::method componentKinds; expose _componentKinds; return _componentKinds~copy

::class SimulationClockFreezeState public
::method init
 expose _nowPs _queue _nextSequence _processedEvents
 use strict arg nowPs,queue,nextSequence,processedEvents
 _nowPs=nowPs;_queue=queue;_nextSequence=nextSequence;_processedEvents=processedEvents
::method nowPs; expose _nowPs; return _nowPs
::method queue; expose _queue; return _queue~copy
::method nextSequence; expose _nextSequence; return _nextSequence
::method processedEvents; expose _processedEvents; return _processedEvents

::class CapacitorFreezeState public
::method init
 expose _v _i _p
 use strict arg v,i,p
 _v=v;_i=i;_p=p
::method previousVoltage; expose _v; return _v
::method lastCurrentAmps; expose _i; return _i
::method lastPowerWatts; expose _p; return _p

::class InductorFreezeState public
::method init
 expose _previous _i _p
 use strict arg previous,i,p
 _previous=previous;_i=i;_p=p
::method previousCurrentAmps; expose _previous; return _previous
::method lastCurrentAmps; expose _i; return _i
::method lastPowerWatts; expose _p; return _p

::class RexxTronicsMapFreezeState public
::method init
 expose _values
 use strict arg values
 _values=values
::method values; expose _values; return _values~copy

::class RexxTronicsFreezeCoordinator public
::method freeze class
 use strict arg solver
 if \solver~initialized then raise syntax 93.900 array('initialized Rexx-tronics transient solver required for checkpoint')
 circuit=solver~checkpointCircuit; clock=solver~checkpointClock
 states=.directory~new;schemas=.directory~new;kinds=.directory~new
 components=circuit~components
 do id over components
   c=components[id]; key=c~checkpointIdentity
   if key='' | states~hasIndex(key) then raise syntax 93.900 array('unique Rexx-tronics checkpoint component identity',key)
   schemas[key]=c~checkpointSchema;kinds[key]=c~kind;states[key]=c~exportContinuationState
 end
 return .RexxTronicsCheckpoint~new('rexxtronics.checkpoint/0.1',clock~nowPs,solver~exportContinuationState,states,schemas,kinds)
::method restore class
 use strict arg solver,checkpoint
 if checkpoint~schema<>'rexxtronics.checkpoint/0.1' then raise syntax 93.900 array('supported Rexx-tronics checkpoint schema',checkpoint~schema)
 circuit=solver~checkpointCircuit;clock=solver~checkpointClock;current=.directory~new
 components=circuit~components
 do id over components
   c=components[id];current[c~checkpointIdentity]=c
 end
 states=checkpoint~componentStates;schemas=checkpoint~componentSchemas;kinds=checkpoint~componentKinds
 do key over states
   if \current~hasIndex(key) then raise syntax 93.900 array('checkpoint component present at restore',key)
   c=current[key]
   if c~kind<>kinds[key] then raise syntax 93.900 array('checkpoint component kind match',key)
   if c~checkpointSchema<>schemas[key] then raise syntax 93.900 array('checkpoint component schema match',key)
 end
 do key over current
   if \states~hasIndex(key) then raise syntax 93.900 array('runtime component present in checkpoint',key)
 end
 do key over states
   current[key]~restoreContinuationState(states[key])
 end
 solver~restoreContinuationState(checkpoint~solverState)
 if clock~nowPs<>checkpoint~timePs then raise syntax 93.900 array('restored clock equals checkpoint time')
 return solver
