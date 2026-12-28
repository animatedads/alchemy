/* GridLparHost.cls -- a grid inside a service: the emulator run as a gated child process (rexxos_grid_emulator
   v0.1-dev14).  Architecture: Tom Dyer (11 Dec 2026: "run the emulator as a single application on two MIs on an
   MU ... lpar on an ldar").  Coding: Claude (Opus 5.5), grid chat.

   Platform side, granted to a service (grant=GridLparHost.cls): it starts the inner grid as its own OS process with
   GRID_CLOCK=VIRTUAL and GRID_GATE=1, so the inner grid moves only when a STEP is put to it, and drives it through a
   control directory (no port).  start(journal) replays a journal of earlier inputs first: a backup that takes over
   rebuilds the inner grid at the very turn the old live left it at, and the next STEP answers as the old live's
   would have.  The inner grid ends its own process when its owner (this OS process) is gone or after
   GRID_LPAR_IDLE seconds with no input.

   Not yet: snapshots (a takeover replays from the first turn); the inner disks in the outer Storage Fabric (they are
   in the MI's work directory, rebuilt by the replay). */
::class GridLparHost public
::method module_version class
  return "0.1-dev57"
::method module_lastChanged class
  return "2026-12-18"
::attribute dir get
::method init
  expose scenario seed dir n
  use strict arg scenario, seed
  base=value("GRID_WORK",,"ENVIRONMENT"); if base=="" then base=value("TMPDIR",,"ENVIRONMENT"); if base=="" then base="/tmp"
  dir=base"/grid-lpar."SysQueryProcess("PID")"."random(1, 999999)"."time("S")
  call SysMkDir dir; call SysMkDir dir"/ctl"
  n=0
::method start
  expose scenario seed dir
  use strict arg journal
  pkg=value("GRID_PKG",,"ENVIRONMENT")
  if pkg=="" then raise syntax 93.900 array("GRID_PKG not set: run the outer grid through bin/grid-emulator")
  scn=scenario; if scn~left(1)\=="/" then scn=pkg"/examples/"scenario
  call lineout dir"/replay.txt", "# inputs to replay (GridLparHost)"
  do l over journal~makeArray("0a"x); if l~strip\=="" then call lineout dir"/replay.txt", l; end
  call lineout dir"/replay.txt"
  cmd="env GRID_CLOCK=VIRTUAL GRID_GATE=1 GRID_SEED="seed "GRID_CONTROL_DIR='"dir"/ctl'" ,
      "GRID_REPLAY='"dir"/replay.txt' GRID_INPUTS='"dir"/journal.txt' GRID_EVENTS='"dir"/events.log'" ,
      "GRID_WORK='"dir"' GRID_LPAR_OWNER="SysQueryProcess("PID") ,
      "'"pkg"/bin/grid-emulator' '"scn"' --quiet >'"dir"/run.txt' 2>&1 &"
  address system cmd
  do 1200 while \SysFileExists(dir"/ctl/ready"); call SysSleep 0.05; end
  /* dev57: the inner grid's own last lines go with the error, so a start that fails on a build host can be diagnosed
     from the report alone (dev56's Autobuild run failed here once, in 23 runs, and its run.txt went with the run) */
  if \SysFileExists(dir"/ctl/ready") then do
    tail=""
    if SysFileExists(dir"/run.txt") then do
      t=charin(dir"/run.txt", 1, stream(dir"/run.txt", "c", "query size")); call stream dir"/run.txt", "c", "close"
      t=t~strip("T", "0a"x); t=t~right(min(600, t~length))~translate(" ", "0d0a"x)
      tail="; its last output:" t~space
    end
    else tail="; it wrote no run.txt"
    raise syntax 93.900 array("the inner grid did not start in 60 s:" dir"/run.txt" || tail)
  end
/* one input; the answer, or the ENDED line once the inner run is over.  Waits as long as the inner grid takes. */
::method step
  expose dir n
  use strict arg line
  n+=1
  call lineout dir"/ctl/in."n".tmp", line; call lineout dir"/ctl/in."n".tmp"
  call SysFileMove dir"/ctl/in."n".tmp", dir"/ctl/in."n
  do i=1 to 60000
    if SysFileExists(dir"/ctl/out."n) then do
      a=linein(dir"/ctl/out."n); call stream dir"/ctl/out."n, "c", "close"
      return a
    end
    if SysFileExists(dir"/ctl/ended") then do
      a=linein(dir"/ctl/ended"); call stream dir"/ctl/ended", "c", "close"
      return a
    end
    call SysSleep 0.01
  end
  raise syntax 93.900 array("the inner grid gave no answer in 600 s:" dir"/run.txt")
