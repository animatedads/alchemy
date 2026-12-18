/* Integration test against Topic Follower v0.1-dev3's native object types.
   All timing and concepts here are fixtures, not trained evidence. */
numeric digits 16
id="engagement~00955670-n"
battle=.TopicConcept~new(id)
store=.CanonicalStore~new(battle)
sentence=.TopicSentence~new;sentence~source="battle"
sentence~append(observation(battle,.9,"battle",1))
profiles=.directory~new;profiles[id]=profile("contrast",.8)
phones=.array~of(phone("B",100,140),phone("AE",140,220),phone("T",220,300))
alignments=.array~of(alignment(1,"battle",100,200,300,phones))
engine=.ConceptEmphasis~new(sentence,alignments,profiles,store,400)
call check engine~events~items=1,"selected concept cue"
event=engine~events[1]
call check event["concept"]==battle,"canonical identity retained"
call check event["observation"]==sentence[1],"word observation retained"
call check event["phones"]==phones,"phone intervals retained by identity"
call check event["sourceOffset"]=1,"source byte offset retained"
cue=engine~sample(200)[1]
call check cue["concept"]==battle,"sample carries concept object"
call check cue["weight"]=.8,"authored prominence peaks at aligned peak"
call check engine~sample(100)[1]["weight"]=0,"cue is quiet at word onset"
call check engine~sample(300)~items=0,"half-open word end"

/* An ambiguous/unselected sense remains attached to its token but makes no
   semantic cue; the articulatory phone data is still present and untouched. */
sentence2=.TopicSentence~new;sentence2~source="engagement"
sentence2~append(observation(battle,.5,"engagement",1))
alignments2=.array~of(alignment(1,"engagement",100,200,300,phones))
ambiguous=.ConceptEmphasis~new(sentence2,alignments2,profiles,store,400)
call check ambiguous~events~items=0,"ambiguous meaning stays unresolved"

/* Predicted word hypotheses are not observed token evidence. */
senses=.array~of(.SenseHypothesis~new(battle,.9))
predicted=.WordHypothesis~new(.LexicalForm~new("battle","en-GB"),.9,senses)
badSentence=.TopicSentence~new;badSentence~append(predicted)
call shouldReject badSentence,alignments,profiles,store,400,"predicted token rejected"

/* Matching IDs do not substitute for the store's exact canonical object. */
foreign=.TopicConcept~new(id)
foreignSentence=.TopicSentence~new;foreignSentence~append(observation(foreign,.9,"battle",1))
call shouldReject foreignSentence,alignments,profiles,store,400,"foreign same-ID object rejected"

badAlignment=alignment(1,"battle",100,200,300,phones);badAlignment["surface"]="betrothal"
call shouldReject sentence,.array~of(badAlignment),profiles,store,400,"misattached word rejected"
badPhones=.array~of(phone("B",90,140))
call shouldReject sentence,.array~of(alignment(1,"battle",100,200,300,badPhones)),profiles,store,400,"phone outside word rejected"
call shouldRejectSample engine,400,"duration endpoint rejected"
say "PASS: canonical selected concepts remain attached to aligned words; unresolved predictions emit no cues; phoneme intervals are preserved"
exit 0

observation: procedure
  use strict arg concept,probability,surface,offset
  form=.LexicalForm~new(surface,"en-GB")
  senses=.array~of(.SenseHypothesis~new(concept,probability))
  return .TokenObservation~new(form,senses,.true,surface,offset)
alignment: procedure
  use strict arg index,surface,start,peak,finish,phones
  a=.directory~new;a["tokenIndex"]=index;a["surface"]=surface
  a["startMs"]=start;a["peakMs"]=peak;a["endMs"]=finish;a["phones"]=phones
  return a
phone: procedure
  use strict arg name,start,finish
  p=.directory~new;p["phone"]=name;p["startMs"]=start;p["endMs"]=finish
  return p
profile: procedure
  use strict arg style,strength
  p=.directory~new;p["style"]=style;p["strength"]=strength
  return p
shouldReject: procedure
  use strict arg sentence,alignments,profiles,store,duration,label
  signal on syntax name rejected
  result=.ConceptEmphasis~new(sentence,alignments,profiles,store,duration)
  raise syntax 88.900 array("Expected rejection: "label)
rejected:
  if condition("D")~pos("Expected rejection")>0 then raise propagate
  return
shouldRejectSample: procedure
  use strict arg engine,t,label
  signal on syntax name rejected
  result=engine~sample(t)
  raise syntax 88.900 array("Expected rejection: "label)
rejected:
  if condition("D")~pos("Expected rejection")>0 then raise propagate
  return
check: procedure
  use strict arg truth,label
  if \truth then raise syntax 88.900 array(label)
  return

::requires "TopicFollower.cls"
::requires "ConceptEmphasis.cls"

::class CanonicalStore
::attribute value
::method init
  expose value
  use strict arg value
::method concept
  expose value
  use strict arg id
  if value~id==id then return value
  return .nil
