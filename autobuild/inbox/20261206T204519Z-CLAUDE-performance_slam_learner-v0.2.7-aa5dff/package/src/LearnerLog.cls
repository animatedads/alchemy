/* LearnerLog.cls - running progress log for the performance_slam Learner.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 *
 * Every stage reports through oorexx_logging v0.7 (LoggingCore.cls):
 * one LogService, one rule on LearnerLog~progress, one target that writes
 * each event to stderr (so stdout stays results) and appends it, stamped,
 * to the job log file.  A run is never a black box: the log file is the
 * record of what was learnt from what.
 */

::class LearnerLog public

::method setup class
  expose service logger target
  use strict arg logFile = "", showProgress = .true
  service = .LogService~new("performance-slam-learner")
  target = .LearnerProgressTarget~new("progress", .Log~INTERNAL, showProgress, logFile)
  service~addTarget(target)
  rule = .LogRule~new("learner-progress", "learner", "LearnerLog", "progress", .Log~INTERNAL, .Log~INTERNAL, .Log~DEBUG, .nil, .array~of("progress"))
  service~addRule(rule)
  logger = service~loggerFor(.LearnerLog~new, "progress", .array~new, .Log~INTERNAL)
  return .true

::method ready class
  expose logger
  if var("logger") = 0 then self~setup
  return logger

/* stage: short stage tag (INGEST, CUTS, EXTRACT...); text: the line. */
::method progress class
  use strict arg stage, text
  self~ready~log(.Log~INFO, "[" || stage || "]" text)
  return .true

::method warn class
  use strict arg stage, text
  self~ready~log(.Log~WARN, "[" || stage || "]" text)
  return .true

::method error class
  use strict arg stage, text
  self~ready~log(.Log~ERROR, "[" || stage || "]" text)
  return .true

::method detail class
  use strict arg stage, text
  self~ready~log(.Log~DEBUG, "[" || stage || "]   " text)
  return .true

::method logFile class
  expose target
  if var("target") = 0 then return ""
  return target~logFile

::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-04"
::method module_version
  return "0.1"
::method module_lastChanged
  return "2026-12-04"


/* Writes progress to stderr and appends it, timestamped, to a log file. */
::class LearnerProgressTarget public
::attribute name get
::attribute scope get
::attribute scopeObject get
::attribute enabled get
::attribute logFile get

::method init
  expose name scope scopeObject enabled shown logFile count
  use strict arg name, scopeValue, showProgress = .true, logFile = ""
  scopeObject = .Log~normalizeScope(scopeValue)
  scope = scopeObject~disclosure
  enabled = .true
  shown = showProgress
  count = 0

::method accept
  expose enabled shown logFile count
  use strict arg event
  if \enabled then return .false
  count += 1
  line = date("S") time("L")~left(12) event~levelName~left(5) event~payload
  if shown then .error~lineout(line)
  if logFile \== "" then do
    s = .stream~new(logFile)
    s~open("write append")
    s~lineout(line)
    s~close
  end
  return .true

::method count
  expose count
  return count

::method module_version
  return "0.1"
::method module_lastChanged
  return "2026-12-04"
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-04"

::requires "LoggingCore.cls"
