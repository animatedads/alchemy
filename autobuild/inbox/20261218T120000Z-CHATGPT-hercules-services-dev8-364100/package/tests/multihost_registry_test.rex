#!/usr/bin/env rexx
caps = .set~of('hercules.observe', 'hercules.control', 'hercules.guest.lifecycle', 'hercules.device.manage')
auth = .HerculesAuthority~new('qualification.operator', caps)

z = .HerculesInstance~new('ED209Z', 'ED209C', .HerculesFixtureBackend~new, auth, '0150')~asMachine
zz = .HerculesInstance~new('ED209ZZ', 'ED209I', .HerculesFixtureBackend~new, auth, '0150')~asMachine
fleet = .MachineFleet~new
fleet~register(z)
fleet~register(zz)

call assertEqual 2, fleet~ids~items, 'fleet size'
call assertEqual 'ED209C', fleet~machine('ED209Z')~hostMachineId, 'ED209Z host'
call assertEqual 'ED209I', fleet~machine('ED209ZZ')~hostMachineId, 'ED209ZZ host'
call assertEqual 'HERCULES', fleet~machine('ED209ZZ')~runtime, 'generic runtime'
call assertEqual 2, fleet~machine('ED209ZZ')~storage~items, 'generic storage survives host split'

local = .HerculesLocalRegistry~new('ED209C', auth, '/bin/true')
local~register(.HerculesInstanceDefinition~new('ED209Z', 'ED209C', 'z.service', '/tmp/z', '0150'))
local~register(.HerculesInstanceDefinition~new('ED209ZZ', 'ED209I', 'zz.service', '/tmp/zz', '0150'))
call assertEqual 'ED209Z', local~instance('ED209Z')~id, 'local instance accepted'
call assertRemoteDenied local, 'ED209ZZ', 'remote instance rejected'

say 'PASS multi-host registry + normalized fleet'
exit 0

assertEqual: procedure
  use strict arg expected, actual, label
  if expected <> actual then do
    say 'FAIL' label 'expected='expected 'actual='actual
    exit 2
  end
  return

assertRemoteDenied: procedure
  use strict arg registry, id, label
  signal on syntax name denied
  discard = registry~instance(id)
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
