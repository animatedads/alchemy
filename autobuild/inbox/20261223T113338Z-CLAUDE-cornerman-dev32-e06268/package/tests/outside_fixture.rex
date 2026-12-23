/* outside_fixture.rex -- dev30 test fixture: a loopback provider, built on the estate's HTTPS server.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-23.
 * Usage: rexx tests/outside_fixture.rex CERT KEY READYFILE DIR ANSWERFILE BRIDGE
 * It writes one line for each POST to DIR/requests: SHA-256 of the body, then the authorization header.
 * DIR/mode says how to answer:  OK [SECONDS] | STATUS NUMBER | NOTJSON */
parse arg cert key ready dir answerFile bridge
c = .HttpsServerConfig~new
c~certificateFile = cert; c~privateKeyFile = key; c~port = 0; c~bridgeDirectory = bridge
c~bindAddress = '127.0.0.1'; c~connectionWorkers = 12; c~accessLog = .false
app = .Provider~new(dir, answerFile)
server = .HttpsServer~new(c)
server~route('POST', '/v1/responses', app, 'ask')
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

::class Provider
::method init
  expose dir answer
  use strict arg dir, file
  s = .stream~new(file); s~open('read'); answer = s~charin(1, s~chars); s~close
::method note
  expose dir
  use strict arg line
  call lineout dir'/requests', line
  call lineout dir'/requests'
::method sha
  /* sha256sum, because crypto.cls without its OpenSSL provider needs 3.4 s for one packet */
  expose dir
  use strict arg body
  s = .stream~new(dir'/body'); s~open('write replace'); s~charout(body); s~close
  address system 'sha256sum "'dir'/body"' with output stem o.
  return o.1~word(1)
::method mode
  expose dir
  s = .stream~new(dir'/mode'); s~open('read shared'); t = s~linein; s~close
  return t
::method ask unguarded
  expose answer
  use strict arg request
  self~note(self~sha(request~body) request~header('authorization'))
  parse value self~mode with word n .
  select
    when word == 'STATUS' then return .HttpResponse~json('{"error":{"message":"SECRET-PROVIDER-TEXT"}}', n)
    when word == 'NOTJSON' then return .HttpResponse~text('<html>gateway</html>')
    otherwise do
      if n \== '' then call SysSleep n
      return .HttpResponse~json(answer)
    end
  end

::requires "https_server.cls"
::requires "CornermanListener.cls"
