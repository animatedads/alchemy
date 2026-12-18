#!/usr/bin/env rexx
parse arg fakeSystemctl requestDir

transport = .HerculesFileAgentTransport~new(requestDir, 3)
backend = .HerculesEd209Backend~new('tk5-hercules-ed209c.service', transport, fakeSystemctl)
caps = .set~of('hercules.observe', 'hercules.control', 'hercules.guest.lifecycle', 'hercules.device.manage')
h = .HerculesInstance~new('ED209Z', 'ED209C', backend, .HerculesAuthority~new('seam.test', caps), '0150')

call assertEqual 'RUNNING', h~processState, 'systemd process state'
call assertTrue h~start~ok, 'systemd start'
call assertTrue h~restart~ok, 'systemd restart'
call assertEqual 2, h~dasd~items, 'agent DEVLIST DASD classification'
call assertEqual 1, h~tapes~items, 'agent DEVLIST tape classification'
call assertTrue h~ipl~ok, 'agent IPL'
call assertTrue h~mountMedia('0580', '/srv/mvs/tape/test.aws')~ok, 'agent DEVINIT'
call assertTrue h~stop~ok, 'systemd stop'

say 'PASS production backend seams'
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

::requires '../src/HerculesServices.cls'
