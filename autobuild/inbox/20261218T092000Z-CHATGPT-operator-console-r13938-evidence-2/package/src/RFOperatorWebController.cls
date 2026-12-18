/* Rasen Falcon Operator Desk - native ooRexx HTTPS controller.
   The browser is an HTML/CSS renderer, never a decision authority.
   Single authenticated human/session per loopback process. */
::class RFOperatorWebController public
::attribute mailbox get
::attribute fixture get

::method init
  expose mailbox fixture port cssPath sessionToken csrfToken intentToken notice noticeType knowledge
  use strict arg transport,portArg=8447,cssFile='',fixtureArg=.false,knowledgeArg=.nil
  if transport==.nil then raise syntax 88.900 array('Native mailbox transport required')
  mailbox=.RFOperatorMailbox~new(transport)
  knowledge=knowledgeArg
  fixture=(fixtureArg==.true)
  port=portArg
  cssPath=cssFile
  sessionToken=.RFWebToken~generate
  csrfToken=.RFWebToken~generate
  intentToken=''
  notice='';noticeType='info'

::method validRequest
  expose port
  use strict arg request,post=.false
  host=request~header('host','')~lower
  if host<>'127.0.0.1:'||port & host<>'localhost:'||port then return .false
  peer=request~peerAddress~string
  if peer<>'127.0.0.1' & peer~left(10)<>'127.0.0.1:' then return .false
  if post then do
    origin=request~header('origin','')~lower
    if origin<>'https://'||host then return .false
    media=request~header('content-type','')~lower
    if media~left(33)<>'application/x-www-form-urlencoded' then return .false
  end
  return .true

::method cookieValue
  use strict arg request,key
  all=request~header('cookie','')
  do while all<>''
    i=all~pos(';')
    if i=0 then do; token=all~strip;all='';end
    else do;token=all~left(i-1)~strip;all=all~substr(i+1);end
    eq=token~pos('=')
    if eq>0 then if token~left(eq-1)=key then return token~substr(eq+1)
  end
  return ''

::method checkPost
  expose sessionToken csrfToken
  use strict arg request
  if \self~validRequest(request,.true) then return .RFOperatorResult~failure('INVALID_LOCAL_ORIGIN')
  if self~cookieValue(request,'rfop_session')<>sessionToken then return .RFOperatorResult~failure('SESSION_REQUIRED')
  f=.RFWebCodec~parse(request~body)
  if f==.nil then return .RFOperatorResult~failure('INVALID_FORM')
  if .RFWebCodec~field(f,'csrf')<>csrfToken then return .RFOperatorResult~failure('CSRF_REJECTED')
  return .RFOperatorResult~success(f,'FORM_VALID')

::method rotate
  expose csrfToken
  csrfToken=.RFWebToken~generate

::method secured
  expose sessionToken
  use strict arg response
  response~header('Cache-Control','no-store, private')
  response~header('Pragma','no-cache')
  response~header('X-Content-Type-Options','nosniff')
  response~header('X-Frame-Options','DENY')
  response~header('Referrer-Policy','no-referrer')
  response~header('Content-Security-Policy',"default-src 'none'; style-src 'self'; img-src 'self'; form-action 'self'; base-uri 'none'; frame-ancestors 'none'; script-src 'none'")
  response~header('Set-Cookie','rfop_session='||sessionToken||'; Secure; HttpOnly; SameSite=Strict; Path=/')
  return response

::method htmlResponse
  use strict arg body,status=200
  return self~secured(.HttpResponse~new(status,body,'text/html; charset=utf-8'))

::method errorPage
  use strict arg message,status=409
  h=self~frame('Attention needed', 'Failed safe: '||message, 'error')
  h||='<main class="center narrow"><section class="sheet"><h1>Action not completed</h1>'
  h||='<p class="muted">'||.RFWebCodec~html(message)||'</p>'
  h||='<p>No new approval is implied. Reopen the request and review its current state.</p>'
  h||='<p><a class="button button-primary" href="/">Return to inbox</a></p></section></main>'
  h||=self~foot
  return self~htmlResponse(h,status)

::method refreshInbox
  expose mailbox
  result=mailbox~refresh
  if \result~ok then return result
  return .RFOperatorResult~success(mailbox~rows,'INBOX_REFRESHED')

::method index
  expose mailbox notice noticeType
  use strict arg request
  if \self~validRequest(request) then return self~errorPage('Loopback HTTPS origin required',403)
  result=self~refreshInbox
  if \result~ok then return self~errorPage('Mailbox refresh: '||result~code,503)
  args=.RFWebCodec~parse(request~query)
  if args==.nil then return self~errorPage('Invalid search query',400)
  filter=.RFWebCodec~field(args,'filter','inbox')~lower
  q=.RFWebCodec~field(args,'q','')
  component=.RFWebCodec~field(args,'component','')
  if component~length>200 then return self~errorPage('Invalid component scope',400)
  if q~length>120 then q=q~left(120)
  h=self~frame('Inbox',notice,noticeType)
  notice=''
  h||=self~inboxBody(filter,q,component)
  h||=self~foot
  return self~htmlResponse(h)

