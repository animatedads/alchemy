/* NoShellGuard.cls -- dev16 (NS02, NS03): a Security Manager that refuses
 * COMMAND, installed on Cornerman's own packages, so any shell call in the
 * service fails the test that reaches it. Cornerman runs in a RexxOS MI,
 * which has no shell.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-09. */

::class CmNoShellGuard public
::constant module_version "0.1-dev16"
::constant module_lastChanged "2026-12-09"
::attribute refused get
::method init
  expose refused seen
  refused = .array~new
  seen = .identityTable~new
::method installUnder
  /* every package reachable from top whose file is in dir, but the keys tool */
  expose seen
  use strict arg top, dir
  n = 0
  do p over top~importedPackages
    if seen~hasIndex(p) then iterate
    seen[p] = .true
    name = p~name
    if name~pos(dir) = 1 & name~right(4) = '.cls' & filespec('name', name) \= 'CornermanKeys.cls' then do
      p~setSecurityManager(self)
      n = n + 1
    end
    n = n + self~installUnder(p, dir)
  end
  return n
::method listText
  expose refused
  if refused~items = 0 then return ''
  return ':' refused~makeString('L', ' | ')
::method command
  expose refused
  use arg info
  refused~append(info~command)
  raise syntax 98.948 array('COMMAND refused: Cornerman runs in a RexxOS MI, which has no shell')
::method unknown
  return 0
