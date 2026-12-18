/* Conversation-state fence. Explicit speaker turns come from the calling
   session (not from the avatar's jaw). Listening rates are constraints,
   not by themselves a repertoire of learned reactions. */
::class ConversationDirector public
::attribute listeningQualified get
::attribute constraints get

::method init
  expose listeningQualified constraints listenMix otherSince lastTime
  use strict arg expr,profile
  if expr["schema"]\=="performance-slam.expression-library/1" | expr["profile"]\==profile then raise syntax 88.900 array("Expression profile mismatch")
  listeningQualified=.false;constraints=.nil;listenMix=0;otherSince=.nil;lastTime=.nil
  if \expr~hasIndex("listening") then return
  l=expr["listening"]
  if \l~isA(.Directory) then return
  mins=l["minutes"]
  if mins==.nil then return
  if \mins~datatype("N") | mins<1 then return
  if l["blinksPerMinute"]==.nil then return
  if \l["blinksPerMinute"]~datatype("N") | l["blinksPerMinute"]<0 | l["blinksPerMinute"]>90 then return
  head=l["head"]
  if \head~isA(.Directory) then return
  do axis over .array~of("yaw","pitch","roll")
    a=head[axis]
    if \a~isA(.Directory) then return
    range=a["rangeP05P95Deg"];steps=a["stepP50P90DegPerFrame"]
    if \range~isA(.Array) | \steps~isA(.Array) then return
    if range~items<>2 | steps~items<>2 then return
    do x over range
      if x==.nil then return
      if \x~datatype("N") | abs(x)>180 then return
    end
    do x over steps
      if x==.nil then return
      if \x~datatype("N") | x<0 | x>180 then return
    end
    if range[1]>range[2] | steps[1]>steps[2] then return
  end
  constraints=.directory~new;constraints["minutes"]=mins;constraints["blinksPerMinute"]=l["blinksPerMinute"];constraints["head"]=head
  listeningQualified=.true
  return

::method advance
  expose listeningQualified listenMix otherSince lastTime
  use strict arg t,role
  if \t~datatype("W") | t<0 then raise syntax 88.900 array("Invalid monotonic time")
  if wordpos(role,"self other overlap silence uncertain")=0 | words(role)<>1 then raise syntax 88.900 array("Unknown turn role")
  if lastTime==.nil then dt=0
  else do
    if t<=lastTime then raise syntax 88.900 array("Non-monotonic conversation clock")
    dt=min(100,t-lastTime)
  end
  lastTime=t
  if role=="other" & listeningQualified then do
    if otherSince==.nil then otherSince=t
    if t-otherSince>=160 then listenMix=min(1,listenMix+dt/240)
  end
  else do
    otherSince=.nil;listenMix=max(0,listenMix-dt/200)
  end
  speech=(role=="self" | role=="overlap")
  r=.directory~new;r["t"]=t;r["role"]=role;r["speechEnabled"]=speech
  /* Existing listener transition energy may decay, but do not admit a
     new listening reaction while own speech or uncertain attribution. */
  r["listeningBlend"]=listenMix;r["admitNewListeningEvent"]=(role=="other" & listeningQualified & listenMix>0)
  if \speech then r["articulation"]="neutral-or-authored-reaction"
  else r["articulation"]="own-aligned-speech"
  return r
