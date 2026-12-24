/* OcRun.cls -- one run as text in and text out, for a place that has nothing
 *  but memory: a µMI. No file, no command, no clock, no hash in here; the
 *  parent hashes what comes out.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  ocRun(request) answers a recording, OBJC_RECORDING/2 without its SHA-256
 *  line, which .OcRecording~read reads; or, for a request that is not one,
 *    OBJC_NOT_RUN/1
 *    WHY words
 *  The request, each line ending in "0a"x, all but the first and SOURCE at will:
 *    OBJC_RUN/1
 *    MODE arc | mrc             without it the source decides
 *    UNTIL n                    stop before step n
 *    STEPS n                    at most, 1000000
 *    BYTES n                    of recording, about; 6000000. Then it stops
 *                               before a step, with the code RECORDING_FULL
 *    CALLS 1                    events of kind CALL: what may fail, its number
 *                               and what it answers then
 *    CHANGE step 00 function 00 variable 00 value
 *    FAULT kind 00 ..           as .OcEngine~fault takes them
 *    INPUT text                 what the program can read; written as SOURCE is
 *    SOURCE text                "\" as "\\", and 00 0a 0d as "\0" "\n" "\r"
 *  00 is the byte "00"x. .OcRequest makes such a text.
 */
::requires "OcEngine.cls"
::options digits 60

::routine ocRun public
  use arg text                                     /* a host may add job and step */
  signal on syntax name not
  e = .OcEngine~new; most = 6000000; source = .nil; mode = ""
  lines = text~makeArray("0a"x)
  if lines~items = 0 then raise syntax 88.900 array("an empty request")
  if lines[1] \== "OBJC_RUN/1" then raise syntax 88.900 array("the request does not begin with OBJC_RUN/1")
  do i = 2 to lines~items
    parse value lines[i] with k rest
    if wordpos(k, "UNTIL STEPS BYTES CALLS") > 0 then if \rest~datatype("W") then raise syntax 88.900 array(k "takes a whole number")
    select case k
      when "MODE" then do; if wordpos(rest, "arc mrc") = 0 then raise syntax 88.900 array("MODE is arc or mrc"); mode = rest; end
      when "UNTIL" then e~stopAt = rest
      when "STEPS" then e~stepLimit = rest
      when "BYTES" then most = rest
      when "CALLS" then e~keepCalls = rest = 1
      when "CHANGE" then do; f = .OcRecording~split(rest); if f~items \= 4 then raise syntax 88.900 array("CHANGE takes four fields"); e~change(f[1], f[2], f[3], f[4]); end
      when "FAULT" then e~fault(.OcRecording~split(rest))
      when "INPUT" then e~input = .OcRecording~plain(rest)
      when "SOURCE" then source = .OcRecording~plain(rest)
      otherwise raise syntax 88.900 array("no line begins with" k)
    end
  end
  if source == .nil then raise syntax 88.900 array("there is no SOURCE")
  w = .OcWriter~new(most); e~writer = w; r = e~run(source, mode)
  return w~text
not:
  c = condition("O"); why = c~message; if c~additional~isA(.array) then if c~additional~items > 0 then why = c~additional[1]
  if why == .nil then why = c~errortext
  return "OBJC_NOT_RUN/1" || "0a"x || "WHY" .OcRecording~coded(why) || "0a"x

/* for the one who asks */
::class OcRequest public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute mode
::attribute until
::attribute steps
::attribute bytes
::attribute calls
::attribute input
::method init
  expose source changes faults
  use strict arg source
  self~mode = ""; self~until = ""; self~steps = ""; self~bytes = ""; self~input = ""; self~calls = .false; changes = .array~new; faults = .array~new
::method change
  expose changes
  use strict arg step, function, variable, value
  changes~append(.array~of(step, function, variable, value))
::method fault
  expose faults
  faults~append(arg(1, "A"))
::method string
  expose source changes faults
  b = .array~of("OBJC_RUN/1")
  if self~mode \== "" then b~append("MODE" self~mode)
  if self~until \== "" then b~append("UNTIL" self~until)
  if self~steps \== "" then b~append("STEPS" self~steps)
  if self~bytes \== "" then b~append("BYTES" self~bytes)
  if self~calls then b~append("CALLS 1")
  do c over changes; b~append("CHANGE" .OcRecording~fields(c)); end
  do c over faults; b~append("FAULT" .OcRecording~fields(c)); end
  if self~input \== "" then b~append("INPUT" .OcRecording~coded(self~input))
  b~append("SOURCE" .OcRecording~coded(source))
  return b~toString("L", "0a"x) || "0a"x
