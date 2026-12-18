/* Rexx-tronics dynamic intention discovery v0.1-dev26.
 *
 * This is the domain provider boundary.  It deliberately does not own natural
 * language dispatch policy: Intention Service owns interpretation,
 * clarification and READY gating.  Rexx-tronics owns discovery of the live
 * object/capability surface and execution against the actual objects.
 */

::class RexxTronicsIntentionCapability public
::attribute id get
::attribute verb get
::attribute target get
::attribute targetId get
::attribute kind get
::attribute mutating get
::attribute description get
::method init
  expose id verb target targetId kind mutating description
  use strict arg idArg,verbArg,targetArg,targetIdArg,kindArg,mutatingArg=.false,descriptionArg=''
  id=idArg~string; verb=verbArg~string~upper; target=targetArg
  targetId=targetIdArg~string; kind=kindArg~string~upper
  mutating=mutatingArg; description=descriptionArg~string

::class RexxTronicsDiscoverySnapshot public
::attribute generation get
::attribute capabilities get
::method init
  expose generation capabilities
  use strict arg generationArg, capabilitiesArg
  generation=generationArg
  capabilities=.Array~new
  do c over capabilitiesArg
    capabilities~append(c)
  end
::method find
  expose capabilities
  use strict arg verbArg,targetIdArg=''
  answer=.Array~new; v=verbArg~string~upper; wanted=targetIdArg~string~upper
  do c over capabilities
    if c~verb<>v then iterate
    if wanted<>'' & c~targetId~upper<>wanted then iterate
    answer~append(c)
  end
  return answer

/* Mutable live bench/world inventory.  Discovery snapshots are regenerated
 * every turn; removed objects therefore disappear from the intention surface.
 */
::class RexxTronicsIntentionWorkspace public
::attribute generation get
::method init
  expose objects generation
  objects=.Directory~new; generation=0
::method add
  expose objects generation
  use strict arg idArg,objectArg,kindArg='OBJECT'
  id=idArg~string~upper
  objects[id]=.RexxTronicsIntentionalObject~new(idArg,objectArg,kindArg)
  generation+=1
  return self
::method remove
  expose objects generation
  use strict arg idArg
  objects~remove(idArg~string~upper); generation+=1
  return self
::method discover
  expose objects generation
  caps=.Array~new
  do key over objects
    entry=objects[key]
    obj=entry~object; id=entry~id; kind=entry~kind
    /* Observation is intentionally broad and safe.  Domain-specific adapters
     * may add stronger capabilities below. */
    caps~append(.RexxTronicsIntentionCapability~new('observe:'||id,'OBSERVE',obj,id,kind,.false,'observe live Rexx-tronics object'))
    if kind='VOLTAGE_METER' then do
      caps~append(.RexxTronicsIntentionCapability~new('read:'||id,'READ',obj,id,kind,.false,'read meter indication'))
      caps~append(.RexxTronicsIntentionCapability~new('measure:'||id,'MEASURE',obj,id,kind,.false,'capture meter indication'))
    end
    if kind='GUITAR_PICKUP_SELECTOR' then do
      caps~append(.RexxTronicsIntentionCapability~new('select:'||id,'SELECT',obj,id,kind,.true,'change pickup selection'))
    end
    if kind='JOURNALLED_TRANSIENT' then do
      caps~append(.RexxTronicsIntentionCapability~new('run:'||id,'RUN',obj,id,kind,.true,'advance journalled electrical simulation'))
    end
    if kind='STATE_OF_NATION_CONTROLLER' then do
      caps~append(.RexxTronicsIntentionCapability~new('checkpoint:'||id,'CHECKPOINT',obj,id,kind,.true,'capture shared simulation checkpoint'))
      caps~append(.RexxTronicsIntentionCapability~new('rewind:'||id,'REWIND',obj,id,kind,.true,'restore shared simulation checkpoint'))
    end
    if kind='GUITAR_PASSIVE_LOAD' then do
      caps~append(.RexxTronicsIntentionCapability~new('tone:'||id,'SET_TONE',obj,id,kind,.true,'change tone control'))
      caps~append(.RexxTronicsIntentionCapability~new('volume:'||id,'SET_VOLUME',obj,id,kind,.true,'change volume control'))
    end
  end
  return .RexxTronicsDiscoverySnapshot~new(generation,caps)

::class RexxTronicsIntentionalObject private
::attribute id get
::attribute object get
::attribute kind get
::method init
  expose id object kind
  use strict arg idArg,objectArg,kindArg
  id=idArg~string; object=objectArg; kind=kindArg~string~upper

/* Structured proposal carrying the native target object.  No JSON/string
 * flattening is required between discovery and dispatch. */
::class RexxTronicsIntentionProposal public
::attribute intentionId get
::attribute target get
::attribute targetId get
::attribute action get
::attribute value get
::attribute discoveryGeneration get
::attribute mutating get
::method init
  expose intentionId target targetId action value discoveryGeneration mutating
  use strict arg capability,valueArg=.nil,generationArg=0
  intentionId=capability~id; target=capability~target; targetId=capability~targetId
  action=capability~verb; value=valueArg; discoveryGeneration=generationArg
  mutating=capability~mutating

