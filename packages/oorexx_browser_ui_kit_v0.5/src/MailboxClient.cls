/* MailboxClient.cls -- the Rasen Falcon mailbox over HTTPS, as one principal with a static bearer token.
 *
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 10 November 2026.
 *
 *   MailboxClient~new(url, tokenFile, curl)    url: .../mcp; tokenFile: mode 600, the token only
 *   ~call(tool, args)   -> .directory: ok, code, value (the parsed JSON after "OK CODE: "), text, error
 *   ~unread             -> .array of request .directory objects addressed to this principal and not marked read,
 *                          each with its whole body (the list is read in pages; v0.5, 21 Dec 2026)
 *   ~reply(requestId, body, subject)          ~markRead(requestId)
 *
 * The token never appears on a command line or in a log: curl reads the Authorization header from stdin
 * (-H @-) and the JSON body from a mode-600 temp file.  JSON-RPC tools/call, MCP protocol 2025-11-25.
 */

::class MailboxClient public
::method module_version class
  return "0.5.0"
::method module_lastChanged class
  return "2026-12-21"
::method module_version
  return "0.5.0"
::method module_lastChanged
  return "2026-12-21"
::attribute principal get
::method init
  expose url tokenFile curl principal tmpDir seq
  use strict arg url, tokenFile, curl, principal, tmpDir
  seq=0
  address system 'mkdir -p' mbQ(tmpDir) '&& chmod 700' mbQ(tmpDir)

/* Checks before any call: the token file exists, is mode 600 or 400, and holds one word. */
::method ready
  expose tokenFile
  use strict arg findings
  if \SysFileExists(tokenFile) then do
    findings~add('STOP', 'token', 'no token file' tokenFile)
    return .false
  end
  address system 'stat -c %a' mbQ(tokenFile) with output stem o.
  mode=''
  if o.0>0 then mode=o.1~strip
  if wordpos(mode, '600 400')=0 then do
    findings~add('STOP', 'token', tokenFile 'must be mode 600 or 400 (is' mode')')
    return .false
  end
  if mbFile(tokenFile)~strip~words<>1 then do
    findings~add('STOP', 'token', tokenFile 'must hold exactly one token')
    return .false
  end
  return .true

::method call
  expose url tokenFile curl tmpDir seq
  use strict arg tool, args
  seq=seq+1
  req=.directory~new
  req['jsonrpc']='2.0'
  req['id']=seq
  req['method']='tools/call'
  p=.directory~new
  p['name']=tool
  p['arguments']=args
  req['params']=p
  bodyFile=tmpDir'/call-'seq'.json'
  outFile=tmpDir'/out-'seq'.json'
  call mbWrite bodyFile, .json~new~toJson(req)
  hdr=tmpDir'/hdr-'seq
  call mbWrite hdr, 'Authorization: Bearer' mbFile(tokenFile)~strip
  cmd=curl '-sS --max-time 30 -X POST -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -H "MCP-Protocol-Version: 2025-11-25" -H @-' '--data-binary' '@'mbQ(bodyFile) '-o' mbQ(outFile) '-w "%{http_code}"' mbQ(url) '<' mbQ(hdr)
  address system cmd with output stem o. error stem e.
  crc=rc
  address system 'rm -f' mbQ(hdr) mbQ(bodyFile)
  res=.directory~new
  res['ok']=.false
  res['code']=''
  res['value']=.nil
  res['text']=''
  res['error']=''
  http=''
  if o.0>0 then http=o.[o.0]~strip
  if crc<>0 | http<>200 then do
    msg='curl rc='crc 'http='http
    if e.0>0 then msg=msg e.1
    res['error']=msg
    return res
  end
  raw=mbFile(outFile)
  /* a streamed answer arrives as "data: {...}" lines */
  if raw~pos('data:')>0 & raw~strip~left(1)<>'{' then parse var raw 'data:' raw
  j=mbParse(raw~strip)
  if j=.nil then do
    /* kept in the mode-700 temp dir (no token in it) so the fault can be read; the call may still have taken effect */
    address system 'mv -f' mbQ(outFile) mbQ(tmpDir'/bad-answer-'seq'.json')
    res['error']='unreadable answer, kept in' tmpDir'/bad-answer-'seq'.json:' raw~left(120)
    return res
  end
  address system 'rm -f' mbQ(outFile)
  if j~hasIndex('error') then do
    res['error']='json-rpc error:' j['error']['message']~string
    return res
  end
  /* structuredContent carries the whole answer; content[1].text is a summary the server cuts at 500 characters */
  sc=.nil
  if j['result']~hasIndex('structuredContent') then sc=j['result']['structuredContent']
  text=j['result']['content'][1]['text']~string
  res['text']=text
  if sc<>.nil then do
    res['code']=sc['code']~string
    if sc['ok']\==.json~true then do
      detail=''
      if sc~hasIndex('detail') then if sc['detail']<>.nil then detail=sc['detail']~string
      res['error']='ERROR' res['code']':' detail
      return res
    end
    res['value']=sc['value']
    res['ok']=.true
    return res
  end
  parse var text status code ':' rest
  res['code']=code
  if status<>'OK' then do
    res['error']=text~left(300)
    return res
  end
  /* no structuredContent: the status line decides success; the JSON after it may be cut short */
  rest=rest~strip
  if rest~left(1)=='{' then res['value']=mbParse(rest)
  res['ok']=.true
  return res

