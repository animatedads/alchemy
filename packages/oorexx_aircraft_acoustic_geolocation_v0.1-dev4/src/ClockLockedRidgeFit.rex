/* Candidate-association ridge scorer, ooRexx 5.3.
   Training-only clock selection, independent HOLDOUT scoring.
   An observation's flight/ridge association is explicitly a hypothesis, NOT
   a verified emitter identity. There is one clock offset per receiver cell,
   one fitted source frequency per (flight,ridge) pair.
   Usage: rexx src/ClockLockedRidgeFit.rex prediction.tsv ridge.tsv
           min_recording_start_utc_s max_recording_start_utc_s step_s
           max_trajectory_gap_s
*/
numeric digits 16
parse arg predictionFile ridgeFile clockLow clockHigh clockStep maxGap
if predictionFile = '' | ridgeFile = '' | clockLow = '' | clockHigh = '' | clockStep = '' | maxGap = '' then raise syntax 88.900 array('six arguments required')
if \datatype(clockLow,'N') | \datatype(clockHigh,'N') | \datatype(clockStep,'N') | \datatype(maxGap,'N') then raise syntax 88.900 array('invalid numeric option')
if clockHigh < clockLow | clockStep <= 0 | maxGap <= 0 then raise syntax 88.900 array('invalid clock range, step or trajectory gap')
if (clockHigh-clockLow)/clockStep > 10000 then raise syntax 88.900 array('clock grid exceeds 10001 points')
sep = '09'x
pred = .stream~new(predictionFile)
if pred~open('read') <> 'READY:' then raise syntax 88.900 array('prediction file not readable')
ph = 'cell_id'||sep||'flight_id'||sep||'emission_utc_s'||sep||'heard_utc_s'||sep||'slant_m'||sep||'radial_mps'||sep||'doppler_ratio'
if pred~lines < 1 | pred~linein <> ph then raise syntax 88.900 array('prediction header mismatch')
curves = .directory~new
cellNames = .array~new
cellSeen = .directory~new
lastSample = .directory~new
count = 0
do while pred~lines > 0
  line = pred~linein
  if line == '' then iterate
  f = line~makeArray(sep)
  if f~items <> 7 then raise syntax 88.900 array('prediction row arity')
  if f[1] == '' | f[2] == '' then raise syntax 88.900 array('prediction missing cell/flight')
  do k = 3 to 7
    if \datatype(f[k],'N') then raise syntax 88.900 array('prediction nonnumeric value')
  end
  if f[7] <= 0 then raise syntax 88.900 array('nonpositive Doppler ratio')
  key = f[1]||'|'||f[2]
  if \cellSeen~hasIndex(f[1]) then do
    cellSeen[f[1]] = 1
    cellNames~append(f[1])
  end
  if \curves~hasIndex(key) then curves[key] = .array~new
  if lastSample~hasIndex(key) then if f[4] <= lastSample[key] then raise syntax 88.900 array('nonmonotonic received times for track')
  pair = .array~new(2)
  pair[1] = f[4]
  pair[2] = f[7]
  curves[key]~append(pair)
  lastSample[key] = f[4]
  count += 1
end
pred~close
if count < 4 then raise syntax 88.900 array('insufficient prediction samples')
obsInput = .stream~new(ridgeFile)
if obsInput~open('read') <> 'READY:' then raise syntax 88.900 array('ridge file not readable')
oh = 'flight_id'||sep||'ridge_id'||sep||'role'||sep||'relative_s'||sep||'frequency_hz'||sep||'sigma_hz'
if obsInput~lines < 1 | obsInput~linein <> oh then raise syntax 88.900 array('ridge header mismatch')
obs = .array~new
flightIDs = .directory~new
trackIDs = .directory~new
groupNames = .array~new
fitRows = .directory~new
holdRows = .directory~new
do while obsInput~lines > 0
  line = obsInput~linein
  if line == '' then iterate
  f = line~makeArray(sep)
  if f~items <> 6 then raise syntax 88.900 array('ridge row arity')
  if f[1] == '' | f[2] == '' then raise syntax 88.900 array('missing flight/ridge hypothesis')
  if f[3] <> 'FIT' & f[3] <> 'HOLDOUT' then raise syntax 88.900 array('ridge role FIT or HOLDOUT required')
  do k = 4 to 6
    if \datatype(f[k],'N') then raise syntax 88.900 array('ridge nonnumeric value')
  end
  if f[5] <= 0 | f[6] <= 0 then raise syntax 88.900 array('positive measured frequency and sigma required')
  group = f[1]||'|'||f[2]
  if \trackIDs~hasIndex(group) then do
    trackIDs[group] = 1
    groupNames~append(group)
    fitRows[group] = 0
    holdRows[group] = 0
  end
  flightIDs[f[1]] = 1
  if f[3] == 'FIT' then fitRows[group] = fitRows[group]+1
  else holdRows[group] = holdRows[group]+1
  obs~append(f)
