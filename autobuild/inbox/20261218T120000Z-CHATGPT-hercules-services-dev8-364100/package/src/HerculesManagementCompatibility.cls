/* HerculesManagementCompatibility.cls
 * hercules.management/0.1 -- compatibility projections inspired by modern
 * IBM HMC/PR-SM and z/OSMF management models, backed by Hercules Services and
 * MVS Alchemy Services.  This is not IBM PR/SM, HMC or z/OSMF code.
 *
 * Boundary:
 *   HMC-ish projection -> Hercules Services authority/control objects
 *   z/OSMF-ish projection -> guest/service directory supplied by MVS Alchemy
 *
 * Logging:
 *   ooRexx Logging v0.7 is mandatory for the managed service.  The logger
 *   emits structured Directory payloads carrying run/transaction identity.
 */

::class HerculesManagementLogSubject public
::method event public
  use strict arg payload
  return payload

::class HerculesManagementLogger public
::method init public
  expose service target subject logger
  use strict arg serviceId = 'hercules-management', suppliedService = .nil, suppliedTarget = .nil
  if suppliedService == .nil then service = .LogService~new(serviceId)
  else service = suppliedService
  if suppliedTarget == .nil then target = .LogMemoryTarget~new('management-memory', .Log~INTERNAL)
  else target = suppliedTarget
  if suppliedService == .nil | suppliedTarget \== .nil then service~addTarget(target)
  subject = .HerculesManagementLogSubject~new
  rule = .LogRule~new('hercules-management-event', 'hercules.management', -
      'HerculesManagementLogSubject', 'event', .Log~INTERNAL, .Log~INTERNAL, -
      .Log~INFO, .nil, .array~of(target~name), .array~new)
  service~addRule(rule)
  logger = service~loggerFor(subject, 'event', .array~new, .Log~INTERNAL)

::attribute service get
::attribute target get

::method emit public
  expose logger
  use strict arg operation, phase, instanceId = '', result = '', runId = '', transactionId = '', details = (.directory~new)
  payload = .directory~new
  payload['api'] = 'hercules.management/0.1'
  payload['operation'] = operation
  payload['phase'] = phase
  payload['instance_id'] = instanceId
  payload['result'] = result
  payload['run_id'] = runId
  payload['transaction_id'] = transactionId
  payload['details'] = details
  return logger~log(.Log~INFO, payload, operation || '.' || phase)

::class HerculesPartitionProfile public
::method init public
  expose id instanceId hostMachineId runtime defaultIplDevice metadata
  use strict arg id, instanceId, hostMachineId, runtime = 'HERCULES', defaultIplDevice = '', metadata = (.directory~new)
::attribute id get
::attribute instanceId get
::attribute hostMachineId get
::attribute runtime get
::attribute defaultIplDevice get
::attribute metadata get

::class HerculesManagedPartition public
::method init public
  expose instance profile logger
  use strict arg instance, profile, logger
::attribute id get
  expose instance
  return instance~id
::attribute hostMachineId get
  expose instance
  return instance~host
::attribute profile get
::method state public
  expose instance
  return instance~asMachine~state
::method storage public
  expose instance
  return instance~asMachine~storage
::method removableMedia public
  expose instance
  return instance~asMachine~removableMedia
::method capabilities public
  expose instance
  return instance~asMachine~capabilities

::method activate public
  expose instance logger
  use strict arg runId = '', transactionId = ''
  logger~emit('PARTITION_ACTIVATE', 'REQUEST', instance~id, '', runId, transactionId)
  result = instance~start
  logger~emit('PARTITION_ACTIVATE', 'RESULT', instance~id, result~state, runId, transactionId)
  return result

::method deactivate public
  expose instance logger
  use strict arg runId = '', transactionId = ''
  logger~emit('PARTITION_DEACTIVATE', 'REQUEST', instance~id, '', runId, transactionId)
  result = instance~stop
  logger~emit('PARTITION_DEACTIVATE', 'RESULT', instance~id, result~state, runId, transactionId)
  return result