/* Adapter used by an Intention Service registration/provider.  It refreshes
 * discovery for every proposal.  Interpretation itself remains outside this
 * class; callers supply the semantic verb and resolved live target id. */
::class RexxTronicsIntentionProvider public
::attribute workspace get
::method init
  expose workspace
  use strict arg workspaceArg
  workspace=workspaceArg
::method discover
  expose workspace
  return workspace~discover
::method propose
  expose workspace
  use strict arg verb,targetId,value=.nil
  snapshot=workspace~discover
  matches=snapshot~find(verb,targetId)
  if matches~items<>1 then return .nil
  return .RexxTronicsIntentionProposal~new(matches[1],value,snapshot~generation)
::method stillCurrent
  expose workspace
  use strict arg proposal
  snapshot=workspace~discover
  if snapshot~generation<>proposal~discoveryGeneration then return .false
  matches=snapshot~find(proposal~action,proposal~targetId)
  if matches~items<>1 then return .false
  return matches[1]~target==proposal~target
::method executeReady
  expose workspace
  use strict arg proposal,ready=.false
  if \ready then raise syntax 93.900 array('Rexx-tronics intention is not READY')
  if \self~stillCurrent(proposal) then raise syntax 93.900 array('Rexx-tronics intention discovery is stale',proposal~targetId)
  target=proposal~target
  select
    when proposal~action='SET_TONE' then target~setTone(proposal~value)
    when proposal~action='SET_VOLUME' then target~setVolume(proposal~value)
    when proposal~action='SELECT' then target~select(proposal~value)
    when proposal~action='RUN' then return target~run(proposal~value)
    when proposal~action='CHECKPOINT' then do
      label=proposal~value
      if label==.nil then label='intention-experiment'
      return target~checkpoint(label,'SIMULATION_SAFE_POINT')
    end
    when proposal~action='REWIND' then do
      if proposal~value==.nil then raise syntax 93.900 array('REWIND requires a State-of-the-Nation checkpoint object')
      return target~restore(proposal~value)
    end
    otherwise raise syntax 93.900 array('Rexx-tronics intention is observation-only or unsupported for mutation',proposal~action)
  end
  return target

/* dev27: an experiment is an ordered object plan, not translated shell text.
 * Steps retain the native targets discovered for this generation.  The plan
 * fails closed if topology changes before execution.
 */
::class RexxTronicsExperimentStep public
::attribute proposal get
::attribute label get
::method init
  expose proposal label
  use strict arg proposalArg,labelArg=''
  proposal=proposalArg; label=labelArg~string

::class RexxTronicsExperimentObservation public
::attribute label get
::attribute target get
::attribute value get
::method init
  expose label target value
  use strict arg labelArg,targetArg,valueArg
  label=labelArg~string; target=targetArg; value=valueArg

::class RexxTronicsExperimentPlan public
::attribute provider get
::attribute steps get
::attribute observations get
::method init
  expose provider steps observations
  use strict arg providerArg
  provider=providerArg; steps=.Array~new; observations=.Array~new
::method add
  expose steps
  use strict arg proposal,label=''
  if proposal==.nil then raise syntax 93.900 array('experiment step requires a resolved proposal')
  steps~append(.RexxTronicsExperimentStep~new(proposal,label))
  return self
::method validate
  expose provider steps
  do step over steps
    if \provider~stillCurrent(step~proposal) then return .false
  end
  return .true
::method executeReady
  expose provider steps observations
  use strict arg ready=.false
  if \ready then raise syntax 93.900 array('Rexx-tronics experiment is not READY')
  if \self~validate then raise syntax 93.900 array('Rexx-tronics experiment discovery is stale')
  observations=.Array~new
  do step over steps
    p=step~proposal
    select
      when p~action='READ' | p~action='MEASURE' then do
        target=p~target
        if p~target~hasMethod('READING') then value=target~reading
        else if target~hasMethod('NORMALIZEDINDICATION') then value=target~normalizedIndication
        else raise syntax 93.900 array('READ target has no readable observation',p~targetId)
        observations~append(.RexxTronicsExperimentObservation~new(step~label,target,value))
      end
      when p~action='OBSERVE' then observations~append(.RexxTronicsExperimentObservation~new(step~label,p~target,p~target))
      when p~action='RUN' then observations~append(.RexxTronicsExperimentObservation~new(step~label,p~target,provider~executeReady(p,.true)))
      when p~action='CHECKPOINT' then do
        cp=provider~executeReady(p,.true)
        observations~append(.RexxTronicsExperimentObservation~new(step~label,p~target,cp))
      end
      when p~action='REWIND' then do
        cp=provider~executeReady(p,.true)
        observations~append(.RexxTronicsExperimentObservation~new(step~label,p~target,cp))
      end
      otherwise provider~executeReady(p,.true)
    end
  end
  return observations

::class RexxTronicsRunInterval public
::attribute duration get
::attribute step get
::method init
  expose duration step
  use strict arg durationArg,stepArg
  duration=.RexxTronicsUnits~timePicoseconds(durationArg)
  step=.RexxTronicsUnits~timePicoseconds(stepArg)
  if duration<=0 | step<=0 then raise syntax 93.900 array('RUN interval must be positive')

::requires 'RexxTronicsUnits.cls'
