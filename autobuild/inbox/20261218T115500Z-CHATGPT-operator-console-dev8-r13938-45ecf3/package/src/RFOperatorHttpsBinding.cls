/* Shared native HTTPS Server route binding, transport-neutral. */
::class RFOperatorHttpsBinding public
::method install class
  use strict arg server,controller
  server~route('GET','/',controller,'index')
  server~route('GET','/request',controller,'detail')
  server~route('GET','/spheres',controller,'spheres')
  server~route('GET','/sphere',controller,'sphere')
  server~route('GET','/ssc',controller,'ssc')
  server~route('POST','/ssc/manifest',controller,'sscManifest')
  server~route('POST','/ssc/deployment',controller,'sscDeployment')
  server~route('GET','/assets/operator.css',controller,'css')
  server~route('GET','/healthz',controller,'health')
  server~route('POST','/respond/prepare',controller,'prepare')
  server~route('POST','/respond/commit',controller,'commit')
  server~route('POST','/respond/cancel',controller,'cancel')
  server~route('POST','/request/read',controller,'markRead')
  return server
::requires 'RFOperatorWebController.cls'