::method detail
  expose mailbox
  use strict arg request
  if \self~validRequest(request) then return self~errorPage('Loopback HTTPS origin required',403)
  if mailbox~generation=0 then do
    r=self~refreshInbox
    if \r~ok then return self~errorPage(r~code,503)
  end
  args=.RFWebCodec~parse(request~query)
  if args==.nil then return self~errorPage('Invalid request link',400)
  id=.RFWebCodec~field(args,'id')
  r=mailbox~choose(id)
  if \r~ok then return self~errorPage('Request unavailable in latest inbox: '||r~code,404)
  h=self~frame('Request '||id)
  h||=self~detailBody(r~value)
  h||=self~foot
  return self~htmlResponse(h)

::method prepare
  expose mailbox intentToken fixture
  use strict arg request
  r=self~checkPost(request)
  if \r~ok then return self~errorPage(r~code,403)
  form=r~value
  id=.RFWebCodec~field(form,'requestId')
  seen=.RFWebCodec~field(form,'generation','-1')
  kind=.RFWebCodec~field(form,'kind')
  body=.RFWebCodec~field(form,'body')
  if \datatype(seen,'W') then return self~errorPage('Invalid request generation',400)
  p=mailbox~prepareDecision(id,seen,kind,body)
  if \p~ok then return self~errorPage(p~code)
  intentToken=.RFWebToken~generate
  h=self~frame('Confirm decision')
  h||=self~confirmationBody(p~value,fixture)
  h||=self~foot
  return self~htmlResponse(h)

::method commit
  expose mailbox intentToken fixture notice noticeType
  use strict arg request
  r=self~checkPost(request)
  if \r~ok then return self~errorPage(r~code,403)
  if fixture then return self~errorPage('Fixture mode does not send requests',403)
  f=r~value
  if intentToken='' | .RFWebCodec~field(f,'intent')<>intentToken then return self~errorPage('Decision confirmation expired',409)
  intentToken=''
  p=mailbox~pending
  if p==.nil then return self~errorPage('No prepared decision',409)
  r=mailbox~commitDecision(p['requestId'],p['generation'],p['kind'],p['body'])
  self~rotate
  if \r~ok then return self~errorPage('Remote status uncertain or rejected: '||r~code||'. Do not retry blindly.',409)
  notice='Decision reply posted to Rasen Falcon. This records the decision; it does not start a job.'
  noticeType='success'
  return self~redirect('/')

::method cancel
  expose mailbox intentToken notice noticeType
  use strict arg request
  r=self~checkPost(request)
  if \r~ok then return self~errorPage(r~code,403)
  intentToken=''
  ignore=mailbox~cancelDecision
  self~rotate
  notice='Prepared response cancelled. No reply was sent.'
  noticeType='info'
  return self~redirect('/')

::method markRead
  expose mailbox fixture notice noticeType
  use strict arg request
  r=self~checkPost(request)
  if \r~ok then return self~errorPage(r~code,403)
  if fixture then return self~errorPage('Fixture mode is read-only',403)
  f=r~value
  id=.RFWebCodec~field(f,'requestId')
  rec=mailbox~selected
  if rec==.nil then return self~errorPage('No current request selected')
  if rec['requestId']<>id then return self~errorPage('Request selection changed')
  r=mailbox~markRead(id)
  if \r~ok then return self~errorPage(r~code)
  self~rotate
  notice='Request marked read.'
  noticeType='success'
  return self~redirect('/')

::method redirect
  use strict arg url
  r=.HttpResponse~new(303,'','text/plain; charset=utf-8')
  r~header('Location',url)
  return self~secured(r)

::method css
  expose cssPath
  use strict arg request
  if \self~validRequest(request) then return self~errorPage('Loopback only',403)
  if cssPath='' then return .HttpResponse~text('Styles missing',404)
  if stream(cssPath,'C','QUERY EXISTS')='' then return .HttpResponse~text('Styles missing',404)
  size=stream(cssPath,'C','QUERY SIZE')
  if size<0 | size>120000 then return .HttpResponse~text('Styles unavailable',500)
  body=charin(cssPath,1,size)
  call stream cssPath,'C','CLOSE'
  return self~secured(.HttpResponse~new(200,body,'text/css; charset=utf-8'))

::method health
  use strict arg request
  if \self~validRequest(request) then return .HttpResponse~text('Forbidden',403)
  return self~secured(.HttpResponse~json('{"service":"rf-operator-web","version":"0.1-dev4-ui","protocol":"native-oorexx-https","writeQualification":"external"}'))

