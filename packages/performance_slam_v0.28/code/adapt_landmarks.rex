/* Architecture: Tom Dyer. Coding: ChatGPT.
   Private learner captures -> frozen engine's shot-local JSONL.
   All time-grid, selection and quality decisions in ooRexx.
   NumPy is accessed via the in-process python.cls bridge.
   Do not publish generated rows, source identity, or candidate motions. */
numeric digits 18
parse arg config
cfg=.json~fromJsonFile(config)
np=.LearnerPy~np
ident=.json~fromJsonFile(cfg["work"]"/identity.json")
if ident["forgotten"]~hasIndex(cfg["performer"]) then raise syntax 88.900 array("Withdrawn performer")
pref=ident["performers"][cfg["performer"]]
if pref==.nil | pref\==cfg["profile"] then raise syntax 88.900 array("Unknown or mismatched opaque profile")
lib=.json~fromJsonFile(cfg["library"]"/gesture_candidates.json")
if lib["profile"]\==pref then raise syntax 88.900 array("Library/profile mismatch")
out=cfg["outputDir"]
.LearnerFiles~mkdirs(out)
spec=.directory~new
do key over .array~of("calibration","names","mapping");spec[key]=cfg[key];end
clips=.array~new;meta=.array~new;checks=.array~new
mapping=.json~fromJsonFile(cfg["mapping"])["target_to_source"]
sourceMap=.directory~new
do k over ident["videos"]~allIndexes
 if k~left(cfg["channel"]~length+1)\==cfg["channel"]"/" then iterate
 id=k~substr(cfg["channel"]~length+2)
 if id=="" | id~pos("/")>0 | id=="." | id==".." then raise syntax 88.900 array("Unsafe video directory")
 refId=ident["videos"][k]
 if sourceMap~hasIndex(refId) then raise syntax 88.900 array("Ambiguous source")
 sourceMap[refId]=cfg["work"]"/"k
