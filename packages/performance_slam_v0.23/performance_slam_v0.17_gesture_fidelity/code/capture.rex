/* Architecture: Tom Dyer | Coding: ChatGPT.
   Shot-aware MediaPipe capture, SQLite packed landmarks and audio features.
   All control, association, validity and selection logic lives in ooRexx.
   Uses Josep Maria Blasco's python.cls for MediaPipe, NumPy and SQLite. */
numeric digits 16
parse arg config
j=.json~fromJsonFile(config)
db=.py~import("sqlite3")~connect(j["database"],.py~kw("timeout",60))
ignore=db~execute("PRAGMA foreign_keys=ON")
sp=.py~import("subprocess");np=.py~import("numpy");op=.py~import("operator");mp=.py~import("mediapipe")
vis=.py~import("mediapipe.tasks.python.vision");tasks=.py~import("mediapipe.tasks.python")
hash=.py~import("hashlib");clock=.py~import("time")
file=.py~open(j["source"],"rb");sha=hash~file_digest(file,"sha256")~hexdigest~string;file~close
src=db~execute("SELECT duration_ms,width,height FROM source WHERE id=? AND scan_status='complete'",.array~of(sha))~fetchone
if src==.nil then raise syntax 88.900 array("Register source first")
w=j["width"];h=j["height"];step=j["stepMs"];stride=j["poseStride"];begin=j["startMs"];finish=j["endMs"]
if finish=0 then finish=src[0]~string
if begin<0 | finish>src[0]~string | finish<=begin | step<=0 | stride<1 then raise syntax 88.900 array("Invalid window or stride")
if abs((w/h)/(src[1]~string/src[2]~string)-1)>.02 then raise syntax 88.900 array("Capture size must preserve source aspect ratio")
mode=j["mode"];label=j["label"];modeldir=j["models"]
if mode\=="VIDEO" & mode\=="IMAGE" then raise syntax 88.900 array("Mode must be VIDEO or IMAGE")
expected=.directory~new
expected["face_landmarker.task"]="64184e229b263107bc2b804c6625db1341ff2bb731874b0bcc2fe6544e0bc9ff"
expected["hand_landmarker.task"]="fbc2a30080c3c557093b5ddfc334698132eb341044ccee322ccf8bcf3607cde1"
expected["pose_landmarker_lite.task"]="59929e1d1ee95287735ddd833b19cf4ac46d29bc7afddbbf6753c459690d574a"
do name over expected~allIndexes
 file=.py~open(modeldir"/"name,"rb");digest=hash~file_digest(file,"sha256")~hexdigest~string;file~close
 if digest\==expected[name] then raise syntax 88.900 array("Model fingerprint mismatch" name)
end
manifest=.py~str(.json~toJSON(expected))
prior=db~execute("SELECT id,state FROM capture_pass WHERE source_id=? AND label=?",.array~of(sha,label))~fetchone
if prior\==.nil then do
 say "Existing pass" prior[0]~string prior[1]~string "; use a new label for reruns"
 if prior[1]~string=="complete" then do;db~close;exit 0;end
 db~close;exit 1
end
cur=db~execute("INSERT INTO capture_pass(source_id,label,width,height,start_ms,end_ms,step_ms,pose_stride,mode,model_manifest) VALUES(?,?,?,?,?,?,?,?,?,?)",.array~of(sha,label,w,h,begin,finish,step,stride,mode,manifest))
pass=cur~lastrowid~string;db~commit
signal on syntax name failed
shots=.array~new
do s over db~execute("SELECT id,start_ms,end_ms FROM shot WHERE source_id=? ORDER BY start_ms",.array~of(sha))
 shots~append(.array~of(s[0]~string,s[1]~string,s[2]~string))
