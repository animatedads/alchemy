/* vendorrules_fixture.rex -- dev32 test fixture: a loopback provider that keeps the vendors' published rules.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-23.
 * Usage: rexx tests/vendorrules_fixture.rex CERT KEY READYFILE DIR BRIDGE
 * Rules read 2026-12-23: Anthropic refuses (400) a first message with the role system, a request without
 * anthropic-version, and sampling parameters under version 2026-10-21.  A body without system is refused
 * here because this node must always send it.  The last request is in DIR/body and DIR/headers.
 * DIR/mode: OK | CUT | EMPTY | REFUSE */
parse arg cert key ready dir bridge
c = .HttpsServerConfig~new
c~certificateFile = cert; c~privateKeyFile = key; c~port = 0; c~bridgeDirectory = bridge
c~bindAddress = '127.0.0.1'; c~connectionWorkers = 4; c~accessLog = .false
app = .Vendor~new(dir)
server = .HttpsServer~new(c)
server~route('POST', '/v1/messages', app, 'messages')
server~route('POST', '/v1/responses', app, 'responses')
server~route('POST', '/chat/completions', app, 'chat')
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

::class Vendor
::method init
  expose dir
  use strict arg dir
::method put
  expose dir
  use strict arg name, text
  s = .stream~new(dir'/'name); s~open('write replace'); s~charout(text); s~close
::method take
  /* keep the request; answer the mode */
  expose dir
  use strict arg request
  self~put('body', request~body)
  self~put('headers', 'authorization:' request~header('authorization') || '0a'x || 'anthropic-version:' request~header('anthropic-version') || '0a'x)
  s = .stream~new(dir'/mode'); s~open('read shared'); t = s~linein; s~close
  return t
::method no
  use strict arg why
  return .HttpResponse~json('{"type":"error","error":{"type":"invalid_request_error","message":"'why'"}}', 400)
::method messages
  use strict arg request
  mode = self~take(request)
  d = .json~fromJSON(request~body)
  version = request~header('anthropic-version')
  if version == .nil | version == '' then return self~no('anthropic-version is required')
  do k over .array~of('temperature', 'top_p', 'top_k'); if d~hasIndex(k) then return self~no(k 'is removed'); end
  if d['messages'][1]['role'] = 'system' then return self~no('a system message cannot be first')
  if \d~hasIndex('system') then return self~no('no system field')
  think = '{"type":"thinking","thinking":"","signature":"x"}'
  select
    when mode == 'CUT' then parse value 'max_tokens|'think',{"type":"text","text":"Half a rep"}' with stop '|' content
    when mode == 'EMPTY' then parse value 'max_tokens|'think with stop '|' content
    when mode == 'REFUSE' then parse value 'refusal|{"type":"text","text":"I cannot help."}' with stop '|' content
    otherwise parse value 'end_turn|'think',{"type":"text","text":"A whole reply."}' with stop '|' content
  end
  return .HttpResponse~json('{"id":"msg_1","type":"message","role":"assistant","content":['content'],"stop_reason":"'stop'","usage":{"input_tokens":1000,"output_tokens":500,"cache_read_input_tokens":0}}')
::method responses
  use strict arg request
  mode = self~take(request)
  reason = '{"type":"reasoning","id":"rs_1","summary":[]}'
  how = '"status":"completed","incomplete_details":null'
  text = 'A whole reply.'
  if mode == 'CUT' | mode == 'EMPTY' then how = '"status":"incomplete","incomplete_details":{"reason":"max_output_tokens"}'
  if mode == 'CUT' then text = 'Half a rep'
  out = reason
  if mode \== 'EMPTY' then out = out',{"type":"message","role":"assistant","content":[{"type":"output_text","text":"'text'"}]}'
  return .HttpResponse~json('{"id":"resp_1","object":"response",'how',"output":['out'],"usage":{"input_tokens":1000,"input_tokens_details":{"cached_tokens":0},"output_tokens":500}}')
::method chat
  use strict arg request
  mode = self~take(request)
  return .HttpResponse~json('{"id":"c1","choices":[{"index":0,"finish_reason":"stop","message":{"role":"assistant","content":"A whole reply."}}],"usage":{"prompt_tokens":1000,"completion_tokens":500}}')

::requires "https_server.cls"
::requires "CornermanListener.cls"
::requires "json.cls"
