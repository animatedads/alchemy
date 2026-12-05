/* Architecture: Tom Dyer | Coding: ChatGPT.
   Lexical intent selects reference gesture characteristics and facial
   deltas; actual audio supplies articulation and acoustic strength.
   No generated or inferred source-landmark data. v0.28: measured wrist
   motion accent anchors, bounded source-time warp and timed face emphasis. */
numeric digits 18
parse arg cfg
c=.json~fromJsonFile(cfg);audio=.json~fromJsonFile(c["audio"]);wordData=.json~fromJsonFile(c["words"]);words=wordData["words"]
cues=.json~fromJsonFile(c["cues"])["cues"];profile=.json~fromJsonFile(c["profiles"])["profiles"][c["tag"]]
ref=.json~fromJsonFile(c["motion"]);pool=.json~fromJsonFile(c["traits"])["candidates"];cal=.json~fromJsonFile(c["calibration"])
names=ref["names"];duration=audio["durationMs"]
if names~items<>audio["names"]~items then raise syntax 88.900 array("Rig mismatch")
do k=1 to names~items;if names[k]\==audio["names"][k] then raise syntax 88.900 array("Channel order mismatch");end
headRest=.nil;do bone over cal["bones"];if bone["name"]=="mixamorigHead" then headRest=bone["quaternion"];end
if headRest==.nil then raise syntax 88.900 array("Head rest missing")
idx=.directory~new;do x over ref["clips"];idx[x["id"]]=x;end
/* Same calibrated parent-local bones as the frozen reference. Calculate
   wrist travel relative to each shoulder, independent of torso translation. */
armOrder=.array~new
do bone over cal["bones"]
 n=bone["name"]
 if n=="mixamorigHips" | n~left(14)=="mixamorigSpine" | n=="mixamorigLeftShoulder" | n=="mixamorigRightShoulder" | n=="mixamorigLeftArm" | n=="mixamorigRightArm" | n=="mixamorigLeftForeArm" | n=="mixamorigRightForeArm" | n=="mixamorigLeftHand" | n=="mixamorigRightHand" then armOrder~append(bone)
end
anchors=.directory~new
do clip over ref["clips"]
 anchors[clip["id"]]=strokeAnchor(ref,clip,armOrder)
end

fieldnames=.array~of("sourceWristSpeed","sourceMeanHeight","sourceAsymmetry")
lo=.directory~new;hi=.directory~new
do n over fieldnames;lo[n]=1e9;hi[n]=-1e9;end
do x over pool
 tr=x["traits"];do n over fieldnames;lo[n]=min(lo[n],tr[n]);hi[n]=max(hi[n],tr[n]);end
end
/* Speech-relative RMS within the supplied audio, not absolute cross-voice pitch. */
rmax=0;do f over audio["frames"];rmax=max(rmax,f["rms"]);end
starts=.array~new;prevLast=0
do q over cues
 if q["firstWord"]<>prevLast+1 | q["accentWord"]<q["firstWord"] | q["accentWord"]>q["lastWord"] then raise syntax 88.900 array("Invalid semantic word sequence")
 t=max(0,trunc((words[q["firstWord"]]["startMs"]-100+40)/80)*80)
 starts~append(t);prevLast=q["lastWord"]
