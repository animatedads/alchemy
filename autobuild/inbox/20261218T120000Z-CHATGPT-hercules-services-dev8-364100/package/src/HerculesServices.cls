/* HerculesServices.cls
 * hercules.services/1 -- host-local Hercules control and generic machine projection.
 * Reference deployments: ED209C -> ED209Z; ED209I -> ED209ZZ.
 * A production backend never controls a different host.
 */

::class HerculesAuthority public
::method init public
  expose capabilities principal
  use strict arg principal = 'anonymous', capabilities = (.set~new)
::attribute principal get
::method allows public
  expose capabilities
  use strict arg capability
  return capabilities~hasIndex(capability~string)
::method require public
  use strict arg capability
  if \self~allows(capability) then raise syntax 88.900 array('AUTHORITY_DENIED:' capability)
  return .true

::class HerculesCommandResult public
::method init public
  expose command rc lines state evidence
  use strict arg command, rc = 0, lines = (.array~new), state = 'COMPLETED', evidence = (.directory~new)
::attribute command get
::attribute rc get
::attribute lines get
::attribute state get
::attribute evidence get
::method ok public
  expose rc state
  return rc = 0 & state = 'COMPLETED'

::class HerculesDevice public
::method init public
  expose address nativeType deviceClass state media description nativeEvidence
  use strict arg address, nativeType, deviceClass, state = 'ONLINE', media = '', description = '', nativeEvidence = (.directory~new)
::attribute address get
::attribute nativeType get
::attribute deviceClass get
::attribute state get
::attribute media get
::attribute description get
::attribute nativeEvidence get
::method isDasd public
  expose deviceClass
  return deviceClass = 'DASD'
::method isTape public
  expose deviceClass
  return deviceClass = 'TAPE'

::class HerculesDeviceParser public
::method classifyType class public
  use strict arg nativeType, description = ''
  t = nativeType~string~translate
  d = description~string~translate
  if wordpos(t, '2314 2311 3330 3350 3380 3390 9345') > 0 then return 'DASD'
  if wordpos(t, '3420 3480 3490 3590 8809') > 0 then return 'TAPE'
  if wordpos(t, '3270 3278 3279 1052') > 0 then return 'TERMINAL'
  if wordpos(t, '1403 3211') > 0 then return 'PRINTER'
  if wordpos(t, '2501 2540R') > 0 then return 'CARD_READER'
  if wordpos(t, '3525 2540P') > 0 then return 'CARD_PUNCH'
  if d~pos('DASD') > 0 | d~pos('CKD') > 0 | d~pos('FBA') > 0 then return 'DASD'
  if d~pos('TAPE') > 0 then return 'TAPE'
  if d~pos('CTCI') > 0 | d~pos('LCS') > 0 | d~pos('QETH') > 0 then return 'NETWORK'
  return 'OTHER'

::method _isHexAddress class private
  use strict arg token
  if token = '' | token~length > 4 then return .false
  return datatype(token, 'X')

::method fromDevlistLine class public
  use strict arg line
  text = line~strip
  if text = '' then return .nil
  /* Accept normal Hercules DEVLIST forms such as:
   * 0150 3390 ... filename
   * HHC02279I 0:0150 3390 ... filename
   */
  tokens = text~space(1)~makeArray(' ')
  address = ''
  nativeType = ''
  firstIndex = 0
  do i = 1 to tokens~items
    token = tokens[i]~strip('B', ',')
    candidate = token
    colon = candidate~lastPos(':')
    if colon > 0 then candidate = candidate~substr(colon + 1)
    candidate = candidate~strip('B', ':')
    if .HerculesDeviceParser~_isHexAddress(candidate) then do
      if i < tokens~items then do
        n = tokens[i + 1]~strip('B', ',:')
        if n <> '' then do
          address = candidate~right(4, '0')~translate
          nativeType = n~translate
          firstIndex = i
          leave
        end
      end
    end
  end
  if address = '' | nativeType = '' then return .nil
  class = .HerculesDeviceParser~classifyType(nativeType, text)
  media = ''
  if tokens~items > firstIndex + 1 then do
    candidate = tokens[tokens~items]
    if candidate~pos('/') > 0 | candidate~pos('.') > 0 then media = candidate
  end
  evidence = .directory~new
  evidence['source'] = 'HERCULES_DEVLIST'
  evidence['native_line'] = line
  return .HerculesDevice~new(address, nativeType, class, 'ONLINE', media, text, evidence)

::method parseDevlist class public
  use strict arg lines
  devices = .array~new
  do line over lines
    d = .HerculesDeviceParser~fromDevlistLine(line)
    if d \== .nil then devices~append(d)
  end
  return devices

