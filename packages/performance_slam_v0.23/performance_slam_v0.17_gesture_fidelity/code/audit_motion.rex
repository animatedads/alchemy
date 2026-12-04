/* Architecture: Tom Dyer | Coding: ChatGPT.
   Independent forward kinematic check against source landmark directions.
   Wrist metrics in shoulder widths (camera-space, shoulder-centred).
   No estimated hand observations counted as captured finger truth. */
numeric digits 18
parse arg specFile motionFile candidatesFile output
spec=.json~fromJsonFile(specFile)
track=.json~fromJsonFile(motionFile)
meta=.json~fromJsonFile(candidatesFile)
cal=.json~fromJsonFile(spec["calibration"]);bind=.directory~new
do b over cal["bones"];bind[b["name"]]=b;end
tot=.directory~new;results=.array~new
do i=1 to spec["clips"]~items
 c=spec["clips"][i];tc=track["clips"][i];m=meta["candidates"][i]
 if c["id"]\==tc["id"] | c["id"]\==m["clip"] then raise syntax 88.900 array("Clip mismatch")
 rows=readRows(c["raw"]);n=rows~items
 srcHigh=0;rigHigh=0;srcTravel=0;rigTravel=0;srcAsym=0;rigAsym=0;srcHeight=0;rigHeight=0;srcFace=0;rigFace=0
 armError=0;armN=0;fingerError=0;fingerN=0;fingerDelta=0;fingerTransitions=0;observed=0;wristError=0;wristMax=0;reversals=0;lastX=.directory~new
 previous=.directory~new;prevRig=.directory~new;prevAngles=.directory~new
 do j=1 to n
  r=rows[j]; f=track["bodyFrames"][tc["timelineStartMs"]/80+j];pose=r["pose"]["world"]
  if r["t"]\==f["sourceMs"] then raise syntax 88.900 array("Timestamp mismatch")
  pos=.directory~new;world=.directory~new
  do b over cal["bones"]
   bn=b["name"];parent=b["parent"];q=b["localQ"]
   if f["bones"]~hasIndex(bn) then q=f["bones"][bn]
   if parent=="" then do;pos[bn]=b["position"];world[bn]=q;end
   else do
    pos[bn]=add(pos[parent],qrotate(world[parent],b["local"]))
    world[bn]=qmul(world[parent],q)
   end
  end
  smid=scale(add(convert(pose[12]),convert(pose[13])),.5)
  sw=mag(sub(pose[12],pose[13]))
  rmid=scale(add(pos["mixamorigLeftArm"],pos["mixamorigRightArm"]),.5)
  rw=mag(sub(pos["mixamorigLeftArm"],pos["mixamorigRightArm"]))
  if sw<.01 | rw<1 then raise syntax 88.900 array("Invalid shoulder scale")
  sl=.directory~new;rl=.directory~new
  do side over .array~of("Left","Right")
   si=12;if side=="Right" then si=13
   prefix="mixamorig"||side
   a=scale(sub(convert(pose[si+4]),smid),1/sw)
   b=scale(sub(pos[prefix||"Hand"],rmid),1/rw)
   residual=mag(sub(a,b));wristError+=residual;wristMax=max(wristMax,residual)
   srcHigh+=(a[2]>=0);rigHigh+=(b[2]>=0);srcHeight+=a[2];rigHeight+=b[2]
   /* Face vicinity: wrist is at/above shoulder height and within one
      shoulder-width laterally of the face centre. */
   nose=scale(sub(convert(pose[1]),smid),1/sw)
   srcFace+=(a[2]>=0 & abs(a[1]-nose[1])<=1)
   rigFace+=(b[2]>=0 & abs(b[1])<=1)
   sl[side]=0;rl[side]=0
   if j>1 then do
    sl[side]=mag(sub(a,previous[side]));rl[side]=mag(sub(b,prevRig[side]))
    srcTravel+=sl[side];rigTravel+=rl[side]
    dx=a[1]-previous[side][1];if a[2]>=-.25 & previous[side][2]>=-.25 then do
     if abs(dx)>.025 then do
      if lastX~hasIndex(side) then if lastX[side]*dx<0 then reversals+=1
      lastX[side]=dx
     end
    end;else lastX~remove(side)
   end
   previous[side]=a;prevRig[side]=b
   do k=0 to 1
    idx=si+2*k;n1=prefix||.array~of("Arm","ForeArm")[k+1];n2=prefix||.array~of("ForeArm","Hand")[k+1]
    u=norm(sub(convert(pose[idx+2]),convert(pose[idx])))
    v=norm(sub(pos[n2],pos[n1]))
    armError+=mag(sub(u,v));armN+=1
   end
   hand=.nil
   if f["valid"][side~lower]=="observed hand" then do h over r["hands"]
    if h["matchedSide"]==side~lower then hand=h["world"]
   end
   if hand==.nil then do;prevAngles~remove(side);iterate;end
   observed+=1;angles=.array~new
   do fi=1 to 5
    finger=.array~of("Thumb","Index","Middle","Ring","Pinky")[fi];pf=2+4*(fi-1);v1=.nil
    do seg=1 to 3
     n1=prefix||"Hand"||finger||seg;n2=prefix||"Hand"||finger||(seg+1)
     u=norm(sub(convert(hand[pf+seg]),convert(hand[pf+seg-1])))
     v=norm(sub(pos[n2],pos[n1]))
     fingerError+=mag(sub(u,v));fingerN+=1
     if seg>1 then angles~append(dot(v1,u))
     v1=u
    end
   end
   if prevAngles~hasIndex(side) then do k=1 to angles~items
    fingerDelta+=abs(angles[k]-prevAngles[side][k]);fingerTransitions+=1
   end
   prevAngles[side]=angles
  end
  if j>1 then do
   srcAsym+=abs(sl["Left"]-sl["Right"]);rigAsym+=abs(rl["Left"]-rl["Right"])
  end
 end
 a=.directory~new;a["clip"]=c["id"];a["rows"]=n
 a["sourceHighFraction"]=srcHigh/(2*n);a["rigHighFraction"]=rigHigh/(2*n)
 a["sourceMeanHeight"]=srcHeight/(2*n);a["rigMeanHeight"]=rigHeight/(2*n)
 a["sourceNearFaceFraction"]=srcFace/(2*n);a["rigNearFaceFraction"]=rigFace/(2*n)
 a["sourceWristSpeed"]=srcTravel/(2*(n-1)*.08);a["rigWristSpeed"]=rigTravel/(2*(n-1)*.08)
 a["sourceAsymmetry"]=srcAsym/max(1e-9,srcTravel);a["rigAsymmetry"]=rigAsym/max(1e-9,rigTravel)
 a["meanArmUnitVectorError"]=armError/armN;a["armDirections"]=armN
 a["meanFingerUnitVectorError"]=.nil;if fingerN>0 then a["meanFingerUnitVectorError"]=fingerError/fingerN
 a["meanWristPositionError"]=wristError/(2*n);a["maxWristPositionError"]=wristMax;a["highHandLateralReversals"]=reversals
 a["fingerDirections"]=fingerN;a["observedSides"]=observed;a["handCoverage"]=observed/(2*n)
 a["fingerBendChange"]=.nil;if fingerTransitions>0 then a["fingerBendChange"]=fingerDelta/fingerTransitions
 a["observedFingerTransitions"]=fingerTransitions
 m["traits"]=a;results~append(a)
 say c["id"] "coverage" a["handCoverage"]~format(,3) "wrist speeds" a["sourceWristSpeed"]~format(,3) a["rigWristSpeed"]~format(,3) "high" a["sourceHighFraction"]~format(,3) a["rigHighFraction"]~format(,3)
