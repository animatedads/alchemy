/* Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2)
   Range calibration layer. Acoustic emphasis controls movement intensity;
   direction is a bounded authored policy, not inferred emotional truth.
   The profile is separate from the held-out-validated ridge fit. */
::class SlamMotionWeights public
::method init
  expose profile
  use strict arg profile
  if profile["schema"]\=="performance-slam.gain-profile/1" then raise syntax 88.900 array("Unknown gain profile")
  do name over .array~of("jawGain","jawCap","puckerGain","puckerCap","lipLowerGain","lipLowerCap","browInnerGain","browOuterGain","browInnerSupport","browOuterSupport","browDownSupport","squintSupport","wideSupport","mouthCornerGain","headGain")
    if \profile~hasIndex(name) then raise syntax 88.900 array("Missing motion gain" name)
    x=profile[name]
    if \x~datatype("N") | x<0 | x>8 then raise syntax 88.900 array("Invalid motion gain" name)
  end
  if profile["jawCap"]>.45 | profile["puckerCap"]>.40 | profile["lipLowerCap"]>.15 then raise syntax 88.900 array("Unsafe rig cap")
::method articulate
  expose profile
  use strict arg v
  /* Multiplicative gains preserve phoneme zeros/closures. Never add a
     jaw or round shape to closed-mouth consonants or silence. */
  if v~hasIndex("jawOpen") then v["jawOpen"]=min(profile["jawCap"],v["jawOpen"]*profile["jawGain"])
  if v~hasIndex("mouthPucker") then v["mouthPucker"]=min(profile["puckerCap"],v["mouthPucker"]*profile["puckerGain"])
  do name over .array~of("mouthLowerDown_L","mouthLowerDown_R")
    if v~hasIndex(name) then v[name]=min(profile["lipLowerCap"],v[name]*profile["lipLowerGain"])
  end
  return v
::method delta
  expose profile
  use strict arg name,d,z,accent,activity
  /* Pre-smoothed support: two time scales, held accents and local rise.
     Do not copy source resting squint or add a smile from loudness. */
  lift=min(1,max(0,.55*z[9]+.25*max(0,z[6])+.35*max(0,z[12])))*activity
  fall=min(1,max(0,.65*z[10]+.35*max(0,-z[6])))*activity*(1-.7*accent)
  select
    when name=="browInnerUp" then d=max(-.05,min(.60,d*profile["browInnerGain"]+profile["browInnerSupport"]*lift))
    when name=="browOuterUp_L" | name=="browOuterUp_R" then d=max(-.04,min(.28,d*profile["browOuterGain"]+profile["browOuterSupport"]*lift))
    when name=="browDown_L" | name=="browDown_R" then d=max(-.05,min(.18,d*2+profile["browDownSupport"]*fall*(1-.55*lift)))
    when name=="eyeSquint_L" | name=="eyeSquint_R" then d=max(-.065,min(.20,d*2+profile["squintSupport"]*fall))
    when name=="eyeWide_L" | name=="eyeWide_R" then d=max(-.03,min(.14,d*2+profile["wideSupport"]*accent*lift))
    when name~left(5)=="mouth" then d=max(-.18,min(.18,d*profile["mouthCornerGain"]))
    when name~left(4)=="head" then d=max(-.24,min(.24,d*profile["headGain"]))
    otherwise d=max(-.25,min(.35,d*1.6))
  end
  return d