/* Requests addressed to this principal that it has not marked read, including ones it has already answered
 * (unreadOnly would hide those, and an answered-but-unread request still needs its mark-read and nudge).
 *
 * v0.5, 21 Dec 2026 (Tom: "if large messages have been sent, it blocks up a chat"): the whole list in one answer
 * had grown to 573,179 bytes for ALCHEMYTEST, and from 20 Dec curl gave up after 30 s on most polls, so orders
 * went unanswered.  The list is now read in pages with no bodies (limit 100, maxBodyBytes 0, then afterId =
 * nextAfterId while hasMore is 1), and the body of each request this principal must act on is read whole with
 * project.request.get.  A mailbox that does not page answers the first call with the whole list, bodies included,
 * and no hasMore: that is taken as the only page, so this works against the server before and after the change.
 * A request whose body cannot be read whole is left for the next round, never acted on cut. */
::constant PAGE_LIMIT 100
::constant MAX_PAGES 500
::constant GET_LENGTH 16000
::constant MAX_GETS 1000
::method unread
  expose principal
  use strict arg findings
  candidates=.array~new
  after=''
  pages=0
  do forever
    pages=pages+1
    if pages>self~MAX_PAGES then do
      findings~add('STOP', 'mailbox', 'listing did not end after' self~MAX_PAGES 'pages')
      return .array~new
    end
    a=.directory~new
    a['limit']=self~PAGE_LIMIT
    a['maxBodyBytes']=0
    if after<>'' then a['afterId']=.JsonString~new(after)
    r=self~call('project.requests.list', a)
    if \r['ok'] then do
      findings~add('STOP', 'mailbox', 'listing failed:' r['error'])
      return .array~new
    end
    if r['value']=.nil then do
      findings~add('STOP', 'mailbox', 'listing unreadable:' r['text']~left(200))
      return .array~new
    end
    v=r['value']
    do q over v['requests']
      if q['recipientId']~string<>principal then iterate
      if q['senderId']~string==principal then iterate
      if q['readByCaller']~string==1 then iterate
      candidates~append(q)
    end
    more=0
    if v~hasIndex('hasMore') then if v['hasMore']<>.nil then more=v['hasMore']~string
    if more<>1 then leave
    next=''
    if v~hasIndex('nextAfterId') then if v['nextAfterId']<>.nil then next=v['nextAfterId']~string
    if next=='' | next==after then do
      findings~add('STOP', 'mailbox', 'listing paging did not advance after' after)
      return .array~new
    end
    after=next
  end
  out=.array~new
  do q over candidates
    cut=0
    if q~hasIndex('bodyTruncated') then if q['bodyTruncated']<>.nil then cut=q['bodyTruncated']~string
    if cut==1 then do
      body=self~wholeBody(q['requestId']~string, findings)
      if body==.nil then iterate
      q['body']=body
      q['bodyTruncated']=0
    end
    out~append(q)
  end
  return out

/* The whole body of one request, read in pages with project.request.get, or .nil (with a WARN finding). */
::method wholeBody
  use strict arg requestId, findings
  body=.mutableBuffer~new
  offset=1
  do self~MAX_GETS
    a=.directory~new
    a['requestId']=.JsonString~new(requestId)
    a['offset']=offset
    a['length']=self~GET_LENGTH
    r=self~call('project.request.get', a)
    if \r['ok'] | r['value']==.nil then do
      findings~add('WARN', 'mailbox', 'could not read' requestId 'whole, left for the next round:' r['error'])
      return .nil
    end
    v=r['value']
    x=body~append(v['body']~string)
    if v['bodyHasMore']~string<>1 then return body~string
    nextOffset=v['nextOffset']~string
    if \datatype(nextOffset, 'W') then leave
    if nextOffset<=offset then leave
    offset=nextOffset
  end
  findings~add('WARN', 'mailbox', 'reading' requestId 'whole did not finish, left for the next round')
  return .nil

::method reply
  use strict arg requestId, body, subject
  a=.directory~new
  a['requestId']=.JsonString~new(requestId)
  a['body']=.JsonString~new(body)
  a['subject']=.JsonString~new(subject)
  return self~call('project.request.reply', a)

::method markRead
  use strict arg requestId
  a=.directory~new
  a['requestId']=.JsonString~new(requestId)
  return self~call('project.request.mark_read', a)

/* ------------------------------------------------------------------------------------------------------------ */
::routine mbQ public
  use strict arg s
  return "'"s~changeStr("'", "'\''")"'"

/* JSON in, object out, or .nil.  A second try escapes raw control characters inside strings (a tab or CR the
 * sender did not escape), which strict json.cls rightly refuses. */
::routine mbParse public
  use strict arg t
  j=mbParseOnce(t)
  if j<>.nil then return j
  return mbParseOnce(mbJsonClean(t))

::routine mbParseOnce
  use strict arg t
  signal on syntax name bad
  return .json~new~fromJson(t)
bad:
  return .nil

::routine mbJsonClean public
  use strict arg s
  if s~verify(xrange('00'x, '1f'x), 'M')=0 then return s
  out=.mutableBuffer~new
  inStr=.false
  i=1
  n=s~length
  do while i<=n
    c=s~subchar(i)
    if inStr & c=='5c'x then do
      x=out~append(s~substr(i, 2))
      i=i+2
      iterate
    end
    if c=='"' then inStr=\inStr
    if inStr & c<<' ' then x=out~append('5c'x'u00'c~c2x~lower)
    else x=out~append(c)
    i=i+1
  end
  return out~string

::routine mbFile public
  use strict arg f
  if \SysFileExists(f) then return ''
  s=.stream~new(f)
  t=s~charin(1, s~chars)
  s~close
  return t

::routine mbWrite public
  use strict arg f, text
  address system 'umask 077 && : >' mbQ(f)
  s=.stream~new(f)
  s~open('write replace')
  s~charout(text)
  s~close

::requires 'json.cls'
