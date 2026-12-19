/* GridEmulator job fixture: class loading, canonical concept retention and
   timed emphasis handoff execute inside an estate MI. This is synthetic. */
::class ConceptEmphasisJob public
::method init
  expose cueEngine
  use strict arg data,rows
  id="engagement~00955670-n"
  battle=.TopicConcept~new(id)
  store=.GridConceptStore~new(battle)
  sentence=.TopicSentence~new;sentence~source="battle"
  form=.LexicalForm~new("battle","en-GB")
  senses=.array~of(.SenseHypothesis~new(battle,.9))
  sentence~append(.TokenObservation~new(form,senses,.true,"battle",1))
  phone=.directory~new;phone["phone"]="B";phone["startMs"]=100;phone["endMs"]=180
  phones=.array~of(phone)
  aligned=.directory~new;aligned["tokenIndex"]=1;aligned["surface"]="battle"
  aligned["startMs"]=100;aligned["peakMs"]=140;aligned["endMs"]=180;aligned["phones"]=phones
  profile=.directory~new;profile["style"]="contrast";profile["strength"]=.8
  profiles=.directory~new;profiles[id]=profile
  cueEngine=.ConceptEmphasis~new(sentence,.array~of(aligned),profiles,store,240)
::method steps
  return 1
::method zero
  return 0
::method add
  use strict arg a,b
  return a+b
::method compute
  expose cueEngine
  use strict arg k
  if k<>1 | cueEngine~events~items<>1 then raise syntax 88.900 array("Missing canonical concept cue")
  cue=cueEngine~sample(140)[1]
  if cue["concept"]\==cue["event"]["concept"] | cue["weight"]<>.8 then raise syntax 88.900 array("Concept emphasis handoff mismatch")
  return 1
::method report
  use strict arg result
  if result<>1 then raise syntax 88.900 array("Grid fixture did not qualify")
  return "concept-cue"

::class GridConceptStore
::attribute value
::method init
  expose value
  use strict arg value
::method concept
  expose value
  use strict arg id
  if value~id==id then return value
  return .nil

::requires "ConceptEmphasis.cls"
::requires "TopicFollower.cls"
