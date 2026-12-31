/* UmiDoorHost.cls - a µMI's parent for a native guest that has one routine more,
   UmiService, and a large heap. TEST ONLY: that guest is a private copy of ChatGPT's
   rexxos_micro_mi dev37 (tests/native/README.md). Architecture: Tom Dyer. Native
   guest: ChatGPT. This class: Claude (Opus 5.6), 24 Dec 2026, lane
   cornerman-browser.

   The methods are UmiHost's (rexxos grid emulator), so UmiAccount takes either.
   One run of the guest lasts as long as the guest: its program asks NEXT for each
   order and gives the answer of the last one with it. So the guest needs no way of
   its own to stay up: what lives in it lives on.                            */
::class UmiDoorHost public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-24"
::constant MOSTUP 8388608             /* the most that the guest may say at once */
::attribute gen get unguarded
::attribute inv get unguarded
::attribute pid get unguarded
::attribute restarts get
::attribute guestSeconds get          /* the guest's own time in the last run */
::method init
  expose name dir logger gen inv pid restarts elf stopped waiting deadline
  use strict arg name, dir, elf, logger = .nil
  gen = 0
  inv = 0
  pid = 0
  restarts = 0
  stopped = 0
  waiting = 0
  deadline = 0
  dummy = .BrowserFiles~makeDir(dir)
::method start
  expose gen inv pid dir elf source up down
  gen = gen + 1
  inv = 0
  source = ""
  up = .nil
  down = .nil
  pid = 0
  return gen
::method load
  expose source
  use strict arg text
  source = text
  return "loaded"
::method begin private
  /* the guest itself: started at the first run, because its program comes with it */
  expose dir elf gen pid up down source entry
  use strict arg entry
  base = dir || "/g" || gen
  address path "rm -f" base || ".down" base || ".up" base || ".pid"
  address path "mkfifo" base || ".down" base || ".up"
  address system "setsid unshare -rn sh -c 'echo $$ >" base || ".pid; exec" elf "<>" base || ".down >" base || ".up 2>" base || ".err' </dev/null >/dev/null 2>&1 &"
  down = base || ".down"                  /* written by send: a stream of this ooRexx loses bytes on a pipe */
  up = .stream~new(base || ".up")
  dummy = up~open("read")
  pid = 0
  do 200 until pid > 0
    if SysFileExists(base || ".pid") then do
      text = .BrowserFiles~read(base || ".pid")
      if text~identityHash \== .nil~identityHash then if text~strip("T", "0a"x)~datatype("W") then pid = text~strip("T", "0a"x)
    end
    if pid = 0 then call SysSleep 0.01
  end
  main = .array~of('.local["UMISERVICE"] = .UmiDoor~new', 'said = "1"', 'do forever', -
    '  order = .umiservice~call("NEXT", said)', '  said = answerTo(order)', 'end', -
    '::routine answerTo', '  use arg order', '  signal on syntax name failed', -
    '  return "1" ||' entry || '(order, "browser", 1)', '  failed:', '  c = condition("O")', -
    '  return "0" || c["CODE"] c["MESSAGE"]', -
    '::class UmiDoor', '::method call unguarded', '  use strict arg op, data = ""', -
    '  a = UmiService(op, data~string)', '  if a~left(1) == "0" then return a~substr(2)', -
    '  raise syntax 93.900 additional (a~substr(2))', '::requires "umiservice" LIBRARY', '::requires "bundle.cls"')~makeString || "0a"x
  /* the package is a class slot, for a source text holds 1 MiB at most in dev37 */
  request = "UMIIN001" || self~le(gen, 8) || self~le(1, 8) || self~le((.DateTime~new~ticks - .DateTime~new(1970, 1, 1)~ticks) * 1000000, 8) || -
    self~le(main~length, 4) || self~le(0, 4) || self~le(1, 4) || self~le(1, 4) || main || -
    self~le(1, 4) || self~le(10, 4) || self~le(source~length, 4) || self~le(source~length, 4) || "bundle.cls" || source
  self~send(request)
::method send private
  expose down
  use strict arg bytes
  .BrowserFiles~write(down || ".next", bytes)
  address system "cat" down || ".next >>" down
::method le private
  use strict arg n, size
  numeric digits 24
  return reverse(d2c(n, size))
