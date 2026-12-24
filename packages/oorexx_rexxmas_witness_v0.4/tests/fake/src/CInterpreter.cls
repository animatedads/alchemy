/* A stand-in for an interpreter: it does what the program's comment says.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
::class CEngine public
::constant module_version "0.1"
::constant module_lastChanged "2026-12-24"
::attribute output
::attribute lastLine
::method init
  expose output lastLine
  output = ""; lastLine = 3
::method run
  expose output
  use strict arg source
  parse var source "/* fake" what value text "*/"
  output = text~strip~changeStr("\n", "0a"x)
  select case what
    when "return" then return value
    when "refuse" then raise syntax 98.900 array(value || ":" text~strip)
    when "hang" then do forever; call SysSleep 1; end
    otherwise address system 'kill -9 $PPID'
  end
