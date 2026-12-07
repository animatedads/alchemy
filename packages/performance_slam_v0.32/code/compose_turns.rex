/* Offline composition from the qualified speaking track. Only caller roles
   decide whether a frame is own speech. Final geometry must be requalified. */
numeric digits 16
parse arg trackFile turnFile expressionFile profile restIndex calibrationFile output report
if stream(output,"C","query exists")\=="" | stream(report,"C","query exists")\=="" then raise syntax 88.900 array("Refusing to replace existing output")
tr=.json~fromJsonFile(trackFile);turn=.TurnTimeline~new(.json~fromJsonFile(turnFile),tr["durationMs"]);expr=.json~fromJsonFile(expressionFile)
names=.LearnedArticulation~names
if tr["fps"]<>25 | tr["collisionReport"]["collisionAfterFrames"]<>0 | tr["articulationRevision"]\=="v0.31 guarded learned mouth" then raise syntax 88.900 array("Qualified v0.31 speaking track required")
if tr["names"]~items<>51 then raise syntax 88.900 array("Track channels")
do j=1 to 51;if names[j]\==tr["names"][j] then raise syntax 88.900 array("Track channel order");end
frames=tr["frames"];bodies=tr["bodyFrames"]
if frames~items*40<>tr["durationMs"] | bodies~items<>frames~items then raise syntax 88.900 array("Incomplete frame grid")
if \restIndex~datatype("W") | restIndex<0 | restIndex>=frames~items then raise syntax 88.900 array("Invalid rest frame")
rest=frames[restIndex+1]~copy;restBody=bodies[restIndex+1]~copy
if rest["w"][25]>.12 | rest["expressiveW"][25]>.12 then raise syntax 88.900 array("Rest frame mouth not closed")
cal=.json~fromJsonFile(calibrationFile);bind=.directory~new
do cb over cal["bones"];bind[cb["name"]]=cb["localQ"];end
allBones=.set~new
do bb over bodies
  do n over bb["bones"]~allIndexes
    if \bind~hasIndex(n) then raise syntax 88.900 array("Unknown calibrated bone")
    allBones~put(n)
  end
end
bank=.ReactionBank~new(expr,profile,names)
indices=.set~new
do j=1 to 51
  n=names[j];if (n~left(3)=="jaw" | n~left(5)=="mouth") & n~left(10)\=="mouthSmile" & n~left(10)\=="mouthFrown" & n~left(11)\=="mouthDimple" then indices~put(j)