::method frame
  expose mailbox fixture
  use strict arg pageTitle,alertText='',alertKind='info'
  app='Rasen Falcon'
  h='<!doctype html><html lang="en"><head><meta charset="utf-8">'
  h||='<meta name="viewport" content="width=device-width,initial-scale=1">'
  h||='<title>'||.RFWebCodec~html(pageTitle)||' · '||app||'</title>'
  h||='<link rel="stylesheet" href="/assets/operator.css"></head><body>'
  h||='<div class="app-shell"><aside class="sidebar"><a class="brand" href="/">'
  h||='<span class="brand-mark">RF</span><span><strong>RASEN FALCON</strong><small>OPERATOR DESK</small></span></a>'
  h||='<div class="side-label">WORKSPACE</div>'
  h||='<nav class="nav"><a href="/?filter=inbox">▤ <span>Inbox</span></a>'
  h||='<a href="/?filter=approvals">◇ <span>Authorisations</span></a>'
  h||='<a href="/?filter=unread">● <span>Unread</span></a>'
  h||='<a href="/?filter=enquiries">☰ <span>Enquiries</span></a>'
  h||='<a href="/?filter=sent">↗ <span>Sent by me</span></a>'
  h||='<a href="/?filter=all">≡ <span>All requests</span></a>'
  h||='<div class="nav-divider"></div><a href="/spheres">◉ <span>Gopher spheres</span></a>'
  h||='<a href="/ssc">⌘ <span>Semantic Source Control</span></a></nav>'
  h||='<div class="side-foot"><span class="status-dot"></span><span>'
  if fixture then h||='DEMO / NO LIVE WRITES'
  else h||='CONNECTED SERVICE MODE'
  h||='</span></div></aside><div class="workspace">'
  h||='<header class="topbar"><div class="breadcrumbs">Rasen Falcon <span>/</span> '||.RFWebCodec~html(pageTitle)||'</div>'
  h||='<div class="operator"><span class="avatar">OP</span><div><b>Operator</b><small>'||.RFWebCodec~html(mailbox~principal)||'</small></div></div></header>'
  if fixture then h||='<div class="demo-banner"><strong>Visual demonstration</strong> — sample requests only. No actual Rasen Falcon approvals or replies can be sent.</div>'
  if alertText<>'' then h||='<div class="notice '||alertKind||'">'||.RFWebCodec~html(alertText)||'</div>'
  return h

::method foot
  return '</div></div></body></html>'

::method inboxBody
  expose mailbox csrfToken
  use strict arg filter,q,component=''
  rows=mailbox~rows
  ids=rows~allIndexes
  ids~sort
  unread=0; authorisations=0; conversations=0
  do id over ids
    rec=rows[id]
    if .RFWebCodec~field(rec,'readByCaller')='0' then unread+=1
    if mailbox~isAuthorisationRequest(rec) then authorisations+=1
    else conversations+=1
  end
  h='<main class="content"><div class="page-heading"><div><div class="eyebrow">INCOMING WORK</div>'
  h||='<h1>Requests &amp; enquiries</h1><p>Review the evidence, respond to questions and confirm authorised work.</p></div>'
  h||='<form method="get" action="/"><input type="hidden" name="filter" value="'||.RFWebCodec~html(filter)||'">'
  h||='<button class="button button-light" type="submit">↻ Refresh inbox</button></form></div>'
  h||='<div class="metrics"><div class="metric"><span>ALL REQUESTS</span><strong>'||rows~items||'</strong><small>Visible to this principal</small></div>'
  h||='<div class="metric"><span>UNREAD</span><strong>'||unread||'</strong><small>Require review</small></div>'
  h||='<div class="metric"><span>AUTHORISATIONS</span><strong>'||authorisations||'</strong><small>Potential decisions</small></div>'
  h||='<div class="metric"><span>OTHER MESSAGES</span><strong>'||conversations||'</strong><small>Enquiries and updates</small></div></div>'
  h||='<section class="sheet queue"><div class="queue-heading"><div><h2>Work queue</h2><p>Newest first · Select a request to read its history and respond.</p></div>'
  h||='<form class="search-form" method="get" action="/"><input type="hidden" name="component" value="'||.RFWebCodec~html(component)||'"><input name="q" type="search" placeholder="Search subjects, IDs, components…" value="'||.RFWebCodec~html(q)||'">'
  h||='<select name="filter" aria-label="Filter messages">'
  do type over .array~of('inbox','approvals','unread','enquiries','sent','all')
    selected='';if filter=type then selected=' selected'
    h||='<option value="'||type||'"'||selected||'>'||type~upper||'</option>'
  end
  h||='</select><button class="button button-primary" type="submit">Filter</button></form></div>'
  h||='<div class="request-list">'
  shown=0;matched=0
  do i=ids~items to 1 by -1
    id=ids[i];rec=rows[id]
    if \self~includeRecord(rec,filter,q,component) then iterate
    matched+=1
    if shown>=100 then iterate
    shown+=1
    h||=self~row(rec)
  end
  if shown=0 then h||='<div class="empty-state"><h3>No requests match this view</h3><p>Try a different filter or clear the search.</p></div>'
  h||='</div><div class="queue-bottom">Showing '||shown||' of '||matched||' matching requests. </div></section></main>'
  return h