end
seen=.directory~new
do c over lib["candidates"]
 cid=c["clip"];vref=c["video"]
 if seen~hasIndex(cid) | cid~left(pref~length+1)\==pref"-" | cid~pos("/")>0 | cid~pos("..")>0 then raise syntax 88.900 array("Invalid candidate ID")
 seen[cid]=1
 if \sourceMap~hasIndex(vref) then raise syntax 88.900 array("Orphaned candidate")
 folder=sourceMap[vref]
 if \SysFileExists(folder"/stage.INGESTED.done") then raise syntax 88.900 array("Incomplete capture")
 shot=c["shotId"]
 path=folder"/landmarks"cfg["suffix"]"_"shot~right(3,"0")".npz"
 if \SysFileExists(path) then raise syntax 88.900 array("Missing shot")
 z=np~load(path,.py~kw("allow_pickle",.false))
 t=z["t"]~tolist
 times=.LearnerPy~listToArray(t)
 if times~items<2 then raise syntax 88.900 array("Empty capture")
 do i=2 to times~items
  if times[i]<=times[i-1] then raise syntax 88.900 array("Nonmonotonic time")
 end
 bw=z["blend"];hm=z["headM"];fo=z["faceOk"];pw=z["poseWorld"];pn=z["pose"]
 hn=.array~of(z["handL"],z["handR"]);hw=.array~of(z["handLW"],z["handRW"])
 bn=.array~new
 do x over z["blendNames"]~tolist;bn~append(x~string);end
 do key over mapping~allIndexes
  if bn~index(mapping[key])==.nil then raise syntax 88.900 array("Missing face channel")
 end
 /* 40 ms samples are nearest actual observations, never interpolated.
    A valid body pair has two distinct valid faces and one valid body.
    Keep longest uninterrupted run. Distinct observations in monotone
    order, at most one 30 Hz source frame (34 ms) away; this accommodates
    the extractor's irregular 33/67 ms sampling. End is exclusive. */
 first=c["sourceStartMs"];last=c["sourceEndMs"]
 current=.array~new;best=.array~new;lastIx=0
 do ms=first to last-40 by 80
  a=closest(times,ms,lastIx+1)
  b=closest(times,ms+40,a+1)
  pair=.nil
  if a>lastIx & b>a & b<=times~items then if abs(times[a]-ms)<=34 & abs(times[b]-(ms+40))<=34 & times[a]>=first & times[b]<=last then do
   if faceValid(np,fo,bw,hm,a-1) & faceValid(np,fo,bw,hm,b-1) & poseValid(np,pw,pn,a-1) then do
    pair=.array~of(ms,a-1,b-1)
   end
  end
  if pair==.nil then current=.array~new
  else do
   current~append(pair);lastIx=b
   if current~items>best~items then best=current~copy
  end
 end
 audit=.directory~new;audit["clip"]=cid;audit["learnerDurationMs"]=c["durationMs"];audit["validBodyPairs"]=best~items
 if best~items<5 then do
  audit["decision"]="reject: fewer than five contiguous valid body pairs"
  checks~append(audit);z~close;iterate
 end
 observed=0;shapeCounts=.directory~new;rows=.array~new;faces=.array~new;gestures=.array~new
 st=best[1][1];en=st+best~items*80;clock=.array~new;maxError=0
 do pair over best
  ms=pair[1];ix=pair[2];iy=pair[3]
  do sel=2 to 3
   ix2=pair[sel];ft=ms+(sel-2)*40
   ww=.LearnerPy~toArray(bw[ix2],8);blend=.directory~new
   do i=1 to bn~items;blend[bn[i]]=ww[i];end
   f=.directory~new;f["blendshapes"]=blend;f["transform"]=.LearnerPy~toArray(hm[ix2],8)
   row=.directory~new;row["t"]=ft;row["observedMs"]=times[ix2+1];row["face"]=f;faces~append(row)
   maxError=max(maxError,abs(ft-times[ix2+1]));clock~append(.array~of(ft,times[ix2+1]))
  end
  w=.LearnerPy~toArray(pw[ix],8);p=.LearnerPy~toArray(pn[ix],8)
  world=.array~new
  do i=1 to 33
   /* Preserve measured xyz and corresponding image-pose visibility.
      Fifth value is not required by the retargeter. */
   world~append(.array~of(w[i][1],w[i][2],w[i][3],p[i][4]))
  end
  pose=.directory~new;pose["world"]=world
  row=.directory~new;row["t"]=ms;row["observedMs"]=times[ix+1];row["pose"]=pose
  g=.directory~new;g["t"]=ms;hands=.array~new
  do si=1 to 2
   side=.array~of("left","right")[si];v=.directory~new;v["hand"]=.nil
   if finite(np,hn[si][ix]) & finite(np,hw[si][ix]) then do
    h=.LearnerPy~toArray(hn[si][ix],8);hand=.LearnerPy~toArray(hw[si][ix],8)
    own=15+si;other=18-si
    a=dist2xy(h[1],p[own]);b=dist2xy(h[1],p[other])
    /* Independently verify nearest pose wrist to avoid fallback label
       and ambiguous hand crossing. No observation is invented. */
    if a<=.0144 & a+.000025<b & validHand(hand) then do
     obj=.directory~new;obj["matchedSide"]=side;obj["world"]=hand;hands~append(obj)
     v["hand"]=hand;observed+=1
     shape=handShape(hand)
     if \shapeCounts~hasIndex(shape) then shapeCounts[shape]=0
     shapeCounts[shape]+=1
    end
   end
   g[side]=v
  end
  row["hands"]=hands;rows~append(row);gestures~append(g)
 end
 coverage=observed/(2*best~items)
 audit["observedHandSides"]=observed;audit["handCoverage"]=coverage;audit["maxSampleErrorMs"]=maxError
 if coverage<.22 then do
  audit["decision"]="reject: observed hand-side coverage below 0.22"
  checks~append(audit);z~close;iterate
 end
 bestShape="mixed";bestN=0
 do shape over .array~of("open","point","closed-or-curled","other")
  if shapeCounts~hasIndex(shape) then if shapeCounts[shape]>bestN then do;bestShape=shape;bestN=shapeCounts[shape];end
 end
 if bestN/observed<.6 | bestShape=="other" then bestShape="mixed"
 ff=out"/"cid"-face.jsonl";rr=out"/"cid"-raw.jsonl";gg=out"/"cid"-gesture.jsonl"
 call writeRows ff,faces;call writeRows rr,rows;call writeRows gg,gestures
 cc=.directory~new;cc["id"]=cid;cc["startMs"]=st;cc["endMs"]=en;cc["face"]=ff;cc["raw"]=rr;cc["gesture"]=gg;clips~append(cc)
 m=.directory~new;m["clip"]=cid;m["video"]=vref;m["profile"]=pref;m["shotId"]=shot;m["gestureId"]=c["gestureId"]
 m["durationMs"]=en-st;m["sourceStartMs"]=st;m["sourceEndMs"]=en;m["observedStartMs"]=clock[1][2];m["observedEndMs"]=clock[clock~items][2]
 m["learnerStartMs"]=first;m["learnerEndMs"]=last;m["handShape"]=bestShape;m["learnerHandShape"]=c["handShape"]
 m["observedHandSides"]=observed;m["poseRows"]=best~items;meta~append(m)
 audit["decision"]="admitted capture rows";audit["shape"]=bestShape;audit["timestampPairs"]=clock;checks~append(audit)
 z~close
