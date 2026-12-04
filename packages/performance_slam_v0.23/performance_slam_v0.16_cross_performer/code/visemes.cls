/* Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2)
   English CMU/ARPAbet phonemes -> conservative Face Cap articulation.
   Piecewise semantic groups; reference-informed limits (v0.7r1).
   Neutral Face Cap lips already meet. mouthClose is NOT a binary closed-mouth switch. */
::class SlamVisemes public
::method shape class
  use strict arg phone
  w=.directory~new
  select
    when wordpos(phone,"pau sil sp h#")>0 then nop
    when wordpos(phone,"p b m em")>0 then do
      w["mouthClose"]=.008; w["mouthPress_L"]=.032; w["mouthPress_R"]=.025
    end
    when wordpos(phone,"f v")>0 then do
      w["jawOpen"]=.025; w["mouthRollLower"]=.040; w["mouthUpperUp_L"]=.025; w["mouthUpperUp_R"]=.025
    end
    when wordpos(phone,"aa ah")>0 then do
      w["jawOpen"]=.22; w["mouthLowerDown_L"]=.075; w["mouthLowerDown_R"]=.085
    end
    when wordpos(phone,"ae eh ey ay")>0 then do
      w["jawOpen"]=.15; w["mouthStretch_L"]=.013; w["mouthStretch_R"]=.018
    end
    when wordpos(phone,"iy ih y")>0 then do
      w["jawOpen"]=.055; w["mouthStretch_L"]=.018; w["mouthStretch_R"]=.024
    end
    when wordpos(phone,"uw uh w")>0 then do
      w["jawOpen"]=.045; w["mouthPucker"]=.13; w["mouthFunnel"]=.042
    end
    when wordpos(phone,"ao ow aw oy")>0 then do
      w["jawOpen"]=.135; w["mouthFunnel"]=.075; w["mouthPucker"]=.055
    end
    when wordpos(phone,"ax axr er r")>0 then do
      w["jawOpen"]=.075; w["mouthPucker"]=.035; w["mouthFunnel"]=.025
    end
    when wordpos(phone,"ch jh sh zh")>0 then do
      w["jawOpen"]=.05; w["mouthPucker"]=.055; w["mouthFunnel"]=.035
    end
    when wordpos(phone,"s z")>0 then do
      w["jawOpen"]=.025; w["mouthStretch_L"]=.008; w["mouthStretch_R"]=.012
    end
    when wordpos(phone,"th dh")>0 then do
      w["jawOpen"]=.05; w["mouthLowerDown_L"]=.04; w["mouthLowerDown_R"]=.045
    end
    when wordpos(phone,"t d n l dx el en nx")>0 then do
      w["jawOpen"]=.045; w["mouthStretch_L"]=.004; w["mouthStretch_R"]=.006
    end
    when wordpos(phone,"k g ng hh")>0 then w["jawOpen"]=.075
    otherwise raise syntax 88.900 array("Unsupported phoneme:" phone)
  end
  return w
::method get class
  use strict arg w,k
  if w~hasIndex(k) then return w[k]
  return 0
::method closure class
  use strict arg p
  return wordpos(p,"p b m em")>0
::method pause class
  use strict arg p
  return wordpos(p,"pau sil sp h#")>0
::method inside class
  use strict arg phone,fraction
  a=self~shape(phone); dest=""
  select
    when phone=="ay" | phone=="ey" | phone=="oy" then dest="iy"
    when phone=="aw" then dest="uw"
    when phone=="ow" then dest="uw"
    otherwise nop
  end
  if dest=="" then return a
  return self~blend(a,self~shape(dest),max(0,min(1,(fraction-.35)/.65)))
::method blend class
  use strict arg a,b,t
  w=.directory~new
  keys=.set~new
  do k over a~allIndexes
    keys~put(k)
  end
  do k over b~allIndexes
    keys~put(k)
  end
  do k over keys
    w[k]=self~get(a,k)*(1-t)+self~get(b,k)*t
  end
  return w
::method at class
  use strict arg segments,index,t
  s=segments[index]; duration=max(1,s["end"]-s["start"])
  shape=self~inside(s["phone"],max(0,min(1,(t-s["start"])/duration)))
  /* Smooth 36ms either side; preserve at least a third of each phone. */
  if index>1 then do
    width=min(36,duration/3,(segments[index-1]["end"]-segments[index-1]["start"])/3)
    if width>0 & t-s["start"]<width then return self~blend(self~inside(segments[index-1]["phone"],1),shape,self~ease(.5+.5*max(0,t-s["start"])/width))
  end
  if index<segments~items then do
    width=min(36,duration/3,(segments[index+1]["end"]-segments[index+1]["start"])/3)
    if width>0 & s["end"]-t<width then return self~blend(shape,self~inside(segments[index+1]["phone"],0),self~ease(.5-.5*max(0,s["end"]-t)/width))
  end
  return shape

::method ease class
  use strict arg t
  return t*t*(3-2*t)
