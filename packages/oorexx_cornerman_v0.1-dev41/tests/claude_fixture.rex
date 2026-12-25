/* claude_fixture.rex -- dev39 test fixture: Anthropic's token endpoint and key set on a loopback address.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-24.
 * Usage: rexx tests/claude_fixture.rex CERT KEY READYFILE DIR BRIDGE
 * DIR/discovery, DIR/jwks and DIR/token hold what it answers; DIR/mode is "STATUS [SECONDS]" for the token endpoint.
 * DIR/log gets one word for each request; DIR/posted gets the token request's content type and body. */
parse arg cert key ready dir bridge
c = .HttpsServerConfig~new
c~certificateFile = cert; c~privateKeyFile = key; c~port = 0; c~bridgeDirectory = bridge
c~bindAddress = '127.0.0.1'; c~connectionWorkers = 8; c~accessLog = .false
app = .Anthropic~new(dir)
server = .HttpsServer~new(c)
server~route('GET', '/users/.well-known/openid-configuration', app, 'discovery')
server~route('GET', '/users/jwks.json', app, 'jwks')
server~route('POST', '/v1/oauth/token', app, 'token')
.CmPeerAddress~install
running = server~start('serve')
do i = 1 to 100 until server~lifecycleState == 'accepting'
  call SysSleep 0.1
end
call lineout ready'.tmp', server~actualPort
call lineout ready'.tmp'
address system 'mv "'ready'.tmp" "'ready'"'
x = running~result
exit 0

::class Anthropic
::method init
  expose dir
  use strict arg dir
::method note
  expose dir
  use strict arg line
  call lineout dir'/log', line
  call lineout dir'/log'
::method text unguarded
  expose dir
  use strict arg name
  s = .stream~new(dir'/'name); s~open('read shared'); t = s~charin(1, s~chars); s~close
  return t
::method discovery unguarded
  use strict arg request
  self~note('discovery')
  return .HttpResponse~json(self~text('discovery'))
::method jwks unguarded
  use strict arg request
  self~note('jwks')
  return .HttpResponse~json(self~text('jwks'))
::method token unguarded
  expose dir
  use strict arg request
  self~note('token')
  s = .stream~new(dir'/posted'); s~open('write replace'); s~charout(request~header('content-type') || '0a'x || request~body); s~close
  parse value self~text('mode') with status seconds '0a'x
  if seconds~strip \== '' then call SysSleep seconds~strip
  return .HttpResponse~json(self~text('token'), status)

::requires "https_server.cls"
::requires "CornermanListener.cls"
