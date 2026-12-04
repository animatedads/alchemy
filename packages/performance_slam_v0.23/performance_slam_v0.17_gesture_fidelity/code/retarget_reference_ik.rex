/* Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2).
   Capture replay, not learned gesture synthesis. All skeletal retarget
   quaternions computed in ooRexx, with bind bone lengths preserved.
   Source camera-space 3D estimated joint directions: x,-y,-z -> Three.
   Torso orientation from observed shoulder line, full-rate independent face
   matrix head rotation, IK wrist endpoints and observed finger directions, bounded gap repair.
   Missing fingers remain explicitly estimated, never observations. */
numeric digits 18
parse arg specFile output
spec=.json~fromJsonFile(specFile);cal=.json~fromJsonFile(spec["calibration"])
names=.json~fromJsonFile(spec["names"])["names"];mapping=.json~fromJsonFile(spec["mapping"])["target_to_source"]
bind=.directory~new;do b over cal["bones"];bind[b["name"]]=b;end
frames=.array~new;bodyFrames=.array~new;clipMeta=.array~new;elapsed=0;countHand=0;heldHand=0;missingHand=0;bridgedHand=0;coarseHand=0;ident=.array~of(0,0,0,1)
do clip over spec["clips"]
  ff=readRows(clip["face"]);rr=readRows(clip["raw"]);gg=readRows(clip["gesture"])
  start=clip["startMs"];finish=clip["endMs"];duration=finish-start
  if ff~items<>duration/40 | rr~items<>duration/80 | gg~items<>rr~items then raise syntax 88.900 array("Clip length mismatch")
  clipid=clip["id"];clipBody=.array~new;coarseRows=.array~new
  do i=1 to rr~items
    r=rr[i];g=gg[i];pose=r["pose"]
    if r["t"]<>start+(i-1)*80 | g["t"]<>r["t"] | pose==.nil then raise syntax 88.900 array("Missing raw pose" r["t"])
    qrow=.directory~new;qlocal=.directory~new;valid=.directory~new;coarse=.directory~new
    p=pose["world"]
    /* Shoulder line has high visibility; hips are not reliably visible.
       Preserve the captured waist-up rotation without hallucinating pitch
       from occluded hips. Distribute the cumulative world tilt up the spine. */
    restShoulder=norm(sub(bind["mixamorigLeftArm"]["position"],bind["mixamorigRightArm"]["position"]))
    shoulder=direction(p[13],p[12]);delta=fromTo(restShoulder,shoulder)
    parentSpine=bind["mixamorigHips"]["quaternion"]
    k=0
    do name over .array~of("mixamorigSpine","mixamorigSpine1","mixamorigSpine2")
      k+=1;gain=.array~of(.32,.66,1)[k]
      world=qmul(nlerp(ident,delta,gain),bind[name]["quaternion"])
      qlocal[name]=rounded(qmul(qinverse(parentSpine),world));parentSpine=world
    end
    /* Resolve wrist position relative to shoulder centre and width.
       Preserve the rig bone lengths and observed elbow plane. */
    rigShoulders=.directory~new
    do side over .array~of("Left","Right")
      pr="mixamorig"||side; sn=pr||"Shoulder";an=pr||"Arm"
      pq=qmul(parentSpine,bind[sn]["localQ"])
      rigShoulders[side]=add(qrotate(parentSpine,bind[sn]["local"]),qrotate(pq,bind[an]["local"]))
    end
    rigCentre=scale(add(rigShoulders["Left"],rigShoulders["Right"]),.5)
    rigWidth=length3(sub(rigShoulders["Left"],rigShoulders["Right"]))
    sourceCentre=scale(add(p[12],p[13]),.5)
    sourceWidth=length3(sub(p[12],p[13]))
    if sourceWidth<.01 then raise syntax 88.900 array("Degenerate shoulder width")
    coarseRows~append(coarse)
    do side over .array~of("Left","Right")
      lower=side~lower
      if g[lower]==.nil then raise syntax 88.900 array("Clip includes invalid arm" clipid r["t"] side)
      prefix="mixamorig"||side; si=12;if side=="Right" then si=13
      p=pose["world"];d1=direction(p[si],p[si+2]);d2=direction(p[si+2],p[si+4])
      wristTarget=add(rigCentre,scale(vec(sourceCentre,p[si+4]),rigWidth/sourceWidth))
      target=sub(wristTarget,rigShoulders[side])
      lens=.array~of(length3(bind[prefix||"ForeArm"]["local"]),length3(bind[prefix||"Hand"]["local"]))
      solution=solveArm(target,d1,d2,lens)
      d1=solution[1];d2=solution[2]
      parent=qmul(parentSpine,bind[prefix||"Shoulder"]["localQ"])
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
        mode="observed hand";countHand+=1
      end
      else do
        /* Pose tracker has only wrist, pinky tip, index tip and thumb.
           It may supply a coarse palm frame, but never finger joints. */
        n=prefix||"Hand";handAngles[n]=rounded(bind[n]["localQ"])
        wrist=p[si+4];pink=p[si+6];indexTip=p[si+8];thumb=p[si+10]
        if min(wrist[4],pink[4],indexTip[4],thumb[4])>=.55 then do
          long=norm(sub(bind[prefix||"HandMiddle1"]["position"],bind[n]["position"]))
          width=norm(sub(bind[prefix||"HandIndex1"]["position"],bind[prefix||"HandPinky1"]["position"]))
          middle=scale(add(pink,indexTip),.5)
          v1=vec(wrist,middle);v2=vec(pink,indexTip)
          if dot(v1,v1)>.0001 & dot(v2,v2)>.00003 then do
            v1=norm(v1);v2=norm(v2)
            if abs(dot(v1,v2))<.92 then do
              worldHand=palmAim(long,width,v1,v2,bind[n]["quaternion"])
              coarse[lower]=rounded(qmul(qinverse(bodyq2),worldHand))
            end
          end
        end
        do finger over .array~of("Thumb","Index","Middle","Ring","Pinky")
          do seg=1 to 3
            n=prefix||"Hand"||finger||seg;handAngles[n]=rounded(bind[n]["localQ"])
          end
        end
      end
      do name over handAngles~allIndexes;qlocal[name]=handAngles[name];end
      valid[lower]=mode
    end
    qrow["t"]=elapsed+(i-1)*80;qrow["sourceMs"]=r["t"];qrow["clip"]=clipid;qrow["bones"]=qlocal;qrow["valid"]=valid
    clipBody~append(qrow)
  end
  /* Interpolate only inside this cut, across at most 400ms of
     observed-to-observed separation. Nearby shapes are explicitly estimates.
     Never teach the gesture library from any estimated pose. */
  do i=1 to clipBody~items
    row=clipBody[i]
    do side over .array~of("Left","Right")
      lower=side~lower
      if row["valid"][lower]=="observed hand" then iterate
      before=0;after=0
      do j=i-1 to 1 by -1
        if clipBody[j]["valid"][lower]=="observed hand" then do;before=j;leave;end
      end
      do j=i+1 to clipBody~items
        if clipBody[j]["valid"][lower]=="observed hand" then do;after=j;leave;end
      end
      mode="bind hand (missing)";near=0
      if before>0 & after>0 then
        if (after-before)*80<=400 then mode="bridged hand (estimated)"
      if mode\=="bridged hand (estimated)" then do
        if before>0 then if (i-before)*80<=240 then near=before
        if after>0 then if (after-i)*80<=240 then
          if near=0 then near=after
          else if after-i<i-near then near=after
        if near>0 then mode="nearby hand (estimated)"
        else if coarseRows[i]~hasIndex(lower) then mode="coarse palm (pose only)"
      end
      prefix="mixamorig"||side||"Hand"
      do name over row["bones"]~allIndexes
        if name~left(prefix~length)\==prefix then iterate
        select
          when mode=="bridged hand (estimated)" then row["bones"][name]=rounded(nlerp(clipBody[before]["bones"][name],clipBody[after]["bones"][name],(i-before)/(after-before)))
          when mode=="nearby hand (estimated)" then row["bones"][name]=clipBody[near]["bones"][name]
          otherwise nop
        end
      end
      if mode\=="bridged hand (estimated)" & mode\=="bind hand (missing)" then
        if coarseRows[i]~hasIndex(lower) then row["bones"][prefix]=coarseRows[i][lower]
      row["valid"][lower]=mode
      select
        when mode=="bridged hand (estimated)" then bridgedHand+=1
        when mode=="nearby hand (estimated)" then heldHand+=1
        when mode=="coarse palm (pose only)" then coarseHand+=1
        otherwise missingHand+=1
      end
    end
    bodyFrames~append(row)
  end
  do i=1 to ff~items
    f=ff[i];if f["face"]==.nil | f["t"]<>start+(i-1)*40 then raise syntax 88.900 array("Missing face")
    row=.directory~new;w=.array~new
    do n over names;w~append(f["face"]["blendshapes"][mapping[n]]);end
    /* The facial transform is a camera-space rigid orientation.
       Recover its rotation from columns, then independently apply head
       orientation in world space at the native 25fps facial sample rate.
       Do NOT add the chest twist again. */
    m=f["face"]["transform"];headDelta=matrixQ(m)
    row["headWorldQ"]=rounded(qmul(nlerp(ident,headDelta,.85),bind["mixamorigHead"]["quaternion"]))
    row["w"]=w;expressive=.array~new
    do j=1 to names~items
      n=names[j];val=w[j]
      /* A separate comparison profile. Preserve lip articulation, blinks,
         gaze and resting squint; amplify only actual brow lifts and smiles. */
      if n=="browInnerUp" | n~left(11)=="browOuterUp" then val=min(1,val*1.35)
      if n~left(10)=="mouthSmile" then do
        jaw=w[names~index("jawOpen")];val=min(1,val*(1+.18*max(0,1-jaw/.25)))
      end
      expressive~append(val~format(,8))
    end
    row["expressiveW"]=expressive;row["t"]=elapsed+(i-1)*40;row["sourceMs"]=f["t"];row["clip"]=clipid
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
track["handObservedSides"]=countHand;track["handHeldSides"]=heldHand;track["handBindSides"]=missingHand;track["handBridgedSides"]=bridgedHand;track["handCoarseSides"]=coarseHand;track["headRotation"]="85% source matrix, world-space at 25fps";track["description"]="Source shoulder orientation, shoulder-relative wrist IK, independent head and observed hand directions with marked gap repair";track["schema"]="performance-slam.xbot-capture-replay/2"
.json~toJsonFile(output,track)
say "Retargeted" frames~items "face frames" bodyFrames~items "body frames" countHand "observed hand-side poses" bridgedHand "bridged" heldHand "nearby" coarseHand "coarse" missingHand "bind"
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
add: procedure
 use strict arg a,b
 return .array~of(a[1]+b[1],a[2]+b[2],a[3]+b[3])
