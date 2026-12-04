/* Architecture: Tom Dyer | Coding: ChatGPT.
   ooRexx owns track composition, profile-independent collision gate, and
   evidence. Native kernel supplies deterministic kinematics and box/capsule
   geometry. Bake at every final displayed frame, not only pose keyframes. */
numeric digits 18
parse arg cfg
c=.json~fromJsonFile(cfg);track=.json~fromJsonFile(c["input"]);rig=.json~fromJsonFile(c["rig"]);cal=.json~fromJsonFile(c["calibration"])
frames=track["frames"];oldBody=track["bodyFrames"]
if frames~items=0 then raise syntax 88.900 array("Empty track")
if rig["units"]\=="cm" then raise syntax 88.900 array("Rig units")
idx=.directory~new;bind=.directory~new;order=cal["bones"]
do i=1 to order~items
 b=order[i];idx[b["name"]]=i-1;bind[b["name"]]=b["localQ"]
end
fmap=.directory~new;do b over oldBody;fmap[b["t"]]=b;end
newBody=.array~new
s=.stream~new(c["kernelInput"]);s~open("write replace")
s~lineout("SLAMTRAJECTORY1");s~lineout(c["lookAheadFrames"] join(c["rateCapsDegSec"]));s~lineout(order~items)
do b over order
 p=-1;if b["parent"]\=="" then p=idx[b["parent"]]
 s~lineout(b["name"] p join(b["local"]) join(b["localQ"]))
end
g=rig["geometry"];s~lineout(g["upperRadius"] g["foreRadius"] g["palmRadius"] g["fingerRadius"] g["clearance"] g["upperSocketFraction"])
s~lineout(rig["boxes"]~items)
do b over rig["boxes"];s~lineout(b["name"] b["bone"] join(b["min"]) join(b["max"]));end
s~lineout(frames~items)
do f over frames
 a=fmap[f["bodyTime"]];b=fmap[f["bodyNext"]];t=f["t"]
 if a==.nil then raise syntax 88.900 array("Missing body frame")
 alpha=f["bodyAlpha"];if alpha<>0 & alpha<>.5 then raise syntax 88.900 array("Unsupported interpolation: use final frame or half-step")
 if b==.nil then alpha=0
 else if a["clip"]\==b["clip"] then alpha=0
 q=.directory~new
 do n over a["bones"]~allIndexes
  v=a["bones"][n]
  if alpha>0 then if b["bones"]~hasIndex(n) then v=nlerp(v,b["bones"][n],alpha)
  q[n]=v
 end
 root=.array~of(0,0,0)
 if a~hasIndex("rootOffset") then do
  root=a["rootOffset"]
  if alpha>0 then if b~hasIndex("rootOffset") then do
   root=.array~new
   do k=1 to 3;root~append((1-alpha)*a["rootOffset"][k]+alpha*b["rootOffset"][k]);end
  end
 end
 s~charout(t" "join(root)" "join(f["headWorldQ"]))
 do bone over order
  n=bone["name"];v=bind[n];if q~hasIndex(n) then v=q[n]
  s~charout(" "join(v))
 end
 s~lineout("")
 nbody=a~copy;nbody["bones"]=q;nbody["t"]=t;nbody["rootOffset"]=root
 newBody~append(nbody)
 f["bodyTime"]=t;f["bodyNext"]=t;f["bodyAlpha"]=0
end
s~close
address system shell(c["kernel"]) shell(c["kernelInput"]) shell(c["kernelOutput"])
if rc\==0 then raise syntax 88.900 array("Collision provider failed - no track published")
s=.stream~new(c["kernelOutput"]);s~open("read")
parse value s~linein with magic count
if magic\=="SLAMTRAJECTORYRESULT1" | count\==frames~items then raise syntax 88.900 array("Provider result count mismatch")
events=.array~new;collided=0;edited=0;fallback=0;mx=0
do i=1 to frames~items
 parse value s~linein with t bl br al ar el er fl fr dl dr pl pr firstL firstR
 body=newBody[i]
 if t\==body["t"] | al\==0 | ar\==0 then raise syntax 88.900 array("Provider result not safe")
 event=.directory~new;event["t"]=t;event["beforeLeft"]=bl+0;event["beforeRight"]=br+0;event["afterLeft"]=al+0;event["afterRight"]=ar+0;event["editedLeft"]=el+0;event["editedRight"]=er+0;event["fallbackLeft"]=fl+0;event["fallbackRight"]=fr+0;event["leftCorrectionCm"]=dl+0;event["rightCorrectionCm"]=dr+0;event["leftDepthCm"]=pl+0;event["rightDepthCm"]=pr+0;event["firstLeft"]=firstL;event["firstRight"]=firstR
 do side over .array~of("Left","Right")
  do limb over .array~of("Shoulder","Arm","ForeArm","Hand")
   parse value s~linein with name x y z w
   if name\=="mixamorig"||side||limb then raise syntax 88.900 array("Provider joint order mismatch")
   if (side=="Left" & el=1) | (side=="Right" & er=1) then body["bones"][name]=.array~of(x+0,y+0,z+0,w+0)
  end
 end
 body["guard"]="checked-display-pose"
 events~append(event);collided+=(bl+br>0);edited+=(el+er>0);fallback+=fl+fr;mx=max(mx,dl,dr)
end
parse value s~linein with tag total before after edits fall
s~close
if tag\=="SUMMARY" | total\==frames~items | before\==collided | after\==0 | edits\==edited | fall\==fallback then raise syntax 88.900 array("Provider summary mismatch")
record=.directory~new;record["schema"]="performance-slam.trajectory-report/1";record["frames"]=total+0;record["collisionBeforeFrames"]=collided;record["collisionAfterFrames"]=0;record["editedFrames"]=edited;record["fallbackSides"]=fallback;record["maxWristCorrectionCm"]=mx;record["events"]=events
track["bodyFrames"]=newBody;track["bodyFps"]=track["fps"];track["collisionGuard"]="bone-local box/capsule; checked final discrete display poses"
track["trajectoryPolicy"]=.directory~new;track["trajectoryPolicy"]["lookAheadFrames"]=c["lookAheadFrames"];track["trajectoryPolicy"]["rateCapsDegSec"]=c["rateCapsDegSec"];track["collisionReport"]=record~copy;track["collisionReport"]~remove("events")
.json~toJsonFile(c["report"],record)
.json~toJsonFile(c["output"],track)
say "Guard verified" total "frames; collision before" collided "after 0; edited" edited "fallback sides" fallback
exit 0
join: procedure
 use strict arg a
 s="";do x over a;if s\=="" then s=s" ";s=s||x;end;return s
shell: procedure
 use strict arg p
 if p~pos("'")>0 | p~pos("0a"x)>0 then raise syntax 88.900 array("Unsafe path")
 return "'"p"'"
nlerp: procedure
 use strict arg a,b,t
 d=0;do k=1 to 4;d+=a[k]*b[k];end
 sign=1;if d<0 then sign=-1
 q=.array~new;s=0
 do k=1 to 4;x=(1-t)*a[k]+t*sign*b[k];q~append(x);s+=x*x;end
 if s<1e-12 then raise syntax 88.900 array("Zero quaternion")
 n=1;do 18;n=(n+s/n)/2;end
 do k=1 to 4;q[k]=q[k]/n;end
 return q
::requires "json.cls"
