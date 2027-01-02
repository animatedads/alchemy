/* mixpack.rex FROM TO [RATE] [CHANNELS] [DESK] -- a pack of layers mixed down: one file for each two bars.
   For where two sounds started together are not sure to stay together, where voices are few, and for a phone.
   What is lost: drums and bass no longer come up with the energy.  RATE: that of FROM, or a half or a quarter.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                                     */
parse arg from to rate channels manner
if to == "" then do
  say "usage: rexx mixpack.rex FROM TO [RATE] [CHANNELS 1] [DESK]"
  exit 2
end
if channels == "" then channels = 1
pack = .MusicPack~new(from)
if manner == "" then manner = .MusicDesk~forStyle(pack~style)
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
  desk = .MusicDesk~new(pack~rate, manner)       -- one for the mood: it sets itself by the fullest part and stays so
  parts = .array~new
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
      parts~append(.array~of(files, mood"_ALL_"variant"_"segment".wav", "layer" mood "ALL" variant segment))
    end
  end
  do part over parts
    call store part[1], to"/"part[2], rate, channels, desk, 0.7 + 0.35 * pack~mood(mood)~energy
    lines~append(part[3] part[2])
  end
  say mood "is mixed"
end
out = .Stream~new(to"/pack.txt")
if out~open("write replace") \== "READY:" then raise syntax 98.900 array("The pack" to "cannot be written")
out~arrayOut(lines)
out~close
exit 0

::routine store
  use strict arg files, file, rate, channels, desk = .nil, level = 1
  kernel = .MusicKernel~current
  mark = kernel~mark
  sum = .nil
  do name over files
    w = .MusicWave~load(name)
    if sum == .nil then sum = w
    else do
      n = min(w~left~items, sum~left~items)
      kernel~mix(sum~left, w~left, 0, 0, n, 1)
      if w~right \== .nil then kernel~mix(sum~right, w~right, 0, 0, n, 1)
    end
  end
  left = sum~left; right = sum~right; now = sum~rate
  if desk \== .nil then desk~master(left, right, 0.8, level)
  if channels == 1 then if right \== .nil then do
    kernel~mix(left, right, 0, 0, left~items, 1)
    right = .nil
    left = kernel~copy(left, 0.5)
  end
  if rate == "" then rate = now
  do while now > rate
    if now % 2 < rate then raise syntax 93.900 array("The rate is" sum~rate "or a half or a quarter of it, not" rate)
    left = kernel~halve(left)
    if right \== .nil then right = kernel~halve(right)
    now = now % 2
  end
  .MusicWave~save(file, now, left, right)
  kernel~sweep(mark)
::requires "GameMusic.cls"
::requires "MusicRenderer.cls"
::requires "MusicDesk.cls"
