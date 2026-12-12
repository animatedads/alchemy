/* Brand UI local qualification preview, ooRexx r13938.
   NOT a published CMS, not for untrusted clients. Binds loopback only.
   Run: rexx brandui.rex 8765
*/
parse arg port
if port = "" then port = 8765
if \port~datatype('W') then do
  say 'Expected numeric port'; exit 2
end
brands = .directory~new
srv = .TCPServerSocket~new(port, '127.0.0.1')
say 'BRAND_UI_PREVIEW_READY http://127.0.0.1:' || srv~localPort || '/'
do forever
  client = srv~accept
  if client == .nil then iterate
  line = client~lineIn
  parse var line verb path protocol
  len = 0
  do forever
    hdr = client~lineIn
    if hdr = '' then leave
    if translate(left(hdr,15)) = 'CONTENT-LENGTH:' then len = strip(substr(hdr,16))
  end
  code = '200 OK'
  if verb == 'POST' & path == '/brand' then do
    if \len~datatype('W') then len = 0
    if len < 1 | len > 4096 then do
      code = '413 Content Too Large'
    end
    else do
      body = client~charIn(,len)
      name = formField(body, 'name')
      if name == '' | length(name) > 80 then code = '400 Bad Request'
      else brands[name] = name
    end
  end
  else if verb \== 'GET' | path \== '/' then code = '404 Not Found'
  html = '<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Brand Builder — local preview</title>' || -
         '<style>body{font:16px system-ui;max-width:780px;margin:3rem auto;padding:1rem;background:#f7f7f7;color:#222}' || -
         'main{background:white;padding:2rem;border:1px solid #ddd;border-radius:12px}input,button{padding:.7rem;font:inherit}' || -
         'li{padding:.3rem}small{color:#555}</style></head><body><main><h1>Brand Builder</h1>' || -
         '<p><small>Local ooRexx preview only — no authentication, publication, policy authority or durable storage.</small></p>'
  if code \== '200 OK' then html = html || '<p>Request rejected: ' || htmlEscape(code) || '</p>'
  html = html || '<form method="post" action="/brand"><label>New brand <input name="name" maxlength="80" required></label>' || -
         ' <button type="submit">Create brand</button></form><h2>Session brands</h2><ul>'
  names = brands~allIndexes
  do i = 1 to names~items
    html = html || '<li>' || htmlEscape(names[i]) || '</li>'
  end
  html = html || '</ul></main></body></html>'
  response = 'HTTP/1.1 ' || code || '0d0a'x || 'Content-Type: text/html; charset=utf-8' || '0d0a'x || -
             'Content-Length: ' || length(html) || '0d0a'x || 'Connection: close' || '0d0a0d0a'x || html
  client~charOut(response)
  client~close
end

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
::requires 'oosockets.cls'
