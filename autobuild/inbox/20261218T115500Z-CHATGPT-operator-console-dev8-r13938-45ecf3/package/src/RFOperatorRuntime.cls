/* Composition contract for embedding the operator UI in the trusted Alchemy host.
   No browser-provided principal or credentials; no new HTTP/TLS stack. */
::class RFOperatorRuntime public

::method serveRemote class
  use strict arg config,apiClient,endpoint,verifiedIdentity,cssPath,routeRequirement=.nil,sscOperations=.nil
  if \self~validConfig(config) then raise syntax 88.900 array('Loopback HTTPS client-certificate admission required for live mode')
  if verifiedIdentity==.nil | \verifiedIdentity~hasMethod('VERIFIED') then raise syntax 88.900 array('Verified local identity required')
  if verifiedIdentity~verified<>.true then raise syntax 88.900 array('Identity not verified')
  transport=.RFRemoteMcpTransport~new(apiClient,endpoint,verifiedIdentity,routeRequirement)
  return self~serveWith(config,transport,cssPath,sscOperations)

::method serveCoHosted class
  use strict arg config,projectService,verifiedIdentity,cssPath,sscOperations=.nil
  if \self~validConfig(config) then raise syntax 88.900 array('Loopback HTTPS client-certificate admission required for live mode')
  if verifiedIdentity==.nil | \verifiedIdentity~hasMethod('VERIFIED') | \verifiedIdentity~hasMethod('PRINCIPAL') then raise syntax 88.900 array('Verified identity source required')
  if verifiedIdentity~verified<>.true then raise syntax 88.900 array('Identity not verified')
  transport=.RFProjectServiceTransport~new(projectService,verifiedIdentity~principal)
  return self~serveWith(config,transport,cssPath,sscOperations)

::method validConfig class
  use strict arg config
  if config==.nil then return .false
  if config~bindAddress<>'127.0.0.1' then return .false
  if config~requireClientCertificate<>.true then return .false
  if config~clientCAFile='' then return .false
  if config~certificateFile='' | config~privateKeyFile='' then return .false
  if config~bridgeDirectory='' then return .false
  return .true

::method serveWith class
  use strict arg config,transport,cssPath,sscOperations=.nil
  if \self~validConfig(config) then raise syntax 88.900 array('Unsafe server configuration')
  config~connectionWorkers=1
  config~maxPendingConnections=8
  config~maxBodyBytes=65536
  knowledge=.RFOperatorKnowledge~new(transport,sscOperations)
  ui=.RFOperatorWebController~new(transport,config~port,cssPath,.false,knowledge)
  server=.HttpsServer~new(config)
  ignore=.RFOperatorHttpsBinding~install(server,ui)
  server~serve
  return .true

::requires 'RFOperatorKnowledge.cls'
::requires 'RFRemoteMcpTransport.cls'
::requires 'RFProjectServiceTransport.cls'
::requires 'RFOperatorHttpsBinding.cls'
::requires 'https_server.cls'