end
cnt=.directory~new
do tag over .array~of("self","other","overlap","silence","uncertain");cnt[tag]=0;end
lastSpeech=.nil;lastRole=.nil;lastF=.nil;lastB=.nil;age=0;faceAge=0;own=0;quiet=0;rested=0
do i=1 to frames~items
  f=frames[i];b=bodies[i];t=(i-1)*40
  if f["t"]<>t | b["t"]<>t | f["bodyTime"]<>t | f["bodyAlpha"]<>0 | b["guard"]\=="checked-display-pose" then raise syntax 88.900 array("Unqualified source pose")
  role=turn~roleAt(t);cnt[role]+=1;speech=(role=="self" | role=="overlap")
  reaction=bank~advance(t,role)
  if speech\==lastSpeech then do
    age=0;anchorF=lastF;anchorB=lastB
    if anchorF==.nil then do
      if speech then do;anchorF=f~copy;anchorB=b~copy;age=720;end
      else do;anchorF=rest;anchorB=restBody;end
    end
  end
  else age+=40
  if lastRole\==role then do
    faceAge=0;faceAnchor=lastF
    if faceAnchor==.nil then do;faceAnchor=anchorF;if speech then faceAge=240;end
  end
  else faceAge+=40
  src=f~copy;srcBody=b~copy
  if \speech then do;src=rest;srcBody=restBody;end
  alpha=smooth(min(1,(age+40)/720));faceAlpha=smooth(min(1,(faceAge+40)/240));mouthAlpha=smooth(min(1,(age+40)/160))
  /* Exact own articulation from the very first frame of an own turn.
     All non-speech mouth values release from the last rendered pose,
     not from the unrelated speaker's phonemes. */
  do key over .array~of("w","expressiveW")
    old=anchorF[key];target=src[key];q=.array~new
    if old~items<>51 | target~items<>51 then raise syntax 88.900 array("Invalid face row")
    do j=1 to 51
      if \old[j]~datatype("N") | \target[j]~datatype("N") | old[j]<0 | old[j]>1 | target[j]<0 | target[j]>1 then raise syntax 88.900 array("Invalid weight")
      if indices~hasIndex(j) then do
        if speech then v=target[j]
        else v=(1-mouthAlpha)*old[j]+mouthAlpha*target[j]
      end
      else do
        v=(1-faceAlpha)*faceAnchor[key][j]+faceAlpha*target[j]
        if reaction[j]<>0 then v=bank~blend(j,v,reaction[j]*faceAlpha)
      end
      q~append(max(0,min(1,v)))
    end
    f[key]=q
  end
  f["headWorldQ"]=nlerp(anchorF["headWorldQ"],src["headWorldQ"],alpha)
  /* Never create a new speech cue outside an admitted own turn. */
  f["conversationRole"]=role;f["conversationSpeech"]=speech
  if \speech then do
    f["semanticCue"]=0;f["semanticAccentPulse"]=0;f["semanticEnvelope"]=0;f["phase"]="listener-rest"
    b["semanticCue"]=0;b["phase"]="listener-rest"
    quiet+=1;if age>=720 then rested+=1
  end
  else own+=1
  q=.directory~new
  do n over allBones
    a=anchorB["bones"][n];if a==.nil then a=bind[n]
    z=srcBody["bones"][n];if z==.nil then z=bind[n]
    q[n]=nlerp(a,z,alpha)
  end
  b["bones"]=q;root=.array~new
  do j=1 to 3;root~append((1-alpha)*anchorB["rootOffset"][j]+alpha*srcBody["rootOffset"][j]);end
  b["rootOffset"]=root;b["guard"]="requires-new-qualification"
  lastF=f~copy;lastB=b~copy;lastSpeech=speech;lastRole=role
end
tr~remove("collisionReport");tr~remove("collisionGuard");tr~remove("trajectoryPolicy")
tr["conversationRevision"]="v0.32 turn composition - pending physical qualification"
tr["conversationTurns"]=turn~slots
/* The original plan is retained as source provenance, not as a promise
   that suppressed speech cues are displayed. */
.json~toJsonFile(output,tr)
r=.directory~new;r["frames"]=frames~items;r["roles"]=cnt;r["ownFrames"]=own;r["nonSpeechFrames"]=quiet;r["restedFrames"]=rested;r["learnedListeningAdmitted"]=bank~admitted;r["listeningCandidates"]=bank~candidateCount;r["listeningEventsStarted"]=bank~started;r["restFrame"]=restIndex
.json~toJsonFile(report,r)
say "Composed" frames~items "frames; own" own "non-speech" quiet "learned listener events" bank~started
exit 0
smooth: procedure
 use strict arg t
 return t*t*(3-2*t)
nlerp: procedure
 use strict arg a,b,t
 if a~items<>4 | b~items<>4 then raise syntax 88.900 array("Quaternion width")
 if t>=1 then return b~copy
 d=0;do k=1 to 4;d+=a[k]*b[k];end
 sign=1;if d<0 then sign=-1
 q=.array~new;s=0
 do k=1 to 4;x=(1-t)*a[k]+t*sign*b[k];q~append(x);s+=x*x;end
 if s<1e-12 then raise syntax 88.900 array("Zero quaternion")
 n=1;do 18;n=(n+s/n)/2;end
 do k=1 to 4;q[k]=q[k]/n;end
 return q
::requires "json.cls"
::requires "TurnTimeline.cls"
::requires "ReactionBank.cls"
::requires "Articulation.cls"
