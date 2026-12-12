#!/usr/bin/env rexx
/* Door Audio Coupling v0.1-dev1 -- ooRexx evidence-only cross-modal probe.
   Usage: rexx DoorCoupling.rex motion.csv band_envelopes.csv result.csv [lag]
   Input motion: door_subpixel_motion_and_audio.csv schema, no source media.
   Input envelope: band,video_time_s,rms_db from ExtractEnvelopes.rex.
   No visual events are created or relabelled as sound events. */
parse arg motionFile envelopeFile outputFile lag
if lag = "" then lag = .15
numeric digits 15
call rxfuncadd "MathLoadFuncs", "rxmath", "MathLoadFuncs"
call MathLoadFuncs
if \datatype(lag, 'N') | lag < 0 | lag > 1 then do
  say 'ERROR: lag must be between 0 and 1 second'; exit 2
end
if stream(motionFile,'C','QUERY EXISTS') = '' then do
  say 'ERROR: missing motion input'; exit 2
end
if stream(envelopeFile,'C','QUERY EXISTS') = '' then do
  say 'ERROR: missing envelope input'; exit 2
end
bands = .directory~new
order = .array~new
skip = linein(envelopeFile)
do while lines(envelopeFile) > 0
  line = linein(envelopeFile)
  cells = line~makeArray(',')
  if cells~items < 3 then iterate
  band = cells[1]~strip
  if \datatype(cells[2], 'N') then iterate
  val = cells[3]~strip
  if val == '-inf' then val = -120
  if \datatype(val, 'N') then iterate
  if \bands~hasIndex(band) then do
    b = .array~new; b[1] = .array~new; b[2] = .array~new
    bands[band] = b; order~append(band)
  end
  b = bands[band]
  b[1]~append(cells[2] + 0)
  b[2]~append(val + 0)
end
call stream envelopeFile, 'C', 'CLOSE'
if order~items = 0 then do
  say 'ERROR: no audio envelope observations'; exit 2
end
/* Input rows are left as independent measurements; no imputation. */
times = .array~new
marks = .array~new
scratches = .array~new
plains = .array~new
skip = linein(motionFile)
do while lines(motionFile) > 0
  row = linein(motionFile)~makeArray(',')
  if row~items < 18 then iterate
  if row[1] <> 'B' then iterate
  if \datatype(row[2], 'N') then iterate
  t = row[2] + 0
  if t < 100 | t >= 149 then iterate
  if row[18] <> 'True' then iterate
  if \datatype(row[6], 'N') | \datatype(row[7], 'N') then iterate
  times~append(t)
  marks~append(magnitude(row[6],row[7]))
  scratches~append(optionalMagnitude(row[10],row[11]))
  plains~append(optionalMagnitude(row[14],row[15]))
end
call stream motionFile, 'C', 'CLOSE'
if times~items < 300 then do
  say 'ERROR: insufficient steady motion samples:' times~items; exit 2
end
/* Three-frame smoothing of measured displacement magnitudes; deterministic. */
marks = smooth(marks)
scratches = smooth(scratches)
plains = smooth(plains)
call stream outputFile, 'C', 'OPEN WRITE REPLACE'
call lineout outputFile, 'band,beginning_r,end_r,replicated_min_r,scratch_begin_r,scratch_end_r,plain_begin_r,plain_end_r,full_r'
best = -2; winner = ''
do k = 1 to order~items
  name = order[k]; b = bands[name]
  r1 = correlate(times,marks,b,100,116,lag,0)
  r2 = correlate(times,marks,b,133,149,lag,0)
  r3 = correlate(times,scratches,b,100,116,lag,0)
  r4 = correlate(times,scratches,b,133,149,lag,0)
  r5 = correlate(times,plains,b,100,116,lag,0)
  r6 = correlate(times,plains,b,133,149,lag,0)
  rf = correlate(times,marks,b,100,149,lag,0)
  score = min(r1,r2)
  call lineout outputFile, name||','||r1||','||r2||','||score||','||r3||','||r4||','||r5||','||r6||','||rf
  if score > best then do; best = score; winner = name; end
end
call stream outputFile, 'C', 'CLOSE'
/* Deterministic max-over-bands time-shift null; no pseudo-random magic. */
surrogates = 96
ge = 0
do trial = 1 to surrogates
  shift1 = (1 + ((trial * 53) // 179) / 30)
  shift2 = (1 + ((trial * 97) // 179) / 30)
  if trial // 2 = 0 then shift1 = -shift1
  if trial // 3 = 0 then shift2 = -shift2
  nullbest = -2
  do k = 1 to order~items
    b = bands[order[k]]
    a = correlate(times,marks,b,100,116,lag,shift1)
    z = correlate(times,marks,b,133,149,lag,shift2)
    nullbest = max(nullbest,min(a,z))
  end
  if nullbest >= best then ge = ge + 1
end
p = (ge+1)/(surrogates+1)
say 'Door Audio Coupling v0.1-dev1 | steady 100..149 s | lag='lag
say 'Input samples:' times~items '| bands:' order~items
say 'Best replicated band:' winner '| min Pearson r:' best
say 'Shift surrogate max-band p:' p '(96 deterministic shifted controls)'
say 'Result CSV:' outputFile
say 'EXPLORATORY ONLY. Audio envelope not direct high-frequency door vibration.'
exit 0

::routine optionalMagnitude
  use strict arg x, y
  if \datatype(x,'N') | \datatype(y,'N') then return -999
  return magnitude(x,y)
::routine magnitude
  use strict arg x, y
  a = min(2,max(-2,x+0)); b = min(2,max(-2,y+0))
  return RxCalcSqrt(a*a+b*b)  /* ooRexx fractional exponent requires power routine? */
::routine smooth
  use strict arg v
  s = .array~new
  do i = 1 to v~items
    sm = 0; cnt = 0
    do j = max(1,i-1) to min(v~items,i+1)
      if v[j] = -999 then iterate
      sm = sm + v[j]; cnt = cnt + 1
    end
    if cnt = 0 then s~append(-999)
    else s~append(sm/cnt)
  end
  return s
::routine correlate
  use strict arg ts, motion, band, lo, hi, lag, shift
  at = band[1]; av = band[2]
  count = at~items
  if count < 2 then return 0
  start = at[1]; interval = at[2]-at[1]
  if interval <= 0 then return 0
  n = 0; sx = 0; sy = 0; sxx = 0; syy = 0; sxy = 0
  do i = 1 to ts~items
    if ts[i] < lo | ts[i] >= hi then iterate
    x = motion[i]
    if x = -999 then iterate
    /* audio at video t-lag, since the motion follows music */
    target = ts[i] - lag - shift
    ix = trunc((target-start)/interval+1.5)
    if ix < 1 | ix > count then iterate
    y = av[ix]
    n = n + 1; sx = sx+x; sy=sy+y
    sxx=sxx+x*x; syy=syy+y*y; sxy=sxy+x*y
  end
  if n < 50 then return 0
  denx = n*sxx-sx*sx; deny = n*syy-sy*sy
  if denx < 0.00000001 | deny < 0.00000001 then return 0
  return (n*sxy-sx*sy) / RxCalcSqrt(denx*deny)