vec: procedure
 use strict arg a,b
 return .array~of(b[1]-a[1],a[2]-b[2],a[3]-b[3])
nlerp: procedure
 use strict arg a,b,t
 d=0;do j=1 to 4;d+=a[j]*b[j];end
 sign=1;if d<0 then sign=-1
 q=.array~new
 do j=1 to 4;q~append((1-t)*a[j]+t*sign*b[j]);end
 return norm(q)
palmAim: procedure
 use strict arg long,width,targetLong,targetWidth,rest
 delta1=fromTo(long,targetLong);width1=qrotate(delta1,width)
 a=norm(sub(width1,scale(targetLong,dot(width1,targetLong))))
 b=norm(sub(targetWidth,scale(targetLong,dot(targetWidth,targetLong))))
 if dot(a,b)<-.999999 then delta2=.array~of(targetLong[1],targetLong[2],targetLong[3],0)
 else delta2=fromTo(a,b)
 return norm(qmul(qmul(delta2,delta1),rest))
matrixQ: procedure
 use strict arg m
 z=norm(.array~of(m[1][3],m[2][3],m[3][3]))
 x=norm(.array~of(m[1][1],m[2][1],m[3][1]))
 return palmAim(.array~of(0,0,1),.array~of(1,0,0),z,x,.array~of(0,0,0,1))
