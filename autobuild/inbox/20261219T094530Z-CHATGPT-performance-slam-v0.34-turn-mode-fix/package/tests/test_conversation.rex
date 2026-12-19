/* Synthetic listening policy tests; not trained reactions. */
p="p-000000000000"
e=.directory~new;e["schema"]="performance-slam.expression-library/1";e["profile"]=p
d=.ConversationDirector~new(e,p);call check \d~listeningQualified
do t=0 to 800 by 40
  r=d~advance(t,"other")
  call check r["listeningBlend"]=0
  call check \r["speechEnabled"]
  call check r["articulation"]=="neutral-or-authored-reaction"
  call check \r["admitNewListeningEvent"]
end
l=.directory~new;l["minutes"]=30;l["blinksPerMinute"]=18;l["head"]=.directory~new
do axis over .array~of("yaw","pitch","roll")
  a=.directory~new;a["rangeP05P95Deg"]=.array~of(-4,9);a["stepP50P90DegPerFrame"]=.array~of(.1,.5);l["head"][axis]=a
end
e["listening"]=l;d=.ConversationDirector~new(e,p);call check d~listeningQualified
do t=0 to 400 by 40
  r=d~advance(t,"other")
  if t<160 then call check r["listeningBlend"]=0
end
call check r["listeningBlend"]=1
call check r["admitNewListeningEvent"]
r=d~advance(440,"self");call check r["speechEnabled"];call check \r["admitNewListeningEvent"]
call check r["articulation"]=="own-aligned-speech"
call check r["listeningBlend"]<1
r=d~advance(480,"overlap");call check r["speechEnabled"];call check \r["admitNewListeningEvent"]
call check r["articulation"]=="own-aligned-speech"
do t=520 to 800 by 40
 r=d~advance(t,"uncertain")
 call check \r["speechEnabled"];call check \r["admitNewListeningEvent"]
 call check r["articulation"]=="neutral-or-authored-reaction"
end
call check r["listeningBlend"]=0
r=d~advance(840,"silence")
call check \r["speechEnabled"]
call check r["articulation"]=="neutral-or-authored-reaction"
say "PASS: explicit turn attribution, 160 ms reaction gate, 240/200 ms transitions, overlap and unavailable listening evidence"
exit 0
check: procedure
use strict arg truth
if \truth then raise syntax 88.900 array("Conversation regression assertion")
return
::requires "ConversationDirector.cls"
