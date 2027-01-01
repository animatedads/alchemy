/* MusicWave.cls -- samples to a WAV file and back.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                    */
::class MusicWave public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-01"
::method pack class                      -- samples to two bytes each, high byte first (quick to read back)
  use strict arg samples
  out = .mutableBuffer~new(, samples~items * 2)
  do x over samples
    if x > 1 then x = 1
    else if x < -1 then x = -1
    out~append(d2c((x * 32767)~format(, 0, 0), 2))
  end
  return out~string
::method bytes class                     -- as a WAV has them, low byte first; RIGHT given: two channels
  use strict arg left, right = .nil
  out = .mutableBuffer~new(, left~items * 4)
  do i = 1 to left~items
    x = left[i]
    if x > 1 then x = 1
    else if x < -1 then x = -1
    out~append(reverse(d2c((x * 32767)~format(, 0, 0), 2)))
    if right \== .nil then do
      x = right[i]
      if x > 1 then x = 1
      else if x < -1 then x = -1
      out~append(reverse(d2c((x * 32767)~format(, 0, 0), 2)))
    end
  end
  return out~string
::method head class                      -- the 44 bytes before COUNT samples
  use strict arg rate, channels, count
  size = count * 2 * channels
  return "RIFF" || n4(36 + size) || "WAVEfmt " || n4(16) || "0100"x || n2(channels) || n4(rate) || -
    n4(rate * 2 * channels) || n2(2 * channels) || n2(16) || "data" || n4(size)
::method save class
  use strict arg file, rate, left, right = .nil
  channels = 1
  if right \== .nil then channels = 2
  stream = .Stream~new(file)
  if stream~open("write replace") \== "READY:" then raise syntax 98.900 array("The sound file" file "cannot be written")
  stream~charOut(self~head(rate, channels, left~items) || self~bytes(left, right))
  stream~close
::method load class                      -- a directory: RATE, CHANNELS, LEFT, RIGHT (.nil when there is one)
  use strict arg file
  stream = .Stream~new(file)
  if stream~open("read") \== "READY:" then raise syntax 98.900 array("The sound file" file "cannot be read")
  bytes = stream~charIn(1, stream~chars)
  stream~close
  if bytes~left(4) \== "RIFF" | bytes~substr(13, 4) \== "fmt " then raise syntax 98.900 array("Not a WAV file made here:" file)
  out = .directory~new
  out~channels = c2d(reverse(bytes~substr(23, 2)))
  out~rate = c2d(reverse(bytes~substr(25, 4)))
  at = bytes~pos("data", 37) + 8
  n = (bytes~length - at + 1) % (2 * out~channels)
  left = .array~new(n); right = .nil
  if out~channels == 2 then right = .array~new(n)
  do n
    left~append(c2d(reverse(bytes~substr(at, 2)), 2) / 32768)
    at = at + 2
    if right \== .nil then do
      right~append(c2d(reverse(bytes~substr(at, 2)), 2) / 32768)
      at = at + 2
    end
  end
  out~left = left; out~right = right
  return out
::routine n4
  use strict arg n
  return reverse(d2c(n, 4))
::routine n2
  use strict arg n
  return reverse(d2c(n, 2))
