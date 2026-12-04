/* Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2).
   Capture replay, not learned gesture synthesis. All skeletal retarget
   quaternions computed in ooRexx, with bind bone lengths preserved.
   Source camera-space 3D estimated joint directions: x,-y,-z -> Three.
   Arm direction swings, palm orientation from width/length basis, fingers
   from observed segments. Missing hand angles held within the same clip. */
numeric digits 18
parse arg specFile output
spec=.json~fromJsonFile(specFile);cal=.json~fromJsonFile(spec["calibration"])
names=.json~fromJsonFile(spec["names"])["names"];mapping=.json~fromJsonFile(spec["mapping"])["target_to_source"]
bind=.directory~new;do b over cal["bones"];bind[b["name"]]=b;end
frames=.array~new;bodyFrames=.array~new;clipMeta=.array~new;elapsed=0;countHand=0;heldHand=0;missingHand=0
do clip over spec["clips"]
  ff=readRows(clip["face"]);rr=readRows(clip["raw"]);gg=readRows(clip["gesture"])
  start=clip["startMs"];finish=clip["endMs"];duration=finish-start
  if ff~items<>duration/40 | rr~items<>duration/80 | gg~items<>rr~items then raise syntax 88.900 array("Clip length mismatch")
  clipid=clip["id"];lastHands=.directory~new
  do i=1 to rr~items
    r=rr[i];g=gg[i];pose=r["pose"]
    if r["t"]<>start+(i-1)*80 | g["t"]<>r["t"] | pose==.nil then raise syntax 88.900 array("Missing raw pose" r["t"])
    qrow=.directory~new;qlocal=.directory~new;valid=.directory~new
    do side over .array~of("Left","Right")
      lower=side~lower
      if g[lower]==.nil then raise syntax 88.900 array("Clip includes invalid arm" clipid r["t"] side)
      prefix="mixamorig"||side; si=12;if side=="Right" then si=13
      p=pose["world"];d1=direction(p[si],p[si+2]);d2=direction(p[si+2],p[si+4])
      parent=bind[prefix||"Shoulder"]["quaternion"]
      n=prefix||"Arm";bodyq1=aim(n,prefix||"ForeArm",parent,d1,bind);qlocal[n]=rounded(qmul(qinverse(parent),bodyq1))
      n=prefix||"ForeArm";bodyq2=aim(n,prefix||"Hand",bodyq1,d2,bind);qlocal[n]=rounded(qmul(qinverse(bodyq1),bodyq2))
      hand=.nil
      if g[lower]["hand"]\==.nil then do h over r["hands"]
        if h["matchedSide"]==lower then do
          if hand\==.nil then raise syntax 88.900 array("Ambiguous hand")
          hand=h
        end
      end
      handAngles=.directory~new;mode="bind hand (missing)"
      if hand\==.nil then do
        hw=hand["world"];if hw~items<>21 then raise syntax 88.900 array("Bad hand grid")
        n=prefix||"Hand"
        long=norm(sub(bind[prefix||"HandMiddle1"]["position"],bind[n]["position"]))
        width=norm(sub(bind[prefix||"HandIndex1"]["position"],bind[prefix||"HandPinky1"]["position"]))
        targetLong=direction(hw[1],hw[10]);targetWidth=direction(hw[18],hw[6])
        /* Align palm length then roll around that length using the projected
           across-palm vector. Bind frame used for each observation. */
        delta1=fromTo(long,targetLong);width1=qrotate(delta1,width)
        a=norm(sub(width1,scale(targetLong,dot(width1,targetLong))))
        b=norm(sub(targetWidth,scale(targetLong,dot(targetWidth,targetLong))))
        if dot(a,b)<-.999999 then delta2=.array~of(targetLong[1],targetLong[2],targetLong[3],0)
        else delta2=fromTo(a,b)
        worldHand=qmul(qmul(delta2,delta1),bind[n]["quaternion"])
        handAngles[n]=rounded(qmul(qinverse(bodyq2),worldHand))
        do finger over .array~of("Thumb","Index","Middle","Ring","Pinky")
          pf=2+4*(.array~of("Thumb","Index","Middle","Ring","Pinky")~index(finger)-1)
          fparent=worldHand
          do seg=1 to 3
            name=prefix||"Hand"||finger||seg;child=prefix||"Hand"||finger||(seg+1)
            target=direction(hw[pf+seg-1],hw[pf+seg])
            world=aim(name,child,fparent,target,bind)
            handAngles[name]=rounded(qmul(qinverse(fparent),world))
            fparent=world
          end
        end
        lastHands[side]=handAngles;mode="observed hand";countHand+=1
      end
      else if lastHands~hasIndex(side) then do
        handAngles=lastHands[side];mode="held last hand";heldHand+=1
      end
      else do
        n=prefix||"Hand";handAngles[n]=rounded(bind[n]["localQ"])
        do finger over .array~of("Thumb","Index","Middle","Ring","Pinky")
          do seg=1 to 3
            n=prefix||"Hand"||finger||seg;handAngles[n]=rounded(bind[n]["localQ"])
          end
        end
        missingHand+=1
      end
      do name over handAngles~allIndexes;qlocal[name]=handAngles[name];end
      valid[lower]=mode
    end
    qrow["t"]=elapsed+(i-1)*80;qrow["sourceMs"]=r["t"];qrow["clip"]=clipid;qrow["bones"]=qlocal;qrow["valid"]=valid
    bodyFrames~append(qrow)
  end
  do i=1 to ff~items
    f=ff[i];if f["face"]==.nil | f["t"]<>start+(i-1)*40 then raise syntax 88.900 array("Missing face")
    row=.directory~new;w=.array~new
    do n over names;w~append(f["face"]["blendshapes"][mapping[n]]);end
    row["w"]=w;row["t"]=elapsed+(i-1)*40;row["sourceMs"]=f["t"];row["clip"]=clipid
    j=trunc((i-1)/2);row["bodyTime"]=elapsed+j*80;row["bodyNext"]=min(elapsed+duration-80,elapsed+(j+1)*80)
    row["bodyAlpha"]=(i-1)//2*.5
    if row["bodyNext"]=row["bodyTime"] then row["bodyAlpha"]=0
    frames~append(row)
  end
  c=.directory~new;c["id"]=clipid;c["startMs"]=start;c["endMs"]=finish;c["timelineStartMs"]=elapsed;c["durationMs"]=duration;clipMeta~append(c)
  elapsed+=duration
