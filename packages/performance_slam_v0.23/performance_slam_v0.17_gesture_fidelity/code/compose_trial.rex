/* Architecture: Tom Dyer | Coding: ChatGPT.
   Deterministic retrieval and timing, not source video replay or semantic
   emotion inference. Shared phoneme articulation; independently selected
   reference head/arm/finger and upper-face trajectories. */
numeric digits 18
parse arg cfg
j=.json~fromJsonFile(cfg)
audio=.json~fromJsonFile(j["audio"]);ref=.json~fromJsonFile(j["motion"]);cm=.json~fromJsonFile(j["candidates"])
names=ref["names"];if names~items<>audio["names"]~items then raise syntax 88.900 array("Rig channel count mismatch")
do k=1 to names~items;if names[k]\==audio["names"][k] then raise syntax 88.900 array("Rig channel order mismatch");end
duration=audio["durationMs"];slot=1200
if duration//slot<>0 | duration//80<>0 then raise syntax 88.900 array("Trial duration must be multiple of 1200ms")
/* Acoustic slot descriptors are relative to this voice (no comparison of
   absolute male/female pitch). Pitch variation uses coefficient of range. */
slots=.array~new;rmin=1;rmax=0;pmin=100;pmax=0
do t0=0 to duration-1 by slot
 rms=0;f0=0;v=0;low=100000;high=0;peak=-1;peakT=t0
 do i=t0/20+1 to (t0+slot)/20
   f=audio["frames"][i];r=f["rms"];rms+=r
   if r>peak then do;peak=r;peakT=f["t"];end
   if f["f0"]\==.nil then do
    z=f["f0"];if z>0 then do;f0+=z;v+=1;low=min(low,z);high=max(high,z);end
   end
 end
 rms=rms/(slot/20);variation=0;if v>1 then variation=(high-low)/(f0/v)
 d=.directory~new;d["startMs"]=t0;d["targetRms"]=rms;d["pitchVariation"]=variation;d["accentPeakMs"]=peakT
 slots~append(d);rmin=min(rmin,rms);rmax=max(rmax,rms);pmin=min(pmin,variation);pmax=max(pmax,variation)
end
mmin=1000;mmax=0;crmin=1;crmax=0
eligible=0;coverageFloor=.35;if j~hasIndex("minimumHandCoverage") then coverageFloor=j["minimumHandCoverage"]
do c over cm["candidates"]
 if c["traits"]["handCoverage"]<coverageFloor | c["durationMs"]<560 | c["durationMs"]>1600 then iterate
 eligible+=1
 mmin=min(mmin,c["traits"]["sourceWristSpeed"]);mmax=max(mmax,c["traits"]["sourceWristSpeed"])
 if c["sourceRms"]\==.nil then do;crmin=min(crmin,c["sourceRms"]);crmax=max(crmax,c["sourceRms"]);end
end
index=.directory~new;do c over ref["clips"];index[c["id"]]=c;end
uses=.directory~new;last="";plan=.array~new
do d over slots
 drive=.65*rescale(d["targetRms"],rmin,rmax)+.35*rescale(d["pitchVariation"],pmin,pmax)
 best=1e9;chosen=.nil
 do c over cm["candidates"]
  id=c["clip"];repeat=0;if uses~hasIndex(id) then repeat=uses[id]
  if eligible>=slots~items & repeat>0 then iterate
  traits=c["traits"];coverage=traits["handCoverage"]
  if coverage<coverageFloor | c["durationMs"]<560 | c["durationMs"]>1600 then iterate
  motion=rescale(traits["sourceWristSpeed"],mmin,mmax);level=.5
  if c["sourceRms"]\==.nil then level=rescale(c["sourceRms"],crmin,crmax)
  /* Prefer coherent windows and observed hands, avoid repetition, use
     relative audio/gesture intensity, never imitate the source speaker. */
  coverage=c["observedHandSides"]/max(1,2*c["poseRows"])
  bend=0;if traits["fingerBendChange"]\==.nil then bend=min(1,traits["fingerBendChange"]/.12)
  score=.8*abs(drive-motion)+.30*abs(drive-level)+.75*abs(c["durationMs"]-slot)/slot+1.3*(1-coverage)+.30*(1-bend)+.85*repeat+1.0*drive*(1-traits["sourceHighFraction"])+.7*drive*(1-min(1,traits["highHandLateralReversals"]/4))
  if id==last then score+=2
  if score<best then do;best=score;chosen=c;end
 end
 if chosen==.nil then raise syntax 88.900 array("No qualifying gesture for observation floor")
 id=chosen["clip"];if uses~hasIndex(id) then uses[id]+=1;else uses[id]=1
 last=id;d["energy"]=drive;d["referenceClip"]=id;d["sourceStartMs"]=chosen["sourceStartMs"];d["sourceEndMs"]=chosen["sourceEndMs"];d["sourceHandShape"]=chosen["handShape"]
 d["sourceMotion"]=chosen["motion"];d["score"]=best;d["observedHandCoverage"]=chosen["observedHandSides"]/max(1,2*chosen["poseRows"])
 if chosen~hasIndex("sourceSha256") then d["sourceSha256"]=chosen["sourceSha256"]
 d["traits"]=chosen["traits"]
 active=min(slot,max(400,chosen["durationMs"]));active=40*trunc(active/40+.5)
 offset=max(0,min(slot-active,d["accentPeakMs"]-d["startMs"]-active*.45));offset=40*trunc(offset/40+.5)
 d["activeMs"]=active;d["offsetMs"]=offset
 plan~append(d);say j["tag"] d["startMs"] id "intensity" drive~format(,3) "active" active "offset" offset
