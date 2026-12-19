/* Architecture: Tom Dyer. Engine: ChatGPT.
   Strict local admission and sampled phone-conditioned articulation.
   Learner 0.2.7 describes observed absolute values; never retains a source identity key. */
::class LearnedArticulation public
::attribute library get
::attribute mode get
::attribute indices get

::method init
  expose library mode indices minimum
  use strict arg library, expectedProfile, mode="phone-centre"
  if expectedProfile~length<>14 | expectedProfile~left(2)\=="p-" then raise syntax 88.900 array("Opaque profile required")
  if expectedProfile~substr(3)~verify("0123456789abcdef")<>0 then raise syntax 88.900 array("Opaque profile required")
  if library["schema"]\=="performance-slam.viseme-library/1" | library["profile"]\==expectedProfile | library["displayName"]\==expectedProfile then raise syntax 88.900 array("Wrong viseme schema/profile")
  if library["phoneSource"]\=="forced-aligned phones only" | library["alignedPhones"]<3000 then raise syntax 88.900 array("Insufficient force-aligned training")
  if \library["alignedPhones"]~datatype("W") then raise syntax 88.900 array("Non-integer training count")
  if wordpos(mode,"phone-centre phone-trajectory class-centre")=0 then raise syntax 88.900 array("Unknown articulation mode")
  names=self~names
  if library["channelNames"]~items<>51 then raise syntax 88.900 array("Wrong rig channel count")
  do k=1 to 51
    if library["channelNames"][k]\==names[k] then raise syntax 88.900 array("Wrong rig channel order")
  end
  call checkVector library["neutral"],0,1
  minimum=library["coverage"]["minSamplesPerPhone"]
  if \minimum~datatype("W") | minimum<25 then raise syntax 88.900 array("Insufficient per-phone sample threshold")
  do k=1 to 5
    if library["trajectoryPoints"][k]<>(k-1)/4 then raise syntax 88.900 array("Wrong trajectory phase")
  end
  indices=.array~new
  do k=1 to names~items
    n=names[k]
    if n~left(3)=="jaw" | (n~left(5)=="mouth" & n~left(10)\=="mouthSmile" & n~left(10)\=="mouthFrown" & n~left(11)\=="mouthDimple") then do
      indices~append(k)
      range=library["mouthRange"][n]
      prev=0
      do key over .array~of("p01","p05","p50","p95","p99")
        x=range[key]
        if \x~datatype("N") | x<prev | x>1 then raise syntax 88.900 array("Invalid observed mouth range" n)
        prev=x
      end
    end
  end
  do kind over .array~of("phones","visemes")
    do e over library[kind]~allItems
      if \e["count"]~datatype("W") | e["count"]<1 then raise syntax 88.900 array("Invalid observation count")
      if e["trajectoryDelta"]~items<>5 then raise syntax 88.900 array("Wrong trajectory length")
      do a over e["trajectoryDelta"]
        call checkVector a,-1,1
      end
    end
  end
  return

::method validateEvidence class
  use strict arg lib,ev,profile
  if ev["schema"]\=="performance-slam.articulation-evaluation/1" | ev["profile"]\==profile | lib["profile"]\==profile then raise syntax 88.900 array("Mismatched evaluation")
  if \ev["heldOutFrames"]~datatype("W") | ev["heldOutFrames"]<1000 then raise syntax 88.900 array("Insufficient held-out evidence")
  m=ev["methods"];n=m["neutral"];p=m["phone"];v=m["viseme"]
  do r over .array~of(n,p,v)
    if \r["meanR"]~datatype("N") | \r["meanRmse"]~datatype("N") | abs(r["meanR"])>1 | r["meanRmse"]<0 | r["meanRmse"]>1 then raise syntax 88.900 array("Invalid held-out evidence")
  end
  if p["meanR"]<=n["meanR"] | p["meanRmse"]>=n["meanRmse"] then raise syntax 88.900 array("Model does not beat neutral")
  if p["meanR"]>v["meanR"] & p["meanRmse"]<v["meanRmse"] then return "phone-centre"
  if v["meanR"]>n["meanR"] & v["meanRmse"]<n["meanRmse"] then return "class-centre"
  return "phone-centre"

