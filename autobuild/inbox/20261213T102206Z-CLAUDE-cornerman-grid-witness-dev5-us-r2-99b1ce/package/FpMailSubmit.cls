/* FpMailSubmit.cls -- footprint job (GW18): an MI that holds Cornerman's remote-submission mail element (CornermanMailSubmit.cls, dev18).
 * Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), Cornerman chat, 10 Dec 2026.
 * oorexx_cornerman_grid_witness v0.1-dev3.  The job only requires the element and counts; the test asks the
 * live MI for its resident memory while the job runs. */
::requires "CornermanMailSubmit.cls"
::class FpMailSubmit public
::method module_version class
  return "0.1-dev3"
::method module_lastChanged class
  return "2026-12-10"
::method init
  expose n rows
  use strict arg data, rows
  n = 0
  do line over data~makeArray("0a"x)
    if line~strip \== "" then n += 1
  end
::method steps
  expose n rows
  return (n + rows - 1) % rows
::method zero
  return 0
::method add
  use strict arg a, b
  return a + b
::method compute
  use strict arg k
  call SysSleep 0.4
  return .CmRemoteMailer~SCHEMA~length - 12
::method report
  use strict arg v
  return "steps="v
