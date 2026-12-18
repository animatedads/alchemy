#!/usr/bin/env rexx
/* Host-local Hercules Services operator CLI.  Never controls another host. */
parse arg command rest
command = command~translate
apply = .false
if rest~wordpos('--apply') > 0 then apply = .true

instanceId = value('HERCULES_SERVICES_INSTANCE',, 'ENVIRONMENT')
if instanceId = '' then instanceId = 'ED209Z'
hostId = value('HERCULES_SERVICES_HOST',, 'ENVIRONMENT')
if hostId = '' then hostId = 'ED209C'
requestDir = value('HERCULES_SERVICES_REQUEST_DIR',, 'ENVIRONMENT')
serviceName = value('HERCULES_SERVICES_SYSTEMD_UNIT',, 'ENVIRONMENT')
iplDevice = value('HERCULES_SERVICES_IPL_DEVICE',, 'ENVIRONMENT')

select
  when instanceId~translate = 'ED209Z' & hostId~translate = 'ED209C' then do
    if requestDir = '' then requestDir = '/run/hercules-services/ED209Z'
    if serviceName = '' then serviceName = 'tk5-hercules-ed209c.service'
    if iplDevice = '' then iplDevice = '0150'
  end
  when instanceId~translate = 'ED209ZZ' & hostId~translate = 'ED209I' then do
    if requestDir = '' then requestDir = '/run/hercules-services/ED209ZZ'
    if serviceName = '' then serviceName = 'tk5-hercules-ed209i.service'
    if iplDevice = '' then iplDevice = '0150'
  end
  otherwise do
    if requestDir = '' | serviceName = '' | iplDevice = '' then do
      say 'ERROR: unknown instance/host pair; configure request dir, systemd unit and IPL device.'
      exit 78
    end
  end
end

caps = .set~of('hercules.observe')
if apply then do
  caps~put('hercules.control')
  caps~put('hercules.guest.lifecycle')
  caps~put('hercules.device.manage')
end

auth = .HerculesAuthority~new('local.operator', caps)
definition = .HerculesInstanceDefinition~new(instanceId, hostId, serviceName, requestDir, iplDevice)
registry = .HerculesLocalRegistry~new(hostId, auth)
registry~register(definition)
h = registry~instance(instanceId)
m = h~asMachine

select
  when command = 'STATUS' then say m~state
  when command = 'IDENTITY' then say m~id 'host=' || m~hostMachineId 'runtime=' || m~runtime
  when command = 'DEVICES' then call printDevices h~devices
  when command = 'DASD' then call printResources m~storage
  when command = 'TAPES' then call printResources m~removableMedia
  when command = 'START' then call printMutation m~powerOn, apply
  when command = 'STOP' then call printMutation m~powerOff, apply
  when command = 'RESTART' then call printMutation m~rebootRuntime, apply
  when command = 'BOOT' | command = 'IPL' then call printMutation m~boot, apply
  otherwise do
    say 'usage: herculesctl.rex STATUS|IDENTITY|DEVICES|DASD|TAPES|START|STOP|RESTART|BOOT [--apply]'
    exit 64
  end
end
exit 0

printDevices: procedure
  use strict arg devices
  do d over devices
    say d~address d~deviceClass d~nativeType d~state d~media
  end
  return

printResources: procedure
  use strict arg resources
  do r over resources
    say r~id r~kind r~state r~media
  end
  return

printMutation: procedure
  use strict arg result, apply
  if \apply then do
    say 'DENIED: mutation requires --apply'
    exit 77
  end
  say result~state 'rc=' || result~rc result~command
  if \result~ok then exit 1
  return

::requires '../src/HerculesServices.cls'
