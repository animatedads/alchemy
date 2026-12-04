/* Architecture: Tom Dyer | Coding: ChatGPT.
   Four validated original v0.14 gesture windows. Actual source motion score
   and observed (not estimated) hand coverage. Source audio descriptors were
   not stored with the v0.14 window export; explicitly absent. */
parse arg root outPath
spec=.json~fromJsonFile(root"/spec.json")
clips=.array~new
do c over spec["clips"]
  s=.stream~new(root"/"c["gesture"]);s~open("read")
  motion=0;rows=0;observed=0
  do while s~lines>0
    f=.json~fromJSON(s~linein)
    if f["motion"]==.nil then iterate
    motion+=f["motion"];rows+=1
    do side over .array~of("left","right")
      if f[side]\==.nil then if f[side]["hand"]\==.nil then observed+=1
    end
  end
  s~close
  if rows=0 then raise syntax 88.900 array("No observations")
  d=.directory~new;d["clip"]=c["id"];d["durationMs"]=c["endMs"]-c["startMs"];d["sourceStartMs"]=c["startMs"];d["sourceEndMs"]=c["endMs"];d["motion"]=motion/rows;d["sourceRms"]=.nil;d["sourcePitch"]=.nil;d["observedHandSides"]=observed;d["poseRows"]=rows;d["handShape"]="observed trajectories"
  clips~append(d)
end
o=.directory~new;o["profile"]="ollie";o["candidates"]=clips
.json~toJsonFile(outPath,o)
::requires "json.cls"