end
spec["clips"]=clips;.json~toJsonFile(out"/spec.json",spec)
m=.directory~new;m["profile"]=pref;m["candidates"]=meta;m["adapter"]="performance-slam.v0.28";.json~toJsonFile(out"/candidates.json",m)
a=.directory~new;a["profile"]=pref;a["inputCandidates"]=lib["candidates"]~items;a["admitted"]=meta~items;a["checks"]=checks;.json~toJsonFile(out"/admission.json",a)
say "Capture adapter admitted" meta~items "of" lib["candidates"]~items "candidates"
exit 0
closest: procedure
 use strict arg times,ms,lower
 lo=lower;hi=times~items
 if lo>hi then return lo
 do while lo<hi
  mid=(lo+hi)%2
  if times[mid]<ms then lo=mid+1;else hi=mid
 end
 if lo>lower then if abs(times[lo-1]-ms)<=abs(times[lo]-ms) then return lo-1
 return lo
finite: procedure
 use strict arg np,a
 return .LearnerPy~num(np~isfinite(a)~all)==1
faceValid: procedure
 use strict arg np,fo,bw,hm,i
 if .LearnerPy~num(fo[i])<>1 then return .false
 if \finite(np,bw[i]) | \finite(np,hm[i]) then return .false
 if .LearnerPy~num(bw[i]~min)<0 | .LearnerPy~num(bw[i]~max)>1 then return .false
 return .true
poseValid: procedure
 use strict arg np,pw,pn,i
 if \finite(np,pw[i]) | \finite(np,pn[i]) then return .false
 w=.LearnerPy~toArray(pw[i],8);p=.LearnerPy~toArray(pn[i],8)
 do k=12 to 17
  if p[k][4]<.55 then return .false
 end
 if dist2(w[12],w[13])<.0001 then return .false
 do j=12 to 15
  if dist2(w[j],w[j+2])<.0001 then return .false
 end
 return .true
dist2xy: procedure
 use strict arg a,b
 return (a[1]-b[1])**2+(a[2]-b[2])**2
dist2: procedure
 use strict arg a,b
 return (a[1]-b[1])**2+(a[2]-b[2])**2+(a[3]-b[3])**2
validHand: procedure
 use strict arg h
 if h~items<>21 then return .false
 if dist2(h[1],h[10])<1e-8 | dist2(h[6],h[18])<1e-8 then return .false
 do k=1 to 5
  f=2+4*(k-1)
  do j=0 to 2
   if dist2(h[f+j],h[f+j+1])<1e-8 then return .false
  end
 end
 return .true
handShape: procedure
 use strict arg h
 ext=0;idx=.false
 do k=2 to 5
  m=2+4*(k-1);e=dist2(h[1],h[m+3])>2.56*dist2(h[1],h[m])
  ext+=e
  if k=2 then idx=e
 end
 if ext>=3 then return "open"
 if idx & ext<=2 then return "point"
 if ext<=1 then return "closed-or-curled"
 return "other"
writeRows: procedure
 use strict arg path,rows
 f=.stream~new(path);f~open("write replace")
 do r over rows;f~lineout(.json~toJson(r));end
 f~close
 return
::requires "LearnerKit.cls"