::method includeRecord
  expose mailbox
  use strict arg rec,filter,q,component=''
  if component<>'' & .RFWebCodec~field(rec,'componentId')<>component then return .false
  typ=.RFWebCodec~field(rec,'requestType')~upper
  isAuth=mailbox~isAuthorisationRequest(rec)
  isSent=(.RFWebCodec~field(rec,'senderId')~upper=mailbox~principal~upper)
  isUnread=(.RFWebCodec~field(rec,'readByCaller')='0')
  select
    when filter='approvals' & \isAuth then return .false
    when filter='unread' & \isUnread then return .false
    when filter='sent' & \isSent then return .false
    when filter='enquiries' & isAuth then return .false
    when filter='inbox' & isSent then return .false
    otherwise nop
  end
  if q<>'' then do
    text=(.RFWebCodec~field(rec,'requestId')||' '||.RFWebCodec~field(rec,'subject')||' '||.RFWebCodec~field(rec,'body')||' '||.RFWebCodec~field(rec,'componentId')||' '||.RFWebCodec~field(rec,'senderId'))~upper
    if text~pos(q~upper)=0 then return .false
  end
  return .true

::method row
  expose mailbox
  use strict arg rec
  id=.RFWebCodec~field(rec,'requestId')
  typ=.RFWebCodec~field(rec,'requestType')
  authorisation=mailbox~isAuthorisationRequest(rec)
  state='Message';kind='ordinary'
  if authorisation then do;state='Approval requested';kind='approval';end
  else if typ~upper='QUESTION' | typ~upper='ENQUIRY' then do;state='Enquiry';kind='question';end
  if .RFWebCodec~field(rec,'answeredByCaller')='1' then do;state='Answered';kind='done';end
  unread='';if .RFWebCodec~field(rec,'readByCaller')='0' then unread=' unread'
  h='<a class="request-row'||unread||'" href="/request?id='||.RFWebCodec~uri(id)||'">'
  h||='<div class="request-symbol '||kind||'">'
  if authorisation then h||='✓';else h||='✉'
  h||='</div><div class="request-main"><div class="request-line"><strong>'||.RFWebCodec~html(.RFWebCodec~field(rec,'subject'))||'</strong>'
  h||='<span class="tag '||kind||'">'||state||'</span></div>'
  h||='<p>'||.RFWebCodec~html(.RFWebCodec~truncate(.RFWebCodec~field(rec,'body'),150))||'</p>'
  h||='<div class="request-meta"><span>'||.RFWebCodec~html(id)||'</span><span>'||.RFWebCodec~html(.RFWebCodec~field(rec,'componentId'))||'</span>'
  h||='<span>From '||.RFWebCodec~html(.RFWebCodec~field(rec,'senderId'))||'</span></div></div>'
  h||='<div class="request-time">'||.RFWebCodec~html(self~displayDate(.RFWebCodec~field(rec,'occurredAt')))||'<span class="arrow">›</span></div></a>'
  return h

::method displayDate
  use strict arg raw
  if raw~length<15 then return raw
  return raw~substr(7,2)||'/'||raw~substr(5,2)||'/'||raw~left(4)||' '||raw~substr(10,2)||':'||raw~substr(12,2)

::method detailBody
  expose mailbox csrfToken fixture
  use strict arg rec
  id=.RFWebCodec~field(rec,'requestId')
  isAuth=mailbox~isAuthorisationRequest(rec)
  answered=.RFWebCodec~field(rec,'answeredByCaller')='1'
  selfApproval=.RFWebCodec~field(rec,'senderId')~upper=mailbox~principal~upper
  h='<main class="content detail-content"><div class="back-line"><a href="/">‹ Back to work queue</a></div>'
  h||='<div class="detail-heading"><div><div class="eyebrow">'||.RFWebCodec~html(id)||' · '||.RFWebCodec~html(.RFWebCodec~field(rec,'componentId'))||'</div>'
  h||='<h1>'||.RFWebCodec~html(.RFWebCodec~field(rec,'subject'))||'</h1><p>Received '||.RFWebCodec~html(self~displayDate(.RFWebCodec~field(rec,'occurredAt')))||' · '||.RFWebCodec~html(.RFWebCodec~field(rec,'requestType'))||'</p></div>'
  if isAuth then h||='<span class="tag approval large">Authorisation requested</span>'
  h||='</div><div class="detail-grid"><section class="sheet thread"><div class="sheet-title"><h2>Conversation history</h2><span>Immutable request thread</span></div>'
  h||=self~thread(rec)
  h||='</section><aside class="detail-side">'
  h||='<section class="sheet facts"><h2>Request details</h2>'
  do k over .array~of('requestId','componentId','senderId','recipientId','requestType','rootRequestId','parentRequestId')
    value=.RFWebCodec~field(rec,k)
    if value='' then value='—'
    h||='<div class="fact"><span>'||.RFWebCodec~html(k)||'</span><strong>'||.RFWebCodec~html(value)||'</strong></div>'
  end
  h||='</section><section class="sheet related-box"><h2>Related knowledge</h2>'
  h||='<p class="muted">Inspect this component in the sphere catalogue, or open an exact SSC semantic identity.</p>'
  componentId=.RFWebCodec~field(rec,'componentId')
  if componentId~left(7)='sphere:' then h||='<a class="button button-light" href="/sphere?id='||.RFWebCodec~uri(componentId~substr(8))||'&amp;component='||.RFWebCodec~uri(componentId)||'">Gopher sphere context</a>'
  else h||='<a class="button button-light" href="/spheres?component='||.RFWebCodec~uri(componentId)||'">Gopher sphere context</a>'
  if rec~hasIndex('sscObjectId') then do
    exactObject=.RFWebCodec~field(rec,'sscObjectId')
    if exactObject<>'' then h||=' <a class="button button-light" href="/ssc?object='||.RFWebCodec~uri(exactObject)||'">SSC exact object</a>'
    else h||=' <a class="button button-light" href="/ssc">SSC workbench</a>'
  end
  else h||=' <a class="button button-light" href="/ssc">SSC workbench</a>'
  h||='</section>'
  h||='<section class="sheet reply-box"><h2>Respond</h2>'
  h||='<p class="muted">A reply is appended to the Rasen Falcon thread. Confirming here records human consent; it does not execute a job.</p>'
  if answered then h||='<p class="inline-warning">Already answered by this principal. Further approval is blocked.</p>'
  if selfApproval then h||='<p class="inline-warning">Self-approval is forbidden.</p>'
  h||='<form method="post" action="/respond/prepare"><input type="hidden" name="csrf" value="'||csrfToken||'">'
  h||='<input type="hidden" name="requestId" value="'||.RFWebCodec~html(id)||'">'
  h||='<input type="hidden" name="generation" value="'||mailbox~generation||'">'
  h||='<label class="form-label" for="body">Response / reason</label>'
  h||='<textarea id="body" name="body" rows="6" maxlength="16000" placeholder="Write a clear decision or reply..." required></textarea>'
  h||='<div class="respond-actions">'
  if isAuth & \answered & \selfApproval then do
    h||='<button class="button button-success" type="submit" name="kind" value="CONFIRM">✓ Confirm job</button>'
    h||='<button class="button button-danger" type="submit" name="kind" value="DECLINE">Decline</button>'
  end
  h||='<button class="button button-primary" type="submit" name="kind" value="REPLY">Reply</button>'
  h||='<button class="button button-light" type="submit" name="kind" value="QUERY">Ask question</button></div>'
  h||='</form>'
  if fixture then h||='<p class="preview-note">Demo mode: you can prepare a response and view confirmation, but cannot send it.</p>'
  h||='</section><section class="sheet read-panel"><h2>Read receipt</h2><p>Mark this request as reviewed without replying.</p>'
  h||='<form action="/request/read" method="post"><input type="hidden" name="csrf" value="'||csrfToken||'">'
  h||='<input type="hidden" name="requestId" value="'||.RFWebCodec~html(id)||'">'
  if fixture then h||='<button class="button button-light" disabled>Mark as read</button>'
  else h||='<button class="button button-light" type="submit">Mark as read</button>'
  h||='</form></section></aside></div></main>'
  return h

