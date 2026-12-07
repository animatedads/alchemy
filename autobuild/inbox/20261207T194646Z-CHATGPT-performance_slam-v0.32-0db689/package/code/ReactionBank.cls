/* A bounded scheduler of actual learner expression events. Never treat a
   solo expression, aggregate head range, or a mouth press as a listening clip.
   The caller must supply roles independently of the avatar. */
::class ReactionBank public
::attribute admitted get
::attribute candidateCount get
::attribute started get
::method init
  expose admitted candidateCount started director pool rates tokens credit cursor recent lastTime active channelIndices caps base
  use strict arg expr,profile,faceNames
  admitted=.false;candidateCount=0;started=0;pool=.array~new;rates=.directory~new;tokens=.directory~new
  credit=0;cursor=1;recent=.queue~new;lastTime=.nil;active=.nil;channelIndices=.array~new;caps=.array~new;base=.array~new
  director=.ConversationDirector~new(expr,profile)
  if \director~listeningQualified then return
  names=expr["channelNames"]
  expected="browInnerUp browDown_L browDown_R browOuterUp_L browOuterUp_R eyeSquint_L eyeSquint_R eyeWide_L eyeWide_R cheekSquint_L cheekSquint_R noseSneer_L noseSneer_R mouthSmile_L mouthSmile_R mouthFrown_L mouthFrown_R mouthDimple_L mouthDimple_R mouthPress_L mouthPress_R"
  if \names~isA(.Array) then return
  if names~items<>21 then return
  base=expr["baseline"];caps=expr["p99"]
  if \base~isA(.Array) | \caps~isA(.Array) then return
  if base~items<>21 | caps~items<>21 then return
  per=expr["listening"]["eventsPerMinute"]
  if \per~isA(.Directory) then return
  do i=1 to 21
    n=names[i]
    if n\==word(expected,i) then return
    j=faceNames~index(n)
    if j==.nil then return
    channelIndices~append(j)
    if base[i]==.nil | caps[i]==.nil then return
    if \base[i]~datatype("N") | \caps[i]~datatype("N") then return
    if base[i]<0 | caps[i]>1 | base[i]>caps[i] then return
    x=per[n]
    if x==.nil then return
    if \x~datatype("N") | x<0 | x>600 then return
    rates[n]=min(12,x);tokens[n]=0
  end
  events=expr["events"]
  if \events~isA(.Array) then return
  seen=.directory~new
  do e over events
    if \e~isA(.Directory) then iterate
    if e["listening"]\==1 | e["speaking"]\==0 then iterate
    n=e["channel"];i=names~index(n)
    if i==.nil then iterate
    if i>19 | rates[n]<=0 then iterate
    a=e["onsetMs"];p=e["apexMs"];b=e["offsetMs"];d=e["durationMs"]
    if a==.nil | p==.nil | b==.nil | d==.nil then iterate
    if \a~datatype("W") | \p~datatype("W") | \b~datatype("W") | \d~datatype("W") then iterate
    if a<0 | p<a | p>b | b-a<>d | d<120 | d>1800 then iterate
    v=e["coactivation"]
    if \v~isA(.Array) then iterate
    if v~items<>21 then iterate
    valid=1
    do x over v
      if x==.nil then valid=0
      else if \x~datatype("N") | x < -1 | x>1 then valid=0
    end
    if \valid then iterate
    if e["apexDelta"]==.nil then iterate
    if \e["apexDelta"]~datatype("N") then iterate
    if e["apexDelta"]<.05 | e["apexDelta"]>1 | abs(v[i]-e["apexDelta"])>.01 then iterate
    /* Dedupe near-identical vectors from concurrent channel detections.
       A source moment cannot become 5 different new gestures. */
    src=e["video"];shot=e["shot"]
    if shot==.nil | src==.nil then iterate
    if \shot~datatype("W") | shot<0 | src~length<>12 | src~left(2)\=="v-" then iterate
    key=src||":"||shot||":"||trunc(p/160)
    if seen~hasIndex(key) then iterate
    seen[key]=1
    r=.directory~new;r["channel"]=n;r["length"]=d;r["apex"]=max(.15,min(.85,(p-a)/d));r["vector"]=v
    pool~append(r)
  end
  candidateCount=pool~items
  /* A narrow repertoire is not enough to avoid repetitive reactions. */
  if candidateCount>=4 then admitted=.true
  return

::method blend
  expose channelIndices caps
  use strict arg channel,value,delta
  i=channelIndices~index(channel)
  if i==.nil | i>19 then return value
  /* Do not increase a rest value already above the learned cap. */
  return max(0,min(max(value,caps[i]),value+delta))

::method advance
  expose admitted started director pool rates tokens credit cursor recent lastTime active channelIndices caps base
  use strict arg t,role
  r=director~advance(t,role)
  out=.array~new;do i=1 to 51;out~append(0);end
  dt=0;if lastTime\==.nil then dt=min(40,t-lastTime)
  lastTime=t
  if role\=="other" then do;active=.nil;return out;end
  if \admitted | \r["admitNewListeningEvent"] then return out
  credit=min(1,credit+dt*12/60000)
  do n over rates~allIndexes;tokens[n]=min(1,tokens[n]+dt*rates[n]/60000);end
  if active\==.nil then if t-active["start"]>=active["event"]["length"] then active=.nil
  if active==.nil & credit>=1 then do
    do k=1 to pool~items
      j=cursor;cursor=cursor//pool~items+1;e=pool[j];n=e["channel"]
      if tokens[n]<1 | recent~hasItem(j) then iterate
      active=.directory~new;active["event"]=e;active["start"]=t
      recent~queue(j);if recent~items>3 then recent~pull
      tokens[n]=0;credit=0;started+=1
      leave
    end
  end
  if active==.nil then return out
  e=active["event"];x=(t-active["start"])/e["length"];a=e["apex"]
  if x<=a then f=x/a;else f=(1-x)/(1-a)
  f=max(0,min(1,f));f=f*f*(3-2*f)
  /* Coactivation is an apex snapshot, not a measured full trajectory.
     Use a conservative 45% envelope; exclude both articulation presses. */
  do i=1 to 19
    d=e["vector"][i]*f*.45*r["listeningBlend"]
    out[channelIndices[i]]=max(-base[i],min(caps[i]-base[i],d))
  end
  return out
::requires "ConversationDirector.cls"