end
/**** Audio feature source, mono PCM at 16 kHz. 80 ms local window. ****/
a=sp~run(.array~of("ffmpeg","-nostdin","-v","error","-threads",.py~str("2"),"-ss",.py~str(begin/1000),"-i",j["source"],"-t",.py~str((finish-begin)/1000),"-vn","-sn","-ac",.py~str("1"),"-ar",.py~str("16000"),"-f","f32le","pipe:1"),.py~kw("capture_output",.true,"check",.true))
pcm=np~frombuffer(.py~box("bytes",a~stdout),.py~kw("dtype","<f4"));audioN=.py~len(pcm)~string
get3=op~attrgetter("x","y","z");get5=op~attrgetter("x","y","z","visibility","presence");getscore=op~attrgetter("score")
yscale=max(1,h/w);xyz=.array~of(w,h,3);rgb=np~empty(.array~of(h,w,3),.py~kw("dtype","uint8"))
rate=1000/step
decoder=sp~Popen~new(.array~of("ffmpeg","-nostdin","-v","error","-threads",.py~str("2"),"-ss",.py~str(begin/1000),"-i",j["source"],"-t",.py~str((finish-begin)/1000),"-an","-sn","-vf",.py~str("fps="||rate||":start_time=0,scale="||w||":"||h||",format=rgb24"),"-f","rawvideo","pipe:1"),.py~kw("stdout",sp~PIPE))
lastShot=0;shotIndex=1;trackLast=.directory~new;lastPose=.directory~new;nextNo=0;channels=.directory~new
idx=0;done=0;facect=0;posect=0;handct=0;start=clock~monotonic~string
say "Capture pass" pass label w"x"h "step" step "ms"
fm=.nil;pm=.nil;hm=.nil
do while decoder~stdout~readinto(rgb)~string=w*h*3
 t=begin+idx*step;if t>=finish then leave
 do while shotIndex<shots~items
   if t<shots[shotIndex][3] then leave
   shotIndex+=1
 end
 shot=shots[shotIndex][1]
 if shot\==lastShot then do
   if fm\==.nil then if mode=="VIDEO" then do;fm~close;pm~close;hm~close;fm=.nil;end
   trackLast=.directory~new;lastPose=.directory~new;nextNo=0;lastShot=shot
 end
 if fm==.nil then do
  mm=vis~RunningMode~getattr(mode)
  fm=vis~FaceLandmarker~create_from_options(vis~FaceLandmarkerOptions~new(.py~kw("base_options",tasks~BaseOptions~new(.py~kw("model_asset_path",modeldir"/face_landmarker.task")),"running_mode",mm,"num_faces",2,"output_face_blendshapes",.true,"output_facial_transformation_matrixes",.true)))
  pm=vis~PoseLandmarker~create_from_options(vis~PoseLandmarkerOptions~new(.py~kw("base_options",tasks~BaseOptions~new(.py~kw("model_asset_path",modeldir"/pose_landmarker_lite.task")),"running_mode",mm,"num_poses",2)))
  hm=vis~HandLandmarker~create_from_options(vis~HandLandmarkerOptions~new(.py~kw("base_options",tasks~BaseOptions~new(.py~kw("model_asset_path",modeldir"/hand_landmarker.task")),"running_mode",mm,"num_hands",4)))
 end
 im=mp~Image~new(.py~kw("image_format",mp~ImageFormat~getattr("SRGB"),"data",rgb))
 if mode=="VIDEO" then fr=fm~detect_for_video(im,t);else fr=fm~detect(im)
 nf=.py~len(fr~face_landmarks)~string;pn=.nil;hn=.nil;persons=.array~new;hands=.array~new
 /* Pose candidates establish person anchors; face can be associated locally
    by the pose nose. We never bind names or connect people across cuts. */
 if idx//stride=0 then do
  if mode=="VIDEO" then do;pr=pm~detect_for_video(im,t);hr=hm~detect_for_video(im,t);end
  else do;pr=pm~detect(im);hr=hm~detect(im);end
  pn=.py~len(pr~pose_landmarks)~string;hn=.py~len(hr~hand_landmarks)~string
  do k=0 to pn-1
   p=.directory~new
   p["pi"]=points(pr~pose_landmarks[k],get5,np);p["pw"]=points(pr~pose_world_landmarks[k],get5,np)
   xy=p["pi"];p["x"]=num(xy[0,0]);p["y"]=num(xy[0,1]);p["face"]=.nil;p["hands"]=.array~new
   persons~append(p)
  end
 end
 do k=0 to nf-1
  f=.directory~new;f["fp"]=points(fr~face_landmarks[k],get3,np)
  cats=fr~face_blendshapes[k];f["fw"]=np~asarray(.py~list(.py~map(getscore,cats)),.py~kw("dtype","<f4"))
  f["ft"]=np~asarray(fr~facial_transformation_matrixes[k],.py~kw("dtype","<f4"))
  a=np~min(f["fp"],.py~kw("axis",0));b=np~max(f["fp"],.py~kw("axis",0))
  f["box"]=.array~of(num(a[0]),num(a[1]),num(b[0]),num(b[1]));bb=f["box"];fx=(bb[1]+bb[3])/2;fy=(bb[2]+bb[4])/2
  if channels~items=0 then do i=0 to .py~len(cats)~string-1
   name=cats[i]~category_name~string;channels[name]=i
   ignore=db~execute("INSERT OR IGNORE INTO blend_channel(idx,name) VALUES(?,?)",.array~of(i,name))
  end
  best=.nil;bd=.16**2
  do p over persons
   if p["face"]\==.nil then iterate
   d=(fx-p["x"])**2+((fy-p["y"])*yscale)**2
   if d<bd then do;bd=d;best=p;end
  end
  if best==.nil then do;best=.directory~new;best["pi"]=.nil;best["pw"]=.nil;best["hands"]=.array~new;persons~append(best);end
  best["face"]=f;best["x"]=fx;best["y"]=fy
 end
 /* Spatial continuity only, bounded time and distance, reset at every cut. */
 used=.directory~new
 do p over persons
  best=.nil;bd=.22**2
  do id over trackLast~allIndexes
   if used~hasIndex(id) then iterate
   old=trackLast[id];if t-old[3]>2500 then iterate
   d=(p["x"]-old[1])**2+((p["y"]-old[2])*yscale)**2
   if d<bd then do;bd=d;best=id;end
  end
  if best==.nil then do
   nextNo+=1;cur=db~execute("INSERT INTO subject_track(pass_id,shot_id,track_no) VALUES(?,?,?)",.array~of(pass,shot,nextNo));best=cur~lastrowid~string
  end
  used[best]=1;trackLast[best]=.array~of(p["x"],p["y"],t);p["track"]=best
 end
 /* Match detected hand to spatially nearest visible pose wrist.
    Detector handedness retained separately from anatomical side. */
 if hn\==.nil then do k=0 to hn-1
  hand=.directory~new;hand["hi"]=points(hr~hand_landmarks[k],get3,np);hand["hw"]=points(hr~hand_world_landmarks[k],get3,np)
  cat=hr~handedness[k][0];hand["label"]=cat~category_name~string;hand["score"]=cat~score~string
  hi=hand["hi"];hx=num(hi[0,0]);hy=num(hi[0,1]);best=.nil;side=.nil;bd=.13**2
  do p over persons
   if p["pi"]==.nil then iterate
   xy=p["pi"]
   do s over .array~of("left","right")
    n=15;if s=="right" then n=16
    if num(xy[n,3])<.5 then iterate
    repeated=0;do prev over p["hands"];if prev["side"]==s then repeated=1;end
    if repeated then iterate
    d=(hx-num(xy[n,0]))**2+((hy-num(xy[n,1]))*yscale)**2
    if d<bd then do;bd=d;best=p;side=s;end
   end
  end
  hand["track"]=.nil;hand["side"]=.nil;hand["distance"]=.nil
  if best\==.nil then do;hand["track"]=best["track"];hand["side"]=side;hand["distance"]=sqrt(bd);best["hands"]~append(hand);end
  hand["shape"]=shape(hand["hw"],np);hands~append(hand)
 end
 /* Audio derived from the same sample time, never treated as emotion truth. */
 au=audio(pcm,audioN,idx*step,np)
 cur=db~execute("INSERT INTO sample(pass_id,shot_id,t_ms,face_count,pose_count,hand_count,audio_rms,pitch_hz,voicing,audio_valid) VALUES(?,?,?,?,?,?,?,?,?,?)",.array~of(pass,shot,t,nf,pn,hn,au[1],au[2],au[3],au[4]))
 sample=cur~lastrowid~string
 do p over persons
  track=p["track"];f=p["face"];headx=.nil;heady=.nil;headH=.nil;boxes=.array~new
  if f\==.nil then do
   bb=f["box"];headx=(bb[1]+bb[3])/2;heady=(bb[2]+bb[4])/2;headH=bb[4]-bb[2];boxes~append(bb)
   fw=f["fw"];brow=max(num(fw[channels["browInnerUp"]]),num(fw[channels["browOuterUpLeft"]]),num(fw[channels["browOuterUpRight"]]))
   smile=(num(fw[channels["mouthSmileLeft"]])+num(fw[channels["mouthSmileRight"]]))/2;jaw=num(fw[channels["jawOpen"]])
   ignore=db~execute("INSERT INTO face_obs VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?)",.array~of(sample,track,blob(f["fp"]),blob(fw),blob(f["ft"]),.py~len(f["fp"])~string,.py~len(fw)~string,bb[1],bb[2],bb[3],bb[4],brow,smile,jaw))
  end
  lvalid=0;rvalid=0
  if p["pi"]\==.nil then do
   xy=p["pi"];span=sqrt((num(xy[11,0])-num(xy[12,0]))**2+((num(xy[11,1])-num(xy[12,1]))*h/w)**2)
   cx=(num(xy[11,0])+num(xy[12,0]))/2;cy=(num(xy[11,1])+num(xy[12,1]))/2
   lv=num(xy[15,3]);rv=num(xy[16,3]);lx=.nil;ly=.nil;rx=.nil;ry=.nil;motion=.nil
   if span>.035 then do
    lvalid=(min(num(xy[11,3]),num(xy[13,3]),lv)>=.6)&(inframe(xy,15))
    rvalid=(min(num(xy[12,3]),num(xy[14,3]),rv)>=.6)&(inframe(xy,16))
    if lvalid then do;lx=(num(xy[15,0])-cx)/span;ly=(cy-num(xy[15,1]))*h/w/span;end
    if rvalid then do;rx=(num(xy[16,0])-cx)/span;ry=(cy-num(xy[16,1]))*h/w/span;end
    if lastPose~hasIndex(track) then do
      old=lastPose[track];dt=(t-old[1])/1000
      if dt>0 & dt<=max(.25,step/1000*stride*1.5) then do
        if lvalid & old[2] then motion=sqrt((lx-old[4])**2+(ly-old[5])**2)/dt
        if rvalid & old[3] then do;z=sqrt((rx-old[6])**2+(ry-old[7])**2)/dt;if motion==.nil then motion=z;else motion=max(motion,z);end
      end
    end
    lastPose[track]=.array~of(t,lvalid,rvalid,lx,ly,rx,ry)
   end
   ignore=db~execute("INSERT INTO pose_obs VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",.array~of(sample,track,blob(xy),blob(p["pw"]),.py~len(xy)~string,span,lv,rv,lvalid,rvalid,lx,ly,rx,ry,motion))
   do n=0 to 22
    if num(xy[n,3])>=.6 & inframe(xy,n) then do;x=num(xy[n,0]);y=num(xy[n,1]);boxes~append(.array~of(x,y,x,y));end
   end
  end
  do hand over p["hands"]
   a=np~min(hand["hi"],.py~kw("axis",0));b=np~max(hand["hi"],.py~kw("axis",0))
   boxes~append(.array~of(num(a[0]),num(a[1]),num(b[0]),num(b[1])))
  end
  if boxes~items>0 then do
   x0=1;y0=1;x1=0;y1=0
   do bb over boxes;x0=min(x0,bb[1]);y0=min(y0,bb[2]);x1=max(x1,bb[3]);y1=max(y1,bb[4]);end
   x0=max(0,x0);y0=max(0,y0);x1=min(1,x1);y1=min(1,y1)
   /* Centre 16:9 safe crop, including visible limbs and fingers.
      Never crop tighter than 50% of source height. */
   /* Preserve source aspect for safe crop; portrait stays portrait. */
   ch=min(1,max(.5,(y1-y0)*1.16,(x1-x0)*1.16));cw=ch
   cropx=min(1-cw,max(0,(x0+x1-cw)/2));cropy=min(1-ch,max(0,(y0+y1-ch)/2))
   qual="face-only";if p["pi"]\==.nil then qual="partial-pose";if lvalid & rvalid then qual="upper-body"
   if persons~items>1 then qual="multiple-review"
   ignore=db~execute("INSERT INTO framing VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?)",.array~of(sample,track,headx,heady,headH,x0,y0,x1,y1,cropx,cropy,cw,ch,qual))
  end
 end
 k=0;do hand over hands
  k+=1;ignore=db~execute("INSERT INTO hand_obs VALUES(?,?,?,?,?,?,?,?,?,?)",.array~of(sample,k,hand["track"],hand["side"],hand["label"],hand["score"],hand["distance"],blob(hand["hi"]),blob(hand["hw"]),hand["shape"]))
 end
 idx+=1;done+=1;facect+=(nf>0)
 if pn\==.nil then posect+=(pn>0)
 if hn\==.nil then handct+=(hn>0)
 if done//25=0 then db~commit
 if done//100=0 then say label done "frames;" facect "face" posect "pose" handct "hand"
