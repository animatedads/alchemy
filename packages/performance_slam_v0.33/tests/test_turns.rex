/* Standalone policy test. All events here are synthetic, not listener evidence. */
numeric digits 16
p="p-000000000000";n=.LearnedArticulation~names
m=manifest(.array~of(slot(0,160,"self"),slot(160,400,"other"),slot(400,480,"overlap"),slot(480,600,"uncertain"),slot(600,800,"silence")))
t=.TurnTimeline~new(m,800)
call check t~roleAt(0)=="self","initial self"
call check t~roleAt(160)=="other","half open"
call check t~roleAt(400)=="overlap","overlap"
call check t~roleAt(480)=="uncertain","uncertain"
call check t~roleAt(760)=="silence","silence"
call bad manifest(.array~of(slot(0,400,"self"),slot(440,800,"other"))),"gap"
call bad manifest(.array~of(slot(0,440,"self"),slot(400,800,"other"))),"overlap"
call bad manifest(.array~of(slot(0,399,"self"),slot(399,800,"other"))),"misaligned"
call bad manifest(.array~of(slot(0,800,"speaker"))),"unknown"
call bad manifest(.array~of(slot(0,760,"self"))),"truncated"
e=.directory~new;e["schema"]="performance-slam.expression-library/1";e["profile"]=p
d=.ReactionBank~new(e,p,n);call check \d~admitted,"missing listener"
do t=0 to 10000 by 40;v=d~advance(t,"other");call check maxArray(v)=0,"no fabricated reaction";end
l=.directory~new;l["minutes"]=10;l["blinksPerMinute"]=15;l["head"]=.directory~new;l["eventsPerMinute"]=.directory~new
do axis over .array~of("yaw","pitch","roll")
 a=.directory~new;a["rangeP05P95Deg"]=.array~of(-4,8);a["stepP50P90DegPerFrame"]=.array~of(.1,.4);l["head"][axis]=a
end
e["listening"]=l
e["channelNames"]=.array~of("browInnerUp","browDown_L","browDown_R","browOuterUp_L","browOuterUp_R","eyeSquint_L","eyeSquint_R","eyeWide_L","eyeWide_R","cheekSquint_L","cheekSquint_R","noseSneer_L","noseSneer_R","mouthSmile_L","mouthSmile_R","mouthFrown_L","mouthFrown_R","mouthDimple_L","mouthDimple_R","mouthPress_L","mouthPress_R")
e["baseline"]=.array~new;e["p99"]=.array~new
do name over e["channelNames"]
 e["baseline"]~append(.1);e["p99"]~append(.5);l["eventsPerMinute"][name]=12
end
e["events"]=.array~new
do i=1 to 4
  event=event(i,1,0);e["events"]~append(event)
end
/* These three must not enter: speaking, solo, articulation. */
e["events"]~append(event(5,1,1));e["events"]~append(event(6,0,0));e["events"]~append(event(20,1,0))
badEvent=event(7,1,0);badEvent["coactivation"][1]=2;e["events"]~append(badEvent)
d=.ReactionBank~new(e,p,n);call check d~admitted,"four candidates";call check d~candidateCount=4,"bad / speaking / press excluded"
call check d~blend(1,.45,.3)=.5,"cap";call check d~blend(1,.7,.3)=.7,"no increase above cap"
peak=0;nonSpeech=0
do t=0 to 25000 by 40
 role="other";if t>=10400 & t<14400 then role="self"
 if t>=20000 & t<20800 then role="overlap"
 if t>=20800 & t<21200 then role="uncertain"
 if t>=21200 & t<21600 then role="silence"
 before=d~started;v=d~advance(t,role)
 if role\=="other" then do
  call check maxArray(v)=0,"no non-listening reaction"
  call check d~started=before,"no start outside other"
 end
 else do
  peak=max(peak,maxArray(v));if maxArray(v)>0 then nonSpeech+=1
 end
 do j=25 to 37;call check v[j]=0,"no jaw or phonemes";end
 do j=44 to 51;call check v[j]=0,"no mouth articulation";end
end
call check d~started>=2 & d~started<=4,"bounded reaction frequency"
call check peak>0 & peak<=.4,"bounded amplitude"
l["minutes"]=0;d=.ReactionBank~new(e,p,n);call check \d~admitted,"insufficient listener minutes"
l["minutes"]=10;e["events"]~delete(1);e["events"]~delete(2);e["events"]~delete(3);e["events"]~delete(4);d=.ReactionBank~new(e,p,n);call check \d~admitted,"thin repertoire"
say "PASS: role validation, empty/thin/malformed profile, measured-event gates, rate/cap/overlap checks"
exit 0
manifest: procedure
 use arg slots
 m=.directory~new;m["schema"]="performance-slam.turn-timeline/1";m["durationMs"]=800;m["turns"]=slots;return m
slot: procedure
 use strict arg a,b,r
 s=.directory~new;s["startMs"]=a;s["endMs"]=b;s["role"]=r;return s
bad: procedure
 use strict arg m,label
 signal on syntax name rejected
 t=.TurnTimeline~new(m,800)
 raise syntax 88.900 array("Expected invalid timeline: "label)
 rejected:
 if condition("D")~pos("Expected invalid timeline")>0 then raise propagate
 return
event: procedure expose e
 use strict arg i,l,s
 r=.directory~new;r["channel"]=e["channelNames"][i];r["video"]="v-0000000000";r["shot"]=i;r["onsetMs"]=1000*i;r["apexMs"]=1000*i+200;r["offsetMs"]=1000*i+400;r["durationMs"]=400;r["listening"]=l;r["speaking"]=s;r["apexDelta"]=.6
 v=.array~new;do j=1 to 21;v~append(0);end;v[i]=.6;v[20]=.7;r["coactivation"]=v;return r
maxArray: procedure
 use strict arg a
 v=0;do x over a;v=max(v,abs(x));end;return v
check: procedure
 use strict arg b,label
 if \b then raise syntax 88.900 array(label)
 return
::requires "TurnTimeline.cls"
::requires "ReactionBank.cls"
::requires "Articulation.cls"
