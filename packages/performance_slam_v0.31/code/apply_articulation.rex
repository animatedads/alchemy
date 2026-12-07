/* Local post-composer mouth overlay. Does not alter timing, body, head or expressive corners. */
numeric digits 16
parse arg trackFile libraryFile evalFile engineEvalFile alignmentFile profile mode strength output evidence
if strength=="" then strength=.65
if \strength~datatype("N") | strength<=0 | strength>1 then raise syntax 88.900 array("Strength outside (0,1]")
if stream(output,"C","query exists")\=="" then raise syntax 88.900 array("Refusing to replace published track")
track=.json~fromJsonFile(trackFile);lib=.json~fromJsonFile(libraryFile);ev=.json~fromJsonFile(evalFile);align=.json~fromJsonFile(alignmentFile)
recommended=.LearnedArticulation~validateEvidence(lib,ev,profile)
recommended=.LearnedArticulation~validateEngineEvidence(.json~fromJsonFile(engineEvalFile),profile,recommended)
if mode=="auto" then mode=recommended
if mode\==recommended then raise syntax 88.900 array("Mode not supported by admission evidence; use auto")
model=.LearnedArticulation~new(lib,profile,mode)
if track["durationMs"]<>align["durationMs"] | align["schema"]\=="performance-slam.author-alignment/1" | align["method"]\=="transcript-forced" then raise syntax 88.900 array("Alignment does not match target duration/method")
names=.LearnedArticulation~names
if track["names"]~items<>51 then raise syntax 88.900 array("Wrong track channel count")
do j=1 to 51
  if track["names"][j]\==names[j] then raise syntax 88.900 array("Track channel order mismatch")
end
segments=model~prepare(align["phones"],track["durationMs"]);i=1
counts=.directory~new
do tag over .array~of("phone","class","silence","fallback")
  counts[tag]=0
end
frames=track["frames"];changed=0;closure=0;previous=-1
if frames~items=0 | segments~items=0 then raise syntax 88.900 array("Empty performance or alignment")
do row over frames
  t=row["t"]
  if \t~datatype("W") | t<=previous | t>=track["durationMs"] then raise syntax 88.900 array("Invalid track timeline")
  previous=t
  if \row~hasIndex("w") then raise syntax 88.900 array("Missing face weights")
  do key over .array~of("w","expressiveW","plain")
    if \row~hasIndex(key) then iterate
    if row[key]~items<>51 then raise syntax 88.900 array("Invalid face row width")
    do x over row[key]
      if \x~datatype("N") | x<0 | x>1 then raise syntax 88.900 array("Invalid baseline face weight")
    end
  end
  do while i<segments~items & t>=segments[i]["endMs"];i+=1;end
  sampled=model~sample(segments,i,t)
  if sampled==.nil then do
    counts["fallback"]+=1;iterate
  end
  seg=segments[i];tag=seg["tag"];counts[tag]+=1
  /* Fade only the learned contribution around an unsupported interval,
     never fabricate a missing phone. */
  influence=strength
  if i>1 then if segments[i-1]["tag"]=="fallback" | segments[i-1]["endMs"]<>seg["startMs"] then influence=min(influence,strength*min(1,(t-seg["startMs"])/36))
  if i<segments~items then if segments[i+1]["tag"]=="fallback" | segments[i+1]["startMs"]<>seg["endMs"] then influence=min(influence,strength*min(1,(seg["endMs"]-t)/36))
  ph=seg["phone"];f=(t-seg["startMs"])/(seg["endMs"]-seg["startMs"])
  /* p/b/m centre requires closure. Keep the avatar's geometry-independent
     jaw guard conservative; this is not a mesh contact assertion. */
  if wordpos(ph,"p b m")>0 & f>=.2 & f<=.8 then do
    sampled[25]=min(sampled[25],.035);closure+=1
  end
  do j over model~indices
    range=lib["mouthRange"][names[j]]
    target=min(range["p99"],sampled[j])
    if tag=="silence" then target=min(target,lib["neutral"][j])
    do key over .array~of("w","expressiveW","plain")
      if \row~hasIndex(key) then iterate
      old=row[key][j]
      next=max(0,min(1,(1-influence)*old+influence*target))
      if j==25 & wordpos(ph,"p b m")>0 & f>=.2 & f<=.8 then next=min(.035,next)
      row[key][j]=next
      if key=="w" & abs(next-old)>1e-8 then changed+=1
    end
  end
end
if counts["fallback"]/frames~items>.10 | counts["phone"]+counts["class"]=0 then raise syntax 88.900 array("Insufficient target coverage; retain baseline")
track["articulationRevision"]="v0.31 guarded learned mouth"
track["articulationMode"]=mode
.json~toJsonFile(output,track)
r=.directory~new;r["frames"]=frames~items;r["mode"]=mode;r["frameCounts"]=counts;r["mouthValuesChanged"]=changed;r["mouthChannels"]=model~indices~items;r["bilabialGuardFrames"]=closure;r["strength"]=strength
.json~toJsonFile(evidence,r)
say "Learned mouth overlay applied:" frames~items "frames;" changed "values changed;"
say "Phone/class/silence/fallback:" counts["phone"] counts["class"] counts["silence"] counts["fallback"]
exit 0
::requires "json.cls"
::requires "Articulation.cls"
