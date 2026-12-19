/* Carry selected, canonical meaning alongside an aligned word without
   altering the independent phone-to-mouth articulation track.
   Architecture: Tom Dyer. Engine implementation: ChatGPT. */
::class ConceptEmphasis public
::attribute events get
::attribute duration get

::method init
  expose events duration
  use strict arg sentence,alignments,profiles,conceptStore,duration
  if \sentence~isA(.TopicSentence) then raise syntax 88.900 array("Expected observed TopicSentence")
  if \alignments~isA(.Array) | \profiles~isA(.Directory) then raise syntax 88.900 array("Invalid emphasis inputs")
  if conceptStore==.nil | \conceptStore~hasMethod("CONCEPT") then raise syntax 88.900 array("Canonical concept store required")
  if \duration~datatype("W") | duration<=0 | duration//40<>0 then raise syntax 88.900 array("Expected positive 25fps duration")
  events=.array~new
  previousEnd=0;seen=.set~new
  do a over alignments
    if \a~isA(.Directory) then raise syntax 88.900 array("Invalid aligned word")
    i=a["tokenIndex"];start=a["startMs"];peak=a["peakMs"];finish=a["endMs"]
    if i==.nil | start==.nil | peak==.nil | finish==.nil then raise syntax 88.900 array("Missing token or alignment boundary")
    if \i~datatype("W") | i<1 | i>sentence~items then raise syntax 88.900 array("Token index outside observed sentence")
    if \start~datatype("W") | \peak~datatype("W") | \finish~datatype("W") then raise syntax 88.900 array("Noninteger alignment boundary")
    if start<previousEnd | peak<start | peak>finish | finish<=start | finish>duration then raise syntax 88.900 array("Invalid or overlapping word alignment")
    if seen~hasIndex(i) then raise syntax 88.900 array("Duplicate aligned token")
    seen~put(i);previousEnd=finish
    token=sentence[i]
    if \token~isA(.TokenObservation) then raise syntax 88.900 array("Alignment must point to an observed word token")
    if token~kind\=="word" then raise syntax 88.900 array("Alignment must point to an observed word token")
    if a["surface"]==.nil | a["surface"]\==token~surface then raise syntax 88.900 array("Aligned spelling does not match source token")
    phones=a["phones"]
    if \phones~isA(.Array) | phones~items=0 then raise syntax 88.900 array("Phone alignment must remain attached to each word")
    phoneEnd=start
    do ph over phones
      if \ph~isA(.Directory) then raise syntax 88.900 array("Invalid phone interval")
      pa=ph["startMs"];pb=ph["endMs"];name=ph["phone"]
      if pa==.nil | pb==.nil | name==.nil then raise syntax 88.900 array("Incomplete phone interval")
      if \pa~datatype("W") | \pb~datatype("W") | pa<phoneEnd | pb<=pa | pb>finish | name=="" then raise syntax 88.900 array("Phone outside its aligned word")
      phoneEnd=pb
    end
    concept=token~concept
    if concept==.nil then iterate
    if \concept~hasMethod("ID") then raise syntax 88.900 array("Selected sense is not a concept object")
    id=concept~id
    if conceptStore~concept(id)\==concept then raise syntax 88.900 array("Concept is not the canonical store object")
    if \profiles~hasIndex(id) then iterate
    profile=profiles[id]
    if \profile~isA(.Directory) then raise syntax 88.900 array("Invalid concept emphasis profile")
    style=profile["style"];strength=profile["strength"]
    if wordpos(style,"focus contrast topic affect")=0 | words(style)<>1 then raise syntax 88.900 array("Unknown authored emphasis style")
    if strength==.nil | \strength~datatype("N") | strength<0 | strength>1 then raise syntax 88.900 array("Invalid emphasis strength")
    event=.directory~new
    event["tokenIndex"]=i;event["surface"]=token~surface;event["sourceOffset"]=token~offset
    event["observation"]=token;event["concept"]=concept;event["conceptId"]=id
    event["style"]=style;event["strength"]=strength
    event["startMs"]=start;event["peakMs"]=peak;event["endMs"]=finish
    event["phones"]=phones
    events~append(event)
  end
  return

::method sample
  expose events duration
  use strict arg t
  if \t~datatype("W") | t<0 | t>=duration then raise syntax 88.900 array("Sample time outside performance")
  active=.array~new
  do event over events
    if t<event["startMs"] | t>=event["endMs"] then iterate
    left=event["peakMs"]-event["startMs"]
    right=event["endMs"]-event["peakMs"]
    if t<=event["peakMs"] then do
      if left=0 then envelope=1
      else envelope=(t-event["startMs"])/left
    end
    else do
      if right=0 then envelope=1
      else envelope=(event["endMs"]-t)/right
    end
    envelope=max(0,min(1,envelope));envelope=envelope*envelope*(3-2*envelope)
    cue=.directory~new;cue["event"]=event;cue["concept"]=event["concept"]
    cue["weight"]=event["strength"]*envelope
    active~append(cue)
  end
  return active

::requires "TopicFollower.cls"
