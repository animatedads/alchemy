/* MusicKernel.cls -- every loop that touches every sample, twice: in C through the ooRexx Foreign Runtime, and here.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.

     k = .MusicKernel~current                              -- the native one where it can be had, else ooRexx's own
     .MusicKernel~use("REXX")                              -- or "NATIVE", or "BEST" again; also by MUSIC_KERNEL in the environment
     tape = k~tape(44100)                                  -- a second of silence
   A TAPE is a row of samples.  Here it is an array, there a buffer of binary64 in the Foreign Runtime; both answer
   ITEMS and [].  The rest of the library only hands tapes to the kernel and never looks into them.
   Both do the same sums in the same order.  Nine decimal digits and binary64 part in the last places: the test
   (tests/kerneltest.rex) asks that they be one sound.
   WHY_NOT says why the native one could not be had.                                                        */
::class MusicKernel public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-02"
::attribute whyNot class get
::method init class
  expose current whyNot
  current = .nil; whyNot = ""
::method current class
  expose current
  if current == .nil then do
    wish = value("MUSIC_KERNEL", , "ENVIRONMENT")~upper
    if wish == "" then wish = "BEST"
    self~use(wish)
  end
  return current
::method use class
  expose current whyNot
  use strict arg which
  if wordPos(which~upper, "REXX NATIVE BEST") == 0 then raise syntax 93.900 array("The kernel is REXX, NATIVE or BEST, not" which)
  if which~upper \== "REXX" then do
    native = loadNative()
    if native~isA(.String) then do
      whyNot = native
      if which~upper == "NATIVE" then raise syntax 98.900 array("The native music kernel cannot be had:" native)
    end
    else do
      current = native
      return current
    end
  end
  current = .MusicKernelRexx~new
  return current
::method sine class                      -- one turn in 4096 steps
  expose table
  if \var("TABLE") then do
    table = .array~new(4096)
    do i = 0 to 4095
      table[i + 1] = rxCalcSin(i * 360 / 4096, 9, "D")
    end
  end
  return table

::routine loadNative                     -- the kernel, or a string that says why not
  signal on syntax
  parse source . . me
  here = .File~new(.context~package~name)~absoluteFile~parentFile~parentFile
  bridge = here~absolutePath || .File~separator || "native" || .File~separator || "musickernel.bridge.json"
  if \SysFileExists(bridge) then return "there is no" bridge
  package = .context~package~loadPackage("foreign.cls")
  foreign = package~findClass("foreign")
  if foreign~runtimeInfo~maxArity \= 0 then return "the Foreign Runtime here has no libffi"
  library = foreign~load(bridge)
  if library~invoke("mk_version") \= 1 then return "the library is of another version"
  return .MusicKernelNative~new(foreign, library)
syntax:
  why = condition("O")
  text = why~errorText
  if why~hasIndex("MESSAGE") then if why~message \== .nil then text = why~message
  return text

/*----------------------------------------------------------------------------*/
::class MusicKernelRexx public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-02"
::constant NAME "REXX"
::method init
  expose sine
  sine = .MusicKernel~sine
::method mark                            -- what is made from here on may be swept away: here the collector does it
  return 0
::method sweep
  use strict arg mark
::method tape
  use strict arg n
  out = .array~new(n)
  do i = 1 to n
    out[i] = 0
  end
  return out
::method tapeOf                          -- of an array of numbers
  use strict arg a
  return a~copy
::method poke
  use strict arg a, i, v
  a[i] = v
::method noise                           -- -1 to 1, from the two seeds
  use strict arg n, one, two
  out = .array~new(n)
  do i = 1 to n
    one = one * 171 // 30269
    two = two * 172 // 30307
    out[i] = (one / 30269 + two / 30307) // 1 * 2 - 1
  end
  return out
::method ring
  use strict arg out, from, last, c1, c2, y1, y2
  do i = from to last
    out[i] = out[i] + y1
    y = c1 * y1 - c2 * y2
    y2 = y1; y1 = y
  end
::method copy
  use strict arg in, g
  n = in~items
  out = .array~new(n)
  do i = 1 to n
    out[i] = in[i] * g
  end
  return out
::method resonate
  use strict arg in, out, b, a1, a2
  x1 = 0; x2 = 0; y1 = 0; y2 = 0
  do i = 1 to in~items
    x = in[i]
    y = b * (x - x2) + a1 * y1 - a2 * y2
    x2 = x1; x1 = x; y2 = y1; y1 = y
    out[i] = out[i] + y
  end
::method highPass
  use strict arg a, keep
  x1 = 0; y = 0
  do i = 1 to a~items
    x = a[i]
    y = keep * (y + x - x1)
    x1 = x
    a[i] = y
  end
::method lowPass
  use strict arg a, keep
  give = 1 - keep
  y = 0
  do i = 1 to a~items
    y = give * a[i] + keep * y
    a[i] = y
  end
::method add                             -- the first M of IN, fading by the POWER of what is left
  use strict arg out, in, m, g, power
  do i = 1 to m
    out[i] = out[i] + in[i] * g * (1 - i / m) ** power
  end
