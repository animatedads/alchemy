#!/usr/bin/env rexx
/* Live ED209C -> Hercules -> ED209Z observation qualification.
 * No fake backend is used.  HERCULES_SERVICES_REQUEST_DIR must point to the
 * request directory serviced by the live HerculesResidentAgent.
 */
parse arg evidenceFile
instanceId = value('HERCULES_SERVICES_INSTANCE',, 'ENVIRONMENT')
if instanceId = '' then instanceId = 'ED209Z'
hostId = value('HERCULES_SERVICES_HOST',, 'ENVIRONMENT')
if hostId = '' then hostId = 'ED209C'
requestDir = value('HERCULES_SERVICES_REQUEST_DIR',, 'ENVIRONMENT')
serviceName = value('HERCULES_SERVICES_SYSTEMD_UNIT',, 'ENVIRONMENT')
if serviceName = '' then serviceName = 'tk5-hercules-ed209c.service'
iplDevice = value('HERCULES_SERVICES_IPL_DEVICE',, 'ENVIRONMENT')
if iplDevice = '' then iplDevice = '0150'
runId = value('HERCULES_QUAL_RUN_ID',, 'ENVIRONMENT')
if runId = '' then runId = date('S') || '-' || time('L')
transactionId = runId || '-DEVLIST'

if requestDir = '' then do
  say 'FAIL LIVE_HERCULES request directory not configured'
  exit 78
end
if stream(requestDir || '/agent.ready', 'C', 'QUERY EXISTS') = '' then do
  say 'FAIL LIVE_HERCULES resident agent ready marker missing'
  exit 69
end

logger = .HerculesManagementLogger~new('hercules-live-qualification')
details = .directory~new
details['host'] = hostId
details['guest'] = instanceId
details['request_dir'] = requestDir
logger~emit('LIVE_DEVLIST', 'REQUEST', instanceId, '', runId, transactionId, details)

caps = .set~of('hercules.observe')
auth = .HerculesAuthority~new('live.acceptance', caps)
definition = .HerculesInstanceDefinition~new(instanceId, hostId, serviceName, requestDir, iplDevice)
registry = .HerculesLocalRegistry~new(hostId, auth)
registry~register(definition)
instance = registry~instance(instanceId)

processState = instance~processState
logger~emit('LIVE_PROCESS_STATE', 'OBSERVE', instanceId, processState, runId, transactionId, details)
if processState <> 'RUNNING' then do
  logger~emit('LIVE_DEVLIST', 'ERROR', instanceId, 'PROCESS_NOT_RUNNING', runId, transactionId, details)
  call dumpEvents logger, evidenceFile
  say 'FAIL LIVE_HERCULES process=' || processState
  exit 1
end

devices = instance~devices
details['device_count'] = devices~items
logger~emit('LIVE_DEVLIST', 'RESULT', instanceId, 'DEVICE_COUNT=' || devices~items, runId, transactionId, details)
if devices~items = 0 then do
  logger~emit('LIVE_DEVLIST', 'ERROR', instanceId, 'NO_DEVICES', runId, transactionId, details)
  call dumpEvents logger, evidenceFile
  say 'FAIL LIVE_HERCULES no devices returned by live resident agent'
  exit 1
end

found0480 = .false
foundTape = .false
do d over devices
  if d~address = '0480' then do
    found0480 = .true
    if d~isTape then foundTape = .true
  end
end
if \found0480 then do
  logger~emit('LIVE_DEVLIST', 'ERROR', instanceId, 'DEVICE_0480_MISSING', runId, transactionId, details)
  call dumpEvents logger, evidenceFile
  say 'FAIL LIVE_HERCULES expected device 0480 missing'
  exit 1
end
if \foundTape then do
  logger~emit('LIVE_DEVLIST', 'ERROR', instanceId, 'DEVICE_0480_NOT_TAPE', runId, transactionId, details)
  call dumpEvents logger, evidenceFile
  say 'FAIL LIVE_HERCULES device 0480 not classified as tape'
  exit 1
end

logger~emit('LIVE_DEVLIST', 'COMMIT', instanceId, 'PASS', runId, transactionId, details)
call dumpEvents logger, evidenceFile
say 'PASS LIVE_HERCULES host=' || hostId 'guest=' || instanceId 'devices=' || devices~items 'tape0480=TRUE'
exit 0

dumpEvents: procedure
  use strict arg logger, evidenceFile
  if evidenceFile = '' then return
  events = logger~target~events
  do e over events
    p = e~payload
    line = 'point=' || e~point || '|operation=' || p['operation'] || '|phase=' || p['phase'] || '|instance=' || p['instance_id'] || '|result=' || p['result'] || '|run_id=' || p['run_id'] || '|transaction_id=' || p['transaction_id']
    call lineout evidenceFile, line
  end
  call lineout evidenceFile
  return

::requires '../src/HerculesManagementCompatibility.cls'