end
if prevLast<>words~items then raise syntax 88.900 array("Semantic cues do not cover transcript")
starts[1]=0;starts~append(duration)
plan=.array~new;uses=.directory~new;prepUses=.directory~new;last=""
do k=1 to cues~items
 q=cues[k];t0=starts[k];finish=starts[k+1];slot=finish-t0
 if slot<480 then raise syntax 88.900 array("Cue timing too short")
 speechStart=words[q["firstWord"]]["startMs"];speechEnd=words[q["lastWord"]]["endMs"]
 aw=words[q["accentWord"]];accent=(aw["startMs"]+aw["endMs"])/2
 sum=0;num=0
 do i=trunc(speechStart/20)+1 to min(audio["frames"]~items,trunc(speechEnd/20)+1)
  sum+=audio["frames"][i]["rms"];num+=1
 end
 level=min(1,2.25*(sum/max(1,num))/max(.001,rmax))
 drive=min(1,max(0,(.85*q["energy"]+.15*level)*profile["expressiveEnergyGain"]))
 if c["mode"]=="acoustic-only" then drive=min(1,level*profile["expressiveEnergyGain"])
 best=1e9;chosen=.nil
 do x over pool
  if \idx~hasIndex(x["clip"]) then iterate
  coverage=x["traits"]["handCoverage"]
  if coverage<.22 then iterate
  speed=rescale(x["traits"]["sourceWristSpeed"],lo["sourceWristSpeed"],hi["sourceWristSpeed"])
  height=rescale(x["traits"]["sourceMeanHeight"],lo["sourceMeanHeight"],hi["sourceMeanHeight"])
  asym=rescale(x["traits"]["sourceAsymmetry"],lo["sourceAsymmetry"],hi["sourceAsymmetry"])
  shape=x["handShape"];mp=.95
  if shape==q["shape"] then mp=0
  else if shape=="mixed" | q["shape"]=="mixed" then mp=.4
  else if q["shape"]=="point" & shape=="closed-or-curled" then mp=.45
  repeat=0;if uses~hasIndex(x["clip"]) then repeat=uses[x["clip"]]
  /* Words dominate the target. Duration/visibility are practical
     constraints. Use the measured corpus range, not a fabricated gesture. */
  score=mp+.66*abs(drive-speed)+.48*abs(q["height"]-height)+.40*abs(q["asymmetry"]-asym)+.55*abs(slot*.8-x["durationMs"])/slot+.60*(1-coverage)+.19*repeat
  if c["mode"]=="acoustic-only" then score=.66*abs(drive-speed)+.55*abs(slot*.8-x["durationMs"])/slot+.60*(1-coverage)+.19*repeat
  if x["clip"]==last then score+=.65
  if score<best then do;best=score;chosen=x;end
 end
 if chosen==.nil then raise syntax 88.900 array("No candidates")
 id=chosen["clip"];if uses~hasIndex(id) then uses[id]+=1;else uses[id]=1
 last=id
 active=40*trunc(min(slot,max(520,min(slot*.93,chosen["durationMs"]*1.32)))/40+.5)
 /* Keep the selected observed trajectory, but align its measured movement
    anchor rather than assuming every gesture peaks at 55%. Warp either
    side by at most a 1.5x relative speed-up, including quantized bounds. */
 sourceAnchor=anchors[id];sourceFrac=sourceAnchor/idx[id]["durationMs"]
 offset=40*trunc(max(0,min(slot-active,accent-t0-active*sourceFrac))/40+.5)
 targetFrac=max(sourceFrac/1.5,min(1-(1-sourceFrac)/1.5,(accent-t0-offset)/active))
 targetAnchor=targetFrac*active

 d=q~copy;d["index"]=k;d["startMs"]=t0;d["endMs"]=finish;d["speechStartMs"]=speechStart;d["speechEndMs"]=speechEnd;d["accentMs"]=accent;d["accentText"]=aw["word"]
 phrase="";do z=q["firstWord"] to q["lastWord"];phrase=phrase words[z]["word"];end
 d["phrase"]=phrase~strip;d["referenceClip"]=id;d["sourceHandShape"]=chosen["handShape"];d["shapeMatch"]=(chosen["handShape"]==q["shape"]);d["sourceStartMs"]=chosen["sourceStartMs"];d["sourceEndMs"]=chosen["sourceEndMs"];d["activeMs"]=active;d["offsetMs"]=offset;d["audioLevel"]=level;d["drive"]=drive
 /* Retrieve a moving preparation that joins the principal stroke.
    Keep the newly planned stroke offset and selected primary source. */
 d["sourceMotionAnchorMs"]=sourceAnchor;d["sourceMotionAnchorFraction"]=sourceFrac
 d["targetMotionAnchorMs"]=t0+offset+targetAnchor
 d["targetMotionAnchorFraction"]=targetFrac;d["plannedAccentErrorMs"]=abs(d["targetMotionAnchorMs"]-accent)
 d["preparationMs"]=0
 if offset>=c["prepMinGapMs"] & q["energy"]>=c["prepMinEnergy"] & c["mode"]\=="acoustic-only" then do
  targetClip=idx[id]
  targetBody=ref["bodyFrames"][targetClip["timelineStartMs"]/80+1]["bones"]
  prepBest=1e9;prepChoice=.nil
  do p over pool
   if p["clip"]==id | \idx~hasIndex(p["clip"]) then iterate
   pt=p["traits"];if pt["handCoverage"]<.4 then iterate
   if p["durationMs"]<offset*.5 | p["durationMs"]>offset*1.5 then iterate
   pClip=idx[p["clip"]]
   pb=ref["bodyFrames"][pClip["timelineStartMs"]/80+trunc(pClip["durationMs"]/80)]["bones"]
   join=0
   do side over .array~of("Left","Right")
    do part over .array~of("Arm","ForeArm","Hand")
     bn="mixamorig"side||part
     if pb~hasIndex(bn) & targetBody~hasIndex(bn) then do
      dot=0;do j=1 to 4;dot+=pb[bn][j]*targetBody[bn][j];end
      join+=1-min(1,abs(dot))
     end
    end
   end
   pspeed=rescale(pt["sourceWristSpeed"],lo["sourceWristSpeed"],hi["sourceWristSpeed"])
   pheight=rescale(pt["sourceMeanHeight"],lo["sourceMeanHeight"],hi["sourceMeanHeight"])
   prepeat=0;if prepUses~hasIndex(p["clip"]) then prepeat=prepUses[p["clip"]]
   if uses~hasIndex(p["clip"]) then prepeat+=uses[p["clip"]]
   pscore=.8*abs(offset-p["durationMs"])/offset+.7*(1-pt["handCoverage"])+.55*abs(pspeed-drive*.8)+.30*abs(pheight-q["height"]*.8)+2*join+.45*prepeat
   if pscore<prepBest then do;prepBest=pscore;prepChoice=p;end
  end
  if prepChoice\==.nil then do
   d["preparationMs"]=offset;d["preparationClip"]=prepChoice["clip"];d["preparationHandShape"]=prepChoice["handShape"];d["preparationJoinMs"]=min(480,40*trunc(offset/120));d["preparationScore"]=prepBest;d["preparationSourceStartMs"]=prepChoice["sourceStartMs"];d["preparationSourceEndMs"]=prepChoice["sourceEndMs"]
   if prepUses~hasIndex(prepChoice["clip"]) then prepUses[prepChoice["clip"]]+=1;else prepUses[prepChoice["clip"]]=1
   say "Preparation" k prepChoice["clip"] offset "ms; join" d["preparationJoinMs"] "ms"
  end
 end
 plan~append(d);say c["tag"] k t0 finish id q["shape"] chosen["handShape"] aw["word"]