::method addDying
  use strict arg out, in, m, g, keep
  do i = 1 to m
    out[i] = out[i] + in[i] * g
    g = g * keep
  end
::method ramp
  use strict arg out, count, slope
  do i = 1 to count
    out[i] = out[i] * i * slope
  end
::method rise
  use strict arg out, count, rise
  do i = 1 to count
    u = i / rise
    out[i] = out[i] * u * u * (3 - 2 * u)
  end
::method letGo
  use strict arg a, from, keep
  n = a~items
  g = 1
  do i = from to n
    a[i] = a[i] * g
    g = g * keep
  end
  do i = max(1, n - 200) to n
    a[i] = a[i] * (n - i) / 200
  end
::method loudest                         -- the strongest sum of squares over SIZE samples
  use strict arg a, size
  best = 0; sum = 0; i = 0
  do x over a
    i = i + 1
    sum = sum + x * x
    if i == size then do
      if sum > best then best = sum
      sum = 0; i = 0
    end
  end
  if best == 0 then best = sum
  return best
::method top
  use strict arg a
  t = 0
  do x over a
    if abs(x) > t then t = abs(x)
  end
  return t
::method strung
  use strict arg n, line, b, s, a
  whole = line~items
  out = .array~new(n)
  y = 0; z = 0; before = 0; p = 1
  do i = 1 to n
    x = line[p]
    y = b * x + s * y
    z = a * (y - z) + before
    before = y
    line[p] = z
    p = p + 1
    if p > whole then p = 1
    out[i] = x
  end
  return out
::method tremolo
  expose sine
  use strict arg out, turn
  phase = 0
  do i = 1 to out~items
    phase = phase + turn
    if phase >= 4096 then phase = phase - 4096
    out[i] = out[i] * (0.8 + 0.2 * sine[phase % 1 + 1])
  end
::method section
  expose sine
  use strict arg out, one, behind, deep, turn, phase
  do i = (behind + deep) % 1 + 2 to one~items
    phase = phase + turn
    if phase >= 4096 then phase = phase - 4096
    at = i - behind - deep * sine[phase % 1 + 1]
    j = at % 1
    part = at - j
    out[i] = out[i] + one[j] + (one[j + 1] - one[j]) * part
  end
