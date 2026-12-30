/* orphan.rex - a server with a directory of its own that is killed, for test_doors.rex.  Code: Claude (Opus 5.6). */
parse arg root out; d = .As400InstanceDirectory~new(.As400System~new(root), root); ignore = d~start; s = .stream~new(root"/directory/ready.pid"); n = s~lineIn; s~close; s = .stream~new(out); s~open("write replace"); s~lineOut(n); s~close
address system "kill -KILL" SysQueryProcess("PID")
::requires "As400System.cls"
