/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.     */
/* Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                      */
/*----------------------------------------------------------------------------*/
/* NotNotesLog.cls: notNotes' console lines, through oorexx_logging v0.7 and  */
/* the stream target of oorexx_logging_stream_target v0.1, both unchanged.    */

::class NotNotesLog public
::method init
  expose logger
  progress = .ToolProgress~new("notNotes", self, "RUN", .Log~INFO, .output)
  logger = progress~logger
::method info
  expose logger
  use strict arg text
  logger~log(.Log~INFO, text)
::method warn
  expose logger
  use strict arg text
  logger~log(.Log~WARN, text)
::method module_version
  return "0.1-dev13"
::method module_lastChanged
  return "2026-12-31"

::routine notNotesLogger public
  if \.local~hasIndex("NOTNOTES.LOG") then .local~notnotes.log = .NotNotesLog~new
  return .local~notnotes.log

::requires "oorexx_logging_v0.7/src/LoggingCore.cls"
::requires "oorexx_logging_stream_target_v0.1/src/LogStreamTarget.cls"