::method bow
  expose sine
  use strict arg out, hiss, from, ph, wob, base, wobStep, h, up, late, deep, slip, ripple
  hisses = hiss~items
  stick = 1 - slip
  jitter = 0
  do i = from to out~items
    age = i - from
    wob = wob + wobStep
    if wob >= 4096 then wob = wob - 4096
    jitter = jitter * 0.9994 + hiss[h] * 0.00006
    h = h + 1
    if h > hisses then h = 1
    bend = jitter
    if age > late then bend = bend + deep * sine[wob % 1 + 1] * min(1, (age - late) / late)
    ph = ph + base * (1 + bend)
    if ph >= 1 then ph = ph - 1
    if ph < stick then do                -- dragged: the force on the bridge grows, with the bow's own ripple
      u = ph / stick
      y = 2 * u - 1 + 0.09 * sine[(ph * ripple) % 1 // 4096 + 1] * (1 - u)
      y = y + hiss[h] * 0.03
    end
    else do                              -- let slip: it falls back
      u = (ph - stick) / slip
      y = 1 - 2 * u * u * (3 - 2 * u) + hiss[h] * 0.10
    end
    if age < up then do
      u = age / up
      y = y * u + hiss[h] * 0.25 * u * (1 - u)        -- the scrape before it takes hold
    end
    out[i] = out[i] + y
  end
::method brass
  expose sine
  use strict arg n, hiss, full, stepUp, wobStep, wob, up, settle, end, late, fade
  hisses = hiss~items
  out = .array~new(n)
  ph = 0; y = 0; drift = 0; h = 1
  do i = 1 to n
    if i < up then press = i / up
    else if i < up + settle then press = 1 - 0.14 * (i - up) / settle           -- it speaks, then settles
    else press = 0.86
    if i > end then press = press * max(0, 1 - (i - end) / fade)
    drift = drift * 0.999 + hiss[h] * 0.00006
    h = h + 1
    if h > hisses then h = 1
    step = stepUp * (1 + drift)
    if i < up then step = step * (1 - 0.018 * (1 - press))                      -- the lip comes up to the note
    if i > late then do
      wob = wob + wobStep
      if wob >= 4096 then wob = wob - 4096
      step = step * (1 + 0.0022 * sine[wob % 1 + 1])
    end
    ph = ph + step
    if ph >= 4096 then ph = ph - 4096
    steep = full * press * 651.9          -- radians as steps of the table
    do 3
      at = ph + steep * y
      if at < 0 then at = at + 4096
      if at >= 4096 then at = at - 4096
      y = 0.35 * y + 0.65 * sine[at % 1 + 1]
    end
    out[i] = (y + hiss[h] * 0.012) * press
  end
  return out
::method reed
  expose sine
  use strict arg n, hiss, long, breath, up, wobStep, live
  hisses = hiss~items
  size = long % 1 + 3
  tube = self~tape(size)
  out = .array~new(n)
  wob = 0; q = 1; before = 0; level = 0; h = 1
  do i = 1 to n
    if level < 1 then level = level + up
    wob = wob + wobStep
    if wob >= 4096 then wob = wob - 4096
    blow = breath * level * (1 + 0.05 * hiss[h] + 0.012 * live * sine[wob % 1 + 1])
    h = h + 1
    if h > hisses then h = 1
    at = q - long
    if at < 1 then at = at + size
    j = at % 1; part = at - j; k = j + 1
    if k > size then k = 1
    x = tube[j] + (tube[k] - tube[j]) * part
    back = -0.475 * (x + before)
    before = x
    over = back - blow
    reed = 0.7 - 0.3 * over
    if reed > 1 then reed = 1
    else if reed < -1 then reed = -1
    v = blow + over * reed
    tube[q] = v
    q = q + 1
    if q > size then q = 1
    out[i] = v
  end
  return out
::method uneven
  use strict arg out, g
  do i = 1 to out~items
    out[i] = out[i] + g * out[i] * out[i]
  end
::method flute
  expose sine
  use strict arg n, hiss, step, wobStep, up, late, swing, a1, a2, gain, b1
  hisses = hiss~items
  out = .array~new(n)
  ph = 0; wob = 0; drift = 0; h = 1
  y1 = 0; y2 = 0; z1 = 0; z2 = 0
  do i = 1 to n
    blow = 1
    if i < up then blow = i / up
    drift = drift * 0.9993 + hiss[h] * 0.00005
    shake = 0
    if i > late then do
      wob = wob + wobStep
      if wob >= 4096 then wob = wob - 4096
      shake = 0.13 * sine[wob % 1 + 1] * min(1, (i - late) / late)
    end
    ph = ph + step * (1 + drift + shake * 0.012)
    if ph >= 4096 then ph = ph - 4096
    x = 0.3 + swing * blow * (1 + shake) * sine[ph % 1 + 1]                 -- the edge is not in the middle
    if x > 1 then x = 1
    else if x < -1 then x = -1
    x = (1.5 * x - 0.5 * x * x * x) * blow
    air = hiss[h] * blow * (1.3 - 0.5 * x)
    h = h + 1
    if h > hisses then h = 1
    y = gain * air + a1 * y1 - a2 * y2
    y2 = y1; y1 = y
    if b1 \= 0 then do
      z = gain * air * 0.7 + b1 * z1 - a2 * z2
      z2 = z1; z1 = z
      y = y + z
    end
    chiff = 0
    if i < up * 1.6 then chiff = air * 0.11 * (1 - i / (up * 1.6))
    out[i] = x + y * 1.1 + air * 0.012 + chiff
  end
  return out
::method cone
  expose sine
  use strict arg n, hiss, base, wobStep, up, late, wide, scoop, air
  hisses = hiss~items
  out = .array~new(n)
  ph = 0; wob = 0; drift = 0; h = 1; last = 0
  do i = 1 to n
    blow = 1; bend = drift
    if i < up then do
      blow = i / up
      bend = bend - scoop * (1 - blow)
    end
    drift = drift * 0.9993 + hiss[h] * 0.00006
    if i > late then do
      wob = wob + wobStep
      if wob >= 4096 then wob = wob - 4096
      bend = bend + 0.0055 * sine[wob % 1 + 1] * min(1, (i - late) / late)
    end
    ph = ph + base * (1 + bend)
    if ph >= 1 then ph = ph - 1
    if ph < wide then do
      u = ph / wide
      flow = u * u * (1 - u) * 6.75
    end
    else flow = 0
    flow = flow * blow
    out[i] = flow - 0.97 * last + air * hiss[h] * blow * (0.3 + flow)
    last = flow
    h = h + 1
    if h > hisses then h = 1
  end
  return out
::method pipe
  expose sine
  use strict arg out, step, ph, g, up
  do i = 1 to out~items
    ph = ph + step
    if ph >= 4096 then ph = ph - 4096
    if i < up then out[i] = out[i] + g * sine[ph % 1 + 1] * i / up
    else out[i] = out[i] + g * sine[ph % 1 + 1]
  end
::method tine
  expose sine
  use strict arg n, step, bStep, g, keep, bell, bellKeep
  out = .array~new(n)
  ph = 0; b = 0
  do i = 1 to n
    ph = ph + step
    if ph >= 4096 then ph = ph - 4096
    b = b + bStep
    do while b >= 4096
      b = b - 4096
    end
    x = g * sine[ph % 1 + 1] + 0.28
    out[i] = x / (1 + x * x) * 2 + bell * sine[b % 1 + 1]
    g = g * keep; bell = bell * bellKeep
  end
  return out
::method pulse
  expose sine
  use strict arg n, step, wide, wobStep, late, fade
  out = .array~new(n)
  ph = 0; wob = 0
  do i = 1 to n
    wob = wob + wobStep
    if wob >= 4096 then wob = wob - 4096
    now = step
    if i > late then now = step * (1 + 0.004 * sine[wob % 1 + 1])
    ph = ph + now
    if ph >= 1 then ph = ph - 1
    if wide = 0 then do
      u = (ph * 32) % 1
      if u > 15 then u = 31 - u
      out[i] = u / 7.5 - 1
    end
    else do                              -- an edge inside a sample is given in part, or it would fold back as another note
      y = -wide
      if ph < wide then y = 1 - wide
      if ph < now then y = y - (1 - ph / now)
      else if ph >= wide then if ph < wide + now then y = y + (1 - (ph - wide) / now)
      out[i] = y * (1 - 0.35 * min(1, i / fade))
    end
  end
  return out
::method throat
  expose sine
  use strict arg out, hiss, ph, wob, base, wobStep, h, late, open
  hisses = hiss~items
  jitter = 0; last = 0
  do i = 1 to out~items
    wob = wob + wobStep
    if wob >= 4096 then wob = wob - 4096
    jitter = jitter * 0.9995 + hiss[h] * 0.00007
    h = h + 1
    if h > hisses then h = 1
    ph = ph + base * (1 + jitter + 0.007 * sine[wob % 1 + 1] * min(1, i / late))
    if ph >= 1 then ph = ph - 1
    /* the folds open slowly and shut fast; what is heard is the change of the flow */
    if ph < open then do
      u = ph / open
      flow = u * u * (3 - 2 * u)
    end
    else if ph < open + 0.16 then do
      u = (ph - open) / 0.16
      flow = 1 - u * u
    end
    else flow = 0
    out[i] = out[i] + flow - last + 0.012 * hiss[h] * flow
    last = flow
  end
::method skin
  expose sine
  use strict arg out, step, g, keep, bend, calm
  ph = 0
  do i = 1 to out~items
    ph = ph + step * (1 + bend)
    do while ph >= 4096
      ph = ph - 4096
    end
    bend = bend * calm
    out[i] = out[i] + g * sine[ph % 1 + 1]
    g = g * keep
  end
::method wires                           -- they jump up after the skin has moved
  use strict arg out, wires, keep
  g2 = 1.1
  do i = 1 to out~items
    g = 1
    if i < 90 then g = i / 90
    out[i] = out[i] * 0.75 + wires[i] * g2 * g
    g2 = g2 * keep
  end
::method twoWays
  use strict arg out, g, keep, s, slow
  do i = 1 to out~items
    out[i] = out[i] * (g + s)
    g = g * keep; s = s * slow
  end
::method swell
  use strict arg out, rise, fall
  do i = 1 to out~items
    if i < rise then g = (i / rise) ** 3
    else g = max(0, 1 - (i - rise) / fall)
    out[i] = out[i] * g
  end
::method grain
  use strict arg out, top
  n = out~items
  do i = 1 to n
    if i < top then g = (i / top) ** 2
    else g = (1 - (i - top) / (n - top)) ** 2
    out[i] = out[i] * g
  end
::method lag                             -- how unlike a tape is to itself LAG samples on: 0 or less
  use strict arg a, from, window, step, lag
  sum = 0
  do i = from to from + window by step
    d = a[i] - a[i + lag]
    sum = sum - d * d
  end
  return sum

/* the renderer: a DISC is a finished note, two bytes a sample.  AT counts from 0 */
::method press
  use strict arg a
  out = .mutableBuffer~new(, a~items * 2)
  do x over a
    if x > 1 then x = 1
    else if x < -1 then x = -1
    out~append(d2c((x * 32767)~format(, 0, 0), 2))
  end
  return out~string
::method discItems
  use strict arg disc
  return disc~length % 2
::method discBytes                       -- to keep on a disk, and back
  use strict arg disc
  return disc
::method discOf
  use strict arg bytes
  return bytes
::method lay
  use strict arg disc, out, at, count, g
  p = 1
  do i = at + 1 for count
    out[i] = out[i] + c2d(substr(disc, p, 2), 2) * g
    p = p + 2
  end
::method layCut                          -- a note of the bank, let go FROM samples in: it has ended at COUNT
  use strict arg disc, out, at, count, g, from, keep
  f = 1
  do i = 0 to count - 1
    v = disc~substr(2 * i + 1, 2)~c2d(2) * g
    if i >= from then do
      v = v * f; f = f * keep
    end
    if i >= count - 200 then v = v * (count - i) / 200
    out[at + i + 1] = out[at + i + 1] + v
  end
::method slide                           -- from another pitch to its own: RATIO times the speed at first, nearer to 1 by KEEP a sample
  use strict arg in, ratio, keep, start
  n = in~items; out = self~tape(n); at = start; more = ratio - 1
  do i = 1 to n
    j = at % 1
    if j + 1 >= n then leave
    part = at - j
    out[i] = in[j + 1] + (in[j + 2] - in[j + 1]) * part
    at = at + 1 + more; more = more * keep
  end
  return out
::method mix                             -- part of a tape onto another
  use strict arg out, in, at, from, count, g
  j = from
  do i = at + 1 for count
    j = j + 1
    out[i] = out[i] + in[j] * g
  end
::method line                            -- a straight change of level
  use strict arg out, from, count, g, step
  do i = from + 1 for count
    out[i] = out[i] * g
    g = g + step
  end
::method room
  use strict arg left, right, k, sizes, g, wet
  n = left~items % k
  parse value sizes with na nb nc nd ne nf nw
  parse value g with g1 g2 g3 g4
  a = self~tape(na); b = self~tape(nb); c = self~tape(nc); d = self~tape(nd); e = self~tape(ne); f = self~tape(nf); w = self~tape(nw)
  ia = 1; ib = 1; ic = 1; id = 1; ie = 1; ig = 1; iw = 1
  la = 0; lb = 0; lc = 0; ld = 0; oldL = 0; oldR = 0; rumble = 0
  do j = 0 to n - 1
    base = j * k
    x = 0
    do i = base + 1 to base + k
      x = x + left[i]
    end
    if right \== .nil then do i = base + 1 to base + k
      x = x + right[i]
    end
    x = x / k * 0.5
    rumble = rumble + 0.07 * (x - rumble)          -- no bass in the room, or it booms
    t = w[iw]; w[iw] = x - rumble; iw = iw + 1
    if iw > nw then iw = 1
    u = e[ie]; v = t + 0.6 * u; e[ie] = v; t = u - 0.6 * v; ie = ie + 1
    if ie > ne then ie = 1
    u = f[ig]; v = t + 0.6 * u; f[ig] = v; t = u - 0.6 * v; ig = ig + 1
    if ig > nf then ig = 1
    la = la + 0.62 * (a[ia] - la); lb = lb + 0.62 * (b[ib] - lb); lc = lc + 0.62 * (c[ic] - lc); ld = ld + 0.62 * (d[id] - ld)
    va = la * g1; vb = lb * g2; vc = lc * g3; vd = ld * g4
    half = (va + vb + vc + vd) * 0.5
    a[ia] = t + va - half; b[ib] = vb - half - t; c[ic] = t + vc - half; d[id] = vd - half + t
    ia = ia + 1; ib = ib + 1; ic = ic + 1; id = id + 1
    if ia > na then ia = 1
    if ib > nb then ib = 1
    if ic > nc then ic = 1
    if id > nd then id = 1
    newL = (la + lc) * wet * 1.5; newR = (lb - ld) * wet * 1.5
    if right == .nil then newL = (la + lb + lc - ld) * wet * 1.1
    do i = 1 to k
      part = i / k
      at = base + i
      left[at] = left[at] + oldL + (newL - oldL) * part
      if right \== .nil then right[at] = right[at] + oldR + (newR - oldR) * part
    end
    oldL = newL; oldR = newR
  end
::method power
  use strict arg a, count
  sum = 0
  do i = 1 to count by 7
    sum = sum + a[i] ** 2
  end
  return sum
::method bend                            -- louder by G, and bent over above 0.7 so that nothing is cut off
  use strict arg a, g
  do i = 1 to a~items
    x = a[i] * g
    if x > 0.7 then x = 0.7 + 0.28 * (1 - 1 / (1 + (x - 0.7) / 0.28))
    else if x < -0.7 then x = -0.7 - 0.28 * (1 - 1 / (1 + (-x - 0.7) / 0.28))
    a[i] = x
  end
::method toWav                           -- bytes as a WAV has them, low byte first
  use strict arg left, right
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
::method fromWav                         -- WHICH: 0 the left
  use strict arg bytes, channels, which
  n = bytes~length % (2 * channels)
  out = .array~new(n)
  at = 1 + which * 2
  do n
    out~append(c2d(reverse(bytes~substr(at, 2)), 2) / 32768)
    at = at + 2 * channels
  end
  return out
::method halve                           -- every second sample, after what would fold back is taken out (eleven taps)
  use strict arg a
  n = a~items
  out = .array~new(n % 2)
  do i = 1 to n - 1 by 2
    if i < 6 | i > n - 5 then out~append(a[i] * 0.5 + a[i + 1] * 0.5)
    else out~append(0.5 * a[i] + 0.3032 * (a[i - 1] + a[i + 1]) - 0.0626 * (a[i - 3] + a[i + 3]) + 0.0094 * (a[i - 5] + a[i + 5]))
  end
  return out

/* the desk */
::method biquad
  use strict arg a, b0, b1, b2, a1, a2
  x1 = 0; x2 = 0; y1 = 0; y2 = 0
  do i = 1 to a~items
    x = a[i]
    y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
    x2 = x1; x1 = x; y2 = y1; y1 = y
    a[i] = y
  end
::method follow private                  -- the envelope's next value: the stronger side's power, quick up and slow down
  use strict arg env, l, r, attack, release
  p = l * l
  if r * r > p then p = r * r
  if p > env then return p + (env - p) * attack
  return p + (env - p) * release
::method envelope                        -- what it has come to at the end
  use strict arg left, right, attack, release
  env = 0
  do i = 1 to left~items
    r = 0
    if right \== .nil then r = right[i]
    env = self~follow(env, left[i], r, attack, release)
  end
  return env
::method squeeze                         -- a compressor; answers the strongest pull in dB
  use strict arg left, right, threshold, slope, attack, release, makeup, start
  env = start; most = 0
  do i = 1 to left~items
    r = 0
    if right \== .nil then r = right[i]
    env = self~follow(env, left[i], r, attack, release)
    over = env / threshold
    pull = slope * rxCalcLog(1 + over * over, 9) * 0.25
    g = rxCalcExp(-pull, 9) * makeup
    if pull > most then most = pull
    left[i] = left[i] * g
    if right \== .nil then right[i] = r * g
  end
  return most * 8.685889638
::method warm                            -- tape: tanh, averaged from one sample to the next so that what it adds does not fold back
  use strict arg a, drive, lean
  numeric digits 16                      -- (a difference of two nearly equal numbers)
  x0 = lean; f0 = lcosh(lean); rest = rxCalcTanH(lean, 16); g = drive * (1 - rest * rest)
  do i = 1 to a~items
    x = a[i] * drive + lean; f = lcosh(x); dx = x - x0
    if abs(dx) < 0.00001 then y = rxCalcTanH((x + x0) * 0.5, 16)
    else y = (f - f0) / dx
    x0 = x; f0 = f
    a[i] = (y - rest) / g
  end
::method chorus
  expose sine
  use strict arg in, out, behind, deep, turn, phase, g
  do i = (behind + deep) % 1 + 2 to in~items
    phase = phase + turn
    if phase >= 4096 then phase = phase - 4096
    at = i - behind - deep * sine[phase % 1 + 1]
    j = at % 1
    part = at - j
    out[i] = out[i] + g * (in[j] + (in[j + 1] - in[j]) * part)
  end
::method width
  use strict arg left, right, w
  do i = 1 to left~items
    m = (left[i] + right[i]) * 0.5; s = (left[i] - right[i]) * 0.5 * w
    left[i] = m + s; right[i] = m - s
  end
::method limit                           -- sees a peak LOOK samples before it comes; answers the lowest gain there was
  use strict arg left, right, ceiling, look, release
  n = left~items
  g = 1; least = 1
  do i = 1 to n
    want = 1
    do j = i to min(n, i + look)
      p = abs(left[j])
      if right \== .nil then p = max(p, abs(right[j]))
      if p > ceiling then do
        q = ceiling / p
        want = min(want, q + (1 - q) * (j - i) / (look + 1))
      end
    end
    g = min(want, 1 - (1 - g) * release)
    if g < least then least = g
    left[i] = left[i] * g
    if right \== .nil then right[i] = right[i] * g
  end
  return least
::routine lcosh
  use strict arg x
  numeric digits 16
  x = abs(x)
  return x + rxCalcLog(1 + rxCalcExp(-2 * x, 16), 16) - 0.6931471805599453

/*----------------------------------------------------------------------------*/
/* A row of samples in the Foreign Runtime's memory. */
::class MusicTape public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-02"
::attribute items get
::attribute buffer get
::method init
  expose items buffer library
  use strict arg items, buffer, library
::method "[]"
  expose items buffer library
  use strict arg i
  if i < 1 | i > items then return .nil
  return library~invoke("mk_peek", buffer, i)
::method makeArray                       -- slow: for a test, or for who wants to look
  expose items
  out = .array~new(items)
  do i = 1 to items
    out[i] = self[i]
  end
  return out

::class MusicKernelNative public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-02"
::constant NAME "NATIVE"
::method init
  expose foreign lib none made
  use strict arg foreign, lib
  none = foreign~buffer(8)               -- where there is no right side
  made = .array~new
/* The collector does not see how much memory a tape has over there, and comes too late.  So: a mark, work, a sweep. */
::method mark
  expose made
  return made~items
::method sweep                           -- every tape made since the mark is given back; who wants to keep one keeps no mark
  expose made
  use strict arg mark
  do while made~items > mark
    made[made~items]~close; made~delete(made~items)
  end
::method raw private                     -- a tape whose samples are still to be written
  expose foreign lib made
  use strict arg n
  buffer = foreign~buffer(8 * max(1, n))
  made~append(buffer)
  return .MusicTape~new(n, buffer, lib)
::method tape                            -- (the runtime gives its memory as zeros: kerneltest holds it to that)
  use strict arg n
  return self~raw(n)
::method tapeOf
  expose lib
  use strict arg a
  out = self~raw(a~items)
  i = 0
  do x over a
    i = i + 1
    lib~invoke("mk_poke", out~buffer, i, x)
  end
  return out
::method poke
  expose lib
  use strict arg a, i, v
  lib~invoke("mk_poke", a~buffer, i, v)
::method noise
  expose lib
  use strict arg n, one, two
  out = self~raw(n)
  lib~invoke("mk_noise", out~buffer, n, one, two)
  return out
::method ring
  expose lib
  use strict arg out, from, last, c1, c2, y1, y2
  lib~invoke("mk_ring", out~buffer, from, last, c1, c2, y1, y2)
::method copy
  expose lib
  use strict arg in, g
  out = self~raw(in~items)
  lib~invoke("mk_copy", in~buffer, out~buffer, in~items, g)
  return out
::method resonate
  expose lib
  use strict arg in, out, b, a1, a2
  lib~invoke("mk_resonate", in~buffer, out~buffer, in~items, b, a1, a2)
::method highPass
  expose lib
  use strict arg a, keep
  lib~invoke("mk_highpass", a~buffer, a~items, keep)
::method lowPass
  expose lib
  use strict arg a, keep
  lib~invoke("mk_lowpass", a~buffer, a~items, keep)
::method add
  expose lib
  use strict arg out, in, m, g, power
  lib~invoke("mk_add", out~buffer, in~buffer, m, g, power)
::method addDying
  expose lib
  use strict arg out, in, m, g, keep
  lib~invoke("mk_add_dying", out~buffer, in~buffer, m, g, keep)
::method ramp
  expose lib
  use strict arg out, count, slope
  lib~invoke("mk_ramp", out~buffer, count, slope)
::method rise
  expose lib
  use strict arg out, count, rise
  lib~invoke("mk_rise", out~buffer, count, rise)
::method letGo
  expose lib
  use strict arg a, from, keep
  lib~invoke("mk_letgo", a~buffer, a~items, from, keep)
::method loudest
  expose lib
  use strict arg a, size
  return lib~invoke("mk_loudest", a~buffer, a~items, size)
::method top
  expose lib
  use strict arg a
  return lib~invoke("mk_top", a~buffer, a~items)
::method strung
  expose lib
  use strict arg n, line, b, s, a
  out = self~raw(n)
  lib~invoke("mk_string", out~buffer, n, line~buffer, line~items, b, s, a)
  return out
::method tremolo
  expose lib
  use strict arg out, turn
  lib~invoke("mk_tremolo", out~buffer, out~items, turn)
::method section
  expose lib
  use strict arg out, one, behind, deep, turn, phase
  lib~invoke("mk_section", out~buffer, one~buffer, one~items, behind, deep, turn, phase)
::method bow
  expose lib
  use strict arg out, hiss, from, ph, wob, base, wobStep, h, up, late, deep, slip, ripple
  lib~invoke("mk_bow", out~buffer, out~items, hiss~buffer, hiss~items, from, ph, wob, base, wobStep, h, up, late, deep, slip, ripple)
::method brass
  expose lib
  use strict arg n, hiss, full, stepUp, wobStep, wob, up, settle, end, late, fade
  out = self~raw(n)
  lib~invoke("mk_brass", out~buffer, n, hiss~buffer, hiss~items, full, stepUp, wobStep, wob, up, settle, end, late, fade)
  return out
::method reed
  expose lib
  use strict arg n, hiss, long, breath, up, wobStep, live
  out = self~raw(n); tube = self~tape(long % 1 + 3)
  lib~invoke("mk_reed", out~buffer, n, tube~buffer, tube~items, hiss~buffer, hiss~items, long, breath, up, wobStep, live)
  return out
::method uneven
  expose lib
  use strict arg out, g
  lib~invoke("mk_uneven", out~buffer, out~items, g)
::method flute
  expose lib
  use strict arg n, hiss, step, wobStep, up, late, swing, a1, a2, gain, b1
  out = self~raw(n)
  lib~invoke("mk_flute", out~buffer, n, hiss~buffer, hiss~items, step, wobStep, up, late, swing, a1, a2, gain, b1)
  return out
::method cone
  expose lib
  use strict arg n, hiss, base, wobStep, up, late, wide, scoop, air
  out = self~raw(n)
  lib~invoke("mk_cone", out~buffer, n, hiss~buffer, hiss~items, base, wobStep, up, late, wide, scoop, air)
  return out
::method pipe
  expose lib
  use strict arg out, step, ph, g, up
  lib~invoke("mk_pipe", out~buffer, out~items, step, ph, g, up)
::method tine
  expose lib
  use strict arg n, step, bStep, g, keep, bell, bellKeep
  out = self~raw(n)
  lib~invoke("mk_tine", out~buffer, n, step, bStep, g, keep, bell, bellKeep)
  return out
::method pulse
  expose lib
  use strict arg n, step, wide, wobStep, late, fade
  out = self~raw(n)
  lib~invoke("mk_pulse", out~buffer, n, step, wide, wobStep, late, fade)
  return out
::method throat
  expose lib
  use strict arg out, hiss, ph, wob, base, wobStep, h, late, open
  lib~invoke("mk_throat", out~buffer, out~items, hiss~buffer, hiss~items, ph, wob, base, wobStep, h, late, open)
::method skin
  expose lib
  use strict arg out, step, g, keep, bend, calm
  lib~invoke("mk_skin", out~buffer, out~items, step, g, keep, bend, calm)
::method wires
  expose lib
  use strict arg out, wires, keep
  lib~invoke("mk_wires", out~buffer, wires~buffer, out~items, keep)
::method twoWays
  expose lib
  use strict arg out, g, keep, s, slow
  lib~invoke("mk_two_ways", out~buffer, out~items, g, keep, s, slow)
::method swell
  expose lib
  use strict arg out, rise, fall
  lib~invoke("mk_swell", out~buffer, out~items, rise, fall)
::method grain
  expose lib
  use strict arg out, top
  lib~invoke("mk_grain", out~buffer, out~items, top)
::method lag
  expose lib
  use strict arg a, from, window, step, lag
  return lib~invoke("mk_lag", a~buffer, from, window, step, lag)
::method press
  expose foreign lib
  use strict arg a
  disc = foreign~buffer(2 * a~items)
  lib~invoke("mk_press", a~buffer, disc, a~items)
  return disc
::method discItems
  use strict arg disc
  return disc~size % 2
::method lay
  expose lib
  use strict arg disc, out, at, count, g
  lib~invoke("mk_lay", disc, out~buffer, at, count, g)
::method layCut
  expose lib
  use strict arg disc, out, at, count, g, from, keep
  lib~invoke("mk_lay_cut", disc, out~buffer, at, count, g, from, keep)
::method slide
  expose lib
  use strict arg in, ratio, keep, start
  out = self~tape(in~items)
  lib~invoke("mk_slide", in~buffer, out~buffer, in~items, ratio, keep, start)
  return out
::method discBytes                       -- to keep on a disk, and back
  use strict arg disc
  return disc~getBytes(0, disc~size)
::method discOf
  expose foreign
  use strict arg bytes
  disc = foreign~buffer(bytes~length)
  disc~putBytes(0, bytes)
  return disc
::method mix
  expose lib
  use strict arg out, in, at, from, count, g
  lib~invoke("mk_mix", out~buffer, in~buffer, at, from, count, g)
::method line
  expose lib
  use strict arg out, from, count, g, step
  lib~invoke("mk_line", out~buffer, from, count, g, step)
::method room
  expose lib
  use strict arg left, right, k, sizes, g, wet
  parse value sizes with na nb nc nd ne nf nw
  parse value g with g1 g2 g3 g4
  memory = self~tape(na + nb + nc + nd + ne + nf + nw)
  lib~invoke("mk_room", left~buffer, self~sideOf(right), left~items % k, right \== .nil, k, na, nb, nc, nd, ne, nf, nw, memory~buffer, g1, g2, g3, g4, wet)
::method sideOf private
  expose none
  use strict arg right
  if right == .nil then return none
  return right~buffer
::method power
  expose lib
  use strict arg a, count
  return lib~invoke("mk_power", a~buffer, count)
::method bend
  expose lib
  use strict arg a, g
  lib~invoke("mk_bend", a~buffer, a~items, g)
::method toWav
  expose foreign lib
  use strict arg left, right
  channels = 1 + (right \== .nil)
  bytes = foreign~buffer(2 * channels * left~items)
  lib~invoke("mk_towav", left~buffer, self~sideOf(right), left~items, channels, bytes)
  out = bytes~getBytes(0, bytes~size)
  bytes~close
  return out
::method fromWav
  expose foreign lib
  use strict arg bytes, channels, which
  n = bytes~length % (2 * channels)
  in = foreign~buffer(bytes~length)
  in~putBytes(0, bytes)
  out = self~raw(n)
  lib~invoke("mk_fromwav", in, n, channels, which, out~buffer)
  in~close
  return out
::method halve
  expose lib
  use strict arg a
  out = self~raw(a~items % 2)
  lib~invoke("mk_halve", a~buffer, out~buffer, a~items)
  return out
::method biquad
  expose lib
  use strict arg a, b0, b1, b2, a1, a2
  lib~invoke("mk_biquad", a~buffer, a~items, b0, b1, b2, a1, a2)
::method envelope
  expose lib
  use strict arg left, right, attack, release
  return lib~invoke("mk_env", left~buffer, self~sideOf(right), left~items, right \== .nil, attack, release)
::method squeeze
  expose lib
  use strict arg left, right, threshold, slope, attack, release, makeup, start
  return lib~invoke("mk_squeeze", left~buffer, self~sideOf(right), left~items, right \== .nil, threshold, slope, attack, release, makeup, start)
::method warm
  expose lib
  use strict arg a, drive, lean
  lib~invoke("mk_warm", a~buffer, a~items, drive, lean)
::method chorus
  expose lib
  use strict arg in, out, behind, deep, turn, phase, g
  lib~invoke("mk_chorus", in~buffer, out~buffer, in~items, behind, deep, turn, phase, g)
::method width
  expose lib
  use strict arg left, right, w
  lib~invoke("mk_width", left~buffer, right~buffer, left~items, w)
::method limit
  expose lib
  use strict arg left, right, ceiling, look, release
  return lib~invoke("mk_limit", left~buffer, self~sideOf(right), left~items, right \== .nil, ceiling, look, release)

::requires "rxmath" LIBRARY