solveArm: procedure
 use strict arg target,d1,d2,lens
 /* Two-bone geometric IK. Clamp reach, preserve the side of the elbow
    relative to the shoulder-wrist axis, not the absolute captured lengths. */
 l1=lens[1];l2=lens[2];d=length3(target)
 if d<1e-8 then axis=d1
 else axis=scale(target,1/d)
 d=max(abs(l1-l2)+.001,min(l1+l2-.001,d))
 distal=scale(axis,d)
 elbowSide=sub(d1,scale(axis,dot(d1,axis)))
 if dot(elbowSide,elbowSide)<1e-8 then elbowSide=sub(d2,scale(axis,dot(d2,axis)))
 if dot(elbowSide,elbowSide)<1e-8 then do
   spare=.array~of(0,1,0);if abs(axis[2])>.9 then spare=.array~of(1,0,0)
   elbowSide=sub(spare,scale(axis,dot(spare,axis)))
 end
 a=(l1*l1-l2*l2+d*d)/(2*d)
 h2=max(0,l1*l1-a*a);h=0;if h2>0 then h=sqrtN(h2)
 elbow=add(scale(axis,a),scale(norm(elbowSide),h))
 return .array~of(norm(elbow),norm(sub(distal,elbow)))
length3: procedure
 use strict arg v
 s=dot(v,v);if s=0 then return 0
 return sqrtN(s)
sqrtN: procedure
 use strict arg s
 v=1;do 35;v=(v+s/v)/2;end;return v
::requires "json.cls"
