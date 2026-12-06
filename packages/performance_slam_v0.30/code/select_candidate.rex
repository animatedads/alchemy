/* Acceptance is global on re-composed guarded samples. Do not accept an
   improvement bought by wider cue errors or collapsing wrist movement. */
numeric digits 18
parse arg baselineFile output paths
baseline=.json~fromJsonFile(baselineFile)
bestScore=baseline["meanPeakErrorMs"]+.35*baseline["meanSlotPeakErrorMs"]
winner="baseline";count=0;rows=.array~new
do while paths~words>0
 parse var paths folder paths
 c=.json~fromJsonFile(folder"/measure.json");count+=1
 if c["frames"]<>baseline["frames"] | c["cueCount"]<>baseline["cueCount"] then raise syntax 88.900 array("Candidate dimensions mismatch")
 travelRatio=c["totalTravelCm"]/baseline["totalTravelCm"];minTravel=1;minimum=.6
 do i=1 to c["cueCount"]
  if c["timing"][i]["accentMs"]<>baseline["timing"][i]["accentMs"] then raise syntax 88.900 array("Accent timing changed")
  minTravel=min(minTravel,c["timing"][i]["travelCm"]/max(.01,baseline["timing"][i]["travelCm"]))
 end
 accepted=(c["meanPeakErrorMs"]<baseline["meanPeakErrorMs"] & c["meanSlotPeakErrorMs"]<=baseline["meanSlotPeakErrorMs"]+40 & travelRatio>=.90 & minTravel>=minimum)
 score=c["meanPeakErrorMs"]+.35*c["meanSlotPeakErrorMs"]+150*max(0,1-travelRatio)
 row=.directory~new;row["variant"]=folder;row["meanPeakErrorMs"]=c["meanPeakErrorMs"];row["meanSlotPeakErrorMs"]=c["meanSlotPeakErrorMs"];row["travelRatio"]=travelRatio;row["minimumCueTravelRatio"]=minTravel;row["accepted"]=accepted;row["score"]=score;rows~append(row)
 if accepted & score<bestScore then do;winner=folder;bestScore=score;end
end
r=.directory~new;r["winner"]=winner;r["score"]=bestScore;r["variants"]=rows
.json~toJsonFile(output,r)
say "Best fully guarded candidate" winner
exit 0
::requires "json.cls"