::method thread
  expose mailbox
  use strict arg rec
  root=.RFWebCodec~field(rec,'rootRequestId',.RFWebCodec~field(rec,'requestId'))
  if root='' then root=.RFWebCodec~field(rec,'requestId')
  ids=mailbox~rows~allIndexes;ids~sort
  h='<div class="messages">'
  found=0
  do id over ids
    item=mailbox~rows[id]
    r=.RFWebCodec~field(item,'rootRequestId',id)
    if r='' then r=id
    if r<>root then iterate
    found+=1
    if found>60 then iterate
    sender=.RFWebCodec~field(item,'senderId')
    h||='<article class="message"><div class="message-avatar">'||.RFWebCodec~html(sender~left(2)~upper)||'</div>'
    h||='<div class="message-body"><div class="message-top"><strong>'||.RFWebCodec~html(sender)||'</strong><time>'||.RFWebCodec~html(self~displayDate(.RFWebCodec~field(item,'occurredAt')))||'</time></div>'
    h||='<div class="message-subject">'||.RFWebCodec~html(.RFWebCodec~field(item,'subject'))||'</div>'
    h||='<div class="message-text">'||.RFWebCodec~html(.RFWebCodec~field(item,'body'))||'</div>'
    h||='<span class="message-type">'||.RFWebCodec~html(.RFWebCodec~field(item,'requestType'))||'</span></div></article>'
  end
  if found=0 then h||='<p>No thread messages available in the current snapshot.</p>'
  h||='</div>'
  return h

::method confirmationBody
  expose csrfToken intentToken
  use strict arg rec,fixture
  pending=self~mailbox~pending
  h='<main class="center"><div class="confirm-top"><span class="check-icon">!</span><div class="eyebrow">FINAL REVIEW</div><h1>Review before sending</h1>'
  h||='<p>This is the exact response that will be appended to the request. Verify the target and the wording.</p></div>'
  h||='<section class="sheet confirm-sheet"><div class="confirm-line"><span>Request</span><strong>'||.RFWebCodec~html(.RFWebCodec~field(rec,'requestId'))||'</strong></div>'
  h||='<div class="confirm-line"><span>Subject</span><strong>'||.RFWebCodec~html(.RFWebCodec~field(rec,'subject'))||'</strong></div>'
  h||='<div class="confirm-line"><span>Recipient</span><strong>'||.RFWebCodec~html(.RFWebCodec~field(rec,'senderId'))||'</strong></div>'
  h||='<div class="confirm-line"><span>Action</span><strong>'||.RFWebCodec~html(pending['kind'])||'</strong></div>'
  h||='<div class="confirm-message"><span>MESSAGE / JUSTIFICATION</span><blockquote>'||.RFWebCodec~html(pending['body'])||'</blockquote></div>'
  h||='<p class="inline-warning">Posting a confirmation is an append-only message. No job is executed by this console.</p>'
  h||='<div class="confirm-actions"><form method="post" action="/respond/cancel"><input type="hidden" name="csrf" value="'||csrfToken||'">'
  h||='<button class="button button-light" type="submit">Cancel / change response</button></form>'
  h||='<form method="post" action="/respond/commit"><input type="hidden" name="csrf" value="'||csrfToken||'">'
  h||='<input type="hidden" name="intent" value="'||intentToken||'">'
  if fixture then h||='<button class="button button-success" disabled>Demo: send disabled</button>'
  else h||='<button class="button button-success" type="submit">Confirm and send reply</button>'
  h||='</form></div></section></main>'
  return h