end
decoder~stdout~close;code=decoder~wait~string
if fm\==.nil then do;fm~close;pm~close;hm~close;end
elapsed=clock~monotonic~string-start
if code=0 & done>0 & abs(done-(finish-begin)/step)<=1 then state="complete";else state="failed"
ignore=db~execute("UPDATE capture_pass SET state=?,elapsed_seconds=? WHERE id=?",.array~of(state,elapsed,pass));db~commit;db~close
say label state done "frames" facect "face" posect "pose" handct "hands;" elapsed "seconds"
exit (state\=="complete")
failed:
 signal off syntax
 say "Capture failed:" condition("D")
 db~rollback
 ignore=db~execute("UPDATE capture_pass SET state='failed' WHERE id=?",.array~of(pass));db~commit;db~close
 exit 1
points: procedure
 use strict arg x,get,np
 return np~asarray(.py~list(.py~map(get,x)),.py~kw("dtype","<f4"))
blob: procedure
 use strict arg a
 return .py~box("bytes",a~tobytes)
num: procedure
 use strict arg x
 return x~string+0
sqrt: procedure
 use strict arg x
 if x<=0 then return 0
 v=1;do 22;v=(v+x/v)/2;end;return v
inframe: procedure
 use strict arg a,n
 x=num(a[n,0]);y=num(a[n,1]);return x>=0 & x<=1 & y>=0 & y<=1