::method load public
  expose instance logger
  use strict arg clear = .false, runId = '', transactionId = ''
  details = .directory~new
  details['clear'] = clear
  details['device'] = instance~defaultIplDevice
  logger~emit('PARTITION_LOAD', 'REQUEST', instance~id, '', runId, transactionId, details)
  result = instance~ipl(instance~defaultIplDevice, clear)
  logger~emit('PARTITION_LOAD', 'RESULT', instance~id, result~state, runId, transactionId, details)
  return result

::class HerculesManagedCpc public
::method init public
  expose id hostMachineId partitions
  use strict arg id, hostMachineId
  partitions = .directory~new
::attribute id get
::attribute hostMachineId get
::method registerPartition public
  expose partitions
  use strict arg partition
  partitions[partition~id~translate] = partition
  return self
::method partition public
  expose partitions
  use strict arg id
  key = id~translate
  if \partitions~hasIndex(key) then return .nil
  return partitions[key]
::method partitions public
  expose partitions
  out = .array~new
  do key over partitions
    out~append(partitions[key])
  end
  return out

::class HerculesManagementService public
::method init public
  expose cpcs partitions logger
  use strict arg logger
  cpcs = .directory~new
  partitions = .directory~new
::attribute logger get

::method registerInstance public
  expose cpcs partitions logger
  use strict arg instance, profileId = ''
  if profileId = '' then profileId = instance~id || '-default'
  profile = .HerculesPartitionProfile~new(profileId, instance~id, instance~host, 'HERCULES', instance~defaultIplDevice)
  partition = .HerculesManagedPartition~new(instance, profile, logger)
  hostKey = instance~host~translate
  if \cpcs~hasIndex(hostKey) then cpcs[hostKey] = .HerculesManagedCpc~new(instance~host, instance~host)
  cpcs[hostKey]~registerPartition(partition)
  partitions[instance~id~translate] = partition
  logger~emit('PARTITION_REGISTER', 'COMMIT', instance~id, 'REGISTERED')
  return partition

::method cpc public
  expose cpcs
  use strict arg id
  key = id~translate
  if \cpcs~hasIndex(key) then return .nil
  return cpcs[key]
::method cpcs public
  expose cpcs
  out = .array~new
  do key over cpcs
    out~append(cpcs[key])
  end
  return out
::method partition public
  expose partitions
  use strict arg id
  key = id~translate
  if \partitions~hasIndex(key) then return .nil
  return partitions[key]

/* A guest-management/service directory.  MVS Alchemy owns the actual service
 * semantics.  This object only publishes their status/capability to a modern
 * management personality.
 */
::class MvsManagedService public
::method init public
  expose name state endpoint capabilities native
  use strict arg name, state = 'UNKNOWN', endpoint = '', capabilities = (.array~new), native = .nil
::attribute name get
::attribute state get
::attribute endpoint get
::attribute capabilities get
::attribute native get

::class MvsServiceDirectory public
::method init public
  expose services
  services = .directory~new
::method register public
  expose services
  use strict arg service
  services[service~name~translate] = service
  return self
::method service public
  expose services
  use strict arg name
  key = name~translate
  if \services~hasIndex(key) then return .nil
  return services[key]
::method services public
  expose services
  out = .array~new
  do key over services
    out~append(services[key])
  end
  return out

::class MvsZosmfCompatibilitySystem public
::method init public
  expose id partition serviceDirectory logger
  use strict arg id, partition, serviceDirectory, logger
::attribute id get
::method state public
  expose partition
  return partition~state
::method services public
  expose serviceDirectory
  return serviceDirectory~services
::method service public
  expose serviceDirectory
  use strict arg name
  return serviceDirectory~service(name)
::method summary public
  expose id partition serviceDirectory
  summaryData = .directory~new
  summaryData['system'] = id
  summaryData['partition'] = partition~id
  summaryData['host_machine'] = partition~hostMachineId
  summaryData['state'] = partition~state
  summaryData['service_count'] = serviceDirectory~services~items
  return summaryData

::requires 'HerculesServices.cls'
::requires 'LoggingCore.cls'
