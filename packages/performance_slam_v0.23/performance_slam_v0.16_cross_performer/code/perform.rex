/* Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2)
   Novel speech performance: timed visemes + learned prosody expression,
   rest-relative smoothed pose and phrase-boundary blinks. ooRexx owns
   each 20ms decision. No captured frame is replayed. */
numeric digits 20
parse arg featuresFile phonesFile modelFile output
if output="" then raise syntax 88.900 array("Usage: rexx perform.rex FEATURES.tsv PHONES.tsv MODEL.json OUTPUT.json")
model=.json~fromJsonFile(modelFile)
rigNames=model["rigNames"]
rest=.json~fromJsonFile("character_rest.json")["weights"]
multi=model["schema"]=="performance-slam.expression-ridge/2"
enhanced=multi & model~hasIndex("motionWeights")
if enhanced then weights=.SlamMotionWeights~new(model["motionWeights"])
if \multi & model["schema"]\=="performance-slam.expression-ridge/1" then raise syntax 88.900 array("Unexpected expression model")
s=.stream~new(featuresFile)
if s~open("read")\=="READY:" then raise syntax 88.900 array("Feature file missing")
parse value s~linein with header "09"x duration
if header\=="duration_ms" | \duration~datatype("N") then raise syntax 88.900 array("Bad duration")
rows=.array~new; previous=-1
do while s~lines>0
  line=s~linein
  parse var line t "09"x f0 "09"x conf "09"x rms
  if \t~datatype("W") | \f0~datatype("N") | \rms~datatype("N") then raise syntax 88.900 array("Bad audio feature row")
  if t<>previous+20 & previous>=0 then raise syntax 88.900 array("Expected 20ms rows")
  row=.directory~new; row["t"]=t; row["rms"]=rms; row["f0"]=.nil
  if f0>0 then row["f0"]=f0
  rows~append(row); previous=t
end
s~close
if rows~items<2 | rows[1]["t"]<>0 | previous>=duration | duration-previous>20 then raise syntax 88.900 array("Audio feature timeline mismatch")
s=.stream~new(phonesFile)
if s~open("read")\=="READY:" then raise syntax 88.900 array("Phoneme file missing")
segments=.array~new; prev=0
do while s~lines>0
  line=s~linein
  parse var line a "09"x b "09"x p
  p=p~strip~lower
  if \a~datatype("N") | \b~datatype("N") then raise syntax 88.900 array("Bad segment timestamp")
  if abs(a-prev)>.002 | b<=a then raise syntax 88.900 array("Noncontiguous or reversed phonemes")
  ignore=.SlamVisemes~shape(p)
  row=.directory~new; row["start"]=a; row["end"]=b; row["phone"]=p
  segments~append(row); prev=b
end
s~close
if segments~items<2 | abs(prev-duration)>25 then raise syntax 88.900 array("Segment/audio duration mismatch" prev duration)
if multi then features=.SlamMotionFeatures~new(rows)
else features=.SlamFeatures~new(rows)
blinkTimes=.array~new; lastBlink=-10000; spoken=0
do seg over segments
  if .SlamVisemes~pause(seg["phone"]) then do
    if spoken>=150 & seg["end"]-seg["start"]>=100 & seg["start"]-lastBlink>=700 then do
      lastBlink=seg["start"]+70; blinkTimes~append(lastBlink)
      spoken=0
    end
  end
  else spoken+=seg["end"]-seg["start"]
end
targetNames=model["targets"]; targetIndex=.directory~new
do k=1 to targetNames~items
  targetIndex[targetNames[k]]=k
end
state=.array~new
do k=1 to targetNames~items
  state~append(0)