end
meta["traitSchema"]="performance-slam.gesture-traits/1"
.json~toJsonFile(output,meta)
exit 0
readRows: procedure
 use strict arg f
 s=.stream~new(f);s~open("read");a=.array~new
 do while s~lines>0;line=s~linein;if line\=="" then a~append(.json~fromJSON(line));end
 s~close;return a
convert: procedure
 use strict arg a
 return .array~of(a[1],-a[2],-a[3])
sub: procedure
 use strict arg a,b
 return .array~of(a[1]-b[1],a[2]-b[2],a[3]-b[3])
add: procedure
 use strict arg a,b
 return .array~of(a[1]+b[1],a[2]+b[2],a[3]+b[3])
scale: procedure
 use strict arg a,s
 return .array~of(a[1]*s,a[2]*s,a[3]*s)
dot: procedure
 use strict arg a,b
 return a[1]*b[1]+a[2]*b[2]+a[3]*b[3]
mag: procedure
 use strict arg a
 s=dot(a,a);if s<1e-24 then return 0
 v=1;do 35;v=(v+s/v)/2;end;return v
norm: procedure
 use strict arg a
 return scale(a,1/mag(a))
qmul: procedure
 use strict arg a,b
 return .array~of(a[4]*b[1]+a[1]*b[4]+a[2]*b[3]-a[3]*b[2],a[4]*b[2]-a[1]*b[3]+a[2]*b[4]+a[3]*b[1],a[4]*b[3]+a[1]*b[2]-a[2]*b[1]+a[3]*b[4],a[4]*b[4]-a[1]*b[1]-a[2]*b[2]-a[3]*b[3])
qrotate: procedure
 use strict arg q,v
 p=qmul(qmul(q,.array~of(v[1],v[2],v[3],0)),.array~of(-q[1],-q[2],-q[3],q[4]))
 return .array~of(p[1],p[2],p[3])
::requires "json.cls"
