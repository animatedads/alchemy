/* ShellPlatform.cls - where NewShell is running, and the one gate to programs (newshell v0.1-dev12)
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5).

   Two profiles:
     HOST  an MU or any Linux host with programs (ip, nft, systemctl, df, rpm ...)
     MI    a machine instance: stripped Linux, ooRexx, no shell, no programs.
           NewShell reads /proc and /sys, and uses the native providers; it starts nothing.

   The profile is, in order: what .ShellPlatform~useProfile set; the environment
   variable NEWSHELL_PROFILE (HOST or MI); MI when there is no /bin/sh and no
   /usr/bin/sh; otherwise HOST.

   Every program NewShell starts goes through .ShellPlatform~run (tests/run_tests.sh
   refuses a ProcessRunner~run anywhere else). On an MI it raises
   "MI profile: NewShell starts no programs here (wanted NAME for PURPOSE)" and counts
   the refusal; on a host it runs the program and counts it. ~which(name) answers ''
   on an MI, so the readers that fall back to /proc do so without trying.

   Refusals and profile changes are logged through oorexx_logging (NewshellLog). */

::requires 'ShellLog.cls'

::class ShellPlatform public

::method init class
  expose chosen spawned refused lastRefusal
  chosen = ''
  spawned = 0
  refused = 0
  lastRefusal = ''

::method useProfile class
  expose chosen
  use strict arg p
  p = p~upper
  if p \== 'HOST', p \== 'MI', p \== '' then raise syntax 93.900 array ('profile is HOST or MI, not' p)
  chosen = p
  if p \== '' then .NewshellLog~event('PROFILE' p '(set)')
  return self

::method profile class
  expose chosen
  if chosen \== '' then return chosen
  p = value('NEWSHELL_PROFILE',, 'ENVIRONMENT')~upper
  if p == 'HOST' | p == 'MI' then return p
  if \.File~new('/bin/sh')~exists, \.File~new('/usr/bin/sh')~exists then return 'MI'
  return 'HOST'

::method onMi class
  return self~profile == 'MI'

/* the full path of a program, '' when it is not there; always '' on an MI */
::method which class
  use strict arg name
  if self~onMi then return ''
  do d over .Array~of('/usr/sbin', '/sbin', '/usr/bin', '/bin', '/usr/local/sbin', '/usr/local/bin')
    if .File~new(d'/'name)~isFile then return d'/'name
  end
  return ''

/* dev13: oorexx_process is loaded only when a host first needs it, so an MI kit can
   leave it out (no native process library on an MI). */
::method process class private
  expose processPkg
  if var('processPkg') then return processPkg
  processPkg = .context~package~loadPackage('Process.cls')
  return processPkg
::method processClass class private
  use strict arg name
  c = self~process~findClass(name)
  if c == .nil then raise syntax 93.900 array ('Process.cls has no' name 'class')
  return c

/* a ProcessSpec for argv; on an MI, refuse (nothing to run it with) */
::method spec class
  use strict arg argv
  if self~onMi then return .MiNoSpec~new(argv)
  return self~processClass('ProcessSpec')~new(argv)

/* run a ProcessSpec; on an MI, refuse */
::method run class
  expose spawned refused lastRefusal
  use strict arg spec, purpose = ''
  argv = spec~argv
  name = ''
  if argv~items >= 1 then name = filespec('name', argv[1]~string)
  if self~onMi then do
    refused += 1
    lastRefusal = name~strip
    if purpose \== '' then lastRefusal = lastRefusal 'for' purpose
    .NewshellLog~event('MI REFUSED program' lastRefusal)
    raise syntax 93.900 array ('MI profile: NewShell starts no programs here (wanted' lastRefusal')')
  end
  spawned += 1
  return self~processClass('ProcessRunner')~new~run(spec)

/* send a signal to a process: a system call, not a program, so allowed in both profiles */
::method signal class
  use strict arg pid, sig
  return self~processClass('ProcessRunner')~new~signal(pid, sig)

::method spawned class
  expose spawned
  return spawned
::method refused class
  expose refused
  return refused
::method lastRefusal class
  expose lastRefusal
  return lastRefusal

/* what ~spec gives on an MI: it holds the argv and any setting, so the caller's code
   runs unchanged up to ~run, which refuses with the program's name */
::class MiNoSpec
::method init
  expose argv
  use strict arg argv
::method argv
  expose argv
  return argv
::method unknown
  return .nil
