/* Generate bounded timing corrections from the measured final track.
   The chosen motion and face event identities are frozen. */
numeric digits 18
parse arg baseFile currentFile measuresFile strategy gain output
base=.json~fromJsonFile(baseFile);current=.json~fromJsonFile(currentFile);measures=.json~fromJsonFile(measuresFile)["timing"]
if base~items<>current~items | base~items<>measures~items then raise syntax 88.900 array("Plan count mismatch")
if strategy\=="warp" & strategy\=="shift" & strategy\=="transition" then raise syntax 88.900 array("Unknown strategy")
if gain<0 | gain>1.5 then raise syntax 88.900 array("Correction gain outside range")
schedules=.array~new
do i=1 to base~items
 b=base[i];c=current[i];m=measures[i]
 if b["index"]<>i | c["index"]<>i | m["cue"]<>i | b["referenceClip"]\==c["referenceClip"] | b["activeMs"]<>c["activeMs"] | b["accentMs"]<>m["accentMs"] then raise syntax 88.900 array("Frozen cue mismatch")
 active=b["activeMs"];slot=b["endMs"]-b["startMs"];offset=c["offsetMs"];sf=b["sourceMotionAnchorFraction"]
 target=c["targetMotionAnchorFraction"]*active+offset
 err=b["accentMs"]-m["peakMs"]
 desired=target+gain*err
 if strategy=="shift" | strategy=="transition" then do
  /* Keep active time fixed. Do not introduce long static preparations,
     exceed available cue time or over-stretch a moving preparation. */
  lo=max(0,b["offsetMs"]-320);hi=min(slot-active,b["offsetMs"]+240)
  if b["preparationMs"]>0 then do
   pd=b["preparationSourceEndMs"]-b["preparationSourceStartMs"]
   lo=max(lo,480,40*trunc((pd/1.5+39.999)/40))
   hi=min(hi,40*trunc(pd/.5/40))
  end
  else if b["offsetMs"]==0 then hi=min(hi,160)
  lo=40*trunc((lo+39.999)/40);hi=40*trunc(hi/40)
  if lo<=hi then offset=max(lo,min(hi,40*trunc((desired-active*c["targetMotionAnchorFraction"])/40+.5)))
 end
 targetFrac=max(sf/1.5,min(1-(1-sf)/1.5,(desired-offset)/active))
 d=.directory~new;d["index"]=i;d["referenceClip"]=b["referenceClip"];d["originalOffsetMs"]=b["offsetMs"];d["originalTargetFraction"]=b["targetMotionAnchorFraction"];d["activeMs"]=active;d["offsetMs"]=offset;d["targetFraction"]=targetFrac
 fade=280
 if c~hasIndex("bodyCrossfadeMs") then fade=c["bodyCrossfadeMs"]
 if strategy=="transition" & m["peakMs"]-b["startMs"]<400 & err>250 & b["accentMs"]-b["startMs"]>640 then fade=max(fade,min(960,40*trunc((b["accentMs"]-b["startMs"])*.8/40)))
 d["bodyCrossfadeMs"]=fade
 schedules~append(d)
end
.json~toJsonFile(output,schedules)
exit 0
::requires "json.cls"
