/* Architecture: Tom Dyer | Coding: ChatGPT.
   Director is a separate client of the same audio-performance material
   and selected gesture plan. "forPurpose" is a brief, not an inferred
   emotion. Cuts affect camera only, never skeletal state or audio time. */
numeric digits 18
parse arg cfg
c=.json~fromJsonFile(cfg);brief=.json~fromJsonFile(c["brief"]);audio=.json~fromJsonFile(c["audio"]);track=.json~fromJsonFile(c["performance"])
duration=track["durationMs"]
if duration<>audio["durationMs"] then raise syntax 88.900 array("Material duration mismatch")
if brief["forPurpose"]=="" then raise syntax 88.900 array("Director needs purpose")
plan=track["plan"];a=audio["frames"];choices=brief["shots"];cuts=.array~new;starts=.array~of(0);decisions=.array~new
do i over brief["cutAtPlanSlots"]
 if i<2 | i>plan~items then raise syntax 88.900 array("Invalid slot index")
 anchor=plan[i]["startMs"];lo=max(starts[starts~items]+brief["minimumShotMs"],anchor-brief["searchRadiusMs"])
 hi=min(duration-brief["minimumShotMs"],anchor+brief["searchRadiusMs"])
 best=1e9;where=.nil
 do t=(lo+39)%40*40 to hi by 40
  k=t%20+1;f=a[k];rms=0;sil=0
  do j=max(1,k-2) to min(a~items,k+2)
   rms+=a[j]["rms"];if a[j]["phone"]=="sil" then sil+=1
  end
  rms=rms/5
  /* Prefer lower acoustic energy around the intended editorial transition
     and actual silence; retain the purpose-supplied timing preference. */
  cost=rms*6+.08*(1-sil/5)+.015*abs(t-anchor)/max(40,brief["searchRadiusMs"])
  if cost<best then do;best=cost;where=t;chosenRms=rms;chosenSil=sil;end
 end
 if where==.nil then raise syntax 88.900 array("No feasible editorial cut")
 starts~append(where);d=.directory~new;d["anchorMs"]=anchor;d["cutMs"]=where;d["rms"]=chosenRms;d["silentSamplesOfFive"]=chosenSil;d["reason"]="Low-energy speech window near planned gesture-slot transition";decisions~append(d)
end
if choices~items<>starts~items then raise syntax 88.900 array("Purpose shot count mismatch")
do i=1 to starts~items
 d=.directory~new;d["startMs"]=starts[i];d["endMs"]=duration
 if i<starts~items then d["endMs"]=starts[i+1]
 d["shotId"]=choices[i]["shotId"];d["purpose"]=choices[i]["purpose"];d["camera"]=choices[i]["camera"];d["transition"]="cut"
 cuts~append(d)
end
out=.directory~new;out["schema"]="performance-slam.director/1";out["forPurpose"]=brief["forPurpose"];out["materialDurationMs"]=duration;out["cutPlan"]=cuts;out["decisions"]=decisions;out["method"]="Brief-directed shot sequence; deterministic cut placement from speech and gesture plan. No semantic inference."
.json~toJsonFile(c["output"],out)
say "DIRECTOR" cuts~items "shots" duration "ms; independent camera activity"
::requires "json.cls"
