/* linked_fixture.rex -- dev41 test fixture: Anthropic's side of linked billing on a loopback address.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-25.
 * Usage: rexx tests/linked_fixture.rex CERT KEY READYFILE DIR BRIDGE
 * NAME is profiles, par, token, revoke or messages.  DIR/mode.NAME is a list of lines "STATUS [SECONDS] [BODYFILE]"; the
 * first is used up while there is a second.  Without a BODYFILE the answer is a sound one; tokens are numbered.
 * DIR/log gets for each request: NAME, authorization, x-api-key, content type and body, parted by tabs. */
parse arg cert key ready dir bridge
c = .HttpsServerConfig~new
c~certificateFile = cert; c~privateKeyFile = key; c~port = 0; c~bridgeDirectory = bridge
c~bindAddress = '127.0.0.1'; c~connectionWorkers = 12; c~accessLog = .false
app = .Side~new(dir)
server = .HttpsServer~new(c)
do pair over .array~of('/v1/user_profiles profiles', '/v1/oauth/par par', '/v1/oauth/token token', '/v1/oauth/revoke revoke', '/v1/messages messages')
  parse var pair path name
  server~route('POST', path, app, name)
end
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

::class Side
::method init
  expose dir n
  use strict arg dir
  n = 0
::method next
  /* writes the request down; the line that says how to answer it, and a number */
  expose dir n
  use strict arg name, request
  n = n + 1
  t = '09'x
  s = .stream~new(dir'/log'); s~open('write append')
  s~lineout(name || t || request~header('authorization', '-') || t || request~header('x-api-key', '-') || t || request~header('content-type', '-') || t || request~body)
  s~close
  f = dir'/mode.'name
  line = '200'
  if .File~new(f)~exists then do
    s = .stream~new(f); s~open('read shared'); lines = s~arrayIn; s~close
    line = lines[1]
    if lines~items > 1 then do
      s = .stream~new(f'.new'); s~open('write replace')
      do i = 2 to lines~items; s~lineout(lines[i]); end
      s~close
      address system 'mv "'f'.new" "'f'"'
    end
  end
  return line n
::method answer unguarded
  expose dir
  use strict arg name, request, sound
  line = self~next(name, request)
  k = line~word(line~words)
  status = line~word(1); seconds = ''; body = ''
  if line~words > 2 then seconds = line~word(2)
  if line~words > 3 then body = line~word(3)
  if seconds \== '' then call SysSleep seconds
  if body \== '' then do
    s = .stream~new(dir'/'body); s~open('read shared'); t = s~charin(1, s~chars); s~close
    return .HttpResponse~json(t, status)
  end
  if status >= 300 then return .HttpResponse~json('{"error":"server_error"}', status)
  return .HttpResponse~json(sound~changeStr('#', k), status)
::method profiles unguarded
  use strict arg request
  return self~answer('profiles', request, '{"type":"user_profile","id":"uprof_TEST#"}')
::method par unguarded
  use strict arg request
  return self~answer('par', request, '{"request_uri":"urn:ietf:params:oauth:request_uri:R#","expires_in":600}')
::method revoke unguarded
  use strict arg request
  return self~answer('revoke', request, '{"revoked_connection_ids":[]}')
::method token unguarded
  use strict arg request
  conn = ''
  if request~body~pos('authorization_code') > 0 then conn = '"connection_id":"ocon_TEST#",'
  return self~answer('token', request, '{'conn'"access_token":"ACCESSTOKEN-#-end","refresh_token":"RENEWTOKEN-#-end","token_type":"Bearer","scope":"workspace:inference","expires_in":3600,"refresh_token_expires_in":31536000}')
::method messages unguarded
  use strict arg request
  return self~answer('messages', request, '{"content":[{"type":"text","text":"AGREE number #"}],"stop_reason":"end_turn","usage":{"input_tokens":1200,"output_tokens":400}}')

::requires "https_server.cls"
::requires "CornermanListener.cls"