::method validateEngineEvidence class
  use strict arg ev,profile,preferred
  if ev["schema"]\=="performance-slam.engine-articulation-evaluation/1" | ev["profile"]\==profile | ev["channelCount"]<>14 then raise syntax 88.900 array("Wrong engine evidence")
  n=ev["observedAlignedSpeechFrames"];c=ev["predictionCoveredFrames"]
  if \n~datatype("W") | \c~datatype("W") | n<1000 | c/n<.90 | c>n | ev["trainingAlignedPhones"]<3000 then raise syntax 88.900 array("Insufficient aligned held-out coverage")
  m=ev["methods"];neutral=m["neutral"]
  do k over .array~of("neutral","class-centre","phone-centre","phone-trajectory")
    d=m[k]
    if \d["meanR"]~datatype("N") | \d["meanRmse"]~datatype("N") | abs(d["meanR"])>1 | d["meanRmse"]<0 | d["meanRmse"]>1 then raise syntax 88.900 array("Invalid engine evidence")
  end
  chosen=preferred;d=m[chosen]
  if d["meanR"]<=neutral["meanR"] | d["meanRmse"]>=neutral["meanRmse"] then raise syntax 88.900 array("Engine sampling did not beat neutral")
  /* The five-point mode is admitted only when it beats BOTH centre modes
     in both statistics on observed aligned speech. */
  tr=m["phone-trajectory"];pc=m["phone-centre"];cc=m["class-centre"]
  if tr["meanR"]>max(pc["meanR"],cc["meanR"]) & tr["meanRmse"]<min(pc["meanRmse"],cc["meanRmse"]) then chosen="phone-trajectory"
  return chosen

::method names class
  return "browInnerUp browDown_L browDown_R browOuterUp_L browOuterUp_R eyeLookUp_L eyeLookUp_R eyeLookDown_L eyeLookDown_R eyeLookIn_L eyeLookIn_R eyeLookOut_L eyeLookOut_R eyeBlink_L eyeBlink_R eyeSquint_L eyeSquint_R eyeWide_L eyeWide_R cheekPuff cheekSquint_L cheekSquint_R noseSneer_L noseSneer_R jawOpen jawForward jawLeft jawRight mouthFunnel mouthPucker mouthLeft mouthRight mouthRollUpper mouthRollLower mouthShrugUpper mouthShrugLower mouthClose mouthSmile_L mouthSmile_R mouthFrown_L mouthFrown_R mouthDimple_L mouthDimple_R mouthUpperUp_L mouthUpperUp_R mouthLowerDown_L mouthLowerDown_R mouthPress_L mouthPress_R mouthStretch_L mouthStretch_R"~makeArray(" ")

::method names
  return self~class~names

::method viseme class
  use strict arg p
  select
    when wordpos(p,"sil noise pau sp")>0 then return "sil"
    when wordpos(p,"p b m")>0 then return "PP"
    when wordpos(p,"f v")>0 then return "FF"
    when wordpos(p,"th dh")>0 then return "TH"
    when wordpos(p,"t d")>0 then return "DD"
    when wordpos(p,"k g ng")>0 then return "kk"
    when wordpos(p,"ch jh sh zh")>0 then return "CH"
    when wordpos(p,"s z")>0 then return "SS"
    when wordpos(p,"n l")>0 then return "nn"
    when wordpos(p,"r er")>0 then return "RR"
    when wordpos(p,"aa ah ae ay aw")>0 then return "aa"
    when wordpos(p,"eh ey")>0 then return "E"
    when wordpos(p,"ih iy y")>0 then return "ih"
    when wordpos(p,"ao ow oy")>0 then return "oh"
    when wordpos(p,"uh uw w")>0 then return "ou"
    when p=="hh" then return "hh"
    otherwise return ""
  end

