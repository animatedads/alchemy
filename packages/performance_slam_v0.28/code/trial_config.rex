/* Configure a trial from one (and only one) audited motion profile. */
parse arg folder
v27="../performance_slam_v0.27"
c=.json~fromJsonFile(v27"/config/ph_compose.json")
c["motion"]=folder"/motion.json";c["traits"]=folder"/traits.json";c["cues"]=folder"/cues.json"
m=.json~fromJsonFile(c["motion"]);t=.json~fromJsonFile(c["traits"]);q=.json~fromJsonFile(c["cues"])
if t["profile"]\==q["expressionProfile"] then raise syntax 88.900 array("Cross-profile motion/expression mix refused")
if m["clips"]~items=0 | m["clips"]~items\=t["candidates"]~items then raise syntax 88.900 array("No matching cohort")
do i=1 to m["clips"]~items
 if t["candidates"][i]["profile"]\==t["profile"] then raise syntax 88.900 array("Mixed cohort refused")
 if m["clips"][i]["id"]\==t["candidates"][i]["clip"] then raise syntax 88.900 array("Mismatched clip IDs")
end
.json~toJsonFile("work/trial_compose.json",c)
exit 0
::requires "json.cls"
