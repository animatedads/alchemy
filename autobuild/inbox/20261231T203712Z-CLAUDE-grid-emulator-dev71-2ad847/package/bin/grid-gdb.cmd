# grid-gdb.cmd -- run the grid driver under gdb; on a crash print every thread's stack (rexxos_grid_emulator
# v0.1-dev8: the host's driver segfaulted twice in process mode and no core was kept).  Claude (Opus 5.5).
set pagination off
set confirm off
set print thread-events off
set print inferior-events off
handle SIGPIPE nostop noprint pass
handle SIGCHLD nostop noprint pass
handle SIGUSR1 nostop noprint pass
handle SIGUSR2 nostop noprint pass
handle SIGTERM nostop print pass
handle SIGINT nostop print pass
run
if $_isvoid($_exitcode)
  echo GRID-GDB: the driver stopped on a signal; its stacks follow\n
  info program
  bt 40
  thread apply all bt 20
  info sharedlibrary
  kill
  quit 139
else
  quit $_exitcode
end