::method prepare
  expose library mode minimum
  use strict arg phones,duration
  list=.array~new;last=0
  do p over phones
    a=p["startMs"];b=p["endMs"];ph=p["phone"]
    if \a~datatype("W") | \b~datatype("W") | a<last | b<=a | b>duration then raise syntax 88.900 array("Invalid or overlapping phone interval")
    if ph\==ph~lower then raise syntax 88.900 array("Non-normalised phone")
    last=b;tag="fallback";e=.nil
    if p["method"]=="aligned" then do
      vc=self~class~viseme(ph)
      if vc=="sil" then tag="silence"
      else do
        if mode\=="class-centre" then if library["phones"]~hasIndex(ph) then if library["phones"][ph]["count"]>=minimum then do
          e=library["phones"][ph];tag="phone"
        end
        if e==.nil & vc\=="" then if library["visemes"]~hasIndex(vc) then if library["visemes"][vc]["count"]>=minimum then do
          e=library["visemes"][vc];tag="class"
        end
      end
    end
    r=.directory~new;r["startMs"]=a;r["endMs"]=b;r["phone"]=ph;r["tag"]=tag;r["entry"]=e
    list~append(r)
  end
  return list

::method sample
  expose library mode
  use strict arg segments,i,t
  numeric digits 16
  if i<1 | i>segments~items then return .nil
  r=segments[i];a=r["startMs"];b=r["endMs"];d=b-a
  if t<a | t>=b | r["tag"]=="fallback" then return .nil
  f=(t-a)/d
  v=self~vector(r,f)
  if mode=="phone-trajectory" then do
    /* Bounded cross-boundary blending; short consonants retain centre. */
    if i>1 then do
      prev=segments[i-1]
      if prev["endMs"]==a & prev["tag"]\=="fallback" then do
        width=min(36,d/3,(a-prev["startMs"])/3)
        if t-a<width then return self~mix(self~vector(prev,1),v,self~ease(.5+.5*(t-a)/width))
      end
    end
    if i<segments~items then do
      next=segments[i+1]
      if next["startMs"]==b & next["tag"]\=="fallback" then do
        width=min(36,d/3,(next["endMs"]-b)/3)
        if b-t<width then return self~mix(v,self~vector(next,0),self~ease(.5-.5*(b-t)/width))
      end
    end
  end
  else do
    /* Learner's centre interpolation, limited to contiguous known intervals. */
    mid=(a+b)/2
    if t<mid & i>1 then do
      prev=segments[i-1];pm=(prev["startMs"]+prev["endMs"])/2
      if prev["endMs"]==a & prev["tag"]\=="fallback" then return self~mix(self~vector(prev,.5),v,(t-pm)/(mid-pm))
    end
    if t>=mid & i<segments~items then do
      next=segments[i+1];nm=(next["startMs"]+next["endMs"])/2
      if next["startMs"]==b & next["tag"]\=="fallback" then return self~mix(v,self~vector(next,.5),(t-mid)/(nm-mid))
    end
  end
  return v

::method vector private
  expose library mode
  use strict arg r,f
  neutral=library["neutral"];e=r["entry"]
  if e==.nil then return neutral~copy
  if mode\=="phone-trajectory" then f=.5
  q=max(0,min(4,f*4));k=min(4,trunc(q)+1);f=q-(k-1)
  v=.array~new
  do j=1 to 51
    delta=e["trajectoryDelta"][k][j]*(1-f)+e["trajectoryDelta"][k+1][j]*f
    v~append(max(0,min(1,neutral[j]+delta)))
  end
  return v

::method mix private
  use strict arg a,b,f
  v=.array~new
  do j=1 to 51
    v~append(a[j]*(1-f)+b[j]*f)
  end
  return v

::method ease private
  use strict arg t
  return t*t*(3-2*t)

::routine checkVector
  use strict arg a,lo,hi
  if a~items<>51 then raise syntax 88.900 array("Wrong vector width")
  do x over a
    if \x~datatype("N") | x<lo | x>hi then raise syntax 88.900 array("Nonfinite/out-of-range mouth data")
  end
