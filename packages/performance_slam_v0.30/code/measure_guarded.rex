/* Architecture: Tom Dyer | Coding: ChatGPT.
   Measure the exact sampled, physically qualified shoulder-relative wrist
   trajectory in ooRexx. No source data or identities leave the private run. */
numeric digits 18
parse arg trackFile calibrationFile output
track=.json~fromJsonFile(trackFile);cal=.json~fromJsonFile(calibrationFile)
if track["fps"]<>25 | track["collisionReport"]["collisionAfterFrames"]<>0 then raise syntax 88.900 array("Guard-qualified 25fps track required")
order=.array~new
do b over cal["bones"]
 n=b["name"]
 if n=="mixamorigHips" | n~left(14)=="mixamorigSpine" | n=="mixamorigLeftShoulder" | n=="mixamorigRightShoulder" | n=="mixamorigLeftArm" | n=="mixamorigRightArm" | n=="mixamorigLeftForeArm" | n=="mixamorigRightForeArm" | n=="mixamorigLeftHand" | n=="mixamorigRightHand" then order~append(b)
end
idx=.directory~new
do row over track["bodyFrames"]
 if row["guard"]\=="checked-display-pose" then raise syntax 88.900 array("Unchecked body sample")
 idx[row["t"]]=row
end
energy=.array~new;travel=.array~new;prior=.nil
do f over track["frames"]
 if f["bodyAlpha"]<>0 | \idx~hasIndex(f["bodyTime"]) then raise syntax 88.900 array("Unexpected interpolation in guarded display track")
 p=wrists(idx[f["bodyTime"]]["bones"],order)
 if prior\==.nil then do
  s=0;d=0
  do side=1 to 2
   q=0;do j=1 to 3;q+=(p[side][j]-prior[side][j])**2;end
   s+=q;d+=sroot(q)
  end
  energy~append(s);travel~append(d)
 end
 prior=p
end
timing=.array~new;errorSum=0;slotSum=0;totalTravel=0;totalEnergy=0
do row over track["plan"]
 start=row["startMs"];finish=row["endMs"];accent=row["accentMs"];low=start+row["offsetMs"];high=low+row["activeMs"]
 peak=-1;fullPeak=-1;peakMs=low;fullMs=start;dist=0;sum=0
 do i=1 to energy~items
  t=(i-.5)*40
  if t<start | t>=finish then iterate
  v=0;lo=max(1,i-1);hi=min(energy~items,i+1)
  do j=lo to hi;v+=energy[j];end
  v=v/(hi-lo+1)
  if t>=low & t<high & v>peak then do;peak=v;peakMs=t;end
  if v>fullPeak then do;fullPeak=v;fullMs=t;end
  dist+=travel[i];sum+=energy[i]
 end
 if peak<0 then raise syntax 88.900 array("No stroke intervals")
 m=.directory~new;m["cue"]=row["index"];m["accentMs"]=accent;m["peakMs"]=peakMs;m["slotPeakMs"]=fullMs;m["errorMs"]=abs(accent-peakMs);m["slotErrorMs"]=abs(accent-fullMs);m["peakEnergy"]=peak;m["travelCm"]=dist;m["energy"]=sum
 timing~append(m);errorSum+=m["errorMs"];slotSum+=m["slotErrorMs"];totalTravel+=dist;totalEnergy+=sum
end
out=.directory~new;out["frames"]=track["frames"]~items;out["cueCount"]=timing~items;out["meanPeakErrorMs"]=errorSum/timing~items;out["meanSlotPeakErrorMs"]=slotSum/timing~items;out["totalTravelCm"]=totalTravel;out["totalEnergy"]=totalEnergy;out["timing"]=timing
.json~toJsonFile(output,out)
say "Measured" out["frames"] "frames; stroke/whole-cue mean errors" out["meanPeakErrorMs"] out["meanSlotPeakErrorMs"] "ms; wrist travel" out["totalTravelCm"]
exit 0
wrists: procedure
 use strict arg bones,order
 q=.directory~new;pos=.directory~new
 do b over order
  n=b["name"];par=b["parent"];local=b["localQ"];if bones~hasIndex(n) then local=bones[n]
  if par=="" then do;q[n]=local;pos[n]=b["local"];end
  else do
   q[n]=qmul(q[par],local)
   pos[n]=vadd(pos[par],qrotate(q[par],b["local"]))
  end
 end
 wristPair=.array~new
 do side over .array~of("Left","Right")
  a=pos["mixamorig"||side||"Hand"];b=pos["mixamorig"||side||"Arm"]
  v=.array~new;do i=1 to 3;v~append(a[i]-b[i]);end
  wristPair~append(v)
 end
 return wristPair
vadd: procedure
 use strict arg a,b
 return .array~of(a[1]+b[1],a[2]+b[2],a[3]+b[3])
qmul: procedure
 use strict arg a,b
 return .array~of(a[4]*b[1]+a[1]*b[4]+a[2]*b[3]-a[3]*b[2], a[4]*b[2]-a[1]*b[3]+a[2]*b[4]+a[3]*b[1], a[4]*b[3]+a[1]*b[2]-a[2]*b[1]+a[3]*b[4], a[4]*b[4]-a[1]*b[1]-a[2]*b[2]-a[3]*b[3])
qrotate: procedure
 use strict arg q,v
 r=qmul(qmul(q,.array~of(v[1],v[2],v[3],0)),.array~of(-q[1],-q[2],-q[3],q[4]))
 return .array~of(r[1],r[2],r[3])
sroot: procedure
 use strict arg n
 if n<=1e-18 then return 0
 x=max(1,n);do 24;x=(x+n/x)/2;end
 return x
::requires "json.cls"
