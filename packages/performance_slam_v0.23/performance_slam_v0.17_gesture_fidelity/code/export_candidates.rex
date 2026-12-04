/* Architecture: Tom Dyer | Coding: ChatGPT
   Export measured gesture windows from existing SQLite corpus. All selection,
   timeline validation and JSON construction in ooRexx. Python.cls provides
   SQLite and NumPy binary decoding. No source speaker movement is imported. */
numeric digits 18
parse arg config
j=.json~fromJsonFile(config)
db=.py~import("sqlite3")~connect(j["database"]);np=.py~import("numpy");pj=.py~import("json");os=.py~import("os")
folder=j["outputDir"];os~makedirs(folder,.py~kw("exist_ok",.true))
channels=.directory~new
do r over db~execute("SELECT idx,name FROM blend_channel ORDER BY idx");channels[r[0]~string+1]=r[1]~string;end
spec=.directory~new;spec["calibration"]=j["calibration"];spec["names"]=j["names"];spec["mapping"]=j["mapping"];clips=.array~new
meta=.array~new;excluded=.array~new
q="SELECT id,pass_id,shot_id,track_id,start_ms,end_ms,mean_motion,hand_shape,audio_pitch_mean,audio_rms_mean FROM gesture_set WHERE profile_id=? AND review_state='candidate' ORDER BY id"
do r over db~execute(q,.array~of(j["profile"]))
 id=r[0]~string;pass=r[1]~string;shot=r[2]~string;track=r[3]~string;lo=r[4]~string;hi=r[5]~string
 /* Paired 40ms face samples and both valid arms at each 80ms pose frame.
    Keep longest uninterrupted run; no imputation of missing arm/face. */
 pairs=.array~new;best=.array~new;current=.array~new;prev=-1
 sql="SELECT s.t_ms,s.id,p.world_points,f.weights,f.transform,n.t_ms,n.id,f2.weights,f2.transform, s.audio_rms, s.pitch_hz,p.motion FROM pose_obs p JOIN sample s ON s.id=p.sample_id JOIN face_obs f ON f.sample_id=s.id AND f.track_id=p.track_id JOIN sample n ON n.pass_id=s.pass_id AND n.t_ms=s.t_ms+40 AND n.shot_id=s.shot_id JOIN face_obs f2 ON f2.sample_id=n.id AND f2.track_id=p.track_id WHERE s.pose_count=1 AND p.track_id=? AND s.pass_id=? AND s.shot_id=? AND s.t_ms BETWEEN ? AND ? AND p.left_arm_valid=1 AND p.right_arm_valid=1 AND s.face_count=1 AND n.face_count=1 ORDER BY s.t_ms"
 do a over db~execute(sql,.array~of(track,pass,shot,lo,hi))
  t=a[0]~string+0
  if t-prev<>80 then current=.array~new
  current~append(a)
  if current~items>best~items then best=current~copy
  prev=t
 end
 if best~items<5 then do;excluded~append(id);iterate;end
 start=best[1][0]~string+0;finish=start+best~items*80
 clipid=j["tag"]"-g"id
 ff=folder"/"clipid"-face.jsonl";rr=folder"/"clipid"-raw.jsonl";gg=folder"/"clipid"-gesture.jsonl"
 fs=.stream~new(ff);fs~open("write replace");rs=.stream~new(rr);rs~open("write replace");gs=.stream~new(gg);gs~open("write replace")
 observed=0
 do item over best
  t=item[0]~string
  do k=1 to 2
   widx=3;midx=4;ti=0
   if k=2 then do;widx=7;midx=8;ti=5;end
   a=decode(item[widx],52,np,pj);b=.directory~new
   do i=1 to 52;b[channels[i]]=a[i];end
   f=.directory~new;f["blendshapes"]=b;f["transform"]=decode(item[midx],.array~of(4,4),np,pj)
   row=.directory~new;row["t"]=item[ti]~string+0;row["face"]=f
   fs~lineout(.json~toJSON(row))
  end
  row=.directory~new;row["t"]=t+0;pose=.directory~new
  pose["world"]=decode(item[2],.array~of(33,5),np,pj);row["pose"]=pose
  hands=.array~new;g=.directory~new;g["t"]=t+0
  do side over .array~of("left","right")
    v=.directory~new;v["hand"]=.nil
    /* Multiple observations on one side: use best confidence only. */
    h=db~execute("SELECT world_points,score FROM hand_obs WHERE sample_id=? AND track_id=? AND side=? ORDER BY score DESC LIMIT 1",.array~of(item[1]~string,track,side))~fetchone
    if h\==.nil then do
      hand=.directory~new;hand["matchedSide"]=side;hand["world"]=decode(h[0],.array~of(21,3),np,pj)
      hands~append(hand);v["hand"]=hand["world"];observed+=1
    end
    g[side]=v
  end
  row["hands"]=hands;rs~lineout(.json~toJSON(row));gs~lineout(.json~toJSON(g))
 end
 fs~close;rs~close;gs~close
 c=.directory~new;c["id"]=clipid;c["startMs"]=start;c["endMs"]=finish;c["face"]=ff;c["raw"]=rr;c["gesture"]=gg;clips~append(c)
 m=.directory~new;m["clip"]=clipid;m["gestureId"]=id+0;m["sourceStartMs"]=start;m["sourceEndMs"]=finish;m["durationMs"]=finish-start
 m["motion"]=r[6]~string+0;m["handShape"]=r[7];if r[8]\==.nil then m["sourcePitch"]=r[8]~string+0;else m["sourcePitch"]=.nil
 if r[9]\==.nil then m["sourceRms"]=r[9]~string+0;else m["sourceRms"]=.nil
 m["sourceSha256"]=db~execute("SELECT source_id FROM capture_pass WHERE id=?",.array~of(pass))~fetchone[0]~string;m["passId"]=pass+0;m["shotId"]=shot+0;m["trackId"]=track+0;m["observedHandSides"]=observed;m["poseRows"]=best~items
 meta~append(m);say clipid start finish "valid pairs" best~items "observed hand sides" observed
end
spec["clips"]=clips;.json~toJsonFile(folder"/spec.json",spec)
m=.directory~new;m["candidates"]=meta;m["excludedGestureIds"]=excluded;m["profile"]=j["profile"]
.json~toJsonFile(folder"/candidates.json",m)
if clips~items=0 then raise syntax 88.900 array("No usable candidates")
db~close
exit 0
decode: procedure
 use strict arg blob,shape,np,pj
 a=np~frombuffer(.py~box("bytes",blob),.py~kw("dtype","<f4"))
 if shape~isA(.array) then a=a~reshape(shape);else a=a~reshape(shape)
 return .json~fromJSON(pj~dumps(a~tolist)~string)
::requires "python.cls"
::requires "json.cls"
