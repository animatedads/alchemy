/* ShellMi.cls - a machine instance (MI) as shell objects (newshell v0.1-dev12)
   Architecture: Tom Dyer (12 December 2026): "work on newshell ... so we can use
   newshell on mi effectively". An MI is stripped Linux with ooRexx and no shell:
   everything here reads /proc and /sys, or asks the MI runtime. Nothing starts a
   program (ShellPlatform refuses on an MI).
   Coding: Claude (Opus 5.5).

   mi = .Mi~new                        -- this MI (the runtime from .local['NEWSHELL.MI.RUNTIME'])
   mi~~table                           name, mu, incarnation, zone, profile, kernel, uptimeSeconds
   mi~computer~processes~~table        /proc (in the MI's own PID namespace: only its own)
   mi~net~interfaces~~table            /sys/class/net; addresses and routes from /proc/net
   mi~storage~mounts~~table            mountinfo + statvfs (native providers, ChatGPT)
   mi~files~~table                     the MI's own root (FileSystem)
   mi~services~~table                  the grid services this MI holds, from the runtime
   mi~context                          what a job may know: names, never addresses

   The runtime is whatever runs the MI (the RexxOS MI, or the grid emulator's MI). It
   answers two messages: context (a Directory: mi, mu, incarnation, location, zone,
   service, root) and services (an Array of Directories: name, role, state, epoch).
   Without a runtime an MI still answers from /proc; name is the hostname and
   services is empty, with error saying why. */
::requires 'ShellObject.cls'
::requires 'ShellLog.cls'
::requires 'ShellPlatform.cls'
::requires 'Computer.cls'
::requires 'ShellNet.cls'
::requires 'ShellSystem.cls'
::requires 'FileSystem.cls'

::class Mi public inherit ShellObject
::constant SHELL_HELP "mi~computer (processes, memory), mi~net (Network: interfaces, addresses, routes, listening; read from /proc and /sys), mi~storage (Storage: mounts and free space without df), mi~files (FileSystem on the MI's root), mi~services (the grid services this MI holds: name, role, state, epoch), mi~context (names, never addresses). An MI starts no programs. Start with mi~~table and mi~services~~table."
::method init
  expose runtime
  use strict arg runtime = .nil
  if runtime == .nil then runtime = .local['NEWSHELL.MI.RUNTIME']
::method runtime private
  expose runtime
  return runtime
::method context
  expose runtime
  if runtime == .nil then do
    c = .Directory~new
    c['mi'] = self~hostname; c['mu'] = ''; c['incarnation'] = ''; c['location'] = ''
    c['zone'] = ''; c['service'] = ''; c['root'] = '/'
    return c
  end
  return runtime~context~copy
::method name
  return self~context['mi']
::method mu
  return self~context['mu']
::method incarnation
  return self~context['incarnation']
::method zone
  return self~context['zone']
::method profile
  return .ShellPlatform~profile
::method hostname
  return readOne('/proc/sys/kernel/hostname')
::method kernel
  return readOne('/proc/sys/kernel/osrelease')
::method uptimeSeconds
  return readOne('/proc/uptime')~word(1)
::method computer
  return .Computer~new
::method net
  return .Network~new
::method storage
  return .Storage~new
::method files
  r = self~context['root']
  if r == .nil | r == '' then r = '/'
  return .FileSystem~new(r)
::method services
  expose runtime
  return .MiServices~new(runtime)
::method identity
  return 'mi:'self~name':'self~incarnation
/* what an agent's proposal may reach from mi (ProposalCheck follows two levels) */
::method relatedSamples
  ps = .Computer~new~processes~items
  samples = .Array~of(.Array~of('mi~computer', .Computer~new), .Array~of('mi~net', .Network~new), -
                      .Array~of('mi~storage', .Storage~new), .Array~of('mi~files', self~files), -
                      .Array~of('mi~services', .MiServices~sample), -
                      .Array~of('each mi~services~items item', .MiService~new('SVC.ACCOUNTS', 'LIVE', 'RUNNING', 4)), -
                      .Array~of('each mi~storage~mounts item', .StorageRow~new('/dev/vda1', 1024, 512, 512, 50, '/')))
  if ps~items > 0 then samples~append(.Array~of('each mi~computer~processes item', ps[1]))
  return samples
::method fields
  return .Array~of('name', 'mu', 'incarnation', 'zone', 'profile', 'kernel', 'uptimeSeconds')

::class MiServices public inherit ShellObject
::constant SHELL_HELP "The grid services this MI holds, from its runtime: name, role (LIVE or SPARE), state, epoch. ok is 0 when there is no runtime to ask (error says why)."
::method sample class
  return self~new(.nil)
::method init
  expose rows error
  use strict arg runtime
  rows = .Array~new; error = ''
  if runtime == .nil then do; error = 'no MI runtime (.local NEWSHELL.MI.RUNTIME is not set)'; return; end
  if \runtime~hasMethod('services') then do; error = 'the MI runtime does not list its services'; return; end
  do d over runtime~services
    rows~append(.MiService~new(d['name'], d['role'], d['state'], d['epoch']))
  end
::method ok
  expose error
  return error == ''
::method error
  expose error
  return error
::method items
  expose rows
  return rows
::method count
  expose rows
  return rows~items
::method asTable
  expose rows error
  if error \== '' then return 'error  'error
  return .ShellCollection~new(rows)~asTable
::method fields
  return .Array~of('count', 'ok', 'error')

::class MiService public inherit ShellObject
::method init
  expose name role state epoch
  use strict arg name, role, state, epoch
::method name
  expose name
  return name
::method role
  expose role
  return role
::method state
  expose state
  return state
::method epoch
  expose epoch
  return epoch
::method identity
  expose name
  return 'service:'name
::method fields
  return .Array~of('name', 'role', 'state', 'epoch')
