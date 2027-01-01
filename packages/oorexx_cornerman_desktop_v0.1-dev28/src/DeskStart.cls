/* DeskStart.cls -- Cornerman desktop: a program is started without the pipes of another one that starts at the same moment.
 * ooRexx makes a pipe for the input of a command. A second command that another thread starts just then inherits it, on both
 * sides, so each program waits for the end of its input until the other one ends: both stand still for ever. Seen on
 * 27 Dec 2026 with two questions to Cornerman at once. Here a program gives up everything it inherited but its own three streams.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 Dec 2026. */
::class DeskStart public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-29"
::constant SCRIPT 'for f in /dev/fd/*; do f=${f##*/}; [ "$f" -gt 2 ] && eval "exec $f>&-"; done; exec "$0" "$@"'
/* what stands before the program in a line for the shell; "" where it cannot be done (Windows, or no bash) */
::method before class
  expose can
  if \var("CAN") then can = .RexxInfo~platform~caselessPos("WINDOWS") = 0 & (SysFileExists("/bin/bash") | SysFileExists("/usr/bin/bash"))
  if \can then return ""
  return "bash -c '" || self~SCRIPT || "' "
/* the same for a line that begins with the program: the shell itself gives way too, or it would hold on to them */
::method line class
  use strict arg line
  b = self~before; if b == "" then return line
  return "exec" b || line
/* the same for a list of words */
::method words class
  use strict arg words
  if self~before == "" then return words
  return .array~of("bash", "-c", self~SCRIPT)~~appendAll(words)