::method run
  expose gen inv up down deadline guestSeconds waiting
  use strict arg sha, entry, job, step, attempt, args, deadlineMs, keys = "", handler = .nil
  numeric digits 20
  inv = inv + 1
  g = gen
  i = inv
  spent = 0
  self~watch(deadlineMs)
  if up~identityHash == .nil~identityHash then do
    self~begin(entry)
    if \self~asked("NEXT") then return self~lost(g, i)
  end
  self~answer(1, args)
  do forever
    call time "R"
    r = self~request
    spent = spent + time("E")
    guestSeconds = spent
    if r~identityHash == .nil~identityHash then return self~lost(g, i)
    if r["op"] == "NEXT" then do
      deadline = 0
      if r["data"]~left(1) == "1" then return .UmiDoorResult~new("OK", "", "", r["data"]~substr(2))
      return .UmiDoorResult~new("REXX_ERROR", r["data"]~substr(2)~word(1), r["data"]~substr(2)~left(200), "")
    end
    held = deadline
    deadline = 0                       /* the MI's own time is not the guest's */
      began = self~clock
    parse value self~serve(handler, r) with ok +1 bytes
    if held > 0 then deadline = held + self~clock - began
    self~answer(ok, bytes)
  end
::method serve private
  use strict arg handler, r
  signal on syntax name refused
  if handler~identityHash == .nil~identityHash then return "0no service"
  if wordpos(r["op"], handler~umiOps) = 0 then return "0no such operation"
  return "1" || handler~umiService(r["op"], r["data"])
  refused:
  return "0" || condition("O")["MESSAGE"]
::method asked private
  use strict arg op
  r = self~request
  if r~identityHash == .nil~identityHash then return 0
  return r["op"] == op
::method request private
  expose up
  head = self~take(16)
  if head~length < 16 | head~left(8) \== "UMISVC01" then do
    if value("UMI_SAY", , "ENVIRONMENT") \== "" then say "UP" head~c2x self~take(500)~translate("", xrange("00"x, "09"x), " ")
    return .nil
  end
  a = head~substr(9, 4)~reverse~c2d
  b = head~substr(13, 4)~reverse~c2d
  if a < 1 | a > 64 | b > self~MOSTUP then return .nil
  r = .directory~new
  r["op"] = self~take(a)
  r["data"] = self~take(b)
  if r["op"]~length < a | r["data"]~length < b then return .nil
  return r
::method take private
  expose up
  use strict arg n
  out = .MutableBuffer~new(, max(256, n))
  do while out~length < n
    piece = up~charIn(, n - out~length)
    if piece == "" then leave
    out~append(piece)
  end
  return out~string
::method answer private
  use strict arg ok, bytes
  head = "UMIANS01" || self~le(\ok, 4) || self~le(bytes~length, 4)
  self~send(head || bytes)
/* one watcher for each run: it ends the guest at the deadline, and the read sees that */
::method watch private unguarded
  expose deadline inv gen pid late stopped
  use strict arg ms
  numeric digits 20
  deadline = self~clock + ms / 1000
  late = 0
  mine = gen inv
  reply
  do while mine == gen inv & \stopped
    call SysSleep 0.1
    if deadline > 0 & self~clock > deadline then do
      late = 1
      if pid~datatype("W") then if pid > 0 then x = SysKill(-pid, 9)
      return
    end
  end
::method clock private unguarded
  numeric digits 20
  return .DateTime~new~fullDate / 1000000
::method lost private
  expose late dir
  use strict arg g, i
  was = late
  dummy = self~restart("lost")
  if was then return .UmiDoorResult~new("DEADLINE", "", "past its time", "")
  return .UmiDoorResult~new("CRASHED", "", .BrowserFiles~read(dir || "/g" || g || ".err")~string~left(200)~strip, "")
::method alive
  expose pid
  if \pid~datatype("W") then return 0
  return SysIsFileDirectory("/proc/" || pid)
::method restart
  expose pid restarts stopped
  use strict arg why
  self~end
  restarts = restarts + 1
  if stopped then return 0
  return self~start
::method end private unguarded
  expose pid up down
  if pid~datatype("W") then if pid > 0 then x = SysKill(-pid, 9)
  pid = 0
  signal on any name closed
  if up~isA(.stream) then up~close
  closed:
::method logs
  use arg g
  return .directory~new
::method stop unguarded
  expose stopped
  stopped = 1
  self~end
::class UmiDoorResult public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-24"
::attribute status get
::attribute code get
::attribute msg get
::attribute output get
::method init
  expose status code msg output
  use strict arg status, code, msg, output
::requires "rxunixsys" LIBRARY
::requires "BrowserFiles.cls"