end
obsInput~close
if flightIDs~items < 2 then raise syntax 88.900 array('at least two candidate flights required')
if obs~items < 6 then raise syntax 88.900 array('insufficient ridge measurements')
do i = 1 to groupNames~items
  group = groupNames[i]
  if fitRows[group] < 2 then raise syntax 88.900 array('each ridge requires at least two fit samples')
  if holdRows[group] < 1 then raise syntax 88.900 array('each ridge requires withheld samples')
end

outRows = .array~new
do ci = 1 to cellNames~items
  cell = cellNames[ci]
  bestFit = 999999999999999999
  bestHeld = 0
  bestStart = ''
  bestNFit = 0
  bestNHeld = 0
  bestGroups = 0
  trials = 0
  do tick = 0 to 10000
    t0 = clockLow + tick*clockStep
    if t0 > clockHigh+0.00000001 then leave
    trials += 1
    sums = .directory~new
    moments = .directory~new
    countFit = .directory~new
    predictedRatios = .array~new
    valid = 1
    do oi = 1 to obs~items
      f = obs[oi]
      key = cell||'|'||f[1]
      if \curves~hasIndex(key) then do
        valid = 0
        leave
      end
      ratio = interpolate(curves[key], t0+f[4], maxGap)
      if ratio <= 0 then do
        valid = 0
        leave
      end
      predictedRatios~append(ratio)
      if f[3] == 'FIT' then do
        group = f[1]||'|'||f[2]
        if \sums~hasIndex(group) then do
          sums[group] = 0
          moments[group] = 0
          countFit[group] = 0
        end
        weight = 1/(f[6]*f[6])
        sums[group] = sums[group]+weight*ratio*f[5]
        moments[group] = moments[group]+weight*ratio*ratio
        countFit[group] = countFit[group]+1
      end
    end
    if valid = 0 then iterate
    fittedFreq = .directory~new
    do gi = 1 to groupNames~items
      group = groupNames[gi]
      if \moments~hasIndex(group) then do
        valid = 0
        leave
      end
      if moments[group] <= 0 then do
        valid = 0
        leave
      end
      fittedFreq[group] = sums[group]/moments[group]
      if fittedFreq[group] <= 0 then do
        valid = 0
        leave
      end
    end
    if valid = 0 then iterate
    fitChi = 0
    holdChi = 0
    fitCount = 0
    heldCount = 0
    do oi = 1 to obs~items
      f = obs[oi]
      group = f[1]||'|'||f[2]
      prediction = fittedFreq[group]*predictedRatios[oi]
      z = (f[5]-prediction)/f[6]
      if f[3] == 'FIT' then do
        fitChi += z*z
        fitCount += 1
      end
      else do
        holdChi += z*z
        heldCount += 1
      end
    end
    if fitCount <= groupNames~items | heldCount = 0 then iterate
    meanFit = fitChi/(fitCount-groupNames~items)
    if meanFit < bestFit then do
      bestFit = meanFit
      bestHeld = holdChi/heldCount
      bestStart = t0
      bestNFit = fitCount
      bestNHeld = heldCount
      bestGroups = groupNames~items
    end
  end
  if bestStart <> '' then do
    o = .array~new(7)
    o[1] = cell; o[2] = bestStart; o[3] = bestFit; o[4] = bestHeld
    o[5] = bestNFit; o[6] = bestNHeld; o[7] = bestGroups
    outRows~append(o)
  end
end
if outRows~items = 0 then raise syntax 88.900 array('ABSTAIN: no grid candidate supported by bounded trajectories')
/* Small receiver-hypothesis count; stable insertion order and fit-only ranking. */
do i = 2 to outRows~items
  row = outRows[i]
  j = i-1
  do while j >= 1
    priorRow = outRows[j]
    if priorRow[3] <= row[3] then leave
    outRows[j+1] = outRows[j]
    j -= 1
  end
  outRows[j+1] = row
end
say 'cell_id'||sep||'best_recording_start_utc_s'||sep||'fit_reduced_chi2'||sep||'holdout_mean_chi2'||sep||'fit_count'||sep||'holdout_count'||sep||'ridge_count'
do i = 1 to outRows~items
  row = outRows[i]
  say row[1]||sep||row[2]||sep||row[3]||sep||row[4]||sep||row[5]||sep||row[6]||sep||row[7]
end
exit 0

::routine interpolate
  numeric digits 16
  use strict arg curve, receivedUtc, maxGap
  if receivedUtc < curve[1][1] | receivedUtc > curve[curve~items][1] then return -1
  do ix = 1 to curve~items
    row = curve[ix]
    if abs(receivedUtc-row[1]) < 0.00000001 then return row[2]
    if ix = 1 then iterate
    prior = curve[ix-1]
    if receivedUtc < row[1] then do
      gap = row[1]-prior[1]
      if gap > maxGap | gap <= 0 then return -1
      return prior[2]+(row[2]-prior[2])*(receivedUtc-prior[1])/gap
    end
  end
  return -1
