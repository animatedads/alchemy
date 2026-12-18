#!/usr/bin/env rexx

caps = .set~of('hercules.observe', 'hercules.control', 'hercules.guest.lifecycle', 'hercules.device.manage', 'hercules.raw-command')
auth = .HerculesAuthority~new('qualification.operator', caps)
backend = .HerculesFixtureBackend~new
h = .HerculesInstance~new('ED209Z', 'ED209C', backend, auth, '0150')

call assertEqual 'RUNNING', h~processState, 'process state'
observation = h~deviceObservation
call assertTrue observation['complete'], 'successful inventory is complete'
call assertEqual 0, observation['result']~rc, 'inventory command result'
call assertEqual 6, observation['devices']~items, 'observed device count'
call assertEqual 6, h~devices~items, 'device count'
call assertEqual 2, h~dasd~items, 'DASD count'
call assertEqual 1, h~tapes~items, 'tape count'
call assertEqual '3390', h~device('0150')~nativeType, 'DASD type'
call assertEqual '3420', h~device('0580')~nativeType, 'tape type'
call assertTrue h~queryDasd('0150')~ok, 'QD result'
call assertTrue h~mountMedia('0580', '/srv/mvs/tape/new.aws')~ok, 'mount media'
call assertTrue h~ejectMedia('0580')~ok, 'eject media'
call assertTrue h~ipl('0150')~ok, 'IPL'

m = h~asMachine
call assertEqual 'ED209Z', m~id, 'generic machine id'
call assertEqual 'ED209C', m~hostMachineId, 'generic host id'
call assertEqual 'HERCULES', m~runtime, 'generic runtime'
call assertEqual 2, m~storage~items, 'generic block storage'
call assertEqual 1, m~removableMedia~items, 'generic removable media'
call assertEqual 'BLOCK_STORAGE', m~storage[1]~kind, 'generic disk kind'
call assertEqual 'REMOVABLE_MEDIA', m~removableMedia[1]~kind, 'generic tape kind'
call assertTrue m~boot~ok, 'generic boot maps to IPL'

call assertTrue m~powerOff~ok, 'generic power off'
call assertEqual 'STOPPED', m~state, 'generic stopped state'
call assertTrue m~powerOn~ok, 'generic power on'
call assertEqual 'RUNNING', m~state, 'generic running state'

observerCaps = .set~of('hercules.observe')
observer = .HerculesInstance~new('ED209Z', 'ED209C', backend, .HerculesAuthority~new('automation.codex', observerCaps), '0150')
call assertEqual 2, observer~asMachine~storage~items, 'observer can inventory storage'
call assertDenied observer, 'observer cannot stop'

backend~stopProcess
failedObservation = h~deviceObservation
call assertTrue \failedObservation['complete'], 'failed inventory is incomplete'
call assertEqual 8, failedObservation['result']~rc, 'failure result retained'
call assertEqual 0, failedObservation['devices']~items, 'no invented devices on failure'
backend~startProcess

say 'PASS hercules.services/1 fixture + generic projection'
exit 0

assertEqual: procedure
  use strict arg expected, actual, label
  if expected <> actual then do
    say 'FAIL' label 'expected='expected 'actual='actual
    exit 2
  end
  return

assertTrue: procedure
  use strict arg value, label
  if \value then do
    say 'FAIL' label
    exit 2
  end
  return

assertDenied: procedure
  use strict arg instance, label
  signal on syntax name denied
  discard = instance~stop
  signal off syntax
  say 'FAIL' label '- operation unexpectedly allowed'
  exit 2
denied:
  signal off syntax
  if condition('C') <> 'SYNTAX' then do
    say 'FAIL' label '- wrong condition:' condition('C')
    exit 2
  end
  return
::requires '../src/HerculesServices.cls'