end
frames=.array~new; idx=1; blinkIdx=1
timings=.array~new; ignored=time("R")
lastAccent=-10000; accentCount=0; accentStrength=0; accent=0; yawSign=1; accentTimes=.array~new
do row over rows
  begin=time("E")
  t=row["t"]
  do while idx<segments~items & t>=segments[idx]["end"]
    idx+=1
  end
  ph=segments[idx]["phone"]
  v=.SlamVisemes~at(segments,idx,t)
  z=features~vector(t)
  /* Level colours the jaw movement, but never selects the phoneme. */
  if v~hasIndex("jawOpen") then v["jawOpen"]*=.65+.35*max(0,min(1,z[7]))
  if enhanced then v=weights~articulate(v)
  learned=.SlamRidge~predict(model["coefficients"],z)
  /* Persistent target rest; energy gates only changes, not the baseline. */
  activity=max(0,min(1,.8*z[7]+.20*z[8]))
  if multi then do
    /* Audio accents trigger a bounded, measured-amplitude gesture envelope.
       No affect class is inferred from pitch alone. Silence is not an accent. */
    drive=max(z[9],max(0,z[5]),abs(z[12])*.7)
    if t-lastAccent>=820 & z[2]>.42 & (z[9]>.34 | (abs(z[12])>.55 & z[5]>.12)) then do
      lastAccent=t;accentCount+=1;accentStrength=min(1,.42+.58*drive)
      accentTimes~append(t)
      if accentCount//3=0 then yawSign=-yawSign
    end
    age=t-lastAccent;accent=0
    if age<420 then do
      if age<100 then env=age/100
      else env=max(0,(420-age)/320)
      accent=accentStrength*env*env*(3-2*env)
    end
  end
  do k=1 to targetNames~items
    name=targetNames[k]; raw=learned[k]
    if multi then do
      /* Direct rest-relative target deltas learned across shots; unlike v1,
         no source identity or camera-angle baseline transfers to the avatar. */
      delta=raw*model["trust"][k]*min(1,.18+1.35*activity)
      if model["accentCalibration"]~hasIndex(name) then do
        amp=model["accentCalibration"][name]
        select
          when name=="headPitch" then do
            if accentCount//4\=0 then delta-=accent*max(.045,min(.18,amp*1.8))
          end
          when name=="headYaw" then do
            if accentCount//3=0 then delta+=yawSign*accent*max(.035,min(.14,amp*1.2))
          end
          when name=="headRoll" then do
            if accentCount//3=0 then delta+=yawSign*accent*max(.015,min(.065,amp*.8))
          end
          otherwise delta+=accent*max(.03,min(.24,amp*1.4))
        end
      end
      if name~left(4)=="head" then delta=max(-.24,min(.24,delta))
      else if name~left(5)=="mouth" then delta=max(-.16,min(.16,delta))
      else delta=max(-.25,min(.35,delta))
    end
    else do
      sourceRest=model["sourceRest"][k]
      delta=(raw-sourceRest)*model["trust"][k]
      if name~left(4)=="head" then delta=max(-.10,min(.10,delta))
      else delta=max(-.25,min(.25,delta))
      delta=delta*min(1,.18+1.35*activity)
    end
    if enhanced then delta=weights~delta(name,delta,z,accent,activity)
    /* Attack/release smoothing at 50 Hz. */
    tau=100
    if abs(delta)>abs(state[k]) then tau=65
    if enhanced & name~left(4)=="brow" then do
      tau=95
      if abs(delta)>abs(state[k]) then tau=45
    end
    state[k]+=20/(tau+20)*(delta-state[k])
  end
  blink=0
  do while blinkIdx<blinkTimes~items & t>blinkTimes[blinkIdx]+70
    blinkIdx+=1
  end
  if blinkTimes~items>0 then blink=.82*max(0,1-abs(t-blinkTimes[blinkIdx])/70)
  plain=.array~new; composed=.array~new
  do name over rigNames
    base=0
    if rest~hasIndex(name) then base=rest[name]
    articulated=.SlamVisemes~get(v,name)
    w=base+articulated
    if name=="eyeBlink_L" | name=="eyeBlink_R" then w=blink
    if name=="mouthPress_L" | name=="mouthPress_R" then w=max(base,articulated)
    d=0
    if targetIndex~hasIndex(name) then do
      k=targetIndex[name]; d=state[k]
      /* Two-sided source-rest retarget, preserve ability to relax a squint. */
      if \multi then do
        sr=model["sourceRest"][k]
        if d>=0 then d=d/max(.05,1-sr)*(1-base)
        else d=d/max(.05,sr)*base
      end
    end
    if name=="mouthSmile_L" | name=="mouthSmile_R" | name=="mouthFrown_L" | name=="mouthFrown_R" | name=="mouthDimple_L" | name=="mouthDimple_R" then do
      /* Avoid expressive mouth corners fighting closure or rounded vowels. */
      suppress=max(min(1,.SlamVisemes~get(v,"mouthClose")/.008),min(1,.SlamVisemes~get(v,"mouthPucker")/.13),min(1,.SlamVisemes~get(v,"jawOpen")/.22))
      d=d*(1-.85*suppress)
      w=w*(1-.85*suppress)
    end
    plain~append(max(0,min(1,w))~format(,5))
    composed~append(max(0,min(1,w+d))~format(,5))
  end
  ang=.array~of(state[targetIndex["headPitch"]],state[targetIndex["headYaw"]],state[targetIndex["headRoll"]])
  f=.directory~new; f["t"]=t; f["f0"]=row["f0"]; f["rms"]=row["rms"]; f["phone"]=ph
  f["w"]=composed; f["plain"]=plain; f["r"]=rotation(ang)
  f["activity"]=activity~format(,5)
  if multi then f["accent"]=accent~format(,5)
  frames~append(f)
  timings~append((time("E")-begin)*1000)