/* Backend contract.  Production backends perform native operations;
 * fixtures implement this interface without touching a live emulator.
 */
::class HerculesBackend public
::method processState public abstract
::method startProcess public abstract
::method stopProcess public abstract
::method restartProcess public abstract
::method command public abstract

::class HerculesFixtureBackend public subclass HerculesBackend
::method init public
  expose running commands devices iplState
  running = .true
  commands = .array~new
  iplState = 'GUEST_READY'
  devices = .array~new
  devices~append('0:0009 3270 console')
  devices~append('0:0010 3270 operator-console')
  devices~append('0:0150 3390 CKD /srv/mvs/dasd/mvsres.150')
  devices~append('0:0151 3390 CKD /srv/mvs/dasd/work01.151')
  devices~append('0:0580 3420 TAPE /srv/mvs/tape/install.aws')
  devices~append('0:0700 CTCI network')
::attribute commands get
::method processState public
  expose running
  if running then return 'RUNNING'
  return 'STOPPED'
::method startProcess public
  expose running commands
  commands~append('PROCESS_START')
  running = .true
  return .HerculesCommandResult~new('PROCESS_START', 0)
::method stopProcess public
  expose running commands
  commands~append('PROCESS_STOP')
  running = .false
  return .HerculesCommandResult~new('PROCESS_STOP', 0)
::method restartProcess public
  expose running commands
  commands~append('PROCESS_RESTART')
  running = .true
  return .HerculesCommandResult~new('PROCESS_RESTART', 0)
::method command public
  expose commands devices iplState running
  use strict arg command
  commands~append(command)
  c = command~space(1)~translate
  if \running then return .HerculesCommandResult~new(command, 8, .array~of('Hercules process is stopped'), 'FAILED')
  if c = 'DEVLIST' then return .HerculesCommandResult~new(command, 0, devices)
  if c~left(3) = 'IPL' then do
    iplState = 'GUEST_RUNNING'
    return .HerculesCommandResult~new(command, 0, .array~of('IPL accepted'))
  end
  if c~left(2) = 'QD' then return .HerculesCommandResult~new(command, 0, .array~of('DASD query fixture'))
  if c~left(7) = 'DEVINIT' then return .HerculesCommandResult~new(command, 0, .array~of('Device initialized'))
  return .HerculesCommandResult~new(command, 0, .array~of('OK'))

::class HerculesInstance public
::method init public
  expose id host backend authority defaultIplDevice
  use strict arg id, host, backend, authority, defaultIplDevice = '0150'
::attribute id get
::attribute host get
::attribute defaultIplDevice get

::method processState public
  expose backend authority
  authority~require('hercules.observe')
  return backend~processState

::method start public
  expose backend authority
  authority~require('hercules.control')
  return backend~startProcess

::method stop public
  expose backend authority
  authority~require('hercules.control')
  return backend~stopProcess

::method restart public
  expose backend authority
  authority~require('hercules.control')
  return backend~restartProcess

::method ipl public
  expose backend authority defaultIplDevice
  use strict arg device = (defaultIplDevice), clear = .false
  authority~require('hercules.guest.lifecycle')
  command = 'ipl'
  if clear then command = 'iplc'
  command = command device
  return backend~command(command)

::method rawCommand public
  expose backend authority
  use strict arg command
  authority~require('hercules.raw-command')
  return backend~command(command)

/* Preserve the command outcome alongside the inventory. An empty successful
 * inventory and a failed observation have different meanings to callers. */
::method deviceObservation public
  expose backend authority
  authority~require('hercules.observe')
  commandResult = backend~command('devlist')
  observation = .directory~new
  observation['result'] = commandResult
  observation['devices'] = .array~new
  observation['complete'] = commandResult~ok
  if commandResult~ok then observation['devices'] = .HerculesDeviceParser~parseDevlist(commandResult~lines)
  return observation

::method devices public
  return self~deviceObservation['devices']

::method dasd public
  all = self~devices
  out = .array~new
  do d over all
    if d~isDasd then out~append(d)
  end
  return out

::method tapes public
  all = self~devices
  out = .array~new
  do d over all
    if d~isTape then out~append(d)
  end
  return out

::method device public
  use strict arg address
  target = address~string~right(4, '0')~translate
  do d over self~devices
    if d~address = target then return d
  end
  return .nil

::method queryDasd public
  expose backend authority
  use strict arg address
  authority~require('hercules.observe')
  return backend~command('qd' address)

