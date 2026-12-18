#!/usr/bin/env rexx
caps = .set~of('hercules.observe', 'hercules.control', 'hercules.guest.lifecycle', 'hercules.device.manage')
auth = .HerculesAuthority~new('qualification.operator', caps)
logger = .HerculesManagementLogger~new('management-qualification')
management = .HerculesManagementService~new(logger)

zInstance = .HerculesInstance~new('ED209Z', 'ED209C', .HerculesFixtureBackend~new, auth, '0150')
zzInstance = .HerculesInstance~new('ED209ZZ', 'ED209I', .HerculesFixtureBackend~new, auth, '0150')
z = management~registerInstance(zInstance)
zz = management~registerInstance(zzInstance)

call assertEqual 2, management~cpcs~items, 'two CPC/host projections'
call assertEqual 'ED209C', management~cpc('ED209C')~hostMachineId, 'CPC host identity'
call assertEqual 'ED209Z-default', z~profile~id, 'default profile'
call assertEqual 'HERCULES', z~profile~runtime, 'partition runtime'
call assertEqual 'RUNNING', z~state, 'partition state'

services = .MvsServiceDirectory~new
services~register(.MvsManagedService~new('QUEUE', 'READY', 'mvs.alchemy/1', .array~of('PUT','GET','DEPTH')))
services~register(.MvsManagedService~new('DB2P', 'READY', 'mvs.alchemy/1', .array~of('OPEN','SQL','COMMIT','ROLLBACK')))
services~register(.MvsManagedService~new('SMTP', 'READY', 'mvs.alchemy/1', .array~of('SUBMIT')))
services~register(.MvsManagedService~new('IMAP', 'READY', 'mvs.alchemy/1', .array~of('SELECT','FETCH')))
services~register(.MvsManagedService~new('PATH', 'READY', 'mvs.alchemy/1', .array~of('OPEN','READ','WRITE','APPEND','STAT','LIST')))
zosmf = .MvsZosmfCompatibilitySystem~new('ED209Z', z, services, logger)
call assertEqual 5, zosmf~services~items, 'service inventory'
call assertEqual 'READY', zosmf~service('DB2P')~state, 'DB2P projection'
call assertEqual 'ED209Z', zosmf~summary['system'], 'system summary'

/* Every registration is evidence-bearing. */
if logger~target~count < 2 then do
  say 'FAIL logging events expected >=2 actual='logger~target~count
  exit 2
end

say 'PASS management compatibility + Logging v0.7 integration'
exit 0

assertEqual: procedure
  use strict arg expected, actual, label
  if expected <> actual then do
    say 'FAIL' label 'expected='expected 'actual='actual
    exit 2
  end
  return

::requires '../src/HerculesManagementCompatibility.cls'
