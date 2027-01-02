/* MusicRecorder.cls -- writes down what a player would hear.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                      */
/* Stands where a GameSound stands and writes down what a player would hear: for tests, for a composer
   who wants to listen to a game that is not there.  NOW is set by whoever calls.                     */
::class MusicRecorder public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2027-01-02"
::attribute now unguarded
::attribute takes get                    -- "at name volume pan until"
::method init
  expose now takes files
  now = 0; takes = .array~new; files = .directory~new
::method add
  expose files
  use strict arg name, file, kind = "EFFECT"
  if \SysFileExists(file) then raise syntax 93.900 array("There is no sound file" file)
  files[name~upper] = file
::method play
  expose now takes files
  use strict arg name, volume = 1, pan = 0
  if \files~hasIndex(name~upper) then raise syntax 93.900 array("The game has added no sound" name)
  takes~append(.array~of(now, name~upper, volume, pan, 1E9))
::method stop
  expose now takes
  use strict arg name
  do take over takes
    if take[2] == name~upper then if take[5] > now then take[5] = now
  end
::method save                            -- answers the highest sample there was; DESK: a MusicDesk for the whole, or none
  expose takes files
  use strict arg file, seconds, desk = .nil
  kernel = .MusicKernel~current
  rate = .MusicWave~load(files[takes[1][2]])~rate
  total = (seconds * rate) % 1
  left = kernel~tape(total); right = kernel~tape(total)
  kept = .directory~new
  do take over takes
    if \kept~hasIndex(take[2]) then kept[take[2]] = .MusicWave~load(files[take[2]])
    w = kept[take[2]]
    begin = (take[1] * rate) % 1
    count = min(w~left~items, total - begin)
    fade = 0
    if take[5] < 1E9 then do               -- cut off: thirty thousandths of a second to nothing
      fade = (rate * 0.03) % 1
      count = min(count, max(0, ((take[5] - take[1]) * rate) % 1 + fade))
      fade = min(fade, count)
    end
    if count <= 0 then iterate
    do side over .array~of(1, 2)
      from = w~left; to = left; g = take[3] * min(1, 1 - take[4])
      if side == 2 then do
        if w~right \== .nil then from = w~right
        to = right; g = take[3] * min(1, 1 + take[4])
      end
      mark = kernel~mark
      if fade > 0 then do
        from = kernel~copy(from, 1)
        kernel~line(from, count - fade, fade, 1, -1 / fade)
      end
      kernel~mix(to, from, begin, 0, count, g)
      kernel~sweep(mark)
    end
  end
  if desk \== .nil then desk~master(left, right)
  .MusicWave~save(file, rate, left, right)
  return max(kernel~top(left), kernel~top(right))

::requires "MusicWave.cls"
::requires "MusicDesk.cls"