shape: procedure
 use strict arg a,np
 /* MCP-tip / segment-length straightness proxy. Not a semantic gesture. */
 b=a[.py~slice(5,21)]~reshape(4,4,3)
 lengths=np~sum(np~linalg~norm(np~diff(b,.py~kw("axis",1)),.py~kw("axis",2)),.py~kw("axis",1))
 chords=np~linalg~norm(np~subtract(b[.py~slice(.nil,.nil),3],b[.py~slice(.nil,.nil),0]),.py~kw("axis",1))
 z=np~divide(chords,np~maximum(lengths,.000001));open=0
 do i=0 to 3;open+=(num(z[i])>=.85);end
 if num(z[0])>=.88 & num(z[1])<.78 & num(z[2])<.78 & num(z[3])<.78 then return "point"
 if open>=3 then return "open"
 if open<=1 then return "closed-or-curled"
 return "mixed"
audio: procedure
 use strict arg pcm,n,t,np
 centre=round(t*16);a=max(0,centre-640);b=min(n,centre+640)
 if b-a<640 then return .array~of(.nil,.nil,.nil,0)
 x=pcm[.py~slice(a,b)];r=num(np~sqrt(np~mean(np~square(x))))
 x=np~subtract(x,np~mean(x));c=np~correlate(x,x,"full");zero=b-a-1;energy=num(c[zero])
 if energy<1e-9 | r<.003 then return .array~of(r,.nil,0,1)
 /* lag 40..246 samples => roughly 65..400 Hz; basic periodicity proxy. */
 part=c[.py~slice(zero+40,zero+247)];lag=num(np~argmax(part))+40;v=max(0,min(1,num(c[zero+lag])/energy))
 f=.nil;if v>=.35 then f=16000/lag
 return .array~of(r,f,v,1)
round: procedure
 use strict arg x
 return trunc(x+.5)
::requires "python.cls"
::requires "json.cls"
