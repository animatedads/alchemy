/* mixpack.rex FROM TO [RATE] [CHANNELS] -- a pack of layers mixed down: one file for each two bars.
   For where two sounds started together are not sure to stay together, where voices are few, and for a phone.
   What is lost: drums and bass no longer come up with the energy.  RATE: that of FROM, or a half or a quarter.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                     */
parse arg from to rate channels
if to == "" then do
  say "usage: rexx mixpack.rex FROM TO [RATE] [CHANNELS 1]"
  exit 2
end
if channels == "" then channels = 1
pack = .MusicPack~new(from)
call SysMkDir to
in = .Stream~new(from"/pack.txt")
lines = .array~new
do line over in~arrayIn
  if line~word(1) == "layer" then iterate
  if line~word(1) == "sting" then call store .array~of(from"/"line~word(3)), to"/"line~word(3), rate, channels
  lines~append(line)
end
in~close
do mood over pack~moods~subWords
  do segment = 1 to pack~segments(mood)
    do variant = 1 to 3                  -- the tune, its answer, and none
      files = .array~new
      do layer over .array~of("DRUMS", "BASS", "CHORDS", "TUNE")
        v = 1
        if layer == "TUNE" then v = variant
        file = pack~file(mood, layer, v, segment)
        if file \== "" then files~append(from"/"file)
      end
      if files~items == 0 then iterate
      name = mood"_ALL_"variant"_"segment".wav"
      call store files, to"/"name, rate, channels
      lines~append("layer" mood "ALL" variant segment name)
    end
  end
  say mood "is mixed"
end
out = .Stream~new(to"/pack.txt")
if out~open("write replace") \== "READY:" then raise syntax 98.900 array("The pack" to "cannot be written")
out~arrayOut(lines)
out~close
exit 0

::routine store
  use strict arg files, file, rate, channels
  sum = .nil
  do name over files
    w = .MusicWave~load(name)
    if sum == .nil then sum = w
    else do
      n = min(w~left~items, sum~left~items)
      a = sum~left; b = w~left
      do i = 1 to n
        a[i] = a[i] + b[i]
      end
      if w~right \== .nil then do
        a = sum~right; b = w~right
        do i = 1 to n
          a[i] = a[i] + b[i]
        end
      end
    end
  end
  left = sum~left; right = sum~right
  if channels == 1 then if right \== .nil then do
    do i = 1 to left~items
      left[i] = (left[i] + right[i]) * 0.5
    end
    right = .nil
  end
  now = sum~rate
  if rate == "" then rate = now
  do while now > rate
    if now % 2 < rate then raise syntax 93.900 array("The rate is" sum~rate "or a half or a quarter of it, not" rate)
    left = half(left)
    if right \== .nil then right = half(right)
    now = now % 2
  end
  .MusicRenderer~scaled(.array~of(left, right), 0.8)     -- (bent over at the top, never cut)
  .MusicWave~save(file, now, left, right)
::routine half                           -- every second sample, after what would fold back is taken out (eleven taps)
  use strict arg a
  n = a~items
  out = .array~new(n % 2)
  do i = 1 to n - 1 by 2
    if i < 6 | i > n - 5 then out~append(a[i] * 0.5 + a[i + 1] * 0.5)
    else out~append(0.5 * a[i] + 0.3032 * (a[i - 1] + a[i + 1]) - 0.0626 * (a[i - 3] + a[i + 3]) + 0.0094 * (a[i - 5] + a[i + 5]))
  end
  return out
::requires "GameMusic.cls"
::requires "MusicRenderer.cls"