end
/* Precomputed local rotations at 12.5 fps, smooth signed quaternion
   interpolation. Fixed camera and zero source-camera translations. */
bframes=.array~new;frames=.array~new;prevBody=.nil;prevFace=.nil;prevHead=.nil
do d over plan
 c=index[d["referenceClip"]];c0=c["timelineStartMs"];cd=c["durationMs"];t0=d["startMs"];oldBody=prevBody;oldFace=prevFace;oldHead=prevHead
 do local=0 to slot-1 by 40
  t=t0+local
  pos=cd*max(0,min(1,(local-d["offsetMs"])/d["activeMs"]));pos=min(cd-40,pos)
  fade=min(1,local/160);fade=fade*fade*(3-2*fade)
  fpos=pos/40;fi=trunc(fpos);a=ref["frames"][c0/40+fi+1];b=ref["frames"][c0/40+min(cd/40-1,fi+1)+1];mix=fpos-fi
  w=.array~new;actualAudio=audio["frames"][t/20+1]["plain"];srcW=.array~new
  do k=1 to names~items
   n=names[k];z=a["w"][k]*(1-mix)+b["w"][k]*mix
   if oldFace\==.nil then if fade<1 then z=oldFace[k]*(1-fade)+z*fade
   srcW~append(z)
   /* ALL lower-face/articulation channels copied bit-for-bit from same
      audio performance. Independent upper face includes eye gaze/blink,
      cheek/nose and measured brow trajectories. */
   if n~left(3)=="jaw" | n~left(5)=="mouth" then w~append(actualAudio[k]);else w~append(max(0,min(1,z))~format(,8))
  end
  head=nlerp(a["headWorldQ"],b["headWorldQ"],mix)
  if oldHead\==.nil & fade<1 then head=nlerp(oldHead,head,fade)
  f=.directory~new;f["t"]=t;f["clip"]="cross";f["sourceMs"]=c["startMs"]+pos;f["referenceClip"]=c["id"];f["w"]=w;f["expressiveW"]=w;f["headWorldQ"]=head
  f["bodyTime"]=trunc(t/80)*80;f["bodyNext"]=min(duration-80,f["bodyTime"]+80);f["bodyAlpha"]=(t//80)/80;if f["bodyTime"]=f["bodyNext"] then f["bodyAlpha"]=0
  frames~append(f);prevFace=srcW;prevHead=head
  if local//80<>0 then iterate
  bp=min(cd-80,pos)/80;bi=trunc(bp);alpha=bp-bi
  aa=ref["bodyFrames"][c0/80+bi+1];bb=ref["bodyFrames"][c0/80+min(cd/80-1,bi+1)+1]
  bones=.directory~new
  do n over aa["bones"]~allIndexes
   q=nlerp(aa["bones"][n],bb["bones"][n],alpha)
   if oldBody\==.nil & fade<1 then q=nlerp(oldBody[n],q,fade)
   bones[n]=q
  end
  body=.directory~new;body["t"]=t;body["clip"]="cross";body["sourceMs"]=c["startMs"]+pos;body["referenceClip"]=c["id"];body["bones"]=bones
  body["rootOffset"]=.array~of(0,0,0);body["sourceValid"]=aa["valid"];body["valid"]=.directory~new
  do side over .array~of("left","right")
   mode=aa["valid"][side]
   if alpha>0 then do
    if mode=="observed hand" & bb["valid"][side]=="observed hand" then mode="interpolated observed endpoints"
    else mode="interpolated with estimated hand"
   end
   if oldBody\==.nil & fade<1 then mode="transition (estimated)"
   body["valid"][side]=mode
  end
  body["synthesis"]="Time-warped retrieved trajectory; sourceValid records original source side; valid distinguishes interpolated and transition poses."
  bframes~append(body);prevBody=bones
 end
end
out=.directory~new;out["schema"]="performance-slam.cross-performer/1";out["profile"]=j["tag"];out["names"]=names
out["durationMs"]=duration;out["fps"]=25;out["bodyFps"]=12.5;out["frames"]=frames;out["bodyFrames"]=bframes;out["plan"]=plan
out["description"]="Voice-only v0.9 shared speech articulation with independent measured gesture retrieval and upper-face trajectories"
.json~toJsonFile(j["out"],out);.json~toJsonFile(j["plan"],plan)
say "Output" frames~items "face frames" bframes~items "body frames"
exit 0
rescale: procedure
 use strict arg value,lo,hi
 if hi-lo<1e-8 then return .5
 return max(0,min(1,(value-lo)/(hi-lo)))
nlerp: procedure
 use strict arg a,b,t
 d=0;do k=1 to 4;d+=a[k]*b[k];end
 sign=1;if d<0 then sign=-1
 q=.array~new;s=0
 do k=1 to 4;x=(1-t)*a[k]+t*sign*b[k];q~append(x);s+=x*x;end
 if s<1e-12 then raise syntax 88.900 array("Zero quaternion")
 n=1;do 18;n=(n+s/n)/2;end
 do k=1 to 4;q[k]=(q[k]/n)~format(,8);end
 return q
::requires "json.cls"