end
if c["planOnly"]=="yes" then do;.json~toJsonFile(c["plan"],plan);exit 0;end
/* Interpolate captured trajectory by cue time, crossfade from the
   preceding slot, and preserve exact audio lip shapes (apart from
   separate smile/frown/dimple corners). */
frames=.array~new;bframes=.array~new;lastHead=.nil;lastBody=.nil;prevCue=.nil;prevFaceEnv=0
do d over plan
 clip=idx[d["referenceClip"]];c0=clip["timelineStartMs"];cd=clip["durationMs"];t0=d["startMs"];finish=d["endMs"]
 oldHead=lastHead;oldBody=lastBody;oldFaceEnv=prevFaceEnv
 do t=t0 to finish-1 by 40
  local=t-t0;fade=smooth(min(1,local/profile["crossfadeMs"]))
  u=max(0,min(1,(local-d["offsetMs"])/d["activeMs"]))
  target=d["targetMotionAnchorFraction"];source=d["sourceMotionAnchorFraction"]
  if u<=target then mapped=source*u/target
  else mapped=source+(1-source)*(u-target)/(1-target)
  pos=min(cd-40,cd*mapped)
  fp=pos/40;fi=trunc(fp);f=ref["frames"][c0/40+fi+1];g=ref["frames"][c0/40+min(cd/40-1,fi+1)+1]
  head=nlerp(f["headWorldQ"],g["headWorldQ"],fp-fi)
  prepping=d["preparationMs"]>0 & local<d["preparationMs"]
  if prepping then do
   pc=idx[d["preparationClip"]];pc0=pc["timelineStartMs"];pcd=pc["durationMs"]
   pp=min(pcd-40,(pcd-40)*local/d["preparationMs"])
   pi=trunc(pp/40);pf=ref["frames"][pc0/40+pi+1];pg=ref["frames"][pc0/40+min(pcd/40-1,pi+1)+1]
   joinFade=smooth(max(0,min(1,(local-d["preparationMs"]+d["preparationJoinMs"])/d["preparationJoinMs"])))
   ph=nlerp(pf["headWorldQ"],pg["headWorldQ"],pp/40-pi)
   head=nlerp(ph,head,joinFade)
  end
  if oldHead\==.nil then head=nlerp(oldHead,head,fade)
  lastHead=head;head=nlerp(headRest,head,profile["headGain"])
  af=audio["frames"][t/20+1];w=.array~new
  /* Intent envelope eases over connective clauses and through pauses.
     Semantic brows and mouth corners ride above acoustic expression,
     not over viseme closure or vowel geometry. */
  env=min(1,max(.18,(d["speechEndMs"]+240-t)/260))
  if prevCue==.nil then env=env*min(1,(t+100)/240)
  /* Phrase intent persists, but the authored word gets a smooth accent
     with a brief lead and release. Never rewrite articulation channels. */
  deltaMs=t-d["accentMs"];lead=360;release=480
  if d~hasIndex("faceLeadMs") then lead=d["faceLeadMs"]
  if d~hasIndex("faceReleaseMs") then release=d["faceReleaseMs"]
  if lead<120 | lead>480 | release<160 | release>720 then raise syntax 88.900 array("Face timing out of bounds")
  window=release;if deltaMs<0 then window=lead
  pulse=1-smooth(min(1,abs(deltaMs)/window))
  env=env*(.58+.42*pulse)*(1+.20*d["drive"]*pulse)
  prevFaceEnv=env
  semFade=smooth(min(1,(local+40)/260))
  suppress=min(1,max(af["plain"][25]/.22,af["plain"][30]/.13))
  do k=1 to names~items
   n=names[k];corner=n~left(10)=="mouthSmile" | n~left(10)=="mouthFrown" | n~left(11)=="mouthDimple"
   if n~left(3)=="jaw" | n~left(5)=="mouth" then z=af["plain"][k];else z=af["w"][k]
   x=0;if d["face"]~hasIndex(n) then x=d["face"][n]*env
   y=0;if prevCue\==.nil then if prevCue["face"]~hasIndex(n) then y=prevCue["face"][n]*oldFaceEnv
   delta=(y*(1-semFade)+x*semFade)*profile["semanticFaceGain"]
   if corner then delta*=1-.85*suppress
   if delta\=0 then z=max(0,min(1,z+delta))~format(,8)
   w~append(z)
  end
  row=.directory~new;row["t"]=t;row["clip"]="cross";row["sourceMs"]=clip["startMs"]+pos;row["referenceClip"]=clip["id"];row["semanticCue"]=d["index"];row["w"]=w;row["expressiveW"]=w;row["headWorldQ"]=head;row["semanticEnvelope"]=env;row["semanticAccentPulse"]=pulse
  row["bodyTime"]=trunc(t/80)*80;row["bodyNext"]=min(trunc((duration-1)/80)*80,row["bodyTime"]+80);row["bodyAlpha"]=(t//80)/80
  if row["bodyTime"]=row["bodyNext"] then row["bodyAlpha"]=0
  if prepping then do;row["phase"]="preparation";row["preparationClip"]=pc["id"];end
  else if local<d["offsetMs"] then row["phase"]="hold-before";else if local<d["offsetMs"]+d["activeMs"] then row["phase"]="stroke";else row["phase"]="hold-after"
  frames~append(row)
  if t//80<>0 then iterate
  bp=min(cd-80,pos)/80;bi=trunc(bp);a=ref["bodyFrames"][c0/80+bi+1];b=ref["bodyFrames"][c0/80+min(cd/80-1,bi+1)+1]
  bones=.directory~new
  do n over a["bones"]~allIndexes
   qq=nlerp(a["bones"][n],b["bones"][n],bp-bi)
   if prepping then do
    ppos=min(pcd-80,pp)/80;pbi=trunc(ppos)
    pa=ref["bodyFrames"][pc0/80+pbi+1];pb=ref["bodyFrames"][pc0/80+min(pcd/80-1,pbi+1)+1]
    if pa["bones"]~hasIndex(n) & pb["bones"]~hasIndex(n) then do
     pq=nlerp(pa["bones"][n],pb["bones"][n],ppos-pbi)
     qq=nlerp(pq,qq,joinFade)
    end
   end
   if oldBody\==.nil then if oldBody~hasIndex(n) then qq=nlerp(oldBody[n],qq,fade)
   bones[n]=qq
  end
  body=.directory~new;body["t"]=t;body["clip"]="cross";body["sourceMs"]=clip["startMs"]+pos;body["referenceClip"]=clip["id"];body["bones"]=bones;body["rootOffset"]=.array~of(0,0,0);body["valid"]=a["valid"];body["semanticCue"]=d["index"]
  body["phase"]=row["phase"];if prepping then body["preparationClip"]=pc["id"]
  bframes~append(body);lastBody=bones
 end
 prevCue=d
end
out=.directory~new;out["schema"]="performance-slam.semantic-performer/1";out["profile"]=c["tag"];out["characterParameters"]=profile;out["durationMs"]=duration;out["fps"]=25;out["bodyFps"]=12.5;out["names"]=names;out["frames"]=frames;out["bodyFrames"]=bframes;out["plan"]=plan
out["description"]="Observed-motion anchor timing and accent-conditioned expression; requires physical qualification"
out["characterParameters"]["name"]="Expressive Presenter"
.json~toJsonFile(c["output"],out);.json~toJsonFile(c["plan"],plan)
say "Generated" frames~items "face" bframes~items "body frames"
exit 0
/* Observed source wrist-motion energy: sum of squared 80 ms shoulder-
   relative wrist displacements, three-interval smoothing. Select strongest
   interior interval; this is a kinematic emphasis proxy, not a semantic label. */
strokeAnchor: procedure
 use strict arg ref,clip,order
 cd=clip["durationMs"];n=cd/80
 if n<3 then return cd*.5
 prev=.nil;energy=.array~new
 do j=1 to n
  frame=ref["bodyFrames"][clip["timelineStartMs"]/80+j]
  if frame["clip"]\==clip["id"] then raise syntax 88.900 array("Source clip boundary mismatch")
  w=wrists(frame["bones"],order)
  if prev\==.nil then do
   sum=0
   do side=1 to 2
    do k=1 to 3;sum+=(w[side][k]-prev[side][k])**2;end
   end
   energy~append(sum)
  end
  prev=w
 end
 best=-1;at=cd*.5
 do j=1 to energy~items
  ms=(j-.5)*80
  if ms<cd*.15 | ms>cd*.85 then iterate
  val=0
  do k=max(1,j-1) to min(energy~items,j+1);val+=energy[k];end
  val=val/(min(energy~items,j+1)-max(1,j-1)+1)
  if val>best then do;best=val;at=ms;end
 end
 if best<=1e-8 then return cd*.5
 return at
wrists: procedure
 use strict arg bones,order
 q=.directory~new;pos=.directory~new
 do b over order
  n=b["name"];par=b["parent"];local=b["localQ"];if bones~hasIndex(n) then local=bones[n]
  if par=="" then do;q[n]=local;pos[n]=b["local"];end
  else do
   q[n]=qmul(q[par],local)
   pos[n]=vadd(pos[par],qrotate(q[par],b["local"]))
  end
 end
 wristPair=.array~new
 do side over .array~of("Left","Right")
  a=pos["mixamorig"||side||"Hand"];b=pos["mixamorig"||side||"Arm"]
  v=.array~new;do i=1 to 3;v~append(a[i]-b[i]);end
  wristPair~append(v)
 end
 return wristPair
vadd: procedure
 use strict arg a,b
 return .array~of(a[1]+b[1],a[2]+b[2],a[3]+b[3])
qmul: procedure
 use strict arg a,b
 return .array~of(a[4]*b[1]+a[1]*b[4]+a[2]*b[3]-a[3]*b[2], a[4]*b[2]-a[1]*b[3]+a[2]*b[4]+a[3]*b[1], a[4]*b[3]+a[1]*b[2]-a[2]*b[1]+a[3]*b[4], a[4]*b[4]-a[1]*b[1]-a[2]*b[2]-a[3]*b[3])
qrotate: procedure
 use strict arg q,v
 r=qmul(qmul(q,.array~of(v[1],v[2],v[3],0)),.array~of(-q[1],-q[2],-q[3],q[4]))
 return .array~of(r[1],r[2],r[3])
smooth: procedure
 use strict arg t
 return t*t*(3-2*t)
rescale: procedure
 use strict arg x,a,b
 if b-a<1e-8 then return .5
 return max(0,min(1,(x-a)/(b-a)))
nlerp: procedure
 use strict arg a,b,t
 d=0;do i=1 to 4;d+=a[i]*b[i];end
 sign=1;if d<0 then sign=-1
 q=.array~new;s=0
 do i=1 to 4;x=(1-t)*a[i]+t*sign*b[i];q~append(x);s+=x*x;end
 if s<1e-12 then raise syntax 88.900 array("Zero quaternion")
 n=1;do 18;n=(n+s/n)/2;end
 do i=1 to 4;q[i]=(q[i]/n)~format(,8);end
 return q
::requires "json.cls"
