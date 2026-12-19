/* Geometry is untouched, so a collision-qualified turn track stays qualified.
   No own-speech weight is changed. */
numeric digits 16
parse arg input expressionFile profile output report
if stream(output,"C","query exists")\=="" | stream(report,"C","query exists")\=="" then raise syntax 88.900 array("Refusing to replace existing output")
tr=.json~fromJsonFile(input);expr=.json~fromJsonFile(expressionFile)
if tr["collisionReport"]["collisionAfterFrames"]<>0 | tr["conversationRevision"]==.nil | tr["fps"]<>25 then raise syntax 88.900 array("Qualified turn track required")
turn=.directory~new;turn["schema"]="performance-slam.turn-timeline/1";turn["durationMs"]=tr["durationMs"];turn["turns"]=tr["conversationTurns"]
timeline=.TurnTimeline~new(turn,tr["durationMs"])
names=tr["names"];l=names~index("eyeBlink_L");r=names~index("eyeBlink_R")
if l==.nil | r==.nil then raise syntax 88.900 array("Missing eyelids")
frames=tr["frames"];b=.RestBlink~new(expr,profile)
quietRemaining=.array~new;left=0
do i=frames~items to 1 by -1
 f=frames[i];role=timeline~roleAt(f["t"])
 own=(role=="self" | role=="overlap")
 if own then left=0
 else left+=40
 quietRemaining[i]=left
end
count=0
do i=1 to frames~items
 f=frames[i];role=timeline~roleAt(f["t"]);own=(role=="self" | role=="overlap")
 if f["conversationRole"]\==role | f["t"]<>(i-1)*40 then raise syntax 88.900 array("Turn track clock mismatch")
 v=b~advance(f["t"],own,quietRemaining[i])
 if v>0 then do
   count+=1
   do key over .array~of("w","expressiveW")
     f[key][l]=max(f[key][l],v);f[key][r]=max(f[key][r],v)
   end
 end
end
tr["conversationRevision"]="v0.32 role-gated performance with idle blink"
.json~toJsonFile(output,tr)
r=.directory~new;r["source"]=b~rateSource;r["effectiveBlinksPerMinute"]=b~rate;r["blinkEvents"]=b~started;r["blinkFrames"]=count
.json~toJsonFile(report,r)
say "Idle blink" r["source"] r["effectiveBlinksPerMinute"] "per minute;" count "frames;" b~started "events"
exit 0
::requires "json.cls"
::requires "RestBlink.cls"
::requires "TurnTimeline.cls"
