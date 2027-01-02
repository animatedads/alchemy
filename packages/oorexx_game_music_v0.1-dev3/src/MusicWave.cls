/* MusicWave.cls -- samples to a WAV file and back.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                    */
::class MusicWave public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2027-01-02"
::method bytes class                     -- as a WAV has them, low byte first; RIGHT given: two channels
  use strict arg left, right = .nil
  return .MusicKernel~current~toWav(self~taped(left), self~taped(right))
::method taped class private             -- an array of numbers will do too
  use strict arg a
  if a == .nil then return .nil
  if a~isA(.Array) then return .MusicKernel~current~tapeOf(a)
  return a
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
  size = c2d(reverse(bytes~substr(at - 4, 4)))
  bytes = bytes~substr(at, min(size, bytes~length - at + 1))
  kernel = .MusicKernel~current
  out~left = kernel~fromWav(bytes, out~channels, 0); out~right = .nil
  if out~channels == 2 then out~right = kernel~fromWav(bytes, 2, 1)
  return out
::requires "MusicKernel.cls"
::routine n4
  use strict arg n
  return reverse(d2c(n, 4))
::routine n2
  use strict arg n
  return reverse(d2c(n, 2))