::method mountMedia public
  expose backend authority
  use strict arg address, mediaReference
  authority~require('hercules.device.manage')
  /* The caller supplies an already-authorised local presentation path/reference.
   * Storage Fabric owns the bytes.  Hercules Services only performs presentation.
   */
  return backend~command('devinit' address mediaReference)

::method ejectMedia public
  expose backend authority
  use strict arg address
  authority~require('hercules.device.manage')
  return backend~command('devinit' address '*')

::method asMachine public
  return .VirtualMachineProjection~new(self)

/* One configured host-local Hercules instance. */
::class HerculesInstanceDefinition public
::method init public
  expose id host serviceName requestDir defaultIplDevice
  use strict arg id, host, serviceName, requestDir, defaultIplDevice = '0150'
::attribute id get
::attribute host get
::attribute serviceName get
::attribute requestDir get
::attribute defaultIplDevice get

/* Host-local registry.  A production registry refuses an instance that belongs
 * to another host.  Cross-host composition belongs above Hercules Services. */
::class HerculesLocalRegistry public
::method init public
  expose localHost authority definitions systemctlPrefix
  use strict arg localHost, authority, systemctlPrefix = 'sudo -n systemctl'
  definitions = .directory~new
::attribute localHost get

::method register public
  expose definitions
  use strict arg definition
  definitions[definition~id~translate] = definition
  return self

::method definitions public
  expose definitions
  out = .array~new
  do key over definitions
    out~append(definitions[key])
  end
  return out

::method definition public
  expose definitions
  use strict arg id
  key = id~translate
  if \definitions~hasIndex(key) then return .nil
  return definitions[key]

::method instance public
  expose localHost authority systemctlPrefix
  use strict arg id
  d = self~definition(id)
  if d == .nil then raise syntax 88.900 array('UNKNOWN_HERCULES_INSTANCE:' id)
  if d~host~translate <> localHost~translate then
    raise syntax 88.900 array('REMOTE_INSTANCE_NOT_LOCAL:' id ':' d~host ':' localHost)
  transport = .HerculesFileAgentTransport~new(d~requestDir, 10)
  backend = .HerculesLocalBackend~new(d~serviceName, transport, systemctlPrefix, localHost)
  return .HerculesInstance~new(d~id, d~host, backend, authority, d~defaultIplDevice)

/* Backend-neutral collection of normalized machines from multiple hosts. */
::class MachineFleet public
::method init public
  expose machines
  machines = .directory~new
::method register public
  expose machines
  use strict arg machine
  machines[machine~id~translate] = machine
  return self
::method machine public
  expose machines
  use strict arg id
  key = id~translate
  if \machines~hasIndex(key) then return .nil
  return machines[key]
::method ids public
  expose machines
  out = .array~new
  do key over machines
    out~append(machines[key]~id)
  end
  return out

::class MachineStorageResource public
::method init public
  expose id kind state media native
  use strict arg id, kind, state, media = '', native = (.directory~new)
::attribute id get
::attribute kind get
::attribute state get
::attribute media get
::attribute native get

::class VirtualMachineProjection public
::method init public
  expose instance
  use strict arg instance
::method id public
  expose instance
  return instance~id
::method hostMachineId public
  expose instance
  return instance~host
::method runtime public
  return 'HERCULES'
::method state public
  expose instance
  ps = instance~processState
  if ps = 'RUNNING' then return 'RUNNING'
  if ps = 'STOPPED' then return 'STOPPED'
  return 'UNKNOWN'
::method capabilities public
  return .array~of('POWER', 'BOOT', 'BLOCK_STORAGE', 'REMOVABLE_MEDIA', 'CONSOLE')
::method powerOn public
  expose instance
  return instance~start
::method powerOff public
  expose instance
  return instance~stop
::method rebootRuntime public
  expose instance
  return instance~restart
::method boot public
  expose instance
  use strict arg options = (.directory~new)
  clear = .false
  if options~hasIndex('clear') then clear = options['clear']
  return instance~ipl(instance~defaultIplDevice, clear)
::method storage public
  expose instance
  out = .array~new
  do d over instance~dasd
    native = .directory~new
    native['provider'] = 'HERCULES'
    native['device_address'] = d~address
    native['device_type'] = d~nativeType
    native['evidence'] = d~nativeEvidence
    out~append(.MachineStorageResource~new('disk-' || d~address, 'BLOCK_STORAGE', d~state, d~media, native))
  end
  return out
