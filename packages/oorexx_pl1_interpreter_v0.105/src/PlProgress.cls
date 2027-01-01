/* PlProgress.cls - the progress lines of the PL/I tools, through the estate's */
/* logging framework (oorexx_logging with oorexx_logging_stream_target), so    */
/* that a run is never a black box and its lines are log events like those of  */
/* every other estate tool.                                                    */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2), 29 December 2026.         */
/*                                                                             */
/*   call progress "bench: step back"       -- INFO                            */
/*   call progress "FAIL host: 2 checks"    -- a line that begins FAIL is WARN */
/*                                                                             */
/* The framework is found through ALCHEMY_REPO_ROOT (a clone of                */
/* animatedads/alchemy), newest oorexx_logging_stream_target. Where it is not  */
/* found the lines are written plainly with the time, and the first line says  */
/* so: the tools still run on a machine that has only this package.            */

::routine progress public
  use arg text
  p = .local~pl1ProgressLines
  if p == .nil then do
    p = .PlProgress~new("oorexx_pl1_interpreter")
    .local~pl1ProgressLines = p
  end
  p~line(text)
  return 0

::class PlProgress public
::method module_version
  return "0.105"
::method module_lastChanged
  return "2026-12-31"
::attribute framework     -- the folder of the logging package in use, or "" for plain lines
::attribute why           -- why plain lines are written, when they are
::attribute lines         -- how many lines were written

::method init
  expose component logger info warn framework why lines plainTo
  use arg component, stream = (.output)
  plainTo = stream
  logger = .nil
  framework = ""
  why = ""
  lines = 0
  signal on syntax name plain
  root = value("ALCHEMY_REPO_ROOT", , "ENVIRONMENT")
  if root == "" then do
    why = "ALCHEMY_REPO_ROOT is not set"
    return
  end
  call SysFileTree root"/packages/oorexx_logging_stream_target_v*", "found.", "DO"
  best = ""
  do i = 1 to found.0
    if SysIsFile(found.i"/src/LogStreamTarget.cls") then if self~newer(found.i, best) then best = found.i
  end
  if best == "" then do
    why = "no oorexx_logging_stream_target under" root"/packages"
    return
  end
  pkg = .context~package~loadPackage(best"/src/LogStreamTarget.cls")
  logClass = pkg~findClass("Log")
  info = logClass~INFO
  warn = logClass~WARN
  tp = pkg~findClass("ToolProgress")~new(component, self, "LINE", info, stream)
  logger = tp~logger
  framework = best
  return
plain:
  logger = .nil
  framework = ""
  why = "the logging framework could not be loaded (rc" rc", line" sigl":" condition("O")~message")"
  return

/* is folder a a later version than folder b (v0.10 after v0.9) */
::method newer
  use arg a, b
  if b == "" then return .true
  parse value filespec("N", a) with "_v" va
  parse value filespec("N", b) with "_v" vb
  do while va \== "" | vb \== ""
    parse var va na "." va
    parse var vb nb "." vb
    parse var na da "-" .
    parse var nb db "-" .
    if \da~datatype("W") | \db~datatype("W") then return na >> nb
    if da \= db then return da > db
    if na \== nb then return na >> nb
  end
  return .false

::method line
  expose component logger info warn why lines plainTo
  use arg text, level = ""
  lines = lines + 1
  if logger == .nil then do
    /* lineout, not say: whatever takes the lines of the framework takes these too */
    if lines = 1 then plainTo~lineout(time() component": plain progress lines, not oorexx_logging:" why)
    plainTo~lineout(time() text)
    return
  end
  if text~left(4) == "FAIL" | level == "WARN" then logger~log(warn, text)
  else logger~log(info, text)

::requires "rexxutil" LIBRARY