/* The three views deliberately share browser identity and navigation; the
   underlying source authorities remain independent and read-only here. */
::method spheres
  expose knowledge
  use strict arg request
  if \self~validRequest(request) then return self~errorPage('Loopback HTTPS origin required',403)
  query=.RFWebCodec~parse(request~query)
  if query==.nil then return self~errorPage('Invalid filter',400)
  search=.RFWebCodec~field(query,'q','')
  component=.RFWebCodec~field(query,'component','')
  if search~length>120 | component~length>200 then return self~errorPage('Filter too long',400)
  h=self~frame('Gopher spheres')
  h||='<main class="content"><div class="page-heading"><div><div class="eyebrow">KNOWLEDGE &amp; OPERATIONS</div>'
  h||='<h1>Gopher spheres</h1><p>Catalogue, provenance, ownership and the requests associated with each sphere.</p></div></div>'
  h||='<section class="sheet knowledge-toolbar"><form action="/spheres" method="get" class="search-form">'
  h||='<input type="search" name="q" placeholder="Find sphere or component..." value="'||.RFWebCodec~html(search)||'">'
  h||='<button class="button button-primary">Filter catalogue</button></form></section>'
  h||='<section class="sheet knowledge-toolbar lookup-panel"><div><h2>Resolve a sphere directly</h2>'
  h||='<p>The Gopher resolver may work even when the project catalogue is empty. Supply an exact sphere ID; resolution is read-only.</p>'
  h||='<form action="/sphere" method="get" class="search-form"><label class="sr-only" for="lookup-id">Sphere ID</label>'
  h||='<input id="lookup-id" name="id" required maxlength="200" placeholder="e.g. semantic-source-control" type="text">'
  h||='<button class="button button-primary" type="submit">Resolve sphere</button></form></div></section>'
  if knowledge==.nil then h||=self~knowledgeUnavailable('Gopher source not configured for this host')
  else do
    recent=knowledge~recentlyResolved
    if recent~items>0 then do
      h||='<section class="sheet knowledge-toolbar recent-spheres"><div><h2>Resolved in this session</h2>'
      h||='<p>These IDs succeeded through the current resolver. They are not a full Gopher catalogue.</p><div class="knowledge-actions">'
      do resolvedId over recent
        h||='<a class="button button-light" href="/sphere?id='||.RFWebCodec~uri(resolvedId)||'">'||.RFWebCodec~html(resolvedId)||'</a>'
      end
      h||='</div></div></section>'
    end
  end
  if knowledge==.nil then nop
  else do
    r=knowledge~sphereCatalogue
    if \r~ok then h||=self~knowledgeUnavailable('Sphere catalogue unavailable: '||r~code)
    else do
      rows=r~value
      h||='<div class="knowledge-count">'||rows~items||' sphere catalogue entries visible to this operator</div>'
      h||='<div class="knowledge-grid">'
      shown=0
      do record over rows
        sphereId=.RFWebCodec~field(record,'sphereId')
        componentId=.RFWebCodec~field(record,'componentId')
        name=.RFWebCodec~field(record,'name',.RFWebCodec~field(record,'title',sphereId))
        if sphereId='' then iterate
        haystack=(sphereId||' '||componentId||' '||name)~upper
        if search<>'' & haystack~pos(search~upper)=0 then iterate
        if component<>'' & componentId<>component & sphereId<>component then iterate
        shown+=1
        if shown>100 then iterate
        h||='<article class="sheet knowledge-card"><div class="knowledge-heading"><span class="knowledge-glyph">G</span>'
        h||='<div><span class="eyebrow">GOPHER SPHERE</span><h2>'||.RFWebCodec~html(name)||'</h2></div></div>'
        h||='<p class="muted">'||.RFWebCodec~html(componentId)||'</p>'
        h||='<div class="knowledge-metrics"><span>Requests <strong>'||.RFWebCodec~html(.RFWebCodec~field(record,'requestCount','—'))||'</strong></span>'
        h||='<span>Unread <strong>'||.RFWebCodec~html(.RFWebCodec~field(record,'unreadRequestCount','—'))||'</strong></span></div>'
        h||='<div class="knowledge-actions"><a class="button button-primary" href="/sphere?id='||.RFWebCodec~uri(sphereId)||'&amp;component='||.RFWebCodec~uri(componentId)||'">Inspect provenance</a>'
        h||='<a class="button button-light" href="/?filter=all&amp;component='||.RFWebCodec~uri(componentId)||'">Related requests</a></div></article>'
      end
      h||='</div>'
      if shown=0 then h||=self~knowledgeUnavailable('No sphere records match this view. Use direct sphere lookup above; an empty project catalogue does not mean the Gopher resolver is unavailable.')
    end
  end
  h||='</main>'||self~foot
  return self~htmlResponse(h)

