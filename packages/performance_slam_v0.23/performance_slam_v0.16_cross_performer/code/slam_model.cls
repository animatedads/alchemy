/* Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2)
   Small deterministic audio-to-expression learner. Eight-dimensional
   ridge model with per-utterance robust voice normalisation. No emotion
   labels, transcription or LLM in the motion decision path. */
::class SlamFeatures public
::method init
  expose rows lo hi pitchMid pitchRange
  use strict arg rows
  levels=.array~new; pitches=.array~new
  do row over rows
    levels~append(row["rms"])
    if row["f0"]\==.nil then if row["f0"]>0 then pitches~append(row["f0"])
  end
  levels~sortWith(.NumberOrder~new); pitches~sortWith(.NumberOrder~new)
  lo=self~quantile(levels,.1); hi=max(lo+.000001,self~quantile(levels,.9))
  pitchMid=180; pitchRange=60
  if pitches~items>0 then do
    pitchMid=self~quantile(pitches,.5)
    pitchRange=max(20,self~quantile(pitches,.9)-self~quantile(pitches,.1))
  end
::method quantile
  use strict arg a,p
  i=1+(a~items-1)*p; j=trunc(i); k=min(a~items,j+1)
  return a[j]+(i-j)*(a[k]-a[j])
::method at
  expose rows
  use strict arg t
  /* Binary search on timestamps; nearest measured frame. */
  a=1; b=rows~items
  do while b-a>1
    mid=(a+b)%2
    if rows[mid]["t"]<=t then a=mid
    else b=mid
  end
  if abs(rows[b]["t"]-t)<abs(rows[a]["t"]-t) then return rows[b]
  return rows[a]
::method value
  expose lo hi pitchMid pitchRange
  use strict arg row
  level=max(0,min(1,(row["rms"]-lo)/(hi-lo)))
  voiced=0; pitch=0
  if row["f0"]\==.nil then if row["f0"]>0 then do
    voiced=1
    pitch=max(-1,min(1,(row["f0"]-pitchMid)/pitchRange))
  end
  return .array~of(level,voiced,pitch)
::method vector
  use strict arg t
  a=self~value(self~at(t-80)); b=self~value(self~at(t)); c=self~value(self~at(t+40))
  slope=0
  if a[2] & c[2] then slope=c[3]-a[3]
  return .array~of(1,b[1],b[2],b[3],c[1]-a[1],slope,(a[1]+b[1]+c[1])/3,(a[2]+b[2]+c[2])/3)
::method profile
  expose lo hi pitchMid pitchRange
  p=.directory~new
  p["rmsP10"]=lo; p["rmsP90"]=hi; p["pitchMedianHz"]=pitchMid; p["pitchRangeHz"]=pitchRange
  return p

::class SlamRidge public
::method fit class
  use strict arg x,y,indices,lambda=.75
  n=x[1]~items; m=y[1]~items
  /* Normal equations, all matrix loops ooRexx. Intercept unpenalised. */
  aug=.array~new
  do j=1 to n
    rr=.array~new
    do k=1 to n+m
      rr~append(0)
    end
    if j>1 then rr[j]=lambda
    aug~append(rr)
  end
  do i over indices
    a=x[i]; b=y[i]
    do j=1 to n
      do k=1 to n
        aug[j][k]+=a[j]*a[k]
      end
      do k=1 to m
        aug[j][n+k]+=a[j]*b[k]
      end
    end
  end
  do j=1 to n
    best=j
    do i=j+1 to n
      if abs(aug[i][j])>abs(aug[best][j]) then best=i
    end
    if abs(aug[best][j])<.000000001 then raise syntax 88.900 array("Singular ridge matrix")
    rr=aug[j]; aug[j]=aug[best]; aug[best]=rr
    d=aug[j][j]
    do k=j to n+m
      aug[j][k]=aug[j][k]/d
    end
    do i=1 to n
      if i=j then iterate
      d=aug[i][j]
      do k=j to n+m
        aug[i][k]-=d*aug[j][k]
      end
    end
  end
  coefficients=.array~new
  do k=1 to m
    rr=.array~new
    do j=1 to n
      rr~append(aug[j][n+k])
    end
    coefficients~append(rr)
  end
  return coefficients
::method predict class
  use strict arg coefficients,x
  y=.array~new
  do c over coefficients
    q=0
    do j=1 to x~items
      q+=c[j]*x[j]
    end
    y~append(q)
  end
  return y

::class NumberOrder
::method compare
  use strict arg a,b
  return sign(a-b)
