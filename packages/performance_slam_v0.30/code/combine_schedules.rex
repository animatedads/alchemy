/* Select measured cue-local candidates with a travel floor; because joins
   couple neighbours, the combined schedule must be recomposed and guarded
   as a whole before it can pass. No source clip changes. */
numeric digits 18
parse arg baseSchedule baseMeasure output paths
baseline=.json~fromJsonFile(baseSchedule);bm=.json~fromJsonFile(baseMeasure)["timing"]
options=.array~new
do while paths~words>0
 parse var paths folder paths
 item=.directory~new
 item["schedule"]=.json~fromJsonFile(folder"/schedule.json")
 item["timing"]=.json~fromJsonFile(folder"/measure.json")["timing"]
 if item["schedule"]~items<>baseline~items | item["timing"]~items<>bm~items then raise syntax 88.900 array("Candidate count mismatch")
 options~append(item)
end
chosen=.array~new
do i=1 to baseline~items
 old=bm[i];best=baseline[i];lowest=score(old,old)
 do candidate over options
  s=candidate["schedule"][i];m=candidate["timing"][i]
  if s["index"]<>i | m["cue"]<>i | s["referenceClip"]\==best["referenceClip"] | old["accentMs"]<>m["accentMs"] then raise syntax 88.900 array("Candidate identity mismatch")
  if m["travelCm"]<old["travelCm"]*.75 then iterate
  v=score(m,old)
  if v<lowest then do;lowest=v;best=s;end
 end
 chosen~append(best)
end
.json~toJsonFile(output,chosen)
exit 0
score: procedure
 use strict arg m,old
 return m["errorMs"]+.35*m["slotErrorMs"]+200*max(0,1-m["travelCm"]/max(.01,old["travelCm"]))
::requires "json.cls"