::method sphere
  expose knowledge
  use strict arg request
  if \self~validRequest(request) then return self~errorPage('Loopback HTTPS origin required',403)
  query=.RFWebCodec~parse(request~query)
  if query==.nil then return self~errorPage('Invalid sphere selector',400)
  sphereId=.RFWebCodec~field(query,'id','')
  componentId=.RFWebCodec~field(query,'component','')
  if sphereId='' | sphereId~length>200 | componentId~length>200 then return self~errorPage('Invalid sphere identity',400)
  h=self~frame('Sphere '||sphereId)
  h||='<main class="content"><div class="back-line"><a href="/spheres">‹ Sphere catalogue</a></div>'
  h||='<div class="eyebrow">BOUND GOPHER RESOLUTION</div><h1>'||.RFWebCodec~html(sphereId)||'</h1>'
  h||='<p>Source selection and archive provenance come from Gopher, not from the browser.</p>'
  h||='<div class="knowledge-actions">'
  if componentId<>'' then h||='<a class="button button-light" href="/?filter=all&amp;component='||.RFWebCodec~uri(componentId)||'">Related requests</a>'
  h||='<a class="button button-light" href="/ssc">Open SSC workbench</a></div>'
  if knowledge==.nil then h||=self~knowledgeUnavailable('Gopher resolver not configured')
  else do
    r=knowledge~sphereInspect(sphereId,componentId)
    if \r~ok then h||=self~knowledgeUnavailable('Gopher resolution not available: '||r~code)
    else do
      h||=self~sphereOverview(r~value)
      h||=self~knowledgeResult('Full resolver evidence',r~value)
    end
  end
  h||='</main>'||self~foot
  return self~htmlResponse(h)

::method sphereOverview
  use strict arg payload
  if payload==.nil | \payload~isA(.Directory) then return ''
  if \payload~hasIndex('sphere') then return ''
  entry=payload['sphere']
  if entry==.nil | \entry~isA(.Directory) then return ''
  h='<section class="sheet knowledge-output sphere-overview"><div class="eyebrow">GOPHER SELECTED SOURCE</div>'
  h||='<h2>'||.RFWebCodec~html(.RFWebCodec~field(entry,'title',.RFWebCodec~field(entry,'sphereId')))||'</h2>'
  h||='<div class="knowledge-metrics"><span>Version <strong>'||.RFWebCodec~html(.RFWebCodec~field(entry,'version','unknown'))||'</strong></span>'
  h||='<span>Archive SHA-256 <strong class="sha-value">'||.RFWebCodec~html(.RFWebCodec~field(entry,'archiveSha256','unavailable'))||'</strong></span></div>'
  articles=.nil
  if entry~hasIndex('articles') then articles=entry['articles']
  if articles<>.nil then if articles~isA(.Array) then do
    h||='<h3>Available articles</h3><ul class="article-list">'
    shown=0
    do item over articles
      if shown>=60 then leave
      shown+=1
      h||='<li>'||.RFWebCodec~html(item)||'</li>'
    end
    h||='</ul>'
  end
  h||='</section>'
  return h

::method ssc
  expose knowledge csrfToken
  use strict arg request
  if \self~validRequest(request) then return self~errorPage('Loopback HTTPS origin required',403)
  q=.RFWebCodec~parse(request~query)
  if q==.nil then return self~errorPage('Invalid SSC parameters',400)
  obj=.RFWebCodec~field(q,'object','')
  mode=.RFWebCodec~field(q,'mode','history')
  if obj~length>512 then return self~errorPage('Object identity too long',400)
  if mode<>'history' & mode<>'objects' then return self~errorPage('Unsupported SSC view',400)
  h=self~sscStart(obj)
  if obj<>'' then do
    if knowledge==.nil then h||=self~knowledgeUnavailable('SSC source authority not configured')
    else do
      if mode='history' then r=knowledge~sscHistory(obj)
      else r=knowledge~sscObjects(obj)
      if \r~ok then h||=self~knowledgeUnavailable('SSC '||mode||' unavailable: '||r~code)
      else h||=self~knowledgeResult('SSC '||mode||' (exact source identity)',r~value)
      h||='<section class="sheet knowledge-toolbar"><form method="post" action="/ssc/manifest">'
      h||='<input name="csrf" type="hidden" value="'||csrfToken||'">'
      h||='<input name="objectId" type="hidden" value="'||.RFWebCodec~html(obj)||'">'
      h||='<p>Resolve this object''s latest accepted dependency closure. Only the manifest is shown; source files are not exported.</p>'
      h||='<button class="button button-primary" type="submit">Inspect accepted package manifest</button></form></section>'
    end
  end
  h||='</main>'||self~foot
  return self~htmlResponse(h)

