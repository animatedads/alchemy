/* As400WorkList.cls - a list to work with: rows, and options that are commands.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Libraries, objects, jobs, spooled files and queues are all the same thing at a screen: a title, columns, a line for each,
 * and a number typed before a line.  So a command only gives its rows and options; one frame shows them all, and a batch
 * job or a shell prints the same rows as text. */
::requires "As400Core.cls"

::class As400WorkList public inherit As400Module
::attribute title get
::attribute heading get
::attribute rows get                       /* .Array of .Array(text, .Directory name -> value) */
::attribute options get                    /* .Array of .Array(number, text, command with &NAME) */
::attribute empty                          /* what is said when there are no rows */
::attribute command                        /* what made it, to make it again */
::attribute keys get                       /* F11, F15 -> .Array of .Array(text, command) */
::method key
  expose keys
  use strict arg name, text, command
  keys[name] = .array~of(text, command)
  return self
::method init
  expose title heading rows options keys
  use strict arg title, heading, empty = "(nothing)"
  keys = .directory~new; rows = .array~new; options = .array~new; self~empty = empty; self~command = ""
::method option
  expose options
  use strict arg number, text, command
  options~append(.array~of(number, text, command))
  return self
::method row                               /* row(text, name, value, name, value ..) */
  expose rows
  use arg text
  d = .directory~new; do i = 2 to arg() by 2; d[arg(i)~upper] = arg(i + 1); end
  rows~append(.array~of(text, d))
::method lines                             /* as text */
  expose heading rows
  if rows~items = 0 then return .array~of(self~empty)
  out = .array~of(heading); do r over rows; out~append(r[1]); end
  return out
::method legend                            /* .Array of two lines */
  expose options
  out = .array~of("", ""); n = 1
  do o over options
    t = o[1]"="o[2]; if out[n]~length + t~length > 72 & n < 2 then n = 2
    out[n] = out[n] || t"  "
  end
  return out
::method commandFor                        /* an option for a row, with what was typed on the command line behind it; "" when there is no such option */
  expose rows options
  use strict arg number, n, more = ""
  c = ""; do o over options; if number~datatype("W") then if o[1] = number then c = o[3]; end
  if c == "" then return ""
  d = rows[n][2]
  do k over d~allIndexes~sortWith(.As400LongFirst~new); c = c~changeStr("&"k, d[k]); end
  if c == "" then return ""                -- (not for this line)
  return (c more)~strip

::class As400LongFirst inherit Comparator   /* &MAKE before &M */
::method compare
  use strict arg a, b
  return (b~length - a~length)~sign