::method removableMedia public
  expose instance
  out = .array~new
  do d over instance~tapes
    native = .directory~new
    native['provider'] = 'HERCULES'
    native['device_address'] = d~address
    native['device_type'] = d~nativeType
    native['evidence'] = d~nativeEvidence
    out~append(.MachineStorageResource~new('media-' || d~address, 'REMOVABLE_MEDIA', d~state, d~media, native))
  end
  return out

/* Production host-local backend. Process lifecycle is owned by local systemd;
 * Hercules commands are sent to the local resident-agent transport.
 */
::class HerculesLocalBackend public subclass HerculesBackend
::method init public
  expose serviceName commandTransport systemctlPrefix hostId
  use strict arg serviceName, commandTransport, systemctlPrefix = 'sudo -n systemctl', hostId = ''
  discard = self~_validateServiceName(serviceName)
::attribute hostId get

::method _validateServiceName private
  use strict arg name
  allowed = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.@-'
  if name = '' then raise syntax 88.900 array('BAD_SERVICE_NAME')
  do i = 1 to name~length
    if allowed~pos(name~substr(i, 1)) = 0 then raise syntax 88.900 array('BAD_SERVICE_NAME')
  end
  return .true

::method _systemctl private
  expose serviceName systemctlPrefix
  use strict arg verb
  if wordpos(verb, 'start stop restart') = 0 then raise syntax 88.900 array('BAD_SYSTEMCTL_VERB')
  command = systemctlPrefix verb serviceName
  address system command
  localRc = rc
  evidence = .directory~new
  evidence['source'] = 'SYSTEMD'
  evidence['service'] = serviceName
  evidence['verb'] = verb
  if localRc = 0 then return .HerculesCommandResult~new('PROCESS_' || verb~translate, 0, .array~new, 'COMPLETED', evidence)
  return .HerculesCommandResult~new('PROCESS_' || verb~translate, localRc, .array~new, 'FAILED', evidence)

::method processState public
  expose serviceName systemctlPrefix
  command = systemctlPrefix 'is-active --quiet' serviceName
  address system command
  localRc = rc
  if localRc = 0 then return 'RUNNING'
  /* systemctl uses non-zero for inactive, failed and unknown; retain an
   * intentionally conservative projection here.  Detailed supervisor evidence
   * belongs in the observation adapter. */
  return 'STOPPED'

::method startProcess public
  return self~_systemctl('start')
::method stopProcess public
  return self~_systemctl('stop')
::method restartProcess public
  return self~_systemctl('restart')
::method command public
  expose commandTransport
  use strict arg command
  return commandTransport~execute(command)

/* Compatibility name retained for dev1 callers. */
::class HerculesEd209Backend public subclass HerculesLocalBackend

::class HerculesFileAgentTransport public
::method init public
  expose requestDir timeoutSeconds sequence
  use strict arg requestDir, timeoutSeconds = 10
  call RxFuncAdd 'SysLoadFuncs', 'rexxutil', 'SysLoadFuncs'
  call SysLoadFuncs
  sequence = 0
::method _requestId private
  expose sequence
  sequence += 1
  stamp = date('S') || '-' || time('L')
  stamp = stamp~changestr(':', '')~changestr('.', '')
  return stamp || '-' || sequence
::method execute public
  expose requestDir timeoutSeconds
  use strict arg command
  id = self~_requestId
  req = requestDir || '/' || id || '.req'
  rsp = requestDir || '/' || id || '.rsp'
  tmp = requestDir || '/.' || id || '.tmp'
  call lineout tmp, command
  call lineout tmp
  /* Same-filesystem rename makes request publication atomic. */
  call SysFileMove tmp, req
  waited = 0
  do while stream(rsp, 'C', 'QUERY EXISTS') = ''
    if waited >= timeoutSeconds then do
      evidence = .directory~new
      evidence['source'] = 'INTEGRATED_REXX_AGENT'
      evidence['request_id'] = id
      return .HerculesCommandResult~new(command, 124, .array~of('resident-agent timeout'), 'TIMED_OUT', evidence)
    end
    call SysSleep 0.05
    waited += 0.05
  end
  lines = .array~new
  first = linein(rsp)
  nativeRc = 8
  if first~left(3) = 'RC=' then nativeRc = first~substr(4)
  do while lines(rsp) > 0
    lines~append(linein(rsp))
  end
  call stream rsp, 'C', 'CLOSE'
  call SysFileDelete rsp
  evidence = .directory~new
  evidence['source'] = 'INTEGRATED_REXX_AGENT'
  evidence['request_id'] = id
  state = 'COMPLETED'
  if nativeRc <> 0 then state = 'FAILED'
  return .HerculesCommandResult~new(command, nativeRc, lines, state, evidence)
