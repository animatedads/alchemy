/* Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2)
   Richer bounded, causal-history prosody features. Same +40ms future
   window as v0.7r1; no text, no emotion labels. */
::class SlamMotionFeatures public
::method init
  expose base voice
  use strict arg rows
  base=.SlamFeatures~new(rows);voice=base~profile
::method profile
  expose voice
  return voice
::method vector
  expose base voice
  use strict arg t
  z=base~vector(t)
  p=base~value(base~at(t-160));q=base~value(base~at(t-320));n=base~value(base~at(t+40))
  cur=base~value(base~at(t))
  /* 9: accent rise; 10: release; 11: preceding level; 12: physical
     pitch excursion relative to speaker median (not their range alone). */
  z~append(max(0,max(cur[1],n[1])-p[1]))
  z~append(max(0,p[1]-min(cur[1],n[1])))
  z~append((p[1]+q[1]+cur[1])/3)
  z~append(max(-1,min(1,z[4]*voice["pitchRangeHz"]/max(70,voice["pitchMedianHz"])*2)))
  return z
::requires "slam_model.cls"