end
d=.directory~new; d["schema"]="performance-slam.generated/1"
d["durationMs"]=duration; d["fps"]=50; d["names"]=rigNames; d["frames"]=frames
d["articulationRevision"]="v0.7r1-reference-informed"; d["modelSourceSha256"]=model["sourceSha256"]; d["generatedFrom"]="new waveform and time-aligned phonemes"
if multi then do
  d["expressionRevision"]="v0.8-multiclip-accent";d["accentTimesMs"]=accentTimes
  if enhanced then do
    d["expressionRevision"]="v0.9-expressive-range";d["articulationRevision"]="v0.9-bounded-amplitude";d["motionWeights"]=model["motionWeights"]
  end
end
d["targetVoiceProfile"]=features~profile; d["blinkCentersMs"]=blinkTimes; d["phonemeCount"]=segments~items
.json~toJsonFile(output,d)
say "Generated" frames~items "frames /" segments~items "phonemes /" blinkTimes~items "phrase blinks"
stats=value("SLAM_STATS",,"ENVIRONMENT")
if stats<>"" then do
  timings~sortWith(.TimingOrder~new)
  q=.directory~new; total=0; over20=0
  do ms over timings
    total+=ms
    if ms>20 then over20+=1
  end
  q["frames"]=timings~items; q["meanMs"]=total/timings~items
  q["p95Ms"]=timings[max(1,trunc(timings~items*.95+.999999))]
  q["p99Ms"]=timings[max(1,trunc(timings~items*.99+.999999))]
  q["maxMs"]=timings[timings~items]; q["over20ms"]=over20
  .json~toJsonFile(stats,q)
end
exit 0

rotation: procedure
  use strict arg ang
  a=ang[1]; b=ang[2]; c=ang[3]
  sa=sinSmall(a); ca=cosSmall(a); sb=sinSmall(b); cb=cosSmall(b); sc=sinSmall(c); cc=cosSmall(c)
  /* Rz * Ry * Rx, small-angle exact-to-fifth-order evaluation. */
  return .array~of(.array~of(cc*cb,cc*sb*sa-sc*ca,cc*sb*ca+sc*sa),.array~of(sc*cb,sc*sb*sa+cc*ca,sc*sb*ca-cc*sa),.array~of(-sb,cb*sa,cb*ca))
sinSmall: procedure
  use strict arg x
  return x-x**3/6+x**5/120
cosSmall: procedure
  use strict arg x
  return 1-x*x/2+x**4/24
::requires "json.cls"
::requires "slam_model.cls"
::requires "visemes.cls"
::requires "prosody_motion.cls"
::requires "motion_weights.cls"

::class TimingOrder
::method compare
  use strict arg a,b
  return sign(a-b)