end
track=.directory~new;track["schema"]="performance-slam.xbot-capture-replay/1";track["names"]=names;track["fps"]=25;track["bodyFps"]=12.5
track["frames"]=frames;track["bodyFrames"]=bodyFrames;track["clips"]=clipMeta;track["durationMs"]=elapsed
track["handObservedSides"]=countHand;track["handHeldSides"]=heldHand;track["handBindSides"]=missingHand;track["headRotation"]="locked at bind";track["description"]="Actual face and estimated 3D limb directions on fixed X Bot torso"
.json~toJsonFile(output,track)
say "Retargeted" frames~items "face frames" bodyFrames~items "body frames" countHand "observed hand-side poses" heldHand "held" missingHand "bind"
exit 0
readRows: procedure
 use strict arg path
 s=.stream~new(path);s~open("read");a=.array~new
 do while s~lines>0
   line=s~linein;if line\=="" then a~append(.json~fromJSON(line))
 end
 s~close;return a
aim: procedure
 use strict arg name,child,parent,target,bind
 /* Send the actual child offset vector along target while keeping
    inherited parent twist; do not scale or translate any bone. */
 local=norm(bind[child]["local"]);world=qmul(parent,bind[name]["localQ"])
 current=qrotate(world,local)
 return norm(qmul(fromTo(current,target),world))
direction: procedure
 use strict arg a,b
 return norm(.array~of(b[1]-a[1],a[2]-b[2],a[3]-b[3]))
sub: procedure
 use strict arg a,b
 return .array~of(a[1]-b[1],a[2]-b[2],a[3]-b[3])
scale: procedure
 use strict arg a,s
 return .array~of(a[1]*s,a[2]*s,a[3]*s)
dot: procedure
 use strict arg a,b
 return a[1]*b[1]+a[2]*b[2]+a[3]*b[3]
cross: procedure
 use strict arg a,b
 return .array~of(a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1])
norm: procedure
 use strict arg a
 s=0;do x over a;s+=x*x;end
 if s<1e-20 then raise syntax 88.900 array("Degenerate vector")
 v=1;do 28;v=(v+s/v)/2;end
 r=.array~new;do x over a;r~append(x/v);end;return r
qinverse: procedure
 use strict arg a
 return .array~of(-a[1],-a[2],-a[3],a[4])
qmul: procedure
 use strict arg a,b
 return .array~of(a[4]*b[1]+a[1]*b[4]+a[2]*b[3]-a[3]*b[2],a[4]*b[2]-a[1]*b[3]+a[2]*b[4]+a[3]*b[1],a[4]*b[3]+a[1]*b[2]-a[2]*b[1]+a[3]*b[4],a[4]*b[4]-a[1]*b[1]-a[2]*b[2]-a[3]*b[3])
qrotate: procedure
 use strict arg q,v
 p=qmul(qmul(q,.array~of(v[1],v[2],v[3],0)),qinverse(q))
 return .array~of(p[1],p[2],p[3])
fromTo: procedure
 use strict arg a,b
 a=norm(a);b=norm(b);d=dot(a,b)
 if d<-.999999 then do
  if abs(a[1])<.8 then t=.array~of(1,0,0)
  else t=.array~of(0,1,0)
  c=norm(cross(a,t));return .array~of(c[1],c[2],c[3],0)
 end
 c=cross(a,b)
 return norm(.array~of(c[1],c[2],c[3],1+d))
rounded: procedure
 use strict arg a
 r=.array~new;do x over a;r~append(x~format(,8));end;return r
::requires "json.cls"
