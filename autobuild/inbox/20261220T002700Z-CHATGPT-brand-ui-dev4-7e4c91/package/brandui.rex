/* Brand UI development preview. Drafts are process-local. */
parse arg port
if port = '' then port = 18765
if \port~datatype('W') then exit 2
if port < 1 | port > 65535 then exit 2
journal = value('BRAND_UI_JOURNAL',,'ENVIRONMENT')
if journal == '' then do
  say 'Set BRAND_UI_JOURNAL to a private, single-writer journal path'
  exit 2
end
model = .BrandDrafts~new(journal)
srv = .TCPServerSocket~new(port,'127.0.0.1')
say 'BRAND_UI_PREVIEW_READY http://127.0.0.1:' || srv~localPort || '/'
do forever
  client = srv~accept
  if client == .nil then iterate
  call serveClient client, model
end

::routine serveClient
  use arg client, model
  signal on syntax name failed
  line = client~lineIn
  parse var line verb path protocol
  len = 0
  do forever
    hdr = client~lineIn
    if hdr = '' then leave
    if translate(left(hdr,15)) = 'CONTENT-LENGTH:' then len = strip(substr(hdr,16))
  end
  code = '200 OK'
  if verb == 'POST' & path == '/draft' then do
    if \len~datatype('W') then len = 0
    if len < 1 | len > 4096 then code = '413 Content Too Large'
    else do
      body = client~charIn(,len)
      result = model~save(formField(body,'id'),formField(body,'name'),formField(body,'revision'))
      select
        when result == 'SAVED' then nop
        when result == 'CONFLICT' then code = '409 Conflict'
        when result == 'STORAGE_ERROR' then code = '503 Service Unavailable'
        otherwise code = '400 Bad Request'
      end
    end
  end
  else if verb \== 'GET' | path \== '/' then code = '404 Not Found'
  html = '<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Brand Builder</title>' || -
    '<style>body{font:16px system-ui;max-width:900px;margin:3rem auto;padding:1rem;background:#f4f6fa;color:#182334}' || -
    'section{background:white;padding:1.5rem;margin:1rem 0;border-radius:10px}input,button{font:inherit;padding:.5rem}' || -
    'label{display:inline-block;margin:.4rem}small{color:#526176}</style></head><body><h1>Brand Builder</h1>' || -
    '<p><small>Local development preview. Drafts are journaled locally. Publication is unavailable.</small></p>'
  if code \== '200 OK' then html = html || '<p role="alert">' || htmlEscape(code) || '</p>'
  html = html || '<section><h2>New draft</h2>' || draftForm('','','0') || '</section><section><h2>Drafts</h2>'
  ids = model~ids
  if ids~items = 0 then html = html || '<p>No drafts yet.</p>'
  do i = 1 to ids~items
    rec = model~get(ids[i])
    html = html || '<article><h3>' || htmlEscape(rec['name']) || '</h3><p>Draft revision ' || rec['revision'] || '</p>' || -
      draftForm(rec['id'],rec['name'],rec['revision']) || '</article>'
  end
  html = html || '</section></body></html>'
  response = 'HTTP/1.1 ' || code || '0d0a'x || 'Content-Type: text/html; charset=utf-8' || '0d0a'x || -
    'Content-Length: ' || length(html) || '0d0a'x || 'Connection: close' || '0d0a0d0a'x || html
  client~charOut(response)
  client~close
  return
failed:
  signal off syntax
  if client \== .nil then client~close
  return

::routine draftForm
  use arg id, name, revision
  return '<form method="post" action="/draft"><label>Identifier <input name="id" maxlength="48" required value="' || htmlEscape(id) || '"></label>' || -
    '<label>Name <input name="name" maxlength="80" required value="' || htmlEscape(name) || '"></label>' || -
    '<input type="hidden" name="revision" value="' || revision || '"><button>Save draft</button></form>'
::routine formField
  use arg body, key
  bits = body~makeArray('&')
  do i = 1 to bits~items
    pair = bits[i]
    parse var pair k '=' v
    if k == key then return urlDecode(v)
  end
  return ''
::routine urlDecode
  use arg value
  out = ''
  do i = 1 to length(value)
    c = substr(value,i,1)
    if c == '+' then out = out || ' '
    else if c == '%' & i+2 <= length(value) then do
      h = substr(value,i+1,2)
      if verify(translate(h),'0123456789ABCDEF') == 0 then do
        out = out || x2c(h)
        i = i + 2
      end
      else out = out || c
    end
    else out = out || c
  end
  return out
::routine htmlEscape
  use arg value
  value = changestr('&',value,'&amp;')
  value = changestr('<',value,'&lt;')
  value = changestr('>',value,'&gt;')
  value = changestr('"',value,'&quot;')
  value = changestr("'",value,'&#39;')
  return value

::requires 'brandmodel.cls'
::requires 'oosockets.cls'

