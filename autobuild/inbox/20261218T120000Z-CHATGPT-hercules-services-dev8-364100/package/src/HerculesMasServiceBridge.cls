/* HerculesMasServiceBridge.cls
 * hercules.management/0.1 live MVS Alchemy service-observation bridge.
 *
 * This is an observation adapter.  It does not implement Queue, DB2, SMTP,
 * IMAP or PATH semantics and it does not gain mutation authority merely by
 * observing them.  MVS Alchemy Services remains authoritative.
 */

::class MvsServiceObservation public
::method init public
  expose name state endpoint capabilities source observedAt quality evidence native details
  use strict arg name, state='UNKNOWN', endpoint='', capabilities=(.array~new), source='MVS_ALCHEMY', observedAt='', quality='OBSERVED', evidence='', native=.nil, details=(.directory~new)
  if observedAt='' then do
    stamp=date('S')
    observedAt=stamp~substr(1,4)||'-'||stamp~substr(5,2)||'-'||stamp~substr(7,2)||'T'||time('L')
  end
::attribute name get
::attribute state get
::attribute endpoint get
::attribute capabilities get
::attribute source get
::attribute observedAt get
::attribute quality get
::attribute evidence get
::attribute native get
::attribute details get

::class MvsMasServiceStatusProvider public
::method init public
  expose virtualServices pathService sourceId
  use strict arg virtualServicesArg, pathServiceArg=.nil, sourceIdArg='MVS_ALCHEMY'
  virtualServices=virtualServicesArg
  pathService=pathServiceArg
  sourceId=sourceIdArg
  if virtualServices==.nil then raise syntax 88.900 array('MAS_VIRTUAL_SERVICES_REQUIRED')

::method observeAll public
  observations=.array~new
  do name over .array~of('QUEUE','DB2P','SMTP','IMAP','PATH')
    observations~append(self~observe(name))
  end
  return observations

::method observe public
  expose virtualServices pathService sourceId
  use strict arg requestedName
  name=requestedName~string~translate
  inventory=virtualServices~inventory
  state='UNKNOWN'; native=.nil; endpoint='mvs.alchemy/1:'||name; caps=.array~new
  details=.directory~new
  select
    when name='QUEUE' then do
      state=self~inventoryState(inventory,'QUEUE')
      native=virtualServices~queueProvider
      caps=.array~of('PUT','GET','DEPTH')
    end
    when name='DB2P' then do
      state=self~inventoryState(inventory,'DATABASE')
      native=virtualServices~databaseProvider
      endpoint='mvs.alchemy/1:DB2P'
      caps=.array~of('OPEN','SQL','COMMIT','ROLLBACK','CURRENT SERVER','CURRENT SCHEMA','SYSCAT')
      details['native_inventory_name']='DATABASE'
      details['personality']='DB2P'
    end
    when name='SMTP' then do
      state=self~inventoryState(inventory,'SMTP')
      native=virtualServices~smtpProvider
      caps=.array~of('SUBMIT')
    end
    when name='IMAP' then do
      state=self~inventoryState(inventory,'IMAP')
      native=virtualServices~imapProvider
      caps=.array~of('LIST','SELECT','FETCH','SEEN')
    end
    when name='PATH' then do
      if pathService==.nil then state='UNAVAILABLE'
      else state='AVAILABLE'
      native=pathService
      endpoint='mvs.alchemy/1:PATH'
      caps=.array~of('OPEN','READ','WRITE','APPEND','CLOSE','STAT','LIST')
      details['storage_semantics']='STORAGE_FABRIC'
    end
    otherwise raise syntax 88.900 array('UNKNOWN_MAS_SERVICE:' name)
  end
  details['authority']='MVS_ALCHEMY'
  details['observation_only']=.true
  return .MvsServiceObservation~new(name,state,endpoint,caps,sourceId,'','OBSERVED','',native,details)

::method inventoryState private
  use strict arg inventory, key
  if inventory==.nil then return 'UNKNOWN'
  u=key~translate
  if \inventory~hasIndex(u) then return 'UNKNOWN'
  return inventory[u]~string~translate

/* Refresh helper for the existing management service directory. */
::class MvsMasServiceDirectoryBridge public
::method init public
  expose provider directory logger systemId
  use strict arg providerArg, directoryArg, loggerArg, systemIdArg
  provider=providerArg; directory=directoryArg; logger=loggerArg; systemId=systemIdArg
  if provider==.nil | directory==.nil | logger==.nil then raise syntax 88.900 array('MAS_SERVICE_BRIDGE_ARGUMENT_REQUIRED')

::method refresh public
  expose provider directory logger systemId
  use strict arg runId='', transactionId=''
  if transactionId='' then transactionId='mas-refresh-'||date('S')||'-'||time('L')
  requestDetails=.directory~new
  requestDetails['system_id']=systemId
  requestDetails['source']='MVS_ALCHEMY'
  logger~emit('SERVICE_REFRESH','REQUEST',systemId,'',runId,transactionId,requestDetails)
  observations=provider~observeAll
  do obs over observations
    details=.directory~new
    details['service']=obs~name
    details['state']=obs~state
    details['source']=obs~source
    details['observed_at']=obs~observedAt
    details['quality']=obs~quality
    logger~emit('SERVICE_REFRESH','OBSERVE',systemId,obs~state,runId,transactionId,details)
    service=.MvsManagedService~new(obs~name,obs~state,obs~endpoint,obs~capabilities,obs~native)
    directory~register(service)
  end
  commit=.directory~new
  commit['system_id']=systemId
  commit['service_count']=observations~items
  commit['source']='MVS_ALCHEMY'
  logger~emit('SERVICE_REFRESH','COMMIT',systemId,'REFRESHED',runId,transactionId,commit)
  return observations

::requires 'HerculesManagementCompatibility.cls'