::method sscManifest
  expose knowledge
  use strict arg request
  r=self~checkPost(request)
  if \r~ok then return self~errorPage(r~code,403)
  if knowledge==.nil then return self~errorPage('SSC authority not configured',503)
  obj=.RFWebCodec~field(r~value,'objectId','')
  if obj='' | obj~length>512 then return self~errorPage('Exact SSC object ID required',400)
  result=knowledge~sscPackageManifest(obj)
  h=self~sscStart(obj)
  if \result~ok then h||=self~knowledgeUnavailable('Cannot resolve accepted package: '||result~code)
  else h||=self~knowledgeResult('Accepted package manifest (no source export)',result~value)
  h||='</main>'||self~foot
  return self~htmlResponse(h)

/* This is a read-only request, but its potentially expensive SSC dependency
   resolution still requires the authenticated session and CSRF protection. */
::method sscDeployment
  expose knowledge
  use strict arg request
  answer=self~checkPost(request)
  if \answer~ok then return self~errorPage(answer~code,403)
  if knowledge==.nil then return self~errorPage('SSC authority not configured',503)
  deploymentId=.RFWebCodec~field(answer~value,'deploymentId','')
  if deploymentId='' | deploymentId~length>512 then return self~errorPage('Exact SSC deployment ID required',400)
  inspection=knowledge~sscDeploymentManifest(deploymentId)
  h=self~sscStart('')
  if \inspection~ok then h||=self~knowledgeUnavailable('Sealed deployment inspection unavailable: '||inspection~code)
  else h||=self~knowledgeResult('QUALIFIED SSC deployment - sealed dependency manifest (no source export)',inspection~value)
  h||='</main>'||self~foot
  return self~htmlResponse(h)

::method sscStart
  expose csrfToken
  use strict arg obj
  h=self~frame('Semantic Source Control')
  h||='<main class="content"><div class="eyebrow">HISTORICAL / SEMANTIC AUTHORITY</div>'
  h||='<h1>Semantic Source Control</h1><p>Inspect exact semantic object histories, source units and accepted dependency manifests.</p>'
  h||='<div class="ssc-warning">Read and review only. SSC acceptance, conflict resolution and deployments require their own authorised workflow; an inbox reply does not accept a revision.</div>'
  h||='<section class="sheet knowledge-toolbar"><form action="/ssc" method="get">'
  h||='<label class="form-label" for="ssc-object">Semantic object / source-unit identity</label>'
  h||='<div class="search-form"><input id="ssc-object" name="object" required type="text" maxlength="512" placeholder="oorexx://family/Family" value="'||.RFWebCodec~html(obj)||'">'
  h||='<select name="mode"><option value="history">Revision history</option><option value="objects">Objects in source unit</option></select>'
  h||='<button type="submit" class="button button-primary">Inspect</button></div></form></section>'
  h||='<section class="sheet knowledge-toolbar"><form method="post" action="/ssc/deployment">'
  h||='<label class="form-label" for="ssc-deployment">QUALIFIED sealed deployment ID</label>'
  h||='<input name="csrf" type="hidden" value="'||csrfToken||'">'
  h||='<div class="search-form"><input id="ssc-deployment" name="deploymentId" type="text" required maxlength="512" placeholder="Exact qualified SSC deployment ID">'
  h||='<button class="button button-primary" type="submit">Inspect sealed closure</button></div>'
  h||='<p>Exact qualified dependency closure only; no floating source revisions, no source export and no deployment action.</p></form></section>'
  if obj<>'' then h||='<p class="knowledge-related"><a href="/?filter=all&amp;q='||.RFWebCodec~uri(obj)||'">Find related Rasen Falcon requests</a></p>'
  return h

::method knowledgeUnavailable
  use strict arg message
  return '<section class="sheet knowledge-status"><h2>Authority status</h2><p>'||.RFWebCodec~html(message)||'</p><p>No source or revision state has been invented.</p></section>'

::method knowledgeResult
  use strict arg title,value
  /* Bounded escaping prevents source objects from becoming HTML/script. */
  signal on syntax name malformedData
  body=.json~toJSON(value)
  signal off syntax
  if body~length>24000 then body=body~left(24000)||' … [TRUNCATED VIEW]'
  h='<section class="sheet knowledge-output"><h2>'||.RFWebCodec~html(title)||'</h2>'
  h||='<pre>'||.RFWebCodec~html(body)||'</pre></section>'
  return h
malformedData:
  return self~knowledgeUnavailable('Authority returned a non-serializable observation')

::class RFWebToken public
::method generate class
  /* Linux CSPRNG; fail closed if entropy source is unavailable. */
  path='/dev/urandom'
  /* Character devices need not accept STREAM OPEN READ. CHARIN opens the
     device directly; short reads still fail closed. */
  bytes=charin(path,,32)
  call stream path,'C','CLOSE'
  if bytes~length<>32 then raise syntax 88.900 array('CSPRNG returned insufficient entropy')
  return c2x(bytes)~lower

::requires 'RFWebCodec.cls'
::requires 'RFOperatorMailbox.cls'
::requires 'https_server.cls'
::requires 'json.cls'
