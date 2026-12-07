/* Qualify the engine's exact sampling class on Claude's deterministic
   split, using observed held-out face values only. No source output. */
numeric digits 16
parse arg learnerRoot performer output fullLibrary
config=.LearnerConfig~new(learnerRoot)
.LearnerLog~setup(output".log",.false)
.LearnerHasher~setup("")
profile=config~identity~performerRef(performer)
corpus=.FaceCorpus~new(config,performer)
split=.Evaluator~new(config)~split(corpus~shots)
lib=.VisemeLearner~new(config)~learn(split["train"],profile,profile)
methods=.array~of("class-centre","phone-centre","phone-trajectory")
models=.directory~new
do m over methods
  models[m]=.LearnedArticulation~new(lib,profile,m)
end
/* Exactly the 14 non-corner articulators of Claude's evaluation list. */
nms=.LearnedArticulation~names
indices=.array~new
do n over .Evaluator~articulators
  if n~left(10)\=="mouthSmile" then indices~append(nms~index(n))
end
sums=.directory~new
do m over methods~~append("neutral")
  sums[m]=.array~new
  do k over indices
    sums[m]~append(.array~of(0,0,0,0,0,0))
  end
end
n=0;covered=0;eligible=0
do shot over split["test"]
  if shot~phones~items=0 then iterate
  times=.LearnerPy~toArray(shot~t);ok=.LearnerPy~toArray(shot~faceOk);observed=.LearnerPy~toArray(shot~face)
  ps=shot~phones
  maxEnd=ps[ps~items]["endMs"]
  schedules=.directory~new;cursor=1
  do m over methods
    if m=="neutral" then iterate
    schedules[m]=models[m]~prepare(ps,maxEnd)
  end
  do f=1 to times~items
    if ok[f]<>1 then iterate
    t=times[f]
    do while cursor<ps~items & t>=ps[cursor]["endMs"];cursor+=1;end
    p=ps[cursor]
    if t<p["startMs"] | t>=p["endMs"] | p["method"]\=="aligned" | .LearnedArticulation~viseme(p["phone"])=="sil" then iterate
    row=observed[f]
    eligible+=1
    valid=1
    do k over indices
      if \row[k]~datatype("N") then valid=0
    end
    if \valid then iterate
    n+=1
    do m over methods
      if m=="neutral" then pred=lib["neutral"]
      else do
        pred=models[m]~sample(schedules[m],cursor,t)
        if m=="phone-centre" & pred\==.nil then covered+=1
        if pred==.nil then pred=lib["neutral"]
      end
      do j=1 to indices~items
        k=indices[j];x=row[k];y=pred[k];a=sums[m][j]
        a[1]+=x;a[2]+=y;a[3]+=x*x;a[4]+=y*y;a[5]+=x*y;a[6]+=(x-y)**2
      end
    end
  end
end
if n<100 then raise syntax 88.900 array("Insufficient aligned held-out frames")
r=.directory~new;r["schema"]="performance-slam.engine-articulation-evaluation/1";r["profile"]=profile;r["librarySha256"]=.LearnerHasher~fileSha256(fullLibrary);r["split"]=split["method"];r["trainingAlignedPhones"]=lib["alignedPhones"];r["observedAlignedSpeechFrames"]=n;r["predictionCoveredFrames"]=covered;r["channelCount"]=indices~items;r["methods"]=.directory~new
do m over methods
  meanR=0;meanRmse=0
  do a over sums[m]
    meanRmse+=RxCalcSqrt(a[6]/n)
    vx=max(0,n*a[3]-a[1]**2);vy=max(0,n*a[4]-a[2]**2)
    if vx>1e-10 & vy>1e-10 then meanR+=(n*a[5]-a[1]*a[2])/RxCalcSqrt(vx*vy)
  end
  d=.directory~new;d["meanR"]=meanR/indices~items;d["meanRmse"]=meanRmse/indices~items;r["methods"][m]=d
end
.json~toJsonFile(output,r)
say "Independent engine sampling test:" n "aligned held-out frames on" indices~items "channels"
do m over methods
  say m r["methods"][m]["meanR"] r["methods"][m]["meanRmse"]
end
exit 0
::requires "json.cls"
::requires "rxmath" library
::requires "Articulation.cls"
::requires "LearnerConfig.cls"
::requires "LearnerFace.cls"
::requires "LearnerEvaluate.cls"
::requires "LearnerKit.cls"
::requires "LearnerLog.cls"
